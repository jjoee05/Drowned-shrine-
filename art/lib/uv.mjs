// Texture coordinates for a piece, so that real surface maps can sit on it. Owner: look. Tile sizes match src/shared/SurfaceGen.luau.
// addUV(geometry, mat) → the same geometry (made non-indexed) with a `uv` attribute. The map's grain runs along U: along the length of each separate stick, plank or bar, whatever way it lies.
//   In art/build.mjs, before mergeVertices:   const g=mergeVertices(addUV(p.geo.clone(),p.mat),1e-4);
//   and in the attributes:                    TEXCOORD_0:add(new Float32Array(g.attributes.uv.array),'VEC2',34962)      with VEC2:2 in the size table.
// Each loose part of a piece (one brick, one plank) gets its own place on the map, so no two show the same marks. Round things are unrolled, flat ones are projected.
import * as T from 'three';
export const TILE={wood:1.6,brick:1.1,leather:1.1,brass:1.5,iron:1.8};
export const KIND={Wood:'wood',WoodPlanks:'wood',Brick:'brick',Concrete:'brick',Slate:'brick',Leather:'leather',Metal:'brass',Foil:'brass',CorrodedMetal:'iron'};
const {abs,min,max,PI,round,sqrt,atan2,hypot}=Math,dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],unit=a=>{const l=hypot(...a)||1;return a.map(v=>v/l)};
// longest direction of a cloud of points: power iteration on the covariance
function axis(P){const m=[0,0,0];for(const p of P)for(let k=0;k<3;k++)m[k]+=p[k]/P.length;const C=[[0,0,0],[0,0,0],[0,0,0]];for(const p of P)for(let i=0;i<3;i++)for(let j=0;j<3;j++)C[i][j]+=(p[i]-m[i])*(p[j]-m[j]);
 const d=[C[0][0],C[1][1],C[2][2]];let v=[.02,.03,.04];v[d.indexOf(max(...d))]=1;for(let k=0;k<40;k++)v=unit(C.map(r=>dot(r,v)));const snap=v.findIndex(x=>abs(x)>.995);if(snap>=0)v=[0,1,2].map(i=>i==snap?1:0);return[m,v]}
// fine = how much smaller the pattern is: a wand is held up to the eye, so its grain must be a wand's grain, not a plank's
export const fineOf=model=>/^wand_/.test(model)?.32:1;
export function addUV(g,mat,fine=1){if(g.index)g=g.toNonIndexed();const p=g.attributes.position,N=p.count,uv=new Float32Array(N*2),t=(TILE[KIND[mat]]||1.4)*fine,at=i=>[p.getX(i),p.getY(i),p.getZ(i)];
 const key=new Map(),id=new Int32Array(N),par=[];const find=a=>{while(par[a]!=a)a=par[a]=par[par[a]];return a};
 for(let i=0;i<N;i++){const k=at(i).map(v=>round(v*2000)).join();let q=key.get(k);if(q==null){q=par.length;key.set(k,q);par.push(q)}id[i]=q}
 for(let i=0;i<N;i+=3){const a=find(id[i]);par[find(id[i+1])]=a;par[find(id[i+2])]=find(a)}
 const parts=new Map();for(let i=0;i<N;i+=3){const r=find(id[i]);let l=parts.get(r);if(!l)parts.set(r,l=[]);l.push(i)}
 let n=0;for(const tris of parts.values()){n++;const P=tris.flatMap(i=>[at(i),at(i+1),at(i+2)]),[m,d]=axis(P);let e=abs(d[1])<.9?[0,1,0]:[0,0,1];const x=unit(cross(e,d)),y=cross(d,x),ou=(n*.7548777)%1,ov=(n*.5698403)%1;
  const F=[];let flat=0,all=0;for(const i of tris){const a=at(i),b=at(i+1),c=at(i+2),f=cross([0,1,2].map(k=>b[k]-a[k]),[0,1,2].map(k=>c[k]-a[k])),A=hypot(...f)/2,u=unit(f),nd=dot(u,d),nx=dot(u,x),ny=dot(u,y);F.push([nd,nx,ny]);if(abs(nd)<.7){all+=A;if(max(abs(nx),abs(ny))>.985)flat+=A}}
  const long=P.map(q=>dot([q[0]-m[0],q[1]-m[1],q[2]-m[2]],d)),L=max(...bounds(long))-min(...bounds(long)),R=P.reduce((s,q)=>{const w=[q[0]-m[0],q[1]-m[1],q[2]-m[2]];return s+hypot(dot(w,x),dot(w,y))},0)/P.length;
  // a board is not a barrel (Jamie's photo, 28 Dec: star-shaped grain): only a cross-section about as thick as it is wide is unrolled. Everything else is projected along its own two sides
  let ca=0,cb=0,cc=0;for(const q of P){const w=[q[0]-m[0],q[1]-m[1],q[2]-m[2]],a=dot(w,x),b=dot(w,y);ca+=a*a;cb+=a*b;cc+=b*b}
  const mid=(ca+cc)/2,dif=Math.hypot((ca-cc)/2,cb),slim=sqrt(max(0,mid-dif)/max(1e-9,mid+dif)),round_=slim>.6;
  if(!round_){const an=.5*atan2(2*cb,ca-cc),c=Math.cos(an),s=Math.sin(an),x0=[...x],y0=[...y];for(let k=0;k<3;k++){x[k]=x0[k]*c+y0[k]*s;y[k]=y0[k]*c-x0[k]*s}F.length=0;for(const i of tris){const a=at(i),b=at(i+1),c2=at(i+2),u=unit(cross([0,1,2].map(k=>b[k]-a[k]),[0,1,2].map(k=>c2[k]-a[k])));F.push([dot(u,d),dot(u,x),dot(u,y)])}}
  const roll=round_&&all>0&&flat/all<.45&&L>R*1.6,turns=max(1,round(2*PI*R/t*4)/4),whole=max(1,round(turns)); // unrolled: a whole number of tiles goes round, so the seam does not show
  tris.forEach((i,j)=>{const[nd,nx,ny]=F[j],Q=[i,i+1,i+2].map(q=>{const a=at(q),w=[a[0]-m[0],a[1]-m[1],a[2]-m[2]];return[dot(w,d),dot(w,x),dot(w,y)]});let out;
   if(abs(nd)>=.7)out=Q.map(q=>[q[1]/t,q[2]/t]);
   else if(roll){const th=Q.map(q=>atan2(q[2],q[1])/(2*PI));for(let k=1;k<3;k++){while(th[k]-th[0]>.5)th[k]--;while(th[0]-th[k]>.5)th[k]++}out=Q.map((q,k)=>[q[0]/t,th[k]*whole])}
   else out=Q.map(q=>[q[0]/t,(abs(nx)>abs(ny)?q[2]:q[1])/t]);
   out.forEach((o,k)=>{uv[(i+k)*2]=o[0]+ou;uv[(i+k)*2+1]=o[1]+ov})})}
 g.setAttribute('uv',new T.BufferAttribute(uv,2));return g}
const bounds=a=>{let l=Infinity,h=-Infinity;for(const v of a){if(v<l)l=v;if(v>h)h=v}return[l,h]};
