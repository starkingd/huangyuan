import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const p=[600,600],log=[];
const room=new Expedition({spawn:p,gates:[],foes:[{id:0,kind:2,p:[620,600],hp:90,speed:0}]},[
  ['侧行',[{id:17,uid:'runner',rank:9}],{id:38,uid:'stop',rank:9}],
  ['守阵',[{id:17,uid:'other',rank:9}]]
],(name,m)=>log.push([name,m]),()=>{},0);
const msgs=(who,t)=>log.filter(([name,m])=>name===who&&m.t===t).map(([,m])=>m);
const echo={t:'apex_fx',art:'borrow_wind',stack:9,points:[p,[630,600]]};
room.tick(.15,100);
const w=msgs('侧行','wind').at(-1);
assert.equal(w.r,23);
room.act('侧行',{t:'move',p:[630,600]},400);
room.act('侧行',echo,480);
assert.equal(msgs('守阵','apex_fx').length,0,'Anticipating a dodge cannot advertise one');
room.tick(.15,725);
assert.deepEqual(msgs('侧行','clear').at(-1),{t:'clear',id:0,stamp:w.stamp,miss:true});
assert.deepEqual(msgs('守阵','clear').at(-1),{t:'clear',id:0,stamp:w.stamp,miss:false});
assert.equal(msgs('侧行','hurt').length,0);
assert.equal(msgs('守阵','hurt').length,1);
room.act('守阵',echo,730);
assert.equal(msgs('侧行','apex_fx').length,0,'The struck client cannot borrow the dodger\'s receipt');
room.act('侧行',echo,740);
room.act('侧行',echo,750);
assert.equal(msgs('守阵','apex_fx').length,1,'One receipt produces one peer-only cosmetic');
room.tick(.15,2200);
const second=msgs('侧行','wind').at(-1);
assert.notEqual(second.stamp,w.stamp);
room.act('侧行',{t:'needle',p,slot:3,uid:'stop',seen:[[0,second.stamp]]},2320);
assert.equal(msgs('侧行','clear').at(-1).miss,undefined,'Interrupted ground warning is not a missed strike');
assert.equal(room.foes[0].hp,90,'Wind changes footing, never damage');
console.log('Feather room: simultaneous miss and hit, cancelled warning and non-replayable cosmetic passed.');
