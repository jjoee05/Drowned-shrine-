// Helpers for front_*.mjs: the outside of the wand shop. Detail is shape + vertex shade, never texture. Outward = -Z, viewer's left = +X.
import * as P from './_props.mjs';
import {fbm,n2} from './_still.mjs';
export * from './_props.mjs';export {fbm,n2};
const {T,V,sin,cos,PI,abs,min,max,floor,hypot,lerp,cl,ss,ok,put,cb,rng}=P;
export default ()=>[];
// triangle soup with a shade per corner; faces are turned towards `out`
export class Soup{constructor(){this.p=[];this.c=[]}
 tri(a,b,c,s,o){const s3=Array.isArray(s)?s:[s,s,s];if(o){const u=[b[0]-a[0],b[1]-a[1],b[2]-a[2]],v=[c[0]-a[0],c[1]-a[1],c[2]-a[2]];if((u[1]*v[2]-u[2]*v[1])*o[0]+(u[2]*v[0]-u[0]*v[2])*o[1]+(u[0]*v[1]-u[1]*v[0])*o[2]<0){this.p.push(...a,...c,...b);this.c.push(s3[0],s3[2],s3[1]);return}}this.p.push(...a,...b,...c);this.c.push(...s3)}
 quad(a,b,c,d,s,o){const q=Array.isArray(s)?s:[s,s,s,s];this.tri(a,b,c,[q[0],q[1],q[2]],o);this.tri(a,c,d,[q[0],q[2],q[3]],o)}
 geo(){const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(this.p,3));g.setAttribute('color',new T.Float32BufferAttribute(this.c.flatMap(v=>{v=cl(v);return[v,v,v]}),3));g.computeVertexNormals();return ok(g)}}
const OUT=[0,0,-1];
// hewn beam: p,q = ends of the middle of its FRONT face. Adze facets, wandering edges, drying checks, grain.
export function hewn(p,q,w,d,o={}){const R=rng(o.seed||floor(abs(p[0]*71+p[1]*37+q[0]*13+q[1]*7)*10)+3),sd=R()*90,L=hypot(q[0]-p[0],q[1]-p[1]),e=[(q[0]-p[0])/L,(q[1]-p[1])/L],X=[e[1],-e[0]],c=.09*min(1,w),n=max(3,Math.round(L/(o.row||.27))),tint=(o.tint||1)*R.r(.84,1.02),amp=o.amp??.055,bw=o.bow??R.r(-.012,.012)*L;
 const prof=[[-1,-d],[-1,-c],[-1+2*c/w,0],[-.36,0],[.05,0],[.42,0],[1-2*c/w,0],[1,-c],[1,-d]],S=new Soup();
 const at=(u,t,f)=>[p[0]+e[0]*t+X[0]*u,p[1]+e[1]*t+X[1]*u,p[2]+(q[2]-p[2])*t/L-f];
 const mid=t=>bw*sin(t/L*PI)+(o.sag?0:0),dep=(u,t,i)=>-amp*n2(t*1.9+sd+(i%2)*.5,u*2.2+sd)*(i>1&&i<7?1:.4);
 const v=(i,j)=>{const t=j/n*L,[a,b]=prof[i],wd=w/2*(1+.09*(n2(t*.8+sd,a>0?5:9)-.5));return at(a*wd+mid(t),t,b+dep(a*w/2,t,i))};
 const sh=(i,j)=>{const t=j/n*L,a=prof[i][0];return tint*(.7+.38*n2(a*4+sd,t*.5+sd))*(i==1||i==7?1.14:1)*(i==0||i==8?.5:1)};
 for(let i=0;i<8;i++)for(let j=0;j<n;j++){const A=v(i,j),B=v(i+1,j),C=v(i+1,j+1),D=v(i,j+1),dir=i<2?[-X[0],-X[1],-.6]:i>5?[X[0],X[1],-.6]:OUT;S.quad(A,B,C,D,[sh(i,j),sh(i+1,j),sh(i+1,j+1),sh(i,j+1)],dir)}
 // checks and grain: thin lens-shaped dark slivers that follow the wood
 const sliver=(u0,t0,l,wd,s)=>{const m=max(3,Math.round(l/.35));let pr;for(let k=0;k<=m;k++){const t=t0+l*k/m,u=u0+.05*w*(n2(t*1.3+sd,u0*9)-.5)*2+mid(t),h=wd*sin(PI*k/m)**.6,a=at(u-h,t,.012),b=at(u+h,t,.012),z=at(u,t,.004);if(pr){S.quad(pr[0],pr[2],z,a,[s*1.9,s,s,s*1.9],OUT);S.quad(pr[2],pr[1],b,z,[s,s*1.9,s*1.9,s],OUT)}pr=[a,b,z]}};
 const nc=o.checks??(L>3?2:1);for(let i=0;i<nc;i++){const l=min(L*.6,R.r(1.2,4));sliver(R.r(-.28,.28)*w,R.r(.05,.95)*(L-l),l,R.r(.025,.055)*min(1.2,w+.2),.13)}
 for(let i=0;i<(o.grain??Math.round(L*.8));i++){const l=min(L*.5,R.r(.6,2));sliver(R.r(-.4,.4)*w,R()*(L-l),l,R.r(.008,.017),.36)}
 for(const[t,u=0]of o.pegs||[]){const C=at(u*w+mid(t),t,.02);const r=.085,m=8;for(let i=0;i<m;i++){const a=i/m*2*PI,b=(i+1)/m*2*PI,f=(g,rr,z)=>[C[0]+cos(g)*rr,C[1]+sin(g)*rr,C[2]-z];S.tri(f(a,r,.07),f(b,r,.07),f(0,0,.085),[.95,.95,.7],OUT);S.quad(f(a,r*1.0,.07),f(b,r,.07),f(b,r*1.25,-.02),f(a,r*1.25,-.02),[.7,.7,.1,.1],OUT)}}
 return S.geo()}
// plaster panel with trowel sweeps, damp, hairline cracks and holes [{x,y,r}] that show the laths
export function plaster(x0,x1,y0,y1,z,o={}){const R=rng(o.seed||7),S=new Soup(),res=o.res||.24,nx=max(2,Math.round((x1-x0)/res)),ny=max(2,Math.round((y1-y0)/res)),holes=(o.holes||[]).map(h=>({...h,s:R()*50}));
 const rad=(h,a)=>h.r*(.72+.6*n2(cos(a)*1.7+h.s,sin(a)*1.7+h.s))*(1+.08*sin(a*11+h.s)),sweeps=Array.from({length:7},()=>[R.r(x0-2,x1+2),R.r(y0-2,y1+2),R.r(1.5,3.5)]);
 const zf=(x,y)=>{let v=.09*(fbm(x*.5+R0,y*.5,2)-.5);for(const[a,b,r]of sweeps){const d=hypot(x-a,y-b);v+=.022*sin(d*7.5)*Math.exp(-(((d-r)/.7)**2))}return z-v},R0=R()*40;
 const sf=(x,y)=>{let s=.82+.2*fbm(x*1.3+R0,y*1.1,3);s*=lerp(.62,1,ss(0,1.3,y-(o.base??y0)+.8*fbm(x*1.5,3,2)-.3));s*=1-(o.damp??.25)*ss(.52,.72,n2(x*2.3+R0,y*.22))*ss(y1-5,y1,y+1.5);for(const h of holes){const d=hypot(x-h.x,y-h.y)/h.r;s*=lerp(.72,1,ss(1,1.7,d))}return s};
 const pt=(i,j)=>{let x=lerp(x0,x1,i/nx),y=lerp(y0,y1,j/ny);for(const h of holes){const a=Math.atan2(y-h.y,x-h.x),r=rad(h,a);if(hypot(x-h.x,y-h.y)<r){x=h.x+cos(a)*r;y=h.y+sin(a)*r}}return[x,y,zf(x,y)]};
 for(let i=0;i<nx;i++)for(let j=0;j<ny;j++){const cx=lerp(x0,x1,(i+.5)/nx),cy=lerp(y0,y1,(j+.5)/ny);if(holes.some(h=>{const a=Math.atan2(cy-h.y,cx-h.x);return hypot(cx-h.x,cy-h.y)<rad(h,a)-res*.55}))continue;const q=[pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)];S.quad(...q,q.map(v=>sf(v[0],v[1])),OUT)}
 for(const h of holes)for(let i=0;i<40;i++){const f=(a,dz,k)=>{const r=rad(h,a)*k,x=h.x+cos(a)*r,y=h.y+sin(a)*r;return[x,y,zf(x,y)+dz]},a=i/40*2*PI,b=(i+1)/40*2*PI,m=(a+b)/2;S.quad(f(a,-.012,1.05),f(b,-.012,1.05),f(b,.17,.97),f(a,.17,.97),[1,1,.6,.6],[-cos(m),-sin(m),-.3])}
 for(let i=0;i<(o.cracks??3);i++){const walk=(x,y,a,n,w)=>{let pr=null;for(let k=0;k<n;k++){a+=R.r(-.75,.75);a=lerp(a,-PI/2,.06);const l=R.r(.12,.34),X=x+cos(a)*l,Y=y+sin(a)*l;if(X<x0||X>x1||Y<y0||Y>y1)break;const h=w*(1-k/n)+.004,N=[-sin(a)*h,cos(a)*h],A=[x-N[0],y-N[1],zf(x,y)-.012],B=[x+N[0],y+N[1],zf(x,y)-.012],C=[X+N[0],Y+N[1],zf(X,Y)-.012],D=[X-N[0],Y-N[1],zf(X,Y)-.012];S.quad(A,B,C,D,.2,OUT);x=X;y=Y;if(R()<.17&&w>.009)walk(x,y,a+R.pick([-1,1])*R.r(.6,1.2),n>>1,w*.6)}};walk(R.r(x0,x1),y1-R.r(0,.5),-PI/2+R.r(-.6,.6),26,.016)}
 return S.geo()}
export function laths(h,z,R){const g=[];for(let y=h.y-h.r*1.2;y<h.y+h.r*1.2;y+=.33){const w=h.r*1.35;const brk=R()<.2;const bar=(a,b,t)=>g.push(P.shade(put(cb(b-a,.23,.07,.02),(a+b)/2,y+R.r(-.03,.03),z+.02,0,0,t),(x,yy)=>.55+.5*n2(x*1.4,yy*30)));if(brk){bar(h.x-w,h.x-.15,R.r(-.04,.02));bar(h.x+.3,h.x+w,R.r(.02,.09))}else bar(h.x-w,h.x+w,R.r(-.02,.02))}return g}
// herringbone brick nogging clamped to its bay
export function nogging(x0,x1,y0,y1,z,R){const g=[],l=.98,h=.32;for(let i=-14;i<16;i++)for(let j=-9;j<12;j++)for(const k of[0,1]){const u=(i-j)*h+k*h*.5,v=(i+j)*h+j*(l-h)*0;const bx=k?[u+h*1,v+l/2+0]:[u,v];const a=k?PI/4+PI/2:PI/4,c=[(x0+x1)/2+(i*h-j*h)*.7071*1+(k?0:0),0];void bx;void c;void a}
 // true herringbone: bricks of l = 3h, laid at 45 degrees
 const H=.34,Lb=H*3;const add=(cx,cy,vert)=>{const r=PI/4,X=cx*cos(r)-cy*sin(r)+(x0+x1)/2,Y=cx*sin(r)+cy*cos(r)+(y0+y1)/2;if(X<x0-.5||X>x1+.5||Y<y0-.5||Y>y1+.5)return;const s=R.r(.62,1.05),b=put(cb(Lb-.07,H-.07,.3,.035),X,Y,z+.15+R.r(-.03,.05),R.r(-.03,.03),R.r(-.03,.03),r+(vert?PI/2:0)+R.r(-.02,.02));g.push(P.shade(P.move(b,(x,y,zz)=>[cl(x,x0-.2,x1+.2),cl(y,y0-.2,y1+.2),zz]),(x,y)=>s*(.75+.3*n2(x*6,y*6))))};
 for(let a=-12;a<12;a++)for(let b=-6;b<6;b++){const ox=a*H+b*Lb*1,oy=a*H-b*Lb*1;add(ox+Lb/2,oy+H/2,false);add(ox+H/2-H*0-H,oy+Lb/2,true)}
 return g}
// rough ashlar block: margin-draughted, pecked face
export function stone(x0,x1,y0,y1,z,d,R){const S=new Soup(),s=R.r(.7,1),sd=R()*60,n=max(3,Math.round((x1-x0)/.22)),m=max(3,Math.round((y1-y0)/.2)),f=(i,j)=>{const a=i/n,b=j/m,ed=min(a*(x1-x0),(1-a)*(x1-x0),b*(y1-y0),(1-b)*(y1-y0)),x=lerp(x0+.03,x1-.03,a),y=lerp(y0+.03,y1-.03,b);return[x,y,z+.1*(1-ss(0,.1,ed))-.09*n2(x*3+sd,y*3)*ss(.05,.25,ed)]};
 for(let i=0;i<n;i++)for(let j=0;j<m;j++){const q=[f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1)];S.quad(...q,q.map(v=>s*(.68+.42*n2(v[0]*5+sd,v[1]*5))),OUT)}
 for(let i=0;i<n;i++){const a=f(i,m),b=f(i+1,m);S.quad(a,b,[b[0],b[1],z+d],[a[0],a[1],z+d],s,[0,1,0])}for(const i of[0,n])for(let j=0;j<m;j++){const a=f(i,j),b=f(i,j+1);S.quad(a,b,[b[0],b[1],z+d],[a[0],a[1],z+d],s*.6,[i?1:-1,0,0])}return S.geo()}
// uneven clay tiles on a slope. o0 = middle of the eave, u = up-slope, n = outward normal. Returns {tiles:[a,b,c],moss,batten}
export function tiles(o0,u,n,W,L,R,o={}){const tw=o.tw||.78,ex=o.ex||.7,rows=Math.ceil(L/ex),X=[u[1]*n[2]-u[2]*n[1],u[2]*n[0]-u[0]*n[2],u[0]*n[1]-u[1]*n[0]],out=[new Soup(),new Soup(),new Soup()],moss=[],bat=new Soup(),sag=o.sag||(()=>0);
 const w=(x,y,z)=>{const s=sag(x,y);return[0,1,2].map(i=>o0[i]+X[i]*x+u[i]*y+n[i]*(z-s))};
 for(let r=0;r<rows;r++){const y=r*ex,k=Math.ceil(W/tw)+1,off=(r%2)*.5*tw;bat.quad(w(-W/2,y+.1,-.05),w(W/2,y+.1,-.05),w(W/2,y+.34,-.05),w(-W/2,y+.34,-.05),.75,n);bat.quad(w(-W/2,y,-.16),w(W/2,y,-.16),w(W/2,y+ex,-.16),w(-W/2,y+ex,-.16),.18,n);
  for(let i=0;i<k;i++){let x=-W/2+i*tw-off+tw/2;if(x-tw/2<-W/2-.02){if(x+tw/2<-W/2+.2)continue}if(x>W/2)continue;if(o.skip&&o.skip(x,y))continue;const q=R();if(r>0&&q<(o.miss??.014))continue;const slip=r>0&&q<(o.miss??.014)+(o.slip??.022),ro=slip?R.r(-.2,.2):R.r(-.035,.035),dy=slip?-R.r(.15,.42):R.r(-.05,.05),li=R.r(0,.05)+(slip?.05:0),s=R.r(.6,1.05)*(o.dark?.8:1),len=ex*1.45,hw=tw/2-.022,th=.075,cam=.05,B=out[R()<.5?0:R()<.6?1:2],sd=R()*50;
   const v=(a,b,z)=>{const px=a*hw,py=b*len,c=cos(ro),s2=sin(ro);return w(x+px*c-py*s2,y+dy+px*s2+py*c,z+li+cam*(1-a*a)+lerp(.13,-.02,b)+.02*n2(px*4+sd,py*4))},cols=[-1,-.35,.35,1];
   for(let c=0;c<3;c++){const a=cols[c],b=cols[c+1],d=(p,q)=>s*(.75+.35*n2(p*2+sd,q*2.5))*lerp(.92,1.04,q);B.quad(v(a,0,0),v(b,0,0),v(b,.62,0),v(a,.62,0),[d(a,0),d(b,0),d(b,1)*.75,d(a,1)*.75],n);B.quad(v(a,0,0),v(b,0,0),v(b,.01,-th),v(a,.01,-th),[s*1.05,s*1.05,s*.45,s*.45],[-u[0]+n[0]*.2,-u[1]+n[1]*.2,-u[2]+n[2]*.2])}
   for(const a of[-1,1])B.quad(v(a,0,0),v(a,.62,0),v(a,.62,-th),v(a,0,-th),s*.5,X.map(t=>t*a));
   if(R()<(o.moss??.16)*(1.25-r/rows)){const m=1+floor(R()*4);for(let z=0;z<m;z++){const c=w(x+R.r(-hw,hw),y+R.r(-.04,.2),.13),g=new T.IcosahedronGeometry(1,1),a=R.r(.09,.2);moss.push(P.shade(put(g,c[0],c[1],c[2],R()*3,R()*3,0,[a,a*.6,a*.8]),()=>R.r(.6,1)))}}}}
 return{tiles:out.map(b=>b.geo()),moss,batten:bat.geo(),w}}
// diamond leaded light: every came, every pane. gone(cx,cy) = pane lost
export function leaded(x0,x1,y0,y1,z,st,R,o={}){const L=new Soup(),G=new Soup(),k=1.25,seg=(a,b,w=.032)=>{const d=[b[0]-a[0],b[1]-a[1]],l=hypot(...d),N=[-d[1]/l*w,d[0]/l*w],f=(p,m,h)=>[p[0]+N[0]*m,p[1]+N[1]*m,z-h];L.quad(f(a,-1,.0),f(b,-1,0),f(b,0,.05),f(a,0,.05),[.6,.6,1,1],[-N[0]*9,-N[1]*9,-1]);L.quad(f(a,1,0),f(b,1,0),f(b,0,.05),f(a,0,.05),[.6,.6,1,1],[N[0]*9,N[1]*9,-1])};
 const clip=pts=>{for(const[ax,v,s]of[[0,x0,1],[0,x1,-1],[1,y0,1],[1,y1,-1]]){const o=[];pts.forEach((p,i)=>{const q=pts[(i+1)%pts.length],a=(p[ax]-v)*s,b=(q[ax]-v)*s;if(a>=0)o.push(p);if(a*b<0)o.push([0,1].map(j=>p[j]+(q[j]-p[j])*a/(a-b)))});pts=o}return pts};
 const hy=st*k/2,hx=st/2;for(let i=floor((x0)/hx)-1;i<x1/hx+1;i++)for(let j=floor(y0/hy)-1;j<y1/hy+1;j++){if((i+j)&1)continue;const cx=i*hx,cy=j*hy,pl=clip([[cx-hx,cy],[cx,cy+hy],[cx+hx,cy],[cx,cy-hy]]);if(pl.length<3)continue;const g=o.gone&&o.gone(cx,cy),c=[0,1].map(a=>pl.reduce((s,p)=>s+p[a],0)/pl.length),tx=R.r(-.09,.09),ty=R.r(-.09,.09),s=R.r(.7,1),f=p=>[p[0],p[1],z+.0+(p[0]-c[0])*tx+(p[1]-c[1])*ty];
  if(g){if(R()<.7){const a=pl[0],b=pl[1],m=[lerp(a[0],c[0],R.r(.3,.9)),lerp(a[1],c[1],R.r(.3,.9))];G.tri(f(a),f(b),f(m),s,OUT)}}else for(let q=1;q<pl.length-1;q++)G.tri(f(pl[0]),f(pl[q]),f(pl[q+1]),s,OUT);
  pl.forEach((p,q)=>{const r=pl[(q+1)%pl.length];if(p[0]<r[0]||(p[0]==r[0]&&p[1]<r[1]))seg(p,r)})}
 return{lead:L.geo(),glass:G.geo()}}
// weathered board: silvered grain ridges, cupped, split ends. centre c, length l, height h, tilt a (deg)
export function board(c,l,h,a,R,o={}){const S=new Soup(),n=Math.round(l/.3),m=9,sd=R()*80,ca=cos(a*PI/180),sa=sin(a*PI/180),cup=R.r(.03,.09),tw=R.r(-.05,.05),s0=R.r(.72,1.02);
 const e=(sg,b)=>l/2*sg-sg*.34*n2(b*3.1+sd,sg*4)*n2(b*9+sd,2),f=(i,j,bk)=>{const b=j/m*2-1,x=lerp(e(-1,b),e(1,b),i/n),y=b*h/2*(1+.05*(n2(x*.7+sd,b*2)-.5)),gr=.04*abs(sin((b*5+.5*n2(x*.5+sd,b*2))*PI));return[c[0]+x*ca-y*sa,c[1]+x*sa+y*ca,c[2]-(bk?0:.13+cup*b*b-gr)+tw*x*b+.02*x*x*.1]},sh=(i,j)=>s0*(.66+.42*n2(j*1.7+sd,i*.18+sd))*(j%2?.86:1.06);
 for(let i=0;i<n;i++)for(let j=0;j<m;j++)S.quad(f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1),[sh(i,j),sh(i+1,j),sh(i+1,j+1),sh(i,j+1)],OUT);
 for(const j of[0,m])for(let i=0;i<n;i++)S.quad(f(i,j),f(i+1,j),f(i+1,j,1),f(i,j,1),s0*(j?.8:.4),[-sa*(j?1:-1),ca*(j?1:-1),0]);for(const i of[0,n])for(let j=0;j<m;j++)S.quad(f(i,j),f(i,j+1),f(i,j+1,1),f(i,j,1),s0*.55,[i?1:-1,0,0]);
 for(const[x,l0]of o.splits||[]){for(let k=0;k<5;k++){const y=(v)=>.1*h*n2(v*2+sd,1),A=x+l0*k/5,B=x+l0*(k+1)/5,W=.03*(1-k/5),W2=.03*(1-(k+1)/5),q=(X,Y)=>[c[0]+X*ca-Y*sa,c[1]+X*sa+Y*ca,c[2]-.165];S.quad(q(A,y(A)-W),q(B,y(B)-W2),q(B,y(B)+W2),q(A,y(A)+W),.1,OUT)}}
 const nails=[],rust=new Soup();for(const[x,y]of o.nails||[]){const X=c[0]+x*ca-y*sa,Y=c[1]+x*sa+y*ca,g=put(new T.SphereGeometry(.075,7,4),X,Y,c[2]-.17,R.r(-.4,.4),R.r(-.4,.4),0,[1,1,.55]);nails.push(g);rust.quad([X-.05,Y,c[2]-.168],[X+.05,Y,c[2]-.168],[X+.025,Y-h*.42,c[2]-.168],[X-.02,Y-h*.45,c[2]-.168],[.5,.5,.85,.85],OUT)}
 return{wood:S.geo(),nails,rust:rust.geo()}}
// cut a list of geometries into pieces under the 8k triangle budget, left to right
export function pieces(m,id,list,o){list=list.flat(9).filter(Boolean);const mid=g=>{g.computeBoundingBox();return(g.boundingBox.min.x+g.boundingBox.max.x)/2},tri=g=>(g.index?g.index.count:g.attributes.position.count)/3;const q=list.map(g=>[mid(g),g]).sort((a,b)=>a[0]-b[0]);let cur=[],t=0,i=0;const flush=()=>{if(cur.length)m.piece(id+(i++),'Root',P.J(cur),{ao:false,shape:'Block',...o});cur=[];t=0};for(const[,g]of q){const c=tri(g);if(t+c>7800)flush();cur.push(g);t+=c}flush()}
