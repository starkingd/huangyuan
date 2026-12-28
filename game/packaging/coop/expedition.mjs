import {budAction,expireBuds,lineBlocked} from './buds.mjs';
import cinders from '../../data/cinders.json' with {type:'json'};
import coils from '../../data/storm_coils.json' with {type:'json'};
import faces from '../../data/borrowed_faces.json' with {type:'json'};
import {placeSpring,reportWater,tickSprings} from './springs.mjs';
import {placeChannel,tickChannels} from './channels.mjs';
import {claim,woundTicket} from './blood-contracts.mjs';
import {forgeAction,sowRoomSwords} from './forge.mjs';
import {leaveLight,spendLight,lightOnHit,extinguish} from './vigils.mjs';
import {placeWard,clearWard,blockWithEarth} from './earth.mjs';
import {beginForest,forestCast,advanceForest} from './forest.mjs';
import {seatAction} from './seats.mjs';
import {passageAction,tickPassage} from './passages.mjs';
import {placeCurtain,cloth,screened} from './curtains.mjs';
import needles from '../../data/needles.json' with {type:'json'};
const tags = ['金','木','水','火','土','风','雷','明','暗','血','空间','时间'];
const pick = a => a[Math.floor(Math.random()*a.length)];
const distance = (a,b) => Math.hypot(a[0]-b[0],a[1]-b[1]);
const near = (a,b,r) => distance(a,b)<=r;
const validPos = p => Array.isArray(p) && p.length===2 && p.every(Number.isFinite);
const validMoveSpeed = speed => Number.isFinite(speed) && speed>0 && speed<=4096;
const carries = (p,id,rank) => {
  const fits=s=>s?.id===id&&(s.rank??1)===rank;
  return fits(p.sealed)||[...p.bag.values()].some(e=>fits(e.item));
};
const effectPoints = new Map([['grove',[2,18]],['grove_path',[4,18]],['circuit',[3,3]],['sun_lock',[2,2]],['blood_debt',[2,2]],['undertow',[2,2]],['borrow_dawn',[1,1]],['stoop',[1,1]],['afterlight',[1,1]],['mountain',[2,2]],['bolt_step',[2,2]],['borrow_wind',[2,2]]]);
export function validSeal(s) {
  return s && /^[a-zA-Z0-9_-]{1,80}$/.test(s.uid) && Number.isInteger(s.id) && s.id>=3 && s.id<2048 &&
    ['rank','root','node','wear'].every(k=>s[k]===undefined || (Number.isInteger(s[k]) && s[k]>=0 && s[k]<2048)) &&
    (s.rank??1)>=1 && (s.rank??1)<=9;
}

export class Expedition {
  constructor(map, members, send, deliver, now=Date.now()) {
    this.map={...map,obstacles:[...(map.obstacles||[])]}; this.send=send; this.deliver=deliver; this.end=now+300000;
    this.scenery=new Map((map.scenery||[]).map(([id,x,y,kind,v])=>[id,{p:[x,y],kind,v,hp:kind===0?60:kind===1?90:null}]));
    this.players=new Map(); this.drops=new Map(); this.opened=new Set(); this.serial=0;this.walls=new Map();this.swords=[];
    this.foes=map.foes.map(e=>({...e,p:[...e.p],home:e.p,next:0}));
    this.buds=new Map();
    this.forest=new Map();
    this.waterFlows=[];
    for (const [name,items,sealed] of members) {
      const p={name,p:[...map.spawn],bag:new Map(),sealed,folds:new Map(),foldReady:new Map(),active:true,kills:0,nextMove:now-300,gateAt:0};
      this.players.set(name,p);
      for (const s of items) this.gear(p,s,name);
    }
  }
  gear(p,item,owner) {
    const id=++this.serial;
    p.bag.set(id,{id,item,owner});
  }
  all(m) { for(const p of this.players.values()) if(p.active) this.send(p.name,m); }
  hitFoe(a,e,amount){
    if(e.hp<=0||!(amount>0))return 0;
    this.reveal(a);
    const lost=Math.min(e.hp,1500,amount);
    e.hp-=lost;
    if(e.hp===0){
      a.kills++;
      this.all({t:'kill',id:e.id,p:e.p,killer:a.name,mana:e.boss?0:1+Math.floor(Math.random()*5)});
      if(e.boss) for(let i=0;i<2;i++) {
        this.ground({id:++this.serial,item:{...pick(this.map.boss),uid:crypto.randomUUID()},owner:''},e.p);
      } else if(Math.random()<0.10) this.ground({id:++this.serial,shard:pick(tags)},e.p);
    }
    return lost;
  }
  ground(entry,p) {
    entry.p=[...p]; this.drops.set(entry.id,entry);
    this.all({t:'drop',entry});
  }
  hitProp(id,prop,amount){
    prop.hp=Math.max(0,prop.hp-Math.min(500,amount));
    if(!prop.hp){
      this.scenery.delete(id);
      this.map.obstacles=this.map.obstacles.filter(o=>!near(o,prop.p,0));
    }
    this.all({t:'prop_hp',id,hp:prop.hp});
  }
  act(name,m,now=Date.now()) {
    const a=this.players.get(name);
    if(!a?.active) return;
    if(m.t==='move' && validPos(m.p)){
      if(m.p[0]<0||m.p[0]>2016||m.p[1]<0||m.p[1]>1440) return;
      // Blink and flight deliberately permit larger displacements than walking.
      if(distance(a.p,m.p)>480+0.4*Math.min(1000,now-a.nextMove)) return;
      a.p=m.p; a.nextMove=now;
      if(m.water)reportWater(this,a,m.water,now);
      a.aim=validPos(m.aim)&&a.dragon>now?m.aim:null;
      if(a.aim && validMoveSpeed(m.moveSpeed))a.aim=[...a.aim,m.moveSpeed];
      a.lift=Number.isInteger(m.lift)?Math.max(0,Math.min(10,m.lift)):0;
      a.wings=a.lift>0&&m.wings===true;
      a.shade=!a.lift&&Number.isInteger(m.shade)&&Math.abs(m.shade)<=180?m.shade:null;
      const nextVeils=new Map();
      for(const v of (Array.isArray(m.veils)?m.veils.slice(0,12):[])){
        if(!Array.isArray(v)||v.length!==5||!v.every(Number.isFinite))continue;
        const [id,x,y,r,ttl]=v,old=a.veils?.get(id);
        if(!Number.isSafeInteger(id)||id<=0||(!old&&id<=(a.veilHigh||0))||!near(a.p,[x,y],450)||r<=0||r>150||ttl<=0||ttl>3.001)continue;
        a.veilHigh=Math.max(id,a.veilHigh||0);
        const end=Math.min(old?.[4]??Infinity,now+ttl*1000);
        if(end>now)nextVeils.set(id,[name,x,y,old?.[3]??r,end]);
      }
      if(Array.isArray(m.veils))a.veils=nextVeils;
      a.brace=!a.lift&&!a.guise&&Array.isArray(m.brace)&&m.brace.length===2&&m.brace.every(Number.isInteger)&&Math.abs(m.brace[0])<=180&&m.brace[1]>=0&&m.brace[1]<=4?m.brace:null;
      a.zones=Array.isArray(m.z)?m.z.slice(0,12).filter(z=>Array.isArray(z)&&z.length===5&&z.every(Number.isFinite)&&z[2]>0&&z[2]<=150&&near(a.p,z,450)):[];
      if(a.passage&&distance(a.p,a.passage.from)>2){
        this.send(name,{t:'passage_reply',op:'land',seq:a.passage.seq,error:'起渡期间发生移动'});
        delete a.passage;
      }
    } else if(m.t==='void_pulse'){
      const held=s=>s?.id===37&&s.uid===m.uid&&s.node===2&&s.rank===m.rank;
      if(!(held(a.sealed)||[...a.bag.values()].some(e=>held(e.item)))||!Number.isInteger(m.rank)||m.rank<6||m.rank>9||
        !Number.isSafeInteger(m.seq)||m.seq<1||!validPos(m.p)||m.p[0]<0||m.p[0]>2016||m.p[1]<0||m.p[1]>1440||!Number.isFinite(m.r)||m.r<36||m.r>140||
        !Number.isFinite(m.damage)||m.damage<=0||m.damage>1500||now<(a.voidAt??0))return;
      const prev=a.voidBall;
      if(prev&&m.seq<prev.seq)return;
      if(prev?.seq===m.seq){
        if(prev.uid!==m.uid||!near(prev.p,m.p,20+.22*Math.max(0,now-prev.time)))return;
      }else if(!near(a.p,m.p,190))return;
      a.voidBall={uid:m.uid,seq:m.seq,p:m.p,time:now};
      a.voidAt=now+420;
      let growth=0;
      for(const e of this.foes){
        const d=distance(m.p,e.p);
        if(d>m.r)continue;
        if(e.hp<=0){if(!e.consumed){e.consumed=true;growth+=4;}continue;}
        const k=d?Math.min(1,(e.boss?9:24)/d):0;
        const q=e.p.map((v,i)=>v+(m.p[i]-v)*k);
        if(!lineBlocked(this,e.p,q,now,5))e.p=q;
        this.hitFoe(a,e,m.damage);
      }
      if(m.rank>=7){
        for(const [id,prop] of this.scenery){
          if(!(prop.hp>0)||!near(prop.p,m.p,m.r))continue;
          this.hitProp(id,prop,m.damage);
          if(prop.hp===0)growth+=6;
        }
        for(const w of this.walls.values())if(w.until>now&&near(w.p,m.p,m.r)){
          this.chip(w,m.damage);
          if(w.hp<=0)growth+=6;
        }
      }
      this.all({t:'void_wave',name,seq:m.seq,p:m.p,r:m.r,growth});
    } else if(m.t==='forest_ready'){
      a.forestReady=true;
    } else if(m.t==='forest_chant'){
      beginForest(a,m,now);
    } else if(m.t==='forest'){
      forestCast(this,a,m,now);
    } else if(m.t==='earth_ready'){
      a.earthReady=true;
    } else if(m.t==='earth'){
      placeWard(this,a,m,now);
    } else if(m.t==='vigil_ready'){
      a.vigilReady=true;
    } else if(m.t==='vigil'){
      leaveLight(this,a,m,now);
    } else if(m.t==='vigil_spent'){
      spendLight(this,a,m,now);
    } else if(m.t==='contract'){
      claim(this,a,m,now);
    } else if(m.t==='channel'){
      placeChannel(this,a,m,now);
    } else if(m.t==='spring'){
      placeSpring(this,a,m,now);
    } else if(m.t==='curtain'){
      placeCurtain(this,a,m,now);
    } else if(m.t==='passage'){
      passageAction(this,a,m,now);
    } else if(m.t==='seats'){
      seatAction(this,a,m,now);
    } else if(m.t==='needle'){
      this.needle(a,m,now);
    } else if(m.t==='bud_plant'||m.t==='bud_pick'){
      budAction(this,a,m,now);
    } else if(m.t==='fold' && Number.isInteger(m.slot) && m.slot>=0 && m.slot<4 && typeof m.uid==='string'){
      const gate=a.folds.get(m.slot),matches=s=>s?.id===13 && s.rank===9 && s.uid===m.uid;
      const deny=message=>this.send(name,{t:'fold_denied',op:m.op,slot:m.slot,uid:m.uid,message});
      if(m.op==='close'){if(gate?.uid===m.uid)a.folds.delete(m.slot);return;}
      if(!(m.slot===3?matches(a.sealed):[...a.bag.values()].some(e=>e.owner===name&&matches(e.item))))return deny('此槽未携带归门');
      if(m.op==='mark'){
        if(!validPos(m.p) || !near(a.p,m.p,1))return deny('位置未同步，请重试立门');
        if((a.foldReady.get(m.uid)||0)>now || [...a.folds.values()].some(g=>g.uid===m.uid))return deny('门已立下或仍在冷却');
        a.folds.set(m.slot,{uid:m.uid,p:[...a.p]});return;
      }
      if(m.op!=='back' || gate?.uid!==m.uid)return deny('归门已关闭');
      if(this.foes.some(e=>e.hp>0&&distance(e.p,gate.p)<12) || [...this.walls.values()].some(w=>w.until>now&&w.p.every((x,i)=>gate.p[i]>=x-13&&gate.p[i]<x+13)))return deny('门址被占，暂不能回门');
      a.p=[...gate.p];a.nextMove=now;a.gateAt=0;a.folds.delete(m.slot);
      a.foldReady.set(m.uid,now+20000);
      this.send(name,{t:'folded',slot:m.slot,uid:m.uid,p:a.p});
    } else if(m.t==='cast' && validPos(m.p) && near(a.p,m.p,480) && /^[0-9a-f]{6}$/i.test(m.color)){
      const fx={t:'fx',from:a.p,p:m.p,color:m.color};
      if(m.coil!==undefined){
        if(!Array.isArray(m.coil)||m.coil.length!==2||m.coal!==undefined)return;
        const [rank,id]=m.coil;
        if(!Number.isInteger(rank)||!coils[rank]||!Number.isSafeInteger(id)||id<=(a.lastCoil??0)||!carries(a,31,rank)||!near(a.p,m.p,170))return;
        a.coils??=new Map();
        for(const [k,c] of a.coils)if(c.end<=now)a.coils.delete(k);
        if(a.coils.size>=48)return;
        a.lastCoil=id;a.coils.set(id,{p:[...m.p],rank,end:now+1000*coils[rank][2]});
        fx.coil=m.coil;fx.owner=name;
      }
      if(m.coal!==undefined){
        if(!Array.isArray(m.coal)||m.coal.length!==2)return;
        const [rank,id]=m.coal;
        if(!Number.isInteger(rank)||rank<1||rank>9||!Number.isSafeInteger(id)||id<=(a.lastCoal??0)||!carries(a,22,rank)||!near(a.p,m.p,170))return;
        a.coals??=new Map();
        for(const [k,c] of a.coals)if(c.end<=now)a.coals.delete(k);
        if(a.coals.size>=48)return;
        a.lastCoal=id;a.coals.set(id,{p:[...m.p],rank,end:now+1000*cinders[rank-1][3]});
        fx.coal=m.coal;fx.owner=name;
      }
      if(Number.isInteger(m.tide)&&m.tide>=1&&m.tide<=8&&carries(a,5,m.tide)&&validPos(m.source)&&near(a.p,m.source,80)&&near(m.source,m.p,145)){
        fx.from=m.source;fx.tide=m.tide;
        a.tideEnd=now+2200;
      }
      if(Array.isArray(m.sparks) && m.sparks.length>=1 && m.sparks.length<=5 && m.sparks.every(v=>
        Array.isArray(v) && v.length===4 && v.every(Number.isFinite) && Math.abs(v[0])<=3.142 && Math.abs(v[3])<=3.142 &&
        v[1]>=12 && v[1]<=260 && v[2]>=0 && v[2]<=Math.min(148,v[1]))) {fx.sparks=m.sparks;fx.seeks=m.seeks===true;fx.heat=Number.isFinite(m.heat)?Math.max(0,Math.min(1,m.heat)):0;}
      if(Array.isArray(m.links) && m.links.length>=1 && m.links.length<=3 && m.links.every((v,i)=>
        Array.isArray(v) && v.length===3 && v.every(Number.isFinite) && v[2]>=0 && v[2]<=96 &&
        near(v,i?m.links[i-1]:m.p,i?112.01:36.01))) fx.links=m.links;
      for(const p of this.players.values())if(p.active&&p!==a)this.send(p.name,fx);
    } else if(m.t==='shift'){
      const e=this.foes[m.id];
      if(e?.hp && validPos(m.p) && near(a.p,e.p,320) && near(e.p,m.p,48))e.p=m.p;
    } else if(m.t==='guise'){
      const item=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===name&&e.item.uid===m.uid)?.item;
      const legal=Number.isInteger(m.slot)&&m.slot>=0&&m.slot<=3&&item?.uid===m.uid&&item?.id===24&&Number.isInteger(item.rank)&&faces[item.rank];
      const rank=item?.rank;
      const form=legal?this.copyForm(a,m,rank,now):null,valid=!!form;
      this.send(name,{t:'guise_result',uid:m.uid,error:valid?'':'无法借用该目标的外形'});
      if(!valid)return;
      const wild=rank===9,span=faces[rank][2];
      const mask={rank,foot:[...a.p],ref:[4,7].includes(rank)?m.ref:-1,seen:[]};
      if(rank>=8){
        const live=[...this.players.values()].filter(p=>p.active);
        const screens=live.map(p=>cloth(p,now)).filter(Boolean);
        const veiled=live.some(p=>[...(p.veils?.values()||[])].some(([,x,y,r,until])=>until>now&&distance([x,y],a.p)<r));
        mask.seen=this.foes.filter(e=>e.hp>0&&(rank===8||e.boss)&&near(e.p,a.p,145)&&(!veiled||distance(e.p,a.p)<28)&&!screened(e.p,a.p,screens)&&!lineBlocked(this,e.p,a.p,now)).map(e=>e.id);
      }
      a.guise={...mask,family:form.species??form.kind,wild,until:now+span*1000};
      this.all({t:'guise_changed',name,form:{...form,wild},mask,span});
    } else if(m.t==='reveal'){
      this.reveal(a);
    } else if(m.t==='apex_fx'){
      const size=m.art==='wind_bend'?[4,4]:m.art==='coil_wire'?[2,3]:effectPoints.get(m.art),pts=m.points;
      if(!size||!Array.isArray(pts)||pts.length<size[0]||pts.length>size[1]||(['grove','grove_path'].includes(m.art)&&pts.length%2)||
        !pts.every(p=>validPos(p)&&near(a.p,p,490)))return;
      const fx={t:'apex_fx',art:m.art,points:pts,stack:Number.isInteger(m.stack)?Math.min(3,Math.max(0,m.stack)):0};
      if(m.art==='wind_bend'){
        if(![8,9].includes(m.stack)||!carries(a,8,m.stack)||!near(a.p,pts[1],120)||
          !near(pts[0],pts[1],19)||!near(pts[2],pts[1],19)||!near(pts[3],pts[1],29)||
          !lineBlocked(this,pts[1],pts[3],now,1))return;
        fx.stack=m.stack;
      }
      if(m.coil!==undefined||m.art==='coil_wire'){
        const c=a.coils?.get(m.coil);
        if(!c||c.end+300<now||!['circuit','coil_wire'].includes(m.art))return;
        const wire=m.art==='coil_wire',r=c.rank;
        if(wire?(r>=6&&!(r===9&&pts.length===2)):(r<6||m.stack!==r))return;
        if(!near(c.p,pts[r===5?1:0],1)||pts.some(p=>!near(c.p,p,coils[r][3]+1)))return;
        if(!wire)fx.stack=r;
        fx.owner=name;fx.coil=m.coil;a.coils.delete(m.coil);
      }
      if(m.art==='bolt_step'&&(!Number.isInteger(m.stack)||m.stack<2||m.stack>9||!carries(a,32,m.stack)||distance(pts[0],pts[1])>124))return;
      if(m.art==='bolt_step'&&m.blade!==undefined){
        if(m.stack!==9||!Number.isSafeInteger(m.blade)||m.blade<=0||!near(pts[0],pts[1],76.01)||!near(a.p,pts[0],124))return;
        const i=this.swords.findIndex(s=>s.id===m.blade&&s.until>now&&s.until-15000<=now&&near(s.p,pts[1],.01));
        if(i<0)return;
        this.swords.splice(i,1);
        this.all({t:'bolt_blade',id:m.blade});
      }
      if(m.art==='borrow_wind'){
        if(!Number.isInteger(m.stack)||m.stack<2||m.stack>9||!carries(a,17,m.stack)||!(a.windMiss+1000>=now)||!near(a.p,pts[1],80))return;
        delete a.windMiss;
      }
      if(m.art==='grove_path'){
        if(!Number.isInteger(m.stack)||m.stack<2||m.stack>8||!carries(a,7,m.stack))return;
        fx.stack=m.stack;
      }
      if(m.art==='undertow'&&carries(a,5,9))a.tideEnd=now+2200;
      for(const p of this.players.values()) if(p.active&&p!==a)this.send(p.name,fx);
    } else if(m.t==='cinder_fx'&&validPos(m.p)&&Number.isFinite(m.r)&&m.r>0&&m.r<=96){
      const fx={t:'cinder_fx',p:m.p,r:m.r,owner:name};
      if(m.coal!==undefined){
        const source=a.coals?.get(m.coal);
        if(!source||source.end+300<now||!near(source.p,m.p,1)||m.r!==cinders[source.rank-1][1])return;
        a.coals.delete(m.coal);fx.coal=m.coal;
        if(source.rank>=8)fx.kiln=Math.min(1,Math.max(0,(now-source.end+1000*cinders[source.rank-1][3])/3000));
        if(Array.isArray(m.wicks)){
          fx.wicks=[];
          for(const id of new Set(m.wicks.slice(0,48))){
            const dest=a.coals.get(id);
            if(dest&&dest.end>=now&&(source.rank===9||dest.rank===8)&&near(source.p,dest.p,96.001)&&!lineBlocked(this,source.p,dest.p,now))
              fx.wicks.push([...dest.p,id]);
          }
        }
      }
      for(const p of this.players.values())if(p.active&&p!==a)this.send(p.name,fx);
    } else if(m.t==='prop_hit'){
      const prop=this.scenery.get(m.id);
      if(!prop||!(prop.hp>0)||!Number.isFinite(m.amount)||m.amount<=0||!near(a.p,prop.p,m.hand?31:490))return;
      if(m.hand){if((a.handAt||0)>now)return;a.handAt=now+550;}
      this.reveal(a);
      this.hitProp(m.id,prop,m.hand?15:m.amount);
    } else if(m.t==='shutter'){
      this.shutter(a,m,now);
    } else if(m.t==='wall' && validPos(m.p) && near(a.p,m.p,200) && this.walls.size<160 && /^[0-9a-f]{6}$/i.test(m.color)){
      const p=m.p.map(v=>Math.round(v/12)*12),k=p.join(',');
      if([...this.players.values()].some(v=>v.active&&near(v.p,p,15)))return;
      const hp=m.split?18:24;
      const forge=m.metal && typeof m.forge==='string' && /^[a-zA-Z0-9_-]{1,80}$/.test(m.forge)?m.forge:'';
      if(forge){
        const held=s=>s?.uid===forge&&s.id===29&&s.rank===9;
        if(!held(a.sealed)&&![...a.bag.values()].some(e=>e.owner===name&&held(e.item)))return;
      }
      this.walls.set(k,{p,hp,max:hp,color:m.color,metal:!!m.metal,owner:name,forge,permanent:!m.metal,until:m.metal?now+11000:this.end});
      this.all({t:'wall',fresh:true,...this.walls.get(k)});
    } else if(m.t==='forge'){
      forgeAction(this,a,m,now);
    } else if(m.t==='unforge' && typeof m.forge==='string' && m.forge && Number.isFinite(m.power)){
      const held=s=>s?.uid===m.forge&&s.id===29&&s.rank===9;
      if(!held(a.sealed)&&![...a.bag.values()].some(e=>e.owner===name&&held(e.item)))return;
      this.swords=this.swords.filter(s=>s.until>now);
      const cells=[...this.walls.values()].filter(w=>w.owner===name && w.forge===m.forge && w.until>now);
      if(!cells.length)return;
      if(this.swords.length+cells.length>264){this.send(name,{t:'notice',message:'场上留剑已满，铁墙仍然保留'});return;}
      for(const w of cells)this.chip(w,w.hp);
      sowRoomSwords(this,name,cells.map(w=>w.p),Math.max(.1,Math.min(40,m.power)),true,now);
    } else if(m.t==='wallhit' && validPos(m.p) && near(a.p,m.p,440) && Number.isFinite(m.amount)){
      const wall=this.walls.get(m.p.join(','));
      if(wall)this.chip(wall,Math.max(-8,Math.min(m.amount,500)));
    } else if(m.t==='sword' && validPos(m.p) && near(a.p,m.p,220) && Number.isFinite(m.power) && ['sword_seed','sword_rain','sword_dragon'].includes(m.op)){
      this.swords=this.swords.filter(s=>s.until>now);
      const power=Math.max(.1,Math.min(40,m.power));
      if(m.op==='sword_dragon'){
        const reply=error=>this.send(name,{t:'recall_result',uid:m.uid,error});
        if(a.dragon>now){if(m.uid)reply('剑龙仍在场上');return;}
        const stock=this.swords.length,tap=27-2*Math.min(9,stock);
        let budget=tap;
        if(m.uid!==undefined){
          const matches=s=>s?.uid===m.uid&&s.id===6&&s.rank===9;
          if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||!(m.slot===3?matches(a.sealed):[...a.bag.values()].some(e=>e.owner===name&&matches(e.item))))return reply('未携带万剑归宗');
          if(m.stock!==stock)return reply('留剑数量已变动，未消耗法力');
          if(!Number.isFinite(m.focus)||m.focus<0||m.focus>1||!Number.isFinite(m.mana)||m.mana<tap||m.mana>4096)return reply('法力不足以聚剑');
          budget=Math.floor(tap+(Math.floor(m.mana)-tap)*m.focus+0.00001);
        }
        const take=Math.min(stock,budget),fresh=Math.floor((budget-take)/3);
        this.swords.sort((u,v)=>distance(a.p,u.p)-distance(a.p,v.p));
        const blades=this.swords.splice(0,take),points=blades.map(s=>s.p);
        a.dragon=now+10000;
        a.blades=new Set(Array.from({length:fresh+take},(_,i)=>i));
        this.all({t:'recall',owner:name,from:a.p,p:m.p,power,points,fresh,
          ...(validMoveSpeed(m.moveSpeed)?{moveSpeed:m.moveSpeed}:{}),
          ...(blades.every(s=>s.id>0)?{ids:blades.map(s=>s.id)}:{})});
        if(m.uid!==undefined)reply('');
      }else{
        if(now<(a.sowAt||0) || this.swords.length>240)return;
        a.sowAt=now+180;
        const n=m.op==='sword_rain'?24:4, phase=Math.random()*Math.PI*2,points=[];
        for(let i=0;i<n;i++){
          const r=(n===24?96:25)*Math.sqrt(i/n),angle=phase+i*2.39996;
          const p=[Math.round(Math.max(12,Math.min(2004,m.p[0]+Math.cos(angle)*r))),Math.round(Math.max(12,Math.min(1428,m.p[1]+Math.sin(angle)*r)))];
          points.push(p);
        }
        sowRoomSwords(this,name,points,power,false,now,m.op==='sword_rain');
      }
    } else if(m.t==='sword'&&m.op==='sword_dragon'&&typeof m.uid==='string'){
      this.send(name,{t:'recall_result',uid:m.uid,error:'位置未同步，请重试聚剑'});
    } else if(m.t==='dragon_hits' && a.dragon>now && a.blades && Array.isArray(m.hits)){
      const lost=[],missed=[];
      for(const h of m.hits.slice(0,48)){
        if(!Array.isArray(h)||h.length!==3||!a.blades.has(h[0]))continue;
        const [blade,id,amount]=h,e=this.foes[id],hp=e?.hp;
        this.act(name,{t:'hit',id,amount},now);
        if(e?.hp<hp){a.blades.delete(blade);lost.push(blade);}else missed.push(blade);
      }
      if(lost.length)this.all({t:'shattered',owner:name,lost});
      if(missed.length)this.send(name,{t:'shattered',owner:name,lost:[],missed});
      if(!a.blades.size)a.dragon=0;
    } else if(m.t==='blade_hits' && Array.isArray(m.hits)){
      for(const h of m.hits.slice(0,48))if(Array.isArray(h)&&h.length===2)this.act(name,{t:'hit',id:h[0],amount:h[1]},now);
    } else if(m.t==='hit'){
      const e=this.foes[m.id];
      if(!e||e.hp<=0||!Number.isFinite(m.amount)||m.amount<=0||!near(a.p,e.p,490)) return;
      if(m.tide===true&&a.tideEnd>=now)e.tideUntil=now+450;
      this.hitFoe(a,e,m.amount);
    } else if(m.t==='site'){
      const site=this.map.sites[m.id];
      if(!site||!near(site.p,a.p,40)||this.opened.has(m.id)) return;
      this.opened.add(m.id);
      const loot=pick(site.options);
      this.all({t:'opened',id:m.id});
      this.send(name,{t:'prize',shards:loot.shards,tag:loot.tag,recipe:loot.recipe,manual:loot.manual});
      if(loot.item?.id>=3) this.ground({id:++this.serial,item:{...loot.item,uid:crypto.randomUUID()},owner:''},site.p);
    } else if(m.t==='take'){
      const e=this.drops.get(m.id);
      if(!e?.item || !near(a.p,e.p,44) || !Number.isInteger(m.slot)||m.slot<0||m.slot>2) {
        this.send(name,{t:'deny',message:'物资已被领取或已超出距离'});return;
      }
      const previous=m.swap ? a.bag.get(m.swap) : null;
      if(m.swap && !previous || !previous && a.bag.size>=7){this.send(name,{t:'deny',message:'背包状态已变化'});return;}
      if(previous){ a.bag.delete(previous.id); this.ground(previous,a.p); }
      this.drops.delete(e.id); e.owner ||= name; a.bag.set(e.id,e);
      this.all({t:'remove',id:e.id});
      this.send(name,{t:'taken',entry:e,slot:m.slot});
    } else if(m.t==='exit'){
      const escaped=this.map.gates.some(p=>near(a.p,p,39)) && a.gateAt && now-a.gateAt>=2400;
      if(m.reason==='escaped' && !escaped){ this.send(name,{t:'deny',message:'请留在撤离阵内再试'}); return; }
      this.finish(a,m.reason==='escaped'?'escaped':m.reason==='dead'?'dead':'abandoned');
    }
  }
  needle(a,m,now){
    const reply=(continued=false,error='')=>this.send(a.name,{t:'needle_result',uid:m.uid,continued,error});
    const item=m.slot===3?a.sealed:[...a.bag.values()].find(e=>e.owner===a.name&&e.item.uid===m.uid)?.item;
    if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||item?.id!==38||item.uid!==m.uid||!needles[item.rank])return reply(false,'未携带这枚停针');
    if(!validPos(m.p)||!near(a.p,m.p,157))return reply(false,'位置未同步，请重新瞄准');
    const r=needles[item.rank],center=r.self?a.p:m.p,seen=Array.isArray(m.seen)?m.seen:[];
    const casts=this.foes.filter(e=>{
      const w=e.wind;
      if(!(e.hp>0&&w?.at>now&&near(e.p,center,r.r)))return false;
      const left=(w.at-now)/1000;
      return !(left<(r.min??0)||left>(r.max??Infinity)||r.delay&&w.delayed||r.far&&distance(e.p,a.p)<r.far||
        r.alone&&this.foes.some(o=>o!==e&&o.hp>0&&near(o.p,e.p,r.alone)));
    }).sort((e,f)=>(r.self&&e.wind.at-f.wind.at)||distance(center,e.p)-distance(center,f.p)||e.id-f.id);
    let picks=casts.slice(0,1);
    if(r.pair){
      picks=[];
      for(const [i,e] of casts.entries()){
        const f=casts.slice(i+1).find(f=>Math.abs(f.wind.at-e.wind.at)<=1000*r.pair);
        if(f){picks=[e,f];break;}
      }
    }
    // Do not turn a late packet for a spent telegraph into a free hit on the next move.
    if(picks.length!==seen.length||!picks.every(e=>seen.some(s=>Array.isArray(s)&&s[0]===e.id&&s[1]===e.wind.stamp)))picks=[];
    if(!picks.length)this.send(a.name,{t:'needle_fx',p:center,rank:0});
    for(const e of picks){
      if(r.delay){
        e.wind.delayed=true;e.wind.at+=1000*r.delay;e.next+=1000*r.delay;
        this.windNotice(e,now);
      }else{e.wind=null;this.all({t:'clear',id:e.id});}
      this.all({t:'needle_fx',p:e.p,rank:item.rank});
    }
    reply(item.rank===9&&picks.length>0);
  }
  windNotice(e,now){
    const w=e.wind;
    this.all({t:'wind',id:e.id,p:w.p,r:w.r,inner:w.inner,ms:w.at-now,stamp:w.stamp,delayed:!!w.delayed});
  }
  copyForm(a,m,rank,now){
    if(!validPos(m.p)||!near(a.p,m.p,149))return null;
    const within=p=>p&&near(p,m.p,18)&&near(a.p,p,149),aspect=m.aspect,id=m.ref;
    if(aspect==='foe'&&[5,6,7,9].includes(rank)){
      const e=Number.isInteger(id)&&this.foes[id];
      return e?.hp>0&&(rank===9||!e.boss)&&within(e.p)?{aspect,kind:e.kind,boss:!!e.boss,...(e.species?{species:e.species}:{})}:null;
    }
    if(aspect==='prop'){const o=this.scenery.get(id);return o&&within(o.p)&&(rank===9||rank===8&&o.kind<2||rank===2&&o.kind===0||rank===3&&o.kind===1)?{aspect,kind:o.kind,v:o.v}:null;}
    if(aspect==='chest'){const s=Number.isInteger(id)&&this.map.sites?.[id];return s&&within(s.p)&&(rank===9||rank===4&&!this.opened.has(id))?{aspect,kind:s.kind,tag:s.tag,open:this.opened.has(id)}:null;}
    if(aspect==='wall'&&(rank===8||rank===9)){const w=this.walls.get(m.p.join(','));return w?.until>now?{aspect,metal:w.metal}:null;}
    if(rank!==9)return null;
    if(aspect==='pool'||aspect==='gate')return within((aspect==='pool'?this.map.pools:this.map.gates)?.[id])?{aspect}:null;
    if(aspect==='stone')return within([this.map.spawn[0]-30,this.map.spawn[1]-19])?{aspect}:null;
    if(aspect==='ally'){const p=this.players.get(id);return p?.active&&p!==a&&within(p.p)?{aspect}:null;}
    if(aspect==='sword')return this.swords.some(s=>s.until>now&&within(s.p))?{aspect}:null;
    const entry=this.drops.get(id);
    if(aspect==='drop')return entry?.item&&within(entry.p)?{aspect,id:entry.item.id}:null;
    if(aspect==='mote'&&entry?.shard&&within(entry.p))return {aspect,tag:entry.shard};
    // Personal mana and spell devices are client-simulated; only a bounded cosmetic travels.
    if(aspect==='mote'&&id===-1&&m.skin?.tag==='')return {aspect,tag:''};
    if(aspect==='device'&&['mine','beacon','budlamp','lure','shield'].includes(m.skin?.device))return {aspect,device:m.skin.device};
    return null;
  }
  reveal(a){
    if(a.guise){delete a.guise;this.all({t:'guise_changed',name:a.name,form:{}});}
  }
  believes(a,e){
    const v=a.guise;
    if(!v||e.boss&&v.rank<8)return false;
    switch(v.rank){
      case 2:return near(a.p,v.foot,12);
      case 3:return distance(a.p,e.p)>=40;
      case 4:return !this.opened.has(v.ref);
      case 5:case 6:return (v.family===(e.species??e.kind))===(v.rank===5);
      case 7:{const original=this.foes[v.ref];return original?.hp>0&&near(a.p,original.p,48);}
      case 8:case 9:return (v.rank===9&&!e.boss)||!v.seen.includes(e.id);
      default:return false;
    }
  }
  shutter(a,m,now){
    const reply=error=>this.send(a.name,{t:'shutter_result',uid:m.uid,error});
    const matches=s=>s?.id===4 && s.rank===9 && s.uid===m.uid;
    if(!Number.isInteger(m.slot)||m.slot<0||m.slot>3||!(m.slot===3?matches(a.sealed):[...a.bag.values()].some(e=>e.owner===a.name&&matches(e.item))))return reply('此槽未携带一线关');
    const grid=p=>validPos(p)&&p.every(x=>Number.isInteger(x/12));
    if(!grid(m.p)||!grid(m.gap)||!validPos(m.axis)||![[1,0],[0,1]].some(v=>v.every((n,i)=>n===m.axis[i])))return reply('无效墙格');
    const add=(p,n)=>p.map((x,i)=>x+n*12*m.axis[i]);
    const at=p=>{const w=this.walls.get(p.join(','));return w?.until>now?w:null;};
    const plates=[...this.walls.values()].filter(w=>w.until>now&&w.owner===a.name&&w.door===m.uid);
    const inside=(p,q,r)=>p.every((x,i)=>q[i]>=x-6-r&&q[i]<x+6+r);
    const solid=p=>(this.map.obstacles||[]).some(q=>q[2]>0&&inside(p,q,q[2]));
    const blocked=p=>p[0]<20||p[0]>1996||p[1]<20||p[1]>1420||solid(p)||this.map.gates.some(q=>inside(p,q,23))||[...this.players.values()].some(q=>q.active&&inside(p,q.p,12))||this.foes.some(e=>e.hp>0&&inside(p,e.p,8));
    const put=w=>{this.walls.set(w.p.join(','),w);this.all({t:'wall',fresh:true,...w,life:(w.until-now)/1000});};
    if(m.op==='build'){
      if(!near(a.p,m.p,157)||!near(m.p,m.gap,0)||plates.some(w=>inside(w.p,m.p,12)))return reply('落点太远或贴近现有墙板');
      const positions=[-4,-3,-2,-1,2,3,4,5].map(n=>add(m.p,n));
      if(positions.some(blocked)||[m.p,add(m.p,1)].some(p=>at(p)||solid(p)))return reply('关墙或门洞被占');
      if(this.walls.size+positions.filter(p=>!this.walls.has(p.join(','))).length>160)return reply('场上墙格已满');
      if(plates.length){
        for(const w of plates)delete w.door;
        this.all({t:'shutter_retired',uid:m.uid,name:a.name});
      }
      for(const p of positions)put({p,hp:18,max:18,color:'ffd095',metal:false,owner:a.name,door:m.uid,axis:m.axis,gap:m.gap,permanent:true,until:this.end});
    }else if(m.op==='slide'){
      const pair=[at(m.p),at(add(m.p,1))],base=plates[0];
      if(!base||!near(base.gap,m.gap,0)||!near(base.axis,m.axis,0)||!pair.every(w=>plates.includes(w)))return reply('墙板已变动');
      const d=(m.p[0]-base.gap[0])*m.axis[0]+(m.p[1]-base.gap[1])*m.axis[1];
      if(d%24!==0||!pair.some(w=>near(a.p,w.p,157)))return reply('瞄准一对完整墙板');
      const dst=[m.gap,add(m.gap,1)];
      if(dst.some(p=>blocked(p)||at(p)))return reply('旧门洞被占，不能合门');
      for(const w of pair){this.walls.delete(w.p.join(','));this.all({t:'wall',...w,hp:0});}
      for(const w of plates)w.gap=m.p;
      pair.forEach((w,i)=>{w.p=dst[i];put(w);});
    }else return reply('无效移门操作');
    reply('');
  }
  chip(wall,n){
    wall.hp=Math.min(wall.max,wall.hp-n);
    if(wall.hp<=0)this.walls.delete(wall.p.join(','));
    this.all({t:'wall',...wall});
  }
  finish(a,reason){
    if(!a.active) return;
    a.active=false;
    clearWard(this,a,0);
    extinguish(this,a.name);
    const rescued=[];
    for(const e of a.bag.values()) {
      if(reason==='escaped'){
        if(e.owner!==a.name){this.deliver(e.owner,e.item);rescued.push(e.owner);}
      } else if((e.item.rank??1)<6) this.ground(e,a.p);
    }
    this.send(a.name,{t:'end',reason,rescued});
    this.all({t:'departed',name:a.name,reason});
  }
  tick(dt,now=Date.now()){
    expireBuds(this,now);
    const live=[...this.players.values()].filter(p=>p.active);
    if(now>=this.end){for(const p of live)this.finish(p,'timeout');return;}
    for(const a of live)if(a.passage)tickPassage(this,a,now);
    for(const w of this.walls.values())if(w.until<=now)this.chip(w,w.hp);
    const zones=live.flatMap(a=>now-a.nextMove<1200?(a.zones||[]):[]);
    const veils=live.flatMap(a=>[...(a.veils?.values()||[])].filter(v=>v[4]>now));
    const shades=live.filter(a=>a.shade!=null&&now-a.nextMove<400).map(a=>[a.name,a.shade]);
    const curtains=live.map(a=>cloth(a,now)).filter(Boolean);
    const springs=tickSprings(this,live,now);
    if(this.forest.size)this.all({t:'forest_walk',rows:advanceForest(this,dt,now)});
    const water=this.waterFlows.splice(0);
    for(const a of live) {
      if(a.ward?.end<=now)clearWard(this,a,now);
      if(a.guise?.until<=now)this.reveal(a);
      a.gateAt=this.map.gates.some(p=>near(p,a.p,39))?(a.gateAt||now):0;
      for(const [id,e] of this.drops) if(e.shard && near(a.p,e.p,27)){
        this.drops.delete(id);this.send(a.name,{t:'prize',tag:e.shard,shards:1});this.all({t:'remove',id});
      }
    }
    for(const e of this.foes){
      if(!e.hp||!live.length) continue;
      const seen=live.filter(p=>{
        if(curtains.length&&screened(e.p,p.p,curtains))return false;
        if(distance(p.p,e.p)>=28&&veils.some(([,x,y,r])=>distance([x,y],p.p)<r))return false;
        return !this.believes(p,e);
      });
      const a=seen.reduce((x,y)=>!x||distance(x.p,e.p)>distance(y.p,e.p)?y:x,null);
      const d=a?distance(a.p,e.p):Infinity, target=d<155?a.p:e.home, n=distance(target,e.p);
      const fields=zones.filter(z=>near(z,e.p,z[2]));
      const slow=fields.reduce((v,z)=>Math.min(v,Math.max(0,Math.min(z[3],1))),e.tideUntil>now ? .47 : 1);
      if(fields.some(z=>z[4])){if(e.wind)this.all({t:'clear',id:e.id});e.wind=null;e.next=Math.max(e.next,now+250);}
      const ranged=[2,7,9,12].includes(e.kind),reach=e.boss?105:ranged?85:27;
      if(e.wind){
        if(now>=e.wind.at){
          const w=e.wind;e.wind=null;
          for(const p of live){const dist=distance(p.p,w.p);
            const hit=dist<=w.r && dist>=w.inner;
            this.send(p.name,{t:'clear',id:e.id,stamp:w.stamp,miss:!hit});
            if(hit){this.reveal(p);const amount=e.boss?28:ranged?12:14;
              const ticket=woundTicket(this,p,e.id,amount,now);
              const from=e.boss||ranged?w.p:e.p,wound=p.bloodWounds.at(-1);
              const earth=blockWithEarth(this,p,from,wound.limit,e.id,now);
              wound.limit-=earth;
              this.send(p.name,{t:'hurt',id:e.id,from,amount,ticket,...(earth?{earth}:{}),...lightOnHit(p,e,wound,now)});}
            else p.windMiss=now;
          }
        }
      } else if(d<reach && now>=e.next && !fields.some(z=>z[4])){
        const ring=e.boss && this.map.map===2;
        const p=e.boss && this.map.map!==1?e.p:a.p;
        const wind=e.boss?1000:ranged?620:370;
        e.wind={p:[...p],r:e.boss?(ring?94:this.map.map===1?38:70):ranged?23:26,inner:ring?30:0,at:now+wind,stamp:now};
        this.windNotice(e,now);
        e.next=now+wind+(e.boss?1500:ranged?1400:1000);
      } else if(n>1 && d>=reach*0.78){
        const k=Math.min(1,dt*e.speed*slow/n),dx=(target[0]-e.p[0])*k,dy=(target[1]-e.p[1])*k;
        for(const [xx,yy] of [[dx,dy],[-dy,dx],[dy,-dx]]){
          const pos=[e.p[0]+xx,e.p[1]+yy];
          const wall=[...this.walls.values()].find(w=>Math.abs(w.p[0]-pos[0])<=12&&Math.abs(w.p[1]-pos[1])<=12);
          if(wall){if(now>=e.next){this.chip(wall,12);e.next=now+950;}break;}
          if(!(this.map.obstacles||[]).some(o=>near(pos,o,o[2]+6))){e.p=pos;break;}
        }
      }
    }
    const passages=live.filter(p=>p.passage).map(({name,passage:v})=>[name,...v.to,v.hold,Math.max(0,(v.due-now)/1000)]);
    const channels=tickChannels(this,live,dt,now);
    this.all({t:'state',left:(this.end-now)/1000,...(channels.length?{channels}:{}),...(water.length?{water}:{}),...(springs.length?{springs}:{}),...(curtains.length?{curtains:curtains.map(v=>[v.rank,v.left,v.owner,...v.edges.flat()])}:{}),...(passages.length?{passages}:{}),...(veils.length?{veils:veils.map(([n,x,y,r,t])=>[n,x,y,r,(t-now)/1000])}:{}),...(shades.length?{shades}:{}),team:live.map(p=>[p.name,...p.p,p.aim||null,...(p.lift||p.brace?[p.lift||0,!!p.wings]:[]),...(p.brace?[p.brace]:[])]),foes:this.foes.filter(e=>e.hp>0).map(e=>[e.id,Math.round(e.p[0]),Math.round(e.p[1]),e.hp])});
  }
}
