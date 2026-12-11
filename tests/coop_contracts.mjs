import assert from 'node:assert/strict';
import {Expedition} from '../packaging/coop/expedition.mjs';

const p=[600,600];
function scenario(rank){
  const msgs=[],gear={id:12,rank,uid:'contract'};
  const map={spawn:p,gates:[],obstacles:[],foes:[20,38,9].map((x,id)=>({id,p:[600+x,600],hp:250,kind:0,speed:0}))};
  const room=new Expedition(map,[['a',[],gear],['b',[],{...gear,uid:'other'}]],(n,m)=>msgs.push([n,m]),()=>{},0);
  const client=room.players.get('a'),[one,two,peer]=room.foes;
  let seq=0;
  function claim(now,proofs,rates,anchor=one.id,name='a',extra={}){
    const uid=name==='a'?'contract':'other';
    room.act(name,{t:'contract',uid,slot:3,seq:++seq,p:one.p,anchor,proofs,rates,...extra},now);
    return msgs.filter(([n,m])=>n===name&&m.t==='contract_result').at(-1)?.[1];
  }
  function strike(source,now){
    source.wind={p:[...p],r:25,inner:0,at:now,stamp:now-300};source.next=10000;
    for(const f of room.foes)f.next=10000;
    room.tick(.05,now);
    return msgs.filter(([n,m])=>n==='a'&&m.t==='hurt'&&m.id===source.id).at(-1)[1].ticket;
  }
  return {room,client,msgs,one,two,peer,claim,strike};
}
{
  const s=scenario(9),x=s.strike(s.one,100),y=s.strike(s.two,200);
  const bTicket=s.msgs.find(([n,m])=>n==='b'&&m.t==='hurt'&&m.id===s.one.id)[1].ticket;
  assert.ok(s.claim(400,[[bTicket,10]],[[0,1]]).error);
  assert.ok(s.claim(410,[[x,55]],[[0,1]]).error);
  s.two.p=[1450,900];s.two.hp=2;
  const paid=s.claim(600,[[x,10],[y,6]],[[0,1],[1,1]]);
  assert.equal(paid.error,'');assert.equal(paid.heal,21);assert.deepEqual(paid.spent,[[x,10],[y,6]]);
  assert.deepEqual([s.one.hp,s.two.hp,s.peer.hp],[210,0,250]);
  assert.equal(s.client.kills,1);
  assert.equal(s.msgs.filter(([n,m])=>n==='b'&&m.t==='contract_fx').length,1);
  assert.ok(s.claim(700,[[x,14]],[[0,1]]).error);
  assert.ok(s.claim(700,[[x,10]],[[0,1]],0,'b').error);
  const bPaid=s.claim(710,[[bTicket,5]],[[0,1]],0,'b');assert.equal(bPaid.heal,10);
}
{
  const s=scenario(8),a=s.strike(s.one,0),b=s.strike(s.two,100);
  let r=s.claim(400,[[a,12],[b,4]],[[0,1],[1,1]]);assert.equal(r.heal,20);assert.deepEqual(r.spent,[[a,4],[b,4]]);
  s.client.sealed.rank=6;
  r=s.claim(600,[[a,12]],[[0,1]]);assert.equal(r.heal,12);assert.deepEqual(r.spent,[[a,12]]);
}
{
  const s=scenario(7),a=s.strike(s.one,100),b=s.strike(s.one,1000);
  assert.ok(s.claim(1599,[[a,8],[b,9]],[[0,1]]).error);
  assert.equal(s.claim(1600,[[a,8],[b,9]],[[0,1]]).heal,20);
  assert.ok(s.claim(7000,[[b,9]],[[0,1]]).error);
}
for(const [rank,base] of [[2,24],[3,34],[4,30],[5,64]]){
  const s=scenario(rank);s.one.hp=220;
  const r=s.claim(100,[],rank===5?[[0,1],[1,1],[2,1]]:[[rank===3?2:0,1]],rank===3?2:0);
  assert.equal(r.error,'');assert.ok(Math.abs(r.heal-base/2)<1e-5);
}
console.log('Issued wounds, separate owners, overkill, replay, maturity, expiry and all eight blood contracts passed.');
