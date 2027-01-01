// THE LAND OF THE NIGHT PLACES AND THE FOREST ROAD, each in one smooth, photographed piece (people chat, 30 Dec). Before this every hill was flat triangles 13 studs wide with a hard fold between them.
// Reads art/scans/land/<map>.json, written by world/lib/wild_land.luau: [skin, colour, then for each corner x, y, z, studs from where people walk].
// Every triangle is bent to its neighbours (curved point-normal triangles), cut into small ones, roughened (rock a lot, a path hardly), and each small one takes the photograph that lies nearest, with a ragged border.
// Where people walk the surface stays within 0.12 of the old floor, because that is what feet and props stand on.
import fs from 'fs';import path from 'path';import {T,V,abs,min,max,floor,hypot,sqrt,lerp,cl,ss} from '../lib/kit.mjs';
const D=path.resolve(import.meta.dirname,'../scans/land'),TILE=64,NEAR=8,FAR=4;
const STUDS={snow:11,ash:9,shingle:7,boulder:11,crag:17,moss:8,leaf:8,road:8,mud:8,stone:9};
const h3=(x,y,z)=>{let h=Math.imul(x|0,374761393)^Math.imul(y|0,668265263)^Math.imul(z|0,2147483647-91);h=Math.imul(h^h>>>13,1274126177);return((h^h>>>16)>>>0)/4294967295};
const vn=(x,y,z)=>{const X=floor(x),Y=floor(y),Z=floor(z),f=t=>t*t*(3-2*t),u=f(x-X),v=f(y-Y),w=f(z-Z);let r=0;for(let i=0;i<8;i++){const a=i&1,b=i>>1&1,c=i>>2&1;r+=h3(X+a,Y+b,Z+c)*(a?u:1-u)*(b?v:1-v)*(c?w:1-w)}return r*2-1};
const fbm=(x,y,z)=>vn(x,y,z)*.55+vn(x*2.03+7,y*2.03,z*2.03)*.28+vn(x*4.1,y*4.1+3,z*4.1)*.17,ridge=(x,y,z)=>1-2*abs(vn(x,y,z))*.7-abs(vn(x*2.1+5,y*2.1,z*2.1))*.6;
const lum=h=>{const n=parseInt(h,16);return .3*(n>>16)/255+.59*(n>>8&255)/255+.11*(n&255)/255};
export default k=>{const out=[];if(!fs.existsSync(D))return out;
 for(const f of fs.readdirSync(D).filter(f=>f.endsWith('.json')).sort()){const tris=JSON.parse(fs.readFileSync(path.join(D,f)));if(!tris.length)continue;
  // corners shared by several triangles become one: a mean normal, and how much of each photograph meets there
  const W=new Map(),tone={};for(const t of tris){const q=tone[t[0]]??=[0,0,0,0],n=parseInt(t[1],16);q[0]+=n>>16;q[1]+=n>>8&255;q[2]+=n&255;q[3]++}for(const s in tone)tone[s]=tone[s].slice(0,3).map(v=>v/tone[s][3]);
  const mean={};for(const s in tone)mean[s]=.3*tone[s][0]/255+.59*tone[s][1]/255+.11*tone[s][2]/255;
  const at=(x,y,z,w)=>{const key=[x,y,z].map(v=>Math.round(v*20)).join();let q=W.get(key);if(!q)W.set(key,q={p:V(x,y,z),n:V(0,0,0),w,s:{},g:0,k:0,id:W.size});q.w=min(q.w,w);return q};
  const F=tris.map(t=>{const c=[0,1,2].map(i=>at(t[2+i*4],t[3+i*4],t[4+i*4],t[5+i*4]));let n=V(0,0,0).crossVectors(c[1].p.clone().sub(c[0].p),c[2].p.clone().sub(c[0].p));return{c,n,s:t[0],g:lum(t[1])/max(.05,mean[t[0]])}}).filter(f=>f.n.lengthSq()>1e-4&&new Set(f.c).size==3);
  for(const q of F){const n=q.n.clone().normalize();for(let i=0;i<3;i++){const a=q.c[(i+1)%3].p.clone().sub(q.c[i].p).normalize(),b=q.c[(i+2)%3].p.clone().sub(q.c[i].p).normalize(),e=Math.acos(cl(a.dot(b),-1,1));const c=q.c[i];c.n.addScaledVector(n,e);c.s[q.s]=(c.s[q.s]||0)+e;c.g+=q.g*e;c.k+=e}}
  for(const c of W.values()){if(c.n.lengthSq()<1e-8)c.n.set(0,1,0);c.n.normalize();c.g=c.k?c.g/c.k:1;for(const s in c.s)c.s[s]/=c.k}
  const lev=q=>min(...q.c.map(c=>c.w))<62?NEAR:FAR,edge=new Map(),ek=(a,b)=>a.id<b.id?a.id+'_'+b.id:b.id+'_'+a.id;for(const q of F){q.L=lev(q);for(let i=0;i<3;i++){const e=ek(q.c[i],q.c[(i+1)%3]);edge.set(e,min(edge.get(e)??99,q.L))}}
  const bags={};
  for(const q of F){const[A,B,C]=q.c,P=[A.p,B.p,C.p],N=[A.n,B.n,C.n],L=q.L,w=(i,j)=>P[j].clone().sub(P[i]).dot(N[i]),b=(i,j)=>P[i].clone().multiplyScalar(2).add(P[j]).addScaledVector(N[i],-w(i,j)).multiplyScalar(1/3);
   const b210=b(0,1),b120=b(1,0),b021=b(1,2),b012=b(2,1),b102=b(2,0),b201=b(0,2),E=V(0,0,0).add(b210).add(b120).add(b021).add(b012).add(b102).add(b201).multiplyScalar(1/6),M=V(0,0,0).add(P[0]).add(P[1]).add(P[2]).multiplyScalar(1/3),b111=E.clone().add(E.clone().sub(M).multiplyScalar(.5));
   const raw=(u,v,t)=>{const o=V(0,0,0),flat=V(0,0,0).addScaledVector(P[0],u).addScaledVector(P[1],v).addScaledVector(P[2],t);for(const[p,m]of[[P[0],u*u*u],[P[1],v*v*v],[P[2],t*t*t],[b210,3*u*u*v],[b120,3*u*v*v],[b021,3*v*v*t],[b012,3*v*t*t],[b102,3*u*t*t],[b201,3*u*u*t],[b111,6*u*v*t]])o.addScaledVector(p,m);
    const far=u*A.w+v*B.w+t*C.w,n=V(0,0,0).addScaledVector(N[0],u).addScaledVector(N[1],v).addScaledVector(N[2],t);if(n.lengthSq()<1e-6)n.set(0,1,0);n.normalize();const dev=o.sub(flat),lim=lerp(.12,2.6,ss(9,42,far)),dl=dev.length();if(dl>lim)dev.multiplyScalar(lim/dl);
    const steep=ss(.82,.5,abs(n.y)),open=ss(3,26,far),x=flat.x,y=flat.y,z=flat.z,am=lerp(lerp(.05,.42,open),lerp(.35,1.15,open),steep),e=.35,big=(a,b,c)=>steep>.02?lerp(fbm(a*.21,b*.21,c*.21),ridge(a*.13,b*.17,c*.13),steep):fbm(a*.21,b*.21,c*.21),d0=big(x,y,z),g=V(big(x+e,y,z)-d0,big(x,y+e,z)-d0,big(x,y,z+e)-d0).multiplyScalar(am/e);
    const p=flat.add(dev).addScaledVector(n,am*d0-.03);g.addScaledVector(n,-g.dot(n));const nn=n.clone().sub(g).normalize();return{p,n:nn,f:n,far,g:u*A.g+v*B.g+t*C.g,d:d0,steep}};
   const snap=(u,v,t,i,j)=>{const m=edge.get(ek(q.c[i],q.c[j]));if(m>=L)return raw(u,v,t);const c=[u,v,t],s=c[j]*m,lo=floor(s+1e-6),r=s-lo,at=k=>{const a=[0,0,0];a[j]=k/m;a[i]=1-k/m;return raw(...a)};const a=at(lo);if(r<1e-5)return a;const d=at(lo+1);return{...a,p:a.p.clone().lerp(d.p,r),n:a.n.clone().lerp(d.n,r).normalize()}};
   const pt=[];for(let i=0;i<=L;i++){pt[i]=[];for(let j=0;j<=L-i;j++){const v=i/L,t=j/L,u=1-v-t;const c=(i==0)+(j==0)+(i+j==L);const o=c>=2?raw(u,v,t):i==0?snap(u,v,t,0,2):j==0?snap(u,v,t,0,1):i+j==L?snap(u,v,t,1,2):raw(u,v,t);o.b=[u,v,t];pt[i][j]=o}}
   const S=[...new Set([A,B,C].flatMap(c=>Object.keys(c.s)))];
   // how strongly each photograph pulls at a point; where two meet the small triangles are cut along the line between them
   const pull=(o,x)=>{const q=o.b[0]*(A.s[x]||0)+o.b[1]*(B.s[x]||0)+o.b[2]*(C.s[x]||0),e=x.length*31.7+x.charCodeAt(0);return q>0?q+.34*fbm(o.p.x*.3+e,o.p.y*.3,o.p.z*.3)+.16*fbm(o.p.x*1.1+e,o.p.y*1.1,o.p.z*1.1):-1};
   const mix=(a,b,r)=>({p:a.p.clone().lerp(b.p,r),n:a.n.clone().lerp(b.n,r).normalize(),f:a.f.clone().lerp(b.f,r),g:lerp(a.g,b.g,r),d:lerp(a.d,b.d,r),steep:lerp(a.steep,b.steep,r),b:a.b.map((v,i)=>lerp(v,b.b[i],r))});
   const lay=(a,b,c,s,fn)=>{const mx=(a.p.x+b.p.x+c.p.x)/3,mz=(a.p.z+b.p.z+c.p.z)/3,key=[floor(mx/TILE),floor(mz/TILE),s].join('|'),B_=bags[key]??={s,P:[],N:[],U:[],C:[]},ax=[abs(fn.x),abs(fn.y)*1.25,abs(fn.z)],o=ax.indexOf(max(...ax)),WALL=f=='area_cliffs.json'&&s!='shingle',K=(STUDS[s]||8)*(WALL?1.75:1);
    for(const v of[a,b,c]){B_.P.push(v.p.x,v.p.y,v.p.z);B_.N.push(v.n.x,v.n.y,v.n.z);const wx=WALL?.42*vn(v.p.x*.028,v.p.y*.028,v.p.z*.028+40)+.10*vn(v.p.x*.11,v.p.y*.11,7):0,wy=WALL?.42*vn(v.p.x*.028+90,v.p.y*.028,v.p.z*.028)+.10*vn(v.p.x*.11,v.p.y*.11,19):0; /* a wall 260 studs high shows its photograph forty times over: bent, no two rows line up (nights, 31 Dec) */ B_.U.push((o==0?v.p.z:v.p.x)/K+wx,(o==1?v.p.z:-v.p.y)/K+wy);const g=cl(lerp(1,v.g,.7)*(.93+.17*fbm(v.p.x*.045,v.p.y*.045,v.p.z*.045+9)+.1*v.d*lerp(.6,1.6,v.steep)),.45,1.2);B_.C.push(g,g,g)}};
   const put=(a,b,c)=>{const T3=[a,b,c],fn=a.f.clone().add(b.f).add(c.f);if(S.length<2)return lay(a,b,c,S[0],fn);const win=T3.map(o=>S.reduce((m,x)=>pull(o,x)>pull(o,m)?x:m,S[0])),w=[...new Set(win)];if(w.length<2)return lay(a,b,c,w[0],fn);
    const cut=(tri,s,t)=>{const d=tri.map(o=>pull(o,s)-pull(o,t)),side=k=>{const o=[];for(let i=0;i<3;i++){const j=(i+1)%3,x=d[i]*k,y=d[j]*k;if(x>=0)o.push(tri[i]);if(x*y<0)o.push(mix(tri[i],tri[j],x/(x-y)))}return o},fan=(o,z)=>{for(let i=2;i<o.length;i++)lay(o[0],o[i-1],o[i],z,fn)};fan(side(1),s);fan(side(-1),t)};
    cut(T3,w[0],w[1])};
   for(let i=0;i<L;i++)for(let j=0;j<L-i;j++){put(pt[i][j],pt[i+1][j],pt[i][j+1]);if(j<L-i-1)put(pt[i+1][j],pt[i+1][j+1],pt[i][j+1])}}
  const name='land_'+f.slice(0,-5),m=k.model(name,{height:40,pack:'land'});m.bone('Root',null,[0,0,0]);let n=0;
  for(const key of Object.keys(bags).sort()){const b=bags[key];if(b.P.length<9*6)continue;for(let c=0,i=0;i<b.P.length;i+=9*16000,c++){const g=new T.BufferGeometry(),e=i+9*16000;for(const[a,l,z]of[['position',b.P,3],['normal',b.N,3],['color',b.C,3]])g.setAttribute(a,new T.Float32BufferAttribute(l.slice(i,e),z));g.setAttribute('uv',new T.Float32BufferAttribute(b.U.slice(i/9*6,e/9*6),2));g.userData.skin=b.s;
   const col='#'+tone[b.s].map(v=>Math.round(v).toString(16).padStart(2,'0')).join('');m.piece(`t${n++}`,'Root',g,{shape:'Block',mat:{moss:'LeafyGrass',leaf:'LeafyGrass',road:'Ground',ash:'Ground',shingle:'Ground',mud:'Mud',snow:'Snow'}[b.s]||'Slate',color:col,shadow:true})}}
  out.push(m)}return out};
