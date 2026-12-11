import forms from '../../data/channels.json' with {type:'json'};
import {lineBlocked} from './buds.mjs';

const front=200;
const dot=(p,q)=>p[0]*q[0]+p[1]*q[1];
const minus=(a,b)=>[a[0]-b[0],a[1]-b[1]];
const along=(a,d,n)=>[a[0]+d[0]*n,a[1]+d[1]*n];
const inside=p=>p[0]>=10&&p[0]<2006&&p[1]>=10&&p[1]<1430;
function free(room,p,d,length,now,pad=0){
  const clear=n=>{const q=along(p,d,n);return inside(q)&&!lineBlocked(room,p,q,now,pad);};
  if(clear(length))return length;
  let lo=0,hi=length;
  while(hi-lo>.05){const mid=(lo+hi)/2;if(clear(mid))lo=mid;else hi=mid;}
  return Math.max(0,lo-.05);
}
export function placeChannel(room,a,m,now){
  const reply=error=>room.send(a.name,{t:'channel_result',uid:m.uid,seq:m.seq,error});
  if(!Number.isSafeInteger(m.seq)||m.seq<1||m.seq<=(a.channelSeq||0))return;
  a.channelSeq=m.seq;
  const s=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;
  if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||s?.id!==23||s.uid!==m.uid||!forms[s.rank])return reply('未携带这枚排浪');
  if(!Number.isFinite(m.angle)||Math.abs(m.angle)>Math.PI+.00001||a.lift||!inside(a.p)||lineBlocked(room,a.p,a.p,now,2))return reply('需要从空地向前开水路');
  const axis=[Math.cos(m.angle),Math.sin(m.angle)];
  a.channel={rank:s.rank,p:[...a.p],axis,side:[-axis[1],axis[0]],angle:m.angle,born:now,last:now,depth:0};
  reply('');
}
export function tickChannels(room,live,dt,now){
  const views=[];
  for(const a of live){
    const w=a.channel;if(!w)continue;
    const f=forms[w.rank],end=w.born+1000*f.life;
    const zOwner=dot(minus(a.p,w.p),w.side),steer=Math.abs(zOwner)>=8?-Math.sign(zOwner):0;
    const limit=free(room,w.p,w.axis,f.reach,now);
    let t=Math.max(w.last,now-dt*1000);
    const until=Math.min(now,end);
    while(t<until){
      const half=w.born+f.life*500,next=w.rank===8&&t<half?Math.min(until,half):until;
      const part=(next-t)/1000,old=Math.min(w.depth,limit);
      w.depth=Math.min(limit,old+part*front);
      for(const e of room.foes){
        if(!(e.hp>0))continue;
        const delta=minus(e.p,w.p),s=dot(delta,w.axis),z=dot(delta,w.side);
        if(s<0||s>w.depth||Math.abs(z)>f.width)continue;
        let d=w.side,dist;
        switch(w.rank){
          case 2:dist=f.width-z;break;
          case 3:d=w.axis;dist=-s;break;
          case 4:d=w.axis;dist=w.depth-s;break;
          case 5:dist=-z;break;
          case 6:d=w.axis;dist=z>=0?w.depth-s:-s;break;
          case 7:dist=steer?steer*f.width-z:0;break;
          case 8:d=w.axis;dist=t<half?w.depth-s:-s;break;
          case 9:dist=(z>=0?f.width:-f.width)-z;break;
        }
        const n=Math.min(Math.abs(dist),(part-Math.max(0,s-old)/front)*f.speed);
        if(n<=.00001||lineBlocked(room,along(w.p,w.axis,s),e.p,now))continue;
        if(dist<0)d=[-d[0],-d[1]];
        e.p=along(e.p,d,free(room,e.p,d,n,now,7));
      }
      t=next;
    }
    w.last=now;
    if(now>=end){delete a.channel;continue;}
    views.push([w.rank,...w.p,w.angle,w.depth,(end-now)/1000,steer]);
  }
  return views;
}
