import forms from '../../data/passages.json' with {type:'json'};

const dist=(p,q)=>Math.hypot(p[0]-q[0],p[1]-q[1]);
const point=p=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite);
const equipped=(a,slot,uid)=>slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===uid)?.item;
function landing(room,v){
  if(v.rank===8&&v.kind==='spawn')return room.map.spawn;
  if(v.rank===9&&v.kind==='gate')return room.map.gates[v.id];
  if((v.rank===7||v.rank===9)&&v.kind==='site'&&room.opened.has(v.id)===(v.rank===7))return room.map.sites?.[v.id]?.p;
}
function occupied(room,a,p,now){
  return !point(p)||p[0]<10||p[0]>=2006||p[1]<10||p[1]>=1430||
    room.foes.some(e=>e.hp>0&&dist(e.p,p)<12)||[...room.players.values()].some(b=>b!==a&&b.active&&dist(b.p,p)<12)||
    (room.map.obstacles||[]).some(o=>o[2]>0&&dist(o,p)<o[2]+7)||
    [...room.walls.values()].some(w=>w.hp>0&&w.until>now&&w.p.every((x,k)=>p[k]>=x-13&&p[k]<x+13));
}
export function passageAction(room,a,m,now){
  const reply=error=>room.send(a.name,{t:'passage_reply',seq:m.seq,op:m.op,...(error?{error}:{})});
  if(!Number.isSafeInteger(m.seq)||m.seq<1)return;
  if(m.op==='start'){
    if(m.seq<=(a.lastPassage||0))return;
    a.lastPassage=m.seq;
    const s=equipped(a,m.slot,m.uid),rank=s?.rank;
    if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||s?.id!==16||s.uid!==m.uid||![7,8,9].includes(rank)||!Number.isInteger(m.id))return reply('未携带有效的远渡刻印');
    if(a.passage||!point(m.origin)||dist(a.p,m.origin)>32||a.lift>0)return reply('起渡位置尚未就绪');
    const v={seq:m.seq,kind:m.kind,id:m.id,uid:m.uid,slot:m.slot,rank,from:[...m.origin],due:now+1000*forms[rank].hold};
    const p=landing(room,v);
    if(!p||dist(v.from,p)<12||(rank===7&&dist(v.from,p)>forms[rank].reach)||occupied(room,a,p,now))return reply('渡口无效或已被占用');
    v.to=[...p];v.hold=forms[rank].hold;
    a.passage=v;reply();return;
  }
  const v=a.passage;
  if(!v||v.seq!==m.seq)return;
  if(m.op==='cancel'){delete a.passage;return;}
  if(m.op==='land'){
    v.requested=true;
    tickPassage(room,a,now);
  }
}
export function tickPassage(room,a,now){
  const v=a.passage;
  if(!v)return;
  const p=landing(room,v),item=equipped(a,v.slot,v.uid);
  let error='';
  if(!p||item?.uid!==v.uid)error='渡口或刻印已经改变';
  else if(now>v.due+8000)error='远渡已超时';
  else if(!v.requested||now<v.due)return;
  else if(dist(a.p,v.from)>2||occupied(room,a,p,now))error='起点或落点已改变';
  delete a.passage;
  if(error){room.send(a.name,{t:'passage_reply',op:'land',seq:v.seq,error});return;}
  a.p=[...p];a.nextMove=now;a.gateAt=0;
  room.send(a.name,{t:'passage_reply',op:'land',seq:v.seq,p:a.p});
}
