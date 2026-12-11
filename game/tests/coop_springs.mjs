import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';
import {writeFileSync} from 'node:fs';

const p=[600,600], close=(a,b)=>assert.ok(Math.abs(a-b)<1e-6,`${a} != ${b}`);
function scenario(rank){
  const mail=[],u='well',room=new Expedition({spawn:p,gates:[],foes:[]},
    [['a',[],{id:27,uid:u,rank}],['b',[]],['c',[]]],(n,m)=>mail.push([n,m]),()=>{},0);
  function cast(seq=1,at=p,now=0){room.act('a',{t:'spring',uid:u,slot:3,seq,p:at},now);}
  function report(n,h,max,x,now,id=0,used=0){room.act(n,{t:'move',p:[p[0]+x,p[1]],water:[h,max,id,used]},now);}
  function tick(t){mail.length=0;room.tick(.15,t);return Object.fromEntries(mail.filter(([,m])=>m.t==='spring_grant').map(([n,m])=>[n,m.amount]));}
  cast();
  return {room,mail,report,tick,cast,well:()=>room.players.get('a').spring};
}
{
  const s=scenario(2);
  s.report('b',30,100,5,490);s.report('a',1,100,12,490);
  assert.deepEqual(s.tick(500),{b:6});close(s.well().water,12);
  s.report('b',36,100,5,550,0,0); // Old movement preceding the receipt cannot spend the same water twice.
  assert.deepEqual(s.tick(1000),{});close(s.well().water,12);
  s.report('b',100,100,5,1040,1,2);close(s.well().water,16);
  s.report('b',100,100,5,1060,1,2);close(s.well().water,16);
  s.report('a',30,100,12,1450);assert.deepEqual(s.tick(1500),{a:6});
}
{
  const s=scenario(3);
  s.report('b',10,100,1,450);assert.deepEqual(s.tick(500),{});close(s.well().water,0);
  s.report('b',10,100,90,960);s.tick(1000);s.tick(1500);
  s.report('b',90,100,5,1960);assert.deepEqual(s.tick(2000),{b:8});
}
{
  const s=scenario(4);
  s.report('b',10,100,27,490);s.report('c',20,100,54,490);
  assert.deepEqual(s.tick(500),{c:8});
}
{
  const s=scenario(5);
  s.report('a',89,100,5,475);s.report('b',88,100,25,475);
  assert.deepEqual(s.tick(500),{b:12});
}
{
  const s=scenario(6);
  s.report('a',99,100,3,475);s.report('b',10,100,20,475);s.report('c',50,100,35,475);
  assert.deepEqual(s.tick(500),{a:1,c:11},'Middle drinker is neither branch; overflow reaches other bank');
}
{
  const s=scenario(7);
  s.report('a',16,40,5,475);s.report('b',22,90,40,475);s.report('c',30,200,10,475);
  assert.deepEqual(s.tick(500),{b:60},'Absolute current health, not biggest deficit or nearest');
}
{
  const s=scenario(8);
  for(let t=500;t<3000;t+=500){s.report('b',45,100,15,t-20);assert.deepEqual(s.tick(t),{});}
  s.report('c',98,100,25,2980);assert.deepEqual(s.tick(3000),{b:34,c:2});
}
{
  const s=scenario(9);
  for(let t=500;t<=6000;t+=500)s.tick(t);
  close(s.well().water,72);
  s.report('a',20,100,10,6470);s.report('b',100,200,20,6470);s.report('c',100,100,30,6470);
  let v=s.tick(6500);close(v.a,44);close(v.b,28);assert.equal(v.c,undefined);
  close((20+v.a)/100,(100+v.b)/200);close(s.well().water,0);
  s.report('a',64,100,10,6610,1,44);
  s.report('b',124,200,20,6610,1,24);close(s.well().water,4);
  roomWall(s.room);
  s.report('a',0,100,0,6960,1,44);s.report('b',124,200,25,6960,1,24);
  assert.deepEqual(s.tick(7000),{},'No resurrection or healing through wall');close(s.well().water,10);
  s.cast(2,[612,600],7100);assert.ok(s.mail.at(-1)[1].error);close(s.well().water,10);
  s.cast(3,[575,600],7200);close(s.well().water,0);
  s.tick(17201);assert.equal(s.well(),undefined);
}
function roomWall(room){room.walls.set('12',{p:[612,600],until:30000,hp:24});}
{
  const s=scenario(9);
  s.room.act('b',{t:'spring',uid:'well',slot:3,seq:1,p},100);
  assert.ok(s.mail.at(-1)[1].error);
  s.report('b',20,100,5,100);s.tick(500);
  s.cast(2,[575,600],510);
  s.report('b',20,100,5,550,1,0);close(s.well().water,0);
  s.report('c',1,100,8,0);s.tick(1510);
  assert.ok(!s.mail.some(([n,m])=>n==='c'&&m.t==='spring_grant'),'Expired vitals cannot take fresh water');
}
console.log('Spring room: all eight forms, unequal health capacities, conserved receipts, replacement, stale reports and cover passed.');

// Capture the protocol actually emitted by the room for client-side visual replay.
{
  const messages=[],source=[705,645], ally='听潮', owner='行舟';
  const room=new Expedition({spawn:source,gates:[],foes:[]},[[owner,[],{id:27,uid:'well',rank:9}],[ally,[]]],(n,m)=>{if(n===owner)messages.push(m);},()=>{},0);
  const pos=[[670,660],[744,665]];
  room.act(owner,{t:'spring',slot:3,uid:'well',seq:1,p:source},0);
  room.act(owner,{t:'move',p:pos[0],water:[100,100,0,0]},250);
  room.act(ally,{t:'move',p:pos[1],water:[200,200,0,0]},250);
  for(let t=500;t<=6000;t+=500)room.tick(.15,t);
  const charged=messages.at(-1);
  messages.length=0;
  room.act(owner,{t:'move',p:pos[0],water:[20,100,0,0]},6450);
  room.act(ally,{t:'move',p:pos[1],water:[100,200,0,0]},6450);
  room.tick(.15,6500);
  room.act(owner,{t:'move',p:pos[0],water:[64,100,1,44]},6570);
  room.act(ally,{t:'move',p:pos[1],water:[128,200,1,28]},6570);
  room.tick(.15,6650);
  const scene=messages.at(-1);
  assert.deepEqual(scene.water,[[owner,...source,...pos[0],44],[ally,...source,...pos[1],28]]);
  if(process.argv.includes('--spring-preview'))writeFileSync(new URL('../build/spring-room-replay.json',import.meta.url),JSON.stringify({owner,pos:pos[0],charged,messages}));
  room.tick(.15,6800);
  assert.equal(messages.at(-1).water,undefined,'Receipts render once, not on every repeated snapshot');
}
