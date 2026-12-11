import forms from '../../data/vigils.json' with {type:'json'};
import {lineBlocked} from './buds.mjs';
const dist=(p,q)=>Math.hypot(p[0]-q[0],p[1]-q[1]);
const burning=(v,now)=>v&&!v.spent&&now<v.end;

export function leaveLight(room,a,m,now){
  const reply=error=>room.send(a.name,{t:'vigil_result',uid:m.uid,seq:m.seq,error});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.vigilSeq||0))return;
  a.vigilSeq=m.seq;
  const s=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;
  if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||s?.id!==10||s.uid!==m.uid||!forms[s.rank])return reply('未携带这枚明辉');
  const p=room.players.get(m.who);
  if(!p?.active||!p.vigilReady)return reply('受术者已离场或客户端不支持命光');
  if(p!==a&&(dist(a.p,p.p)>148||lineBlocked(room,a.p,p.p,now)))return reply('光路已断，或队友已走远');
  for(const b of room.players.values())if(burning(b.vigil,now)&&(b===p||b.vigil.owner===a.name))return reply('已有一盏命光未熄');
  const id=room.vigilSerial=(room.vigilSerial||0)+1;
  p.vigil={id,rank:s.rank,owner:a.name,p:[...p.p],end:now+1000*forms[s.rank].life};
  room.all({t:'vigil_on',who:p.name,owner:a.name,p:[...p.p],rank:s.rank,id});
  reply('');
}

// HP and shields belong to the receiving client. Bind its one settlement to an actual room-issued strike.
export function lightOnHit(p,e,wound,now){
  const v=p.vigil;
  if(!burning(v,now))return {};
  wound.vigil=v;
  return {vigil:{id:v.id,left:(v.end-now)/1000,far:dist(e.p,p.p)>=72,still:dist(p.p,v.p)<=12}};
}
export function spendLight(room,a,m,now){
  const w=a.bloodWounds?.find(row=>row.ticket===m.ticket&&now-row.at<6000);
  const v=w?.vigil;
  if(!v||v.id!==m.id||v.spent||w.used>0)return;
  v.spent=true;w.limit=0;w.loss=0;
  if(a.vigil===v)delete a.vigil;
  room.all({t:'vigil_off',who:a.name,id:v.id,spent:true});
}
export function extinguish(room,name){
  for(const p of room.players.values())if(p.vigil&&(p.name===name||p.vigil.owner===name)){
    room.all({t:'vigil_off',who:p.name,id:p.vigil.id});
    delete p.vigil;
  }
}
