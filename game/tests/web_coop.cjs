const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const {randomBytes}=require('node:crypto');
const origin=process.env.ELEMENTAL_PAGES_ORIGIN;
if(!origin)throw Error('Set ELEMENTAL_PAGES_ORIGIN to the deployed game URL');
const run=randomBytes(4).toString('hex');
async function wait(fn,msg){
  for(let i=0;i<120;i++){if(fn())return;await new Promise(r=>setTimeout(r,200));}
  throw Error(msg);
}
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.ELEMENTAL_BROWSER,headless:true,args:[
    '--enable-unsafe-swiftshader','--use-angle=swiftshader','--disable-background-timer-throttling','--disable-renderer-backgrounding']});
  const faults=[];
  try{
    async function phone(prefix){
      const ctx=await browser.newContext({viewport:{width:844,height:390},hasTouch:true});
      const page=await ctx.newPage(),received=[];
      const state={page,received,code:''};
      page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Compile Error/.test(m.text()))faults.push(m.text());});
      page.on('websocket',ws=>{
        state.code=new URL(ws.url()).pathname.split('/').pop();
        ws.on('framereceived',f=>{try{received.push(JSON.parse(f.payload.toString()));}catch{}});
      });
      const tap=async(x,y)=>{
        const k=390/270;await page.touchscreen.tap((844-k*480)/2+k*x,k*y);await page.waitForTimeout(340);
      };
      state.tap=tap;
      await page.goto(origin);
      await page.locator('#status').waitFor({state:'hidden',timeout:90000});
      await tap(120,186);await tap(404,242);await page.waitForTimeout(1800);
      await tap(420,248);await tap(251,244);await tap(74,56);
      await page.keyboard.type(prefix+run,{delay:30});
      const registered=page.waitForResponse(r=>r.url().endsWith('/coop/register'),{timeout:16000});
      await tap(74,88);
      assert.equal((await registered).status(),200,'Registration via phone UI');
      await page.waitForTimeout(1100);
      return state;
    }
    const a=await phone('QAa');await a.tap(307,129);
    try { await wait(()=>a.received.some(m=>m.t==='lobby'),'Phone host did not create room'); }
    catch(e){console.error('Room socket:',!!a.code,'server:',a.received.map(m=>m.t==='error'?m.message:m.t),'scripts:',faults);await a.page.screenshot({path:require('node:path').join(require('node:os').tmpdir(),'coop-host-ui.png')});throw e;}
    if(process.env.ELEMENTAL_LOBBY_IMAGE){
      await a.tap(83,173);
      await a.page.screenshot({path:process.env.ELEMENTAL_LOBBY_IMAGE});
    }
    const b=await phone('QAb');await b.tap(80,128);
    await b.page.keyboard.type(a.code,{delay:40});
    await b.tap(211,130);
    await wait(()=>a.received.some(m=>m.t==='lobby'&&m.team.length===2&&m.team.every(p=>p[1])),'Guest not ready');
    await a.page.bringToFront();await a.tap(377,174);
    for(const s of [a,b])await wait(()=>s.received.some(m=>m.t==='state'&&m.team.length===2),'Both phones should receive shared world');
    assert.deepEqual(faults,[]);
    console.log('Two separate touch browser profiles registered, joined the same room and entered a live expedition.');
  }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
