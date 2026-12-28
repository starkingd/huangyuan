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
// Read the presented canvas, not WebGL's cleared backbuffer. Ignore HUD and clock pixels.
async function battlePixels(page,touch,first) {
  await page.waitForTimeout(480);
  const second=await page.screenshot();
  const metrics=await page.evaluate(async frames=>{
    const pixels=[];
    for (const bytes of frames){
      const raw=Uint8Array.from(atob(bytes),c=>c.charCodeAt(0));
      const image=await createImageBitmap(new Blob([raw],{type:'image/png'}));
      const canvas=document.createElement('canvas');
      canvas.width=480;canvas.height=270;
      const ctx=canvas.getContext('2d');
      ctx.drawImage(image,0,0,480,270);
      pixels.push(ctx.getImageData(65,64,341,117).data);
      image.close();
    }
    const [a,b]=pixels;
    let changed=0,leaf=0,path=0,ink=0;
    for(let j=0;j<a.length;j+=4){
      const r=b[j],g=b[j+1],blue=b[j+2];
      if(Math.abs(a[j]-r)+Math.abs(a[j+1]-g)+Math.abs(a[j+2]-blue)>48)changed++;
      if(g>88 && g>r*1.10 && g>blue*1.09)leaf++;
      if(r>151 && r>g*1.1 && g>blue*1.21)path++;
      if(blue>r*1.35 && blue>g && blue>66)ink++;
    }
    return {changed,leaf,path,ink};
  },[first,second].map(data=>data.toString('base64')));
  console.log(touch?'touch':'desktop','battlefield pixels:',metrics);
  assert(metrics.leaf>6200 && metrics.path>630 && metrics.ink>20,'Missing terrain, path or character');
  assert(metrics.changed>32,'Static battlefield');
}
async function swordTargeting(page,image) {
  // Sample the two edges of the sword's arc, away from the character, cursor and weapon.
  const edgePixels=async name=>{
    await page.waitForTimeout(480);
    return page.evaluate(async data=>{
      const bytes=Uint8Array.from(atob(data),c=>c.charCodeAt(0));
      const frame=await createImageBitmap(new Blob([bytes],{type:'image/png'}));
      const canvas=document.createElement('canvas');
      canvas.width=480;canvas.height=270;
      const ctx=canvas.getContext('2d');
      ctx.drawImage(frame,0,0,480,270);
      frame.close();
      const pixels=ctx.getImageData(0,0,480,270).data;
      let gold=0;
      for(let y=104;y<=150;y++)for(let x=250;x<=276;x++){
        const d=Math.hypot(x-240,(y-127)/.72);
        if(Math.abs(d-34)>2)continue;
        const i=(y*480+x)*4;
        if(pixels[i]>223 && pixels[i+1]>193 && pixels[i+2]<177)gold++;
      }
      return gold;
    },(await image(name)).toString('base64'));
  };
  await page.mouse.move(825,339);
  const idle=await edgePixels('ready');
  await page.keyboard.press('a');
  const aim=await edgePixels('aim');
  await page.mouse.click(825,339);
  const fired=await edgePixels('confirmed');
  console.log('Sword aim arc pixels:',{idle,aim,fired});
  assert(aim>idle+10 && aim>fired+10,'A must arm the sword preview until the click');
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
        await page.waitForTimeout(800);
        await battlePixels(page,touch,await image('raid'));
        if(!touch)await swordTargeting(page,image);
        for(const detailed of [false,true]){
          await click(360,17);
          if(touch)await click(238,153);
          if(!detailed)await image('style');
          await click(detailed?242:192,30);
          await click(318,224);
          if(touch)await click(183,194);
          await page.waitForTimeout(550);
          await battlePixels(page,touch,await image(detailed?'paper':'smooth'));
        }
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
