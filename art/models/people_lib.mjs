// Shared sculpting tools for every person (owner: people). Exports helpers; as a model file it builds nothing.
// Head space: origin = middle of the skull, front = -Z, +X = the character's right. Everything is single-sided in Roblox, so
// open cloth is made with cloth(): an outer skin plus a darker lining that meet at the edges.
import {T,sin,cos,PI,abs,min,max,exp,floor,hypot,sqrt,lerp,cl,ss,V,rng,curve,merge,put,ball,strands,mirror,shade} from '../lib/kit.mjs';
export default ()=>[];
export const g3=(x,y,z,a,b,c,r)=>exp(-((x-a)**2+(y-b)**2+(z-c)**2)/(r*r)),g2=(x,y,a,b,r,q=r)=>exp(-(((x-a)/r)**2)-((y-b)/q)**2);
const X3=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],nrm=a=>{const l=hypot(...a)||1;return[a[0]/l,a[1]/l,a[2]/l]};
// sculpted grid: normals come from the function itself (finer than the mesh), so few triangles still shade like many.
// fn(u,v)->[x,y,z]; outward = du x dv (flip to turn round). ao(u,v,p)->0..1, uw/vw warp the sampling 0..1->0..1
export function S(fn,nu,nv,o={}){const P=[],N=[],C=[],I=[],uw=o.uw||(x=>x),vw=o.vw||(x=>x),e=o.eps||.35,c=o.closed;
 const at=(u,v)=>fn(c?((u%1)+1)%1:cl(u),cl(v));
 for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){const u=uw(i/nu),v=vw(j/nv),p=fn(u,v),du=e/nu,dv=e/nv;let t1=sub(at(u+du,v),at(u-du,v));const t2=sub(at(u,v+dv),at(u,v-dv));if(hypot(...t1)<1e-5){const w=v<.5?v+dv:v-dv;t1=sub(at(u+du,w),at(u-du,w))}
  const n=nrm(X3(t1,t2));P.push(...p);N.push(...n);const s=o.ao?cl(o.ao(u,v,p,n)):1;C.push(s,s,s)}
 // which way is out? along o.out, away from o.from, or away from the middle of the sheet
 let f=o.flip===undefined?0:o.flip?-1:1;if(!f){const m=o.from||[0,1,2].map(k=>P.reduce((a,x,i)=>i%3==k?a+x:a,0)*3/P.length);let w=0;for(let i=0;i<P.length;i+=3)w+=o.out?N[i]*o.out[0]+N[i+1]*o.out[1]+N[i+2]*o.out[2]:N[i]*(P[i]-m[0])+N[i+1]*(P[i+1]-m[1])+N[i+2]*(P[i+2]-m[2]);f=(w<0?-1:1)*(o.inv?-1:1)}
 if(f<0)for(let i=0;i<N.length;i++)N[i]*=-1;
 for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i,b=a+1,d=a+nu+1,g=d+1;for(const t of[[a,b,d],[b,g,d]]){const q=t.map(k=>[P[k*3],P[k*3+1],P[k*3+2]]);if(hypot(...X3(sub(q[1],q[0]),sub(q[2],q[0])))<1e-7)continue;f>0?I.push(...t):I.push(t[0],t[2],t[1])}}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('normal',new T.Float32BufferAttribute(N,3));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.setIndex(I);g.f=f;return g}
// two-sided cloth. t = thickness, lining resolution = nu/ku x nv/kv, eu/ev: which edges are open (thickness closes there)
export function cloth(fn,nu,nv,o={}){const t=o.t??.03,e=.02,outer=S(fn,nu,nv,o),f=outer.f;const inn=(u,v)=>{const a=(o.closed?1:min(1,min(u,1-u)*(o.k||8)))*min(1,min(v+(o.topOpen===false?1:0),1-v)*(o.k||8)),p=fn(u,v),c=o.closed?x=>((x%1)+1)%1:cl,n=nrm(X3(sub(fn(c(u+e),v),fn(c(u-e),v)),sub(fn(u,cl(v+e)),fn(u,cl(v-e)))));return[p[0]-n[0]*t*a*f,p[1]-n[1]*t*a*f,p[2]-n[2]*t*a*f]};
 return merge(outer,S(inn,max(3,Math.round(nu/(o.ku||2))),max(2,Math.round(nv/(o.kv||2))),{closed:o.closed,flip:f>0,uw:o.uw,vw:o.vw,ao:()=>o.lin??.5}))}
// closed ring round the body: r(q,t)->[rx,rz], y(q,t). q=0 is the front
export const ring=(fn)=>(u,t)=>{const q=u*2*PI-PI,[rx,rz,y,dx=0,dz=0]=fn(q,t);return[-sin(q)*rx+dx,y,-cos(q)*rz+dz]};
// tube along points with radius fn(t,q)
export function pipe(pts,rad,seg,rs,o={}){const c=new T.CatmullRomCurve3(pts.map(p=>p.isVector3?p:V(...p))),n=64,fr=c.computeFrenetFrames(n,false),pt=[];for(let i=0;i<=n;i++)pt.push(c.getPointAt(i/n));
 const L=(A,t)=>{const x=cl(t)*n,i=min(n-1,floor(x)),f=x-i,a=A[i],b=A[i+1];return[lerp(a.x,b.x,f),lerp(a.y,b.y,f),lerp(a.z,b.z,f)]};
 return S((u,t)=>{const q=u*2*PI,p=L(pt,t),a=L(fr.normals,t),b=L(fr.binormals,t),r=max(1e-4,typeof rad=='function'?rad(t,q):rad),w=o.flat||1;return[p[0]+(a[0]*cos(q)*w+b[0]*sin(q))*r,p[1]+(a[1]*cos(q)*w+b[1]*sin(q))*r,p[2]+(a[2]*cos(q)*w+b[2]*sin(q))*r]},rs,seg,{closed:true,...o})}
// three ropes plaited along pts: rad = half width of the plait, th = rope thickness, turns = crossings
export function plait(pts,rad,th,turns){const c=new T.CatmullRomCurve3(pts.map(p=>V(...p))),g=[];for(let k=0;k<3;k++){const f=k/3*2*PI,l=[];for(let i=0;i<=20;i++){const t=i/20,p=c.getPoint(t),w=t*turns*2*PI+f,z=1-.3*t;l.push([p.x+sin(w)*rad*z,p.y,p.z-sin(2*w)*rad*.55*z])}g.push(pipe(l,t=>th*(1-.3*t)*(t<.03||t>.98?.3:1),24,6,{ao:(u,v)=>.68+.32*abs(sin(v*turns*2*PI+f))}))}return merge(g)}
// thick sculpted lock of hair: pts, w = half width, th = half thickness, out = direction the flat face points
export function lock(pts,w,th,out,seg=5,o={}){const c=new T.CatmullRomCurve3(pts.map(p=>V(...p))),O=V(...out).normalize();const sh=o.sh||(t=>(t<.18?.55+t*2.5:1)*(1-t**2.6*.97));
 return S((u,t)=>{const p=c.getPoint(t),d=c.getTangent(t),s=V(0,0,0).crossVectors(d,O).normalize(),n=V(0,0,0).crossVectors(s,d),q=u*2*PI,k=sh(t),a=cos(q)*w*k,b=sin(q)*th*k*(1+.25*cos(q*2));return[p.x+s.x*a+n.x*b,p.y+s.y*a+n.y*b,p.z+s.z*a+n.z*b]},o.s2||5,seg,{closed:true,ao:(u,t)=>lerp(o.root??.55,1,ss(0,.6,t))*(o.c||1)*(sin(u*2*PI)<-.2?.6:1)})}
// ---------- heads ----------
const E0={x:.152,y:.05,z:-.345,r:.09};
export const eyeAt=(H)=>({...E0,...(H.eye||{})});
// H: w,h,d half sizes; jaw 0..1 narrowing, sq square jaw, chin, cheek, brow, bags, lines, temple, recess
export function head(H0={}){const H={w:.4,h:.53,d:.445,jaw:.22,sq:0,chin:.06,cheek:.09,brow:.11,bags:.028,lines:.012,sock:.17,gaunt:0,mouthY:-.44,mouthW:.25,...H0};
 // unit direction (front +z here) -> point in head space (front -Z); part: 'head' has the mouth hollow, 'jaw' does not
 // jaw domain shared by skull and jaw: 0 on the rim (both skins flush) .. 1 well inside
 const JA=.8,jw=y=>lerp(JA,.5,ss(-.6,-.95,y)),jt=x=>H.mouthY-.018+.055*(abs(x)/H.mouthW)**2*ss(JA,H.mouthW,abs(x))+.03*ss(H.mouthW,JA,abs(x)),inJ=(x,y)=>min(ss(0,.2,jw(y)-abs(x)),ss(0,.16,y+.95),max(ss(0,.13,jt(x)-y),ss(H.mouthW*1.25,H.mouthW*.8,abs(x))*ss(.01,-.02,y-jt(x))));
 const P=(x,y,z,off=0,part='head')=>{const ax=abs(x),sg=x<0?-1:1,fr=ss(0,.6,z),y0=y,x0=x,z0=z;let d=0;
  d-=H.sock*g3(ax,y,z,.37,.1,.92,.21);d+=H.brow*(g3(ax,y,z,.32,.37,.88,.17)+.5*g3(ax,y,z,.12,.35,.94,.15));d+=H.cheek*1.25*g3(ax,y,z,.5,-.17,.84,.22);d-=.012*fr*g2(x,y,0,-.335,.035,.06);d+=.012*fr*g2(ax,y,.05,-.335,.025,.06);
  d+=H.bags*g3(ax,y,z,.36,-.08,.92,.1);d+=fr*H.lines*sin(y*58)*ss(.42,.54,y)*ss(.95,.72,y)*ss(.6,.2,ax);
  d-=H.gaunt*g3(ax,y,z,.62,-.42,.66,.22);d-=.05*g3(ax,y,z,.86,.3,.42,.25);d+=(H.fore??.07)*g3(x,y,z,0,.62,.78,.42);// temple
  d-=.05*fr*g2(ax,y,.29+(-.2-y)*.42,-.34,.045,.15);// nose-mouth crease
  const hol=g2(x,y,0,H.mouthY-.03,H.mouthW*.85,.042)*fr;d-=part=='head'?.17*ss(.25,.8,hol):0;
  d+=.045*g2(x,y,0,H.mouthY,H.mouthW*1.25,.15)*fr;// muzzle
  d+=H.chin*g3(x,y,z,0,-.86,.5,.3)-.03*g2(x,y,0,-.62,.2,.05)*fr;
  const j=ss(-.12,-1,y),sq=H.sq*g3(ax,y,z,.66,-.56,.42,.36);x*=1-H.jaw*j+sq*.32;z*=1-.05*j;y-=sq*.03;
  if(z<0){z*=1+.1*ss(-.4,.5,y0);}
  const under=part=='head'&&z0>.05?-.07*ss(.4,1,inJ(x0,y0)):0;
  const k=1+d+under;return[x*H.w*k+off*x,y*H.h*(1+d*.25)+off*y,-(z*H.d*k+off*z)]};
 const dir=(a,p)=>[cos(p)*sin(a),sin(p),cos(p)*cos(a)];
 const xy=(x,y)=>[x,y,sqrt(max(1e-4,1-x*x-y*y))];
 const ao=(x,y,z,part)=>{const ax=abs(x),hol=g2(x,y,0,H.mouthY-.03,H.mouthW*.85,.042)*ss(0,.6,z);let s=1-.42*g3(ax,y,z,.36,.13,.92,.17)-.16*g3(ax,y,z,.2,.0,.97,.14)-(part=='jaw'?0:.9*ss(.3,.75,hol));s*=1-.2*ss(-.6,-.98,y)*ss(-.4,.4,z)-.12*g2(x,y,0,-.62,.16,.04)*ss(0,.6,z)-.24*g2(ax,y,.29+(-.2-y)*.42,-.36,.035,.14)*ss(0,.6,z);s-=.05*g3(ax,y,z,.34,-.06,.93,.13)+.05*g3(ax,y,z,.62,-.5,.6,.2)+.022*sin(x*9+y*7)*sin(y*11-x*4);return s-4.4*H.lines*ss(0,.6,z)*max(0,-sin(y*58))*ss(.42,.54,y)*ss(.95,.72,y)*ss(.6,.2,ax)};
 return{H,P,dir,xy,ao,inJ,jt,jw,at:(x,y,off=0,part)=>P(...xy(x,y),off,part)}}
const lid=(e,sx,top,r,tilt,nu,nv)=>{const c=cos(tilt),s=sin(tilt);return S((u,v)=>{const q=u*2*PI,a=v*(PI/2+.06),x=sin(a)*sin(q)*r,z=sin(a)*cos(q)*r,y=cos(a)*r*(top?1:-1);return[sx*e.x+x,e.y+y*c-z*s,e.z+y*s+z*c]},nu,nv,{closed:true,ao:(u,v)=>v>.95?(top?.2:.55):1-.3*g2(v,0,.62,0,.09,1)*(top?1:0)-.1*ss(.6,.93,v)})};
// skull + ears + neck + lower lids
export function skull(M,o={}){const {H,P,dir}=M,e=eyeAt(H),nu=o.nu||34,nv=o.nv||26;const warp=u=>{const s=u*2-1;return .5+.5*Math.sign(s)*(.5*abs(s)+.5*abs(s)**2.1)};
 const f=(u,v)=>{const a=(u*2-1)*PI,p=(v-.5)*PI;return P(...dir(-a,p))};
 const ao=(u,v)=>M.ao(...dir((u*2-1)*PI,(v-.5)*PI));
 const g=[S(f,nu,nv,{closed:true,uw:warp,ao})];
 for(const s of[-1,1]){const k=o.ear||1;/* ear: a cupped shell with a rolled rim and a lobe */
  const ea=(u,v)=>{const a=u*2*PI,cx=cos(a)*v,cy=sin(a)*v,rim=exp(-(((v-.86)/.12)**2)),anti=exp(-(((v-.52)/.12)**2))*ss(-.75,-.1,-cx)*ss(-1,-.2,cy+.3);return[rim,anti,g2(cx,cy,.16,-.12,.3)]};let q=S((u,v)=>{const a=u*2*PI,[rim,anti,hole]=ea(u,v),lobe=g2(cos(a),sin(a),.25,-1,.7,.5);const x=.03*v+.052*rim*(1-.6*lobe)+.026*anti-.05*hole-.045*ss(.93,1,v)+.02*lobe*v;return[x*k,sin(a)*v*.17*(1+.16*sin(a)-.06*lobe)*k,-(cos(a)*v*(cos(a)>0?.085:.115)+.012*sin(a))*k]},18,8,{closed:true,out:[1,0,0],ao:(u,v)=>{const[rim,anti,hole]=ea(u,v);return .74+.26*rim+.2*anti-.62*hole}});q=merge(q,put(ball(.045,.13*k,.085*k,8,5),-.015,0,.012));q=put(q,(H.w*.985+(o.earOut||0)),-.02+(o.earY||0),.03,-.12,.5,-.12);g.push(s>0?q:mirror(q));g.push(lid(e,s,false,e.r*1.1,o.lowTilt??-.46,18,3))}
 if(o.neck!==0){const r=o.neck||.175;g.push(S((u,v)=>{const q=u*2*PI-PI;const a=g2(sin(q),cos(q),0,1,.4)*.03*g2(v,0,.62,0,.2,1);const rr=r*(1+.22*(1-v)**2);return[-sin(q)*rr*1.05,lerp(-H.h*.78-.42*(o.neckLen||1),-H.h*.55,v),-cos(q)*(rr+a)+.055+(o.neckZ||0)]},16,4,{closed:true,ao:(u,v)=>lerp(.9,.55,ss(.4,.95,v))}))}
 return merge(g)}
// lower face that drops when talking (Jaw bone)
export function jaw(M,o={}){const {H,at,inJ,jt,jw}=M,W=H.mouthW;const xy=(u,v)=>{const X=(u-.5)*2,y=lerp(jt(X*.8),-.95,v),x=X*jw(y);return[x,max(y,-sqrt(max(0,.985-x*x)))]};return S((u,v)=>{const[x,y]=xy(u,v),mo=ss(W*1.3,W*.85,abs(x)),e=inJ(x,y);return at(x,y,lerp(.002,.009,e)-.06*mo*ss(.07,0,v),'jaw')},24,13,{out:[0,-.2,-1],vw:v=>v**1.35,ao:(u,v)=>{const[x,y]=xy(u,v),mo=ss(W*1.4,W*.8,abs(x));return M.ao(x,y,sqrt(max(0,1-x*x-y*y)),'jaw')*(1-.4*mo*ss(.05,0,v))}})}
// the lower lip rides on the jaw
export function lipLow(M,o={}){const {H,at,jt}=M,w=H.mouthW*(o.w||1.02),th=o.th||.025;return S((u,v)=>{const q=u*2*PI,t=v*2-1,x=t*w,k=sqrt(max(0,1-abs(t)**2.6))*(.75+.25*cos(t*2)),y=jt(x)-.028+.02*t*t+sin(q)*th*k;return at(x,y,.004+max(-.03,cos(q)*.034*k),'jaw')},10,14,{closed:true,ao:(u,v)=>.86+.14*cos((v*2-1)*26)*ss(.9,.3,abs(v*2-1))-.35*max(0,sin(u*2*PI))**2-.2*ss(.7,1,abs(v*2-1))})}
// half an upper lip, s=+1 right. Slot lips
export function lip(M,s,o={}){const {H,at}=M,w=H.mouthW*(o.w||1.14),th=o.th||.019;const g=S((u,v)=>{const q=u*2*PI,t=v,x=t*w,k=sqrt(max(0,1-t**2.6))*(.72+.3*g2(t,0,.24,0,.22,1)-.16*exp(-((t/.09)**2))),y=H.mouthY+.012+(o.curve??.062)*t*t+sin(q)*th*k*1.1;return at(x,y,.008+max(-.03,cos(q)*.03*k))},10,9,{closed:true,ao:(u,v)=>1-.45*max(0,-sin(u*2*PI))**1.5-.25*ss(.75,1,v)});return s>0?g:mirror(g)}
// nose + rosy cheeks. pr = profile from bridge to lip: [height on face y, how far it sticks out, half width]
export const NOSES={bulb:[[.31,0,.06],[.17,.09,.07],[.03,.2,.1],[-.06,.36,.15],[-.15,.42,.17],[-.225,.36,.155],[-.262,.18,.13],[-.27,0,.12]],
 hook:[[.33,0,.06],[.21,.12,.075],[.1,.27,.095],[-.04,.36,.11],[-.18,.42,.12],[-.29,.37,.105],[-.275,.18,.125],[-.262,0,.11]],
 button:[[.24,0,.06],[.08,.05,.065],[-.03,.12,.085],[-.1,.23,.11],[-.165,.25,.12],[-.21,.17,.11],[-.225,.07,.1],[-.23,0,.09]],
 snub:[[.26,0,.055],[.12,.06,.06],[0,.15,.075],[-.07,.3,.1],[-.13,.33,.115],[-.2,.24,.12],[-.235,.1,.11],[-.24,0,.1]],
 long:[[.33,0,.055],[.16,.13,.06],[0,.28,.07],[-.13,.46,.085],[-.22,.52,.095],[-.27,.44,.095],[-.27,.2,.1],[-.27,0,.09]],
 broad:[[.28,0,.08],[.14,.08,.09],[0,.17,.12],[-.09,.28,.17],[-.17,.31,.2],[-.23,.24,.19],[-.25,.1,.16],[-.255,0,.14]]};
export function nose(M,o={}){const {H,at}=M,n={kind:'bulb',wing:.22,bend:0,cheek:1,k:1,...o},pr=new T.CatmullRomCurve3((n.pr||NOSES[n.kind]).map(p=>V(p[0],p[1]*n.k,p[2]*(n.kw||1))),false,'centripetal');
 const f=(u,v)=>{const c=pr.getPoint(v),t=(u-.2)/.6,out=t<0?-t/.33:t>1?(t-1)/.33:0,th=(cl(t)-.5)*PI,a=abs(th),wg=n.wing*(1.1*g2(v,a,.76,1.12,.085,.42)-.55*g2(v,a,.6,1.1,.05,.35)),x=sin(th)*c.z*(1+wg)+(th<0?-1:1)*out*.12,h=max(0,c.y)*ss(-.02,.24,v)*cos(th)**lerp(1.7,.9,ss(.2,.65,v))*(1-.42*g2(v,a,.875,.68,.045,.26))+.05*n.wing*4*g2(v,a,.77,1.2,.08,.3)*ss(1,.7,out);
  const p=at(x,c.x,.0025);return[p[0]+n.bend*h*(.35+v),p[1],p[2]-h*H.d]};
 const g=[S(f,18,20,{out:[0,0,-1],eps:.3,ao:(u,v)=>{const t=(u-.2)/.6,a=abs((cl(t)-.5)*PI),c=pr.getPoint(v),out=t<0?-t/.33:t>1?(t-1)/.33:0,X=min(.8,sin(a)*c.z+out*.12),lap=M.ao(X,c.x,sqrt(max(0,1-X*X-c.x*c.x)),'head');return lerp(1,lap,max(ss(.25,.9,out),ss(.35,.05,v),ss(.9,1,v)))-.8*g2(v,a,.885,.7,.035,.22)-.3*g2(v,a,.8,1.5,.1,.16)-.28*ss(.86,.93,v)*ss(1.4,.9,a)}})];
 return merge(g)}
export function eyeball(M,s,o={}){const e=eyeAt(M.H),r=e.r;const g=S((u,v)=>{const q=u*2*PI,a=v*2.2;return[s*e.x+sin(a)*cos(q)*r,e.y+sin(a)*sin(q)*r,e.z-cos(a)*r]},14,7,{closed:true,ao:(u,v)=>1-.18*max(0,sin(u*2*PI))*ss(.05,.4,v)-.25*ss(.3,.5,v)});
 const hl=S((u,v)=>{const q=u*2*PI,a=v*.15,x=sin(a)*cos(q)-.2,y=sin(a)*sin(q)+.24,z=sqrt(1-x*x-y*y),k=r*lerp(1.075,1.03,v);return[s*e.x+x*k,e.y+y*k,e.z-z*k]},6,1,{closed:true,out:[0,0,-1]});return merge(g,hl)}
export function iris(M,s,o={}){const e=eyeAt(M.H),r=e.r*1.02,A=o.a||.52,pu=o.pupil||.4;return S((u,v)=>{const q=u*2*PI,a=v*A;return[s*e.x+sin(a)*cos(q)*r,e.y+sin(a)*sin(q)*r,e.z-cos(a)*r*(1+.04*(1-v))]},16,6,{closed:true,out:[0,0,-1],vw:v=>[0,pu*.96,pu*1.06,.6,.8,.92,1][Math.round(v*6)],ao:(u,v)=>v<pu?.02:v>.9?.3:lerp(.62,1,ss(pu,.85,v))*(.82+.18*sin(u*2*PI*10))*(1+.0*sin(u))*lerp(1,.6,max(0,sin(u*2*PI)))})}
export const lidUp=(M,s,o={})=>lid(eyeAt(M.H),s,true,eyeAt(M.H).r*1.13,o.tilt??.5,20,6);
export const eyeJoint=(M,c,s,k=1)=>{const e=eyeAt(M.H);return[c[0]+s*e.x*k,c[1]+e.y*k,c[2]+e.z*k]};
// eyebrow: a sculpted tuft with strands combed along it. x0..x1 span, arch, tilt (+ = worried), r thickness, shag
export function brow(M,s,o={},seed=3){const R=rng(seed),{at}=M,b={x0:.15,x1:.64,y:.36,arch:.075,tilt:0,r:.034,n:9,shag:.25,...o},g=[],pos=t=>[lerp(b.x0,b.x1,t),b.y+b.arch*sin(cl(t*.85+.08)*PI)-b.tilt*t],th=t=>b.r*sqrt(sin(cl(t*.9+.08)*PI));
 const core=[];for(let i=0;i<=6;i++){const p=pos(i/6);core.push(at(p[0],p[1],.012))}g.push(pipe(core,t=>th(t)*1.05*(t<.04||t>.98?.05:1),9,7,{ao:(u,v)=>.6}));
 const N=b.n+9;for(let i=0;i<N;i++){const t=i/N*.84-.02,lane=((i*2)%3-1),l=lerp(.5,.34,t),q=(d,off,k)=>{const p=pos(min(1.08,t+d*l)),w=th(cl(t+d*l));return at(p[0],p[1]+lane*w*.75*(1-.25*d)+b.shag*.05*k*k*(lane+.6)+.01*k,off)};g.push(lock([q(0,.012,0),q(.4,.02+b.r*1.05,.4),q(.75,.02+b.r*.95,.75),q(1.05,.012+b.shag*.05,1)],b.r*R.r(.24,.36),b.r*.34,[.15,.1,-1],4,{c:R.r(.84,1),root:.75,s2:4}))}
 const m=merge(g);return s>0?m:mirror(m)}
// scalp cap that follows the skull above a hairline. line(a)->latitude, off thickness, groove n
export function cap(M,line,o={}){const {P,dir}=M;return S((u,v)=>{const a=(u*2-1)*PI,p=lerp(line(abs(a)),PI/2,v),r=o.groove??.012;return P(...dir(-a,p),lerp(-.02,(o.off||.05)*(1+(o.bump?o.bump(a,p):0)),ss(0,.14,v))+r*sin(a*(o.n||16)+sin(p*5)*1.4)*ss(0,.2,v)*ss(1,.75,v))},o.nu||26,o.nv||7,{closed:true,ao:(u,v)=>.74+.26*sin((u*2-1)*PI*(o.n||16)+sin(lerp(line(abs((u*2-1)*PI)),PI/2,v)*5)*1.4)*ss(1,.7,v)-.25*ss(.2,0,v)})}
// ---------- hands ---------- right hand hanging: fingers -Y, palm faces -X, thumb forward (-Z). origin = wrist
const fsweep=(b,ln,r0,crl,splay,zdir,seg,o={})=>{const pts=[[b[0]+.01,b[1]+.07,b[2]*.93],b];let p=b.slice(),t=o.t0||0;crl.forEach((c,k)=>{const l=ln*(1-k*.17);for(let j=0;j<2;j++){t+=c/2;p=[p[0]-sin(t)*l/2,p[1]-cos(t)*cos(splay)*l/2,p[2]+(sin(splay)*cos(t)+(o.fz||0))*l/2];pts.push(p)}});const kn=v=>.13*exp(-(((v-.52)/.055)**2))+.11*exp(-(((v-.76)/.045)**2))-.05*exp(-(((v-.64)/.06)**2));
 const tip=pts[pts.length-1],pre=pts[pts.length-2],d=nrm(sub(tip,pre)),up=nrm(sub([1,0,0],d.map(x=>x*d[0]))),sd=X3(d,up),nail=S((u,v)=>{const a=(u-.5)*2,k=r0*.78,R=sqrt(max(0,1-(a*.72)**2));return[0,1,2].map(i=>tip[i]+d[i]*(lerp(-.075,.012,v)*(r0/.041)-.012*a*a*v)+sd[i]*a*k*.72+up[i]*(k*R*(1.13-.16*v*v)-.01*(v<.1?1:0)))},4,2,{out:up,ao:(u,v)=>v<.2?.72:1});
 return merge(pipe(pts,t=>r0*(1-.2*t)*(1+kn(t)*(o.knob||1))*(t>.86?sqrt(max(0,1-((t-.86)/.142)**2)):1),seg,o.rs||8,{ao:v=>1}),nail)};
export const HAND={palm:(o={})=>{const k=o.k||1,g=[];g.push(S((u,v)=>{const q=u*2*PI,c=cos(q),z=sin(q),w=curve([[0,.088],[.22,.098],[.5,.142],[.8,.152],[1,.132]])(v),t=curve([[0,.074],[.3,.078],[.8,.062],[1,.044]])(v);const kn=c>0?.02*exp(-(((v-.88)/.09)**2))*abs(cos((z+.02)*PI*2))**1.5+.009*ss(.25,.5,v)*ss(.9,.7,v)*abs(cos((z+.02)*PI*2))**3:0,pad=c<0?.03*g2(v,z,.42,-.62,.26,.42)+.02*g2(v,z,.5,.65,.3,.4)-.012*g2(v,z,.6,0,.2,.3):0;return[c*(t+pad)+(c>0?kn:0),.07-v*.375,z*w*(v>.97?.94:1)]},20,11,{closed:true,ao:(u,v)=>{const c=cos(u*2*PI),z=sin(u*2*PI);return(c<-.3?.86:1)-.16*ss(.8,1,v)*(1-abs(cos((z+.02)*PI*2)))-.1*exp(-(((v-.12)/.03)**2))}}));
  g.push(fsweep([-.04,-.115,-.098],.14,.05,[.3,.4,.3],-.66,0,9,{t0:.4,knob:.75,rs:8}));let m=merge(g);return k==1?m:put(m,0,0,0,0,0,0,k)},
 fingers:(o={})=>{const g=[],k=o.k||1,L=o.len||1,n=o.count||4;for(let f=0;f<n;f++){const ln=[.125,.142,.132,.105,.12,.1][f]*L,r=[.041,.043,.041,.036,.036,.034][f]*(o.thin||1),c=o.curl||[.28,.42,.3];g.push(fsweep([-.005,-.285+abs(f-1.3)*.012,-.102+f*.068*(4/n)*(n>4?1.12:1)],ln,r,c.map(x=>x*(1+f*.12)),(f-1.4)*.06,0,o.seg||10,{rs:o.rs||8,knob:o.knob||1}))}const m=merge(g);return k==1?m:put(m,0,0,0,0,0,0,k)}};
// right arm parts hang straight down from the shoulder; origin = joint
export const sleeve=(len,r,o={})=>S((u,v)=>{const q=u*2*PI-PI,t=v,R=r(t)*(1+(o.fold??.05)*(sin(t*(o.nf||17)+cos(q)*2+(o.ph||0))+.5*sin(q*4+t*7))*ss(0,.15,t)),tt=o.dome??.12,top=t<tt?sqrt(max(0,1-((tt-t)/tt)**2)):1;return[-sin(q)*R*top*(o.sx||1),lerp(o.up||.12,-len,t),-cos(q)*R*top]},o.nu||12,o.nv||9,{closed:true,ao:(u,v)=>{const q=u*2*PI-PI;return .82+.18*sin(v*(o.nf||17)+cos(q)*2+(o.ph||0)+.6)-(o.end||0)*ss(.85,1,v)}});
// open bell end of a sleeve with a lining. y0..y1 below joint, r0->r1, drop = how far the back hangs
export const bell=(y0,y1,r0,r1,o={})=>cloth((u,v)=>{const q=u*2*PI-PI,b=ss(-.2,1,-cos(q)),r=lerp(r0,r1,v**1.3)*(1+.05*sin(q*5+1)*v);return[-sin(q)*r*.92,lerp(y0,y1,v)-(o.drop??.14)*b*v*v,-cos(q)*r+(o.back??.05)*v*v]},o.nu||16,o.nv||5,{closed:true,t:.035,topOpen:false,lin:.42,ku:1.6,kv:1.7});
// boot, right foot, sole on y=0, ankle joint x,z = 0,0
export function boot(o={}){const b={l:.58,w:.17,h:.95,r:.17,toe:.13,cuff:.03,...o},g=[];
 g.push(S((u,v)=>{const q=u*2*PI,rd=v>.8?sqrt(max(0,1-((v-.8)/.2)**2)):v<.1?sqrt(max(0,1-((.1-v)/.1)**2)):1,z=lerp(.22,-b.l,v),W=curve([[0,.72],[.12,.78],[.4,.74],[.72,1],[1,.9]])(v)*b.w*rd,H=curve([[0,.3],[.12,.3],[.38,.32],[.62,.21],[.84,.2+b.toe*.45],[1,.16]])(v)*(.25+.75*rd);const c=cos(q),s=sin(q);return[s*W*(abs(c)>.7?.96:1)+.03*ss(.5,1,v),c>0?.055+c*H*.95:.055+c*.055,z]},10,8,{closed:true,vw:v=>v+.06*sin(v*PI),ao:(u,v)=>{const c=cos(u*2*PI);return c<-.05?.42:1-.18*exp(-(((v-.66)/.05)**2))}}));
 g.push(S((u,v)=>{const q=u*2*PI-PI,f=.05*sin(v*13+cos(q)*1.4)*ss(1,.6,v);const r=lerp(b.r*.98,b.r*1.12+b.cuff*ss(.86,.92,v),v)*(1+f);return[-sin(q)*r*.95,lerp(.16,b.h,v),-cos(q)*r+.035]},9,6,{closed:true,vw:v=>v<.8?v*1.08:lerp(.864,1,(v-.8)/.2),ao:(u,v)=>.86+.14*sin(v*13+.7)-.3*exp(-(((v-.86)/.03)**2))}));
 g.push(S((u,v)=>{const q=u*2*PI-PI,r=lerp(b.r*1.12+b.cuff,.04,v);return[-sin(q)*r*.95,b.h-.02*sin(v*PI)*0-v*.06,-cos(q)*r+.035]},9,1,{closed:true,ao:()=>.3}));
 return merge(g)}
export const leg=(y0,y1,r0,r1,o={})=>S((u,v)=>{const q=u*2*PI-PI,t=v<.12?sqrt(max(0,1-((.12-v)/.12)**2)):v>.92?sqrt(max(0.01,1-((v-.92)/.085)**2)):1,R=lerp(r0,r1,v)*(1+(o.fold??.045)*sin(v*12+cos(q)*1.6))*t;return[-sin(q)*R,lerp(y0,y1,v),-cos(q)*R]},o.nu||10,o.nv||7,{closed:true,ao:(u,v)=>.85+.15*sin(v*12+cos(u*2*PI-PI)*1.6+.5)});
// a hanging panel of cloth between angles q0..q1 (0 = front, + = character's left... mirrored use both signs)
export const panel=(q0,q1,prof,folds,o={})=>cloth((u,v)=>{const q=lerp(q0,q1,u),[rx,rz,y]=prof(v,q),f=folds(q,v);return[-sin(q)*(rx+f),y+(o.hem?o.hem(q)*v**3:0),-cos(q)*(rz+f)+(o.dz||0)]},o.nu||16,o.nv||8,{t:o.t??.035,from:[0,1.5,0],ku:o.ku||2.6,kv:o.kv||2.6,topOpen:o.top,lin:o.lin??.4,k:12,ao:(u,v)=>{const q=lerp(q0,q1,u),f=folds(q,v),m=o.amp||.07;return cl(.86+.2*f/m)-(o.trim?0:.0)}});
export const bodyRing=(fn,nu,nv,o={})=>S(ring(fn),nu,nv,{closed:true,...o});
export const at3=(g,p)=>put(g,...p);
export const buckle=(w,h,r)=>{const g=[];for(const[x,y,a,b]of[[0,h/2,w,r],[0,-h/2,w,r],[w/2,0,r,h],[-w/2,0,r,h]])g.push(put(new T.BoxGeometry(a+r*.9,b+r*.9,r*1.4),x,y,0));g.push(put(new T.BoxGeometry(w*.55,r*.7,r*1.6),w*.2,0,-.01));return merge(g)};
// joints shared by every human. b = {hip,chest,neck,head:[y],sh:[x,y],el,wr,th:[x,y],kn,an}
export function bones(m,b){m.bone('Root',null,[0,0,0]).bone('Hips','Root',[0,b.hip,0]).bone('Chest','Hips',[0,b.chest,0]).bone('Neck','Chest',[0,b.neck,b.nz||.05]).bone('Head','Neck',[0,b.head,b.hz||.04]);
 for(const[s,n]of[[1,'R'],[-1,'L']]){m.bone('UpperArm'+n,'Chest',[s*b.sh[0],b.sh[1],b.sz||0]).bone('LowerArm'+n,'UpperArm'+n,[s*b.sh[0],b.el,b.sz||0]).bone('Hand'+n,'LowerArm'+n,[s*b.sh[0],b.wr,b.sz||0]).bone('Fingers'+n,'Hand'+n,[s*b.sh[0],b.wr-.28*(b.hk||1),b.sz||0]).bone('Grip'+n,'Hand'+n,[s*(b.sh[0]-.085*(b.hk||1)),b.wr-.25*(b.hk||1),(b.sz||0)]);
  m.bone('Thigh'+n,'Hips',[s*b.th[0],b.th[1],0]).bone('Shin'+n,'Thigh'+n,[s*b.th[0],b.kn,0]).bone('Foot'+n,'Shin'+n,[s*b.th[0],b.an,0])}return m}
// the whole face on the standard bones. c = head centre in model space
export function face(m,M,c,HS=1){const at=g=>put(g,...c,0,0,0,HS),e=eyeAt(M.H),mz=M.at(0,M.H.mouthY,0)[2];
 m.bone('Jaw','Head',[0,c[1]-.09*HS,c[2]+.06]).bone('Hat','Head',[0,c[1]+M.H.h*.55*HS,c[2]]);
 for(const[s,n]of[[1,'R'],[-1,'L']]){m.bone('Eye'+n,'Head',eyeJoint(M,c,s,HS)).bone('Lid'+n,'Head',eyeJoint(M,c,s,HS)).bone('Brow'+n,'Head',(p=>[c[0]+p[0]*HS,c[1]+p[1]*HS,c[2]+p[2]*HS])(M.at(s*.34,.37,0)));
  m.bone('Mouth'+n,'Head',[0,c[1]+M.H.mouthY*M.H.h*HS,c[2]+mz*HS])}
 return{at,e}}
export function eyes(m,M,c,o={}){const pt=g=>put(g,...c,0,0,0,o.s||1);for(const[s,n]of[[1,'R'],[-1,'L']]){m.piece('eye'+n,'Eye'+n,pt(eyeball(M,s)),{color:o.white||'#f1e9db',ao:false,shadow:false});m.piece('iris'+n,'Eye'+n,pt(iris(M,s,o.iris)),{color:o.color||'#5f8a72',slot:o.fixed?undefined:'eyes',ao:false,shadow:false});m.piece('lid'+n,'Lid'+n,pt(lidUp(M,s,o)),{color:o.skin||'#e0ab8a',slot:o.fixed?undefined:'skin',tint:.94,ao:false,shadow:false})}}
