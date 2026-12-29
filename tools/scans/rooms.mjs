// Scanned OBJECTS of the ROOMS (CC0, Poly Haven) → art/scans/r_<name>.bin, listed in art/scans/rooms.json. Owner: third chat (talk/rooms.md). The twin of tools/scans/props.mjs, for sheets baked by roomsheets.py.
// tools/scans/fetch.sh first, then: node tools/scans/rooms.mjs [path of meshopt_simplifier.js]. Each thing keeps its real size in metres, stands on y = 0 of its scan; its texture coordinates are moved into its quarter of a sheet.
import fs from 'fs';import path from 'path';import * as T from 'three';
const OUT=path.resolve(import.meta.dirname,'../../art/scans')+'/',SRC='/tmp/src/';
let S=null;if(process.argv[2]){S=(await import(path.resolve(process.argv[2]))).MeshoptSimplifier;await S.ready}
// name: [model, material name must contain (or null = all), triangles wanted (0 = as scanned), sheet, cell]
const L={
 chair:['GreenChair_01',null,0,'room_chair',null],table:['round_wooden_table_01',null,0,'room_kit_a',[1,0]],teapot:['tea_set_01',null,7000,'room_kit_a',[0,1],/teapot/],cup:['tea_set_01',null,1800,'room_kit_a',[0,1],/cup_small_01|saucer_circular_03/],sugar:['tea_set_01',null,2400,'room_kit_a',[0,1],/sugar_cup/],chest:['treasure_chest',null,15000,'room_kit_a',[1,1]],
 clock:['vintage_grandfather_clock_01','!glass',0,'room_kit_b',[0,0],/Body/],mantel:['mantel_clock_01','!glass',9000,'room_kit_b',[1,0]],frame:['fancy_picture_frame_02','!canvas',14000,'room_kit_b',[0,1]],
 candelabra:['brass_candleholders','brass_candleholders_03',14000,'room_kit_c',[0,0],/holder_03/],candelabra_wax:['brass_candleholders','candles',0,'room_paper',[0,0],/holder_03/],candlestick:['brass_candleholders','brass_candleholders_01',0,'room_kit_c',[1,0],/holder_01/],goblet:['brass_goblets','brass_goblets_02',0,'room_kit_c',[0,1],/goblet_02/],chandelier:['Chandelier_03','!glass',17000,'room_kit_c',[1,1]],
 cabinet:['GothicCabinet_01',null,0,'room_kit_d',[0,0]],drawers:['vintage_wooden_drawer_01',null,0,'room_kit_d',[1,0]],woodlantern:['wooden_lantern_01','!glass',0,'room_kit_d',[0,1]],throne:['WoodenChair_01',null,12000,'room_kit_d',[1,1]],
 vice:['bench_vice_01',null,0,'room_kit_e',[0,0]],plane:['hand_plane_no4',null,6000,'room_kit_e',[1,0]],saw:['handsaw_wood',null,0,'room_kit_e',[0,1]],hammer:['wooden_hammer_01',null,0,'room_kit_e',[1,1]],
};
const index={};
for(const[name,[model,want,tris,sheet,cell,nodes]]of Object.entries(L)){
 const d=`${SRC}${model}/1k/`,J=JSON.parse(fs.readFileSync(d+fs.readdirSync(d).find(f=>f.endsWith('.gltf')))),B=fs.readFileSync(d+J.buffers[0].uri);
 const acc=i=>{const a=J.accessors[i],v=J.bufferViews[a.bufferView],n={SCALAR:1,VEC2:2,VEC3:3,VEC4:4}[a.type],o=(v.byteOffset||0)+(a.byteOffset||0),C={5123:Uint16Array,5125:Uint32Array,5126:Float32Array,5121:Uint8Array}[a.componentType];if(v.byteStride&&v.byteStride!=n*C.BYTES_PER_ELEMENT)throw Error('interleaved');return new C(B.buffer.slice(B.byteOffset+o,B.byteOffset+o+a.count*n*C.BYTES_PER_ELEMENT))};
 let P=[],N=[],U=[],I=[],wrap=0;
 const walk=(ni,parent)=>{const n=J.nodes[ni],m=new T.Matrix4();if(n.matrix)m.fromArray(n.matrix);else m.compose(new T.Vector3(...(n.translation||[0,0,0])),new T.Quaternion(...(n.rotation||[0,0,0,1])),new T.Vector3(...(n.scale||[1,1,1])));m.premultiply(parent);
  if(n.mesh!=null&&(!nodes||nodes.test(n.name||'')))for(const p of J.meshes[n.mesh].primitives){const mat=J.materials[p.material]?.name||'';if(want&&(want[0]=='!'?mat.includes(want.slice(1)):!mat.includes(want)))continue;
   const p0=acc(p.attributes.POSITION),n0=acc(p.attributes.NORMAL),u0=acc(p.attributes.TEXCOORD_0),i0=acc(p.indices),base=P.length/3,nm=new T.Matrix3().getNormalMatrix(m),v=new T.Vector3();
   for(let i=0;i<p0.length;i+=3){v.set(p0[i],p0[i+1],p0[i+2]).applyMatrix4(m);P.push(v.x,v.y,v.z);v.set(n0[i],n0[i+1],n0[i+2]).applyMatrix3(nm).normalize();N.push(v.x,v.y,v.z)}
   for(let i=0;i<u0.length;i+=2){let u=u0[i],w=u0[i+1];if(u<-.001||u>1.001||w<-.001||w>1.001)wrap++;u=Math.min(.998,Math.max(.002,u-Math.floor(u)));w=Math.min(.998,Math.max(.002,w-Math.floor(w)));cell?U.push((u+cell[0])/2,(w+cell[1])/2):U.push(u,w)}
   for(const i of i0)I.push(i+base)}
  for(const c of n.children||[])walk(c,m)};
 for(const r of J.scenes[J.scene||0].nodes)walk(r,new T.Matrix4());
 P=new Float32Array(P);let q=new Uint32Array(I);const nv=P.length/3;
 if(tris&&q.length/3>tris){if(!S)throw Error(name+' needs the simplifier: give its path');const A=new Float32Array(nv*5);for(let i=0;i<nv;i++)A.set([N[i*3],N[i*3+1],N[i*3+2],U[i*2],U[i*2+1]],i*5);[q]=S.simplifyWithAttributes(q,P,3,A,5,[.3,.3,.3,.8,.8],null,tris*3,1,[]);if(q.length>tris*3.9)console.log('  (stopped early at',q.length/3,')')}
 const lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];for(const i of q)for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],P[i*3+k]);hi[k]=Math.max(hi[k],P[i*3+k])}
 const map=new Map(),v=[],ix=[];for(const i of q){let j=map.get(i);if(j==null){map.set(i,j=map.size);v.push(P[i*3],P[i*3+1],P[i*3+2],N[i*3],N[i*3+1],N[i*3+2],U[i*2],U[i*2+1])}ix.push(j)}
 if(map.size>65535)throw Error(name+' has too many corners');
 fs.writeFileSync(OUT+'r_'+name+'.bin',Buffer.concat([Buffer.from(new Float32Array(v).buffer),Buffer.from(new Uint16Array(ix).buffer)]));
 index[name]={v:map.size,i:ix.length,lo:lo.map(x=>+x.toFixed(4)),hi:hi.map(x=>+x.toFixed(4)),sheet,cell};console.log(name,ix.length/3,'triangles',hi.map((h,k)=>(h-lo[k]).toFixed(2)).join(' x '),'m',wrap?`(${wrap} corners outside the picture)`:'')}
fs.writeFileSync(OUT+'rooms.json',JSON.stringify(index,null,1));
