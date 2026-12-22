// Test the exported Toy in an empty profile, independent of desktop and PWA saves.
const { chromium } = require('playwright');
const fs = require('node:fs/promises');
const path = require('node:path');
const http = require('node:http');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '../build/toy');
const types = { '.wasm':'application/wasm', '.html':'text/html', '.js':'text/javascript', '.png':'image/png' };
const server = http.createServer(async (req,res) => {
  const key = path.basename(new URL(req.url,'http://localhost').pathname);
  try {
    const bytes = await fs.readFile(path.join(root,key));
    res.writeHead(200,{'Content-Type': types[path.extname(key)] || 'application/octet-stream'});
    res.end(bytes);
  } catch { res.writeHead(404);res.end(); }
});
async function readSave(page) {
  return page.evaluate(async () => {
    const read = req=>new Promise((resolve,reject)=>{
      req.onsuccess=()=>resolve(req.result);
      req.onerror=()=>reject(req.error);
    });
    for(const {name} of await indexedDB.databases()) {
      const db = await read(indexedDB.open(name));
      try {
        if(!db.objectStoreNames.contains('FILE_DATA')) continue;
        const entries=db.transaction('FILE_DATA').objectStore('FILE_DATA');
        const keys=await read(entries.getAllKeys());
        if(keys.some(k=>k.endsWith('/showcase.cfg'))) throw Error('Unexpected unlock profile');
        const suffix=window.huangyuanCloud ? '-'+window.huangyuanCloud.slot : '';
        const save=keys.find(k=>k.endsWith('/huangyuan-toy'+suffix+'.cfg'));
        if(save)return new TextDecoder().decode((await read(entries.get(save))).contents);
      } finally {db.close();}
    }
    return '';
  });
}
async function saved(page, pattern) {
  for(let i=0;i<60;i++){
    const current=await readSave(page);
    if(pattern.test(current))return current;
    await page.waitForTimeout(300);
  }
  throw Error('Missing save state: '+pattern+' '+(await readSave(page)).slice(0,300));
}
async function main() {
  const browser=await chromium.launch({headless:true,executablePath:process.env.ELEMENTAL_BROWSER,
    args:['--enable-unsafe-swiftshader','--use-angle=swiftshader','--autoplay-policy=no-user-gesture-required']});
  try {
    await new Promise(ok=>server.listen(0,'127.0.0.1',ok));
    const url='http://127.0.0.1:'+server.address().port+'/toy/huangyuan/index.html';
    if(!process.argv.includes('--cloud-only')) for(const touch of [true,false]) {
      const prefix=touch?'phone':'pc';
      const context=await browser.newContext({hasTouch:touch,viewport:touch?{width:844,height:390}:{width:1280,height:720}});
      const page=await context.newPage();
      const errors=[];
      const image=async name=>page.screenshot({path:path.join(root,'../toy-'+prefix+'-'+name+'.png')});
      page.on('pageerror',e=>errors.push(e.message));
      page.on('console',e=>{if(/SCRIPT ERROR|Parse Error|Compile Error|^ERROR/.test(e.text())) errors.push(e.text());});
      page.on('request',r=>{if(/^https?:/.test(r.url())&&!r.url().startsWith('http://127.0.0.1:'))errors.push(r.url());});
      const click=async(x,y)=>{
        const {width,height}=page.viewportSize();
        const scale=height/270;
        const pos=[width/2+(x-240)*scale,y*scale];
        if(touch)await page.touchscreen.tap(...pos); else await page.mouse.click(...pos);
        await page.waitForTimeout(550);
      };
      try {
        await page.goto(url);
        await page.locator('#status').waitFor({state:'hidden',timeout:45000});
        assert.equal(await page.title(),'荒原');
        await saved(page,/"vault":\s*\[\]/);
        await image('vault');
        const peer=await page.context().newPage();
        await peer.goto(url);
        await peer.getByText('游戏已在另一窗口打开',{exact:false}).waitFor({timeout:5000});
        await peer.close();
        await page.bringToFront();
        await click(420,248);
        await image('map');
        await click(420,245);
        await saved(page,/"carried":/);
        await image('raid');
        await page.reload();
        await page.locator('#status').waitFor({state:'hidden',timeout:45000});
        await saved(page,/"last":\s*\{\s*"/);
        await image('restored');
        assert.deepEqual(errors,[]);
        console.log(prefix,'fresh profile, second tab lock, raid, persisted settlement OK');
      } catch(e) {await image('error');console.log(errors.slice(0,6));throw e;}
      await context.close();
    }
    if(!process.argv.includes('--local-only'))await testCloud(browser,url);
  } finally {await browser.close();server.close();}
}
async function testCloud(browser,url) {
  const accountA={}, accountB={};
  const errors=[];
  async function device(touch) {
    const context=await browser.newContext({hasTouch:touch,viewport:touch?{width:844,height:390}:{width:1280,height:720}});
    const dev={account:accountA,broken:false,writes:0};
    const page=dev.page=await context.newPage();
    page.on('pageerror',e=>errors.push(e.message));
    page.on('dialog',async dialog=>{errors.push(dialog.message());await dialog.dismiss();});
    page.on('console',e=>{if(/SCRIPT ERROR|Parse Error|Compile Error|^ERROR/.test(e.text()))errors.push(e.text());});
    await page.exposeFunction('sdkRead',keys=>{
      if(dev.broken)throw Error('Disconnected');
      return Object.fromEntries(Object.entries(dev.account).filter(([k])=>!keys?.length||keys.includes(k)));
    });
    await page.exposeFunction('sdkWrite',batch=>{
      if(dev.broken)throw Error('Disconnected');
      for(const [k,v] of Object.entries(batch)){
        assert.match(k,/^[a-z0-9_-]{1,128}$/);
        assert.equal(typeof v,'string');
        assert(Buffer.byteLength(v)<=1024);
      }
      Object.assign(dev.account,batch);
      assert(Object.keys(dev.account).length<=128);
      dev.writes++;
    });
    await page.addInitScript(()=>{
      window.toy={getCloudStorage:window.sdkRead,setCloudStorage:window.sdkWrite};
    });
    dev.boot=async()=>{
      await page.goto(url);
      await page.locator('#status').waitFor({state:'hidden',timeout:40000});
      await saved(page,/"vault":/);
    };
    return dev;
  }
  const phone=await device(true), pc=await device(false);
  try {
    await phone.boot();
    assert.equal(phone.writes,1);
    const firstId=JSON.parse(accountA.hy_save_v1).slot;
    for(const y of [248,245]){
      await phone.page.touchscreen.tap(422+180*390/270,y*390/270);
      await phone.page.waitForTimeout(650);
    }
    await saved(phone.page,/"carried":/);
    await phone.page.waitForFunction(()=>window.huangyuanCloud.status==='云端已同步');
    assert.equal(phone.writes,2);
    assert(JSON.parse(accountA.hy_save_v1).n>0);
    await phone.page.close();
    await pc.boot();
    await saved(pc.page,/"last":\s*\{\s*"/);
    await pc.page.waitForFunction(()=>window.huangyuanCloud.status==='云端已同步');
    assert.equal(pc.writes,1);
    assert.equal(firstId,JSON.parse(accountA.hy_save_v1).slot);
    const settled=JSON.stringify(accountA);
    pc.account=accountB;
    await pc.boot();
    assert.notEqual(firstId,JSON.parse(accountB.hy_save_v1).slot);
    await saved(pc.page,/"last":\s*\{\s*\}/);
    pc.account=accountA;
    await pc.boot();
    await saved(pc.page,/"last":\s*\{\s*"/);
    assert.equal(JSON.stringify(accountA),settled);
    pc.broken=true;
    await pc.page.reload();
    await pc.page.getByRole('button',{name:'仅在本机游玩'}).click();
    await saved(pc.page,/"last":\s*\{\s*\}/);
    assert.equal(JSON.stringify(accountA),settled);
    await pc.page.screenshot({path:path.join(root,'../toy-guest.png')});
    console.log('Simulated Toy SDK: phone to PC recovery, account isolation, failed read protection OK');
    assert.deepEqual(errors,[]);
  } catch(e) {
    console.log('Cloud test',errors.slice(0,8),JSON.stringify(accountA.hy_save_v1));
    await pc.page.screenshot({path:path.join(root,'../toy-cloud-error.png')}).catch(()=>{});
    throw e;
  } finally {
    await phone.page.context().close();
    await pc.page.context().close();
  }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
