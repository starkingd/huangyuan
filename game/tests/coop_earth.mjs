import test from 'node:test';
import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';
import {blockWithEarth} from '../packaging/coop/earth.mjs';

test('Stone spent by either teammate comes out of one reserve; even relocation cannot refresh it',()=>{
  const p=[500,500],room=new Expedition({spawn:p,gates:[],foes:[],obstacles:[]},
    [['a',[{id:26,uid:'mount',rank:9}]],['b',[]]],()=>{},()=>{},0);
  const a=room.players.get('a'),b=room.players.get('b');
  for(const n of ['a','b'])room.act(n,{t:'earth_ready'},1);
  room.act('a',{t:'earth',slot:0,seq:1,uid:'mount',p,axis:[1,0]},20);
  assert.equal(blockWithEarth(room,a,[540,520],30,1,100),30);
  assert.equal(blockWithEarth(room,b,[540,520],48,1,100),48);
  assert.equal(a.ward.reserve,34);
  room.act('b',{t:'move',p:[585,500]},200);const end=a.ward.end;
  room.act('a',{t:'earth',slot:0,seq:2,uid:'mount',who:'b'},220);
  assert.equal(a.ward.reserve,34);assert.equal(a.ward.end,end);
  assert.equal(blockWithEarth(room,a,[540,520],50,1,250),0);
  assert.equal(blockWithEarth(room,b,[540,520],50,1,250),34);assert.equal(a.ward,undefined);
});
