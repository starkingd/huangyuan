import forms from '../../data/seats.json' with {type:'json'};

const dist=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const direction=(a,b)=>{const n=dist(a,b)||1;return [(b[0]-a[0])/n,(b[1]-a[1])/n];};
const offset=(a,dir,d)=>[a[0]+dir[0]*d,a[1]+dir[1]*d];

export function seatAction(room,a,m,now){
  const reply=error=>room.send(a.name,{t:'seats_result',uid:m.uid,seq:m.seq,error});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.lastSeat||0))return;
  a.lastSeat=m.seq;
  const item=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;
  if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||item?.id!==37||item.uid!==m.uid||!forms[item.rank])return reply('未携带这枚斥界');
  const p=m.p,rank=item.rank,{r,d}=forms[rank];
  if(!Array.isArray(p)||p.length!==2||!p.every(Number.isFinite)||dist(a.p,p)>149)return reply('瞄准位置已超出范围');
  const nearby=(p,r)=>room.foes.filter(e=>e.hp>0&&dist(e.p,p)<=r).sort((e,f)=>dist(e.p,p)-dist(f.p,p)||e.id-f.id);
  const solid=p=>p[0]<10||p[1]<10||p[0]>=2006||p[1]>=1430||
    room.map.obstacles.some(o=>o[2]>0&&dist(o,p)<o[2]+7)||
    [...room.walls.values()].some(w=>w.hp>0&&w.until>now&&w.p.every((v,k)=>p[k]>=v-13&&p[k]<v+13));
  const pick=nearby(p,r),e=pick[0];
  if(!e)return reply('原来的目标已不在准星内');
  const src=e.p,dir=direction(a.p,src),rows=[];
  let to;
  switch(rank){
    case 2:to=offset(src,dir,d);break;
    case 3:{
      const side=[-dir[1],dir[0]],z=(p[0]-src[0])*side[0]+(p[1]-src[1])*side[1];
      if(Math.abs(z)<2)return reply('准星太靠近中线');
      to=offset(src,side,d*Math.sign(z));break;
    }
    case 4:
      if(dist(src,a.p)<d+12)return reply('接引落点太近');
      to=offset(src,dir,-d);break;
    case 5:{
      let crossed=false;
      for(let k=4;k<=d;k+=4){
        const q=offset(src,dir,k);
        if(solid(q))crossed=true;else if(crossed){to=q;break;}
      }
      if(!to)return reply('目标身后没有实槛');
      break;
    }
    case 6:
      if(dist(src,p)<d)return reply('镜心太近');
      to=[2*p[0]-src[0],2*p[1]-src[1]];break;
    case 7:
      to=e.home;
      if(dist(src,to)<32||dist(src,to)>d)return reply('目标离出生点的距离不符');
      break;
    case 8:case 9:{
      const others=(rank===8?pick:nearby(a.p,d)).filter(f=>f!==e),b=others[0];
      if(!b||rank===8&&others.length!==1||dist(src,b.p)<12)return reply('两端不再满足换位条件');
      to=rank===9?b.p:offset(src,direction(b.p,src),d);
      rows.push([b,rank===9?src:offset(b.p,direction(src,b.p),d)]);
      break;
    }
  }
  rows.unshift([e,to]);
  if(!Array.isArray(m.seen)||rows.length!==m.seen.length||rows.some(([f],i)=>f.id!==m.seen[i]))return reply('目标已改变，请重新瞄准');
  for(const [f,q] of rows){
    if(dist(f.p,q)<1||solid(q)||[...room.players.values()].some(v=>v.active&&dist(v.p,q)<12)||
      room.foes.some(v=>v.hp>0&&!m.seen.includes(v.id)&&dist(v.p,q)<12))return reply('有落点被占，未迁移');
  }
  const fx=rows.map(([f,q])=>[f.id,...f.p,...q]);
  for(const [f,q] of rows)f.p=[...q];
  room.all({t:'seats_fx',rows:fx});
  reply('');
}
