// Run with node --test tests/toy_save.cjs. No Bilibili account or network needed.
const test = require('node:test');
const assert = require('node:assert/strict');
const {webcrypto} = require('node:crypto');
const vm = require('node:vm');
const script = new vm.Script(require('node:fs').readFileSync(require.resolve('../packaging/toy-save.js'),'utf8'));
const HEAD='hy_save_v1';
function cloud() {
  const remote={};
  const writes=[];
  return {
    remote,writes,
    head:()=>JSON.parse(remote[HEAD]),
    async getCloudStorage(keys) {
      return Object.fromEntries(Object.entries(remote).filter(([key])=>!keys||keys.includes(key)));
    },
    async setCloudStorage(batch) {
      writes.push(batch);
      for(const [key,value] of Object.entries(batch)) {
        assert.match(key,/^[a-z0-9_]{1,128}$/);
        assert(Buffer.byteLength(value)<=1024);
      }
      Object.assign(remote,batch);
      assert(Object.keys(remote).length<=128);
    }
  };
}
function device(sdk, storage=new Map()) {
  const tasks=new Map(), reports=[];
  const context=vm.createContext({
    crypto:webcrypto,TextEncoder,
    localStorage:{
      getItem:k=>storage.get(k)??null,
      setItem:(k,v)=>storage.set(k,v),
      removeItem:k=>storage.delete(k)
    },
    setTimeout:(fn,ms)=>{tasks.set(fn,ms);return fn;},
    clearTimeout:fn=>tasks.delete(fn)
  });
  script.runInContext(context);
  return {
    storage,tasks,reports,
    open:(choose=()=>assert.fail('Unexpected conflict'))=>context.HuangyuanSave.open(sdk,choose,s=>reports.push(s)),
    async tick(min=0) {
      assert.equal(tasks.size,1);
      const [[fn,ms]]=tasks;
      assert(ms>=min,'Expected a backoff before retry');
      tasks.delete(fn);
      await fn();
    }
  };
}
test('coalesces edits, alternates banks and restores the exact newest payload',async()=>{
  const sdk=cloud(), d=device(sdk);
  const c=await d.open();
  assert.equal(sdk.writes.length,1);
  c.save('AAAA',false);
  c.save('BBBB',false);
  const large='AZ09+/'.repeat(10500);
  c.save(large,true);
  await d.tick();
  assert.equal(sdk.writes.length,2);
  assert.equal(sdk.head().n,63);
  assert.equal((await device(sdk).open()).snapshot,large);
  c.save('BBBB',true);
  await c.flush();
  assert.equal(sdk.head().bank,0);
  assert.equal((await device(sdk).open()).snapshot,'BBBB');
  assert.equal(d.storage.size,0);
  c.save('BBBB',true);
  assert.equal(d.tasks.size,0);
});
test('does not replace malformed or incomplete data with a blank save',async()=>{
  const sdk=cloud(), c=await device(sdk).open();
  c.save('AAAA',true);
  await c.flush();
  sdk.remote.hy_1_0='BBBB';
  await assert.rejects(device(sdk).open(),/Invalid save data/);
  delete sdk.remote.hy_1_0;
  await assert.rejects(device(sdk).open(),/Missing save data/);
  sdk.remote.hy_1_0='AAAA';
  sdk.remote[HEAD]='{}';
  await assert.rejects(device(sdk).open(),/Invalid save header/);
  delete sdk.remote[HEAD];
  await assert.rejects(device(sdk).open(),/Incomplete archive/);
  assert.equal(sdk.writes.length,2);
});
test('replays unsent data after validation, never when switching accounts',async()=>{
  const sdk=cloud(), d=device(sdk);
  (await d.open()).save('AAAA',true);
  const other=await device(cloud(),d.storage).open();
  assert.equal(other.snapshot,'');
  const next=device(sdk,d.storage);
  const c=await next.open();
  assert.equal(c.snapshot,'AAAA');
  assert.equal(next.tasks.size,0);
  c.ready();
  await next.tick();
  assert.equal(d.storage.size,0);
  assert.equal((await device(sdk).open()).snapshot,'AAAA');
});
for(const local of [false,true])test('two devices: explicitly choose '+(local?'local':'cloud'),async()=>{
  const sdk=cloud(), d=device(sdk);
  const first=await d.open(), second=await device(sdk).open();
  first.save('AAAA',false);
  second.save('BBBB',true);
  await second.flush();
  await first.flush();
  assert.equal(first.status,'进度冲突');
  assert.equal(sdk.writes.length,2);
  let choices=0;
  const next=device(sdk,d.storage);
  const c=await next.open(()=>{choices++;return local;});
  assert.equal(choices,1);
  c.ready();
  if(local)await next.tick();
  else assert(d.storage.has('huangyuan.toy.'+first.slot+'.backup'));
  assert.equal((await device(sdk).open()).snapshot,local?'AAAA':'BBBB');
  assert.equal(sdk.writes.length,local?3:2);
});
test('rate limiting uses backoff, manual retry cannot bypass it',async()=>{
  const sdk=cloud(), d=device(sdk);
  const c=await d.open();
  const original=sdk.setCloudStorage;
  sdk.setCloudStorage=async()=>{throw {code:307044};};
  c.save('AAAA',false);
  await c.flush();
  assert.equal(c.status,'同步失败');
  c.retry();
  await d.tick(1500);
  sdk.setCloudStorage=original;
  await d.tick(3000);
  assert.equal(c.status,'云端已同步');
  assert.equal(d.storage.size,0);
});
test('lost write acknowledgement does not duplicate an accepted write',async()=>{
  const sdk=cloud(), d=device(sdk), c=await d.open();
  const send=sdk.setCloudStorage.bind(sdk);
  sdk.setCloudStorage=async batch=>{await send(batch);throw Error('offline');};
  c.save('AAAA',true);
  await c.flush();
  assert.equal(sdk.writes.length,2);
  await d.tick(1500);
  assert.equal(c.status,'云端已同步');
  assert.equal(sdk.writes.length,2);
});
test('a newer edit survives losing a prior ACK, even across a reload',async()=>{
  const sdk=cloud(), d=device(sdk), c=await d.open();
  const send=sdk.setCloudStorage.bind(sdk);
  sdk.setCloudStorage=async batch=>{await send(batch);throw Error('offline');};
  c.save('AAAA',true);
  await c.flush();
  c.save('BBBB',true);
  sdk.setCloudStorage=send;
  const next=device(sdk,d.storage);
  const resumed=await next.open();
  assert.equal(resumed.snapshot,'BBBB');
  resumed.ready();
  await next.tick();
  assert.equal((await device(sdk).open()).snapshot,'BBBB');
});
test('oversize journal can be resumed and shrunk without corrupting the cloud',async()=>{
  const sdk=cloud(), d=device(sdk), c=await d.open();
  const huge='A'.repeat(63004);
  c.save(huge,true);
  await c.flush();
  assert.equal(c.status,'云空间不足');
  assert.equal(sdk.writes.length,1);
  const next=device(sdk,d.storage);
  const resumed=await next.open();
  assert.equal(resumed.snapshot,huge);
  resumed.save('AAAA',true);
  await resumed.flush();
  assert.equal(d.storage.size,0);
  assert.equal((await device(sdk).open()).snapshot,'AAAA');
});
