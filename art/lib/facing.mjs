// Roblox draws one side of a face only. Every loose, closed part of a mesh whose faces look inward is turned right side out. Owner: surfaces chat.
//   turn(geo) → how many triangles were turned (art/build.mjs or a model file may call it on a finished geometry)          node tools/facing.mjs   lists what is still wrong in build/geo
import {loose} from './bits.mjs';
export function parts(P){const{id}=loose({count:P.length/3,getX:i=>P[i*3],getY:i=>P[i*3+1],getZ:i=>P[i*3+2]}),S={};
 for(let i=0;i<P.length;i+=9){const s=S[id[i/3]]??={t:[],c:[0,0,0]};s.t.push(i);for(let j=0;j<9;j++)s.c[j%3]+=P[i+j]}
 for(const s of Object.values(S)){const n=s.t.length*3;s.c=s.c.map(v=>v/n);let V=0,A=0,X=[0,0,0];for(const i of s.t){const a=[0,1,2].map(k=>P[i+k]-s.c[k]),b=[0,1,2].map(k=>P[i+3+k]-s.c[k]),c=[0,1,2].map(k=>P[i+6+k]-s.c[k]),e=b.map((v,k)=>v-a[k]),f=c.map((v,k)=>v-a[k]),n=[e[1]*f[2]-e[2]*f[1],e[2]*f[0]-e[0]*f[2],e[0]*f[1]-e[1]*f[0]];A+=Math.hypot(...n);for(let k=0;k<3;k++)X[k]+=n[k];V+=a[0]*n[0]+a[1]*n[1]+a[2]*n[2]}
  s.closed=A>1e-9&&Math.hypot(...X)/A<.04&&s.t.length>=8;s.inward=s.closed&&V<-1e-7&&V/(A**1.5)<-.002}return Object.values(S)}
export function turn(g){const A=g.attributes,P=A.position.array,N=A.normal.array;let n=0;for(const s of parts(P)){let dis=0;for(const i of s.t){const e=[0,1,2].map(k=>P[i+3+k]-P[i+k]),q=[0,1,2].map(k=>P[i+6+k]-P[i+k]);if((e[1]*q[2]-e[2]*q[1])*(N[i]+N[i+3]+N[i+6])+(e[2]*q[0]-e[0]*q[2])*(N[i+1]+N[i+4]+N[i+7])+(e[0]*q[1]-e[1]*q[0])*(N[i+2]+N[i+5]+N[i+8])<0)dis++}
  const against=dis>s.t.length*.9; // its normals look one way and its faces the other: the faces are wrong
  if(!s.inward&&!(against&&s.t.length>40))continue;for(const i of s.t){n++;if(dis<s.t.length*.5)for(let k=0;k<9;k++)N[i+k]*=-1;for(const q of Object.values(A)){const m=q.itemSize,o=i/3*m;for(let k=0;k<m;k++){const t=q.array[o+m+k];q.array[o+m+k]=q.array[o+2*m+k];q.array[o+2*m+k]=t}}}}return n}
