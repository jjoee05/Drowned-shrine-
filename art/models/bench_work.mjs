// WHAT IS BEING CARVED, and what comes off it. Owner: bench. In studs, work axis = X, origin on the axis at the middle of the lathe.
// The wand runs from x=1.4 (handle, CarveSim x=0) to x=-1.8 (tip, CarveSim x=1). Stock radius (CarveSim edge=1) = R0 = .2. Pieces with slot 'wood' take the wood's colour, slot 'raw' the bark's.
// Whole blanks to swap: bench_blank_square, _round, _rough, _finished. Always there: bench_blank_spool (the cord's end) and bench_blank_tail.
// For the live game: bench_cell_raw / bench_cell_cut, one slice of 64 (.05 long, radius .2): scale Y and Z to the radius the chisel left. bench_cell_paper is birch bark.
// To lay on: bench_knot (origin on the axis, sticks out along +Y), bench_crack (the same), bench_shaving_a/b/c (long curls), bench_chip_a/b/c, bench_dust, bench_drift (the heap under the bed).
import * as L from './bench_lib.mjs';
const {T,V,J,ok,put,merge,surf,limb,rod,ball,lat,tor,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,fbm,n2,tone,TAU,n3,block,timber,probe,marks,diet,turned,split,grain,fix,strip}=L;
const S={pack:'bench'};export const R0=.2;
// CarveSim.shape for one fair wand (no knots). If CarveSim changes, this only affects the still pictures: the live cells follow the real thing.
const bump=(x,a,w)=>{const d=abs(x-a)/w;return d>=1?0:.5+.5*cos(d*PI)},sm=(a,b,x)=>ss(a,b,x);
const SW=[[.44,.06,.13],[.585,.055,-.075],[.73,.062,.12],[.885,.05,-.05]];
export const shape=x=>{let b=x<.05?.45+.3*sm(0,.05,x):x<.3?.62+.13*bump(x,.05,.06)+.1*bump(x,.19,.1):.62-.14*sm(.3,.42,x)-.24*sm(.42,1,x);b+=.17*bump(x,.31,.032);for(const[a,w,h]of SW)b+=h*bump(x,a,w)*(1.1-x*.45);return cl(b,.13,.86)};
const wx=u=>1.4-u*3.2,ux=x=>(1.4-x)/3.2;
export default k=>{const out=[];const R=rng(88);const mk=(n,h)=>k.model(n,{height:h,...S}).bone('Root',null,[0,0,0]);
 const wood={slot:'wood',color:'#dcb988',mat:'Wood',shape:'Cylinder',ao:false},raw={slot:'raw',color:'#8b6a48',mat:'Wood',shape:'Cylinder',ao:false};
 const chalk={color:'#e9e4d6',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false},dark={color:'#2a1a10',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false};
 const gr=(o={})=>L.woody({ax:'x',f:16,py:.05,pz:.03,sd:3,wob:1.3,run:.7,k:.62,...o});
 const lay=(rf,x0,x1,n,seg,o={})=>{const xs=Array.from({length:n+1},(_,i)=>lerp(x0,x1,i/n));const g=surf((a,t)=>{const x=xs[Math.round(t*n)],q=a*TAU,r=rf(x,q);return[x,cos(q)*r,sin(q)*r]},seg,n,true);const caps=[x0,x1].map(x=>{const c=new T.CircleGeometry(1,seg),p=c.attributes.position;for(let i=0;i<p.count;i++){const a=p.getX(i),b=p.getY(i),l=hypot(a,b),q=Math.atan2(b,a);if(l<.01)p.setXYZ(i,x,0,0);else{const r=rf(x,q);p.setXYZ(i,x,cos(q)*r,sin(q)*r)}}c.computeVertexNormals();return c});return tone(J(g,caps),o.sh||gr(o))};
 {// ---- square billet: riven, then sawn. Saw marks cross the faces; the chalk line runs down it, with ticks for grip and beads
  const m=mk('bench_blank_square',.4);const g=block(3.3,.385,.37,[44,5,5],.022,{fn:(x,y,z)=>[x,y+.009*sin(x*1.5)+.008*(n3(x*3,y*9,z*9)-.5)+.0025*sin(x*70+y*9),z+.008*cos(x*1.2)+.0025*sin(x*70+y*9)]});g.translate(-.25,0,0);
  m.piece('billet','Root',tone(g,(x,y,z)=>gr({f:9,py:.3,pz:-.2,kn:[[.35,-.05,.07],[-1.1,.04,.05]]})(x,y,z)*(1-.12*(.5+.5*sin(x*70+y*9)))),{...wood});
  const af=probe(g,'z'),at=probe(g,'y'),c=marks(af,'z',.004),t=marks(at,'y',.004);for(const q of[c,t]){q.line(1.38,.01,PI,3.24,.0085,q==c?3:5,{n:60,jit:.02,even:true});for(const u of[0,.05,.31,.44,.73,1])q.line(wx(u),-.075,PI/2,.15,.007,u*9,{n:3,jit:.05,even:true})}c.line(1.26,-.12,.9,.08,.006,1,{n:2,even:true});c.line(1.31,-.12,2.2,.08,.006,1,{n:2,even:true});
  m.piece('chalk','Root',J(c.geo(),t.geo()),chalk);const d=marks(af,'z',.003),e=marks(at,'y',.003);for(let i=0;i<20;i++){d.line(R.r(-1.85,1),R.r(-.15,.15),R.r(-.03,.03),R.r(.2,.8),.0025,i,{n:5,jit:.05});e.line(R.r(-1.85,1),R.r(-.15,.15),R.r(-.03,.03),R.r(.2,.8),.0025,i,{n:5,jit:.05})}m.piece('scars','Root',J(d.geo(),e.geo()),dark);out.push(diet(m,{e:.003,cw:.04},{chalk:false,scars:false}))}
 {// ---- rounded: drawknife flats, long and a little hollow, bark left in two places, chalk still on
  const m=mk('bench_blank_round',.4);const N=11,off=Array.from({length:N},(_,i)=>[R.r(.93,1.02),R.r(0,9)]),rf=(x,q)=>{const a=((q/TAU*N)%N+N)%N,i=floor(a),f=(a-i-.5)*TAU/N,[o,s]=off[i];return R0*o*cos(PI/N)/cos(f)*(1+.05*(n2(x*2.2+s,s)-.5))*(1-.06*ss(.75,1,n2(x*1.3+s*2,s+4)))};
  const g=lay(rf,1.42,-1.86,46,44,{f:13,sd:5});const bk=(x,y,z)=>ss(.6,.7,n2(x*.9+4,Math.atan2(z,y)*1.1+3));m.piece('stock','Root',tone(g,(x,y,z)=>lerp(1,.45+.2*fbm(x*8,y*30+z*30,2),bk(x,y,z))),{...wood});
  const af=probe(g,'z'),at=probe(g,'y'),c=marks(af,'z',.005),t=marks(at,'y',.005);for(const q of[c,t]){q.line(1.38,0,PI,3.2,.008,5,{n:60,jit:.03,even:true});for(const u of[.05,.31,.44,.73])q.line(wx(u),-.07,PI/2,.14,.0065,u*9,{n:3,jit:.05,even:true})}m.piece('chalk','Root',J(c.geo(),t.geo()),chalk);out.push(diet(m,{e:.0032,cw:.045},{chalk:false}))}
 {// ---- roughed: the shape is in there, ringed by the gouge; torn fibre round one knot, a rag of bark at the tail
  const m=mk('bench_blank_rough',.4);const rf=(x,q)=>{const u=cl(ux(x));return R0*(min(.95,shape(u)*.92+.16)+.024*abs(((x*9+q/TAU*1)%1+1)%1*2-1)+.05*exp(-(((u-.52)/.018)**2))*max(0,cos(q-3.6)))*(1+.02*(n2(q*3,x*9)-.5))};
  const g=lay(rf,1.42,-1.86,112,16,{f:11,sd:4,k:.42});m.piece('stock','Root',tone(g,(x,y,z)=>lerp(.72,1.08,abs(((x*9)%1+1)%1*2-1))*lerp(1,.45,exp(-(((ux(x)-.52)/.016)**2))*max(0,cos(Math.atan2(z,y)-3.6)))),{...wood});out.push(diet(m,{e:.004,cw:.1}))}
 {// ---- finished: burnished with a handful of its own shavings. Beads crisp, three burnt lines made with a wire
  const m=mk('bench_blank_finished',.4);const G=[.27,.35,.475],rf=(x)=>{const u=cl(ux(x));let r=shape(u)*R0;for(const a of G)r-=.006*exp(-(((u-a)/.0032)**2));return max(.012,r)};
  const xs=L.rings(x=>rf(-x),-1.42,1.86,130).map(x=>-x),g=surf((a,t)=>{const x=xs[Math.round(t*130)],q=a*TAU,r=rf(x);return[x,cos(q)*r,sin(q)*r]},20,130,true);
  m.piece('stock','Root',tone(fix(g),(x,y,z)=>1.05*gr({f:11,sd:6,k:.42})(x,y,z)*(1-.72*max(...G.map(a=>exp(-(((ux(x)-a)/.004)**2)))))),{...wood,refl:.03});out.push(diet(m,{e:.0016,cw:.05}))}
 {// ---- the spool the cord bites on, black from it, and the nub at the far centre
  const m=mk('bench_blank_spool',.5);const g=turned([[.0,1.40],[.15,1.41],[.17,1.45],[.225,1.49],[.24,1.53],[.21,1.57],[.2,1.72],[.21,1.87],[.24,1.91],[.23,1.96],[.17,2.0],[.12,2.05],[.03,2.06]],{seg:18,n:34,f:11,sd:3,k:.6,wear:(x,y,z)=>lerp(1,.42,exp(-(((y-1.72)/.12)**4)))});m.piece('spool','Root',put(g,0,0,0,0,0,-PI/2),{...wood});out.push(diet(m,{e:.003,cw:.06}));
  const t=mk('bench_blank_tail',.3);t.piece('nub','Root',lay((x)=>x>-1.88?.03+.06*ss(-1.8,-1.88,x):.09,-1.79,-1.96,8,12,{f:12}),{...wood});out.push(t)}
 {// ---- cells for the live game
  const cell=(n,opt,seg,rf,sh)=>{const m=mk(n,.4),h=.0262;const g=surf((a,t)=>{const j=Math.round(t*3),q=a*TAU,x=[-h,-h*.55,h*.55,h][j],r=rf(q)*(j%3?1:.965);return[x,cos(q)*r,sin(q)*r]},seg,3,true);const c=[-1,1].map(s=>{const d=new T.CircleGeometry(1,seg),p=d.attributes.position;for(let i=0;i<p.count;i++){const l=hypot(p.getX(i),p.getY(i)),q=Math.atan2(p.getY(i),p.getX(i)),r=l<.01?0:rf(q)*.965;p.setXYZ(i,s*h,cos(q)*r,sin(q)*r)}d.computeVertexNormals();return d});m.piece('slice','Root',tone(J(g,c),(x,y,z)=>sh(Math.atan2(z,y),hypot(y,z))),opt);out.push(m)};
  const ln=(q,a,w)=>exp(-((((q-a+PI*3)%TAU-PI)/w)**2));
  cell('bench_cell_cut',{...wood},18,()=>R0,(q,r)=>(r<R0*.9?.7:1)*(1-.55*max(ln(q,.4,.1),ln(q,1.5,.16),ln(q,2.9,.09),ln(q,4.1,.2),ln(q,5.3,.1)))*(.9+.14*cos(q*2+1)));
  cell('bench_cell_raw',{...raw},18,q=>R0*(1.0+.03*cos(q*5+.4)+.02*cos(q*9)),(q,r)=>(r<R0*.9?1:lerp(.55,1.1,.5+.5*cos(q*5+.4))*(1-.5*max(ln(q,.9,.12),ln(q,3.2,.2),ln(q,5,.1)))));
  cell('bench_cell_paper',{color:'#eee6d4',mat:'SmoothPlastic',shape:'Cylinder',ao:false},18,q=>R0*(1.02+.012*cos(q*4)),(q,r)=>r<R0*.9?.8:1-.75*max(ln(q,.7,.12),ln(q,2.6,.2),ln(q,4.6,.14)))}
 {// ---- knot: a boss of end grain with its rings, dark at the heart; crack: a real wedge of darkness with lifted lips
  const m=mk('bench_knot',.3);const g=surf((u,v)=>{const q=u*TAU,r=v*.105*(1+.1*sin(q*3+1)),h=.2-.02+.052*(1-ss(.35,1,v))+.006*cos(v*22);return[cos(q)*r*1.35,h-r*r*2.2*abs(sin(q)),sin(q)*r]},16,9,true);m.piece('eye','Root',tone(fix(g),(x,y,z)=>{const d=hypot(x/1.35,z)/.105;return lerp(.3,1,ss(0,.55,d))*lerp(.62,1,.5+.5*cos(d*22))*lerp(1,.6,ss(.8,1,d))}),{slot:'raw',color:'#8b6a48',mat:'Wood',shape:'Ball',ao:false,shadow:false});out.push(m);
  const c=mk('bench_crack',.3),P=[];for(let i=0;i<=12;i++){const t=i/12;P.push([(t-.5)*.5,.5*(n2(i*.9,3)-.5)+(t-.5)*.5,.02*sin(PI*(.04+.92*t))])}const p=[];for(let i=0;i<12;i++){const[a,b]=[P[i],P[i+1]],q=(x,an,w,l)=>[x,cos(an+w)*(.2+l),sin(an+w)*(.2+l)];for(const s of[-1,1]){const A=q(a[0],a[1],0,.0045),B=q(b[0],b[1],0,.0045),C=q(a[0],a[1],s*a[2]*5,.0045),D=q(b[0],b[1],s*b[2]*5,.0045);s>0?p.push(...A,...B,...C,...C,...B,...D):p.push(...A,...C,...B,...B,...C,...D)}}
  const cg=new T.BufferGeometry();cg.setAttribute('position',new T.Float32BufferAttribute(p,3));cg.computeVertexNormals();c.piece('dark','Root',L.twoSided(cg),{color:'#120905',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  c.piece('lips','Root',J([-1,1].map(s=>limb(P.map(([x,a,w])=>[x,cos(a+s*(w*5+.05))*.203,sin(a+s*(w*5+.05))*.203]),t=>.011*sin(PI*(.05+.9*t)),18,5))),{slot:'wood',color:'#dcb988',mat:'Wood',shape:'Block',shadow:false});out.push(c)}
 // ---- shavings. A curl is a ribbon wound off the tool: tight where the cut began, opening as it goes, one edge feathered
 const curl=(turns,r0,r1,len,w,sd,n,cup=1)=>{const pts=[];for(let i=0;i<=n;i++){const t=i/n,a=t*turns*TAU+sd,r=lerp(r0,r1,t**.8)*(1+.12*sin(a*.7+sd)),x=(t-.5)*len+.04*sin(a*.5+sd),ww=w*ss(0,.06,t)*ss(1.02,.9,t)*(.85+.3*n2(t*20+sd,sd));pts.push({p:[x,cos(a)*r,sin(a)*r],w:[ww,.0,ww*.25*sin(a)],c:[0,cos(a),sin(a)]})}return strip(pts,cup?.012:0)};
 const sco={slot:'wood',color:'#e6c799',mat:'Wood',shape:'Ball',ao:false,shadow:false},cs=(g,sd=1)=>tone(g,(x,y,z)=>lerp(.62,1.08,n2(x*26+sd,1))*lerp(.7,1,ss(.02,.09,hypot(y,z))));
 [['a',4.2,.05,.13,.9,.075,1],['b',2.6,.09,.17,.55,.1,4],['c',6.5,.035,.075,1.15,.045,8]].forEach(([n,t,a,b,l,w,s])=>{const m=mk('bench_shaving_'+n,.3);const g=cs(curl(t,a,b,l,w,s,Math.round(t*13)),s);g.translate(0,b*.9,0);m.piece('curl','Root',g,sco);out.push(m)});
 const chip=(l,w,b,sd)=>{const pts=[];for(let i=0;i<=5;i++){const t=i/5;pts.push({p:[(t-.5)*l,b*sin(t*PI)+.006,0],w:[.02*(n2(t*9,sd)-.5),0,w*(.5+.6*sin(PI*(.1+.8*t)))],c:[0,1,0]})}return cs(strip(pts,.01),sd)};
 [['a',.2,.05,.05],['b',.13,.035,.012],['c',.28,.03,.09]].forEach(([n,l,w,b],i)=>{const m=mk('bench_chip_'+n,.1);m.piece('chip','Root',chip(l,w,b,i+2),sco);out.push(m)});
 {const m=mk('bench_dust',.05);const N=14,g=surf((u,v)=>{const q=u*TAU,r=v*.55*(.7+.55*fbm(cos(q)*2+3,sin(q)*2+3,2));return[cos(q)*r*1.3,.05*(1-ss(0,1,v))*(.6+.8*n2(cos(q)*r*14+9,sin(q)*r*14))+.004,sin(q)*r]},22,7,true);const fl=[];for(let i=0;i<34;i++){const a=R.r(0,TAU),r=R.r(.1,.85)**.8*.8;fl.push(put(chip(R.r(.02,.05),.012,.006,i),cos(a)*r*1.2,.005,sin(a)*r,0,R.r(0,6),0))}
  m.piece('dust','Root',J(tone(fix(g),(x,y,z)=>lerp(.7,1.05,n2(x*30,z*30))),fl),{...sco,color:'#d6b27e'});out.push(diet(m,{e:.004,cw:.08}))}
 {// ---- the drift under the bed: a season of it, trodden flat in front, fresh curls on top
  const m=mk('bench_drift',.6);const H=(x,z)=>.62*exp(-(((x+.2)/1.25)**2)-((z/.62)**2))*(.75+.5*fbm(x*2,z*2,2))+.3*exp(-(((x-1.5)/.6)**2)-(((z-.25)/.45)**2))+.05*fbm(x*6,z*6,2)*exp(-((x/2.3)**4)-((z/1.1)**4));
  const NX=40,NZ=18;const g=surf((u,v)=>{const x=lerp(-2.7,2.7,u),z=lerp(-1.35,1.35,v);return[x,H(x,z)*1.1-.085+.05*(fbm(x*5+3,z*5,2)-.5),z]},NX,NZ);m.piece('heap','Root',tone(fix(ok(g.toNonIndexed())),(x,y,z)=>lerp(.35,.95,fbm(x*9,z*9,2))*lerp(.7,1,ss(0,.4,y))),{...sco,color:'#8f6c45'});
  const lo=[[],[]];for(let i=0;i<38;i++){const a=R.r(0,TAU),r=R()**.7,x=cos(a)*r*2.1-.1,z=sin(a)*r*.95,t=R.r(1.3,3.4),b=R.r(.07,.15),g=cs(curl(t,b*.5,b,R.r(.2,.7),R.r(.04,.085),i,Math.round(t*8),0),i);lo[i%2].push(put(g,x,H(x,z)+b*.45-.02,z,R.r(-.4,.4),R.r(0,TAU),R.r(-.4,.4)))}
  for(let i=0;i<110;i++){const a=R.r(0,TAU),r=R()**.6,x=cos(a)*r*2.9-.1,z=sin(a)*r*1.45;lo[i%2].push(put(chip(R.r(.07,.2),R.r(.018,.04),R.r(.01,.05),i),x,max(0,H(x,z)-.02),z,R.r(-.25,.25),R.r(0,6),R.r(-.25,.25)))}
  lo.forEach((l,i)=>m.piece('curls'+i,'Root',ok(merge(l)),{...sco,color:['#e9cda0','#cfa871'][i]}));out.push(diet(m,{e:.016,cw:.09},{curls0:{e:.006,cw:.12},curls1:{e:.006,cw:.12}}))}
 return out};
