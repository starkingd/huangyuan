import forms from '../../data/curtains.json' with {type:'json'};

const gap2=(a,b)=>(a[0]-b[0])**2+(a[1]-b[1])**2;
const cmp=(a,b)=>a[0]-b[0]||a[1]-b[1];
const side=(a,b,p)=>(b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0]);
const offset=(c,d,n)=>[c[0]+d[0]*n,c[1]+d[1]*n];
const valid=p=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite);
function supports(room,c,rank,now){
  if(rank<7)return [];
  const oct=new Map();let nearest;
  for(const map of [room.scenery,room.walls])for(const [key,obj] of map){
    if(!(obj.hp>0)||(map===room.scenery?obj.kind!==0&&obj.kind!==1:obj.until<=now))continue;
    const p=obj.p,d=gap2(p,c);if(d>forms[rank].reach**2)continue;
    const i=(Math.floor(Math.atan2(p[1]-c[1],p[0]-c[0])*4/Math.PI+.5)+8)%8;
    const old=rank===8?nearest:oct.get(i);
    if(old&&((d===old.d&&cmp(p,old.p)>=0)||(rank===8?d>old.d:d<old.d)))continue;
    const peg={map,key,obj,p:[...p],d};
    if(rank===8)nearest=peg;else oct.set(i,peg);
  }
  if(rank===8)return nearest?[nearest]:[];
  const pts=[...oct.values()].sort((a,b)=>cmp(a.p,b.p));let best=[],score=0;
  for(let i=0;i<pts.length;i++)for(let j=i+1;j<pts.length;j++){
    const a=pts[i].p,b=pts[j].p;
    if(rank===7){
      const d=gap2(a,b);
      if(d>=36**2&&d>score){best=[pts[i],pts[j]];score=d;}
      continue;
    }
    for(let k=j+1;k<pts.length;k++){
      const q=pts[k].p,area=Math.abs(side(a,b,q)),s=[side(a,b,c),side(b,q,c),side(q,a,c)];
      if(area>=512&&area>score&&(Math.min(...s)>.01||Math.max(...s)<-.01)){score=area;best=[pts[i],pts[j],pts[k]];}
    }
  }
  return best;
}
export function placeCurtain(room,a,m,now){
  const reply=error=>room.send(a.name,{t:'curtain_result',uid:m.uid,seq:m.seq,error});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.lastCurtain||0))return;
  a.lastCurtain=m.seq;
  const s=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;
  if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||s?.id!==11||s.uid!==m.uid||!forms[s.rank])return reply('未携带该暗幕');
  if(!valid(m.p)||gap2(m.p,a.p)>178**2||!Number.isFinite(m.angle)||Math.abs(m.angle)>3.142)return reply('起幕位置无效');
  const rank=s.rank,pins=supports(room,m.p,rank,now);
  if((rank>=7&&!pins.length)||!Array.isArray(m.pins)||pins.length!==m.pins.length||pins.some((v,i)=>!valid(m.pins[i])||gap2(v.p,m.pins[i])>.01))return reply('支点已经改变，请重新瞄准');
  a.curtain={rank,c:[...m.p],angle:m.angle,pins,born:now,end:now+1000*forms[rank].life};
  reply('');
}
export function cloth(a,now){
  const f=a.curtain;if(!f)return null;
  if(now>=f.end){delete a.curtain;return null;}
  const {rank,c,angle,pins}=f,r=forms[rank],d=[Math.cos(angle),Math.sin(angle)],t=[-d[1],d[0]];
  let edges=[];
  if([2,4,6].includes(rank)){
    const mid=rank===6?offset(a.p,d,r.offset):c;edges=[offset(mid,t,-r.half),offset(mid,t,r.half)];
  }else if(rank===3){
    for(const n of [-r.offset,r.offset]){const mid=offset(c,t,n);edges.push(offset(mid,d,-r.half),offset(mid,d,r.half));}
  }else if(rank===5)edges=[-r.half,-r.gap,r.gap,r.half].map(n=>offset(c,t,n));
  else{
    const live=pins.map(v=>{
      if(v.map.get(v.key)!==v.obj||v.obj.hp<=0||gap2(v.obj.p,v.p)>0)v.broken=true;
      return !v.broken;
    });
    if(rank===8&&live[0]){
      const b=angle+2*Math.PI*(now-f.born)/(1000*r.period);
      edges=[pins[0].p,offset(pins[0].p,[Math.cos(b),Math.sin(b)],r.arm)];
    }else if(rank!==8){
      for(let i=0;i<(rank===9?3:1);i++){const j=(i+1)%pins.length;if(live[i]&&live[j])edges.push(pins[i].p,pins[j].p);}
    }
  }
  if(!edges.length){delete a.curtain;return null;}
  return {rank,edges,left:(f.end-now)/1000,owner:a.name};
}
export function screened(eye,foot,views){
  if(gap2(eye,foot)<28**2)return false;
  for(const {rank,edges} of views)for(let i=0;i<edges.length;i+=2){
    const a=edges[i],b=edges[i+1],e=side(a,b,eye),f=side(a,b,foot);
    if(Math.abs(e)<.001||Math.abs(f)<.001||e*f>=0||(rank===4&&e>0))continue;
    const h=e/(e-f),u=(eye[0]+h*(foot[0]-eye[0])-a[0])*(b[0]-a[0])+(eye[1]+h*(foot[1]-eye[1])-a[1])*(b[1]-a[1]);
    if(u>=-.001&&u<=gap2(a,b)+.001)return true;
  }
  return false;
}
