import maps from './maps.json';
import {Expedition, validSeal} from './expedition.mjs';

const username = s => typeof s==='string' && /^[\p{L}\p{N}_-]{2,16}$/u.test(s);
const stub = (ns,id) => ns.get(ns.idFromName(id));
const internal = (s,action,body) => s.fetch('https://internal/'+action,{method:'POST',body:JSON.stringify(body)});
const hash = async s => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(s))),x=>x.toString(16).padStart(2,'0')).join('');
const json = (data,status=200) => Response.json(data,{status,headers:{'Cache-Control':'no-store'}});
const error = (msg,status=400) => json({error:msg},status);
const secret = () => crypto.randomUUID().replaceAll('-','')+crypto.randomUUID().replaceAll('-','');
const originOK = o => !o || o==='https://wuxing-bianjing-67026365.pages.dev' || /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(o);

export default {async fetch(req,env){
  const path=new URL(req.url).pathname, origin=req.headers.get('Origin');
  if(!originOK(origin))return error('来源不允许',403);
  const cors={'Access-Control-Allow-Origin':origin||'*','Access-Control-Allow-Headers':'Content-Type','Access-Control-Allow-Methods':'POST, OPTIONS','Vary':'Origin'};
  if(req.method==='OPTIONS')return new Response(null,{headers:cors});
  if(/^\/room\/[A-F0-9]{8}$/.test(path) && req.headers.get('Upgrade')?.toLowerCase()==='websocket')
    return stub(env.ROOM,path).fetch(req);
  if(req.method!=='POST'||!['/register','/login','/inbox','/ack'].includes(path))return error('接口不存在',404);
  const raw=await req.text();
  if(raw.length>8192)return error('请求过长',413);
  let m; try{m=JSON.parse(raw);}catch{return error('请求无效');}
  let r=username(m?.name)?await internal(stub(env.ACCOUNT,m.name),path.slice(1),m):error('用户名限 2 至 16 个汉字、字母、数字、短横线或下划线');
  r=new Response(r.body,r);for(const [k,v] of Object.entries(cors))r.headers.set(k,v);return r;
}};

// A generated high-entropy login key, not a guessable nickname, authenticates the account.
export class Account {
  constructor(ctx){this.ctx=ctx;this.db=ctx.storage;}
  async fetch(req){
    const op=new URL(req.url).pathname.slice(1),m=await req.json();
    if(op==='deliver'){
      if(!validSeal(m.item)||(m.item.rank??1)>=6)return error('无效刻印');
      await this.db.put('mail:'+m.receipt,m.item);return json({ok:true});
    }
    if(op==='register'){
      const key=secret(),digest=await hash(key);
      const made=await this.db.transaction(async tx=>{
        if(await tx.get('key'))return false;
        await tx.put('key',digest);return true;
      });
      return made?json({key}):error('此用户名已被注册',409);
    }
    if(typeof m.key!=='string'||m.key.length!==64||await hash(m.key)!==await this.db.get('key'))return error('用户名或登录密钥不正确',403);
    if(op==='ack' && Array.isArray(m.ids))await this.db.delete(m.ids.filter(x=>typeof x==='string'&&/^[a-f0-9-]{36}$/.test(x)).slice(0,64).map(x=>'mail:'+x));
    if(op==='inbox'||op==='login')return json({mail:Array.from(await this.db.list({prefix:'mail:',limit:64}),([id,item])=>({id:id.slice(5),item}))});
    return json({ok:true});
  }
}

export class Room {
  constructor(ctx,env){this.ctx=ctx;this.env=env;this.members=new Map();this.world=null;this.host='';this.timer=null;}
  async fetch(){
    const [client,socket]=Object.values(new WebSocketPair());socket.accept();
    let name='',authenticating=false,quota=0,last=Date.now(),closed=false;
    const timer=setTimeout(()=>{if(!name)socket.close(1008,'login timeout');},12000);
    let idle;
    socket.addEventListener('message',async ev=>{
      try{
        if(typeof ev.data!=='string'||ev.data.length>6144){socket.close(1008,'size');return;}
        if(Date.now()-last>=1000){last=Date.now();quota=0;}
        if(++quota>100)return;
        const m=JSON.parse(ev.data);
        if(!name){
          if(authenticating||m.t!=='hello'||!username(m.name))return;
          authenticating=true;
          const ok=await internal(stub(this.env.ACCOUNT,m.name),'verify',{key:m.key});
          const reject=msg=>{socket.send(JSON.stringify({t:'error',message:msg}));socket.close(1008,'refused');};
          if(closed)return;
          if(!ok.ok)return reject('登录已失效');
          if(this.world||this.members.size>=4||this.members.has(m.name))return reject('房间已开局、已满或账号重复');
          if(Boolean(m.create)!==!this.host)return reject(m.create?'房间号冲突，请重新建房':'没有找到等待中的房间');
          if(m.create){
            if(!maps[m.map]?.[m.diff])return reject('地图或难度无效');
            this.host=m.name;this.map=m.map;this.diff=m.diff;
          }
          name=m.name;clearTimeout(timer);
          idle=setTimeout(()=>{if(!this.world)socket.close(1000,'lobby expired');},8*60000);
          this.members.set(name,{socket,gear:null});this.lobby();return;
        }
        if(this.world){this.world.act(name,m);return;}
        if(m.t==='ready'){
          if(!Array.isArray(m.gear)||m.gear.length>4||!m.gear.every(validSeal)||new Set(m.gear.map(e=>e.uid)).size!==m.gear.length)return;
          this.members.get(name).sealed=validSeal(m.sealed)?m.sealed:null;
          this.members.get(name).gear=m.gear.map(({uid,id,rank,root,node,wear})=>({uid,id,rank,root,node,wear}));this.lobby();
        }
        if(m.t==='start' && name===this.host && this.members.size>=2 && [...this.members.values()].every(p=>p.gear)){
          this.world=new Expedition({...maps[this.map][this.diff],diff:this.diff},[...this.members].map(([k,v])=>[k,v.gear,v.sealed]),(n,msg)=>this.send(n,msg),(owner,item)=>this.queueReturn(owner,item));
          for(const [n,p] of this.world.players)this.send(n,{t:'start',fold:true,doors:true,guise:true,witness:true,shatter:true,charge:true,buds:true,needle:true,seats:true,passage:true,curtain:true,spring:true,channel:true,contract:true,forge:true,vigil:true,earth:true,forest:true,map:this.map,diff:this.diff,gear:[...p.bag.values()]});
          this.timer=setInterval(()=>{
            this.world?.tick(0.15);
            if(this.world && ![...this.world.players.values()].some(p=>p.active)){
              clearInterval(this.timer);
              const finished=[...this.members.values()];
              setTimeout(()=>{for(const peer of finished)peer.socket.close(1000,'expedition finished');},2500);
            }
          },150);
        }
      }catch{if(!closed)socket.close(1008,'invalid message');}
    });
    const gone=()=>{
      if(closed)return;closed=true;clearTimeout(timer);clearTimeout(idle);
      if(!name)return;
      const p=this.world?.players.get(name);if(p?.active)this.world.finish(p,'abandoned');
      this.members.delete(name);
      if(!this.members.size){clearInterval(this.timer);this.world=null;this.host='';}
      else if(!this.world){if(name===this.host)this.host=this.members.keys().next().value;this.lobby();}
    };
    socket.addEventListener('close',gone);socket.addEventListener('error',gone);
    return new Response(null,{status:101,webSocket:client});
  }
  send(n,msg){try{this.members.get(n)?.socket.send(JSON.stringify(msg));}catch{/* close handler cleans up */}}
  lobby(){for(const n of this.members.keys())this.send(n,{t:'lobby',host:this.host,map:this.map,diff:this.diff,team:[...this.members].map(([k,p])=>[k,!!p.gear])});}
  queueReturn(owner,item){
    const id=crypto.randomUUID();
    this.ctx.waitUntil(this.ctx.storage.transaction(async tx=>{
      await tx.put('return:'+id,{owner,item,receipt:id});await tx.setAlarm(Date.now()+100);
    }));
  }
  async alarm(){
    const rows=await this.ctx.storage.list({prefix:'return:',limit:64});
    for(const [k,r] of rows){
      const result=await internal(stub(this.env.ACCOUNT,r.owner),'deliver',r);
      if(!result.ok)throw Error('return retry');
      await this.ctx.storage.delete(k);
    }
    if(rows.size===64)await this.ctx.storage.setAlarm(Date.now()+100);
  }
}
