// The SDK scopes these keys to the current Bilibili player and Toy.
// A random archive ID separates local copies without asking for a name or UID.
(function (host) {
  'use strict';
  const HEAD = 'hy_save_v1';
  const PART = 1000, LIMIT = 63;
  const key = (bank, index) => 'hy_' + bank + '_' + index;
  const id = () => Array.from(crypto.getRandomValues(new Uint8Array(12)), b => b.toString(16).padStart(2,'0')).join('');
  const isId = s => typeof s === 'string' && /^[a-f0-9]{24}$/.test(s);
  const isData = s => typeof s === 'string' && s.length > 0 && /^[A-Za-z0-9+/]+={0,2}$/.test(s);
  const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
  const limited = err => Number(err?.code) === 307044;
  async function checksum(payload) {
    const bytes = await crypto.subtle.digest('SHA-256',new TextEncoder().encode(payload));
    return Array.from(new Uint8Array(bytes),b=>b.toString(16).padStart(2,'0')).join('');
  }

  async function request(work) {
    let timer;
    try {
      return await Promise.race([work(),new Promise((_, reject) => {
        timer = setTimeout(()=>reject(new Error('Toy SDK timeout')),12000);
      })]);
    } finally { clearTimeout(timer); }
  }

  function header(items) {
    if (!items || typeof items !== 'object' || Array.isArray(items)) throw Error('Invalid cloud response');
    if (!Object.prototype.hasOwnProperty.call(items,HEAD)) {
      if (Object.keys(items).some(k=>k.startsWith('hy_'))) throw Error('Incomplete archive');
      return null;
    }
    const h=JSON.parse(items[HEAD]);
    if (h?.v !== 1 || !isId(h.slot) || !isId(h.rev) || ![0,1].includes(h.bank)
      || !Number.isInteger(h.n) || h.n<0 || h.n>LIMIT || !Number.isSafeInteger(h.at)
      || (h.n===0 ? h.hash!=='' : !/^[0-9a-f]{64}$/.test(h.hash))) throw Error('Invalid save header');
    return h;
  }

  async function unpack(items, h) {
    if (!h.n) return '';
    let data='';
    for (let i=0;i<h.n;i++) {
      const part=items[key(h.bank,i)];
      if (typeof part!=='string' || !part.length || part.length>PART) throw Error('Missing save data');
      data+=part;
    }
    if (!isData(data) || await checksum(data)!==h.hash) throw Error('Invalid save data');
    return data;
  }

  async function pack(head, pending) {
    // Alternate banks, so an interrupted upload cannot mutate the previous parts.
    const bank=1-head.bank, n=Math.ceil(pending.data.length/PART);
    const next={ v:1,slot:head.slot,rev:pending.rev,bank,n,at:pending.at,hash:await checksum(pending.data) };
    const items={};
    for(let i=0;i<n;i++)items[key(bank,i)]=pending.data.slice(i*PART,(i+1)*PART);
    items[HEAD]=JSON.stringify(next);
    return {items,next};
  }

  async function open(sdk, choose, report) {
    let items;
    for(let i=0;i<3;i++) {
      try { items=await request(()=>sdk.getCloudStorage()); break; }
      catch(e) {
        if (!limited(e) || i===2) throw e;
        report('请求较多，稍后重试读档…');
        await wait(1100*2**i+Math.random()*250);
      }
    }
    let head=header(items);
    if(!head) {
      head={v:1,slot:id(),rev:id(),bank:0,n:0,at:Date.now(),hash:''};
      await request(()=>sdk.setCloudStorage({[HEAD]:JSON.stringify(head)}));
    }
    const journal='huangyuan.toy.'+head.slot;
    let snapshot=await unpack(items,head);
    let pending=null, sending=null, timer=0, attempts=0, paused=false, uncertain=null;
    // The journal is only replayed after the server identifies the archive.
    const getLocal = () => {
      try {return host.localStorage.getItem(journal);} catch {return null;}
    };
    const keep = () => {
      try {
        if(pending) host.localStorage.setItem(journal,JSON.stringify(pending));
        else host.localStorage.removeItem(journal);
      } catch { /* Godot also commits a per-archive device copy. */ }
    };
    const saved=getLocal();
    if(saved) {
      const p=JSON.parse(saved);
      if(!isId(p.base) || !isId(p.rev) || !Number.isSafeInteger(p.at) || !isData(p.data)) throw Error('Invalid local journal');
      if (p.rev!==head.rev && p.data!==snapshot) {
        if(p.base===head.rev || p.previous===head.rev || await choose(p.at,head.at)) {
          pending={...p,base:head.rev,previous:null};
          snapshot=p.data;
        } else {
          host.localStorage.setItem(journal+'.backup',saved);
        }
      }
      keep();
    }
    const bridge={
      slot:head.slot,snapshot,status:pending?'待同步':'云端已同步',
      ready() { if(pending)schedule(300); },
      oversize() {
        bridge.status='云空间不足';
        report('存档过大，进度仅保存在本机。');
      },
      save(data, urgent) {
        if(!isData(data))throw Error('Invalid local progress');
        if(pending?.data===data || (!pending && data===snapshot))return;
        pending={base:head.rev,rev:id(),data,at:Date.now(),previous:uncertain??pending?.previous??null};
        keep();
        if(paused)return;
        if(!attempts) {
          bridge.status='待同步';
          schedule(urgent?80:1800);
        }
      },
      flush() {
        if(pending && !sending && !paused && !attempts) {
          clearTimeout(timer);
          return sync();
        }
      },
      retry() {
        if(paused){report('其他设备已更新存档，重新打开游戏后可选择进度。');return;}
        if(attempts){report('请求较多，正在等待重试。');return;}
        bridge.flush();
      }
    };
    function schedule(ms) {
      if(sending || paused)return;
      clearTimeout(timer);
      timer=setTimeout(sync,ms);
    }
    async function sync() {
      if(!pending || sending || paused)return;
      if(pending.data.length>PART*LIMIT){
        bridge.status='云空间不足';
        report('存档超过云端容量，进度暂存本机。整理仓库后再同步。');
        return;
      }
      sending=pending;
      bridge.status='同步中';
      try {
        const {items,next}=await pack(head,sending);
        // Compare the remote revision before writing. Never merge two raid inventories.
        const live=header(await request(()=>sdk.getCloudStorage([HEAD])));
        if(!live || live.slot!==head.slot || ![head.rev,sending.rev,sending.previous].includes(live.rev)) {
          paused=true;
          bridge.status='进度冲突';
          report('账号或云端进度已变化。本机进度已保留，请重新打开游戏。');
          return;
        }
        if(live.rev===sending.rev) {
          if(live.hash!==next.hash)throw Error('Unexpected save revision');
          head=live;
        } else {
          const update=live.rev===head.rev?{items,next}:await pack(live,sending);
          uncertain=sending.rev;
          if (pending!==sending) {
            pending.previous=uncertain;
            keep();
          }
          await request(()=>sdk.setCloudStorage(update.items));
          head=update.next;
        }
        uncertain=null;
        snapshot=sending.data;
        if(pending===sending) pending=null;
        else {pending.base=head.rev;pending.previous=null;}
        keep();
        attempts=0;
        bridge.status=pending?'待同步':'云端已同步';
      } catch(e) {
        attempts++;
        bridge.status='同步失败';
        if(attempts===1)report(limited(e)?'云存档请求较多，将自动重试。':'进度暂存本机，联网后重试同步。');
      } finally {
        sending=null;
        if(!paused && pending) {
          if(attempts>4) {
            attempts=0;
            report('云同步未成功。请在设置中重试。');
          } else schedule(attempts?1500*2**(attempts-1)+Math.random()*400:900);
        }
      }
    }
    return bridge;
  }
  host.HuangyuanSave={open};
})(globalThis);
