import crops from '../../data/buds.json' with {type:'json'};

const gap=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const valid=p=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite);

export function lineBlocked(room,p,q,now,pad=0){
  const dx=q[0]-p[0],dy=q[1]-p[1],len2=dx*dx+dy*dy;
  for(const [x,y,r] of room.map.obstacles||[]){
    if(!(r>0))continue;
    const t=len2?Math.max(0,Math.min(1,((x-p[0])*dx+(y-p[1])*dy)/len2)):0;
    if(Math.hypot(x-p[0]-t*dx,y-p[1]-t*dy)<r+pad)return true;
  }
  for(const wall of room.walls.values()){
    if(wall.until<=now)continue;
    let from=0,to=1;
    for(let i=0;i<2;i++){
      const lo=wall.p[i]-6-pad,hi=wall.p[i]+6+pad,d=q[i]-p[i];
      if(!d){if(p[i]<lo||p[i]>=hi){to=-1;break;}continue;}
      const a=(lo-p[i])/d,b=(hi-p[i])/d;
      from=Math.max(from,Math.min(a,b));to=Math.min(to,Math.max(a,b));
    }
    if(from<=to)return true;
  }
  return false;
}

function publish(room,b,now){
  const r=crops[b.rank-1],ttl=r.life-(now-b.born)/1000;
  if(ttl<=0||b.picked>=(r.regrow||r.second?2:1)){
    room.buds.delete(b.id);
    room.all({t:'bud_state',id:b.id,gone:true});
  }else room.all({t:'bud_state',id:b.id,p:b.p,rank:b.rank,ttl,picked:b.picked,used:b.used,cut:b.cut});
}

export function expireBuds(room,now){
  for(const b of room.buds.values())if(now>=b.born+1000*crops[b.rank-1].life)publish(room,b,now);
}

export function budAction(room,a,m,now){
  if(m.t==='bud_plant'){
    const item=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;
    const reply=error=>room.send(a.name,{t:'bud_result',uid:m.uid,error});
    if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||item?.id!==30||item.uid!==m.uid)return reply('此槽未携带芽灯');
    const rank=item.rank??1;
    if(!Number.isInteger(rank)||rank<1||rank>9||!valid(m.p)||gap(a.p,m.p)>150||
      m.p[0]<10||m.p[1]<10||m.p[0]>=2006||m.p[1]>=1430||lineBlocked(room,m.p,m.p,now,4))return reply('芽灯需要范围内的空地');
    if(room.buds.size>=48||(a.budAfter??0)>now)return reply('种植过于密集，请稍后再试');
    a.budAfter=now+100;
    const b={id:++room.serial,p:[...m.p],rank,born:now,picked:0,used:0};
    room.buds.set(b.id,b);reply('');publish(room,b,now);return;
  }
  const b=room.buds.get(m.id);
  const reply=(heal=0,reason='')=>room.send(a.name,{t:'bud_receipt',id:m.id,heal,reason});
  if(!b)return reply(0,'果实已经摘完或枯萎');
  if(!Number.isFinite(m.hp)||!Number.isFinite(m.max_hp)||m.hp<=0||m.max_hp<=m.hp||m.max_hp>10000)return reply(0,'当前生命无法采收');
  const r=crops[b.rank-1],age=(now-b.born)/1000;
  if(age<r.ripe||age>=r.life)return reply(0,'果实未熟或已经枯萎');
  if(r.threshold&&m.hp>m.max_hp*r.threshold)return reply(0,'只有重伤者能摘这颗果');
  const d=gap(b.p,a.p);
  let reaches=d>=(r.inner??0)&&d<=r.reach&&!lineBlocked(room,b.p,a.p,now);
  if(!reaches&&r.tree_hop&&d<=r.tree_hop+r.shade){
    reaches=[...room.scenery.values()].some(s=>s.kind===0&&s.hp>0&&gap(s.p,b.p)<=r.tree_hop&&gap(s.p,a.p)<=r.shade);
  }
  if(!reaches)return reply(0,'采收路线受阻或距离不合适');
  if(r.threat&&!room.foes.some(e=>e.hp>0&&gap(e.p,b.p)<=r.threat))return reply(0,'敌人离开，花瓣已合拢');
  const available=1+Number(Boolean((r.second&&age>=r.second)||(r.regrow&&b.cut!==undefined&&age>=b.cut+r.regrow)))-b.picked;
  if(available<=0)return reply(0,'下一颗果尚未成熟');
  const amount=r.peak?r.heal+Math.floor(r.bonus*Math.min(1,age/r.peak)**2):r.heal-b.used;
  const count=Math.min(available,Math.ceil((m.max_hp-m.hp)/amount)),heal=Math.min(m.max_hp-m.hp,count*amount);
  if(r.regrow)b.cut=age;
  if(r.reserve){b.used+=heal;if(r.heal-b.used<0.00001)b.picked=1;}
  else b.picked+=count;
  reply(heal);
  publish(room,b,now);
}
