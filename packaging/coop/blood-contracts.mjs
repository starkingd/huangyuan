import forms from '../../data/blood_contracts.json' with {type:'json'};
const gap=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const alive=(a,now)=>(a.bloodWounds||[]).filter(w=>now-w.at<6000);

export function woundTicket(room,a,id,raw,now){
  a.bloodWounds=alive(a,now);
  const ticket=room.bloodSerial=(room.bloodSerial||0)+1;
  a.bloodWounds.push({ticket,id,at:now,limit:raw*([1,1.15,1.35][room.map.diff]||1),used:0});
  return ticket;
}

export function claim(room,a,m,now){
  const reply=(error,extra={})=>room.send(a.name,{t:'contract_result',uid:m.uid,seq:m.seq,error,...extra});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.bloodSeq||0))return;
  a.bloodSeq=m.seq;
  const item=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;
  if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||item?.id!==12||item.uid!==m.uid||!forms[item.rank])return reply('未携带这枚血契');
  const {rank}=item,f=forms[rank],p=m.p;
  if(!Array.isArray(p)||p.length!==2||!p.every(Number.isFinite)||gap(a.p,p)>155||
     !Array.isArray(m.proofs)||m.proofs.length>512||!Array.isArray(m.rates)||m.rates.length>room.foes.length)return reply('血契瞄准无效');
  const wounds=a.bloodWounds=alive(a,now);
  const byTicket=new Map(wounds.map(w=>[w.ticket,w]));
  for(const proof of m.proofs){
    if(!Array.isArray(proof)||proof.length!==2||!proof.every(Number.isFinite))return reply('伤账无效');
    const [ticket,loss]=proof,w=byTicket.get(ticket);
    if(w&&loss>0&&loss<=w.limit+.0001&&w.loss===undefined)w.loss=Math.min(loss,w.limit);
  }
  const mature=w=>w.loss>w.used&&(rank!==7||now-w.at>=1500);
  const available=id=>Math.min(40,wounds.reduce((n,w)=>n+(w.id===id&&mature(w)?w.loss-w.used:0),0));
  const live=room.foes.filter(e=>e.hp>0);
  const order=o=>(a,b)=>gap(a.p,o)-gap(b.p,o)||a.id-b.id;
  const around=live.filter(e=>gap(e.p,p)<=f.r).sort((a,b)=>(rank===3?b.hp-a.hp:0)||order(p)(a,b));
  const e=around[0];if(!e||e.id!==m.anchor)return reply('准星处的目标已改变');
  let list=[e],common=0,base=f.hit;
  if(rank===4){
    base=Math.min(f.hit,Math.max(0,(room.map.foes.find(v=>v.id===e.id).hp)-e.hp));
    if(base<=0)return reply('目标没有失血');
  }else if(rank===5){list=around;base/=list.length;}
  else if(rank>=6){
    common=available(e.id);if(!common)return reply('这笔伤不存在、未到期或已经还清');
    if(rank===8){
      const other=live.filter(v=>v!==e&&gap(v.p,e.p)<=80&&available(v.id)>0).sort(order(e.p))[0];
      if(!other)return reply('附近没有第二名欠血者');
      list.push(other);common=Math.min(common,available(other.id));
    }else if(rank===9){list.push(...live.filter(v=>v!==e&&available(v.id)>0));}
  }
  const rates=new Map();
  for(const row of m.rates){
    if(!Array.isArray(row)||row.length!==2||!Number.isInteger(row[0])||!Number.isFinite(row[1])||row[1]<=0||row[1]>1500)return reply('血契伤害无效');
    rates.set(...row);
  }
  if(list.length!==rates.size||list.some(v=>!rates.has(v.id)))return reply('目标或伤账已改变，请重新瞄准');
  const spent=[],hits=[];let total=0;
  for(const foe of list){
    let credit=rank===9?available(foe.id):common;
    const damage=(rank>=6?f.rate*credit:base)*rates.get(foe.id);
    for(const w of wounds){
      if(credit<=0)break;
      if(w.id!==foe.id||!mature(w))continue;
      const n=Math.min(w.loss-w.used,credit);w.used+=n;credit-=n;spent.push([w.ticket,w.used]);
    }
    const lost=room.hitFoe(a,foe,damage);
    if(lost>0){hits.push([foe.id,...foe.p,lost]);total+=lost;}
  }
  room.all({t:'contract_fx',owner:a.name,rank,p:[...a.p],hits});
  reply('',{spent,heal:total/2});
}
