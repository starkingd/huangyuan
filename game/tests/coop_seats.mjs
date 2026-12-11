import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const p=[500,500];
function setup(rank,points,obstacles=[]){
  const log=[],item={id:37,rank,uid:'space'}, foes=points.map((q,id)=>({kind:0,id,p:q,hp:200,speed:0}));
  const room=new Expedition({spawn:p,foes,gates:[],obstacles},[['a',[],item],['b',[item]]],(n,m)=>log.push([n,m]),()=>{},0);
  let seq=0;
  const cast=(aim,seen,who='a',extra={})=>{
    room.act(who,{t:'seats',slot:who==='a'?3:0,uid:item.uid,seq:++seq,p:aim,seen,...extra},100);
    return log.findLast(([n,m])=>n===who&&m.t==='seats_result')[1].error;
  };
  return {room,cast,log};
}
for(const [r,pos,aim,dst] of [[2,[580,500],[580,500],[628,500]],[3,[580,500],[580,512],[580,544]],
  [4,[564,500],[564,500],[512,500]],[6,[580,500],[600,509],[620,518]]]){
  const {room,cast}=setup(r,[pos]);assert.equal(cast(aim,[0]),'');assert.deepEqual(room.foes[0].p,dst);
}
{
  const {room,cast}=setup(5,[[555,500]]);
  assert.ok(cast([555,500],[0]));
  room.walls.set('wall',{p:[589,500],hp:24,until:6000});
  assert.equal(cast([555,500],[0]),'');assert.deepEqual(room.foes[0].p,[603,500]);
}
{
  const {room,cast}=setup(7,[[560,500]]);
  room.foes[0].p=[610,500];room.foes[0].hp=19;
  assert.equal(cast([610,500],[0]),'');assert.deepEqual(room.foes[0].p,[560,500]);assert.equal(room.foes[0].hp,19);
}
{
  const {room,cast}=setup(8,[[590,482],[590,518],[595,500]]);
  assert.ok(cast([590,500],[0,1]));
  room.foes[2].hp=0;room.walls.set('blocked',{p:[590,558],hp:24,until:500});
  assert.ok(cast([590,500],[0,1]));assert.deepEqual(room.foes[0].p,[590,482]);
  room.walls.clear();
  assert.equal(cast([590,500],[0,1]),'');assert.deepEqual(room.foes.slice(0,2).map(f=>f.p),[[590,442],[590,558]]);
}
{
  const {room,cast,log}=setup(9,[[531,500],[632,500]],[[580,500,8]]);
  room.foes[1].boss=true;room.foes[1].wind={at:1000,p:[530,500]};
  room.players.get('b').p=[531,500];
  assert.ok(cast([632,500],[1,0]));assert.deepEqual(room.foes[1].p,[632,500]);
  room.players.get('b').p=p;
  assert.ok(cast([632,500],[1,0],'a',{uid:'missing'}));
  assert.equal(cast([632,500],[1,0]),'');assert.deepEqual(room.foes.map(f=>f.p),[[632,500],[531,500]]);
  assert.deepEqual(room.foes[1].wind,{at:1000,p:[530,500]});
  assert.ok(cast([632,500],[1,0],'b'),'A racing stale command cannot reverse the first exchange');
  assert.equal(log.filter(([,m])=>m.t==='seats_fx').length,2,'One paired event per client');
  assert.ok(room.foes.every(e=>e.hp===200));
}
console.log('All eight co-op seating forms and atomic exchange checks passed');
