// Scanned OBJECTS (CC0, Poly Haven): crate, barrel, bucket, axe, lantern... → art/scans/p_<name>.bin, listed in art/scans/props.json. Owner: old PM chat.
// tools/scans/fetch.sh first (tools/scans/list.txt names them), then: node tools/scans/props.mjs [path of meshopt_simplifier.mjs, for the two that must be cut down]
// Unlike tools/scans/meshes.mjs the thing keeps its REAL SIZE in metres (art/models/real_props.mjs turns metres into studs), stands on y = 0 and is centred.
// A thing's picture is one quarter of a sheet (tools/scans/propsheets.py): cell = [column, row] of 2 x 2, and its texture coordinates are moved into that quarter here.
import fs from 'fs';import path from 'path';import * as T from 'three';
const OUT=path.resolve(import.meta.dirname,'../../art/scans')+'/',SRC='/tmp/src/';
let S=null;if(process.argv[2]){S=(await import(path.resolve(process.argv[2]))).MeshoptSimplifier;await S.ready}
// name: [model, material name must contain (or null = all), triangles wanted (0 = as scanned), sheet, cell]
const L={
 crate:['wooden_crate_01',null,0,'kit_a',[0,0]],barrel:['wine_barrel_01',null,0,'kit_a',[1,0]],bucket:['wooden_bucket_01',null,0,'kit_a',[0,1]],firepit:['stone_fire_pit',null,0,'kit_a',[1,1]],
 axe:['wooden_axe',null,0,'kit_b',[0,0]],lantern:['Lantern_01','brass',9000,'kit_b',[1,0]],lantern_glass:['Lantern_01','glass',0,'kit_b',[1,0]],stool:['painted_wooden_stool',null,0,'kit_b',[0,1]],pot:['brass_pot_01',null,0,'kit_b',[1,1]],
 basket:['wicker_basket_01',null,7000,'kit_c',[0,0]],seat:['painted_wooden_bench',null,0,'kit_c',[1,0]],flowerpot:['planter_pot_clay',null,0,'kit_c',[0,1]],statue:['gothic_statue',null,16000,'kit_c',[1,1]],
};
const index={};
for(const[name,[model,want,tris,sheet,cell]]of Object.entries(L)){
 const d=`${SRC}${model}/1k/`,J=JSON.parse(fs.readFileSync(d+fs.readdirSync(d).find(f=>f.endsWith('.gltf')))),B=fs.readFileSync(d+J.buffers[0].uri);
 const acc=i=>{const a=J.accessors[i],v=J.bufferViews[a.bufferView],n={SCALAR:1,VEC2:2,VEC3:3,VEC4:4}[a.type],o=(v.byteOffset||0)+(a.byteOffset||0),C={5123:Uint16Array,5125:Uint32Array,5126:Float32Array,5121:Uint8Array}[a.componentType];if(v.byteStride&&v.byteStride!=n*C.BYTES_PER_ELEMENT)throw Error('interleaved');return new C(B.buffer.slice(B.byteOffset+o,B.byteOffset+o+a.count*n*C.BYTES_PER_ELEMENT))};
 let P=[],N=[],U=[],I=[],wrap=0;
 const walk=(ni,parent)=>{const n=J.nodes[ni],m=new T.Matrix4();if(n.matrix)m.fromArray(n.matrix);else m.compose(new T.Vector3(...(n.translation||[0,0,0])),new T.Quaternion(...(n.rotation||[0,0,0,1])),new T.Vector3(...(n.scale||[1,1,1])));m.premultiply(parent);
  if(n.mesh!=null)for(const p of J.meshes[n.mesh].primitives){const mat=J.materials[p.material]?.name||'';if(want&&!(want=='wooden_broom'?mat=='wooden_broom':mat.includes(want)))continue;
   const p0=acc(p.attributes.POSITION),n0=acc(p.attributes.NORMAL),u0=acc(p.attributes.TEXCOORD_0),i0=acc(p.indices),base=P.length/3,nm=new T.Matrix3().getNormalMatrix(m),v=new T.Vector3();
   for(let i=0;i<p0.length;i+=3){v.set(p0[i],p0[i+1],p0[i+2]).applyMatrix4(m);P.push(v.x,v.y,v.z);v.set(n0[i],n0[i+1],n0[i+2]).applyMatrix3(nm).normalize();N.push(v.x,v.y,v.z)}
   for(let i=0;i<u0.length;i+=2){let u=u0[i],w=u0[i+1];if(u<-.001||u>1.001||w<-.001||w>1.001)wrap++;u=Math.min(.998,Math.max(.002,u-Math.floor(u)));w=Math.min(.998,Math.max(.002,w-Math.floor(w)));U.push((u+cell[0])/2,(w+cell[1])/2)}
   for(const i of i0)I.push(i+base)}
  for(const c of n.children||[])walk(c,m)};
 for(const r of J.scenes[J.scene||0].nodes)walk(r,new T.Matrix4());
 P=new Float32Array(P);let q=new Uint32Array(I);const nv=P.length/3;
 if(tris&&q.length/3>tris){if(!S)throw Error(name+' needs the simplifier: give its path');const A=new Float32Array(nv*5);for(let i=0;i<nv;i++)A.set([N[i*3],N[i*3+1],N[i*3+2],U[i*2],U[i*2+1]],i*5);[q]=S.simplifyWithAttributes(q,P,3,A,5,[.3,.3,.3,.8,.8],null,tris*3,1,[]);if(q.length>tris*3.9)console.log('  (stopped early at',q.length/3,')')}
 const lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];for(const i of q)for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],P[i*3+k]);hi[k]=Math.max(hi[k],P[i*3+k])}
 const map=new Map(),v=[],ix=[];for(const i of q){let j=map.get(i);if(j==null){map.set(i,j=map.size);v.push(P[i*3],P[i*3+1],P[i*3+2],N[i*3],N[i*3+1],N[i*3+2],U[i*2],U[i*2+1])}ix.push(j)}
 if(map.size>65535)throw Error(name+' has too many corners');
 fs.writeFileSync(OUT+'p_'+name+'.bin',Buffer.concat([Buffer.from(new Float32Array(v).buffer),Buffer.from(new Uint16Array(ix).buffer)]));
 index[name]={v:map.size,i:ix.length,lo:lo.map(x=>+x.toFixed(4)),hi:hi.map(x=>+x.toFixed(4)),sheet,cell};console.log(name,ix.length/3,'triangles',hi.map((h,k)=>(h-lo[k]).toFixed(2)).join(' x '),'m',wrap?`(${wrap} corners outside the picture)`:'')}
fs.writeFileSync(OUT+'props.json',JSON.stringify(index,null,1));
