import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const src=[500,500], log=[];
const room=new Expedition({spawn:src,gates:[],foes:[{id:0,kind:0,p:[605,500],hp:150,speed:50}]},
  [['a',[{id:5,uid:'deep',rank:8}]],['b',[]]],(name,m)=>log.push([name,m]),()=>{},0);
const cast={t:'cast',tide:8,color:'8ee5ff',source:src,p:[540,500]};
const last=()=>log.at(-1)[1];
room.act('a',cast,100);
assert.deepEqual(last(),{t:'fx',from:src,p:cast.p,color:cast.color,tide:8});
room.act('b',cast,150);
assert.equal(last().tide,undefined);
room.act('b',{t:'hit',id:0,amount:1,tide:true},175);
assert.equal(room.foes[0].tideUntil,undefined);
room.act('a',{...cast,source:[800,500]},200);
assert.equal(last().tide,undefined);
room.act('a',{t:'hit',id:0,amount:18,tide:true},300);
assert.equal(room.foes[0].hp,131);
assert.equal(room.foes[0].tideUntil,750);
room.tick(.1,400);
assert.ok(Math.abs(room.foes[0].p[0]-602.65)<1e-6,'movement follows the shared 47% speed');
room.tick(.1,800);
assert.ok(Math.abs(room.foes[0].p[0]-597.65)<1e-6,'slow expires on the room clock');
room.act('a',{t:'hit',id:0,amount:1,tide:true},2400);
assert.equal(room.foes[0].tideUntil,750,'expired cast cannot refresh the slow');
console.log('Co-op tide visuals, damage and slow expiry: passed');
