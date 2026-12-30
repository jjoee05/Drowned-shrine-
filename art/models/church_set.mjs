// St Bride's-under-Water: the stone, wood and pipes of the drowned church (owner: home, church builder). Used by world/Area_church.luau.
// Origin: y=0 is the WATER LINE (floors are at -2), so the stain of the high tide is baked in the right place. -Z looks INTO the church.
// church_wall / _wall_b aisle bay 14 wide · church_arch / _arch_b arcade bay 14 wide · church_pier · church_clere / _clere_b · church_west portal and rose · church_east great window
// church_truss · church_pew · church_saint (feet at 0) · church_organ · church_buttress. slots: stone weed glass1 glass2 glass3 wood pipe gilt
import {noise} from './_nature.mjs';
import {dress} from './_photo.mjs';
export default k=>{const{T,V,rng,merge,put,shade,lerp,ss,sin,cos,PI,min,max,abs,sqrt,surf,ball,cyl,lathe,tube,deform}=k;const out=[];
 const start=(n,h)=>{const m=k.model(n,{height:h,pack:'church'});m.bone('Root',null,[0,0,0]);out.push(m);return m};
 const STONE={color:'#8b948f',slot:'stone',mat:'Limestone',shape:'Block'},SH=['#1d3f66','#5e1a20','#6b4a16'];
 const tone=(g,v)=>shade(g,()=>v);
 // the tide's mark: black below, slimed to a wandering line, dry and pale above; dirt runs down from the top
 const tide=g=>shade(g,(x,y,z)=>{const l=2.3+.7*noise(x*.35,0,z*.35)+.25*noise(x*1.7,1,z);return lerp(lerp(.3,.46,ss(-2,.6,y)),lerp(.84,1,.5+.5*noise(x*.5,y*.16,z*.5)),ss(l-.7,l+.5,y))});
 const block=(R,w,h,d,j=.07)=>{const g=new T.BoxGeometry(w,h,d);const s=R()*99;return tone(deform(g.toNonIndexed(),(x,y,z)=>[x+j*noise(x*3+s,y*3,z*3),y+j*noise(x*3,y*3+s,z*3+5),z+j*1.5*noise(x*3+9,y*3,z*3+s)]),R.r(.76,1))};
 const fl=g=>k.flat(g);
 const arcX=(a,ys)=>y=>y<=ys?a:(y-ys<a*1.732?sqrt(max(0,4*a*a-(y-ys)**2))-a:0); // half width of a pointed opening
 // coursed wall with openings: o={w,y0,y1,d,top?:x=>y,open:[{x,hw:y=>half,lo}],R,c}
 const wall=o=>{const{w,y0,d,R}=o,g=[],top=o.top||(()=>o.y1);let y=y0,row=0;while(y<o.y1-.2){const h=min(R.r(1.15,1.6),o.y1-y),ym=y+h/2;let cuts=[[-w/2,w/2]];
   for(const q of o.open||[]){const a=ym>=q.lo?q.hw(ym):0;if(a>.05)cuts=cuts.flatMap(([l,r])=>{const s=[];if(q.x-a>l+.05)s.push([l,min(r,q.x-a)]);if(q.x+a<r-.05)s.push([max(l,q.x+a),r]);return s})}
   for(const[l,r]of cuts){let x=l+(0),first=row%2;while(x<r-.02){let bw=R.r(1.7,2.9)*(first?.55:1);first=0;if(r-x-bw<.8)bw=r-x;const xm=x+bw/2;if(ym<top(xm)){g.push(put(block(R,bw-.07,h-.07,d+R.r(-.12,.14)),xm,ym,R.r(-.05,.05)));if(ym+h<top(xm))g.push(tone(put(new T.BoxGeometry(bw+.02,h+.02,d-.3),xm,ym,0),.4))}x+=bw}}
   y+=h;row++}return fl(merge(g))};
 // stones along a curve, for arches and rings
 const along=(R,pts,t,d,n,z=0,miss=()=>false)=>{const c=new T.CatmullRomCurve3(pts.map(p=>V(p[0],p[1],0)),false,'catmullrom',.1),L=c.getLength(),g=[];for(let i=0;i<n;i++){const u=(i+.5)/n;if(miss(u))continue;const q=c.getPointAt(u),e=c.getTangentAt(u);g.push(put(block(R,L/n*.985,t*R.r(.95,1.05),d*R.r(.97,1.03),.05),q.x,q.y,z,0,0,Math.atan2(e.y,e.x)))}return fl(merge(g))};
 const head=(a,ys,off=0,x0=0,foot=null)=>{const p=[];if(foot!=null)p.push([x0-a-off,foot]);for(let i=0;i<=6;i++){const q=PI-(PI/3)*i/6;p.push([x0+a+cos(q)*(2*a+off),ys+sin(q)*(2*a+off)])}for(let i=5;i>=0;i--){const q=PI-(PI/3)*i/6;p.push([x0-a-cos(q)*(2*a+off),ys+sin(q)*(2*a+off)])}if(foot!=null)p.push([x0+a+off,foot]);return p};
 // thin carved bars: polyline of square rods
 const bars=(R,pts,t,d,keep=1)=>{const g=[];for(let i=1;i<pts.length;i++){if(R()>keep)continue;const[a,b]=[pts[i-1],pts[i]],dx=b[0]-a[0],dy=b[1]-a[1],L=Math.hypot(dx,dy);if(L<.02)continue;g.push(put(new T.CylinderGeometry(t*.72,t*.72,L+t*.6,4,1).rotateY(PI/4).scale(1,1,d/t),(a[0]+b[0])/2,(a[1]+b[1])/2,0,0,0,Math.atan2(dy,dx)-PI/2))}return g};
 const ring=(x,y,r,n=18,a0=0,a1=2*PI)=>Array.from({length:n+1},(_,i)=>[x+cos(a0+(a1-a0)*i/n)*r,y+sin(a0+(a1-a0)*i/n)*r]);
 // what is left of the glass. inside(x,y)=true where glass was; keep(x,y)=chance
 const shards=(R,m,x0,x1,y0,y1,inside,keep,cell=.8,z=0)=>{const g=[[],[],[]],nx=Math.round((x1-x0)/cell),ny=Math.round((y1-y0)/(cell*1.2)),P=[];for(let j=0;j<=ny;j++)for(let i=0;i<=nx;i++)P.push([x0+(x1-x0)*i/nx+R.r(-.3,.3)*cell,y0+(y1-y0)*j/ny+R.r(-.32,.32)*cell]);
  for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){const a=j*(nx+1)+i,q=[P[a],P[a+1],P[a+nx+2],P[a+nx+1]],f=R()<.5;for(const t of f?[[0,1,2],[0,2,3]]:[[0,1,3],[1,2,3]]){const v=t.map(n=>q[n]),X=(v[0][0]+v[1][0]+v[2][0])/3,Y=(v[0][1]+v[1][1]+v[2][1])/3;
   if(!v.every(n=>inside(n[0],n[1]))||R()>keep(X,Y))continue;const G=k.extrude(v.map(n=>[lerp(X,n[0],.9)-X,lerp(Y,n[1],.9)-Y]),.07,0);g[max(0,min(2,(noise(X*.8,Y*.8,3)*2.4+1.5+R.r(-.6,.6))|0))].push(tone(put(G,X,Y,z,R.r(-.04,.04),R.r(-.04,.04)),R.r(.4,1)))}}
  g.forEach((q,i)=>q.length&&m.piece('glass'+(i+1),'Root',merge(q),{color:SH[i],slot:'glass'+(i+1),mat:'Neon',trans:.3,shape:'Block',shadow:false,ao:false}))};
 // rags of weed hanging at the tide mark. list of [x,z,normal angle,length]
 const weed=(R,L,y=1.7)=>merge(L.map(([x,z,a,l])=>{const n=[];for(let i=0;i<4;i++){const w=R.r(.16,.34),q=l*R.r(.5,1.1),o=R.r(-.55,.55),dy=R.r(-.4,.4);n.push(surf((u,v)=>[(u-.5)*w*(1-.7*v)+o+.12*sin(v*7+i),y+dy-q*v,-.06-.13*sin(v*PI)-.03*sin(u*PI)],2,5))}
   const g=merge(n.flatMap(q=>[q,k.mirror(k.mirror(q)).scale(1,1,1)]));return put(shade(g,(X,Y)=>lerp(.5,1,ss(y-l,y+.3,Y))),x,0,z,0,a,0)}));
 const WEED={color:'#4d5f3a',slot:'weed',mat:'Grass',shape:'Block',shadow:false};
 for(const b of[0,1]){const R=rng(31+b),m=start(b?'church_wall_b':'church_wall',18);const hw=arcX(3,9.2),top=b?(x=>lerp(17.4,6.4,ss(-3.5,4,x))+1.5*noise(x*.6,3,0)):null;
  const g=[wall({w:14,y0:-6,y1:17,d:2.3,R,top,open:[{x:0,hw,lo:4.6}]}),along(R,head(3,9.2,.42,0,4.6),.8,2.9,b?19:19,0,u=>b&&u>.5)];
  g.push(fl(put(block(R,7.6,.7,3.3),0,4.3,0)));if(!b)for(const[y,d]of[[15.8,3],[3.1,2.8]])g.push(...[0,1,2,3,4].map(i=>fl(put(block(R,2.76,.55,d,.05),-5.6+i*2.8,y,0))));
  for(const s of[-1,1]){if(b&&s>0){g.push(put(cyl(.42,.46,8,8),7,1.5,-1.3));continue}g.push(put(cyl(.42,.46,15,8),s*7,4.6,-1.3),put(lathe([[.44,0],[.5,.25],[.42,.4],[.8,1.1],[.85,1.4],[0,1.4]],8),s*7,12,-1.3))}
  if(b)for(let i=0;i<9;i++)g.push(fl(put(block(R,R.r(1,2),R.r(.8,1.2),R.r(1,1.7)),R.r(-1,6.5),R.r(-1.9,-.5),R.r(-3.4,-1.6),R()*.6,R()*3,R()*.5)));
  m.piece('stone','Root',tide(merge(g)),STONE);
  const t=[...bars(R,[[0,4.6],[0,6.4],[0,8.4],...(b?[]:[[0,10]])],.34,.6),...bars(R,head(1.5,8.6,-.1,-1.5),.26,.5),...(b?bars(R,head(1.5,8.6,-.1,1.5).slice(0,4),.26,.5):[...bars(R,head(1.5,8.6,-.1,1.5),.26,.5),...bars(R,ring(0,11.9,1),.26,.5)])];
  if(!b)for(let i=0;i<4;i++)t.push(...bars(R,ring(cos(i*PI/2+.78)*.5,11.9+sin(i*PI/2+.78)*.5,.44,8),.14,.3));m.piece('tracery','Root',fl(merge(t)),{...STONE,color:'#9aa29b'});
  shards(R,m,-3,3,4.7,14,(x,y)=>abs(x)<hw(y)-.15&&abs(x)>.2&&(!b||x<0),(x,y)=>b?.5:.18+.62*ss(6,12.5,y)+.3*ss(5.6,4.8,y));
  0&&m.piece('weed','Root',weed(R,[[-5.6,-1.3,0,2.6],[-3.4,-1.3,0,1.8],[-.6,-1.3,0,2.3],[2.4,-1.3,0,1.7],[5.2,-1.3,0,2.8]]),WEED)}
 for(const b of[0,1]){const R=rng(41+b),m=start(b?'church_arch_b':'church_arch',20);const a=5.75,hw=arcX(a,8),top=b?(x=>x<-1?19.8+noise(x,1,1):6):null;
  const cut=u=>b&&u>.46;const g=[wall({w:14,y0:8,y1:20,d:2,R,top,open:[{x:0,hw:y=>hw(y)+.9,lo:0}]}),along(R,head(a,8,.62),1.1,2.5,19,0,cut),along(R,head(a,8,-.1),.55,1.3,23,0,cut)];
  if(!b)for(let i=0;i<5;i++)g.push(fl(put(block(R,2.76,.6,2.7,.05),-5.6+i*2.8,20,0)));m.piece('stone','Root',tide(merge(g)),STONE)}
 {const R=rng(51),m=start('church_pier',14);const g=[];const lobes=surf((u,v)=>{const q=u*2*PI,y=lerp(-3.6,6.2,v),r=(.98+.26*Math.pow(abs(cos(q*4/2)),.7)+.1*Math.pow(abs(sin(q*2)),6))*(1+.03*noise(q*2,y,1));return[cos(q)*r,y,sin(q)*r]},32,14,true);g.push(lobes);
  g.push(fl(put(block(R,3.4,1.5,3.4,.12),0,-2.6,0,0,.02)),put(lathe([[1.75,-1.9],[1.8,-1.6],[1.5,-1.4],[1.62,-1.15],[1.4,-.95],[1.2,-.8]],16),0,0,0),put(lathe([[1.24,6],[1.42,6.12],[1.42,6.3],[1.2,6.45],[1.3,6.9],[1.75,7.45],[1.8,7.55]],16),0,0,0),fl(put(block(R,3.2,.6,3.2,.08),0,7.8,0)));
  for(let i=0;i<12;i++){const q=i/12*2*PI;g.push(put(ball(.26,.42,.2,6,5),cos(q)*1.55,6.95+.12*(i%2),sin(q)*1.55,.5*sin(q),-q,-.5*cos(q)))}m.piece('stone','Root',tide(merge(g)),STONE);
  const W=[],B=[];for(let i=0;i<7;i++){const q=i*.9+R.r(-.2,.2);W.push([cos(q)*1.22,sin(q)*1.22,-q-PI/2,R.r(1.4,2.8)])}0&&m.piece('weed','Root',weed(R,W,2),WEED);
  for(let i=0;i<26;i++){const q=R()*6.28,s=R.r(.08,.17);B.push(put(new T.ConeGeometry(s,s*1.1,5),cos(q)*1.24,R.r(-.4,1.3),sin(q)*1.24,0,0,0))}m.piece('barnacles','Root',merge(B),{color:'#b9bdb0',mat:'Limestone',shape:'Block',shadow:false})}
 for(const b of[0,1]){const R=rng(61+b),m=start(b?'church_clere_b':'church_clere',34);const hw=arcX(2.2,26),top=b?(x=>24+4*ss(1,-7,x)+3*ss(4,7,x)+1.4*noise(x*.7,2,0)):null;
  const g=[wall({w:14,y0:20.3,y1:32.6,d:1.9,R,top,open:[{x:0,hw,lo:22.6}]}),along(R,head(2.2,26,.35,0,22.6),.62,2.4,17,0,u=>b&&u>.25&&u<.8)];if(!b)for(let i=0;i<5;i++)g.push(fl(put(block(R,2.76,.7,2.8,.05),-5.6+i*2.8,32.9,0)));
  for(const s of[-1,1])g.push(put(cyl(.3,.34,b?5:11,8),s*7,b?23:26.4,-1.15),put(lathe([[0,-.9],[.2,-.6],[.5,0],[.5,.2],[0,.2]],8),s*7,20.9,-1.15));m.piece('stone','Root',tide(merge(g)),STONE);
  if(!b){m.piece('tracery','Root',fl(merge(bars(R,[[0,22.6],[0,26],[0,27.6]],.28,.5),bars(R,head(1.1,25.4,-.08,-1.1),.22,.4),bars(R,head(1.1,25.4,-.08,1.1),.22,.4),bars(R,ring(0,28.3,.62,12),.2,.4))),{...STONE,color:'#9aa29b'});shards(R,m,-2.2,2.2,22.7,29.6,(x,y)=>abs(x)<hw(y)-.1,(x,y)=>.1+.5*ss(24,28,y),.9)}}
 {const R=rng(71),m=start('church_west',46);const hw=arcX(5,6),r=5.6,cy=25;const rose=y=>sqrt(max(0,r*r-(y-cy)**2));
  const g=[wall({w:24,y0:-6,y1:46,d:2.4,R,top:x=>x<4?45.5-abs(x)*1.02+.6*noise(x,1,0):lerp(41.4,30,ss(4,8,x))+1.2*noise(x,2,0),open:[{x:0,hw,lo:-1.9},{x:0,hw:rose,lo:cy-r}]})];
  g.push(along(R,ring(0,cy,r+.35,28),.85,2.9,30),along(R,head(5,6,.38,0,-2.4),.75,2.5,27));for(let i=0;i<8;i++)g.push(fl(put(block(R,2.95,.6,2.75,.05),-10.4+i*2.97,17,.02)));
  for(const s of[-1,1])g.push(put(lathe([[.5,-2.4],[.5,-1.4],[.34,-1.2],[.34,5],[.55,5.6],[.6,6],[0,6]],8),s*4.9,0,1.05),put(lathe([[.5,-2.4],[.5,-1.4],[.34,-1.2],[.34,5],[.55,5.6],[.6,6],[0,6]],8),s*4.9,0,-1.05));m.piece('stone','Root',tide(merge(g)),STONE);
  const t=[];const gone=a=>a>4.9&&a<5.9;for(let i=0;i<12;i++){const a=i/12*2*PI;t.push(...bars(R,gone(a)?[[cos(a)*3.9,cy+sin(a)*3.9],[cos(a)*r,cy+sin(a)*r]]:[[cos(a)*1.3,cy+sin(a)*1.3],[cos(a)*3.4,cy+sin(a)*3.4],[cos(a)*r,cy+sin(a)*r]],.3,.6));const b=a+PI/12;if(!gone(b))t.push(...bars(R,ring(cos(b)*4.35,cy+sin(b)*4.35,1.05,10),.2,.45))}t.push(...bars(R,ring(0,cy,1.3,14),.34,.7),...bars(R,ring(0,cy,.55,8),.2,.4));
  m.piece('tracery','Root',fl(merge(t)),{...STONE,color:'#9aa29b'});shards(R,m,-r,r,cy-r,cy+r,(x,y)=>Math.hypot(x,y-cy)<r-.2,(x,y)=>{const a=(Math.atan2(y-cy,x)+2*PI)%(2*PI);return gone(a)?.08:.66},.95);
  0&&m.piece('weed','Root',weed(R,[[-10,-1.3,0,2.4],[-7.4,-1.3,0,2],[7,-1.3,0,2.4],[10,-1.3,0,1.8],[-8,1.4,PI,1.8]]),WEED)}
 {const R=rng(81),m=start('church_east',46);const a=8.4,ys=16,hw=arcX(a,ys);
  const g=[wall({w:24,y0:-6,y1:45,d:2.4,R,top:x=>45-abs(x+1)*1.05-3*ss(1,6,x)+noise(x,1,4),open:[{x:0,hw,lo:4.6}]}),along(R,head(a,ys,.45,0,4.6),.95,3,42),...[0,1,2,3,4,5,6].map(i=>fl(put(block(R,2.7,.8,3.4),-8.1+i*2.7,4.2,0)))];m.piece('stone','Root',tide(merge(g)),STONE);
  const t=[];const w=a*2/5;for(let i=0;i<4;i++){const x=-a+w*(i+1);t.push(...bars(R,i==3?[[x,4.6],[x,7.4]]:[[x,4.6],[x,8],[x,12],[x,16]],.42,.8))}
  for(let i=0;i<5;i++){const x=-a+w*(i+.5);if(i<3)t.push(...bars(R,head(w/2,15.4,-.05,x),.28,.6));else if(i==4)t.push(...bars(R,head(w/2,15.4,-.05,x).slice(6),.28,.6))}
  t.push(...bars(R,ring(0,23.4,3.5,24),.42,.8),...bars(R,ring(-4.9,19.8,1.45,14),.3,.6),...bars(R,ring(4.9,19.8,1.45,14,-.6,2.6),.3,.6));for(let i=0;i<6;i++){const q=i/6*2*PI+.52;t.push(...bars(R,ring(cos(q)*2.15,23.4+sin(q)*2.15,1.02,10),.22,.5))}
  m.piece('tracery','Root',fl(merge(t)),{...STONE,color:'#9aa29b'});
  shards(R,m,-a,a,4.8,30.4,(x,y)=>abs(x)<hw(y)-.2,(x,y)=>{const d=Math.hypot(x-2.6,y-10.5);return(.2+.62*ss(9,22,y)+.25*ss(-4,-8,x))*ss(4,7.5,d)},1.05)}
 {const m=start('church_truss',46),R=rng(91);const beam=(a,b,w,d)=>{const L=Math.hypot(b[0]-a[0],b[1]-a[1]);return put(k.rbox(w,L,d,.08),(a[0]+b[0])/2,(a[1]+b[1])/2,0,0,0,Math.atan2(b[1]-a[1],b[0]-a[0])-PI/2)};const g=[];
  for(const s of[-1,1]){g.push(beam([s*11.6,32.8],[s*.1,44.2],.9,1),beam([s*11.6,33.1],[s*6.6,33.1],.9,1.1),beam([s*6.7,33],[s*6.7,38],.8,.9),beam([s*11.2,28.6],[s*11.2,33],.7,.9));const p=[];for(let i=0;i<=6;i++){const q=i/6*PI/2;p.push([s*(11-4.4*(1-cos(q))),28.8+4*sin(q)])}for(let i=1;i<7;i++)g.push(beam(p[i-1],p[i],.55,.7));const r=[];for(let i=0;i<=6;i++){const q=i/6*PI/2;r.push([s*(6.6*cos(q)),33.4+6*sin(q)])}for(let i=1;i<7;i++)g.push(beam(r[i-1],r[i],.55,.7));g.push(put(ball(.55,.7,.55,8,6),s*6.7,32.2,0))}
  g.push(beam([-5,39.4],[5,39.4],.8,.9),beam([0,39.4],[0,44],.7,.7));m.piece('wood','Root',shade(merge(g),(x,y,z)=>.7+.3*noise(x,y*.6,z*2)),{color:'#4a4038',slot:'wood',mat:'Wood',shape:'Block'})}
 {const m=start('church_pew',4.4),R=rng(95);const g=[put(k.rbox(8,.22,1.5,.05),0,1.6,.1),put(k.rbox(8,2.1,.2,.05),0,2.75,.9,.12),put(k.rbox(8,.3,.42,.08),0,3.85,1.04),put(k.rbox(7.8,.2,.7,.04),0,3.1,1.35,-.3),put(k.rbox(7.8,1.4,.12,.03),0,.75,.72)];for(const s of[-1,1]){const p=[[-.9,0],[1.35,0],[1.2,1.6],[1.45,3.6],[1.1,4],[.7,3.6],[.55,2.1],[-.6,1.85],[-.95,1.4]];g.push(put(k.extrude(p.map(q=>[q[0],q[1]]),.32,.05),s*4,0,0,0,-PI/2),put(ball(.24,.5,.26,7,6),s*4,4.3,1.15),put(ball(.4,.2,.18,7,5),s*4,4.1,1.15))}
  m.piece('wood','Root',shade(merge(g),(x,y,z)=>lerp(.55,1,ss(0,3.4,y))*(.86+.14*noise(x*.8,y*5,z*5))),{color:'#5a4634',slot:'wood',mat:'Wood',shape:'Block'})}
 {const m=start('church_saint',7.6),R=rng(97);const robe=surf((u,v)=>{const q=u*2*PI,y=lerp(.2,5.1,v),r=lerp(.95,.62,ss(0,.8,v))*(1+.1*sin(q*8+y*.6)*(1-v*.6)+.05*sin(q*5))*(v>.9?lerp(1,.5,(v-.9)*10):1);return[cos(q)*r*1.05,y,sin(q)*r*.82]},36,12,true);
  const arm=s=>k.limb([[s*.66,4.6,0],[s*.95,3.7,-.35],[s*.12,3.75,-.95]],t=>lerp(.3,.2,t),8,7);const cowl=surf((u,v)=>{const q=(u-.5)*2*2.35+PI/2,y=lerp(4.7,6.7,v),r=.62*sqrt(max(.02,1-((y-5.75)/1.05)**2));return[cos(q)*r,y,sin(q)*r*1.05+.04]},16,10);
  const g=[robe,arm(1),arm(-1),cowl,put(cowl,0,.02,.03,0,0,0,[.94,.98,.94]),put(ball(.36,.48,.4,9,7),0,5.6,-.1,.25),put(k.rbox(.3,.8,.2,.08),0,4.15,-1.02,-.25),put(k.rbox(2.3,.35,1.9,.08),0,.05,0),put(lathe([[0,-1.7],[.3,-1.4],[.5,-.9],[1.1,-.2],[1.15,0]],8),0,0,.15),put(new T.TorusGeometry(.82,.07,5,20),0,5.9,.35)];for(let i=0;i<8;i++)g.push(put(cyl(.03,.03,.3,4),cos(i*.785)*.68,5.9+sin(i*.785)*.68,.35,0,0,i*.785+PI/2));
  m.piece('stone','Root',shade(merge(g),(x,y,z,nx,ny,nz)=>{const inHood=y>5.1&&y<6.4&&z<-.02&&Math.hypot(x,(y-5.7))<.42;return inHood?.3:lerp(.62,1,ss(-1,2.5,y+noise(x*2,1,z*2)))*(.85+.15*noise(x*2,y,z*2))}),{...STONE,color:'#a3a9a3',mat:'Marble'})}
 {const m=start('church_organ',24),R=rng(99);const g=[put(k.rbox(12.4,9,4.6,.12),0,-.6,.4),put(k.rbox(13,.6,5.2,.1),0,4,.4),put(k.rbox(13,.5,5.2,.1),0,1.3,.4)];for(let i=0;i<6;i++)g.push(put(k.rbox(1.6,2,.2,.06),-5+i*2,2.65,-2));
  for(const[x,h]of[[-5.9,17],[-2.2,13.4],[2.2,13.4],[5.9,15]]){g.push(put(k.rbox(.55,h-4,3.4,.06),x,4+(h-4)/2,.8),put(lathe([[.5,0],[.24,.5],[.5,1],[.1,1.9],[0,2.4]],8),x,h,.3))}g.push(put(k.rbox(12.4,9,.4,.05),0,8.6,2.4),put(k.rbox(4.2,.5,1.9,.08),0,2.1,-2.6),put(k.rbox(4.4,.35,1.2,.08),0,3.2,-2.3));
  m.piece('wood','Root',tide(merge(g)),{color:'#4c3a2c',slot:'wood',mat:'Wood',shape:'Block'});const p=[],gl=[];const pipe=(x,z,y,h,r,a=0,b=0)=>{p.push(put(merge(put(cyl(r,r,h,9),0,h/2+.7,0),put(cyl(r,r*.3,.7,9),0,.35,0)),x,y,z,b,0,a));gl.push(put(k.rbox(r*1.3,r*.9,.08,.02),x+ -a*1.4,y+1.1,z-r*.95,b,0,a))};
  for(let i=0;i<7;i++){const q=i-3;if(i!=5)pipe(q*.52,-.9+abs(q)*.12,4.3,8.6-abs(q)*.8,.24,i==4?-.16:0)}for(const s of[-1,1])for(let i=0;i<6;i++){if((s==1&&i==2)||(s==-1&&i==4))continue;const e=i<3?i:5-i;pipe(s*(2.6+i*.56),-.7,4.3,7.8+(s<0?e*2.1:e*1.2),.26,(s==1&&i==3)?-.09:0,(s==1&&i==4)?-.1:0)}
  m.piece('pipes','Root',shade(merge(p),(x,y,z)=>.62+.38*noise(x*3,y*.5,z)+.1),{color:'#8c918c',slot:'pipe',mat:'Metal',shape:'Block',refl:.06});m.piece('mouths','Root',merge(gl),{color:'#15181a',mat:'Slate',shape:'Block',shadow:false});
  const keys=[];for(let r=0;r<2;r++)for(let i=0;i<18;i++)if(R()>.12)keys.push(put(k.rbox(.17,.1,.6,.02),-1.6+i*.19,2.42+r*.32,-3+r*.5,R()<.15?.12:0));m.piece('keys','Root',merge(keys),{color:'#cfc8ae',mat:'SmoothPlastic',shape:'Block',shadow:false})}
 {const m=start('church_buttress',15),R=rng(101);const g=[];for(const[y0,y1,d]of[[-5,4,4.4],[4,10,3.2],[10,14,2]]){let y=y0;while(y<y1-.1){const h=min(1.4,y1-y);g.push(fl(put(block(R,2.3,h-.06,d),R.r(-.05,.05),y+h/2,d/2)));y+=h}g.push(fl(put(block(R,2.6,.35,1.8,.05),0,y1+.35,d-.75,.75)))}m.piece('stone','Root',tide(merge(g)),STONE)}
 // a dry stone: worn flags on two courses of ashlar. Origin = middle of the TOP. moss where nobody kneels
 const plinth=(name,seed,w,d,nx,nz)=>{const R=rng(seed),m=start(name,.3),g=[tone(put(k.rbox(w-.8,2.9,d-.8,.05),0,-1.62,0),.3)];
  for(let row=0;row<2;row++)for(const[L,D,sw]of[[w,d,0],[d,w,1]])for(const s of[-1,1]){const n=max(2,Math.round(L/(w>9?3.4:2.3)));let x=-L/2;for(let i=0;i<n;i++){const bw=i==n-1?L/2-x:L/n*R.r(.75,1.25);const q=k.rbox(bw-.09,1.02,.9,.13);const b=deform(q.index?q.toNonIndexed():q,(X,Y,Z)=>[X+.07*noise(X*2+x,Y*2,Z*2+seed),Y+.05*noise(X*2,Y*2+x,Z),Z+.09*noise(X*2,Y*2,Z*2+x)]);const f=lerp(.42,.8,row)*R.r(.8,1);const at=[x+bw/2,-2.05+row*1.08,s*(D/2-.42)+R.r(-.07,.07)];g.push(tone(sw?put(b,at[2],at[1],at[0],0,PI/2+R.r(-.03,.03)):put(b,...at,0,R.r(-.03,.03)),f));x+=bw}}
  const P=[];for(let j=0;j<=nz;j++)for(let i=0;i<=nx;i++){const e=i%nx&&1,f=j%nz&&1;P.push([-w/2+w*i/nx+R.r(-.24,.24)*(e?w/nx:.35),-d/2+d*j/nz+R.r(-.24,.24)*(f?d/nz:.35)])}
  const M=[];for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){const a=j*(nx+1)+i,q=[P[a],P[a+1],P[a+nx+2],P[a+nx+1]],X=q.reduce((t,v)=>t+v[0],0)/4,Z=q.reduce((t,v)=>t+v[1],0)/4;const n=[];q.forEach((v,t)=>{const o=q[(t+1)%4],pv=q[(t+3)%4],c=R.r(.08,.24);n.push([lerp(v[0],pv[0],c)-X,lerp(v[1],pv[1],c)-Z],[v[0]-X+(X-v[0])*.05,v[1]-Z+(Z-v[1])*.05],[lerp(v[0],o[0],c)-X,lerp(v[1],o[1],c)-Z])});const G=k.extrude(n.map(v=>[v[0]*.955,v[1]*.955]),.36,.07);const mid=1-min(1,Math.hypot(X/(w/2),Z/(d/2)));
   g.push(shade(put(G,X,-.27+R.r(-.05,.05)-.05*mid,Z,PI/2+R.r(-.018,.018),R.r(-.018,.018)),(x,y,z,nx_,ny)=>(ny>.8?1:.6)*lerp(.62,1,.5+.5*noise(x*.6,z*.6,seed))*lerp(.78,1,ss(0,.5,min(w/2-abs(x),d/2-abs(z))/1.2))));if(R()<.55){const v=q[R()*4|0],o=q[R()*4|0],t=R.r(.1,.4);M.push(put(k.ball(R.r(.1,.2),.07,R.r(.3,.8),6,3),lerp(v[0],o[0],t),-.05,lerp(v[1],o[1],t),0,Math.atan2(o[0]-v[0],o[1]-v[1])))}}
  for(let i=0;i<8;i++){const s=R()<.5?-1:1,e=R()<.5;M.push(put(k.ball(R.r(.5,1.1),R.r(.18,.4),.22,7,5),e?R.r(-.45,.45)*w:s*w*.5,R.r(-1.1,-.3),e?s*d*.5:R.r(-.45,.45)*d,0,e?0:PI/2))}
  m.piece('stone','Root',merge(g),{...STONE,color:'#6a726b'});m.piece('moss','Root',merge(M),{color:'#33402b',slot:'weed',mat:'Grass',shape:'Block',shadow:false})};
 plinth('church_stone',111,6.5,6,3,3);plinth('church_stone_b',117,6,7,2,3);plinth('church_altar',123,20,14,5,4);
 return dress(out)}
