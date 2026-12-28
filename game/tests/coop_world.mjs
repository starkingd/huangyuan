import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {Expedition} from '../packaging/coop/expedition.mjs';
const maps=JSON.parse(readFileSync(new URL('../packaging/coop/maps.json',import.meta.url)));
for(const variants of maps)for(const map of variants){
  const events=[],t=100000,crew=[['host',[]],['ally',[]]];
  const w=new Expedition(map,crew,(n,m)=>events.push([n,m]),()=>{},t);
  const boss=w.foes.at(-1);w.foes=[boss];
  const a=w.players.get('host'),b=w.players.get('ally');
  const hp=boss.hp;
  const links=[[...a.p,0],[a.p[0]+50,a.p[1],84]];
  w.act('host',{t:'cast',p:a.p,color:'f6ed8b',links},t);
  assert.deepEqual(events.filter(([,m])=>m.t==='fx').map(([n,m])=>[n,m.links]),[['ally',links]]);
  assert.equal(boss.hp,hp,'A visual arc carries no hit authority');
  w.act('host',{t:'cast',p:a.p,color:'f6ed8b',links:[[...a.p,32],[a.p[0]+500,a.p[1],64]]},t+5);
  assert.equal(events.at(-1)[1].links,undefined,'Out-of-reach paths fall back to ordinary cast flash');
  const sparks=[[0,228,90,Math.PI/2],[0,228,90,-Math.PI/2]];
  w.act('host',{t:'cast',p:a.p,color:'ffaa00',sparks},t+6);
  assert.deepEqual(events.at(-1)[1].sparks,sparks);assert.equal(boss.hp,hp);
  w.act('host',{t:'cast',p:a.p,color:'ffaa00',sparks:[[0,228,600,0]]},t+7);
  assert.equal(events.at(-1)[1].sparks,undefined,'A forged bend beyond the path cannot be rendered by peers');
  a.p=[boss.p[0]+42,boss.p[1]];b.p=[...a.p];
  w.act('host',{t:'move',p:a.p,z:[[...boss.p,60,0,1]]},t);
  w.tick(.15,t+150);
  assert.ok(!boss.wind,'Frozen bosses cannot begin an attack');
  w.act('host',{t:'move',p:a.p,z:[]},t+500);
  w.tick(.15,t+650);
  assert.equal(events.filter(([,e])=>e.t==='wind').length,2);
  b.p=[a.p[0]+120,a.p[1]+100];
  w.tick(.15,t+1800);
  assert.deepEqual(events.filter(([,e])=>e.t==='hurt').map(([n])=>n),['host'],'Evading a telegraph prevents damage');
  assert.deepEqual(events.find(([,e])=>e.t==='hurt')[1].from,events.find(([,e])=>e.t==='wind')[1].p,'Boss blasts originate at the telegraphed epicenter, not necessarily at the boss');
  const pos=a.p.map(v=>Math.round((v+48)/12)*12);
  w.act('host',{t:'wall',p:pos,color:'44ff55',split:false},t+1950);
  assert.equal(w.walls.size,1);
  w.act('ally',{t:'wallhit',p:pos,amount:8},t+2100);
  assert.equal(w.walls.get(pos.join(',')).hp,16);
  w.act('host',{t:'wall',p:pos,color:'44ff55',split:true},t+2200);
  assert.equal(w.walls.get(pos.join(',')).hp,18);
  w.act('host',{t:'wallhit',p:pos,amount:20},t+2250);
  assert.equal(w.walls.size,0);
  const cells=Array.from({length:5},(_,i)=>[pos[0]+12*i,pos[1]]);
  for(const member of [a,b])w.gear(member,{id:29,rank:9,uid:'same'},member.name);
  const build=(owner,p,ts,forge='same')=>w.act(owner,{t:'wall',p,color:'ffee77',metal:true,forge},ts);
  const convert=(owner,ts)=>w.act(owner,{t:'unforge',forge:'same',power:2},ts);
  for(const p of cells)build('host',p,t+2300);
  build('ally',cells[0],t+2310);
  assert.ok(events.some(([n,m])=>n==='host' && m.t==='wall' && m.fresh && m.owner==='ally' && m.forge==='same' && String(m.p)===String(cells[0])),'A teammate sees replacement ownership, not just an HP update');
  w.act('ally',{t:'wallhit',p:cells[1],amount:24},t+2320);
  convert('host',t+2330);convert('host',t+2331);
  assert.deepEqual(w.swords.map(s=>s.p),cells.slice(2),'Redeem only unbroken, unreplaced walls; repeating is a no-op');
  assert.equal(w.walls.get(cells[0].join(',')).owner,'ally');
  assert.deepEqual(events.filter(([n,m])=>n==='host'&&m.t==='sow').map(([,m])=>[m.landed,m.points.length]),[[true,3]]);
  w.act('host',{t:'sword',op:'sword_dragon',p:a.p,power:1},t+2400);
  w.act('ally',{t:'sword',op:'sword_dragon',p:b.p,power:1},t+2400);
  assert.deepEqual(events.filter(([n,m])=>n==='host'&&m.t==='recall').map(([,m])=>m.points.length),[3,0]);
  convert('ally',t+14000);
  assert.equal(w.swords.length,0,'An expired wall cannot become a sword even before the next world tick');
  w.act('ally',{t:'exit',reason:'escaped'},t+2300);
  assert.ok(b.active,'Cannot leave as escaped away from a gate');
}
console.log('All nine map/difficulty variants: control, boss dodge, wall replacement and extraction checks passed.');

{
  const skill={id:6,rank:9,uid:'muster'},log=[];
  const room=new Expedition(maps[0][0],[['a',[skill]],['b',[]]],(_,m)=>log.push(m),()=>{},0);
  const a=room.players.get('a');
  room.swords=Array.from({length:24},(_,i)=>({p:[a.p[0]+24-i,a.p[1]],until:20000}));
  const cast=(stock,mana,focus)=>room.act('a',{t:'sword',op:'sword_dragon',p:a.p,power:1,uid:'muster',slot:0,stock,mana,focus,moveSpeed:160},200);
  cast(22,65,0);assert.equal(room.swords.length,24);assert.ok(log.at(-1).error);
  cast(24,65,0);assert.equal(room.swords.length,15);assert.equal(a.blades.size,9);
  assert.equal(log.find(m=>m.t==='recall').points[0][0],a.p[0]+1,'Muster takes nearby planted swords first');
  a.dragon=0;cast(15,61.75,1);
  assert.equal(room.swords.length,0);assert.equal(a.blades.size,30);
  assert.equal(log.filter(m=>m.t==='recall').at(-1).fresh,15);
  assert.equal(log.find(m=>m.t==='recall').moveSpeed,160,'Initial caster pace reaches teammates');
  const aim=[a.p[0]+70,a.p[1]];
  for(const [now,speed] of [[250,256.5],[500,135],[750,undefined],[1000,Infinity]]){
    room.act('a',{t:'move',p:a.p,aim,moveSpeed:speed},now);
    room.tick(.15,now+150);
    const row=log.findLast(m=>m.t==='state').team.find(p=>p[0]==='a');
    assert.deepEqual(row[3],Number.isFinite(speed)?[...aim,speed]:aim,'Speed changes follow caster aim; legacy aim still works');
  }
}

{
  const room=new Expedition(maps[0][0],[['a',[]],['b',[]]],()=>{},()=>{},0);
  const a=room.players.get('a'),e=room.foes[0];
  a.p=[...e.p];e.hp=100;
  room.act('a',{t:'sword',op:'sword_dragon',p:a.p,power:1},1000);
  room.act('a',{t:'dragon_hits',hits:[[0,e.id,7],[0,e.id,7],[1,-1,7],[2,e.id,0]]},1001);
  assert.equal(e.hp,93);assert.equal(a.blades.size,8,'One confirmed damaging contact consumes exactly one sword; misses do not');
  room.act('a',{t:'dragon_hits',hits:[[1,e.id,7],[2,e.id,7]]},1010);
  assert.equal(e.hp,79);assert.equal(a.blades.size,6,'A previously unconfirmed sword remains available');
}

{
  const t=1000,events=[],spawn=[480,480];
  const layout={...maps[0][0],spawn,gates:[],sites:[],scenery:[[37,540,420,1,3]],obstacles:[[540,420,9]],foes:[]};
  const door={uid:'gate',id:4,rank:9},kin={uid:'kin',id:24,rank:5},wild={uid:'wild',id:24,rank:9};
  const room=new Expedition(layout,[['a',[kin,wild],door],['b',[]]],(n,m)=>events.push([n,m]),()=>{},t);
  const a=room.players.get('a'),b=room.players.get('b'),gap=[564,480],src=[564,504],axis=[0,1];
  const shutter=(op,p,old=gap)=>room.act('a',{t:'shutter',op,uid:'gate',slot:3,p,gap:old,axis},t+40000);
  b.p=src;shutter('build',gap);
  assert.equal(room.walls.size,0,'A teammate in one plate denies the whole gate');
  b.p=spawn;shutter('build',gap);assert.equal(room.walls.size,8);
  const carried=room.walls.get(src.join(','));
  room.chip(carried,11);room.chip(room.walls.get('564,432'),18);
  b.p=gap;shutter('slide',src);assert.equal(room.walls.get(src.join(',')),carried);
  b.p=spawn;shutter('slide',src);
  assert.equal(room.walls.get(gap.join(',')),carried);assert.equal(carried.hp,7);
  assert.equal(room.walls.size,7);assert.equal(room.walls.has('564,432'),false);
  room.tick(.15,t+75000);assert.equal(room.walls.size,7);
  room.act('a',{t:'wall',p:[480,420],metal:true,color:'ccbb77'},t+75001);
  room.tick(.15,t+87000);assert.equal(room.walls.size,7,'Iron expires; earth remains for this expedition');
  const guise=(uid,aspect,ref,p)=>room.act('a',{t:'guise',uid,aspect,ref,p,slot:0},t+88001);
  guise('kin','prop',37,[540,420]);assert.ok(!a.guise);
  guise('wild','prop',37,[540,420]);assert.ok(a.guise.wild);
  assert.deepEqual(events.at(-1)[1].form,{aspect:'prop',kind:1,v:3,wild:true});
  room.foes=[{id:0,kind:0,hp:20,p:[484,480],home:spawn,next:0,speed:1}];
  b.p=[488,480];room.tick(.15,t+88100);
  assert.deepEqual(room.foes[0].wind.p,b.p,'Even the closer disguised player is not acquired');
  room.tick(.15,t+88700);assert.ok(!a.guise,'Area strikes already committed can still hit and reveal');
  a.p=[520,420];
  room.act('a',{t:'prop_hit',id:37,hand:true,amount:1000},t+90000);
  room.act('a',{t:'prop_hit',id:37,hand:true,amount:1000},t+90001);
  assert.equal(room.scenery.get(37).hp,75);
  room.act('a',{t:'prop_hit',id:37,amount:75},t+91000);
  assert.equal(room.scenery.size,0);assert.equal(room.map.obstacles.length,0);
  assert.equal(layout.obstacles.length,1,'A destroyed obstacle never mutates another room template');
  guise('wild','prop',37,[540,420]);assert.ok(!a.guise,'Destroyed scenery cannot supply a new guise');
}

{
  const events=[];
  const room=new Expedition(maps[0][0],[['a',[]],['b',[]]],(who,msg)=>events.push([who,msg]),()=>{},0);
  const p=room.players.get('a').p;
  const send=(art,points)=>room.act('a',{t:'apex_fx',art,points,stack:20},100);
  send('sun_lock',[p,p]);
  assert.deepEqual(events[0],['b',{t:'apex_fx',art:'sun_lock',points:[p,p],stack:3}]);
  send('grove',[p,p,p]);send('circuit',[p,p,[9999,0]]);send('bogus',[p]);
  assert.equal(events.length,1,'Only well-formed cosmetics arrive and only the teammate receives them');
  send('stoop',[p]);assert.equal(events.at(-1)[0],'b');
  send('afterlight',[p]);assert.equal(events.at(-1)[1].art,'afterlight');
  send('mountain',[p,p]);assert.equal(events.at(-1)[1].art,'mountain');
  room.gear(room.players.get('a'),{id:7,rank:7,uid:'root-segment'},'a');
  const path=[p,p,p,[p[0]+70,p[1]]],before=events.length;
  const roots=(stack,points)=>room.act('a',{t:'apex_fx',art:'grove_path',stack,points},100);
  roots(7,path);
  assert.deepEqual(events.at(-1),['b',{t:'apex_fx',art:'grove_path',stack:7,points:path}]);
  roots(6,path);roots(7,path.slice(1));roots(9,path);
  assert.equal(events.length,before+1,'Only the held root form can relay its paired endpoints; damage is not replayed');
  room.act('a',{t:'move',p,lift:70,wings:true},101);room.tick(0.1,102);
  assert.deepEqual(events.findLast(([,m])=>m.t==='state')[1].team[0].slice(4),[10,true],'Wind wings and bounded height are cosmetic');
  room.act('a',{t:'move',p},103);room.tick(0.1,104);
  assert.equal(events.findLast(([,m])=>m.t==='state')[1].team[0].length,4,'Landing restores the original ground pose packet');
  room.act('a',{t:'move',p,brace:[-75,4]},105);room.tick(0.1,106);
  assert.deepEqual(events.findLast(([,m])=>m.t==='state')[1].team[0].slice(4),[0,false,[-75,4]],'Teammates see bracing angle without a flight pose');
  room.act('a',{t:'move',p,brace:[-75,40]},107);room.tick(0.1,108);
  assert.equal(events.findLast(([,m])=>m.t==='state')[1].team[0].length,4,'Out of bounds brace is discarded');
  room.act('a',{t:'sword',op:'sword_dragon',p:[-800,-100],uid:'late',power:1},101);
  assert.equal(events.at(-1)[1].t,'recall_result');assert.ok(events.at(-1)[1].error);
}

{
  const gate={uid:'home',rank:9,id:13},log=[];
  const room=new Expedition(maps[0][0],[['walker',[],gate],['other',[]]],(who,m)=>log.push([who,m]),()=>{},1000);
  const a=room.players.get('walker'),home=[...a.p],slot=3;
  const fold=(who,op,ts)=>room.act(who,{t:'fold',op,uid:gate.uid,slot,p:home},ts);
  room.foes=[];
  fold('walker','mark',1001);
  assert.equal(a.bag.size,0,'A sealed gate item is never inserted into droppable gear');
  for(let i=1;i<=3;i++)room.act('walker',{t:'move',p:[home[0]+200*i,home[1]]},1001+1000*i);
  const far=[...a.p];
  room.act('walker',{t:'move',p:home},4002);
  assert.deepEqual(a.p,far,'Owning a gate does not permit an ordinary movement packet to jump 600');
  fold('other','back',4010);
  assert.equal(log.at(-1)[1].t,'fold_denied');
  room.foes=[{p:home,hp:1}];fold('walker','back',4020);
  assert.deepEqual(a.p,far);assert.ok(a.folds.has(slot));
  room.foes=[];
  room.walls.set('gate',{p:home,until:5500});fold('walker','back',4030);
  assert.ok(a.folds.has(slot));assert.equal(log.at(-1)[1].t,'fold_denied');
  room.walls.clear();a.gateAt=4010;fold('walker','back',4040);
  assert.deepEqual(a.p,home);assert.equal(a.gateAt,0);
  assert.equal(log.at(-1)[1].t,'folded');assert.equal(a.folds.size,0);
  fold('walker','mark',4050);assert.equal(a.folds.size,0);
  fold('walker','mark',24041);assert.ok(a.folds.has(slot));
  fold('walker','close',25000);fold('walker','back',25001);
  assert.equal(log.at(-1)[1].t,'fold_denied');
}
