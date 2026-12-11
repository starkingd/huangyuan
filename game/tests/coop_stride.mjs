import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const p=[480,480], log=[];
const room=new Expedition({spawn:p,gates:[],foes:[]},
  [['runner',[{id:8,uid:'stride',rank:9}]],['watcher',[]]],(name,m)=>log.push([name,m]),()=>{},0);
const bend={t:'apex_fx',art:'wind_bend',stack:9,points:[[462,480],p,[480,498],[462,498]]};
const send=(who,what)=>room.act(who,what,200);
log.length=0;
send('runner',bend);
assert.equal(log.length,0,'Open ground supplies no corner');
room.walls.set('peg',{p:[456,504],until:1000});
send('watcher',bend);
send('runner',{...bend,stack:8});
send('runner',{...bend,points:[...bend.points.slice(0,3),[450,510]]});
assert.equal(log.length,0,'Only the actual rank, close peg, and real owner qualify');
send('runner',bend);
assert.deepEqual(log,[['watcher',bend]],'Only the observer receives the world-space arc');
room.walls.clear();log.length=0;
send('runner',bend);
assert.equal(log.length,0,'Destroying the tile removes support immediately');
