import forms from '../../data/earth_wards.json' with {type:'json'};
import {lineBlocked} from './buds.mjs';

const gap=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const pos=p=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite);
const fits=(room,p,now)=>pos(p)&&p[0]>=10&&p[0]<2006&&p[1]>=10&&p[1]<1430&&!lineBlocked(room,p,p,now,3);
function report(room,a,now){
  const w=a.ward;
  room.all({t:'earth_state',owner:a.name,...(w?{uid:w.uid,rank:w.rank,p:w.p,axis:w.axis,ttl:(w.end-now)/1000,reserve:w.reserve,foe:w.foe}:{gone:true})});
}
export function clearWard(room,a,now){
  if(!a.ward)return;
  delete a.ward;report(room,a,now);
}
export function placeWard(room,a,m,now){
  const reply=error=>room.send(a.name,{t:'earth_result',uid:m.uid,seq:m.seq,error});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.earthSeq||0))return;
  a.earthSeq=m.seq;
  const s=m.slot===3?a.sealed:[...a.bag.values()].find(v=>v.owner===a.name&&v.item.uid===m.uid)?.item;
  if(!a.earthReady||!Number.isInteger(m.slot)||m.slot<0||m.slot>3||s?.id!==26||s.uid!==m.uid||!forms[s.rank])return reply('未携带这枚垒石');
  const w=a.ward,r=forms[s.rank];
  if(m.who!==undefined){
    const b=room.players.get(m.who);
    if(s.rank!==9||w?.uid!==s.uid||w.end<=now)return reply('原阵已散');
    if(!b?.active||!b.earthReady||gap(a.p,b.p)>148||!fits(room,b.p,now))return reply('接阵的人已走远或无法落脚');
    if(gap(w.p,b.p)<2)return reply('石阵已在此处');
    w.p=[...b.p];
  }else{
    if(s.rank===9&&w?.uid===s.uid&&w.end>now)return reply('已有石阵，请移阵');
    if(!fits(room,m.p,now)||gap(a.p,m.p)>149||!pos(m.axis)||Math.abs(Math.hypot(...m.axis)-1)>.02)return reply('阵心需要范围内的空地');
    a.ward={uid:s.uid,rank:s.rank,p:[...m.p],axis:[...m.axis],end:now+r.life*1000,reserve:r.hp,foe:-1};
  }
  report(room,a,now);reply('');
}
function covers(w,foot,src,amount,id){
  const f=forms[w.rank],d=gap(w.p,foot);
  if(d>f.r)return false;
  const dx=src[0]-foot[0],dy=src[1]-foot[1],len=Math.hypot(dx,dy);
  switch(w.rank){
    case 2:return len>0&&(dx*w.axis[0]+dy*w.axis[1])/len>=.5-.000001;
    case 3:return gap(src,w.p)>f.r;
    case 5:return d>=22;
    case 6:return amount>=24;
    case 7:{
      if(!len)return false;
      const t=((w.p[0]-foot[0])*dx+(w.p[1]-foot[1])*dy)/(len*len);
      return t>0&&t<1&&gap([foot[0]+dx*t,foot[1]+dy*t],w.p)<=10;
    }
    case 8:return id>=0&&(w.foe<0||w.foe===id);
    default:return true;
  }
}
export function blockWithEarth(room,who,src,amount,id,now){
  if(!who.earthReady)return 0;
  let host;
  for(const a of room.players.values()){
    const w=a.ward;
    if(a.active&&w?.end>now&&covers(w,who.p,src,amount,id)&&(!host||w.reserve>host.ward.reserve))host=a;
  }
  if(!host)return 0;
  const w=host.ward,cut=Math.min(w.reserve,amount);
  w.reserve-=cut;if(w.rank===8)w.foe=id;
  if(w.reserve<=0)delete host.ward;
  report(room,host,now);
  return cut;
}
