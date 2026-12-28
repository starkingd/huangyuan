import {bake,bakeMotion,part,cut,print,line,move,turn,group,oval,rect,diamond,shade,face} from './press.mjs';

const cream=0xffedb9, amber=0xffbe57, moss=0x496842, bark=0x623834, sea=0x2d6867, ink=0x2c3034;
const trunk=[[-6,0],[-3,9],[-4,22],[-10,34],[-3,29],[-1.5,55],[1,56],[2,31],[10,36],[3,25],[4,7],[6,0]];
function wood(){
  cut(trunk,bark,-1,.9,.8);
  print([[-4.3,.3],[-2,5],[-1.8,19],[-3.2,23],[-1.6,22],[.3,35],[0,14],[.5,4],[-1,0]],0xb96b3b,-.55);
  print([[2,2],[1,12],[2,17],[3,6]],0x894634,-.55);
}
function fir(tints,snow) {
  wood();
  for (let i=0;i<4;i++){
    const y=10+i*12, w=[1,.87,.7,.54][i],h=i===3?.96:1;
    const leaf=move([[-23,0],[-17,9],[-20,8],[-9,19],[-12,18],[0,33],
      [10,18],[8,18],[18,9],[15,9],[23,1],[11,3],[14,-1],[4,2],[0,-2],[-5,2],[-13,-1],[-11,3]],0,0,w,h);
    group(0,y,.6+i*.65,(i%2?1:-1)*.1,-.05,()=>{
      print(move(leaf,.4,-1.5),0x223f37,-.47);
      cut(leaf,tints[i],0,.51,.79);
      print(move([[0,31],[8,18],[5,19],[15,10],[10,11],[20,2],[7,5],[10,1],[0,4]],0,0,w,h),shade(tints[i],.79),.41);
      print(move([[-19,2],[-9,14],[-13,12],[-1,29],[-6,16],[-3,17],[-11,7],[-9,7]],0,0,w,h),shade(tints[i],1.22),.45);
      line(0,2,0,h*31,.44,0x29493a,.53);
      for (let k=0;k<3;k++)for(const s of [-1,1]){
        const X=(k*4.8+3)*s*w,Y=4+1.35*(2-k);
        print(move([[0,0],[1,6],[-1,3]],X,Y,s*-w,1),snow?0xe8ffff:0xb6ce78,.65);
      }
      if(snow)cut(move([[-15,11],[0,33],[15,10],[5,14],[0,10],[-3,13],[-8,10],[-9,14]],0,0,w,h),0xd9f5f6,.87,.32,.4);
      if(i===1||i===3)for(const [x,d] of [[8,6],[-9,11],[11,9]])print(diamond(x*w,d,1.1,1.7),snow?0xd15343:amber,.92);
    });
  }
}
part('pine',()=>fir([0x28594b,0x306e52,0x54824d,0x86a755],false));
part('frost',()=>fir([0x234959,0x326370,0x628fa0,0xa4ced1],true));

const tuft=[[-15,-4],[-18,1],[-15,5],[-16,8],[-11,8],[-10,12],[-4,11],[-1,15],[4,12],[8,13],[9,10],[14,9],[13,5],[17,2],[15,-3],[12,-5],[2,-6],[-5,-5],[-10,-7]];
function fan(color,z,mark) {
  print(move(tuft,1,-1.5),shade(color,.51),z-.56);
  cut(tuft,color,z,.52,.7);
  print([[-15,6],[-10,8],[-9,11],[-5,9],[-1,13],[6,10],[1,8],[2,6],[-5,8],[-6,5],[-11,6],[-14,3]],shade(color,1.19),z+.44);
  for(let j=0;j<8;j++) {
    const x=-12+j*3.3,y=2+3.3*Math.cos(j*2.4);
    print(turn(diamond(0,0,.93,1.63),Math.sin(j*7)*1.22,x,y),j%3?mark:shade(color,.72),z+.53);
  }
}
function broad(palette) {
  wood();
  for(const s of [-1,1]) {
    print(move([[0,16],[12,30],[18,44],[13,38],[11,33],[1,22]],0,0,s,1),bark,-.52);
    print(move([[9,29],[20,34],[26,42],[23,35],[26,36],[17,31]],0,0,s,1),bark,-.52);
  }
  for(const [i,[x,y,z,a]] of [[0,46,0,0],[-18,35,1,.49],[19,38,2,-.45],[0,34,3,0],[-8,53,4,.12]].entries()){
    group(x,y,z,a,-.11,()=>{
      fan(palette[i],0,palette.at(-1));
      print([[-1,-6],[0,4],[1,-6],[6,-2],[2,-7],[-1,-10],[-8,-1]],bark,.73);
      line(0,-4,8,4,.75,bark,.79);
      line(-1,-6,-5,2,.8,bark,.79);
    });
  }
}
part('maple',()=>broad([0x9e3426,0xcd4a22,0xeb7330,0xcb3b21,0xf0792d,0xffd259]));
part('elm',()=>broad([0x366b48,0x728d3e,0x739443,0x53864e,0x9ca941,0xffd567]));
part('gold',()=>broad([0xa54c2a,0xe47b28,0xfdaf38,0xcb6121,0xeb962b,0xffdf79]));

const leaf=[[-.75,0],[-4,5],[-4.2,10],[0,15],[3.8,11],[4,6],[1,0]];
function spray(c,d,fruit=false) {
  for (let j=-2;j<=2;j++){
    const p=turn(move(leaf,0,0,.84,j%2?.95:.8),j*.54);
    const z=1.2-Math.abs(j)*.55;
    cut(p,j%2?c:d,z,.37,.5);
    line(0,0,p[3][0]*.84,p[3][1]*.84,.38,cream,z+.42);
  }
  if(fruit)for(const [x,y] of [[-7,9],[0,14],[7,7],[3,10]]) {
    print(oval(x,y,2.2,2.2,7),0xad3421,2.25,.36);
    print(oval(x-.3,y+.4,1.8,1.8,7),0xf35329,2.41);
    print(diamond(x-.55,y+1,.7),cream,2.58);
  }
}
part('fern',()=>spray(0x31745e,0x648e46));
part('rose',()=>spray(0x386b42,0x8eab42,true));
part('yucca',()=>spray(0x28656b,0x4b9a89,true));
part('iceleaf',()=>spray(0x448ca0,0x8bc6c7));
// Shallow leaf fans, with open gaps all the way to the soil. No trunks or solid silhouettes.
function brush(dark,mid,light,bud) {
  for(let row=0;row<2;row++){
    group(row?-2:1,0,row?3:-1,row?-.21:.08,row?.23:-.34,()=>{
      for(let i=-3;i<=3;i++){
        const w=(row?2.22:2.62)-.19*Math.abs(i);
        const h=(row?11:16)-.7*Math.abs(i)+1.38*Math.sin(4*i+row);
        const poly=turn([[0,0],[-w,h*.46],[-w*.8,h*.73],[.4,h],[w*.9,h*.7],[w,h*.38]],i*.39+row*.11,-i*2.4,0);
        const c=row?(i%2?light:mid):(i%2?mid:dark);
        const z=.24*i;
        print(poly,shade(c,.61),z,.38,shade(dark,.62));
        print([poly[0],poly[1],poly[2],poly[3]],c,z+.09);
        print([poly[0],poly[3],poly[4],poly[5]],shade(c,.88),z+.1);
        if(i%2)line(...poly[0],...poly[3],.38,light,z+.22);
      }
    });
  }
  for(const [x,y] of [[-13,8],[-6,13],[7,11],[11,9]]){
    print(diamond(x,y,1.63,2.34),bud,6.3,.38,mid);
    print(diamond(x-.25,y+.7,.9,1.26),cream,6.46);
  }
}
part('bracken',()=>brush(0x255345,0x54874a,0xa5c456,0xffbe36));
part('sumac',()=>brush(0x923b24,0xcf5027,0xf39433,0xffcc51));
part('aloe',()=>brush(0x26535c,0x318485,0x83c5a0,0xff8154));
part('juniper',()=>brush(0x24435c,0x387487,0xc1e4e2,0xcc4334));
part('grain',()=>{
  for(let j=-3;j<=3;j++) {
    const x=j*1.5, y=10+Math.cos(2*j)*3;
    line(x*.5,0,x,y,.7,0x998247,j*.14);
    print(turn(diamond(0,0,1.25,3.5),-.16*j,x,y),j%2?amber:cream,j*.14+.08,.17,0x975224);
  }
});
part('poppy',()=>{
  for (const [i,[x,y]] of [[-4,7],[1,12],[5,8]].entries()){
    line(x*.4,0,x,y,1,moss,.09);
    print(diamond(x*.6-1,3,2,1),0x72903a,.23);
    const c=i===1?0xe93924:0xf69525;
    for(let j=0;j<5;j++)print(turn(move(oval(0,1.9,1.69,2.1,6),0,0),j*Math.PI*.4,x,y),c,.48+.07*j,.29,0x962c1e);
    print(oval(x,y,1.5,1.5,7),cream,1);
  }
});
part('petal',()=>{
  print([[-1.7,0],[0,3],[0,-2]],amber,.12,.2);
  print([[0,3],[1.7,.5],[0,-2]],0xe75626,.09,.18);
});
part('snowchip',()=>{
  print(diamond(0,0,1.3,2.2),0xf2ffff,.11,.2);
});
part('peel',()=>{
  print([[-1.9,-2.8],[2,-2.4],[1.5,2.8],[-1.5,2]],0xffffff,.09,.14);
});

// Slate with sandstone veins and a cut-paper moss cap.
function crag(dark,mid,bright,rim) {
  group(0,.08,0,0,-Math.PI/2,()=>cut(oval(0,0,15.5,7,8),dark,0,.52,.65));
  for(const [x,y,w,h] of [[1,-3,1.2,1],[-9,2,.75,.54],[10,4,.66,.39]]) {
    group(x,0,y,-.047*x,-.095,()=>{
      const s=(p)=>move(p,0,0,w,h);
      cut(s([[-10,0],[-11,6],[-6,23],[2,30],[8,23],[11,1]]),mid,0,2,.9);
      print(s([[-10,5],[-6,22],[2,29],[1,17],[-3,13],[-2,4]]),bright,.43);
      print(s([[5,4],[2,15],[6,18],[4,25],[7,22],[10,2]]),dark,.46);
      print(s([[-10,4],[-4,6],[-8,7],[-5,12],[0,8],[5,7],[8,4],[8,.5],[-9,.5]]),dark,.6);
      print(s([[-6,18],[-4,22],[1,27],[-1,23]]),cream,.65);
      cut(s([[-8,21],[-4,26],[2,31],[5,28],[8,23],[3,24],[-1,21],[-3,23]]),rim,.86,.35,.4);
    });
  }
}
part('rock',()=>crag(0x3a4847,0x68706a,0xaca185,0x9fb13e));
part('mesa',()=>crag(0x782c20,0xb74d2e,0xe89155,0xffc47d));
part('berg',()=>crag(0x2f5164,0x62879c,0xa4c8d0,0xe7ffff));

const vermilion=0xd04426, night=0x1b3942, jade=0x80ebca;
// A ridge, two eaves and a printed frieze. The lamps are hinged separately.
function eaves() {
  cut([[-46,9],[-36,7],[-29,7],[-23,12],[-18,13],[18,13],[23,12],[29,7],[36,7],[46,9],[40,1],[32,-2],[-32,-2],[-40,1]],night,2.9,3.8,1.1);
  print([[-44,8],[-32,5],[-22,8],[-18,12],[18,12],[22,8],[32,5],[44,8],[40,4],[29,2],[19,6],[-19,6],[-29,2],[-40,4]],sea,3.37);
  for(const s of [-1,1]) {
    for(let k=0;k<6;k++)line(s*(5+4*k),k===5?6:10,s*(5+4.85*k),1.3,.7,0x86a292,3.59);
    cut(move([[13,13],[21,14],[24,17],[23,12],[16,10]],0,0,s,1),amber,3.7,.6,.44);
    line(0,0,31*s,0,1.2,amber,3.74);
    line(31*s,0,40*s,2,1.2,amber,3.74);
  }
  cut(rect(-20,11,40,3.3),0xdc662a,4,.85,.7);
  cut(diamond(0,10,5,8),amber,4.6,1);
  print(diamond(0,10,3,5.4),vermilion,5.1);
  print(diamond(0,10,1.6,3),cream,5.23);
}
part('foldgate',()=>{
  for(const s of [-1,1]){
    const x=s*25;
    cut(rect(x-4,0,8,54),vermilion,-1,3,.8);
    print(rect(x,1,2.9,50),0x94332a,-.44);
    print(rect(x-3,8,1,33),0xff8542,-.38);
    for(const y of [10,35,46])cut(rect(x-4.7,y,9.4,2.3),amber,.1,1.3,.53);
    cut(move([[-7,0],[-6,6],[-4,10],[4,10],[6,6],[7,0]],x,0),sea,1,4);
    print(rect(x-6,3,12,2),night,1.39);
    cut(move([[-3,35],[-12,44],[-3,44]],x,0,s,1),0x9d3226,-1,1.7);
    print(diamond(x,6,2),cream,1.75);
  }
  cut(rect(-35,41,70,6),vermilion,1,2,.97);
  for(let i=-4;i<=4;i++)print(diamond(i*7,44,2,1.3),amber,1.6);
  group(0,48,0,0,-.06,eaves);
  cut(rect(-6,37,12,14),amber,4.3,1.2,.94);
  print(rect(-5,38,10,12),night,4.85);
  print(diamond(0,44,4,5.3),jade,5);
  print(diamond(0,44,2,3.8),sea,5.2);
  print(diamond(0,44,1.3),cream,5.5);
});
part('lantern',()=>{
  line(0,0,0,-23,.71,0x7b4a2e,-.1);
  cut([[-5,-6],[-3,-4],[3,-4],[5,-6],[5,-12],[3,-14],[-3,-14],[-5,-12]],vermilion,0,.94);
  print(oval(0,-9,3.4,4.35),0xff8a2d,.49);
  print(oval(0,-9,1.55,4.35),cream,.71);
  for(const y of [-5,-15])cut(rect(-3.5,y,7,2),amber,.81);
  print(diamond(0,-17,1.5,2.2),amber,.51);
  print([[-.65,-18],[-1.8,-23],[1.8,-23],[.65,-18]],vermilion,.61,.2);
});
part('beacon',()=>{
  cut([[-7,0],[-5,4],[-6,18],[-4,27],[4,27],[6,18],[5,4],[7,0]],sea,0,3);
  cut(rect(-4,3,8,19),night,.6,.63);
  print(diamond(0,13,3.2,6.4),jade,1.1);
  print(diamond(0,13,1.7,4.1),sea,1.24);
  cut(rect(-8,0,16,4),0x405257,1.3,5,.6);
  cut(rect(-10,22,20,3),vermilion,1.4,2);
  cut([[-15,30],[-9,28],[-3,32],[3,32],[9,28],[15,30],[11,25],[-11,25]],night,2,3,.75);
  line(-11,25.8,11,25.8,1.2,amber,2.36);
  cut(diamond(0,33,3.5,5),amber,2.7,.8);
  print(diamond(0,33,1.9,3.1),cream,3.06);
});
part('talisman',()=>{
  cut([[-2.5,0],[2.5,0],[2.5,-15],[0,-12],[-2.5,-15]],vermilion,0,.2);
  print(diamond(0,-5,1.5,3.2),amber,.42);
  print(diamond(0,-5,.72,2.2),night,.57);
});
part('sunpath',()=>{
  cut([[0,5],[-4,-2],[0,0],[4,-2]],0xfff2bc,0,.37);
  print([[0,4],[-3,-1.2],[0,.8]],0xeca031,.52);
});
part('whiteblade',()=>{
  const blade=[[-1.67,-5.7],[-1.35,5],[0,8.7],[1.35,5],[1.67,-5.7]];
  print(blade,0x21384b,.1,.66,0x323144);
  print(move(blade,0,.03,.78,.94),0xfff9ea,.26);
  print([[0,-5.6],[0,7.9],[.87,4.6],[1.16,-5.6]],0x8cbbcc,.38);
  cut(rect(-.72,-10.6,1.44,5.4),night,.2,.5,.23);
  cut([[-4.2,-4.3],[0,-5],[4.2,-4.3],[3.6,-6.7],[0,-6.25],[-3.6,-6.7]],amber,.51,.68,.34);
  print(diamond(0,-5.6,1.2,1.67),sea,.96);
  print(diamond(0,-5.6,.65,.89),jade,1.11);
  cut(diamond(0,-10.23,1.29),amber,.57,.48,.2);
});
part('well',()=>{
  group(0,.08,0,0,-Math.PI/2,()=>{
    // Keep the water clear: the combat warnings lie below the 3D stage.
    for(const [i,[r,c]] of [[38,0x35453f],[37,0xeece87],[34,0x4c867a]].entries()){
      const outer=oval(0,0,r,r,36), inner=oval(0,0,32,32,36);
      for(let j=0;j<36;j++){
        const k=(j+1)%36;
        print([outer[j],outer[k],inner[k],inner[j]],c,i*.31,.25,night);
      }
    }
    for(let i=0;i<12;i++){
      const angle=i*Math.PI/6;
      print(turn(diamond(0,35.55,1.95,1),angle),night,.85);
      print(turn(diamond(0,35.55,1.13,.57),angle),cream,1.06);
    }
  });
});
part('lotus',()=>{
  group(0,0,0,0,-Math.PI/2,()=>{
    const pad=oval(0,0,6.8,6.2,12);
    pad[8]=[-.4,-.5];
    cut(pad,0x6a9347,0,.48,.45);
  });
  for(let i=-2;i<=2;i++){
    const p=turn(move(leaf,0,0,.51,.59),i*.58);
    cut(p,i%2?0xff9881:0xffe6b1,1.28-.41*Math.abs(i),.23,.31);
  }
  print(diamond(0,2,1.5,2.6),amber,1.86);
});
part('ripple',()=>{
  const arc=[[-6,0],[-2,1.6],[3,1],[7,1.93],[3,.29],[-2,.57]];
  print(arc,0xa5e4d1,0,.14,sea);
});
// Armour plates fold up on each cell's own bottom edge. A second face crosses the first.
function panel(metal) {
  const c=metal?0xe19029:0xcd7743;
  const shape=[[-7,0],[-7,16],[-4,18],[4,18],[7,16],[7,0]];
  cut(shape,c,.5,3,.6);
  print(rect(-5.7,.7,11.4,2),0x643a39,.93);
  for(const s of [-1,1])line(5.7*s,3,5.7*s,16,.72,0x864236,.94);
  print(diamond(0,10,5,6),metal?night:0x864236,1);
  print(diamond(0,10,3.43,4.8),metal?amber:0xe58438,1.15);
  if(metal){
    print(diamond(0,11,1,4.7),cream,1.39);
    line(-2.6,8,2.6,8,.81,cream,1.5);
  } else print([[0,13],[3,9],[-3,9]],cream,1.36);
  cut([[-7,17],[-5,20],[4,21],[7,18],[7,16],[-7,16]],metal?amber:0xe2ac71,1.5,4,.75);
}
for(const [name,steel] of [['stonefold',false],['goldfold',true]])part(name,()=>{
  panel(steel);
  group(0,0,0,Math.PI/2,0,()=>panel(steel));
});
part('arbor',()=>{
  for(const [x,y,z,a] of [[-11,0,0,.31],[11,0,0,-.31],[0,11,2,0]]) {
    group(x,y,z,a,-.22,()=>fan(y?0x92c73e:0x43875c,0,0xf7d45f));
  }
  cut(diamond(0,5,6,9),amber,4.3,.84,.75);
  print(diamond(0,5,4.3,6.9),night,4.73);
  print(diamond(0,5,2.8,4.6),jade,4.98);
});
part('sprig',()=>{
  for(const s of [-1,1]){
    print([[0,0],[2*s,4],[6*s,6],[4*s,2]],0x7b9f42,.23*s,.27,0x355041);
    print([[0,0],[4*s,3],[6*s,6],[4*s,2]],0xbccd65,.23*s+.07);
  }
  print(diamond(0,4,1.4,5.4),0xf9cf64,.58,.16);
});

// Player devices are built as a stalk or frame plus detachable state indicators.
part('budBough',()=>{
  cut([[-3,0],[-1,5],[-1,12],[.6,16],[1,9],[1,4],[3,0]],0x387159,0,1.6,.32);
  for(const s of [-1,1]){
    line(0,5,8*s,13,1.65,0x5c8549,.3);
    line(8*s,13,8*s,16,1.14,0xa8bb64,.46);
    print([[s,5],[3*s,10],[7*s,11],[4*s,7]],0xb0d779,.41);
    cut([[7*s,13],[10*s,17],[15*s,17],[10*s,13]],0x357b67,.04,.71);
    print([[7*s,13],[12*s,15.5],[15*s,17],[10*s,13]],0xafce59,.3);
    cut([[7*s,13],[7*s,18],[3*s,21],[4*s,17]],0x55b178,.27,.8);
    print([[7*s,13],[6*s,17],[3*s,21],[7*s,18]],0xd7e890,.55);
    print([[0,1],[4*s,4],[10*s,4],[6*s,1]],0x84a850,.25);
  }
});
part('budFruit',()=>{
  cut([[-3,1],[-1,3],[1,3],[3,1],[2.47,-2],[0,-4],[-2.47,-2]],0xf9a43d,1.05,1.84,.38);
  print(oval(-.25,.42,2.18,2.45),0xffdf6d,1.4);
  print(diamond(-1.1,.93,.8,1.53),cream,1.64);
  print([[-3,3],[-1,3],[0,4],[1,3],[3,3],[0,1.8]],0x84a34d,1.83);
});
part('wickstand',()=>{
  cut([[-9,0],[-6,3],[6,3],[9,0]],night,.4,4,.62);
  cut(rect(-5,2,10,1.6),amber,.84,2.64);
  cut([[-3,2],[-1.5,8],[-2,14],[2,14],[1.5,8],[3,2]],0x835637,0,1.9,.35);
  print(diamond(0,7.5,1.19,5.51),0xf1bd6c,.59);
  cut(diamond(0,13,4.67,5.74),sea,.91,1.74);
  print(diamond(0,13,3,3.9),amber,1.35);
  print(diamond(0,13,1.62,2.73),cream,1.54);
  for(const s of [-1,1]){
    cut([[s,8],[s*8,11],[s*10,16],[s*10.8,11],[s*8,8],[s,6]],0xa66838,.21,2);
    print([[s,8],[s*8,11],[s*10,16],[s*9,10],[s*7,9],[s,7]],amber,.64);
  }
});
part('lightpetal',()=>{
  cut([[0,0],[-1.61,1.16],[-1.6,2.69],[.37,5.21],[1.87,2.13],[1.49,.61]],0xff992a,.74,1.08,.24);
  print([[0,0],[-.81,1.37],[.37,4.3],[.96,1.7]],cream,1.25);
});
part('fireMine',()=>{
  cut([[-8,0],[-7,4],[-4,6],[4,6],[7,4],[8,0]],0x433841,1,5,.6);
  for(const s of [-1,1]){
    cut([[s*2,1],[s*6,8],[s*7.2,4],[s*6,1]],0xd0472c,1.53,1.22);
    print([[s*3,1],[s*6,6],[s*5,2]],amber,1.96);
  }
  cut(diamond(0,5,2.58,5.32),0xfe9028,2.11,2);
  print(diamond(0,5,.93,3.31),0xfff0bc,2.55);
});
part('thunderCoil',()=>{
  cut([[-9,0],[-6.1,3],[6.1,3],[9,0]],0x303b54,0,4.8,.59);
  for(const s of [-1,1]){
    cut([[s*6,1],[s*8,1],[s*8,8.5],[s*6,11],[s*5,9]],0x334355,.55,1.74);
    for(const y of [4,6])print(rect(s*6.51-1.85,y,3.7,1),0xf7ba70,.91);
    cut(diamond(s*6.7,9.35,2.1,3.14),0x9d6eb9,1.03,1.09);
    print(diamond(s*6.7,9.35,.86,1.89),0xf8ebff,1.43);
  }
});
part('clayShard',()=>{
  const top=[[-2.82,7.78,1.6],[-1.18,6.36,3.05],[2.15,7.39,2.58],[2.97,8.48,-.17],[1.86,7.88,-2.66],[-1.74,8.97,-2.34],[-2.5,8.51,-.85]];
  const rim=top.map(([x,y,z])=>[x*1.06,y-.62,z*1.06]);
  const foot=top.map(([x,y,z])=>[x*1.23+.33,-.19,z*1.21-.74]);
  const cliff=[0xc08042,0xebae62,0xb47441,0xd78854,0xc27c3d,0xffc783,0xd5995e];
  for(let i=0;i<top.length;i++){
    const j=(i+1)%top.length;
    face(cliff[i],foot[i],foot[j],rim[j],rim[i]);
    face(shade(cliff[i],.74),rim[i],rim[j],top[j],top[i]);
    face(i%2?0xffd989:0xffc768,top[i],top[j],[-.98,11.38,.39]);
  }
  face(cream,[-1.08,3.98,2.77],[-.61,5.39,2.91],[.17,4.09,2.57],[-.44,2.14,2.52]);
});

await bake();
if(process.argv[2])await bakeMotion(process.argv[2]);
