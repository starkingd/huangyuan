import test from 'node:test';
import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

function setup(rank){
  const gear={id:29,rank,uid:'own'},log=[];
  const map={spawn:[540,636],gates:[],obstacles:[],foes:[]};
  const w=new Expedition(map,[['a',[gear]],['b',[]]],(n,m)=>{if(n==='a')log.push(m);},()=>{},0);
  let seq=0;
  const act=(op,msg={},now=100)=>w.act('a',{t:'forge',op,uid:'own',slot:0,seq:++seq,power:1,...msg},now);
  const build=()=>act('build',{p:[600,600],axis:[0,1]});
  const draw=(seed,now)=>act('draw',{seed},now);
  const at=(x,y)=>w.walls.get([x,y].join(','));
  const plate=(x,y,owner='a',metal=true)=>w.act(owner,{t:'wall',p:[x,y],color:'aaaaaa',metal},100);
  const blades=()=>w.swords.map(x=>x.p.join(',')).sort();
  return {w,act,build,draw,at,plate,log,blades};
}
test('Each iron rank releases exactly its own selection from the current room grid',()=>{
  for(let r=2;r<=9;r++){
    const {w,build,draw,at,plate,log,blades}=setup(r);
    build();assert.equal(w.walls.size,5);
    at(600,588).hp=9;
    w.players.get('a').p=[574,622];
    w.foes=[{hp:10,p:[620,576]},{hp:0,p:[600,624]}];
    plate(612,600);plate(624,600);plate(624,588);plate(636,588,'b');plate(624,576,'a',false);
    draw([2,3,5,8,9].includes(r)?[600,600]:null);
    const col=[576,588,600,612,624].map(y=>'600,'+y);
    const want={2:[col[2]],3:col.slice(1,4),4:[col[1]],5:[...col.slice(0,2),...col.slice(3)],6:col.slice(3),7:[col[0]],8:col,9:[...col,'612,600','624,600','624,588']}[r];
    assert.deepEqual(blades(),want.sort(),'rank '+r);
    assert.equal(log.at(-1).error,'');assert.ok(at(636,588)&&at(624,576));
    w.act('a',{t:'forge',op:'draw',uid:'own',slot:0,seq:2,power:1,seed:[600,600]},101);
    assert.deepEqual(blades(),want,'Replayed receipt cannot mint swords');
  }
});
test('A missing joint, a stale seed and a full field never redeem the wrong material',()=>{
  const {w,build,draw,act,plate,at,blades,log}=setup(9);
  w.map.obstacles=[[600,600,10]];build();assert.equal(w.walls.size,0,'Build is atomic');
  w.map.obstacles=[];build();
  for(const y of [636,648,660,672,684])plate(600,y);
  plate(612,648);
  w.chip(at(600,636),24);draw([600,636]);
  assert.equal(blades().length,0);assert.notEqual(log.at(-1).error,'','Explicit severed seed cannot become a global recall');
  w.swords=Array.from({length:262},()=>({p:[100,100],until:9000}));draw([600,624]);
  assert.ok(at(600,624));assert.equal(blades().length,262);
  w.swords=[];draw([600,624]);assert.equal(blades().length,5);assert.ok(at(600,648));
  act('build',{p:[624,576],axis:[1,0],slot:3});assert.notEqual(log.at(-1).error,'','Cannot use a bag item as sealed gear');
  build();draw([600,600],12000);assert.equal(blades().length,5,'Expiry applies before the next room tick');
});
