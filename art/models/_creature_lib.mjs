// Shared modelling helpers for creature_*.mjs (owner: creatures). Not a model file (leading underscore = ignored by the build).
import * as K from '../lib/kit.mjs';
const {T,V,lerp,cl,ss,sin,cos,PI,abs,max,min}=K;
export const deg=PI/180;
const vv=p=>p.isVector3?p.clone():V(...p);
// face winding decides visibility in Roblox: make every triangle agree with "outside" (signed volume > 0) and with its normals
export function solid(g){g=K.merge(g);const p=g.attributes.position,n=g.attributes.normal,c=g.attributes.color;let vol=0;const a=V(0,0,0),b=V(0,0,0),d=V(0,0,0);g.computeBoundingBox();const o=g.boundingBox.getCenter(V(0,0,0));
 for(let i=0;i<p.count;i+=3){a.fromBufferAttribute(p,i).sub(o);b.fromBufferAttribute(p,i+1).sub(o);d.fromBufferAttribute(p,i+2).sub(o);vol+=a.dot(b.clone().cross(d))}
 if(vol<0)for(const at of[p,n,c])for(let i=0;i<p.count;i+=3){const s=[at.getX(i+1),at.getY(i+1),at.getZ(i+1)];at.setXYZ(i+1,at.getX(i+2),at.getY(i+2),at.getZ(i+2));at.setXYZ(i+2,...s)}
 return fixN(g)}
// flips vertex normals that disagree with their face
export function fixN(g){const p=g.attributes.position,n=g.attributes.normal,a=V(0,0,0),b=V(0,0,0),d=V(0,0,0),q=V(0,0,0);for(let i=0;i<p.count;i+=3){a.fromBufferAttribute(p,i);b.fromBufferAttribute(p,i+1).sub(a);d.fromBufferAttribute(p,i+2).sub(a);b.cross(d);for(let j=i;j<i+3;j++){q.fromBufferAttribute(n,j);if(q.dot(b)<0)n.setXYZ(j,-q.x,-q.y,-q.z)}}return g}
export const flip=g=>{g=K.merge(g);for(const at of Object.values(g.attributes))for(let i=0;i<at.count;i+=3){const s=[at.getX(i+1),at.getY(i+1),at.getZ(i+1)];at.setXYZ(i+1,at.getX(i+2),at.getY(i+2),at.getZ(i+2));at.setXYZ(i+2,...s)}const n=g.attributes.normal;for(let i=0;i<n.count;i++)n.setXYZ(i,-n.getX(i),-n.getY(i),-n.getZ(i));return g};
export const both=g=>K.merge(g,flip(g)); // thin sheets seen from both sides
const sp=(c,p)=>Math.sign(c)*Math.pow(abs(c),p);
// scalar catmull-rom through [[t,v],..]
export function spline(k){return t=>{let i=0;while(i<k.length-2&&t>k[i+1][0])i++;const p1=k[i],p2=k[i+1],p0=k[i-1]||p1,p3=k[i+2]||p2,h=p2[0]-p1[0],x=cl((t-p1[0])/h),m1=(p2[1]-p0[1])/((p2[0]-p0[0])||1)*h,m2=(p3[1]-p1[1])/((p3[0]-p1[0])||1)*h,x2=x*x,x3=x2*x;return(2*x3-3*x2+1)*p1[1]+(x3-2*x2+x)*m1+(-2*x3+3*x2)*p2[1]+(x3-x2)*m2}}
// a body swept along a path. path = [[x,y,z],..]; prof = [{w,a,b,e}] one per path point (half width, height up, height down, exponent; 2 = ellipse). side = sideways hint.
export function sweep(path,prof,{side=[1,0,0],mod}={}){const pts=path.map(vv),n=pts.length-1,C=new T.CatmullRomCurve3(pts,false,'centripetal'),sh=V(...side),ks=['w','a','b','e'].map(k=>spline(prof.map((p,i)=>[i/n,p[k]??(k=='e'?2:k=='b'?p.a??p.w:p.w)])));
 const frame=t=>{t=cl(t);const p=C.getPoint(t),d=C.getTangent(t),up=d.clone().cross(sh);if(up.lengthSq()<1e-6)up.set(0,1,0);up.normalize();const s=up.clone().cross(d).normalize();return{p,d,s,up}};
 // up: path running to +Z -> +Y; path running down -> +Z, so for legs a = back half, b = front half
 const F={};const fr=t=>{const k=t.toFixed(5);if(F[k])return F[k];return F[k]=frame(t)};
 const S=(u,t,lift=0,scale=1)=>{const f=fr(t),q=u*2*PI,w=ks[0](t),a=ks[1](t),b=ks[2](t),e=2/ks[3](t),c=sp(cos(q),e),s=sp(sin(q),e);const wx=max(.001,w)*scale,h=max(.001,s>0?a:b)*scale;let v=f.p.clone().addScaledVector(f.s,c*wx).addScaledVector(f.up,s*h);if(lift){v.add(f.s.clone().multiplyScalar(c/max(wx,.01)).addScaledVector(f.up,s/max(h,.01)).normalize().multiplyScalar(lift))}if(mod)v=mod(v,u,t);return v};
 const mesh=(t0,t1,nu=20,nv=10,o={})=>{const{r0=1,r1=1,cap=true,lift=0,tuck=0}=o;const rows=[];if(cap)rows.push([t0,.001]);for(let j=0;j<=nv;j++){const x=j/nv,k=(o.sc?o.sc(x):1)*lerp(r0,1,ss(0,.25,x))*lerp(1,r1,ss(.75,1,x));rows.push([lerp(t0,t1,x),k])}if(cap)rows.push([t1,.001]);const g=K.surf((u,v)=>{const[t,k]=rows[Math.round(v*(rows.length-1))];return S(u,t,lift,k).toArray()},nu,rows.length-1,true);return solid(g)};
 return{S,fr,mesh,C,ks}}
// overlapping scales on a surface S(u,t,lift). rows run from t0 to t1, tips point to t1. each scale = keeled kite
export function shingle(S,t0,t1,rows,cols,{lift=.15,len=1.5,mask,R=K.rng(3),shade=.55,jit=.14,round=false,u0=0,u1=1,wd=.56}={}){const P=[],C=[],dt=(t1-t0)/rows,du=(u1-u0)/cols;
 const tri=(a,b,c,x,y,z)=>{P.push(...a.toArray(),...b.toArray(),...c.toArray());C.push(x,x,x,y,y,y,z,z,z)};
 for(let j=0;j<rows;j++)for(let i=0;i<cols;i++){const t=t0+dt*j,u=u0+(i+.5*(j%2)+.25)*du;const mk=mask?mask(u-Math.floor(u),t):1;if(!mk)continue;const h=lift*mk*R.r(.8,1.25),k=1-R()*jit*2,w=du*wd*(mk<1?.8+.2*mk:1);
  const L=S(u-w,t+dt*.1,h*.12),Q=S(u+w,t+dt*.1,h*.12),M=S(u,t+dt*.35,h*1.05),E=S(u,t+dt*len,h*.9),D=shade*k;
  // orientation: normal must point out
  const N=M.clone().sub(S(u,t+dt*.35,0)),c=Q.clone().sub(L).cross(E.clone().sub(L)),f=c.dot(N)>0;const tt=(a,b,c,x,y,z)=>f?tri(a,b,c,x,y,z):tri(a,c,b,x,z,y);
  if(round){const A=S(u-w*.72,t+dt*len*.62,h*.75),B=S(u+w*.72,t+dt*len*.62,h*.75);tt(L,Q,M,D,D,k);tt(L,M,A,D,k,k*.9);tt(A,M,E,k*.9,k,k);tt(M,B,E,k,k*.9,k);tt(M,Q,B,k,D,k*.9)}
  else{tt(L,Q,M,D,D,k);tt(L,M,E,D,k,k);tt(M,Q,E,k,D,k)}}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.computeVertexNormals();return g}
// horn / claw / spike along pts, radius r at the base, optional growth rings
export const horn=(pts,r,{seg=10,rs=8,rings=0,flat=1,pow=1}={})=>solid(K.limb(pts,t=>r*(1-Math.pow(t,1.15*pow)*.97)*(rings?1+.09*sin(t*rings*2*PI):1),seg,rs,flat!=1?(t,q)=>1+(flat-1)*abs(cos(q)):undefined));
// cheap 4/5 sided spike
export const spike=(base,tip,r,s=5,bend=[0,0,0])=>{base=vv(base);tip=vv(tip);const m=base.clone().lerp(tip,.55).add(V(...bend));return solid(K.limb([base,m,tip],t=>r*(1-t*.96),3,s))};
// blade spine: flat pointed plate. base centre, dir up, forward, dims
export function blade(b,up,fwd,h,l,th,lean=.5){const B=vv(b),U=vv(up).normalize(),F=vv(fwd).normalize(),S=U.clone().cross(F).normalize();const at=(x,y,z)=>B.clone().addScaledVector(S,x).addScaledVector(U,y).addScaledVector(F,z);
 const a=at(0,-.15*h,l*.5),c=at(0,-.15*h,-l*.5),t=at(0,h,l*lean),m1=at(th,h*.12,0),m2=at(-th,h*.12,0),e=at(0,h*.45,l*.42),e2=at(0,h*.42,-l*.18);const P=[],C=[];const tri=(p,q,r,x,y,z)=>{P.push(...p.toArray(),...q.toArray(),...r.toArray());C.push(x,x,x,y,y,y,z,z,z)};
 for(const[m,s]of[[m1,1],[m2,0]]){const L=[[a,m,e],[e,m,t],[t,m,e2],[e2,m,c]];for(const[p,q,r]of L){const v=q=>q===t?1:q===e||q===e2?.95:q===m?.8:.55;s?tri(p,q,r,v(p),v(q),v(r)):tri(p,r,q,v(p),v(r),v(q))}}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.computeVertexNormals();return solid(g)}
// noise
export const hash=(x,y,z)=>{let h=Math.imul(x|0,374761393)^Math.imul(y|0,668265263)^Math.imul(z|0,1440662683);h=Math.imul(h^(h>>>13),1274126177);return((h^(h>>>16))>>>0)/4294967296};
export const noise=(x,y,z)=>{const i=Math.floor(x),j=Math.floor(y),k=Math.floor(z),s=t=>t*t*(3-2*t),u=s(x-i),v=s(y-j),w=s(z-k);const h=(a,b,c)=>hash(i+a,j+b,k+c);return lerp(lerp(lerp(h(0,0,0),h(1,0,0),u),lerp(h(0,1,0),h(1,1,0),u),v),lerp(lerp(h(0,0,1),h(1,0,1),u),lerp(h(0,1,1),h(1,1,1),u),v),w)};
export const fbm=(x,y,z)=>.6*noise(x,y,z)+.28*noise(x*2.1,y*2.1,z*2.1)+.12*noise(x*4.3,y*4.3,z*4.3);
export const color=(g,k)=>K.shade(g,()=>k);
// jagged glowing crack ribbon on a surface: pts [[u,t],..]
export function crack(S,pts,w,lift=.1){const P=[];const v=pts.map(([u,t],i)=>{const a=S(u,t,lift),k=i==0||i==pts.length-1?.12:1;const q=pts[min(i+1,pts.length-1)],r=pts[max(i-1,0)];const d=S(q[0],q[1],lift).sub(S(r[0],r[1],lift)).normalize(),n=S(u,t,lift+1).sub(a).normalize(),s=d.clone().cross(n).normalize().multiplyScalar(w*k);return[a.clone().sub(s),a.clone().add(s),n]});
 for(let i=0;i<v.length-1;i++){const[a,b,n]=v[i],[c,d]=v[i+1];const f=b.clone().sub(a).cross(c.clone().sub(a)).dot(n)>0;(f?[[a,b,c],[b,d,c]]:[[a,c,b],[b,c,d]]).forEach(t=>t.forEach(p=>P.push(...p.toArray())))}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.computeVertexNormals();return g}
