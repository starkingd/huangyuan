import forms from '../../data/spirit_trees.json' with {type:'json'};
import {lineBlocked} from './buds.mjs';
const gap=(p,q)=>Math.hypot(p[0]-q[0],p[1]-q[1]);
const valid=p=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite)&&p[0]>=10&&p[0]<2006&&p[1]>=10&&p[1]<1430;
function held(a,m){return m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;}
export function beginForest(a,m,now){
  const s=held(a,m);
  if(a.forestReady&&s?.id===39&&s.uid===m.uid&&s.rank===9)a.chant={uid:s.uid,at:now};
}
export function forestCast(room,a,m,now){
  const reply=error=>room.send(a.name,{t:'forest_result',uid:m.uid,seq:m.seq,error});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.forestSeq||0))return;
  a.forestSeq=m.seq;
  const s=held(a,m),team=[...room.players.values()].filter(v=>v.active);
  if(!team.every(v=>v.forestReady)||!Number.isInteger(m.slot)||m.slot<0||m.slot>3||s?.id!==39||s.uid!==m.uid)return reply('全队需要使用支持灵木的版本');
  const rank=s.rank??1,f=forms[rank];
  if(!f)return reply('不能使用这枚灵木');
  if(rank<9){
    const p=m.p;
    if(!valid(p)||gap(a.p,p)>149||lineBlocked(room,p,p,now,10)||team.some(v=>gap(v.p,p)<18)||
       room.foes.some(e=>e.hp>0&&gap(e.p,p)<16)||(room.map.gates||[]).some(q=>gap(q,p)<20)||(room.map.sites||[]).some(q=>gap(q.p,p)<16))return reply('阵木落点已被占据');
    if([...room.scenery.values()].filter(t=>t.owner===a.name&&t.plant).length>=8)return reply('已有八棵阵木');
    const id=10000+(++room.serial);
    room.scenery.set(id,{p:[...p],kind:0,v:rank%3,hp:f[2],plant:rank,owner:a.name});room.map.obstacles.push([...p,8]);
    room.all({t:'forest_plant',id,rank,p,owner:a.name});return reply('');
  }
  if(!Number.isFinite(m.focus)||m.focus<0||m.focus>1)return reply('无效吟唱');
  const elapsed=a.chant?.uid===s.uid?Math.max(0,now-a.chant.at)/3000:0;
  const radius=70+470*Math.min(m.focus,elapsed,1);
  delete a.chant;
  const woke=[];
  for(const [id,t] of room.scenery){
    if(t.kind!==0||!(t.hp>0)||gap(t.p,a.p)>radius)continue;
    room.scenery.delete(id);
    room.map.obstacles=room.map.obstacles.filter(o=>o[0]!==t.p[0]||o[1]!==t.p[1]);
    room.forest.set(id,{...t,id,p:[...t.p],owner:a.name,due:now+250,face:1});
    woke.push(id);
  }
  if(!woke.length)return reply('吟唱圈内没有可唤醒的活树');
  room.all({t:'forest_wake',ids:woke,owner:a.name});reply('');
}
export function advanceForest(room,dt,now){
  const rows=[];
  for(const [id,w] of room.forest){
    const owner=room.players.get(w.owner);
    if(!owner?.active){room.forest.delete(id);continue;}
    let foe,reach=105;
    if(gap(w.p,owner.p)<185)for(const e of room.foes){const d=gap(w.p,e.p);if(e.hp>0&&d<=reach){reach=d;foe=e;}}
    const ang=id*2.4,ring=23+id%4*5;
    let dest=foe?[foe.p[0]+Math.cos(ang)*17,foe.p[1]+Math.sin(ang)*17]:[owner.p[0]+Math.cos(ang)*ring,owner.p[1]+Math.sin(ang)*ring];
    if(foe&&lineBlocked(room,dest,dest,now,6))dest=foe.p;
    const d=gap(w.p,dest);
    let strike=null;
    if(foe&&gap(w.p,foe.p)<=23&&d<=13&&!lineBlocked(room,w.p,foe.p,now,6)){
      if(w.due<=now){
        room.hitFoe(owner,foe,16);w.due=now+1250;strike=[...foe.p];w.face=foe.p[0]>=w.p[0]?1:-1;
        if(foe.hp>0)w.hp-=foe.boss?18:8;
      }
    }else if(d>=8){
      const aim=Math.atan2(dest[1]-w.p[1],dest[0]-w.p[0]),step=Math.min(d,76*dt);
      const side=id%2===0?1:-1;
      for(const off of [0,.48,-.48,.96,-.96,1.47,-1.47]){
        const q=[w.p[0]+step*Math.cos(aim+off*side),w.p[1]+step*Math.sin(aim+off*side)];
        if(valid(q)&&!lineBlocked(room,w.p,q,now,6)){if(Math.abs(q[0]-w.p[0])>.06)w.face=Math.sign(q[0]-w.p[0]);w.p=q;break;}
      }
    }
    if(w.hp<=0)room.forest.delete(id);
    rows.push([id,Math.round(w.p[0]),Math.round(w.p[1]),Math.max(0,w.hp),w.face,...(strike?[strike]:[])]);
  }
  return rows;
}
