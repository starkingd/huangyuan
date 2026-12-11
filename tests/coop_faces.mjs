import assert from 'node:assert/strict';
import test from 'node:test';
import {Expedition} from '../packaging/coop/expedition.mjs';

const p=[600,600], site=[615,622], tree=[565,614], rock=[574,630];
function setup(rank){
  const events=[],foes=[[655,600],[650,628],[568,600]].map((pos,id)=>({id,p:pos,kind:id,boss:id!==1,hp:260,speed:12}));
  const room=new Expedition({spawn:p,map:0,gates:[],sites:[{p:site,kind:0}],obstacles:[],scenery:[[0,...tree,0,1],[1,...rock,1,0]],foes},
    [['guest',[{id:24,uid:'face',rank}]],['host',[]]],(name,m)=>events.push([name,m]),()=>{},0);
  const actor=room.players.get('guest');
  const cast=(aspect,ref,pos,extra={})=>room.act('guest',{t:'guise',uid:'face',slot:0,aspect,ref,p:pos,...extra},1000);
  return {room,actor,cast,events};
}
test('Witnesses belong to individual observers and are captured by the room at the instant of casting',()=>{
  const {room,actor,cast,events}=setup(9);
  room.walls.set('624,600',{p:[624,600],hp:18,until:Infinity});
  cast('chest',0,site,{mask:{rank:9,seen:[]},skin:{boss:true}});
  assert.deepEqual(actor.guise.seen,[2]);assert.deepEqual(events.at(-1)[1].mask.seen,[2]);
  room.walls.clear();
  assert.ok(room.believes(actor,room.foes[0]));assert.ok(room.believes(actor,room.foes[1]));assert.ok(!room.believes(actor,room.foes[2]));
  cast('chest',0,site,{mask:{seen:[]}});assert.deepEqual(actor.guise.seen,[0,2]);
  room.map.obstacles=[[624,600,8]];cast('chest',0,site);assert.deepEqual(actor.guise.seen,[2]);
  room.map.obstacles=[];room.foes[0].p=[745,600];cast('chest',0,site);assert.ok(actor.guise.seen.includes(0));
  room.foes[0].p[0]+=.01;cast('chest',0,site);assert.ok(!actor.guise.seen.includes(0));
  room.tick(.01,13001);assert.equal(actor.guise,undefined,'Time alone expires the mask');
});
test('Every lower disguise has its own real model and recognition condition',()=>{
  for(let rank=2;rank<=8;rank++){
    const {room,actor,cast}=setup(rank);
    const foe=room.foes[1],different={...foe,kind:0};
    cast('mote',-1,p,{skin:{tag:''}});assert.ok(!actor.guise);
    if(rank===2){
      cast('prop',1,rock);assert.ok(!actor.guise);cast('prop',0,tree);
      actor.p=[612,600];assert.ok(room.believes(actor,foe));actor.p[0]+=.1;assert.ok(!room.believes(actor,foe));
    }else if(rank===3){
      cast('prop',1,rock);foe.p=[640,600];assert.ok(room.believes(actor,foe));foe.p[0]-=.1;assert.ok(!room.believes(actor,foe));
    }else if(rank===4){
      cast('chest',0,site);assert.ok(room.believes(actor,foe));room.opened.add(0);assert.ok(!room.believes(actor,foe));
    }else if(rank<=7){
      cast('foe',0,room.foes[0].p);assert.ok(!actor.guise);cast('foe',1,foe.p);
      if(rank===7){foe.p=[648,600];assert.ok(room.believes(actor,different));foe.hp=0;assert.ok(!room.believes(actor,different));}
      else {assert.equal(room.believes(actor,foe),rank===5);assert.equal(room.believes(actor,different),rank===6);}
    }else{
      cast('chest',0,site);assert.ok(!actor.guise);cast('prop',0,tree);
      assert.deepEqual(actor.guise.seen,[0,1,2]);assert.ok(!room.believes(actor,foe));
    }
  }
});
