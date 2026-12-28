// Coordinates are in battlefield units. All upright pieces hinge around local X at Y=0.
import * as T from 'three';
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js';
import {writeFile, readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {pathToFileURL} from 'node:url';

const out = new URL('../../paper/',import.meta.url);
const scene = new T.Scene();
const material = new T.MeshBasicMaterial({vertexColors:true,side:T.DoubleSide});
const v = (x,y,z)=>new T.Vector3(x,y,z);
export const move = (points,x,y,sx=1,sy=sx)=>points.map(([u,w])=>[u*sx+x,w*sy+y]);
export function turn(points,theta,x=0,y=0) {
  const c=Math.cos(theta),s=Math.sin(theta);
  return points.map(([a,b])=>[x+a*c-b*s,y+b*c+a*s]);
}
export function oval(x,y,rx,ry,n=10) {
  return Array.from({length:n},(_,i)=>[x+rx*Math.cos(i*2*Math.PI/n),y+ry*Math.sin(i*2*Math.PI/n)]);
}
export function shade(c,k) {
  return new T.Color(c).convertLinearToSRGB().multiplyScalar(k).getHex(T.LinearSRGBColorSpace);
}
const edge=0x3c2c32;
let pos,colors,transform;
export function part(name,make) {
  if (scene.getObjectByName(name)) throw Error('Duplicate part: '+name);
  pos=[]; colors=[]; transform=new T.Matrix4();
  make();
  if(!pos.every(Number.isFinite)||!colors.every(Number.isFinite)||pos.length===0)throw Error(name);
  const mesh=new T.BufferGeometry();
  mesh.setAttribute('position',new T.Float32BufferAttribute(pos,3));
  mesh.setAttribute('color',new T.Float32BufferAttribute(colors,3));
  mesh.computeVertexNormals();
  mesh.computeBoundingBox();
  const m=new T.Mesh(mesh,material);
  m.name=name;
  scene.add(m);
}
export function group(x,y,z,yaw,tilt,callback) {
  const prior=transform;
  transform=prior.clone().multiply(new T.Matrix4().makeRotationY(yaw)
    .multiply(new T.Matrix4().makeRotationX(tilt)).setPosition(x,y,z));
  callback();
  transform=prior;
}
function triangle(a,b,c,col) {
  // Godot imports vertex colours as linear data. Store the same pigment values as its native rigs.
  const color=new T.Color(col).convertLinearToSRGB();
  for(const p of [a,b,c]) {
    const point=p.clone().applyMatrix4(transform);
    pos.push(point.x,point.y,point.z);
    colors.push(color.r,color.g,color.b);
  }
}
// A folded 3D panel can have a different tint on either side of the crease.
export function face(c,...points) {
  const p=points.map(q=>v(...q));
  for(let j=1;j+1<p.length;j++)triangle(p[0],p[j],p[j+1],c);
}
// A cut has real card stock on the edge. Ink and small appliques are just a raised print.
export function print(points,c,z=0,depth=0,side=edge) {
  const p=points.map(([x,y])=>new T.Vector2(x,y));
  const faces=T.ShapeUtils.triangulateShape(p,[]);
  if(!faces.length)throw Error('Empty face: '+JSON.stringify(points));
  const front=p.map(q=>v(q.x,q.y,z)), back=p.map(q=>v(q.x,q.y,z-depth));
  for(const [a,b,d] of faces) {
    triangle(front[a],front[b],front[d],c);
    if(depth)triangle(back[d],back[b],back[a],shade(c,.86));
  }
  if(depth)for(let i=0;i<p.length;i++){
    const j=(i+1)%p.length;
    triangle(back[i],back[j],front[j],side);
    triangle(front[j],front[i],back[i],side);
  }
}
export function cut(points,c,z=0,thickness=.53,lip=.48) {
  const center=points.reduce((sum,p)=>[sum[0]+p[0]/points.length,sum[1]+p[1]/points.length],[0,0]);
  const inset=points.map(([x,y])=>{
    const f=1-Math.min(.17,lip/Math.max(1,Math.hypot(x-center[0],y-center[1])));
    return [center[0]+(x-center[0])*f,center[1]+(y-center[1])*f];
  });
  print(points,shade(c,.46),z,thickness,shade(c,.43));
  print(move(inset,-lip*.32,lip*.45),0xffe6a8,z+.13);
  print(move(inset,lip*.1,-lip*.18),c,z+.27);
}
export function line(x,y,X,Y,w,c,z) {
  const s=w*.5/Math.max(.001,Math.hypot(X-x,Y-y));
  const u=(Y-y)*s,h=(x-X)*s;
  print([[x-u,y-h],[X-u,Y-h],[X+u,Y+h],[x+u,y+h]],c,z);
}
export const diamond=(x,y,s,h=s)=>[[x-s,y],[x,y+h],[x+s,y],[x,y-h]];
export const rect=(x,y,w,h)=>[[x,y],[x+w,y],[x+w,y+h],[x,y+h]];

export async function bake(file='cutouts.glb') {
  // GLTFExporter expects the browser's FileReader for binary glTF.
  globalThis.FileReader ??= class {
    async readAsArrayBuffer(blob) {
      this.result=await blob.arrayBuffer();
      this.onloadend?.();
    }
  };
  const result=await new GLTFExporter().parseAsync(scene,{binary:true});
  await writeFile(new URL(file,out),new Uint8Array(result));
  console.log(scene.children.length,'paper parts,',result.byteLength,'bytes');
}

export async function bakeMotion(src) {
  const js=await readFile(src);
  if(createHash('sha256').update(js).digest('hex')!=='84f18bbae23a47123f823d76fe6f58de1b83fd8dcece6477015fa03c95a0e6c6'){
    throw Error('Use the reviewed Papercraft revision recorded in paper/NOTICE.txt.');
  }
  const {FlapSpring}=await import(pathToFileURL(src));
  const output=['# Baked by tools/paper/press.mjs at 60 Hz. See NOTICE.txt.','extends RefCounted',''];
  for(const [name,size] of [['SMALL',.15],['TREE',.6]]) {
    const spring=new FlapSpring({size});
    spring.set(1);
    const values=[0];
    for(let i=0;i<120&&!spring.atRest;i++)values.push(Number(spring.step(1/60).toFixed(5)));
    if(!spring.atRest)throw Error('Did not settle');
    output.push('const '+name+' := '+JSON.stringify(values));
  }
  await writeFile(new URL('hinges.gd',out),output.join('\n')+'\n');
}
