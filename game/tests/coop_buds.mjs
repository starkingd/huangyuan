import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const p=[500,500],layout={spawn:p,gates:[],sites:[],scenery:[[1,575,491,0,0]],obstacles:[[575,491,6]],foes:[]};
const start=10000;
function trial(rank){
  const events=[],item={id:30,uid:'plant',rank};
  const world=new Expedition(layout,[['grower',[],item],['guest',[]]],(n,m)=>events.push([n,m]),()=>{},start);
  world.act('grower',{t:'bud_plant',p,slot:3,uid:item.uid},start);
  assert.equal(events.filter(([,m])=>m.t==='bud_state').length,2);
  const id=world.buds.keys().next().value;
  return {world,events,id,guest:world.players.get('guest'),pick:(age,hp=10,who='guest')=>{
    world.act(who,{t:'bud_pick',id,hp,max_hp:100},start+age*1000);
    return events.findLast(([n,m])=>n===who&&m.t==='bud_receipt')[1].heal;
  }};
}
{
  const {pick,world}=trial(1);
  assert.equal(pick(.9),0);assert.equal(pick(3,98),2);assert.equal(pick(3,70,'grower'),8);assert.equal(world.buds.size,0);
}
{
  const {pick}=trial(2);assert.equal(pick(0,100),0);assert.equal(pick(0),14);assert.equal(pick(0,1,'grower'),0);
}
{
  const {pick}=trial(3);assert.equal(pick(6),18);assert.equal(pick(8.99),0);assert.equal(pick(9),18);
}
{
  const {pick,world}=trial(4);assert.equal(pick(1),0);world.foes.push({p:[559,500],hp:10});
  assert.equal(pick(1),38);
}
{
  const {pick,guest,world}=trial(5);
  guest.p=[586,500];world.walls.set('wall',{p:[540,500],until:Infinity});
  assert.equal(pick(2),32);
  const other=trial(5);other.guest.p=guest.p;other.world.scenery.clear();assert.equal(other.pick(2),0);
}
{
  const {pick}=trial(6);assert.equal(pick(1,34),0);assert.equal(pick(1,30),70);
}
{
  const {pick,world}=trial(7);assert.equal(pick(2,96.5),3.5);assert.equal(pick(2,1,'grower'),56.5);
  assert.equal(world.buds.size,0);assert.equal(pick(2),0);
}
{
  const {pick,guest,world}=trial(8);assert.equal(pick(2),0);guest.p=[560,500];
  world.walls.set('wall',{p:[526,500],until:Infinity});assert.equal(pick(2),0);
  world.walls.clear();assert.equal(pick(2),58);
}
{
  for(const [age,expected] of [[0,8],[4,32],[8,99],[11.99,99],[12,0]]){
    const {pick}=trial(9);assert.equal(pick(age,1),expected);
  }
  const {world,id,events}=trial(9);world.tick(.1,start+12000);
  assert.equal(world.buds.size,0);assert.ok(events.some(([,m])=>m.id===id&&m.gone));
  world.act('guest',{t:'bud_plant',slot:0,p,uid:'plant'},start+13000);
  assert.equal(world.buds.size,0);assert.ok(events.at(-1)[1].error);
}
console.log('Shared harvest: all nine growth rules, expiry, remaining stock, and ownership passed.');
