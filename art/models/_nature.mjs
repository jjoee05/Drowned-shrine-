// Shared growing tools for nature_*.mjs (owner: wilds; the leading _ keeps it out of the build).
// leaves(R,[{p,r:[x,y,z],n}],{size,...}) leaf-card foliage, double sided, soft outward normals · blob() knobbly solid · rock() faceted layered stone
// grow(R,opts) → {trunk,branches,tips} real branching · roots(R,opts) · ribbon() · bark(k) wobble function · face2() double-side a flat geometry
import {T,V,sin,cos,PI,abs,min,max,exp,hypot,sqrt,lerp,cl,ss,merge,limb,put,shade,flat,deform,ball} from '../lib/kit.mjs';
import {mergeVertices} from 'three/addons/utils/BufferGeometryUtils.js';
export const hash=(x,y,z,s=0)=>{const v=sin(x*127.1+y*311.7+z*74.7+s*53.3)*43758.5453;return v-Math.floor(v)};
export const noise=(x,y,z,s=0)=>{const i=Math.floor(x),j=Math.floor(y),k=Math.floor(z),f=x-i,g=y-j,h=z-k,u=f*f*(3-2*f),v=g*g*(3-2*g),w=h*h*(3-2*h),H=(a,b,c)=>hash(i+a,j+b,k+c,s);
 return lerp(lerp(lerp(H(0,0,0),H(1,0,0),u),lerp(H(0,1,0),H(1,1,0),u),v),lerp(lerp(H(0,0,1),H(1,0,1),u),lerp(H(0,1,1),H(1,1,1),u),v),w)*2-1};
const geo=(P,N,C)=>{const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('normal',new T.Float32BufferAttribute(N,3));g.setAttribute('color',new T.Float32BufferAttribute(C,3));return g};
// closed triangle soup collector: tri(a,b,c, na,nb,nc, ca,cb,cc) adds front AND back
export class Cards{constructor(soft){this.soft=soft;this.P=[];this.N=[];this.C=[]}
 tri(a,b,c,n,ca=1,cb=ca,cc=ca){const e=V(0,0,0).crossVectors(b.clone().sub(a),c.clone().sub(a));if(e.dot(n)<0)[b,c,cb,cc]=[c,b,cc,cb];
  for(const p of[a,b,c])this.P.push(p.x,p.y,p.z);{const w=this.soft?.008:.03;e.normalize().multiplyScalar(e.dot(n)<0?w:-w)};for(const p of[a,c,b])this.P.push(p.x+e.x,p.y+e.y,p.z+e.z);for(let i=0;i<3;i++)this.N.push(n.x,n.y,n.z);const m=this.soft?n:n.clone().multiplyScalar(.35).add(V(0,-.5,0)).normalize();for(let i=0;i<3;i++)this.N.push(m.x,m.y,m.z);const b_=this.soft?.88:.72;for(const c of[ca,cb,cc,ca*b_,cc*b_,cb*b_])this.C.push(c,c,c)}
 geo(){return geo(this.P,this.N,this.C)}}
export function blob(R,rx,ry,rz,d=1,k=.18){const g=new T.IcosahedronGeometry(1,d),s=R()*99;const q=deform(g,(x,y,z)=>{const m=1+k*noise(x*1.7+s,y*1.7,z*1.7)+k*.5*noise(x*4+s,y*4,z*4);return[x*rx*m,y*ry*m,z*rz*m]});return q}
// one leaf-spray: a bent kite, length l, width w, at p pointing along dir, facing n
export function leaf(K,p,dir,n,l,w,c0,c1,bend=.25){const s=V(0,0,0).crossVectors(dir,n).normalize().multiplyScalar(w/2),m=p.clone().addScaledVector(dir,l*.45).addScaledVector(n,l*bend*.5),e=p.clone().addScaledVector(dir,l).addScaledVector(n,-l*bend*.4);
 K.tri(p,m.clone().add(s),e,n,c0,(c0+c1)/2,c1);K.tri(p,e,m.clone().sub(s),n,c0,c1,(c0+c1)/2)}
export function leaves(R,list,{size=1.2,wide=.62,core=.66,droop=.15,dark=.5,spread=.55}={}){const K=new Cards(),cores=[];
 let lo=1e9,hi=-1e9;for(const c of list){lo=min(lo,c.p[1]-c.r[1]);hi=max(hi,c.p[1]+c.r[1])}
 for(const c of list){const[x,y,z]=c.p,[a,b,d]=c.r;if(core)cores.push(shade(put(blob(R,a*core,b*core,d*core,1,.3),x,y,z),(X,Y,Z,nx,ny)=>lerp(dark*.75,.86,ss(-.6,1,ny)*.6+.4*ss(lo,hi,Y))));
  for(let i=0;i<c.n;i++){const u=1-2*(i+.5)/c.n,t=i*2.39996+R()*.7,q=sqrt(max(0,1-u*u));const n=V(q*cos(t),u*.95+.06,q*sin(t)).normalize();const rr=R.r(.62,1);const p=V(x+n.x*a*rr,y+n.y*b*rr,z+n.z*d*rr);
   const tan=V(R.r(-1,1),R.r(-1,1),R.r(-1,1));tan.addScaledVector(n,-tan.dot(n)).normalize();const dir=tan.multiplyScalar(1).addScaledVector(n,spread*R.r(.4,1.5)).add(V(0,-droop,0)).normalize();const up=n.clone().multiplyScalar(1).addScaledVector(dir,-n.dot(dir)).normalize();
   const nn=n.clone().multiplyScalar(.75).add(up.multiplyScalar(.35)).normalize();const s=size*R.r(.7,1.25),v=lerp(dark,1,cl(.25+.45*ss(-.8,.9,n.y)+.4*ss(lo,hi,p.y)))*R.r(.86,1.06);leaf(K,p,dir,nn,s,s*wide,v*.72,min(1,v),.3)}}
 return merge(K.geo(),...cores)}
export const bark=(k,amp=.1,lobes=6)=>(t,q)=>1+amp*(.6*sin(q*lobes+k+sin(t*9+k)*1.2)+.4*sin(q*(lobes*2+1)-k*2+t*7));
// skeleton + limbs. returns trunk, branches geometry and leaf tips [{p:Vector3,d:Vector3,l}]
export function grow(R,o){const{h=24,r=1.4,lean=.08,sway=.06,n=7,from=.42,to=.95,len=.42,up=.55,sub=3,sub2=0,rs=9,seg=12,bs=6,flare=.9,flareH=2,taper=.75,amp=.09,lobes=6,droop=0,top=.12,yaw0=R()*6}=o;
 const pts=[];const la=R()*6.28;let sx=0,sz=0;for(let i=0;i<=5;i++){const t=i/5;pts.push([sx+cos(la)*lean*h*t*t,h*t-.6*(i==0),sz+sin(la)*lean*h*t*t]);sx+=R.r(-1,1)*sway*h*.35;sz+=R.r(-1,1)*sway*h*.35}
 const rad=t=>r*(lerp(1,top,t**taper)+flare*exp(-t*h/flareH));const wk=bark(R()*9,amp,lobes);const trunk=limb(pts,rad,seg,rs,(t,q)=>wk(t,q)*(1+.28*exp(-t*h/flareH)*sin(q*5+la)));
 const c=new T.CatmullRomCurve3(pts.map(p=>V(...p)));const bits=[],tips=[];
 const twig=(p,d,l,rr,depth)=>{const e=[p];const side=V(R.r(-1,1),R.r(-.2,.6),R.r(-1,1)).multiplyScalar(.28);let q=p.clone(),dd=d.clone();for(let i=1;i<=3;i++){dd.add(side.clone().multiplyScalar(R.r(-1,1))).add(V(0,depth?up*.12-droop*.5:up*.22-droop*.3,0)).normalize();q=q.clone().addScaledVector(dd,l/3);e.push(q)}
  bits.push(limb(e,t=>rr*lerp(1,.18,t**.8),depth?3:5,depth?max(4,bs-1):bs,bark(R()*9,amp,3)));
  const m=depth==0?sub:depth==1?sub2:0;for(let i=0;i<m;i++){const t=lerp(.45,.95,(i+R()*.6)/max(1,m));const cv=new T.CatmullRomCurve3(e),pp=cv.getPoint(t),tt=cv.getTangent(t);const nd=tt.clone().add(V(R.r(-1,1),R.r(-.35,.7),R.r(-1,1)).multiplyScalar(.95)).normalize();twig(pp,nd,l*R.r(.45,.65),rr*lerp(1,.18,t**.8)*.72,depth+1)}
  tips.push({p:q,d:dd.clone(),l,depth})};
 for(let i=0;i<n;i++){const t=lerp(from,to,(i+R()*.5)/n),p=c.getPoint(t),a=yaw0+i*2.4+R.r(-.35,.35);const u=up*lerp(.6,1.35,t);const d=V(cos(a),u,sin(a)).normalize();twig(p,d,h*len*lerp(1.05,.5,(t-from)/(1-from+.01))*R.r(.82,1.15),rad(t)*.62,0)}
 tips.push({p:c.getPoint(1),d:V(0,1,0),l:h*.12,depth:0});return{trunk,branches:bits.length?merge(bits):null,tips,curve:c,rad}}
// toes of root running out over the ground from the foot
export function toes(R,{n=6,r=1.4,len=4,rr=.5,rise=1.6,rs=6,seg=6,dip=.5}){const g=[];const a0=R()*6;for(let i=0;i<n;i++){const a=a0+i/n*2*PI+R.r(-.25,.25),l=len*R.r(.7,1.25),b=a+R.r(-.5,.5);g.push(limb([[cos(a)*r*.55,rise,sin(a)*r*.55],[cos(a)*r*1.15,rise*.55,sin(a)*r*1.15],[cos(a)*(r+l*.4),.28,sin(a)*(r+l*.4)],[cos(b)*(r+l*.75),.1,sin(b)*(r+l*.75)],[cos(b)*(r+l),-dip,sin(b)*(r+l)]],t=>rr*lerp(1.15,.25,t),seg,rs,bark(i,.12,3)))}return merge(g)}
// faceted, layered stone: cuts by random planes, horizontal strata
export function rock(R,rx,ry,rz,{d=2,cuts=9,strata=0,rough=.1,sink=.25,keep=.62}={}){const planes=[];for(let i=0;i<cuts;i++){const n=V(R.r(-1,1),R.r(-.5,1),R.r(-1,1)).normalize();planes.push([n,R.r(keep,.95)])}const s=R()*99;
 let g=new T.IcosahedronGeometry(1,d);g=deform(g,(x,y,z)=>{const p=V(x,y,z);for(const[n,k]of planes){const o=p.dot(n)-k;if(o>0)p.addScaledVector(n,-o)}let m=1+rough*noise(p.x*2.2+s,p.y*2.2,p.z*2.2);if(strata)m*=1+.09*sin(p.y*strata+noise(p.x*2+s,0,p.z*2)*1.5);return[p.x*rx*m,(p.y+1-sink)*ry*m,p.z*rz*m]});
 return shade(flat(g),(x,y,z,nx,ny)=>lerp(.62,1,ss(-.1,ry*.6,y))*(.9+.1*ny))}
// highest point of geometry g above (x,z)
export function topOf(g,x,z){const q=g.index?g.toNonIndexed():g,p=q.attributes.position;let y=-1e9;for(let i=0;i<p.count;i+=3){const ax=p.getX(i),az=p.getZ(i),bx=p.getX(i+1),bz=p.getZ(i+1),cx=p.getX(i+2),cz=p.getZ(i+2),d=(bz-cz)*(ax-cx)+(cx-bx)*(az-cz);if(abs(d)<1e-9)continue;const u=((bz-cz)*(x-cx)+(cx-bx)*(z-cz))/d,v=((cz-az)*(x-cx)+(ax-cx)*(z-cz))/d,w=1-u-v;if(u>=0&&v>=0&&w>=0)y=max(y,u*p.getY(i)+v*p.getY(i+1)+w*p.getY(i+2))}return y}
export const tint=(g,f)=>shade(g,()=>f);
