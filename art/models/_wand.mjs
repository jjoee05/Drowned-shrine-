// Helpers for wandnew_set.mjs (wands k to r). Not a model file. Owner: wands.
// A wand's body is one function R(y,q): radius at height y (pommel -0.42, tip 2.78) and angle q (q = PI/2 is the side that faces up on the maker's board).
// mesh() turns it into skin with real holes (sdf < 0 = cut right through, walls th thick) and exact normals, so that parts meet without a seam.
import * as S from './_still.mjs';
export * from './_still.mjs';
const {T,V,J,put,limb,strands,ok,n2,fbm,rings,profile,figure,tor,ball,flat,bake,sin,cos,PI,max,min,abs,exp,hypot,floor,lerp,ss,cl,TAU,rng}=S;
export const A=-.42,B=2.78,UP=PI/2,up=g=>put(g,0,0,0,-PI/2,0,0),wrap=a=>Math.atan2(sin(a),cos(a)),G=(x,w)=>exp(-((x/w)**2));
const geo=(P,N,C)=>{const g=new T.BufferGeometry();for(const[k,a]of[['position',P],['normal',N],['color',C]])g.setAttribute(k,new T.Float32BufferAttribute(a,3));return ok(g)};
// at(y,q)->[x,y,z]; ys = ring heights; tone(y,q)->0..1; keep(y,q) false = leave this bit of skin out
export function mesh(at,ys,seg,o={}){const n=ys.length-1,dq=TAU/seg,v=[],sd=o.sdf;
 for(let j=0;j<=n;j++)for(let i=0;i<=seg;i++){let y=ys[j],q=i*dq,s=1;const hy=(ys[min(n,j+1)]-ys[max(0,j-1)])/2||.01;
  if(sd){const r=max(.01,o.rad(y,q)),hq=r*dq,c=hypot(hy,hq);s=sd(y,q);if(abs(s)<c*.62){const e=.002,gy=(sd(y+e,q)-sd(y-e,q))/2/e,gq=(sd(y,q+e/r)-sd(y,q-e/r))/2/e,l=gy*gy+gq*gq;if(l>.05){const a=cl(-s*gy/l,-hy*.55,hy*.55),b=cl(-s*gq/l,-hq*.55,hq*.55);if(j>0&&j<n)y+=a;q+=b/r;s=0}}}
  v.push({y,q,s,hy,p:at(y,q)})}
 for(const w of v){const e=max(.0012,w.hy*.6),d=dq*.6,a=at(w.y+e,w.q),b=at(w.y-e,w.q),c=at(w.y,w.q+d),f=at(w.y,w.q-d);const u=[a[0]-b[0],a[1]-b[1],a[2]-b[2]],t=[c[0]-f[0],c[1]-f[1],c[2]-f[2]];let N=[u[1]*t[2]-u[2]*t[1],u[2]*t[0]-u[0]*t[2],u[0]*t[1]-u[1]*t[0]];const l=hypot(...N)||1;w.n=N.map(x=>x/l*(o.flip?-1:1));w.c=cl(o.tone?o.tone(w.y,w.q,w.n):1)}
 const P=[],N=[],C=[],add=(...t)=>{for(const w of o.flip?[t[0],t[2],t[1]]:t){P.push(...w.p);N.push(...w.n);C.push(w.c,w.c,w.c)}},ed=new Map(),id=i=>{const j=floor(i/(seg+1)),k=i%(seg+1);return j*(seg+1)+k%seg};
 const tri=(a,b,c)=>{const x=v[a],y=v[b],z=v[c];if(sd){const m=(x.s+y.s+z.s)/3;if(m<-1e-6||(m<=1e-6&&sd((x.y+y.y+z.y)/3,(x.q+y.q+z.q)/3)<0))return;for(const[p,q]of[[a,b],[b,c],[c,a]]){const k=id(p)+'_'+id(q),r=id(q)+'_'+id(p);if(ed.has(r))ed.delete(r);else ed.set(k,[v[p],v[q],p,q])}}
  if(o.keep&&!(o.keep(x.y,x.q)||o.keep(y.y,y.q)||o.keep(z.y,z.q)))return;add(x,y,z)};
 for(let j=0;j<n;j++)for(let i=0;i<seg;i++){const a=j*(seg+1)+i,b=a+1,c=a+seg+1,d=c+1;tri(a,c,b);tri(b,c,d)}
 if(sd&&o.th){for(const[x,y,a,b]of ed.values()){const ja=floor(a/(seg+1)),jb=floor(b/(seg+1));if((ja==0&&jb==0)||(ja==n&&jb==n))continue;const q0=o.inn(x.y,x.q),q1=o.inn(y.y,y.q);const e1=[y.p[0]-x.p[0],y.p[1]-x.p[1],y.p[2]-x.p[2]],e2=[q0[0]-x.p[0],q0[1]-x.p[1],q0[2]-x.p[2]];let m=[e2[1]*e1[2]-e2[2]*e1[1],e2[2]*e1[0]-e2[0]*e1[2],e2[0]*e1[1]-e2[1]*e1[0]];const l=hypot(...m)||1;m=m.map(t=>t/l);const c=x.c*.8+.12,d=.28;const pu=(p,k)=>{P.push(...p);N.push(...m);C.push(k,k,k)};pu(x.p,c);pu(q0,d);pu(y.p,c);pu(y.p,c);pu(q0,d);pu(q1,d)}}
 return geo(P,N,C)}
// a laid cord: three strands twisted together, with loose hairs. pts bent already
export function cord(pts,r,o={}){let L=0;for(let i=1;i<pts.length;i++)L+=hypot(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1],pts[i][2]-pts[i-1][2]);const tw=L/(r*(o.lay||7)),seg=max(6,Math.ceil(min(L/(r*(o.fine||1.5)),o.max||620))),R=rng(o.seed||3),out=[];
 const g=limb(pts,t=>r*(t<.004||t>.996?.7:1),seg,o.rs||8,(t,q)=>.74+.42*abs(cos(1.5*(q-tw*TAU*t)))**.7);
 out.push(S.tone(g,(x,y,z)=>.72+.28*n2(x*90+3,y*90+z*60)));
 const c=new T.CatmullRomCurve3(pts.map(p=>V(...p))),nh=o.hairs??Math.ceil(L*24),H=[];for(let i=0;i<nh;i++){const t=R.r(.01,.99),p=c.getPoint(t),d=V(R.r(-1,1),R.r(-1,1),R.r(-1,1)).normalize(),e=c.getTangent(t),l=r*R.r(1.6,3.6);d.addScaledVector(e,R.r(-1.2,1.2)).normalize();const a=p.clone().addScaledVector(d,r*.7),b=a.clone().addScaledVector(d,l*.6).addScaledVector(e,l*.3),f=b.clone().addScaledVector(d,l*.2).addScaledVector(e,l*.7);H.push({pts:[a,b,f],r:r*.075})}
 if(o.fray)for(const t of[0,1].slice(o.fray==2?0:1)){const p=c.getPoint(t),e=c.getTangent(t).multiplyScalar(t?1:-1);for(let i=0;i<11;i++){const d=V(R.r(-1,1),R.r(-1,1),R.r(-1,1)).normalize().multiplyScalar(.55).add(e).normalize(),l=r*R.r(3,6);H.push({pts:[p,p.clone().addScaledVector(d,l*.5),p.clone().addScaledVector(d,l).add(V(0,0,-l*.25))],r:r*.2})}}
 if(H.length)out.push(strands(H,3,3));return out}
// o: name, prof, sections [[y0,y1,rings,seg]..], mult(y,q,r), add(y,q,r), fx, fz, fig, hold [y0,y1] = where a hand has polished it, holes sdf(y,q), th, tint(y,q)
export function body(o){const p0=profile(o.prof),fx=o.fx||(()=>0),fz=o.fz||(()=>0),f=o.fig||{},fine=o.fine!==false,hold=y=>o.hold?ss(o.hold[0]-.05,o.hold[0]+.06,y)*ss(o.hold[1]+.05,o.hold[1]-.06,y):0,dents=o.dents||[];
 const base=(y,q)=>{const r=p0(y);let R=r*(o.mult?o.mult(y,q,r):1)+(o.add?o.add(y,q,r):0);for(const[dy,dq,a,b,d]of dents){const u=(y-dy)/a;if(abs(u)<2.6){const w=wrap(q-dq)*r/b;R-=d*exp(-u*u-w*w)}}return max(1e-4,R)};
 const kn=o.knots||[],gr=(y,q,r)=>{let v=figure(r*cos(q),y,r*sin(q),f);for(const[ky,kq,ks]of kn){const d=hypot(wrap(q-kq)*r,(y-ky)*.55)/ks;if(d<3){const w=ss(3,1.1,d);v=lerp(v,d<.9?.75+.25*sin(d*14):ss(.3,.9,.5+.5*sin(d*9)),w)}}return v},R=(y,q)=>{const r=base(y,q);if(!fine||r<.004)return r;return r-(o.relief??.0022)*(1-.7*hold(y))*gr(y,q,r)*ss(.01,.04,r)};
 const at=(y,q)=>{const r=R(y,q);return[cos(q)*r+fx(y),y,sin(q)*r+fz(y)]},on=(y,q,out=0)=>{const r=R(y,q)+out;return[cos(q)*r+fx(y),y,sin(q)*r+fz(y)]};
 const inn=(y,q)=>{const r=max(.004,R(y,q)-(o.th||.03));return[cos(q)*r+fx(y),y,sin(q)*r+fz(y)]};
 const tone=(y,q)=>{const r=base(y,q),h=hold(y),e=.014,a=e/max(.012,r);const cav=((base(y+e,q)+base(y-e,q)+base(y,q+a)+base(y,q-a)+base(y+2.4*e,q)+base(y-2.4*e,q))/6-r)/.006;
  let m=lerp(.98,o.contrast??.62,gr(y,q,r)*(1-.25*h));
  if(fine)m*=lerp(1,o.pore??.7,ss(.66,.84,n2(q*r*(o.pf||150)+31,y*(o.pl||7)+q*3)))*lerp(.84,1.04,fbm(y*2.3+4,cos(q)*1.6+sin(q)*2.1+7,3));
  m*=cav>0?lerp(1,.42,cl(cav*.8)):1+min(.3,-cav*.22);m*=1+.1*h;if(o.hold)m*=1-.3*(G(y-o.hold[0]+.02,.035)+G(y-o.hold[1]-.02,.035))*fbm(y*20,q*2,2);
  return cl(o.tint?m*o.tint(y,q,r):m)*.98};
 const c={o,p0,base,R,at,on,inn,tone,fx,fz,hold};
 c.sec=([y0,y1,n,seg])=>mesh(at,rings(p0,y0>A+.05?y0-.005:y0,y1,n),seg,{tone,sdf:o.holes,rad:R,th:o.th||.03,inn});
 // something lying on the wood: paint, bark, verdigris, wax. m(y,q) > 0 where it still sticks; h = how thick
 c.film=(y0,y1,n,seg,m,h,tn)=>{const a=(y,q)=>on(y,q,h*(2*ss(-.12,.12,m(y,q))-1));return mesh(a,rings(p0,y0,y1,n),seg,{tone:(y,q)=>cl((tn?tn(y,q):1)*lerp(.72,1,ss(.0,.25,m(y,q)))),keep:(y,q)=>m(y,q)>-.1,sdf:o.holes,rad:R})};
 // a cord or wire wound on, from y0 to y1; gap = how far its middle stands off
 c.wound=(y0,y1,turns,r,ph=0,lift=.75,jit=0)=>{const n=Math.ceil(turns*16)+1;return Array.from({length:n},(_,i)=>{const t=i/(n-1),q=t*turns*TAU+ph;return on(lerp(y0,y1,t)+jit*(n2(i*.21,3)-.5),q,r*lift)})};
 c.line=(y0,y1,q0,tw,n=30,out=0)=>Array.from({length:n},(_,i)=>{const y=lerp(y0,y1,i/(n-1));return on(y,q0+tw*(y-y0),out)});
 // put a small part on the surface: its +Y points outwards, its +Z along the wand toward the tip
 c.stick=(g,y,q,out=0,spin=0)=>{const p=on(y,q,out),o3=new T.Matrix4().makeBasis(V(sin(q),0,-cos(q)),V(cos(q),0,sin(q)),V(0,1,0));const h=put(g,0,0,0,0,spin,0);h.applyMatrix4(o3);h.translate(...p);return h};
 // a turned metal collar: prof [[extra radius, y]..] laid over the wood, hammered and tarnished
 c.collar=(pr,seg=40,seed=1,ham=.0016)=>{const y0=pr[0][1],y1=pr[pr.length-1][1],p=profile(pr),mid=(y0+y1)/2,rr=q=>S.min(9,p0(mid)*(o.mult&&o.collarFollow!==false?o.mult(mid,q,p0(mid)):1));const a=(y,q)=>{const r=max(.001,(o.collarR?o.collarR(y,q):rr(q))+p(y)+ham*(fbm(q*4+seed,y*50,2)-.5)*2);return[cos(q)*r+fx(y),y,sin(q)*r+fz(y)]};
  return mesh(a,rings(p,y0,y1,max(8,pr.length*3)),seg,{tone:(y,q)=>{const e=.006,cv=((p(min(y1,y+e))+p(max(y0,y-e)))/2-p(y))/.0016;return cl((.8+.16*fbm(q*3+seed,y*30,3))*(cv>0?lerp(1,.4,cl(cv)):1.1)*lerp(1,.62,ss(.55,.8,fbm(q*2.4+seed*3,y*16+5,3))))}})};
 return c}
// tarnish for small metal parts
export const tarnish=(g,s=1)=>S.tone(g,(x,y,z,nx,ny,nz)=>lerp(.5,1,ss(.3,.62,fbm(x*38+s,y*30+z*34,3))));
export const start=(k,name,hi,tip)=>{const m=k.model(name,{height:3.2,pack:hi?'wandfine':'props'}).bone('Root',null,[0,0,0]).bone('Tip','Root',[tip[0],tip[2],-tip[1]]);
 m.add=(id,g,o)=>m.piece(id,'Root',up(J(g)),{mat:'Wood',shape:'Cylinder',ao:false,...o});
 m.wood=(id,g,col,o={})=>m.add(id,g,{color:col,slot:'wood',...o});m.metal=(id,g,col,o={})=>m.add(id,g,{color:col,slot:'metal',mat:'Metal',shadow:false,refl:.12,...o});
 m.core=(g,col,o={})=>m.add('core',g,{color:col,slot:'core',mat:'Neon',shape:'Ball',shadow:false,...o});
 m.done=()=>bake(m,{floor:false,k:.5,res:hi?150:90,reach:5});return m};

// lettering as strokes, so that it can be cut into wood or struck in metal. strokes("AB",h) -> [[x0,y0,x1,y1]..] centred; near(segs)(x,y) = distance to the nearest stroke
const FT={A:'0,0 1,4 2,0|.5,1.5 1.5,1.5',B:'0,0 0,4 1.5,4 2,3 1.4,2.1 0,2.1|1.4,2.1 2,1 1.5,0 0,0',C:'2,3.3 1.3,4 .5,4 0,3 0,1 .5,0 1.3,0 2,.7',D:'0,0 0,4 1.2,4 2,3 2,1 1.2,0 0,0',E:'2,4 0,4 0,0 2,0|0,2.1 1.4,2.1',F:'2,4 0,4 0,0|0,2.1 1.4,2.1',G:'2,3.3 1.3,4 .5,4 0,3 0,1 .5,0 1.4,0 2,.8 2,1.9 1.2,1.9',H:'0,0 0,4|2,0 2,4|0,2 2,2',I:'1,0 1,4',J:'2,4 2,1 1.3,0 .6,0 0,1',K:'0,0 0,4|2,4 0,1.8|.7,2.4 2,0',L:'0,4 0,0 2,0',M:'0,0 0,4 1,1.8 2,4 2,0',N:'0,0 0,4 2,0 2,4',O:'.6,0 0,1 0,3 .6,4 1.4,4 2,3 2,1 1.4,0 .6,0',P:'0,0 0,4 1.5,4 2,3.1 1.5,2 0,2',Q:'.6,0 0,1 0,3 .6,4 1.4,4 2,3 2,1 1.4,0 .6,0|1.2,1 2.1,-.3',R:'0,0 0,4 1.5,4 2,3.1 1.5,2 0,2|1,2 2,0',S:'2,3.4 1.4,4 .5,4 0,3.2 .4,2.3 1.6,1.8 2,1 1.5,0 .5,0 0,.7',T:'0,4 2,4|1,4 1,0',U:'0,4 0,1 .6,0 1.4,0 2,1 2,4',V:'0,4 1,0 2,4',W:'0,4 .5,0 1,2.6 1.5,0 2,4',X:'0,0 2,4|0,4 2,0',Y:'0,4 1,2 2,4|1,2 1,0',Z:'0,4 2,4 0,0 2,0','0':'.6,0 0,1 0,3 .6,4 1.4,4 2,3 2,1 1.4,0 .6,0','1':'.4,3.2 1,4 1,0|.4,0 1.6,0','2':'0,3.2 .6,4 1.5,4 2,3.1 0,0 2,0','3':'0,3.5 .8,4 1.7,3.7 1.6,2.4 .8,2.1 1.8,1.7 1.9,.5 1,0 0,.5','4':'1.4,0 1.4,4 0,1.3 2,1.3','5':'1.8,4 .2,4 .1,2.3 1.3,2.5 2,1.4 1.3,0 0,.3','6':'1.7,4 .4,2.6 0,1 .8,0 1.7,.4 1.9,1.6 1,2.2 .1,1.4','7':'0,4 2,4 .7,0','8':'1,2.1 .2,3 .7,4 1.4,4 1.8,3 1,2.1 0,1.1 .5,0 1.5,0 2,1.1 1,2.1','9':'.3,0 1.6,1.4 2,3 1.2,4 .3,3.6 .1,2.4 1,1.8 1.9,2.6','.':'1,0 1,.4','-':'.4,2 1.6,2','?':'0,3.2 .6,4 1.5,4 2,3 1,2 1,1.2|1,.3 1,0','&':'2,0 .4,3 .9,4 1.5,3.2 0,1.2 .6,0 2,1.6'};
export function strokes(str,h=.1){const s=h/4,L=[];let x=0;for(const ch of str.toUpperCase()){if(FT[ch])for(const st of FT[ch].split('|')){const q=st.split(' ').map(a=>a.split(',').map(Number));for(let i=0;i<q.length-1;i++)L.push([x+q[i][0]*s,q[i][1]*s,x+q[i+1][0]*s,q[i+1][1]*s])}x+=(ch==' '?1.6:ch=='I'||ch=='.'?2.3:2.9)*s}const W=x-.9*s;return Object.assign(L.map(([a,b,c,d])=>[a-W/2,b-h/2,c-W/2,d-h/2]),{w:W,h})}
export const near=L=>(x,y)=>{let m=9;for(const[a,b,c,d]of L){const u=c-a,v=d-b,t=cl(((x-a)*u+(y-b)*v)/(u*u+v*v||1)),e=hypot(x-a-t*u,y-b-t*v);if(e<m)m=e}return m};
// a struck coin, faces along +Z and -Z. face(x,y)->0..1 height of the design (x to the right when you look at that face)
export function coin(R,t,o={}){const nr=o.nr||26,na=o.na||110,hole=o.hole||0,wob=a=>1-.012*max(0,sin(a*3+1))**8-.02*max(0,sin(a*2+4))**20,out=[];const face=(s,fn)=>surfOK((u,v)=>{const a=u*TAU,r=lerp(hole,R,v)*wob(a),x=cos(a)*r,y=sin(a)*r,k=v>.999?0:1,wear=lerp(.55,1,fbm(x*14+s,y*14,2));const rim=ss(.9,.93,r/R)*ss(1.0,.975,r/R)*.8,h=t/2+k*.0055*max(rim,(fn?fn(s*x,y):0)*wear)-(v>.999?t*.12:0)-.0015*fbm(x*30,y*30+s,2);return{p:[x,y,s*h],h:max(rim,fn?fn(s*x,y):0),x,y}},na,nr,s);
 out.push(face(1,o.a),face(-1,o.b));const edge=(r,s)=>{const P=[];return S.surf((u,v)=>{const a=u*TAU,q=r*(s>0?wob(a):1);return[cos(a)*q,sin(a)*q,(v-.5)*t*.8*s]},na,1,true)};out.push(S.sh(S.fix(edge(R,1)),.75));if(hole)out.push(S.ok(S.sh(S.twoSided(edge(hole,1)),.45)));return out;
 function surfOK(fn,nu,nv,s){const g=S.surf((u,v)=>fn(u,v).p,nu,nv,true);const c=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){const q=fn(i/nu,j/nv),e=.006;c.push(cl(lerp(.42,1,q.h**.7)*lerp(.6,1.05,ss(.3,.65,fbm(q.x*20+s*4,q.y*20,3)))))}g.setAttribute('color',new T.Float32BufferAttribute(c.flatMap(v=>[v,v,v]),3));const f=g.toNonIndexed(),n=f.attributes.normal;if(n.getZ(3*nu)*s<0){const p=f.attributes;for(const k of Object.values(p))for(let i=0;i<k.count;i+=3)for(let j=0;j<k.itemSize;j++){const A=k.array,x=(i+1)*k.itemSize+j,y=(i+2)*k.itemSize+j,w=A[x];A[x]=A[y];A[y]=w}for(let i=0;i<n.array.length;i++)n.array[i]*=-1}f.deleteAttribute('uv');return S.ok(f)}}
export const CAM=UP+.6; // the side of the wand that the close-up camera sees
