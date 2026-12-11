import assert from 'node:assert/strict';
import test from 'node:test';
import {Expedition} from '../packaging/coop/expedition.mjs';

test('One physical coil marker, one release, only its owner may clear it',()=>{
  const events=[],p=[600,600],points=[p,[670,630],[670,555]];
  const room=new Expedition({spawn:p,gates:[],foes:[{id:0,kind:0,p:points[1],hp:260,speed:45}]},
    [['a',[{id:31,uid:'trap',rank:9}]],['b',[]]],(who,m)=>events.push([who,m]),()=>{},0);
  const plant={t:'cast',color:'f6ed8b',p,coil:[9,1]};
  const close={t:'apex_fx',art:'circuit',points,stack:9,coil:1};
  events.length=0;
  room.act('b',plant,98);room.act('a',close,99);room.act('a',plant,100);room.act('a',plant,101);
  assert.equal(events.length,1);
  assert.deepEqual(events[0][1].coil,[9,1]);
  room.act('b',close,102);room.act('a',{...close,points:[p,[740,630],points[2]]},104);
  assert.equal(events.length,1);
  room.act('a',close,110);room.act('a',close,111);
  assert.equal(events.length,2);
  assert.deepEqual(events[1],['b',{...close,owner:'a'}]);
  assert.equal(room.foes[0].hp,260,'Visual relay cannot hurt a second time');
  room.act('a',{t:'hit',id:0,amount:138},110);assert.equal(room.foes[0].hp,122);
  room.act('a',{...plant,coil:[9,2]},200);room.act('a',{...close,coil:2},8800);
  assert.equal(events.filter(e=>e[1].t==='apex_fx').length,1);
});
