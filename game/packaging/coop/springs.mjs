import forms from '../../data/springs.json' with {type:'json'};
import {lineBlocked} from './buds.mjs';

const dist=(p,q)=>Math.hypot(p[0]-q[0],p[1]-q[1]);
const EPS=1e-7;

export function placeSpring(room,a,m,now){
  const reply=error=>room.send(a.name,{t:'spring_result',uid:m.uid,seq:m.seq,error});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.springSeq||0))return;
  a.springSeq=m.seq;
  const s=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;
  if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||s?.id!==27||s.uid!==m.uid||!forms[s.rank])return reply('未携带该清泉');
  const p=m.p;
  if(!Array.isArray(p)||p.length!==2||!p.every(Number.isFinite)||dist(a.p,p)>152||p[0]<10||p[0]>=2006||p[1]<10||p[1]>=1430||lineBlocked(room,p,p,now,4))return reply('泉眼需要范围内的空地');
  const r=forms[s.rank];
  a.spring={p:[...p],rank:s.rank,owner:a,water:r.start,next:now+500,end:now+r.life*1000};
  reply('');
}

export function reportWater(room,a,v,now){
  if(!Array.isArray(v)||v.length!==4||!v.every(Number.isFinite))return;
  const [hp,max,id,used]=v;
  if(max<=0||max>10000||hp<0||hp>max||!Number.isSafeInteger(id)||id<0)return;
  const pending=a.waterOffer;
  if(pending){
    if(id!==pending.id||used<0||used>pending.amount+EPS)return;
    const w=pending.w;
    if(used>EPS)room.waterFlows.push([a.name,...w.p,...pending.foot,Math.min(used,pending.amount)]);
    if(w.owner.active&&w.owner.spring===w&&now<w.end)w.water=Math.min(forms[w.rank].cap,w.water+Math.max(0,pending.amount-used));
    a.waterOffer=null;
  }else if(id!==(a.waterSerial||0))return;
  a.vitals={hp,max,at:now};
}

// Raise the lowest health fractions to the next occupied level, then share by capacity.
function level(rows,water){
  rows.sort((a,b)=>a.hp/a.max-b.hp/b.max);
  let line=rows[0].hp/rows[0].max,weight=0;
  for(let i=0;i<rows.length;i++){
    weight+=rows[i].max;
    const next=i+1<rows.length?rows[i+1].hp/rows[i+1].max:1,need=(next-line)*weight;
    if(water<=need){line+=water/weight;break;}
    line=next;water-=need;
  }
  return rows.map(v=>[v,Math.max(0,Math.min(v.need,line*v.max-v.hp))]);
}
function split(rows,water){
  rows.sort((a,b)=>a.need-b.need);
  return rows.map((v,i)=>{
    const share=Math.min(v.need,water/(rows.length-i));
    water-=share;return [v,share];
  });
}
function pay(room,w,r,live,now){
  const rows=[];
  let occupied=false, awaiting=false;
  for(const p of live){
    const h=p.vitals;
    if(!h||now-h.at>900||h.hp<=0||h.hp>=h.max)continue;
    const d=dist(w.p,p.p);
    if(d<(r.inner||0)||d>r.r||lineBlocked(room,w.p,p.p,now))continue;
    occupied=true;
    if(p.waterOffer){awaiting=true;continue;}
    if(h.hp>h.max*(r.critical??1)||h.max-h.hp<(r.portion||0))continue;
    rows.push({p,hp:h.hp,max:h.max,need:h.max-h.hp,d});
  }
  if(!r.quiet||!occupied)w.water=Math.min(r.cap,w.water+r.flow);
  if(awaiting||!rows.length||w.water<EPS||(r.crest&&w.water<r.cap-EPS)||(r.portion&&w.water<r.portion))return;
  rows.sort((a,b)=>(r.critical?a.hp-b.hp:0)||a.d-b.d||(a.p.name<b.p.name?-1:1));
  const budget=Math.min(r.portion??r.pour??w.water,w.water);
  const shares=r.level?level(rows,budget):r.split?split(r.pour&&rows.length>2?[rows[0],rows.at(-1)]:rows,budget):[[rows[0],Math.min(rows[0].need,budget)]];
  for(const [v,share] of shares){
    const amount=Math.min(share,w.water);
    if(amount<EPS)continue;
    const p=v.p,id=(p.waterSerial||0)+1;
    w.water-=amount;p.waterSerial=id;p.waterOffer={w,id,amount,foot:[...p.p]};
    room.send(p.name,{t:'spring_grant',id,amount,p:w.p,rank:w.rank});
  }
}
export function tickSprings(room,live,now){
  const visible=[];
  for(const a of live){
    const w=a.spring;if(!w)continue;
    const r=forms[w.rank];
    if(now>=w.end+500){delete a.spring;continue;}
    // A delayed room tick may bank ordinary inflow, not retroactively heal a new arrival.
    const ticks=Math.floor((Math.min(now,w.end)-w.next)/500)+1;
    if(ticks>0){
      if(!r.quiet)w.water=Math.min(r.cap,w.water+(ticks-1)*r.flow);
      pay(room,w,r,live,now);w.next+=ticks*500;
    }
    if(now>=w.end||(!r.flow&&w.water<EPS&&!live.some(p=>p.waterOffer?.w===w))){delete a.spring;continue;}
    visible.push([w.rank,...w.p,w.water,(w.end-now)/1000,a.name]);
  }
  return visible;
}
