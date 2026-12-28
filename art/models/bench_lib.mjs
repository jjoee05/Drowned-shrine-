// Helpers for the carving bench (bench_*.mjs). Holds no models itself. Owner: bench.
// Same rule as the maker's board and the furnace: detail is real shape plus vertex shade, never a texture.
// n3, block, ribbon, arcP, rivet, flip, slim and diet are copied from forge_lib.mjs (branch wandshop-forge) so that this branch builds without that one.
import {mergeVertices} from 'three/addons/utils/BufferGeometryUtils.js';
import * as Q from './_still.mjs';
export * from './_still.mjs';
const {T,V,J,ok,fix,put,surf,lathe,limb,deform,sin,cos,PI,abs,min,max,hypot,floor,lerp,ss,cl,TAU,n2,fbm,merge,tone}=Q;
export default ()=>[];
export const IRON='#4a4848',STEEL='#aab0b6',BRASS='#b98b3c',OAK='#8c6240',ASH='#c39a66',DARK='#5a3d29',PALE='#e2c190';
export const n3=(x,y,z,o=2)=>(fbm(x+z*.73+3.1,y-z*.41+7.7,o)+fbm(y+x*.37+17.3,z+x*.21+1.9,o))/2; // cheap 3D noise, 0..1
export function block(w,h,d,n=[3,1,1],r=.02,o={}){const S=[w,h,d],P=[],I=[];r=min(r,w*.4,h*.4,d*.4);
 const cs=S.map((L,i)=>{const a=[-L/2,-L/2+r];for(let k=1;k<n[i];k++)a.push(lerp(-L/2+r,L/2-r,k/n[i]));n[i]?a.push(L/2-r,L/2):a.push(L/2);return a}); // n = 0: no rounding at the far end (it is buried)
 for(let ax=0;ax<3;ax++)for(const s of[-1,1]){if(o.skip&&o.skip.includes((s>0?'+':'-')+'xyz'[ax]))continue;const a=(ax+1)%3,b=(ax+2)%3,A=cs[a],B=cs[b],k0=P.length/3;
  for(const q of B)for(const p of A){const v=[0,0,0];v[ax]=s*S[ax]/2;v[a]=p;v[b]=q;const e=v.map((c,i)=>cl(c,-S[i]/2+r,n[i]?S[i]/2-r:S[i]/2)),dl=v.map((c,i)=>c-e[i]),l=hypot(...dl)||1;P.push(...e.map((c,i)=>c+dl[i]/l*r))}
  const m=A.length;for(let j=0;j<B.length-1;j++)for(let i=0;i<m-1;i++){const q=k0+j*m+i;s>0?I.push(q,q+1,q+m,q+1,q+m+1,q+m):I.push(q,q+m,q+1,q+1,q+m,q+m+1)}}
 let g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setIndex(I);g=mergeVertices(g,1e-4);
 if(o.fn){const p=g.attributes.position;for(let i=0;i<p.count;i++)p.setXYZ(i,...o.fn(p.getX(i),p.getY(i),p.getZ(i)))}g.computeVertexNormals();return ok(g)}
export function ribbon(pts,w,d,o={}){const n=pts.length,b=min(o.b??.012,w*.4,d*.4),W=w/2,D=d/2,sec=[[-W+b,-D],[W-b,-D],[W,-D+b],[W,D-b],[W-b,D],[-W+b,D],[-W,D-b],[-W,-D+b]];
 const nor=pts.map((p,i)=>{const a=pts[o.closed?(i+n-1)%n:max(0,i-1)],c=pts[o.closed?(i+1)%n:min(n-1,i+1)],dx=c[0]-a[0],dy=c[1]-a[1],l=hypot(dx,dy)||1;return[-dy/l,dx/l]});
 const N=o.closed?n:n-1,g=surf((u,v)=>{const j=Math.round(v*N)%n,[a,z]=sec[Math.round(u*8)%8],k=o.taper?o.taper(j/(n-1)):1;return[pts[j][0]+nor[j][0]*a*k,pts[j][1]+nor[j][1]*a*k,z+(o.z?o.z(j/(n-1),pts[j]):0)]},8,N,true);
 if(o.closed)return fix(g);const capAt=j=>{const c=sec.map(([a,z])=>[pts[j][0]+nor[j][0]*a*(o.taper?o.taper(j/(n-1)):1),pts[j][1]+nor[j][1]*a*(o.taper?o.taper(j/(n-1)):1),z+(o.z?o.z(j/(n-1),pts[j]):0)]),q=[];for(let i=1;i<7;i++){const t=[c[0],c[i],c[i+1]];q.push(...(j?t:t.reverse()).flat())}const f=new T.BufferGeometry();f.setAttribute('position',new T.Float32BufferAttribute(q,3));f.computeVertexNormals();return f};
 return fix(Q.merge(g,capAt(0),capAt(n-1)))}
export const arcP=(cx,cy,r,a0,a1,n=16)=>Array.from({length:n+1},(_,i)=>{const a=lerp(a0,a1,i/n);return[cx+cos(a)*r,cy+sin(a)*r]});
export const rivet=(x,y,z,r=.03,s=8)=>{const g=lathe([[r*1.05,0],[r*.86,r*.46],[0,r*.74]],s);g.rotateX(-PI/2);g.rotateZ(x*31+y*17);g.translate(x,y,z);return fix(g)};
export const flip=g=>{g=(g.index?g.toNonIndexed():g.clone());const p=g.attributes.position;for(const t of Object.values(g.attributes))for(let i=0;i<p.count;i+=3)for(let j=0;j<t.itemSize;j++){const A=t.array,x=(i+1)*t.itemSize+j,y=(i+2)*t.itemSize+j,s=A[x];A[x]=A[y];A[y]=s}const a=g.attributes.normal.array;for(let i=0;i<a.length;i++)a[i]*=-1;return ok(g)};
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
export const diet=(m,o={},per={})=>{for(const p of m.pieces){if(per[p.id]===false)continue;const w={...o,...per[p.id]};if(w.e)w.e*=1.42;const q=slim(p.geo,w);q.computeBoundingBox();const c=q.boundingBox.getCenter(V(0,0,0)),s=q.boundingBox.getSize(V(0,0,0));q.translate(-c.x,-c.y,-c.z);p.geo=q;p.pos=p.pos.map((v,i)=>v+c.toArray()[i]);p.size=s.toArray().map(v=>max(v,.02));p.tris=q.attributes.position.count/3}return m};
// ---- wood. grain(o)(x,y,z) = 0 pale .. 1 dark line, for a stick whose length runs along o.ax. py,pz = where the pith runs: far away gives wide cathedral figure, inside gives rings on the end
export const grain=({ax='x',f=5,py=1.4,pz=.3,sd=0,wob=1.1,run=.5,lean=.03,kn=[]}={})=>(x,y,z)=>{const[l,a,b]=ax=='x'?[x,y,z]:ax=='y'?[y,x,z]:[z,y,x];let d=hypot(a-py-lean*l,b-pz)*f+wob*fbm(l*run+sd*3.1+7,b*1.7+a*1.3+sd,3)+.3*sin(l*1.3+sd),core=0;
 for(const[kl,kb,kr]of kn){const q=hypot((l-kl)*.55,b-kb);d+=1.7*(b>kb?1:-1)*Math.exp(-(q*q)/(kr*kr*7));core=max(core,1-ss(kr*.45,kr*1.1,q))}
 return max(ss(.42,.98,.5+.5*sin(d*TAU))*(1-core),core)};
// shade of old wood: grain, blotches, and whatever o.wear(x,y,z) says (multiplies)
export const woody=(o={})=>{const g=grain(o),k=o.k??.52,v=o.v??1,sd=o.sd||0;return(x,y,z)=>v*lerp(1,k,g(x,y,z))*lerp(.76,1.08,fbm(x*1.1+sd,z*1.1+y*1.4,3))*(o.wear?o.wear(x,y,z):1)};
// a squared timber, long axis o.ax, centred. n = cells along the length, m = cells across each face
export function timber(L,h,d,o={}){const ax=o.ax||'x',n=o.n||16,m=o.m||4,dim=ax=='x'?[L,h,d]:ax=='y'?[h,L,d]:[h,d,L],cel=ax=='x'?[n,m,m]:ax=='y'?[m,n,m]:[m,m,n],sd=o.sd||0,g=grain(o),li=ax=='x'?0:ax=='y'?1:2,rough=o.rough??.012;
 const wv=(x,y,z)=>{const l=[x,y,z][li],c=[x,y,z],a=(li+1)%3,b=(li+2)%3,dn=1-rough*2.2*(n3(x*2.3+sd,y*2.3,z*2.3)-.5)-.5*rough*g(x,y,z)/max(.1,min(h,d));c[a]=c[a]*dn+(o.bow||0)*sin((l/L+.5)*PI)+rough*1.5*sin(l*1.3+sd);c[b]=c[b]*dn+rough*1.5*cos(l*1.1+sd);return o.warp?o.warp(...c):c};
 return tone(block(...dim,cel,o.r??.035,{fn:wv,skip:o.skip}),woody(o))}
// ---- a board seen from above: rounded edges, drilled holes with real walls, a surface h(x,z) that can sag and dent. Long grain along x unless o.ax
export function board(o){const{x:[x0,x1],z:[z0,z1],y=0,t=.3,r=.03,nx=20,nz=10,rows=2,holes=[],h=()=>0}=o,sh=o.s||woody(o);
 const axis=(a,b,n,hs,cut=[])=>{let L=Array.from({length:n+1},(_,i)=>lerp(a+r,b-r,i/n));for(const[c,q]of hs)L=L.filter((v,i)=>i==0||i==L.length-1||abs(v-c)>q*1.9);for(const[c,q]of hs)for(let k=-2;k<=2;k++)L.push(c+q*.75*k);for(const c of cut)L.push(...c);L=[...new Set(L.map(v=>+v.toFixed(4)))].sort((p,q)=>p-q);
  const s=Array.from({length:rows+1},(_,k)=>-lerp(t,r,k/rows));return[...s.map(d=>[a,d]),[a+r*.3,-r*.3],...L.map(p=>[p,0]),[b-r*.3,-r*.3],...s.reverse().map(d=>[b,d])]};
 const X=axis(x0,x1,nx,holes.map(q=>[q[0],q[2]]),o.cutx),Z=axis(z0,z1,nz,holes.map(q=>[q[1],q[2]]),o.cutz),P=[],I=[],id=(i,j)=>j*X.length+i;
 for(const[z,dz]of Z)for(const[x,dx]of X){const d=min(dx,dz),q=[x,y+d+(d>-r*1.01?h(x,z):0),z];P.push(...(o.warp?o.warp(...q):q))}
 const near=(A,v)=>{let b=0;A.forEach((q,i)=>{if(q[1]==0&&abs(q[0]-v)<abs(A[b][0]-v)-1e-9||A[b][1]!=0&&q[1]==0)b=i});return b},H=holes.map(([hx,hz,q,dp])=>({hx,hz,q,dp:dp||t,i0:near(X,hx-1.5*q),i1:near(X,hx+1.5*q),j0:near(Z,hz-1.5*q),j1:near(Z,hz+1.5*q)}));
 for(let j=0;j<Z.length-1;j++)for(let i=0;i<X.length-1;i++){if(H.some(q=>i>=q.i0&&i<q.i1&&j>=q.j0&&j<q.j1))continue;const a=id(i,j),b=id(i+1,j),c=id(i,j+1),d=id(i+1,j+1);((i<X.length/2)==(j<Z.length/2))?I.push(a,c,d,a,d,b):I.push(a,c,b,b,c,d)}
 const pits=[];for(const q of H){const ring=[];for(let i=q.i0;i<q.i1;i++)ring.push([i,q.j0]);for(let j=q.j0;j<q.j1;j++)ring.push([q.i1,j]);for(let i=q.i1;i>q.i0;i--)ring.push([i,q.j1]);for(let j=q.j1;j>q.j0;j--)ring.push([q.i0,j]);
  const n=ring.length,b0=P.length/3,cs=ring.map(([i,j])=>{const a=Math.atan2(Z[j][0]-q.hz,X[i][0]-q.hx);return[cos(a),sin(a)]});const yy=y+h(q.hx,q.hz);for(const[c,s]of cs)P.push(q.hx+c*q.q*1.09,y+h(q.hx+c*q.q*1.2,q.hz+s*q.q*1.2),q.hz+s*q.q*1.09);
  for(let k=0;k<n;k++){const a=id(...ring[k]),b=id(...ring[(k+1)%n]),c=b0+k,d=b0+(k+1)%n;I.push(a,c,b,b,c,d)}
  const w=[],T3=(...v)=>w.push(...v.flat());for(let k=0;k<n;k++){const[c,s]=cs[k],[e,f]=cs[(k+1)%n],p=(c,s,m,d)=>[q.hx+c*q.q*m,yy+d,q.hz+s*q.q*m];for(const[m0,d0,m1,d1]of[[1.09,h(q.hx,q.hz)*0,1,-.02],[1,-.02,.97,-q.dp]]){const A=p(c,s,m0,d0),B=p(e,f,m0,d0),C=p(c,s,m1,d1),D=p(e,f,m1,d1);T3(A,C,B,B,C,D)}if(!o.thru)T3(p(c,s,.97,-q.dp),[q.hx,yy-q.dp,q.hz],p(e,f,.97,-q.dp))}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(w,3));g.computeVertexNormals();if(g.attributes.normal.getY(0)<0)pits.push(flip(g));else pits.push(ok(g))}
 // underside, one quad
 const u=P.length/3;for(const[a,b]of[[x0,z0],[x1,z0],[x1,z1],[x0,z1]]){const q=[a,y-t,b];P.push(...(o.warp?o.warp(...q):q))}if(!o.open)I.push(u,u+1,u+2,u,u+2,u+3);
 const K=[],pt=i=>[P[i*3],P[i*3+1],P[i*3+2]];for(let i=0;i<I.length;i+=3){const[a,b,c]=[pt(I[i]),pt(I[i+1]),pt(I[i+2])],e=b.map((v,k)=>v-a[k]),f=c.map((v,k)=>v-a[k]);if(hypot(e[1]*f[2]-e[2]*f[1],e[2]*f[0]-e[0]*f[2],e[0]*f[1]-e[1]*f[0])>1e-9)K.push(I[i],I[i+1],I[i+2])}
 const nu=P.length/3-4,mk=l=>{let g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setIndex(l);g=mergeVertices(g,1e-4);g.computeVertexNormals();return ok(g)};
 const top=K.filter((_,i)=>K[i-i%3]<nu),bot=K.filter((_,i)=>K[i-i%3]>=nu);const g=merge(mk(top),...(bot.length?[mk(bot)]:[]));
 const inH=(x,yy,z)=>{for(const q of H){const d=hypot(x-q.hx,z-q.hz)/q.q;if(d<1.11&&yy<y+h(x,z)-.004)return lerp(.5,.1,ss(0,.25,y-yy))}return 1},rim=(x,yy,z)=>{let m=1;for(const q of H){const d=hypot(x-q.hx,z-q.hz)/q.q;if(yy>y-r*2)m*=lerp(.62,1,ss(1.05,1.7,d))}return m};
 return ok(merge(tone(g,(a,b,c)=>sh(a,b,c)*rim(a,b,c)),...pits.map(p=>tone(p,(a,b,c)=>sh(a,b,c)*inH(a,b,c)))))}
// ---- marks laid exactly on a finished surface: probe finds its height, marks draws hairlines, chips and arcs on it. ax 'y' = seen from above, 'z' = seen from -Z
export const probe=(g,ax)=>{const p=(g.index?g.toNonIndexed():g).attributes.position,C=new Map(),z=ax=='z',cell=.1,A=i=>p.getX(i),B=i=>z?p.getY(i):p.getZ(i),H=i=>z?-p.getZ(i):p.getY(i);
 for(let i=0;i<p.count;i+=3){const a=[A(i),A(i+1),A(i+2)],b=[B(i),B(i+1),B(i+2)];for(let x=floor(min(...a)/cell);x<=floor(max(...a)/cell);x++)for(let y=floor(min(...b)/cell);y<=floor(max(...b)/cell);y++){const k=x+','+y;C.has(k)?C.get(k).push(i):C.set(k,[i])}}
 return(x,y)=>{let best=null;for(const i of C.get(floor(x/cell)+','+floor(y/cell))||[]){const x0=A(i),y0=B(i),x1=A(i+1)-x0,y1=B(i+1)-y0,x2=A(i+2)-x0,y2=B(i+2)-y0,d=x1*y2-x2*y1;if(abs(d)<1e-10)continue;const u=((x-x0)*y2-x2*(y-y0))/d,v=(x1*(y-y0)-(x-x0)*y1)/d;if(u<-1e-4||v<-1e-4||u+v>1.0002)continue;const h=H(i)+u*(H(i+1)-H(i))+v*(H(i+2)-H(i));if(best===null||h>best)best=h}return best}};
export const marks=(at,ax,lift=.004)=>{const P=[],N=[],p3=(a,b)=>{const h=at(a,b);return h===null?null:ax=='z'?[a,b,-h-lift]:[a,h+lift,b]},tri=(a,b,c)=>{if(!a||!b||!c)return;if(max(...[0,1,2].map(i=>max(a[i],b[i],c[i])-min(a[i],b[i],c[i])))>.45)return;const n=ax=='z'?(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])>0:(b[0]-a[0])*(c[2]-a[2])-(b[2]-a[2])*(c[0]-a[0])>0;for(const q of n?[a,c,b]:[a,b,c])P.push(...q);for(let i=0;i<3;i++)N.push(...(ax=='z'?[0,0,-1]:[0,1,0]))};
 return{line(x,y,an,len,w,sd,{n=8,jit=.2,even}={}){let l=null;for(let i=0;i<=n;i++){const t=i/n,a=an+jit*2*(n2(sd*3.7+i*.9,sd)-.5),k=even?w:w*sin(PI*(.08+.88*t))*(.6+.8*n2(i*3.3,sd)),L=[p3(x-sin(a)*k,y+cos(a)*k),p3(x+sin(a)*k,y-cos(a)*k)];if(l){tri(l[0],L[0],l[1]);tri(l[1],L[0],L[1])}l=L;x+=cos(a)*len/n;y+=sin(a)*len/n}return this},
  arc(x,y,R,w,a0,a1,sd,n=30){let l=null;for(let i=0;i<=n;i++){const a=lerp(a0,a1,i/n),k=w*(.35+1.1*n2(i*.7+sd,sd))*(i==0||i==n?.2:1),L=[p3(x+cos(a)*(R-k),y+sin(a)*(R-k)),p3(x+cos(a)*(R+k),y+sin(a)*(R+k))];if(l){tri(l[0],L[0],l[1]);tri(l[1],L[0],L[1])}l=L}return this},
  chip(x,y,r,sd,sx=1.35){const n=5+sd%3,c=p3(x,y),q=Array.from({length:n},(_,i)=>{const a=i/n*TAU+sd,k=r*(.5+.9*n2(sd*1.9+i*2.3,i));return p3(x+cos(a)*k*sx,y+sin(a)*k)});for(let i=0;i<n;i++)tri(c,q[i],q[(i+1)%n]);return this},
  geo(){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('normal',new T.Float32BufferAttribute(N,3));return ok(g)}}};
// a dark split running along a turned piece (axis Y, radius r(y)), from y0 to y1 at angle q
export const split=(r,q,y0,y1,w=.012,sd=1,n=8,lift=.003)=>{const p=[];let l=null;for(let i=0;i<=n;i++){const t=i/n,y=lerp(y0,y1,t),R=r(y)+lift,a=q+.25*(n2(t*3+sd,sd)-.5),k=w*sin(PI*(.05+.93*t))/R,L=[a-k,a+k].map(b=>[cos(b)*R,y,sin(b)*R]);if(l)p.push(...l[0],...L[0],...l[1],...l[1],...L[0],...L[1]);l=L}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.computeVertexNormals();const n0=g.attributes.normal;return n0.getX(3)*cos(q)+n0.getZ(3)*sin(q)<0?flip(g):ok(g)};
// a turned stick, axis Y, from control points [[r,y]..]: smooth beads, closed ends, wood figure. returns geometry with .r = radius function
export function turned(pts,{seg=16,n=30,sd=1,f=9,k=.5,v=1,ridge=0,wear,warp}={}){const r0=Q.profile(pts),y0=pts[0][1],y1=pts[pts.length-1][1],r=y=>r0(y),ys=Q.rings(r,y0,y1,n),gr=grain({ax:'y',f,py:.07,pz:.05,sd,wob:1.5,run:.8});const g=merge(Q.turn(r,ys,seg,warp||(ridge?(y,q)=>1+ridge*sin(y*90+q):undefined)),Q.cap(max(1e-4,r(y0)),y0,seg,false),Q.cap(max(1e-4,r(y1)),y1,seg,true));
 const q=tone(fix(g),(x,y,z)=>v*lerp(1,k,gr(x*1,y,z))*lerp(.8,1.06,fbm(y*2+sd,x*5+z*5,2))*(wear?wear(x,y,z):1));q.r=r;return q}
// a two-sided ribbon along a path of [x,y,z] with width directions: shavings, straps, cloth strips. pts:[{p,w}] p centre, w half-width vector
export const strip=(pts,cup=0)=>{const n=pts.length-1;return Q.twoSided(ok(surf((u,v)=>{const{p,w,c}=pts[Math.round(v*n)],k=u*2-1;return p.map((a,i)=>a+w[i]*k+(c?c[i]*cup*(1-k*k):0))},cup?2:1,n).toNonIndexed()))};
