// The jade mask is modelled in the same units as the play field. +Y up, +Z forward.
// Each named piece is a rigid joint. It is shared by the battle and the save selector.
import {part,face,cut,print,group,shade,diamond,line,turn,bake} from './press.mjs';

const soot=0x0b121e, ink=0x131d2e, midnight=0x1d2d43, dusk=0x344962, silk=0x4a6c80;
const pearl=0xfff9dc, porcelain=0xf1f6e9, mist=0xa5c4c8, frost=0xd7e8e4;
const jade=0x5cebd7, pine=0x206765, malachite=0x32a493;
const gilt=0xc68842, brass=0xf4bf63, glint=0xffe59d, crimson=0xaf2228, scarlet=0xf43b23;
const signs=[-1,1], tau=2*Math.PI;
const mix=(a,b,t)=>a.map((q,i)=>q+(b[i]-q)*t);
const add=(a,b,k=1)=>a.map((q,i)=>q+b[i]*k);
const asPaint=(c,i)=>Array.isArray(c)?c[i%c.length]:c;

// A continuous surface between neighbouring cross sections. Use one pigment per plane.
function loft(rings,n=12,phase=0){
  let last;
  for (const [y,rx,rz,c,x=0,z=0,slope=0] of rings) {
    const pts=Array.from({length:n},(_,i)=>{
      const a=phase+tau*i/n;
      return [x+rx*Math.sin(a),y+slope*Math.cos(a),z+rz*Math.cos(a)];
    });
    for(let i=0;i<n;i++){
      const j=(i+1)%n;
      if(last)face(asPaint(c,i),last[i],last[j],pts[j],pts[i]);
      else face(asPaint(c,i),[x,y,z],pts[j],pts[i]);
    }
    last=pts;
  }
  const [y,,,c,x=0,z=0]=rings.at(-1);
  for(let i=0;i<n;i++)face(asPaint(c,i),[x,y,z],last[i],last[(i+1)%n]);
}

// The cross-section is a sharp diamond, not a cylinder. Changing yaw along the
// length creates a real folded edge that remains visible at glancing angles.
function fold(nodes,front,side,under=soot) {
  let prev;
  for (const [i,[x,y,z,w,d,a=0]] of nodes.entries()){
    const C=[x,y,z], W=[Math.cos(a),0,-Math.sin(a)], N=[Math.sin(a),0,Math.cos(a)];
    const pts=[add(C,W,-w),add(C,N,d),add(C,W,w),add(C,N,-d*.73)];
    if(prev)for(let j=0;j<4;j++){
      const col=asPaint([front,side,under,under][j],i-1),next=(j+1)%4;
      face(col,prev[j],prev[next],pts[next],pts[j]);
    }
    else face(under,...pts);
    prev=pts;
  }
  face(asPaint(side,0),...prev);
}

function stud(x,y,z,r,c) {
  const points=[[x-r,y,z],[x,y+r*1.24,z],[x+r,y,z],[x,y-r*1.24,z]];
  for(let i=0;i<4;i++)face(shade(c,[1.16,1,.74,.89][i]),points[i],points[(i+1)%4],[x,y,z+r*.59]);
}

const hair=[ink,midnight,soot,ink,0x101725,midnight];
const cloth=[ink,midnight,0x213646,0x122136,0x20314a,midnight];
const braid=[brass,gilt,glint,brass,gilt];
part('visage',()=>{
  // Hairline and nape, wrapping the mask on all three sides.
  loft([[-5,3.5,3.7,soot,0,-1],[-2,6.1,5.7,soot,0,-.6],
    [2.4,6.55,6.03,hair,0,-.57],[5,5.6,5.5,hair,0,-.71],[6.8,3.1,3.7,midnight,0,-1.48],
    [7.25,1.44,1.86,ink,0,-1.85]],16);
  // A curved porcelain mask. Decorations are projected on the same panels.
  for(const s of signs){
    const map=([x,y],lift=0)=>[x*s,y,6.29-x*.185+y*.026+lift];
    const edge=[[0,5.05],[2.98,4.75],[5.56,3.23],[5.25,-.75],[4.58,-2.69],[2.58,-4.28],[0,-5.58]];
    for(let i=0;i<edge.length-1;i++){
      const a=map(edge[i]),b=map(edge[i+1]);
      const rear=p=>[p[0]*1.06,p[1]*.97,p[2]-3.9];
      face(i===4?mist:0x839f9e,a,b,rear(b),rear(a));
      face(s===1?frost:porcelain,a,b,map([0,.31]));
    }
    const inkmark=(c,p,h=.06)=>face(c,...p.map(v=>map(v,h)));
    inkmark(s===1?0xb0c6c3:0xc9d9d0,[[5.44,2.12],[5.18,-.7],[4.55,-2.64],[2.73,-4.13],[4.23,-1.75]]);
    inkmark(0xb43122,[[.8,.12],[2.23,1.59],[5.42,2.22],[4.84,1.78],[2.65,1.16]],.11);
    inkmark(soot,[[.64,.11],[2.95,1.12],[5.36,1.59],[3.44,-.42],[2.18,-.59]],.16);
    inkmark(0x061321,[[4.7,1.48],[5.39,2.06],[4.39,.38]],.17);
    inkmark(0x28beaf,[[1.36,.14],[3.78,.84],[3.11,-.11],[2.35,-.26]],.22);
    inkmark(0xbffff0,[[2.02,.25],[3.43,.74],[2.74,-.06]],.28);
    inkmark(crimson,[[3.79,-1.08],[5.18,.23],[4.86,-1.05],[2.06,-2.58]],.13);
    inkmark(gilt,[[.05,-5.48],[1.5,-4.66],[.08,-4.89]],.17);
    face(s===1?mist:pearl,map([0,.04],.12),map([1.12,-1.82],.21),[0,-2.17,7.03]);
    // Ear caps and two amber studs over a black fastening.
    stud(s*5.77,-.39,2.29,1.36,brass);
  }
  print(diamond(0,2.54,1.12,2.04),crimson,6.55);
  print(diamond(0,2.84,.49,1.02),scarlet,6.68);
  print(diamond(0,3.32,.24,.51),glint,6.79);
  print([[-.96,-3.21],[0,-3.44],[.96,-3.21],[0,-3.08]],0x747978,6.45);

  // Combed locks end in individually notched points rather than a circular cap.
  for(let i=-5;i<=5;i++){
    const a=i*.498+Math.PI, x=Math.sin(a), z=Math.cos(a);
    const row=(y,r,w,h,k=0)=>[x*r+Math.sin(a+k)*.4,y,z*r-1,w,h,a+k];
    const tint=i%3===0?dusk:midnight;
    fold([row(6.9,1.66,1.,.5,-.2),row(5.86,4.4,1.52,.86),row(3.41,6.23,1.77,.95),
      row(-1.28,6.13,1.54,.8),row(-5.7-.86*Math.cos(i*3),5.86,.02,.02,.13)],
      [midnight,tint,midnight,ink],[ink,midnight,ink,soot]);
  }
  for(const s of signs){
    fold([[s*.44,6.82,1.3,1.4,.66],[s*2.6,5.52,4.11,2.26,1.26,s*.25],
      [s*4.43,3.92,5.51,1.36,.78,s*.54],[s*5.92,2.52,4.7,.16,.1,s*.74]],
      [dusk,midnight,soot],[midnight,ink,soot]);
    fold([[s*3.68,5.,2.8,1.48,.7,s*.49],[s*5.76,2.77,4.34,1.14,.98,s*.62],
      [s*6.06,-1.21,4.18,.95,.76,s*.78],[s*4.9,-6.92,4.2,.03,.02,s*.86]],
      midnight,soot);
    fold([[s*5.6,4,2.24,1.28,.78,s*.95],[s*6.84,0,1.71,1.2,.91,s*1.24],
      [s*7.23,-3.43,1.1,.74,.51,s*1.47],[s*8.66,-5.53,.15,.03,.04,s*1.4]],ink,midnight);
  }
  fold([[-1.33,6.67,2.17,1.56,.85],[-2.22,5.43,5.39,1.6,.83],
    [-2.3,4.03,6.16,.85,.52],[-1.42,2.16,6.61,.025,.03]],
    [midnight,dusk,midnight],[ink,midnight,ink]);

  // A pinned knot, tied with cinnabar cord.
  loft([[5.9,2.34,2.36,soot,0,-2.71],[7.56,2.26,2.2,scarlet,0,-2.94],
    [7.92,2.42,2.28,brass,0,-3.05],[8.76,2.85,2.77,midnight,-.32,-3.51],
    [10.16,2.55,2.38,hair,-.56,-4],[10.82,1.1,1.32,ink,-1.18,-4.26]],11);
  group(0,7.22,-2.38,0,-.06,()=>{
    print(turn([[-7.4,-.31],[5.48,-.32],[7.64,0],[5.28,.29],[-7.46,.26]],-.12),brass,0,.46,gilt);
    stud(-6.86,.82,.38,1.12,jade);
    stud(0,-.37,2.19,1.34,brass);
    stud(0,-.35,2.72,.88,scarlet);
  });
});

part('longhair',()=>{
  // Origin is the tie at the back of the head. Broad swept centre, two finer outer locks.
  fold([[0,.1,0,1.81,1.5,Math.PI],[0,.61,-3.23,3.28,1.7,Math.PI],
    [-1.12,-3.3,-6.81,4.13,1.65,Math.PI+.12],[-1.35,-8.5,-8.45,4.29,1.05,Math.PI+.29],
    [.36,-15.56,-10.23,3.46,.92,Math.PI-.13],[-.9,-21.12,-12.43,2.35,.76,Math.PI-.3],
    [-5.01,-24.36,-13.91,.03,.045,Math.PI-.33]],
    [dusk,midnight,0x152234,ink,ink,soot],[midnight,soot,soot,0x101928,midnight,soot]);
  for(const s of signs){
    fold([[.5*s,.13,-1.91,.6,.6],[2.4*s,-1.22,-5.42,1.49,1.61],
      [s*3.73-1,-6.33,-7.36,1.42,1.11],[s*3.54,-13.62,-9.61,1.22,.8],
      [s*4.6,-18.92,-11.42,.55,.42],[s*5.6-2.3,-21.81,-12.48,.01,.01]],
      [midnight,ink,soot,ink,soot],[dusk,midnight,midnight,ink,soot],ink);
  }
  fold([[-.73,.13,-2.02,.27,.51,Math.PI],[-1.93,-3.41,-8.51,.59,.33,Math.PI],
    [-1.97,-8.22,-9.83,.5,.29,Math.PI],[-.42,-15.3,-11.36,.035,.01,Math.PI]],dusk,midnight);
});
part('chignon',()=>{
  for(const s of signs){
    fold([[.3*s,-.42,.93,.54,.47],[2.51*s,.68,-.4,1.55,.99,s*.33],
      [4.66*s,1.08,-.91,.7,.43,s*.75],[5.26*s,.73,-1.27,.01,.03]],scarlet,crimson,crimson);
  }
  stud(0,.03,1.37,1.01,brass);
});

part('lapels',()=>{
  // Waist is y=0; cross-collar sits over the upper portion of the robe.
  loft([[-3.2,5.57,4,soot],[.5,4.16,3.06,midnight],[5.9,5.67,3.8,cloth],
    [8.51,6.18,3.85,midnight],[9.72,3.82,3.16,ink],[11.68,2.7,2.43,soot]]);
  for(const s of signs){
    const p=[s*4.5,9.37,2.33], q=[-s*.18,3.96,4.12], b=[s*3.1,10.36,2.84];
    face(s===-1?mist:frost,p,q,b);
    face(0x50898b,p,[s*5.07,8.36,2.43],[s*1.55,2.33,3.9],q);
    face(ink,b,q,[0,7.9,4.01]);
  }
  face(frost,[3.63,9.72,3.35],[-2.4,1.06,3.96],[-.57,1.27,4.11],[4.38,9.27,3.24]);
  // The narrow sash and side cords keep the waist distinct from the two broad sleeves.
  loft([[-1.2,5.33,4.03,ink],[-.85,5.38,4.08,braid],[.8,5.22,3.87,0x1b2e3e],
    [1.31,5.28,3.98,braid],[1.94,5.41,4.03,crimson],[2.44,5.22,3.97,ink]]);
  stud(0,.29,4.14,1.68,brass);
  stud(0,.3,4.77,1.04,pine);
  stud(-.05,.49,5.27,.59,jade);
  for(const s of signs)stud(s*3.18,.17,3.09,.72,glint);
  loft([[9.21,2.87,3.43,soot],[10.4,3.32,3.21,ink],[11.2,3.2,2.8,0xafe1de]]);
});
part('pendant',()=>{
  fold([[0,0,0,.42,.26],[.22,-3.44,.77,.38,.27],[.5,-5.77,1.11,.39,.27]],scarlet,crimson);
  stud(.52,-5.93,1.28,1.26,brass);
  stud(.52,-5.79,1.93,.81,jade);
  fold([[.5,-6.73,1.19,.33,.29],[.8,-9.2,1.78,1.19,.76],[1.12,-10.12,2.01,1.36,.49]],scarlet,crimson,crimson);
});

// Paint the mountains across the pleats instead of overlaying a flat decal.
function wash(rows,peak,tints) {
  for(let j=0;j<rows.length-1;j++){
    const a=rows[j],b=rows[j+1];
    for(let k=0;k<a.length-1;k++){
      const c=Array.isArray(tints[j])?tints[j][k%tints[j].length]:tints[j];
      face(c,a[k],a[k+1],b[k+1],b[k]);
    }
  }
  for(let k=0;k<peak.length;k++){
    const low=rows[2],high=rows[0],h=peak[k];
    if(!h)continue;
    const p=add(mix(mix(low[k],high[k],h),mix(low[k+1],high[k+1],h),.47),[0,0,.09]);
    face(0x638b91,low[k],p,low[k+1]);
  }
}
for(const s of signs) {
  const suffix=s===1?'R':'L';
  part('robe'+suffix,()=>{
    // Wrap a split skirt from front to back. Alternate long and short pleats.
    const rows=[[],[],[],[],[],[]];
    for(let i=0;i<=12;i++){
      const t=i/12, a=.062+t*3.02;
      const r=i%2?1.054:.97;
      const top=[s*4.8*Math.sin(a),-.25,3.48*Math.cos(a)];
      const end=[s*(.15+r*9.45*Math.sin(a)), -8.2-3.62*t-.75*Math.cos(i*1.14+s), r*7.07*Math.cos(a)-1.17];
      const taper=(f)=>mix(top,end,f);
      const cap=.53+.085*Math.sin(i*2.234)+.069*Math.cos(i*3.2);
      [0,cap,.74+.077*Math.sin(i*4.5),.918,.955,1].forEach((f,j)=>rows[j].push(taper(f)));
    }
    wash(rows,[],[cloth,[0x223b51,0x355268,0x28495b],[0x486e79,0x618591,0x4a7582],mist,0x101c2d]);
    for(const i of [0,12]){
      const a=rows[0][i],b=rows[5][i];
      const c=add(a,[.61*s,0,.07]),d=add(b,[.74*s,0,.16]);
      face(i?gilt:frost,a,c,d,b);
    }
  });
}
part('surcoat',()=>{
  // This long back panel has a pearlescent ridgeline and layered ink cliffs.
  const a=[],b=[],c=[],d=[],e=[],f=[];
  for(let i=0;i<=10;i++) {
    const u=(i-5)/5, h=Math.abs(u);
    const p=[u*4.96,0,1.-h*1.8];
    const q=[u*10.77,-18.-(1.-h)*3.2-1.28*Math.sin(i*1.51),8.73-h*2.56];
    const at=k=>add(mix(p,q,k),[0,0,i%2?.4:-.19]);
    a.push(at(0));b.push(at(.56+.11*Math.cos(i*1.6)));c.push(at(.76+.07*Math.cos(i*3.2)));
    d.push(at(.88+.04*Math.sin(i*1.5)));e.push(at(.962));f.push(at(1));
  }
  wash([a,b,c,d,e,f],[],[cloth,[0x254965,0x305a72],[0x508092,0x6599a1],mist,0x142738]);
  print(diamond(0,-6,2.36,3.99),gilt,4.5,.28);
  print(diamond(0,-6,1.92,3.11),midnight,4.91);
  print(diamond(0,-6,.84,1.76),jade,5.11);
});

part('upperSleeve',()=>{
  loft([[.96,1.5,1.71,ink],[.17,2.75,2.86,midnight],[-1.8,2.86,2.93,0x27455d],
    [-2.26,2.83,2.98,0x708f96],[-3.3,2.67,2.89,midnight],[-5.7,2.18,2.42,ink]],10);
});
part('sleeveFan',()=>{
  // Bell-shaped cuff, open at the wrist. The low cloth hangs off the elbow.
  const rows=Array.from({length:6},()=>[]);
  for(let k=0;k<=16;k++){
    const a=tau*k/16, x=Math.sin(a),z=Math.cos(a), drape=(1.-z)*.5;
    const r=k%2?.96:1.03;
    const root=[x*2.31,.92,z*2.34];
    const end=[x*r*4.6,-5.17-drape*1.52,z*3.51*r-4.6*drape];
    [0,.36+.15*Math.cos(k*2.6),.59+.13*Math.cos(k*1.2),.82,.88,1].forEach((f,j)=>rows[j].push(mix(root,end,f)));
  }
  wash(rows,[],[cloth,[0x2b4d61,0x36536a],[0x77979a,0x8db4b6],frost,midnight]);
  for(let i=0;i<16;i++){
    const edge=rows[5];
    face(soot,edge[i],edge[i+1],[0,-4.58,-1.25]);
  }
});
part('pauldron',()=>{
  // Lacquered, offset shoulder guard with a downturned gilt edge.
  loft([[.84,2,2.22,ink],[.03,3.25,3.27,0x2c4558],[-.38,3.42,3.36,brass],
    [-1.44,3.66,3.46,midnight],[-2.03,3.78,3.5,gilt],[-2.28,3.85,3.52,glint]],8);
  stud(0,-1.24,3.51,1.37,brass);
  stud(0,-1.15,4.1,.79,pine);
});
part('hand',()=>{
  loft([[.84,1.05,1.1,soot],[0,1.47,1.61,brass],[-.41,1.57,1.66,ink],
    [-1.62,1.53,1.51,midnight],[-2.1,1.2,1.23,soot]],8);
  for(let j=0;j<3;j++)print([[-.87,-.4-j*.45],[.91,-.26-j*.45],[.97,-.49-j*.45],[-.72,-.63-j*.45]],dusk,1.58);
});
part('insole',()=>{
  loft([[.38,1.88,2.12,ink],[-2.69,2.32,2.35,midnight],[-4.89,1.62,1.62,soot]],9);
});
part('gaiter',()=>{
  loft([[.64,1.64,1.8,ink],[-.26,1.77,1.86,midnight],[-1.49,1.71,1.81,0x244055],
    [-1.92,1.7,1.8,brass],[-4.29,1.43,1.46,ink],[-4.64,1.43,1.45,silk],[-5.22,1.4,1.43,soot]],9);
});
part('shoe',()=>{
  loft([[.71,1.5,1.45,0x233348],[.09,1.7,1.62,midnight],[-.68,1.87,2.65,0x182839,0,.95],
    [-1.62,1.86,2.77,soot,0,1.03],[-1.97,1.83,2.81,0x6b8581,0,1.06]],10);
  stud(0,-.12,2.54,.8,gilt);
});

// All weapon origins are the centre of the grip.
part('jadeSword',()=>{
  loft([[-3.94,.73,.74,gilt],[-3.25,.79,.79,brass],[-2.92,.63,.62,pine],[2.31,.64,.64,ink],[2.7,.84,.8,brass]],7);
  for(const s of signs){
    group(0,0,0,s===1?0:Math.PI,0,()=>{
      cut([[-4.28,3.59],[-1.64,3.22],[0,4.24],[1.64,3.22],[4.28,3.59],[3.42,2.11],[0,1.72],[-3.42,2.11]],brass,.58,.69,.23);
      print(diamond(0,3.01,1.38,2.1),ink,.99);
      print(diamond(0,3.01,.83,1.48),jade,1.15);
    });
  }
  const a=-Math.PI*.5;
  loft([[3.12,1.74,.58,0x397385],[5.24,1.37,.52,0x72969b],[18.75,1.07,.47,[pearl,0xa0cfd7,porcelain,0x8eb4bd]],
    [23.2,.018,.012,[porcelain,0xa0cfd7,pearl,0xa3cdd1]]],4,a);
  print(diamond(0,6.11,.36,1.91),brass,.67);
  for(const s of signs)fold([[.04,-3.73,.05,.45,.37],[s*.58,-4.79,-.08,.64,.42],[s*1.44,-7.22,-1.1,.01,.01]],crimson,scarlet);
});
part('jadeBow',()=>{
  loft([[-3,.74,.69,soot],[3,.75,.7,midnight]],8);
  for(const s of signs){
    const p=[[0,2*s,0,.85,.8,1.57],[0,4.5*s,.44,1.94,1.,1.57],[0,7.26*s,.16,1.46,.93,1.57],
      [0,10.14*s,-1.37,1.08,.78,1.57],[0,12.28*s,-3.72,.71,.68,1.57],[0,14.92*s,-3.14,.07,.16,1.57]];
    fold(p,[brass,pine,midnight,brass,midnight],[gilt,malachite,0x639599,gilt,malachite],brass);
    stud(0,5.45*s,2.28,1.11,brass);
    stud(0,5.45*s,2.73,.62,jade);
    for(const l of signs)fold([[.48*l,s*3.81,1,.41,.44],[1.27*l,s*5.5,2.48,.64,.5],[.42*l,s*7.31,3.37,.06,.04]],brass,glint,gilt);
  }
});
part('jadeStaff',()=>{
  loft([[-13.13,.39,.37,ink],[-11.,.83,.8,brass],[-10.61,.84,.82,pine],
    [6.46,.8,.77,midnight],[7.04,.92,.94,brass],[9.21,1.,1.04,pine],[10.06,.69,.7,glint]],9);
  for(const s of signs){
    fold([[s*.27,8.99,0,.94,.86],[s*3.26,11.51,.22,1.01,.83],[s*3.6,14.4,.2,.88,.63],[s*2.16,17.65,0,.01,.04]],brass,gilt,glint);
    fold([[s*.27,9.86,0,.44,.41],[s*1.89,11.5,.44,.51,.47],[s*3.4,12.64,.01,.35,.42]],malachite,jade);
  }
  loft([[10.4,.1,.21,jade],[13.41,2.14,2.12,[jade,0xa9fff5,malachite]],[16.5,.05,.06,[jade,0xaffff3,0x4cb4ab]]],6);
});
part('jadeShield',()=>{
  const rim=[[-7.11,5.98],[-1.7,7.16],[0,8.11],[1.7,7.16],[7.11,5.98],[6.59,-1.38],[4.22,-5.13],[0,-8.62],[-4.22,-5.13],[-6.59,-1.38]];
  cut(rim,brass,1.89,1.8,.59);
  cut(rim.map(([x,y])=>[x*.87,y*.87]),midnight,2.34,.53,.39);
  for(const s of signs){
    print([[0,6.49],[5.61*s,4.78],[5.19*s,-1.13],[3.46*s,-3.66],[0,-7]],s===1?pine:0x305368,2.81);
    print([[s*.51,4.28],[s*4.83,2.8],[s*2.04,-1.32]],mist,2.91);
  }
  stud(0,0,3.,3.36,brass);
  stud(0,0,4.56,2.14,ink);
  stud(0,.22,5.63,1.21,jade);
});
await bake('wayfarer.glb');
