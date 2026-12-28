// Helpers for the binding furnace (forge_*.mjs). Holds no models itself. Owner: forge.
// Same rule as the maker's board: detail is real shape plus vertex shade, never a texture.
import fs from 'fs';import path from 'path';
import {mergeVertices} from 'three/addons/utils/BufferGeometryUtils.js';
import * as Q from './_still.mjs';
export * from './_still.mjs';
const {T,V,J,ok,fix,put,surf,lathe,limb,deform,sin,cos,PI,abs,min,max,hypot,floor,lerp,ss,cl,TAU,n2,fbm}=Q;
export default ()=>[];
export const n3=(x,y,z,o=2)=>(fbm(x+z*.73+3.1,y-z*.41+7.7,o)+fbm(y+x*.37+17.3,z+x*.21+1.9,o))/2; // cheap 3D noise, 0..1
// box with rounded edges and n=[a,b,c] cells between them, so that a face can be dented, warped and shaded. o.skip like ['+z'], o.fn moves vertices
export function block(w,h,d,n=[3,1,1],r=.02,o={}){const S=[w,h,d],P=[],I=[];r=min(r,w*.4,h*.4,d*.4);
 const cs=S.map((L,i)=>{const a=[-L/2,-L/2+r];for(let k=1;k<n[i];k++)a.push(lerp(-L/2+r,L/2-r,k/n[i]));n[i]?a.push(L/2-r,L/2):a.push(L/2);return a}); // n = 0: no rounding at the far end (it is buried)
 for(let ax=0;ax<3;ax++)for(const s of[-1,1]){if(o.skip&&o.skip.includes((s>0?'+':'-')+'xyz'[ax]))continue;const a=(ax+1)%3,b=(ax+2)%3,A=cs[a],B=cs[b],k0=P.length/3;
  for(const q of B)for(const p of A){const v=[0,0,0];v[ax]=s*S[ax]/2;v[a]=p;v[b]=q;const e=v.map((c,i)=>cl(c,-S[i]/2+r,n[i]?S[i]/2-r:S[i]/2)),dl=v.map((c,i)=>c-e[i]),l=hypot(...dl)||1;P.push(...e.map((c,i)=>c+dl[i]/l*r))}
  const m=A.length;for(let j=0;j<B.length-1;j++)for(let i=0;i<m-1;i++){const q=k0+j*m+i;s>0?I.push(q,q+1,q+m,q+1,q+m+1,q+m):I.push(q,q+m,q+1,q+1,q+m,q+m+1)}}
 let g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setIndex(I);g=mergeVertices(g,1e-4);
 if(o.fn){const p=g.attributes.position;for(let i=0;i<p.count;i++)p.setXYZ(i,...o.fn(p.getX(i),p.getY(i),p.getZ(i)))}g.computeVertexNormals();return ok(g)}
// a hand-pressed brick: pillowed, pitted, corners knocked off. Its outer face looks to -Z
export const brick=(w,h,d,sd,n=[3,1,1],o={})=>{const cx=sd%2?1:-1,cy=(sd>>1)%2?1:-1,ch=o.r?0:(sd%5==0?.05:.018);return block(w,h,d,n,o.r||.017,{skip:['+z',...(o.skip||[])],fn:(x,y,z)=>{const k=ss(.1,0,hypot(x-cx*w/2,y-cy*h/2))*ss(0,-d/2,z)*ch;
  let X=x+(n3(x*7+sd,y*7,z*7)-.5)*.014-cx*k,Y=y+(n3(x*6,y*8+sd,z*6+4)-.5)*.014-cy*k,Z=z+(n3(x*13+sd*3,y*17,z*3,2)-.5)*.018+k*1.4;return o.fn?o.fn(X,Y,Z):[X,Y,Z]}})};
// flat bar swept along a path in the XY plane. pts [[x,y]..]; w across the path, d along Z, centred on z=0
export function ribbon(pts,w,d,o={}){const n=pts.length,b=min(o.b??.012,w*.4,d*.4),W=w/2,D=d/2,sec=[[-W+b,-D],[W-b,-D],[W,-D+b],[W,D-b],[W-b,D],[-W+b,D],[-W,D-b],[-W,-D+b]];
 const nor=pts.map((p,i)=>{const a=pts[o.closed?(i+n-1)%n:max(0,i-1)],c=pts[o.closed?(i+1)%n:min(n-1,i+1)],dx=c[0]-a[0],dy=c[1]-a[1],l=hypot(dx,dy)||1;return[-dy/l,dx/l]});
 const N=o.closed?n:n-1,g=surf((u,v)=>{const j=Math.round(v*N)%n,[a,z]=sec[Math.round(u*8)%8],k=o.taper?o.taper(j/(n-1)):1;return[pts[j][0]+nor[j][0]*a*k,pts[j][1]+nor[j][1]*a*k,z+(o.z?o.z(j/(n-1),pts[j]):0)]},8,N,true);
 if(o.closed)return fix(g);const capAt=j=>{const c=sec.map(([a,z])=>[pts[j][0]+nor[j][0]*a*(o.taper?o.taper(j/(n-1)):1),pts[j][1]+nor[j][1]*a*(o.taper?o.taper(j/(n-1)):1),z+(o.z?o.z(j/(n-1),pts[j]):0)]),q=[];for(let i=1;i<7;i++){const t=[c[0],c[i],c[i+1]];q.push(...(j?t:t.reverse()).flat())}const f=new T.BufferGeometry();f.setAttribute('position',new T.Float32BufferAttribute(q,3));f.computeVertexNormals();return f};
 return fix(Q.merge(g,capAt(0),capAt(n-1)))}
export const arcP=(cx,cy,r,a0,a1,n=16)=>Array.from({length:n+1},(_,i)=>{const a=lerp(a0,a1,i/n);return[cx+cos(a)*r,cy+sin(a)*r]});
// mouth outline: up one jamb, over the arch, down the other. hw = half width, y0 sill, yc arch centre
export const arch=(hw,y0,yc,n=20,m=4)=>[...Array.from({length:m},(_,i)=>[hw,lerp(y0,yc,i/m)]),...arcP(0,yc,hw,0,PI,n),...Array.from({length:m},(_,i)=>[-hw,lerp(yc,y0,(i+1)/m)])];
// rivet: a hammered dome looking to -Z, base on z=0
export const rivet=(x,y,z,r=.03,s=10)=>{const g=lathe([[r*1.05,0],[r*.92,r*.36],[r*.52,r*.62],[0,r*.7]],s);g.rotateX(-PI/2);g.rotateZ(x*31+y*17);g.translate(x,y,z);return fix(g)};
export const flip=g=>{g=(g.index?g.toNonIndexed():g.clone());const p=g.attributes.position;for(const t of Object.values(g.attributes))for(let i=0;i<p.count;i+=3)for(let j=0;j<t.itemSize;j++){const A=t.array,x=(i+1)*t.itemSize+j,y=(i+2)*t.itemSize+j,s=A[x];A[x]=A[y];A[y]=s}const a=g.attributes.normal.array;for(let i=0;i<a.length;i++)a[i]*=-1;return ok(g)};
// lump of coal: faceted, a little flat, sat at random
export const lump=(r,sd,det=1,o={})=>{const g=mergeVertices((()=>{const q=new T.IcosahedronGeometry(1,det);q.deleteAttribute('normal');q.deleteAttribute('uv');return q})(),1e-4),p=g.attributes.position;for(let i=0;i<p.count;i++){const x=p.getX(i),y=p.getY(i),z=p.getZ(i),k=(o.shape?o.shape(x,y,z)*(.93+.14*n3(x*5+sd,y*5,z*5)):.72+.56*n3(x*1.4+sd*3.7,y*1.4+sd,z*1.4))*r*(o.r?o.r(x,y,z):1);p.setXYZ(i,x*k,y*k*(o.flat??.8),z*k)}g.computeVertexNormals();return o.smooth?ok(g):ok(Q.flat(g))};
// charcoal: a chunk split along flat planes, not a ball. o.r carves cracks
export const chunk=(r,sd,det=1,o={})=>{const N=Array.from({length:11},(_,i)=>{const y=1-(i+.5)/11*2,q=Math.sqrt(1-y*y),a=i*2.39996+sd*1.7;return[cos(a)*q+.35*sin(sd*9.1+i),y+.3*sin(sd*5.3+i*2),sin(a)*q+.35*cos(sd*7.7+i*3),.62+.3*n2(sd*3.1+i,sd)]});
 return lump(r,sd,det,{...o,shape:(x,y,z)=>{let k=1.25;for(const[a,b,c,d]of N){const l=hypot(a,b,c),t=(x*a+y*b+z*c)/l;if(t>.2)k=min(k,d/t)}return k}})};
// cut a surface into bands along the lines where a field crosses the levels: smooth edges, not a staircase of triangles. f(x,y,z) from place alone, so neighbours agree
export const bands=(g,levels,f)=>{g=g.index?g.toNonIndexed():g;const p=g.attributes.position,m=g.attributes.normal,c=g.attributes.color,n=levels.length+1,B=Array.from({length:n},()=>[[],[],[]]);
 const mix=(a,b,k)=>a.map((v,i)=>v+(b[i]-v)*k);for(let i=0;i<p.count;i+=3){let poly=[0,1,2].map(j=>{const q=i+j;return[p.getX(q),p.getY(q),p.getZ(q),m.getX(q),m.getY(q),m.getZ(q),c?c.getX(q):1]});poly.forEach(v=>v.push(f(v[0],v[1],v[2])));
  const clip=(P,L,up)=>{const o=[];P.forEach((a,k)=>{const b=P[(k+1)%P.length],A=up?a[7]>=L:a[7]<L,Q=up?b[7]>=L:b[7]<L;if(A)o.push(a);if(A!=Q)o.push(mix(a,b,(L-a[7])/(b[7]-a[7])))});return o};
  for(let k=0;k<n;k++){let P=poly;if(k>0)P=clip(P,levels[k-1],true);if(k<n-1&&P.length)P=clip(P,levels[k],false);for(let j=1;j+1<P.length;j++)for(const v of[P[0],P[j],P[j+1]]){B[k][0].push(v[0],v[1],v[2]);B[k][1].push(v[3],v[4],v[5]);B[k][2].push(v[6],v[6],v[6])}}}
 return B.map(([P,N,C2])=>{if(!P.length)return null;const r=new T.BufferGeometry();r.setAttribute('position',new T.Float32BufferAttribute(P,3));r.setAttribute('normal',new T.Float32BufferAttribute(N,3));r.setAttribute('color',new T.Float32BufferAttribute(C2,3));return ok(r)})};
// square bar twisted like barley sugar: wob for limb()
export const twist=(turns,t0=0,t1=1)=>(t,q)=>{const a=ss(t0,t1,t)*turns*TAU,b=(((q+a)%(PI/2))+PI/2)%(PI/2)-PI/4;return .8/max(.72,cos(b))};
// runes straight from the game's own table, so an iron can never differ from the glyph a player traces
export const runes=()=>{const s=fs.readFileSync(path.resolve(import.meta.dirname,'../../src/shared/Items.luau'),'utf8'),a=s.slice(s.indexOf('Items.runes'),s.indexOf('Items.handles'));const r=[...a.matchAll(/id = "(\w+)"[^\n]*?glyph = \{((?:\s*\{[^{}]*\}\s*,?)+)\s*\}/g)].map(m=>({id:m[1],pts:[...m[2].matchAll(/\{\s*([\d.]+)\s*,\s*([\d.]+)/g)].map(q=>[+q[1],+q[2]])})),n=(a.match(/^\s*\{ id = "/gm)||[]).length;if(r.length!=n)throw new Error(`forge: read ${r.length} runes of ${n} from Items.luau`);return r};
export const IRON='#4a4848',BLUED='#4b5872',COPPER='#b0673c',SOOTY='#2c2826';
// ---- diet: edge-collapse simplifier. Drops the vertices whose loss changes neither the shape nor the painted shade; flat plate backs melt away, dents and soot stay.
// Vertices only ever slide onto a neighbour, corners keep their own normals (hard edges stay hard). e = allowed error in studs, cw = weight of shade.
export function slim(g,{e=.0062,cw=.055,min:lo=60}={}){g=g.index?g.toNonIndexed():g;const p=g.attributes.position,n=g.attributes.normal,c=g.attributes.color,N=p.count,ids=new Map(),X=[],Cc=[],cnt=[],vid=new Int32Array(N);
 for(let i=0;i<N;i++){const k=Math.round(p.getX(i)*8e3)+','+Math.round(p.getY(i)*8e3)+','+Math.round(p.getZ(i)*8e3);let q=ids.get(k);if(q===undefined){q=X.length;ids.set(k,q);X.push([p.getX(i),p.getY(i),p.getZ(i)]);Cc.push(0);cnt.push(0)}vid[i]=q;Cc[q]+=c.getX(i);cnt[q]++}
 const M=X.length;for(let i=0;i<M;i++)Cc[i]/=cnt[i];const F=[],VF=Array.from({length:M},()=>new Set()),Qd=Array.from({length:M},()=>new Float64Array(10));
 const cross=(a,b,d)=>{const ux=b[0]-a[0],uy=b[1]-a[1],uz=b[2]-a[2],vx=d[0]-a[0],vy=d[1]-a[1],vz=d[2]-a[2];return[uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx]};
 const addP=(q,a,b,d,w,t)=>{q[0]+=t*a*a;q[1]+=t*a*b;q[2]+=t*a*d;q[3]+=t*a*w;q[4]+=t*b*b;q[5]+=t*b*d;q[6]+=t*b*w;q[7]+=t*d*d;q[8]+=t*d*w;q[9]+=t*w*w};
 for(let i=0;i<N;i+=3){const v=[vid[i],vid[i+1],vid[i+2]];if(v[0]==v[1]||v[1]==v[2]||v[0]==v[2])continue;const f=F.length,co=[0,1,2].map(j=>[n.getX(i+j),n.getY(i+j),n.getZ(i+j),c.getX(i+j)]);F.push({v,co});const q=cross(X[v[0]],X[v[1]],X[v[2]]),l=hypot(...q);v.forEach(a=>VF[a].add(f));if(l<1e-12)continue;const u=q.map(a=>a/l),w=-(u[0]*X[v[0]][0]+u[1]*X[v[0]][1]+u[2]*X[v[0]][2]);v.forEach(a=>addP(Qd[a],...u,w,1))}
 const ec=new Map(),ek=(a,b)=>a<b?a*M+b:b*M+a;F.forEach((f,i)=>{for(let j=0;j<3;j++){const k=ek(f.v[j],f.v[(j+1)%3]);ec.set(k,ec.has(k)?-1:i)}});
 for(const[k,i]of ec)if(i>=0){const a=floor(k/M),b=k%M,f=F[i],q=cross(X[f.v[0]],X[f.v[1]],X[f.v[2]]),d=X[b].map((v,j)=>v-X[a][j]),m=[d[1]*q[2]-d[2]*q[1],d[2]*q[0]-d[0]*q[2],d[0]*q[1]-d[1]*q[0]],l=hypot(...m);if(l<1e-14)continue;const u=m.map(v=>v/l),w=-(u[0]*X[a][0]+u[1]*X[a][1]+u[2]*X[a][2]);for(const v of[a,b])addP(Qd[v],...u,w,4)}
 const ev=(q,[x,y,z])=>max(0,q[0]*x*x+2*q[1]*x*y+2*q[2]*x*z+2*q[3]*x+q[4]*y*y+2*q[5]*y*z+2*q[6]*y+q[7]*z*z+2*q[8]*z+q[9]);
 const ver=new Int32Array(M),dead=new Uint8Array(M),H=[];const up=h=>{let i=H.length;H.push(h);while(i){const q=(i-1)>>1;if(H[q][0]<=h[0])break;H[i]=H[q];i=q}H[i]=h},popH=()=>{const t=H[0],h=H.pop();if(H.length){let i=0;for(;;){let j=2*i+1;if(j>=H.length)break;if(j+1<H.length&&H[j+1][0]<H[j][0])j++;if(H[j][0]>=h[0])break;H[i]=H[j];i=j}H[i]=h}return t};
 const lim=e*e,cost=(u,v)=>{const l=hypot(X[u][0]-X[v][0],X[u][1]-X[v][1],X[u][2]-X[v][2]);return ev(Qd[u],X[v])+(cw*(Cc[u]-Cc[v]))**2*min(1,l*8)+l*l*1e-6},push=(u,v)=>{const k=cost(u,v);if(k<lim)up([k,u,v,ver[u],ver[v]])};
 const nb=u=>{const s=new Set();for(const f of VF[u])for(const v of F[f].v)if(v!=u)s.add(v);return s};for(let u=0;u<M;u++)for(const v of nb(u))push(u,v);
 let live=F.length;while(H.length&&live>lo){const[k,u,v,a,b]=popH();if(dead[u]||dead[v]||ver[u]!=a||ver[v]!=b)continue;let bad=false;for(const f of VF[u]){const t=F[f].v;if(t.includes(v))continue;const o=cross(...t.map(q=>X[q])),w=cross(...t.map(q=>X[q==u?v:q])),lo2=hypot(...o),lw=hypot(...w);if(lo2>1e-10&&(lw<1e-10||(o[0]*w[0]+o[1]*w[1]+o[2]*w[2])/lo2/lw<.55)){bad=true;break}}if(bad)continue;
  const cv=[];for(const f of VF[v]){const j=F[f].v.indexOf(v);cv.push(F[f].co[j])}
  for(const f of[...VF[u]]){const t=F[f];if(t.v.includes(v)){t.v.forEach(q=>VF[q].delete(f));t.v=null;live--;continue}const j=t.v.indexOf(u),o=t.co[j];let best=o,bd=-9;for(const q of cv){const d=q[0]*o[0]+q[1]*o[1]+q[2]*o[2];if(d>bd){bd=d;best=q}}t.v[j]=v;t.co[j]=bd>.5?best:[o[0],o[1],o[2],Cc[v]];VF[v].add(f)}
  VF[u].clear();dead[u]=1;for(let i=0;i<10;i++)Qd[v][i]+=Qd[u][i];ver[v]++;for(const w of nb(v)){push(v,w);push(w,v)}}
 const P=[],Nn=[],C2=[];for(const f of F)if(f.v)for(let j=0;j<3;j++){P.push(...X[f.v[j]]);const o=f.co[j];Nn.push(o[0],o[1],o[2]);C2.push(o[3],o[3],o[3])}
 const r=new T.BufferGeometry();r.setAttribute('position',new T.Float32BufferAttribute(P,3));r.setAttribute('normal',new T.Float32BufferAttribute(Nn,3));r.setAttribute('color',new T.Float32BufferAttribute(C2,3));return ok(r)}
// slim every piece of a finished model; per = {pieceId:{e,cw}} where one needs more care or less
export const diet=(m,o={},per={})=>{for(const p of m.pieces){if(per[p.id]===false)continue;const q=slim(p.geo,{...o,...per[p.id]});q.computeBoundingBox();const c=q.boundingBox.getCenter(V(0,0,0)),s=q.boundingBox.getSize(V(0,0,0));q.translate(-c.x,-c.y,-c.z);p.geo=q;p.pos=p.pos.map((v,i)=>v+c.toArray()[i]);p.size=s.toArray().map(v=>max(v,.02));p.tris=q.attributes.position.count/3}return m};
// ---- facing: throw away what no camera and no lamp on the stage can ever see from in front. Only for things that stand still or lurch a few degrees. at = where the model stands: [x,y,z,yaw in degrees]
const EYES=[];for(const x of[-3.4,3.4])for(const y of[.35,5.6])for(const z of[-2.7,-11.6])EYES.push([x,y,z]);
export const facing=(m,at=[0,0,0,0],skip=[],margin=.16)=>{const a=(at[3]||0)*PI/180,co=cos(a),si=sin(a);let was=0,now=0;for(const p of m.pieces){if(skip.includes(p.id))continue;const g=p.geo.index?p.geo.toNonIndexed():p.geo,q=g.attributes.position,keep=[];const w=i=>{const x=q.getX(i)+p.pos[0],y=q.getY(i)+p.pos[1],z=q.getZ(i)+p.pos[2];return[x*co+z*si+at[0],y+at[1],-x*si+z*co+at[2]]};
  for(let i=0;i<q.count;i+=3){const A=w(i),B=w(i+1),C=w(i+2),n=V(B[0]-A[0],B[1]-A[1],B[2]-A[2]).cross(V(C[0]-A[0],C[1]-A[1],C[2]-A[2])).normalize();if(EYES.some(e=>{const d=V(e[0]-A[0],e[1]-A[1],e[2]-A[2]).normalize();return d.dot(n)>-margin}))keep.push(i,i+1,i+2)}
  was+=q.count/3;now+=keep.length/3;if(!keep.length||keep.length==q.count)continue;const r=new T.BufferGeometry();for(const k of Object.keys(g.attributes)){const t=g.attributes[k],o=new Float32Array(keep.length*t.itemSize);keep.forEach((s,j)=>{for(let c=0;c<t.itemSize;c++)o[j*t.itemSize+c]=t.array[s*t.itemSize+c]});r.setAttribute(k,new T.BufferAttribute(o,t.itemSize))}
  r.computeBoundingBox();const c=r.boundingBox.getCenter(V(0,0,0)),s=r.boundingBox.getSize(V(0,0,0));r.translate(-c.x,-c.y,-c.z);p.geo=r;p.pos=p.pos.map((v,i)=>v+c.toArray()[i]);p.size=s.toArray().map(v=>max(v,.02));p.tris=keep.length/3}
 return m};
// ---- scars: hairline cracks and chips laid exactly on a finished surface. probe(geo, axis) returns fn(a,b) -> height of the surface nearest the viewer (axis 'z': looking at -Z; 'y': looking down)
export const probe=(g,ax)=>{const p=(g.index?g.toNonIndexed():g).attributes.position,C=new Map(),z=ax=='z',cell=.1,A=i=>p.getX(i),B=i=>z?p.getY(i):p.getZ(i),H=i=>z?-p.getZ(i):p.getY(i);
 for(let i=0;i<p.count;i+=3){const a=[A(i),A(i+1),A(i+2)],b=[B(i),B(i+1),B(i+2)];for(let x=floor(min(...a)/cell);x<=floor(max(...a)/cell);x++)for(let y=floor(min(...b)/cell);y<=floor(max(...b)/cell);y++){const k=x+','+y;C.has(k)?C.get(k).push(i):C.set(k,[i])}}
 return(x,y)=>{let best=null;for(const i of C.get(floor(x/cell)+','+floor(y/cell))||[]){const x0=A(i),y0=B(i),x1=A(i+1)-x0,y1=B(i+1)-y0,x2=A(i+2)-x0,y2=B(i+2)-y0,d=x1*y2-x2*y1;if(abs(d)<1e-10)continue;const u=((x-x0)*y2-x2*(y-y0))/d,v=(x1*(y-y0)-(x-x0)*y1)/d;if(u<-1e-4||v<-1e-4||u+v>1.0002)continue;const h=H(i)+u*(H(i+1)-H(i))+v*(H(i+2)-H(i));if(best===null||h>best)best=h}return best}};
export const scars=(at,ax,lift=.0035)=>{const P=[],N=[],put3=(a,b)=>{const h=at(a,b);return h===null?null:ax=='z'?[a,b,-h-lift]:[a,h+lift,b]},tri=(a,b,c)=>{if(!a||!b||!c)return;if(max(...[0,1,2].map(i=>max(a[i],b[i],c[i])-min(a[i],b[i],c[i])))>.2)return;const n=ax=='z'?(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])>0:(b[0]-a[0])*(c[2]-a[2])-(b[2]-a[2])*(c[0]-a[0])>0;for(const q of n?[a,c,b]:[a,b,c])P.push(...q);for(let i=0;i<3;i++)N.push(...(ax=='z'?[0,0,-1]:[0,1,0]))};
 return{crack(x,y,an,len,w,sd,n=9){let l=null;for(let i=0;i<=n;i++){const t=i/n,a=an+1.5*(n2(sd*3.7+i*.9,sd)-.5),k=w*sin(PI*(.1+.88*t))*(.6+.8*n2(i*3.3,sd));const L=[put3(x-sin(a)*k,y+cos(a)*k),put3(x+sin(a)*k,y-cos(a)*k)];if(l){tri(l[0],L[0],l[1]);tri(l[1],L[0],L[1])}l=L;x+=cos(a)*len/n;y+=sin(a)*len/n}return this},
  chip(x,y,r,sd){const n=5+sd%3,c=put3(x,y),q=Array.from({length:n},(_,i)=>{const a=i/n*TAU+sd,k=r*(.5+.9*n2(sd*1.9+i*2.3,i));return put3(x+cos(a)*k*1.35,y+sin(a)*k)});for(let i=0;i<n;i++)tri(c,q[i],q[(i+1)%n]);return this},
  geo(){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('normal',new T.Float32BufferAttribute(N,3));return ok(g)}}};
// ---- sort a finished geometry's triangles into several by key(cx,cy,cz, nx,ny,nz, i) -> bucket number (or -1 to drop). One surface, several colours: how iron runs from white to black and coal from ash to fire
export const split=(g,n,key)=>{g=g.index?g.toNonIndexed():g;const p=g.attributes.position,m=g.attributes.normal,c=g.attributes.color,B=Array.from({length:n},()=>[[],[],[]]);for(let i=0;i<p.count;i+=3){const x=(p.getX(i)+p.getX(i+1)+p.getX(i+2))/3,y=(p.getY(i)+p.getY(i+1)+p.getY(i+2))/3,z=(p.getZ(i)+p.getZ(i+1)+p.getZ(i+2))/3;
  const a=V(p.getX(i+1)-p.getX(i),p.getY(i+1)-p.getY(i),p.getZ(i+1)-p.getZ(i)).cross(V(p.getX(i+2)-p.getX(i),p.getY(i+2)-p.getY(i),p.getZ(i+2)-p.getZ(i))).normalize(),k=key(x,y,z,a.x,a.y,a.z,i/3);if(k<0||k>=n)continue;for(let j=0;j<3;j++){B[k][0].push(p.getX(i+j),p.getY(i+j),p.getZ(i+j));B[k][1].push(m.getX(i+j),m.getY(i+j),m.getZ(i+j));const q=c?c.getX(i+j):1;B[k][2].push(q,q,q)}}
 return B.map(([P,N,C2])=>{if(!P.length)return null;const r=new T.BufferGeometry();r.setAttribute('position',new T.Float32BufferAttribute(P,3));r.setAttribute('normal',new T.Float32BufferAttribute(N,3));r.setAttribute('color',new T.Float32BufferAttribute(C2,3));return ok(r)})};
