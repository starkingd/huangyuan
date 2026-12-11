import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const origin=[300,320],gate=[1700,820],camp=[850,320];
function setup(rank,slot=0){
  const events=[],s={id:16,uid:'ferry',rank};
  const room=new Expedition({spawn:[120,110],gates:[gate],sites:[{p:camp}],foes:[],obstacles:[]},
    [['a',slot===3?[]:[s],slot===3?s:null],['b',[]]],(name,m)=>events.push([name,m]),()=>{},0);
  const a=room.players.get('a');a.p=[...origin];
  const send=(op,now,other={})=>room.act('a',{t:'passage',op,seq:1,kind:'gate',id:0,uid:s.uid,slot,origin,...other},now);
  const reply=()=>events.findLast(([n,m])=>n==='a'&&m.t==='passage_reply')?.[1];
  return {room,a,send,reply,events};
}
{
  const {room,a,send,reply,events}=setup(9,3);
  send('start',100);assert.equal(reply().error,undefined);
  send('land',101,{p:[-10,-20]});room.tick(0,4099);
  const winding=events.findLast(([n,m])=>n==='b'&&m.t==='state')[1];
  assert.deepEqual(winding.passages[0].slice(0,4),['a',...gate,4],'Observers see the committed shore before arrival');
  assert.deepEqual(a.p,origin,'An early request cannot shorten the wait');
  room.tick(0,4100);
  assert.deepEqual(a.p,gate);assert.deepEqual(reply().p,gate,'Client cannot substitute an arbitrary coordinate');
  assert.equal(events.findLast(([n,m])=>n==='b'&&m.t==='state')[1].passages,undefined);
  assert.equal(a.gateAt,4100);assert.ok(a.active);
  const team=events.findLast(([n,m])=>n==='b'&&m.t==='state')[1].team;
  assert.deepEqual(team.find(row=>row[0]==='a').slice(1,3),gate,'Peer sees actual position in normal state message');
  const n=events.length;send('land',4500);assert.equal(events.length,n,'No second arrival');
}
{
  const {room,a,send,reply}=setup(9);
  send('start',100,{kind:'site'});room.opened.add(0);
  room.tick(0,200);assert.ok(reply().error);assert.deepEqual(a.p,origin);
  send('land',4200);assert.deepEqual(a.p,origin,'A changed endpoint cannot be resurrected');
}
{
  const {room,a,send,reply}=setup(9);
  send('start',100);room.players.get('b').p=gate;send('land',4100);
  assert.ok(reply().error);assert.deepEqual(a.p,origin,'An occupied endpoint is never displaced');
  room.players.get('b').p=[120,110];
  send('start',4200,{seq:2});room.act('a',{t:'move',p:[306,320]},4350);
  assert.ok(reply().error);send('land',9000,{seq:2});assert.deepEqual(a.p,[306,320]);
}
{
  const {a,send,reply,room}=setup(7);
  send('start',100,{kind:'site'});assert.ok(reply().error);
  room.opened.add(0);send('start',200,{kind:'site',seq:2});
  send('land',1300,{seq:2});assert.deepEqual(a.p,camp);
  a.p=[1900,1300];send('start',1800,{kind:'site',seq:3});assert.ok(reply().error,'Station must be within 800');
}
{
  const {a,send,reply,room}=setup(8);
  send('start',100,{kind:'site'});assert.ok(reply().error,'Home trip is not an unopened-site trip');
  room.players.get('b').p=[180,120];send('start',200,{kind:'spawn',id:-1,seq:2});
  send('cancel',300,{seq:2});send('land',2000,{seq:2});assert.deepEqual(a.p,origin);
  send('start',2100,{kind:'spawn',id:-1,seq:3});send('land',3750,{seq:3});assert.deepEqual(a.p,room.map.spawn);
}
console.log('Passage room: timed cross-map arrival, peer position, interruption and named destinations passed');
