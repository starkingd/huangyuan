import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const home=[600,600],end=[680,600],mail=[];
const room=new Expedition({spawn:home,gates:[],foes:[{id:0,kind:0,p:[640,600],hp:100,speed:50}]},
  [['a',[{id:22,rank:9,uid:'hot'}],{id:22,rank:2,uid:'wick'}],['b',[]]],(n,m)=>mail.push([n,m]),()=>{},0);
function act(n,msg,now){mail.length=0;room.act(n,msg,now);return mail.map(row=>row[1]);}
const place=(rank,id,p)=>({t:'cast',p,color:'ff9864',coal:[rank,id]});
const burn=(id,r,p,wicks)=>({t:'cinder_fx',p,r,coal:id,wicks});
assert.deepEqual(act('b',place(9,1,home),0),[]);
assert.deepEqual(act('a',place(8,1,home),0),[]);
assert.deepEqual(act('a',place(9,1,home),10)[0].coal,[9,1]);
assert.equal(mail[0][0],'b');
assert.deepEqual(act('a',place(9,1,end),20),[],'Retransmission cannot invent a second furnace');
assert.deepEqual(act('a',place(2,2,end),40)[0].p,end);
assert.deepEqual(act('b',burn(1,84,home,[2]),3500),[],'Another owner cannot consume this marker');
assert.deepEqual(act('a',burn(1,84,end,[2]),3500),[],'Origin must be the planted location');
const [fx]=act('a',burn(1,84,home,[1,2,2,900]),3500);
assert.equal(fx.kiln,1);
assert.deepEqual(fx.wicks,[[...end,2]]);
assert.deepEqual(act('a',burn(1,84,home,[2]),3600),[]);
assert.deepEqual(act('a',burn(2,52,end,[]),4000)[0].wicks,[]);
assert.equal(room.foes[0].hp,100,'Relaying a cosmetic is not a second authority for damage');
act('a',place(9,3,home),6000);act('a',place(9,4,end),6010);
room.walls.set('wall',{p:[640,600],until:13000,hp:24});
assert.deepEqual(act('a',burn(3,84,home,[4]),6100)[0].wicks,[],'Solid terrain cannot advertise a burning route');
assert.deepEqual(act('a',burn(4,84,end,[3]),19100),[],'Expired marker cannot burn later');
assert.equal(act('a',{t:'cinder_fx',p:home,r:44},20100)[0].wicks,undefined,'Old releases still render a single flash');
console.log('Cinder room: planted positions, ownership, shared grounded fire fronts, expiry and no duplicate damage passed.');
