// A photograph on a creature. Owner: night. photo(model, {skin, slots:['bark'], tile, shade}) gives every piece in those slots its own picture coordinates and the photo sheet assets/textures/wild_<skin>_*.
// Each limb (a connected bit of mesh) finds its own long way, and the grain runs along it. tint = a colour laid over the photograph; keep = its own colour times this instead. trunk=[ids] are wrapped round like a real trunk. Vertex colour stays as grey shade only: the dark in the hollows.
import {T,V,abs,max,min,PI,cl} from '../lib/kit.mjs';
export default ()=>[];
const key=(x,y,z)=>Math.round(x*200)+','+Math.round(y*200)+','+Math.round(z*200);
export function photo(m,{skin,slots,tile=6,trunk=[],lift=1,ids=null,seed=3,tint='#ffffff',keep=0}){
 for(const pc of m.pieces){if(ids?!ids.includes(pc.id):!slots.includes(pc.slot))continue;
  let g=pc.geo;if(g.index)g=pc.geo=g.toNonIndexed();const P=g.attributes.position,N=g.attributes.normal,C=g.attributes.color,n=P.count,U=new Float32Array(n*2),par=new Int32Array(n/3).map((_,i)=>i),find=a=>{while(par[a]!=a)a=par[a]=par[par[a]];return a},at=new Map();
  for(let i=0;i<n;i++){const k=key(P.getX(i),P.getY(i),P.getZ(i)),t=i/3|0;if(at.has(k)){const a=find(at.get(k)),b=find(t);if(a!=b)par[a]=b}else at.set(k,t)}
  const comp=new Map();for(let t=0;t<n/3;t++){const r=find(t);if(!comp.has(r))comp.set(r,[]);comp.get(r).push(t)}
  const off=pc.pos;let q=seed;
  for(const[r,ts]of comp){q=(q*16807)%2147483647;const o1=q/2147483647,o2=(q*7%1000)/1000;let ax=V(0,1,0);const c=V(0,0,0);let k=0;for(const t of ts)for(let j=0;j<3;j++){c.add(V(P.getX(t*3+j),P.getY(t*3+j),P.getZ(t*3+j)));k++}c.multiplyScalar(1/k);
   if(!trunk.includes(pc.id)&&ts.length>6){const M=[0,0,0,0,0,0];for(const t of ts)for(let j=0;j<3;j++){const x=P.getX(t*3+j)-c.x,y=P.getY(t*3+j)-c.y,z=P.getZ(t*3+j)-c.z;M[0]+=x*x;M[1]+=y*y;M[2]+=z*z;M[3]+=x*y;M[4]+=x*z;M[5]+=y*z}
    for(let i=0;i<24;i++){const v=V(M[0]*ax.x+M[3]*ax.y+M[4]*ax.z,M[3]*ax.x+M[1]*ax.y+M[5]*ax.z,M[4]*ax.x+M[5]*ax.y+M[2]*ax.z);if(v.lengthSq()<1e-12)break;ax=v.normalize()}}
   const e1=V(1,0,0).addScaledVector(ax,-ax.x);if(e1.lengthSq()<.05)e1.set(0,0,1).addScaledVector(ax,-ax.z);e1.normalize();const e2=V(0,0,0).crossVectors(ax,e1);
   let R=0;for(const t of ts)for(let j=0;j<3;j++){const d=V(P.getX(t*3+j),P.getY(t*3+j),P.getZ(t*3+j)).sub(c);R+=Math.hypot(d.dot(e1),d.dot(e2))}R/=k;const turns=max(1,Math.round(2*PI*R/tile));
   for(const t of ts){const p=[0,1,2].map(j=>V(P.getX(t*3+j),P.getY(t*3+j),P.getZ(t*3+j)));
    if(trunk.includes(pc.id)&&ts.length>200){const w=p.map(d=>{const x=d.x+off[0],z=d.z+off[2];return Math.atan2(z,x)/(2*PI)});for(let j=1;j<3;j++){if(w[j]-w[0]>.5)w[j]--;if(w[0]-w[j]>.5)w[j]++}p.forEach((d,j)=>{U[(t*3+j)*2]=w[j]*max(1,Math.round(2*PI*1.8/tile));U[(t*3+j)*2+1]=-(d.y+off[1])/tile})}
    else{const f=V(0,0,0).crossVectors(p[1].clone().sub(p[0]),p[2].clone().sub(p[0])),d1=abs(f.dot(e1)),d2=abs(f.dot(e2)),end=abs(f.dot(ax))>max(d1,d2);p.forEach((d,j)=>{const x=d.sub(c);U[(t*3+j)*2]=x.dot(end?e1:d1>d2?e2:e1)/tile+o1;U[(t*3+j)*2+1]=-x.dot(end?e2:ax)/tile+o2})}}}
  g.setAttribute('uv',new T.BufferAttribute(U,2));for(let i=0;i<n;i++){const v=cl((C.getX(i)*.6+.45)*lift,.2,1);C.setXYZ(i,v,v,v)}
  pc.skin=skin;pc.color=keep?'#'+[1,3,5].map(i=>Math.round(min(255,parseInt(pc.color.slice(i,i+2),16)*keep)).toString(16).padStart(2,'0')).join(''):tint;g.userData.skin=skin}
 return m}
// a whole shelf of old drawn things at once: every piece takes the photograph that suits its material and keeps a lift of its own colour (glass, metal, leaves and light are left alone)
const SKIN={Wood:['beam',6,2],WoodPlanks:['board',6,2],Slate:['boulder',7,2.1],Rock:['boulder',7,2.1],Granite:['boulder',7,2.1],Limestone:['boulder',8,1.9],Marble:['boulder',8,1.9],Basalt:['boulder',7,2.3],Sandstone:['boulder',7,2],Concrete:['boulder',7,2],Fabric:['canvas',3,1.5],Grass:['moss',5,2.2]};
export function dress(list,skip=[]){for(const m of list.flat()){if(skip.includes(m.name))continue;const by={};for(const p of m.pieces){const s=!p.skin&&!(p.trans>0)&&SKIN[p.mat];if(s&&p.tris>4)(by[p.mat]??=[]).push(p.id)}for(const[mat,ids]of Object.entries(by)){const[skin,tile,keep]=SKIN[mat];photo(m,{skin,ids,tile,keep,lift:1.12})}}return list}
