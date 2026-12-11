const key=p=>p.join(',');
const grid=p=>Array.isArray(p)&&p.length===2&&p.every(v=>Number.isInteger(v/12));
const delta=(p,q)=>Math.hypot(p[0]-q[0],p[1]-q[1]);
const add=(p,dx,dy)=>[p[0]+dx*12,p[1]+dy*12];
const faces=[[1,0],[-1,0],[0,1],[0,-1]];
export function sowRoomSwords(world,owner,points,power,landed,now,rain=false){
  const firstBlade=(world.bladeSerial??0)+1;
  world.bladeSerial=firstBlade+points.length-1;
  points.forEach((p,i)=>world.swords.push({id:firstBlade+i,p,until:now+15000+(landed?0:420+i*45)}));
  world.all({t:'sow',owner,points,power,landed,firstBlade,rain});
}
export function forgeAction(world,a,m,now){
  const reply=error=>world.send(a.name,{t:'forge_result',uid:m.uid,seq:m.seq,error});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.forgeSeq||0))return;
  a.forgeSeq=m.seq;
  const item=m.slot===3?a.sealed:[...a.bag.values()].find(v=>v.owner===a.name&&v.item?.uid===m.uid)?.item;
  if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||!item||item.uid!==m.uid||item.id!==29||!(item.rank>=2&&item.rank<=9))return reply('未携带这枚铁幕刻印');
  const rank=item.rank, live=w=>w?.metal&&w.hp>0&&w.until>now&&w.owner===a.name;
  const own=[...world.walls.values()].filter(w=>live(w)&&w.forge===m.uid);
  const at=p=>world.walls.get(key(p));
  if(m.op==='build'){
    if(own.length||!grid(m.p)||delta(a.p,m.p)>157||![[1,0],[0,1]].some(u=>Array.isArray(m.axis)&&u.every((v,i)=>v===m.axis[i])))return reply('已有本印铁板，或落点无效');
    const cells=[-2,-1,0,1,2].map(n=>add(m.p,n*m.axis[0],n*m.axis[1]));
    const inside=(p,q,r)=>p.every((v,i)=>q[i]>=v-6-r&&q[i]<v+6+r);
    const blocked=p=>p[0]<20||p[0]>1996||p[1]<20||p[1]>1420||(world.map.obstacles||[]).some(q=>q[2]>0&&inside(p,q,q[2]))||
      world.map.gates.some(q=>inside(p,q,23))||world.foes.some(e=>e.hp>0&&inside(p,e.p,8))||[...world.players.values()].some(b=>b.active&&inside(p,b.p,12));
    if(cells.some(blocked)||world.walls.size+cells.filter(p=>!at(p)).length>160)return reply('铁板位置被占或场上墙格已满');
    for(const p of cells){
      const w={p,hp:24,max:24,color:'e7cf79',metal:true,owner:a.name,forge:m.uid,permanent:false,until:now+11000};
      world.walls.set(key(p),w);world.all({t:'wall',fresh:true,...w,life:11});
    }
    return reply('');
  }
  if(m.op!=='draw'||!own.length||!Number.isFinite(m.power))return reply('没有可化剑的铁板');
  const seed=grid(m.seed)?at(m.seed):null;
  if(m.seed!=null&&(!own.includes(seed)||delta(a.p,seed.p)>157))return reply('所选铁板已经变动或离得太远');
  if([2,3,5,8].includes(rank)&&!seed)return reply('瞄准本印仍在场的铁板');
  let cells=[];
  switch(rank){
    case 2:cells=[seed];break;
    case 3:cells=own.filter(w=>delta(w.p,seed.p)<=12);break;
    case 4:cells=own.filter(w=>w.hp<w.max);break;
    case 5:cells=own.filter(w=>w!==seed);break;
    case 6:cells=own.filter(w=>delta(w.p,a.p)<=34);break;
    case 7:cells=own.filter(w=>world.foes.some(e=>e.hp>0&&delta(w.p,e.p)<=22));break;
    case 8:
      for(const [dx,dy] of [[1,0],[0,1]]){
        const line=[seed];
        for(const sign of [-1,1]){
          let p=seed.p;
          for(;;){p=add(p,dx*sign,dy*sign);const w=at(p);if(!live(w))break;line.push(w);}
        }
        if(line.length>cells.length)cells=line;
      }
      break;
    case 9:
      if(!seed)cells=own;
      else{
        const seen=new Set([seed]);cells=[seed];
        for(let i=0;i<cells.length;i++)for(const [dx,dy] of faces){
          const w=at(add(cells[i].p,dx,dy));if(live(w)&&!seen.has(w)){seen.add(w);cells.push(w);}
        }
      }
  }
  world.swords=world.swords.filter(s=>s.until>now);
  if(!cells.length||world.swords.length+cells.length>264)return reply('此时无法化剑，铁墙仍然保留');
  for(const w of cells)world.chip(w,w.hp);
  sowRoomSwords(world,a.name,cells.map(w=>w.p),Math.max(.1,Math.min(40,m.power)),true,now);
  reply('');
}
