import test from 'node:test';
import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';
import {lineBlocked} from '../packaging/coop/buds.mjs';
import {advanceForest} from '../packaging/coop/forest.mjs';
const p=[550,570], near=[605,570], mid=[700,585], outside=[1100,570];
function fixture(){
  const log=[],room=new Expedition({spawn:p,gates:[],sites:[],foes:[{id:0,kind:0,p:[690,575],hp:400,speed:0}],
    scenery:[[1,...near,0,1],[2,...mid,0,1],[3,...outside,0,1],[4,636,582,1,2]],
    obstacles:[[...near,7],[...mid,8],[...outside,7],[636,582,7]]},['a','b'].map(name=>[name,[{id:39,rank:9,uid:name},{id:39,rank:1,uid:name+'-seed'}]]),(n,m)=>log.push([n,m]),()=>{},0);
  for(const n of ['a','b'])room.act(n,{t:'forest_ready'},50);
  return {log,room};
}
test('One real forest: rush without time, then race for the same wounded trees',()=>{
  const {room,log}=fixture();
  const cast=(n,seq,at)=>room.act(n,{t:'forest',uid:n,slot:0,seq,focus:1},at);
  cast('a',1,100);assert.deepEqual([...room.forest.keys()],[1],'Claimed full focus without actual chant yields tap radius only');
  room.act('b',{t:'prop_hit',id:2,amount:12},200);
  for(const n of ['a','b'])room.act(n,{t:'forest_chant',uid:n,slot:0},250);
  cast('a',2,3250);cast('b',1,3250);
  assert.equal(room.forest.size,2);assert.equal(room.forest.get(2).owner,'a');assert.equal(room.forest.get(2).hp,48);
  assert.ok(log.some(([n,m])=>n==='b'&&m.t==='forest_result'&&m.error));
  assert.equal(lineBlocked(room,mid,mid,3250,2),false);assert.ok(room.scenery.has(3)&&room.scenery.has(4));
  for(let i=0;i<27;i++)advanceForest(room,.15,3600+i*150);
  assert.ok(room.foes[0].hp<400,'The room, not each peer, applies melee contact damage');
});
test('A planted tree is one destructible room obstacle; no expiry and no copies',()=>{
  const {room}=fixture(),spot=[523,548];
  room.act('b',{t:'forest',uid:'b-seed',slot:1,seq:1,p:spot},100);
  const [id,t]=[...room.scenery].find(([,t])=>t.plant);
  assert.equal(t.owner,'b');assert.ok(lineBlocked(room,spot,spot,100000,1));
  room.act('a',{t:'prop_hit',id,amount:22},300);assert.equal(t.hp,38);
  room.act('a',{t:'forest',uid:'a',slot:0,seq:1,focus:0},15000);
  assert.equal(room.forest.get(id).hp,38);assert.equal(room.scenery.has(id),false);
  assert.equal(lineBlocked(room,spot,spot,15000,1),false);
});
