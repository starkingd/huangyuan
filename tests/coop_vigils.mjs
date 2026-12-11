import test from 'node:test';
import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

function setup(){
  const gear={uid:'lamp',id:10,rank:9},blood={uid:'debt',id:12,rank:9};
  const map={map:0,diff:0,spawn:[500,500],gates:[],obstacles:[],foes:[{p:[500,505],hp:500,id:7,kind:2}]};
  const events=[];
  const w=new Expedition(map,[['aid',[gear]],['target',[blood]],['other',[],{...gear,uid:'other-lamp'}]],(n,m)=>events.push([n,m]),()=>{},0);
  const player=n=>w.players.get(n);
  const get=(n,t)=>events.filter(([name,m])=>name===n&&m.t===t).map(e=>e[1]);
  const cast=(n,seq,who='target',at=100)=>w.act(n,{t:'vigil',slot:n==='other'?3:0,uid:n==='other'?'other-lamp':'lamp',seq,who},at);
  const hit=now=>{
    const e=w.foes[0];e.wind={p:[...player('target').p],r:20,inner:0,at:now,stamp:now};
    w.tick(.1,now);return get('target','hurt').at(-1);
  };
  return {w,player,get,cast,hit};
}
test('Only a participating named teammate in a clear light path can receive one vigil',()=>{
  const {w,cast,get,player}=setup();
  cast('aid',1);assert.ok(get('aid','vigil_result').at(-1).error);
  for(const n of ['aid','target','other'])w.act(n,{t:'vigil_ready'},10);
  player('target').p=[661,500];cast('aid',2);assert.ok(get('aid','vigil_result').at(-1).error);
  player('target').p=[580,500];w.walls.set('540,500',{p:[540,500],hp:24,until:11000});
  cast('aid',3);assert.ok(get('aid','vigil_result').at(-1).error);
  w.walls.clear();cast('aid',4);const mark=player('target').vigil;
  assert.equal(mark.owner,'aid');assert.equal(mark.rank,9);assert.equal(get('other','vigil_on')[0].who,'target');
  cast('other',1);cast('aid',5,'aid');assert.ok(get('other','vigil_result').at(-1).error);assert.ok(get('aid','vigil_result').at(-1).error);
  assert.equal(mark,player('target').vigil);assert.ok(!player('aid').vigil);
  w.finish(player('aid'),'abandoned');assert.ok(!player('target').vigil);assert.equal(get('target','vigil_off').at(-1).id,mark.id);
});
test('Turning an actual room hit consumes only its named light and voids only that wound for blood claims',()=>{
  const {w,player,cast,get,hit}=setup();
  for(const n of ['aid','target','other'])w.act(n,{t:'vigil_ready'},0);
  cast('aid',1);const id=player('target').vigil.id;
  const ignored=hit(200),turned=hit(500);
  assert.equal(turned.vigil.id,id);assert.equal(turned.vigil.left,3.6);
  assert.ok(get('other','hurt').every(x=>!x.vigil),'Same AOE to the unmarked bystander has no conversion permission');
  w.act('other',{t:'vigil_spent',id,ticket:turned.ticket},510);
  w.act('target',{t:'vigil_spent',id,ticket:turned.ticket+200},515);assert.ok(player('target').vigil);
  const spend={t:'vigil_spent',id,ticket:turned.ticket};
  w.act('target',spend,520);w.act('target',spend,521);
  assert.equal(get('aid','vigil_off').length,1);assert.ok(!player('target').vigil);
  const proofs=[[ignored.ticket,4],[turned.ticket,12]];
  w.act('target',{t:'contract',seq:1,uid:'debt',slot:0,anchor:7,p:[500,505],rates:[[7,1]],proofs},530);
  assert.equal(w.foes[0].hp,484,'Only the 4 HP really lost contributes 16 damage');
  cast('other',1,'target',1000);assert.notEqual(player('target').vigil.id,id);
  assert.equal(hit(5000).vigil,undefined,'Exact expiry wins over the ground attack');
});
