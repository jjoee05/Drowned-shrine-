// Scanned things (CC0, Poly Haven) cut down to what a phone can draw → art/scans/<name>.bin, listed in art/scans/index.json. Owner: ground chat.
// tools/scans/fetch.sh first, then: node tools/scans/meshes.mjs.   One unit = one metre in the scan; here every thing is stood on y = 0, centred, and scaled so its longest flat side is 1.
import fs from 'fs';import path from 'path';import {MeshoptSimplifier as S} from 'meshoptimizer';await S.ready;
const OUT=path.resolve(import.meta.dirname,'../../art/scans')+'/';
// name: [model, node, triangles, cell of the wood sheet or null]
const L={};
for(const[i,n]of['07','08','09','10','11','12','13'].entries()){L['stone_'+'abcdefg'[i]]=['rock_moss_set_02','rock_moss_set_02_rock'+n,1500,null];L['pebble_'+'abcdefg'[i]]=['rock_moss_set_02','rock_moss_set_02_rock'+n,90,null]}
for(const n of[1,2,3,4,5,6])L['boulder_'+'abcdef'[n-1]]=['rock_moss_set_01','rock_moss_set_01_rock0'+n,3200,null];
L.roots_bank=['root_cluster_01','root_cluster_01',7500,[0,0]];L.stump=['tree_stump_01','tree_stump_01',5200,[1,0]];
for(const c of'abc'){L['branch_'+c]=['dry_branches_medium_01','dry_branches_medium_01_'+c,420,[0,1]]}
for(const c of'abcd'){L['bark_'+c]=['bark_debris_01','bark_debris_01_'+c,260,[1,1]]}
L.pine_trunk=['pine_tree_01','pine_tree_01_a_LOD0',2600,null,1];L.pine_trunk_mid=['pine_tree_01','pine_tree_01_a_LOD0',500,null,1];L.lamp_post=['street_lamp_01','street_lamp_01',6500,[0,0,'half']];
const index={};
for(const[name,[model,node,want,cell,prim=0]]of Object.entries(L)){const d=`/tmp/src/${model}/1k/`,J=JSON.parse(fs.readFileSync(d+fs.readdirSync(d).find(f=>f.endsWith('.gltf')))),B=fs.readFileSync(d+J.buffers[0].uri);
 const acc=i=>{const a=J.accessors[i],v=J.bufferViews[a.bufferView],n={SCALAR:1,VEC2:2,VEC3:3,VEC4:4}[a.type],o=(v.byteOffset||0)+(a.byteOffset||0),T={5123:Uint16Array,5125:Uint32Array,5126:Float32Array,5121:Uint8Array}[a.componentType];if(v.byteStride&&v.byteStride!=n*T.BYTES_PER_ELEMENT)throw Error('interleaved');return new T(B.buffer.slice(B.byteOffset+o,B.byteOffset+o+a.count*n*T.BYTES_PER_ELEMENT))};
 const p=J.meshes[J.nodes.find(n=>n.name==node).mesh].primitives[prim],P=acc(p.attributes.POSITION),N=acc(p.attributes.NORMAL),U=acc(p.attributes.TEXCOORD_0),I=new Uint32Array(acc(p.indices)),nv=P.length/3;
 const A=new Float32Array(nv*5);for(let i=0;i<nv;i++){A.set([N[i*3],N[i*3+1],N[i*3+2],U[i*2],U[i*2+1]],i*5)}
 let[q]=S.simplifyWithAttributes(I,P,3,A,5,[.35,.35,.35,.6,.6],null,want*3,1,[]);if(q.length>want*3.6)[q]=S.simplifySloppy(I,P,3,null,want*3,1);
 let lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];for(const i of q)for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],P[i*3+k]);hi[k]=Math.max(hi[k],P[i*3+k])}const s=1/Math.max(hi[0]-lo[0],hi[2]-lo[2]);
 const map=new Map(),v=[],ix=[];for(const i of q){let j=map.get(i);if(j==null){map.set(i,j=map.size);let u=U[i*2],w=U[i*2+1];if(cell&&cell[2]=='half'){u=(u-Math.floor(u)+cell[0])/2;w=w-Math.floor(w)}else if(cell){u=(u-Math.floor(u)+cell[0])/2;w=(w-Math.floor(w)+cell[1])/2}v.push((P[i*3]-(lo[0]+hi[0])/2)*s,(P[i*3+1]-lo[1])*s,(P[i*3+2]-(lo[2]+hi[2])/2)*s,N[i*3],N[i*3+1],N[i*3+2],u,w)}ix.push(j)}
 fs.writeFileSync(OUT+name+'.bin',Buffer.concat([Buffer.from(new Float32Array(v).buffer),Buffer.from(new Uint16Array(ix).buffer)]));index[name]={v:map.size,i:ix.length,size:hi.map((h,k)=>+((h-lo[k])*s).toFixed(3))};console.log(name,ix.length/3,'triangles',index[name].size.join(' x '))}
fs.writeFileSync(OUT+'index.json',JSON.stringify(index,null,1));
