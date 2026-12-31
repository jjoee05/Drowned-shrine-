// The creatures' REAL bodies (assets/people/<name>.glb.xz, what BeastRig wears in the game) posed bone by bone, for tools/render.mjs. Owner: nights. Unpack them first: python3 tools/beast_skel.py
//   skin({name, scale, groups, b:{bone:[x,y,z,r00..r22]}}) → [{kind, piece, p, n, c}]   triangles in the world, colours as painted
import fs from 'fs';
const GROUP={wound:'plate',form:'reborn',hold:'cup',hurt:'off',seam:'off'},have={};
function load(name){if(have[name])return have[name];const b=fs.readFileSync(`build/beast/${name}.glb`),l=b.readUInt32LE(12),j=JSON.parse(b.subarray(20,20+l)),B=b.subarray(28+l),SZ={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT4:16},TY={5120:Int8Array,5121:Uint8Array,5122:Int16Array,5123:Uint16Array,5125:Uint32Array,5126:Float32Array};
 const acc=i=>{const a=j.accessors[i],v=j.bufferViews[a.bufferView],n=SZ[a.type],A=TY[a.componentType],w=A.BYTES_PER_ELEMENT,st=v.byteStride||n*w,o=new Float32Array(a.count*n),at=(v.byteOffset||0)+(a.byteOffset||0),D=new DataView(B.buffer,B.byteOffset);const g=A==Float32Array?p=>D.getFloat32(p,true):A==Uint32Array?p=>D.getUint32(p,true):A==Uint16Array?p=>D.getUint16(p,true):A==Uint8Array?p=>D.getUint8(p):p=>D.getInt8(p);const f=a.normalized?(A==Uint8Array?1/255:A==Uint16Array?1/65535:1/127):1;for(let i=0;i<a.count;i++)for(let k=0;k<n;k++)o[i*n+k]=g(at+i*st+k*w)*f;return o};
 const skel=JSON.parse(fs.readFileSync(`build/beast/${name}_skel.json`)),M=[];
 for(const q of j.nodes)if(q.mesh!=null)for(const r of j.meshes[q.mesh].primitives){const a=r.attributes,js=j.skins[q.skin||0].joints.map(i=>j.nodes[i].name);M.push({piece:q.name||j.meshes[q.mesh].name,js,p:acc(a.POSITION),n:acc(a.NORMAL),c:a.COLOR_0!=null?acc(a.COLOR_0):null,cs:a.COLOR_0!=null?SZ[j.accessors[a.COLOR_0].type]:0,J:acc(a.JOINTS_0),W:acc(a.WEIGHTS_0),i:acc(r.indices)})}
 return have[name]={skel,M}}
export function skin(o){const{skel,M}=load(o.name),s=o.scale||1,out=[];
 for(const m of M){const g=m.piece.match(/^([a-zA-Z]+)-([a-zA-Z]+)/);if(g&&((o.groups||{})[g[1]]??GROUP[g[1]]??g[2])!=g[2])continue;
  const n=m.p.length/3,P=new Float32Array(n*3),Q=new Float32Array(n*3),X=m.js.map(b=>o.b[b]&&skel[b]?{w:o.b[b],o:skel[b].slice(1)}:null);
  for(let i=0;i<n;i++){let x=0,y=0,z=0,a=0,b=0,c=0,t=0;for(let k=0;k<4;k++){const w=m.W[i*4+k];if(!w)continue;const q=X[m.J[i*4+k]];if(!q)continue;const r=q.w,u=(m.p[i*3]-q.o[0])*s,v=(m.p[i*3+1]-q.o[1])*s,h=(m.p[i*3+2]-q.o[2])*s,e=m.n[i*3],f=m.n[i*3+1],d=m.n[i*3+2];x+=w*(r[0]+r[3]*u+r[4]*v+r[5]*h);y+=w*(r[1]+r[6]*u+r[7]*v+r[8]*h);z+=w*(r[2]+r[9]*u+r[10]*v+r[11]*h);a+=w*(r[3]*e+r[4]*f+r[5]*d);b+=w*(r[6]*e+r[7]*f+r[8]*d);c+=w*(r[9]*e+r[10]*f+r[11]*d);t+=w}t=t||1;P[i*3]=x/t;P[i*3+1]=y/t;P[i*3+2]=z/t;const l=Math.hypot(a,b,c)||1;Q[i*3]=a/l;Q[i*3+1]=b/l;Q[i*3+2]=c/l}
  const N=m.i.length,p=new Float32Array(N*3),q=new Float32Array(N*3),c=new Float32Array(N*3).fill(1);for(let i=0;i<N;i++){const v=m.i[i];for(let k=0;k<3;k++){p[i*3+k]=P[v*3+k];q[i*3+k]=Q[v*3+k];if(m.c)c[i*3+k]=m.c[v*m.cs+k]}}
  const own=m.piece.replace(/^[a-zA-Z]+-[a-zA-Z]+_/,'').match(/^(.*?)\d*_Glow$/),gc=own&&(o.glow||{})[own[1]];out.push({glow:gc||null,kind:m.piece.split('_').pop(),piece:m.piece,p,n:q,c})}
 return out}
