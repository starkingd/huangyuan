// Run against a release export with Playwright and a local Chromium executable.
const { chromium, webkit, devices } = require('playwright');
const fs = require('node:fs/promises');
const os = require('node:os');
const path = require('node:path');
const http = require('node:http');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const hash = bytes => createHash('sha256').update(bytes).digest('hex');
const root = process.env.ELEMENTAL_WEB_ROOT || path.resolve(__dirname, '../build/web');
// Standard @3x logical viewports. Insets are test fixtures; production always reads WebKit.
const sizes={'11':[414,896,44],'12-13':[428,926,47],'14-15':[430,932,59],'16-18':[440,956,62]};
const group=process.argv.find(s=>s.startsWith('--pro-max='))?.split('=')[1];
if(group) assert.ok(sizes[group] && process.env.ELEMENTAL_WEBKIT,'Select a WebKit Pro Max size group');

async function savedProfile(page) {
  return page.evaluate(async () => {
    const get = request => new Promise((ok, fail) => {
      request.onsuccess = () => ok(request.result);
      request.onerror = () => fail(request.error);
    });
    for (const { name } of await indexedDB.databases()) {
      const db = await get(indexedDB.open(name));
      try {
        if (!db.objectStoreNames.contains('FILE_DATA')) continue;
        const store = db.transaction('FILE_DATA').objectStore('FILE_DATA');
        const key = (await get(store.getAllKeys())).find(k => k.endsWith('/showcase.cfg'));
        if (key) {
          const record = await get(store.get(key));
          return new TextDecoder().decode(record.contents);
        }
      } finally { db.close(); }
    }
    return '';
  });
}

async function waitForSave(page, predicate) {
  const until = Date.now() + 45000;
  do {
    const result = await savedProfile(page);
    if (predicate(result)) return result;
    await page.waitForTimeout(250);
  } while (Date.now() < until);
  throw Error('Expected saved character state was not written to IndexedDB.');
}

async function main() {
  const profile = await fs.mkdtemp(path.join(os.tmpdir(), 'elemental-browser-qa-'));
  const server = http.createServer(async (req, res) => {
    const pathname = new URL(req.url, 'http://localhost').pathname;
    let file = path.basename(pathname) || 'index.html';
    if (process.env.ELEMENTAL_WEB_ROOT && file === 'index.wasm') file = 'engine.bin';
    try {
      const bytes = await fs.readFile(path.join(root, file));
      const type = { '.wasm':'application/wasm', '.js':'text/javascript', '.html':'text/html', '.json':'application/json', '.png':'image/png' };
      const headers = { 'Content-Type':type[path.extname(file)] || 'application/octet-stream' };
      if (file === 'engine.bin') Object.assign(headers, { 'Content-Type':'application/wasm','Content-Encoding':'gzip' });
      res.writeHead(200, headers);
      res.end(bytes);
    } catch { res.writeHead(404); res.end(); }
  });
  await new Promise(ok => server.listen(0, '127.0.0.1', ok));
  const url = process.env.ELEMENTAL_PAGES_ORIGIN || ('http://127.0.0.1:' + server.address().port + (process.env.ELEMENTAL_WEB_ROOT ? '/' : '/index.html'));
  let context;
  const problems = [];
  async function open(offline = false) {
    const apple=!!process.env.ELEMENTAL_WEBKIT;
    context = await (apple?webkit:chromium).launchPersistentContext(profile, apple ? {
      ...devices['iPhone 13'],viewport:{width:390,height:844},headless:true
    } : {
      executablePath:process.env.ELEMENTAL_BROWSER, headless:true, hasTouch:true, viewport:{width:844,height:390},
      args:['--enable-unsafe-swiftshader','--use-angle=swiftshader','--autoplay-policy=no-user-gesture-required']
    });
    if (offline) await context.setOffline(true);
    const page = await context.newPage();
    page.on('pageerror', e => problems.push(e.message));
    page.on('console', e => { if (/SCRIPT ERROR|Parse Error|Compile Error/.test(e.text())) problems.push(e.text()); });
    await page.goto(url);
    await page.locator('#status').waitFor({ state:'hidden', timeout:60000 });
    return page;
  }
  const insets=new WeakMap();
  async function fitPhone(page,portrait) {
    const [short,long,cutout]=sizes[group];
    const cuts=portrait ? [cutout,0,34,0] : [0,cutout,21,cutout];
    await page.setViewportSize({width:portrait?short:long,height:portrait?long:short});
    await page.locator('#safe-frame').evaluate((el,v)=>{el.style.inset=v.map(n=>n+'px').join(' ');},cuts);
    insets.set(page,cuts);
    await page.waitForTimeout(450);
  }
  function surface(page) {
    const { width,height } = page.viewportSize();
    const [t,r,b,l]=insets.get(page)||[0,0,0,0];
    const turned=width<height;
    const w=turned?height-t-b:width-l-r, h=turned?width-l-r:height-t-b;
    return {w,h,scale:Math.min(w/480,h/270),cx:(width+l-r)/2,cy:(height+t-b)/2,turned};
  }
  function screen(page,x,y) {
    const {cx,cy,scale,turned}=surface(page), dx=(x-240)*scale,dy=(y-135)*scale;
    return turned?{x:cx-dy,y:cy+dx}:{x:cx+dx,y:cy+dy};
  }
  async function point(page,x,y) {
    const p = screen(page,x,y);
    await page.touchscreen.tap(p.x,p.y);
  }
  async function enter(page) {
    await point(page,120,186);
    await page.waitForTimeout(200);
    await point(page,440,186);
  }
  function thumbMargin(page) {
    const {w,scale}=surface(page);
    return Math.max(0,(w/scale-480)/2-24);
  }
  async function thumb(page,type,x,y,right=false) {
    const p=screen(page,x,y);
    await page.locator('canvas').dispatchEvent(type,{pointerType:'touch',pointerId:right?931:207,isPrimary:!right,clientX:p.x,clientY:p.y});
  }
  async function mapHero(page) {
    const img=require('pngjs').PNG.sync.read(await page.screenshot({scale:'css'}));
    const marks=[];
    for(let y=15;y<72;y++) for(let x=394;x<466;x++){
      const p=screen(page,x+.5,y+.5), at=(Math.floor(p.y)*img.width+Math.floor(p.x))*4;
      if(img.data.readUInt32BE(at)===0xe8e8ceff) marks.push([x,y]);
    }
    assert.ok(marks.length>=4,'Hero must be visible on the minimap');
    return [0,1].map(i=>Math.round(marks.reduce((a,b)=>a+b[i],0)/marks.length));
  }
  async function checkStick(page,dir=1) {
    const start=await mapHero(page), margin=thumbMargin(page),x=dir>0?148:90,y=dir>0?142:200;
    await point(page,300,115); await page.waitForTimeout(650);
    assert.deepEqual(await mapHero(page),start,'A ground tap must not move the hero');
    await thumb(page,'pointerdown',x,y);
    await page.waitForTimeout(250);
    assert.deepEqual(await mapHero(page),start,'Finger down defines the origin without moving');
    await thumb(page,'pointermove',x+40*dir,y);
    await thumb(page,'pointerdown',441+margin,238,true);
    await thumb(page,'pointermove',409+margin,153,true);
    await thumb(page,'pointerup',409+margin,153,true);
    await page.waitForTimeout(1000);
    const walking=await mapHero(page);
    assert.ok((walking[0]-start[0])*dir>0,'Releasing the skill thumb must not stop movement');
    await thumb(page,'pointercancel',x+40*dir,y);
    await page.waitForTimeout(150);
    const stopped=await mapHero(page);
    await page.waitForTimeout(800);
    assert.deepEqual(await mapHero(page),stopped,'Canceled joystick must stop walking');
    console.log('Joystick-only movement: ground tap ignored, independent second thumb, cancel stops the minimap marker.');
  }
  async function checkVaultSwipe(page) {
    const cdp = process.env.ELEMENTAL_WEBKIT ? null : await page.context().newCDPSession(page);
    const swipe = async (from,to) => {
      const emit = (type,y) => cdp ? cdp.send('Input.dispatchTouchEvent',{type,touchPoints:type==='touchEnd'?[]:[{...screen(page,320,y),id:1}]}) : page.locator('canvas').dispatchEvent(({touchStart:'pointerdown',touchMove:'pointermove',touchEnd:'pointerup'})[type],{
        pointerId:1687523019,pointerType:'touch',isPrimary:true,clientX:screen(page,320,y).x,clientY:screen(page,320,y).y
      });
      await emit('touchStart',from);
      for(let i=1;i<=6;i++) await emit('touchMove',from+(to-from)*i/6);
      await emit('touchEnd'); await page.waitForTimeout(220);
    };
    const names = async () => {
      const png = require('pngjs').PNG.sync.read(await page.screenshot({scale:'css'}));
      const bytes = [];
      for(let row=0;row<4;row++) for(let y=6;y<=21;y++) for(let x=225;x<269;x++) {
        const p=screen(page,x,86+30*row+y);
        bytes.push(png.data.readUInt32BE(4*(Math.floor(p.y)*png.width+Math.floor(p.x))));
      }
      return hash(JSON.stringify(bytes));
    };
    for (const [title,tab] of [['loadout',165],['craft',214],['salvage',313]]) {
      await point(page,tab,18); await page.waitForTimeout(160);
      const initial=await names();
      await swipe(190,94);
      assert.notEqual(await names(),initial,title+': swipe must advance visible rows');
      await swipe(94,190);
      assert.equal(await names(),initial,title+': reverse swipe must restore original rows');
    }
    await point(page,165,18);
    await page.waitForTimeout(160);
    console.log('Touch swipes advanced and reversed all three warehouse lists.');
    if(cdp) await cdp.detach();
  }
  try {
    const page = await open();
    if(group) await fitPhone(page,false);
    if (process.env.ELEMENTAL_WEB_IMAGE) {
      await page.waitForTimeout(800);
      await page.screenshot({ path:process.env.ELEMENTAL_WEB_IMAGE });
    }
    const other = await context.newPage();
    await other.goto(url);
    await other.getByText('游戏已在另一窗口打开。', {exact:false}).waitFor();
    if(process.env.ELEMENTAL_WEBKIT) {
      const covers=await other.locator('#status').evaluate(s=>{
        const r=s.getBoundingClientRect(),m=new DOMMatrix(getComputedStyle(s).transform);
        return Math.abs(r.width-innerWidth)<2 && Math.abs(r.height-innerHeight)<2 && Math.abs(m.b-1)<.01;
      });
      assert.ok(covers,'Launch and retry screens are landscape even when the WebKit viewport is portrait-locked');
    }
    await other.close();
    await page.bringToFront();
    await enter(page);
    if(process.env.ELEMENTAL_WEBKIT){
      await page.waitForTimeout(1200);
      if(process.env.ELEMENTAL_WEB_IMAGE) await page.screenshot({path:process.env.ELEMENTAL_WEB_IMAGE+'.after.png',scale:'css'});
      assert.equal(await page.evaluate(()=>typeof window.elementalGamePointer),'function');
    }
    const original = await waitForSave(page, data => data.includes('"vault"'));
    const plan = data => JSON.parse(data.match(/"plan":\s*(\[[^\]]+\])/)[1]);
    assert.ok(plan(original)[0]);
    const voidTest=process.argv.includes('--void-spirit');
    if(voidTest||process.argv.includes('--storm-relay')){
      // Select the real showcase seal through the scrollable warehouse, without editing its save.
      const uids=[...original.split('"vault":').pop().matchAll(/"uid":\s*"([^"]+)"/g)].map(m=>m[1]).reverse();
      const wanted=voidTest?'showcase-13-9-2':'showcase-32-9-0', target=uids.indexOf(wanted);
      assert.ok(target>=0);
      const trackY=86+119*target/(uids.length-4);
      await thumb(page,'pointerdown',469,199);
      await thumb(page,'pointermove',469,trackY);
      await thumb(page,'pointerup',469,trackY);
      async function equipRow(i){
        const before=plan(await savedProfile(page))[1];
        await point(page,330,100+30*i);await page.waitForTimeout(150);await point(page,240,118);
        return plan(await waitForSave(page,s=>s && plan(s)[1]!==before))[1];
      }
      const first=await equipRow(0);
      const diff=target-uids.indexOf(first);
      if(diff!==0){
        let left=diff;
        while(left<0||left>3){
          const rows=Math.sign(left)*Math.min(Math.abs(left),3);
          const y=rows>0?192:96;
          await thumb(page,'pointerdown',320,y);await thumb(page,'pointermove',320,y-rows*30.2);await thumb(page,'pointerup',320,y-rows*30.2);
          left-=rows;
        }
        assert.equal(await equipRow(left),wanted);
      }
      await point(page,420,248);await page.waitForTimeout(250);await point(page,420,245);
      await waitForSave(page,s=>s.includes('"carried"'));
      const margin=thumbMargin(page), start=await mapHero(page);
      if(voidTest){
        async function coreX(){
          const img=require('pngjs').PNG.sync.read(await page.screenshot({scale:'css'}));
          let total=0,count=0;
          for(let y=40;y<200;y++)for(let x=25;x<416;x++){
            const p=screen(page,x,y),k=4*(Math.floor(p.y)*img.width+Math.floor(p.x));
            if(img.data.readUInt32BE(k)===0x131325ff){total+=x;count++;}
          }
          assert.ok(count>15,'Void core should be visible on the battlefield');
          return total/count;
        }
        await thumb(page,'pointerdown',390+margin,240);
        await thumb(page,'pointerup',390+margin,240);
        await page.waitForTimeout(450);
        const before=await coreX();
        await thumb(page,'pointerdown',390+margin,240);
        await thumb(page,'pointermove',342+margin,240);
        await page.waitForTimeout(850);
        await thumb(page,'pointerup',342+margin,240);
        const after=await coreX();
        assert.ok(after<before-25,'Dragging the skill button should reposition the visible orb');
        await page.waitForTimeout(350);
        assert.ok(Math.abs(await coreX()-after)<3,'After release the core stays parked');
        if(process.env.ELEMENTAL_WEB_IMAGE)await page.screenshot({path:process.env.ELEMENTAL_WEB_IMAGE+'.void.png',scale:'css'});
        assert.deepEqual(await mapHero(page),start,'Orb steering must not move the hero');
        assert.deepEqual(problems,[]);
        console.log('Void spirit: equipped from the warehouse, summoned, steered and parked on touch WebKit.');
        return;
      }
      // Rain blades close to the hero; release the lightning in the opposite direction.
      await thumb(page,'pointerdown',441+margin,238);
      await thumb(page,'pointermove',445+margin,238);
      await thumb(page,'pointerup',445+margin,238);
      await page.waitForTimeout(1700);
      await thumb(page,'pointerdown',390+margin,240);
      await thumb(page,'pointermove',295+margin,228);
      await page.waitForTimeout(130);
      await thumb(page,'pointerup',295+margin,228);
      let moved=false;
      for(let i=0;i<12&&!moved;i++){
        await page.waitForTimeout(100);
        const here=await mapHero(page);
        moved=here.some((n,j)=>n!==start[j]);
      }
      assert.ok(moved,'Lightning actually moves the hero across planted swords without a joystick or aimed endpoint');
      assert.deepEqual(problems,[]);
      console.log('Storm relay: equipped rank nine in W, cast sword rain with Q, released W facing away and traversed the real field.');
      return;
    }
    if(process.env.ELEMENTAL_WEBKIT) {
      await checkVaultSwipe(page);
      if(group) {
        await fitPhone(page,true);
        await checkVaultSwipe(page);
      }
      await point(page,300,100);
      await page.waitForTimeout(250);
      if(process.env.ELEMENTAL_VAULT_IMAGE) await page.screenshot({path:process.env.ELEMENTAL_VAULT_IMAGE,scale:'css'});
      await point(page,110,213);
      await point(page,210,115);
      await point(page,112,118);
      await waitForSave(page,d=>d && plan(d)[0]!==plan(original)[0] && !!plan(d)[0]);
      await point(page,420,248); await page.waitForTimeout(250); await point(page,420,245);
      await waitForSave(page,s=>s.includes('"carried"'));
      await checkStick(page);
      if(group) {
        await fitPhone(page,false);
        await checkStick(page,-1);
        if(process.env.ELEMENTAL_RAID_IMAGE) await page.screenshot({path:process.env.ELEMENTAL_RAID_IMAGE,scale:'css'});
        console.log('Pro Max '+group+': warehouse, rotation, minimap and dual-thumb controls passed in both orientations.');
      }
      assert.deepEqual(problems,[]);
      console.log('WebKit phone viewport: finger taps opened details, equipped a seal and started a raid; all three lists scrolled.');
      return;
    }
    await point(page,171,98);
    const changed = await waitForSave(page, data => data && plan(data)[0] === '');
    await context.close(); context = null;
    // Remove the HTTP origin entirely so even a service worker cannot reach the files.
    server.closeAllConnections();
    await new Promise(ok => server.close(ok));
    const reopened = await open(true);
    if (process.env.ELEMENTAL_PORTRAIT) {
      await reopened.setViewportSize({width:390,height:844});
      await reopened.waitForTimeout(450);
    }
    await enter(reopened);
    // A second equipment edit can only succeed after actually loading the saved game.
    await reopened.waitForTimeout(1500);
    await checkVaultSwipe(reopened);
    await point(reopened,171,126);
    const again = await waitForSave(reopened, data => data && plan(data)[1] === '');
    assert.equal(plan(again)[0], '');
    assert.equal(again.replace(/"plan":\s*\[[^\]]+\]/, ''), changed.replace(/"plan":\s*\[[^\]]+\]/, ''));
    // Start a real expedition offline, using only the same touch targets as the phone.
    const tap = async (x,y) => { await point(reopened,x,y); await reopened.waitForTimeout(220); };
    await tap(420,248); await tap(420,245);
    await waitForSave(reopened, s => s.includes('"carried"'));
    await reopened.waitForTimeout(600);
    const {width,height} = reopened.viewportSize();
    const pad = (Math.max(width,height)*270/Math.min(width,height)-480)/2;
    const margin=Math.max(0,pad-24);
    const originX = 441+margin;
    const cdp = await reopened.context().newCDPSession(reopened);
    const finger = async (type,x,y) => cdp.send('Input.dispatchTouchEvent',{
      type,touchPoints:type==='touchEnd' ? [] : [{...screen(reopened,x,y),id:1}]
    });
    await finger('touchStart',originX,238);
    await finger('touchMove',originX-17,233);
    await reopened.waitForTimeout(250);
    if (process.env.ELEMENTAL_AIM_IMAGE) await reopened.screenshot({path:process.env.ELEMENTAL_AIM_IMAGE});
    await finger('touchEnd');
    const shot = require('pngjs').PNG.sync.read(await reopened.screenshot());
    for (const margin of [0.035,0.965]) {
      const colors = new Set();
      for(let i=0;i<50;i++) {
        const a=Math.floor((width>height?margin:0.18+i*0.012)*shot.width);
        const b=Math.floor((width>height?0.18+i*0.012:margin)*shot.height);
        const offset=(b*shot.width+a)*4;
        colors.add(shot.data.readUInt32BE(offset));
      }
      assert.ok(colors.size>=3,'Map must render into both phone screen edges');
    }
    await tap(158,248); await tap(166,85); await tap(367,20); await tap(230,139); await tap(438,22);
    if (process.env.ELEMENTAL_RAID_IMAGE) await reopened.screenshot({ path:process.env.ELEMENTAL_RAID_IMAGE });
    await tap(360,18);
    if (process.env.ELEMENTAL_TOUCH_ESCAPE) {
      await tap(180,194);
      // Reach the northwest gate using only the joystick and visible minimap marker.
      const x=45-margin;
      for (const [axis,goal,dx,dy] of [[0,401,-24,0],[1,27,0,-24]]) {
        await thumb(reopened,'pointerdown',x,185);
        await thumb(reopened,'pointermove',x+dx,185+dy);
        const deadline=Date.now()+6500;
        while ((await mapHero(reopened))[axis]>goal && Date.now()<deadline) await reopened.waitForTimeout(70);
        await thumb(reopened,'pointerup',x+dx,185+dy);
        assert.ok((await mapHero(reopened))[axis]<=goal,'Joystick reaches northwest gate');
      }
      if (process.env.ELEMENTAL_GATE_IMAGE) await reopened.screenshot({ path:process.env.ELEMENTAL_GATE_IMAGE });
      await tap(329+margin,244);
      await waitForSave(reopened, s => s.includes('"outcome": "escaped"'));
      console.log('Touch-only expedition: northwest gate extraction persisted.');
    } else {
      await tap(291,194); await tap(349,230);
      await waitForSave(reopened, s => s.includes('"outcome": "abandoned"'));
    }
    assert.deepEqual(problems, []);
    console.log('Web save passed: second tab refused, offline browser restart, two equipment edits; initial/first/final:', ...[original,changed,again].map(s => hash(s).slice(0,12)));
  } finally {
    if (context) await context.close();
    if (server.listening) {
      server.closeAllConnections();
      await new Promise(ok => server.close(ok));
    }
    await fs.rm(profile,{recursive:true,force:true,maxRetries:3,retryDelay:300});
  }
}
main().catch(e => { console.error(e); process.exitCode = 1; });
