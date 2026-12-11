import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const p=[600,600],near=(v,w)=>assert.ok(Math.abs(v-w)<.12,`${v} != ${w}`);
function scene(rank,x=50,y=12){
  const mail=[],map={spawn:p,gates:[],obstacles:[],foes:[{id:0,p:[600+x,600+y],hp:90,speed:0,kind:0,boss:true}]};
  const room=new Expedition(map,[['a',[],{id:23,uid:'river',rank}],['b',[]]],(n,m)=>mail.push([n,m]),()=>{},0);
  const a=room.players.get('a'),e=room.foes[0];e.next=100000;
  let now=0;
  const cast=(seq=1,name='a',more={})=>room.act(name,{t:'channel',seq,uid:'river',slot:3,angle:0,...more},now);
  const tick=dt=>{now+=dt*1000;room.tick(dt,now);};
  cast();return {cast,tick,a,e,room,mail};
}
for(const [r,x,y] of [[2,50,22],[3,0,12],[4,122,12],[5,50,0],[6,125,12],[9,50,44]]){
  const s=scene(r);s.tick(1);near(s.e.p[0]-600,x);near(s.e.p[1]-600,y);assert.equal(s.e.hp,90);
}
{
  const s=scene(7);s.tick(.4);near(s.e.p[1],612);
  s.a.p=[600,620];s.tick(.5);near(s.e.p[1],562);
  s.a.p=[600,580];s.tick(.5);near(s.e.p[1],612);
}
{
  const a=scene(8),b=scene(8);a.tick(2);for(let i=0;i<40;i++)b.tick(.05);
  near(a.e.p[0],b.e.p[0]);near(a.e.p[0]-600,142.8);
}
{
  const s=scene(9,100,-10);s.tick(.25);near(s.e.p[1],590);
  s.room.walls.set('a',{p:[638,600],hp:30,until:99999});s.tick(.6);near(s.e.p[1],590);
  s.room.walls.clear();s.tick(.15);near(s.e.p[1],590);s.tick(.4);near(s.e.p[1],563.54);
  s.tick(.1);near(s.e.p[1],556);
  const state=s.mail.filter(([n,m])=>n==='b'&&m.t==='state').at(-1)[1];
  near(state.foes[0][2],556);assert.equal(state.channels.length,1);assert.equal(state.channels[0][0],9);
  const old=s.a.channel;s.cast(1);assert.equal(s.a.channel,old);
  s.cast(2,'b');assert.ok(s.mail.at(-1)[1].error);assert.ok(!s.room.players.get('b').channel);
  s.cast(2,'a',{angle:Infinity});assert.equal(s.a.channel,old);
  s.tick(4);assert.ok(!s.a.channel);assert.ok(!s.mail.at(-1)[1].channels);
}
console.log('Eight currents: both shores, steering, live walls, one room-owned channel and expiry passed.');
