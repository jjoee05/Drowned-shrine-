// Shared parts for creature_*.mjs (owner: creatures): bark, braided roots, leaves, tufts. The default export makes no model.
import * as K from '../lib/kit.mjs';
import * as B from './_creature_lib.mjs';
const {T,V,lerp,cl,ss,sin,cos,PI,abs,max,min}=K;
export default ()=>[];
const vv=p=>p.isVector3?p.clone():V(...p);
// bark: ridges run along `ax` (0 x, 1 y, 2 z); grooves are pushed in and darkened
export function bark(g,{a=.05,f=3,ax=1,k=.22,lo=.42,s=0}={}){g=B.solid(g);const w=K.deform(g,(x,y,z)=>[x,y,z]),p=w.attributes.position,n=w.attributes.normal,q=[0,0,0];
 const h=(x,y,z)=>{q[0]=x*f;q[1]=y*f;q[2]=z*f;q[ax]*=k;const r=1-abs(2*B.noise(q[0]+s,q[1]+7,q[2]+3)-1);return .7*r*r+.3*B.noise(q[0]*2.7+s,q[1]*2.7,q[2]*2.7)};
 const v=[];for(let i=0;i<p.count;i++){const e=h(p.getX(i),p.getY(i),p.getZ(i));v.push(e);p.setXYZ(i,p.getX(i)+n.getX(i)*(e-.5)*2*a,p.getY(i)+n.getY(i)*(e-.5)*2*a,p.getZ(i)+n.getZ(i)*(e-.5)*2*a)}
 w.setAttribute('color',new T.Float32BufferAttribute(v.flatMap(e=>{const c=lerp(lo,1,ss(.12,.75,e));return[c,c,c]}),3));w.computeVertexNormals();return K.merge(w)}
export const rootlet=(pts,r0,r1,seg=8,rs=6,wob=.12,c=1)=>{const o=pts.length*3.1+r0*40,g=B.solid(K.limb(pts,t=>lerp(r0,r1,t**.8)*(1+wob*sin(t*11+o)),seg,rs,(t,q)=>1+wob*.8*sin(q*3+t*9+o)));return K.shade(g,(x,y,z)=>c*(.72+.36*B.noise(x*4+o,y*2.4,z*4)))};
// n strands winding round a swept body S(u,t,lift)
export function braid(S,n,{turns=.4,r=.1,t0=0,t1=1,lift=0,R=K.rng(3),seg=9,rs=6,jit=.05,end=.35,u0=0,u1=1}={}){const o=[];for(let i=0;i<n;i++){const u=lerp(u0,u1,(i+.5)/n)+R.r(-jit,jit),tw=turns*R.r(.6,1.3),a=t0+R.r(0,.06),b=t1-R.r(0,.1),rr=r*R.r(.7,1.3),pts=[];for(let j=0;j<=5;j++){const t=lerp(a,b,j/5);pts.push(S(u+tw*(j/5-.3),t,lift+R.r(-.3,.4)*rr))}o.push(K.shade(B.solid(K.limb(pts,t=>rr*(t<.12?.55+t*3.7:1)*lerp(1,end,ss(.55,1,t)),seg,rs,(t,q)=>1+.14*sin(q*2+t*13+i))),((c,k)=>(x,y,z)=>c*(.7+.4*B.noise(x*k,y*k*.4,z*k)))(R.r(.78,1.08),5)))}return K.merge(...o)}
// folded leaves, seen from both sides: [{p,d,l,w,c}]
export function leaves(list,R=K.rng(9)){const P=[],C=[];for(const{p,d,l,w=l*.3,c=1}of list){const o=vv(p),D=vv(d).normalize(),X=V(R.r(-1,1),R.r(-1,1),R.r(-1,1)),S=D.clone().cross(X).normalize(),N=S.clone().cross(D).normalize(),at=(a,b,h)=>o.clone().addScaledVector(D,a*l).addScaledVector(S,b*w).addScaledVector(N,h*l);const A=at(0,0,0),M=at(.5,0,-.06),E=at(1,0,-.2),L=at(.42,-1,.06),Q=at(.42,1,.06);const t=(a,b,e,x,y,z)=>{P.push(...a.toArray(),...b.toArray(),...e.toArray(),...a.toArray(),...e.toArray(),...b.toArray());for(const k of[x,y,z,x,z,y])C.push(k*c,k*c,k*c)};t(A,L,M,.6,.95,.75);t(L,E,M,.95,1,.75);t(A,M,Q,.6,.75,.85);t(M,E,Q,.75,1,.85)}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.computeVertexNormals();return g}
// crooked branch: returns wood geometries, fills tips [{p,d}]
export function branch(R,p,d,l,r,n,o,tips,{up=.25,split=2,rs=6,spread=.75}={}){const A=vv(p),D=vv(d).normalize(),M=A.clone().addScaledVector(D,l*.5).add(V(R.r(-.12,.12)*l,R.r(-.04,.14)*l,R.r(-.12,.12)*l)),E=A.clone().addScaledVector(D,l).add(V(0,up*l*.4,0));o.push(rootlet([A,M,E],r,n?r*.55:r*.16,n?6:4,max(3,rs),.1));const N=E.clone().sub(M).normalize();if(!n){tips.push({p:E,d:N});return}for(let i=0;i<split;i++)branch(R,E.clone().addScaledVector(N,-r*.4),N.clone().add(V(R.r(-1,1),R.r(-.35,.75),R.r(-1,1)).multiplyScalar(spread)),l*R.r(.58,.82),r*.6,n-1,o,tips,{up,split,rs:rs-1,spread});tips.push({p:M,d:N.clone().add(V(R.r(-1,1),R.r(-.2,1),R.r(-1,1))).normalize()})}
// cuts rows [a,b) out of a finished closed sweep mesh made with cap:true (nu sides, nv rows): neighbours share one skin, so no joint shows
export function slice(g,nu,nv,a,b){const o=new T.BufferGeometry(),r0=a?a+1:0,r1=b==nv?nv+2:b+1;for(const n of['position','normal','color'])o.setAttribute(n,new T.Float32BufferAttribute(g.attributes[n].array.slice(r0*nu*18,r1*nu*18),3));return o}
// flat locks of hair, both sides, for see-through manes: [{pts,w,c}]
export function locks(list,seg=5,side=[1,0,0]){const g=[];for(const{pts,w,c=1}of list){const cv=new T.CatmullRomCurve3(pts.map(p=>p.isVector3?p:V(...p))),S=V(...side);g.push(K.shade(B.both(K.surf((u,v)=>{const p=cv.getPoint(v),d=cv.getTangent(v),n=S.clone().addScaledVector(d,-S.dot(d)).normalize(),q=(u-.5)*w*(v<.12?.5+v*4:1)*(1-v**1.7*.96);return p.addScaledVector(n,q).add(V(0,abs(u-.5)*-.3*w,0)).toArray()},2,seg)),()=>c))}return K.merge(...g)}
