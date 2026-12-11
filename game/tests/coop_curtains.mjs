import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';
import {cloth,screened} from '../packaging/coop/curtains.mjs';

const foot=[500,500],c=[550,500];
function setup(rank,scenery=[],slot=0){
  const s={id:11,uid:'ink',rank},events=[];
  const room=new Expedition({spawn:foot,gates:[],foes:[{id:0,kind:2,p:[568,500],hp:90,speed:0}],scenery,obstacles:[]},
    [['a',slot===3?[]:[s],slot===3?s:null],['b',[]]],(who,m)=>events.push([who,m]),()=>{},0);
  const a=room.players.get('a');
  const cast=(p=c,pins=[],seq=1,now=100)=>room.act('a',{t:'curtain',uid:'ink',slot,seq,p,angle:0,pins},now);
  const snap=now=>{room.tick(.05,now);return events.findLast(([who,m])=>who==='b'&&m.t==='state')[1];};
  const reply=()=>events.findLast(([,m])=>m.t==='curtain_result')[1];
  return {room,a,cast,snap,reply,events};
}
for(const rank of [2,3,4,5,6]){
  const {a,cast,reply}=setup(rank);cast();assert.equal(reply().error,'');
  const ink=cloth(a,100);
  const sees=(eye,p)=>!screened(eye,p,[ink]);
  if(rank===2){
    assert.ok(!sees([600,534],[500,534])&&sees([600,535],[500,535]));
    assert.ok(!sees([564,500],[536,500])&&sees([563.99,500],[536,500]));
  }else if(rank===3)assert.ok(sees([600,500],foot)&&!sees([550,565],[550,500]));
  else if(rank===4)assert.ok(!sees([600,500],foot)&&sees(foot,[600,500]));
  else if(rank===5)assert.ok(sees([600,500],foot)&&!sees([600,515],[500,515]));
  else {
    a.p=[500,565];
    assert.ok(screened([565,565],a.p,[cloth(a,200)]));
    assert.ok(!screened([565,500],foot,[cloth(a,200)]));
  }
}
{
  const {room,cast,snap,events}=setup(2);
  cast();const state=snap(100);
  assert.deepEqual(state.curtains,[[2,3.4,'a',550,466,550,534]]);
  assert.ok(!room.foes[0].wind,'Both teammates behind the screen avoid new lock');
  room.players.get('b').p=[570,508];snap(250);
  assert.deepEqual(room.foes[0].wind.p,[570,508],'Exposed teammate can be acquired while the first stays hidden');
  room.players.get('b').p=foot;
  cast([590,500],[],2,300);snap(1100);
  assert.ok(events.some(([,m])=>m.t==='clear'),'Existing attack runs to release, not cancelled by the replacement');
  assert.ok(!snap(4000).curtains,'Expired cloth omitted');
}
{
  const {room,cast,reply,snap,a}=setup(9,[[0,460,455,0,1],[1,525,572,1,0]],3);
  const w={p:[610,460],hp:24,until:99999};room.walls.set('610,460',w);
  const posts=[[460,455],[525,572],[610,460]];
  cast([518,498],posts);
  assert.equal(reply().error,'');assert.equal(snap(100).curtains[0].length,15);
  const bossEye=[612,522],inside=[535,501];
  assert.ok(screened(bossEye,foot,[cloth(a,200)])&&!screened(inside,foot,[cloth(a,200)]));
  room.walls.set('610,460',{...w,p:[...w.p]});
  const torn=cloth(a,300);
  assert.equal(torn.edges.length,2);assert.ok(!screened(bossEye,foot,[torn])&&screened([400,500],foot,[torn]));
  room.walls.delete('610,460');cast([518,498],posts,2,400);
  assert.ok(reply().error);assert.equal(cloth(a,400).edges.length,2,'A rejected replacement preserves surviving edge');
}
{
  const {a,cast,reply}=setup(8,[[0,550,500,0,1]]);
  cast(c,[[550,500]]);assert.equal(reply().error,'');
  assert.ok(screened([595,545],[595,455],[cloth(a,100)]));
  assert.ok(screened([595,545],[505,545],[cloth(a,1100)]));
}
{
  const {a,room,cast,reply}=setup(7,[[0,540,455,0,1],[1,540,545,1,1]]);
  cast(c,[[540,455],[540,545]]);assert.equal(reply().error,'');
  room.scenery.delete(0);assert.equal(cloth(a,200),null);
}
console.log('Shared dark curtains: all eight geometries, targeting, ownership, expiry and broken supports passed');
