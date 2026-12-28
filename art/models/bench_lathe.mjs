// THE POLE LATHE. Owner: bench. In studs. It stands in front of the bench and is bolted on to it: the first big thing the player buys.
// Work axis = X, 1.15 above the bed. Every model's origin is the point it is moved about, or where it sits:
// bench_bed (top of the bed, middle of the slot), bench_poppet_l / _r (bed top, slot centre; the point of the iron at y=1.15), bench_wedge (middle of its own length),
// bench_rest (middle of the bar's top edge), bench_treadle (its hinge line; the board is at -Z), bench_treadle_foot (floor under the hinge),
// bench_pole_1..6 (start of each length of the pole, running to -Z), bench_pole_butt, bench_sling, bench_cord_up / _down (top end, hangs 1 along -Y: scale Y), bench_cord_wrap (work axis).
import * as L from './bench_lib.mjs';
const {T,V,J,ok,put,merge,surf,limb,rod,ball,lat,lathe,tor,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,fbm,n2,tone,TAU,n3,block,timber,board,probe,marks,diet,turned,split,grain,rivet,ribbon,fix,IRON,STEEL}=L;
const S={pack:'bench'};
export default k=>{const out=[];const R=rng(1203);const mk=(n,h)=>k.model(n,{height:h,...S}).bone('Root',null,[0,0,0]);
 const peg=(x,y,z,r=.055,v=1,sd=1)=>put(tone(lat([[0,0],[r*.96,0],[r,.012],[r*.93,.06],[r*.5,.075],[0,.078]],9),(a,b,c)=>v*lerp(.75,1.05,n2(a*60+sd,c*60))),x,y,z,-PI/2,0,0); // peg head looking to -Z
 const bolt=(x,y,z,r=.06)=>[rivet(x,y,z,r,6)];
 {// ---- bed: two ash rails with a slot, polished by a hundred years of sliding poppets; splayed legs; iron straps back to the bench
  const m=mk('bench_bed',3);const rails=[-1,1].map(s=>put(timber(6.9,.56,.34,{n:62,m:6,f:5,sd:s+4,r:.045,rough:.022,py:.3,pz:s*.6,k:.45,v:s<0?1:.86,
   warp:(x,y,z)=>[x,y-(y>.2?.03*exp(-((x/2.2)**2))+.012*ss(.1,0,abs(abs(x)-2.45)-.36):0),z],wear:(x,y,z)=>(y>.2?lerp(1,1.32,exp(-((x/2.4)**4))):lerp(.62,1,ss(-.28,.1,y)))*lerp(1,.6,ss(.12,.17,z*-s))}),0,-.28,s*.345));
  rails.forEach((g,i)=>m.piece('rail'+i,'Root',g,{color:['#a87a4c','#956b42'][i],mat:'Wood',shape:'Block',ao:false}));
  const lg=[],pg=[];for(const x of[-3,3]){for(const s of[-1,1])lg.push(put(timber(2.95,.34,.3,{ax:'y',n:12,m:4,f:5,sd:x+s,py:.1,pz:.3,k:.45,rough:.025,v:.92,wear:(a,y)=>lerp(.55,1,ss(-1.5,-.9,y))}),x*1.04,-1.56,s*.52,-s*.085,0,x>0?.05:-.05));
   lg.push(put(timber(.36,.5,1.06,{ax:'x',n:3,m:5,sd:x,k:.5,v:.9}),x*1.02,-.3,0));lg.push(put(timber(1.35,.24,.14,{ax:'z',n:8,m:3,sd:x+9,k:.45,v:.8}),x*1.05,-2.1,0));for(const y of[-.17,-.42])pg.push(peg(x*1.02+(y<-.3?.08:-.08),y,-.52,.05,R.r(.7,1),x+y))}
  lg.push(put(timber(6.1,.24,.16,{n:24,m:3,f:5,sd:2,k:.45,v:.78}),0,-2.1,.05));
  m.piece('legs','Root',J(lg),{color:'#80583a',mat:'Wood',shape:'Block',ao:false});m.piece('pegs','Root',J(pg),{color:'#c69a62',mat:'Wood',shape:'Cylinder',shadow:false});
  const ir=[];for(const x of[-2.75,2.75]){ir.push(put(block(.24,.045,1.15,[2,1,6],.012,{fn:(a,b,c)=>[a*(1+.25*ss(.4,.57,abs(c))),b+.01*n3(a*9,c*5,x),c]}),x,.035,.72));for(const z of[.3,1.12])ir.push(put(rivet(0,0,0,.06,6),x,.055,z,PI/2,0,0))}
  m.piece('straps','Root',tone(J(ir),(x,y,z)=>lerp(.6,1.1,n3(x*7,y*7,z*7))),{color:IRON,mat:'CorrodedMetal',shape:'Block',shadow:false});
  const at=probe(ok(merge(...rails)),'y'),af=probe(rails[0],'z'),d=marks(at,'y',.004),f=marks(af,'z',.004);for(let i=0;i<46;i++)d.line(R.r(-3.4,2.8),(i%2?1:-1)*R.r(.2,.49),R.r(-.02,.02),R.r(.3,1.4),R.r(.003,.007),i,{n:7,jit:.05});
  for(let i=0;i<22;i++)d.line(-2.45+R.r(-.6,.9),(i%2?1:-1)*R.r(.22,.46),R.r(-.01,.01),R.r(.3,.9),.003,i+60,{n:4,jit:.01});for(let i=0;i<40;i++)f.line(R.r(-3.4,2.6),R.r(-.5,-.05),R.r(-.02,.02),R.r(.3,1.5),R.r(.003,.008),i,{n:5,jit:.05});
  // the maker's numbers, cut with a chisel where the poppet stands for short, middling and long wands
  [-1.25,-1.65,-2.05].forEach((x,i)=>{for(let q=0;q<=i;q++)f.line(x-q*.07,-.06,-PI/2,.16,.012,i+q,{n:2,jit:.02,even:true});f.line(x+.05,-.05,PI,.12+i*.07,.008,i+9,{n:2,jit:.02,even:true})});
  m.piece('scars','Root',J(d.geo(),f.geo()),{color:'#23170e',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});out.push(diet(m,{e:.009,cw:.05},{scars:false,pegs:false,legs:{e:.02}}))}
 // ---- poppets. The shoulder is dark from hands; the cheek toward the work is grooved by loose cord and flying chips
 const poppet=(name,side,sd)=>{const m=mk(name,1.9),W=.64,H=1.78,D=.96;const g=put(tone(block(W,H,D,[7,20,9],.05,{fn:(x,y,z)=>{const t=(y+H/2)/H,nk=ss(.38,.62,t),q=ss(.8,1,t);const z1=z*lerp(1,.66,nk)*(1-.3*q*q),x1=x*lerp(1,.8,nk)*(1-.22*q*q)+side*.03*nk;
    return[x1+.012*(n3(x*3+sd,y*3,z*3)-.5),y+(q>0?.05*cos(z*3)-.05*abs(x)*2:0)-.03*ss(.5,1,t)*exp(-((x/.12)**2)),z1+.012*(n3(y*3+sd,x*3,z*3)-.5)]}}),
    L.woody({ax:'y',f:4.8,py:.1*side,pz:.35,sd,k:.42,kn:[[sd%2?-.35:.1,-.2,.1]],wear:(x,y,z)=>lerp(1,1.2,ss(.5,.85,y))*lerp(.6,1,ss(-.89,-.72,y))*lerp(.45,1,ss(.07,.2,hypot(y-.26,z)))})),0,H/2,0);
  m.piece('body','Root',g,{color:side>0?'#8f6340':'#9a6d45',mat:'Wood',shape:'Block',ao:false});
  m.piece('tenon','Root',J(put(timber(1.5,.44,.3,{ax:'y',n:8,m:3,sd,k:.45,v:.8}),0,-.72,0)),{color:'#7d5636',mat:'Wood',shape:'Block',shadow:false,ao:false});
  const at=probe(g,'z'),d=marks(at,'z',.005);for(let i=0;i<20;i++)d.line(R.r(-.25,.25),R.r(.1,1.1),PI/2+R.r(-.04,.04),R.r(.2,.7),R.r(.003,.007),i+sd,{n:6,jit:.07});for(let i=0;i<9;i++)d.chip(R.r(-.24,.24),R.r(.2,1.6),R.r(.008,.02),i+sd);
  if(side>0){d.line(-.02,1.7,-PI/2+.06,1.05,.02,3,{n:14,jit:.3})}// the split
  m.piece('scars','Root',d.geo(),{color:'#1f130b',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  const nw=[];if(side>0){const zz=-(at(.0,1.32)??-.33);// a bow-tie let in across the split and one bright new peg below it
    const bow=L.extrude([[-.15,-.075],[0,-.03],[.15,-.075],[.15,.075],[0,.03],[-.15,.075]],.03,.004);nw.push(put(bow,0,1.3,-(at(0,1.3)??.33)-.004,0,0,.05));nw.push(peg(.01,.78,-(at(.01,.78)??.4)+.012,.07,1.05,4))}
  else nw.push(peg(-.14,.3,-(at(-.14,.3)??.45)+.012,.05,.7,2),peg(.14,.34,-(at(.14,.34)??.45)+.012,.05,.66,3));
  m.piece('newpeg','Root',J(nw),{color:side>0?'#ecc88c':'#8a6440',mat:'Wood',shape:'Block',shadow:false});
  // iron: collar, long centre with a bright worn point, on the far side a head (left) or a screw and ring (right)
  const x0=-side*.3,ir=[],br=[];ir.push(put(lat([[0,0],[.17,0],[.18,.015],[.17,.05],[.1,.06],[0,.06]],8),x0+side*.015,1.15,0,0,0,side*PI/2));for(let q=0;q<3;q++){const a=q/3*TAU+.5;ir.push(put(put(ball(.025,.018,.025,6,3),0,0,0,0,0,PI/2),x0-side*.045,1.15+cos(a)*.13,sin(a)*.13))}
  ir.push(put(lat([[.075,0],[.075,.1],[.068,.13],[.05,.17]],14,.006),x0,1.15,0,0,0,side*PI/2));br.push(put(lat([[.052,.165],[.034,.21],[.012,.255],[0,.262]],14,.003),x0,1.15,0,0,0,side*PI/2));
  if(side<0){const th=surf((u,v)=>{const q=u*TAU,z=v*.42,ph=((z/.055-u)%1+1)%1,r=.052+.02*(1-abs(ph*2-1));return[z,cos(q)*r,sin(q)*r]},8,30,true);ir.push(put(fix(tone(th,(x,y,z)=>lerp(.45,1.1,ss(.054,.07,hypot(y,z))))),-.72,1.15,0));ir.push(put(tor(.17,.032,16,5),-.76,1.15,0,0,PI/2,0),put(ball(.055,.07,.07,8,6),-.72,1.15,0));for(const s of[-1,1])ir.push(put(ball(.045,.045,.045,7,5),-.76,1.15,s*.17))}
  else ir.push(put(lat([[0,0],[.11,0],[.12,.02],[.1,.06],[0,.075]],7),.25,1.15,0,0,0,-PI/2));
  m.piece('iron','Root',tone(J(ir),(x,y,z)=>lerp(.7,1.15,n3(x*11,y*11,z*11))),{color:IRON,mat:'Metal',shape:'Block'});m.piece('point','Root',J(br),{color:'#c9ced4',mat:'Metal',shape:'Ball',refl:.15,shadow:false});
  // arm for the tool rest
  const arm=put(timber(.95,.2,.2,{ax:'z',n:6,m:3,sd:sd+3,k:.5,rough:.02}),-side*.02,.61,-.62);m.piece('arm','Root',J(arm,put(timber(.3,.1,.13,{ax:'y',n:3,m:2,sd}),-side*.02,.77,-1.05)),{color:'#a67a4c',mat:'Wood',shape:'Block',ao:false});
  out.push(diet(m,{e:.0085,cw:.05},{scars:false,newpeg:false,iron:{e:.008,cw:.09},point:false}))};
 poppet('bench_poppet_l',1,5);poppet('bench_poppet_r',-1,8);
 {// ---- wedge: driven in from the front under the bed, its end broomed over by the mallet
  const m=mk('bench_wedge',.3);const g=block(.2,.3,1.5,[4,4,12],.025,{fn:(x,y,z)=>{const t=(z+.75)/1.5,b=ss(.12,0,t);return[x*(1+.25*b)+.02*b*(n2(x*30,y*30)-.5),(y>0?y:y*lerp(1.15,.35,t))*(1+.12*b),z+.05*b*(n2(x*40,y*40)-.5)]}});
  m.piece('wood','Root',tone(g,(x,y,z)=>L.woody({ax:'z',f:6,sd:4,k:.5})(x,y,z)*lerp(1,.62,ss(-.6,-.74,z))),{color:'#c79a60',mat:'Wood',shape:'Block',ao:false});out.push(diet(m,{e:.006,cw:.05}))}
 {// ---- tool rest: a bar of holly, its top edge scalloped and shiny where chisels have leaned, tied on at one end
  const m=mk('bench_rest',.4),Lh=4.75;const no=x=>.028*exp(-(((x+.2)/1.5)**2))+.03*exp(-(((x-.75)/.09)**2))+.024*exp(-(((x+.5)/.07)**2))+.02*exp(-(((x+1.2)/.11)**2))+.016*exp(-(((x-.2)/.06)**2));
  const g=timber(Lh,.2,.12,{n:84,m:4,f:6,sd:6,r:.04,rough:.015,k:.55,warp:(x,y,z)=>[x,y-(y>.05?no(x)*(.6+.4*ss(.07,-.07,z)):0)-.012*cos(x*.7),z],wear:(x,y,z)=>y>.05?lerp(1,1.35,exp(-((x/1.7)**4)))*lerp(1,.75,ss(.012,.04,no(x)*.8)):lerp(.7,1,ss(-.15,.02,y))});
  m.piece('bar','Root',put(g,0,-.1,0),{color:'#b98d5c',mat:'Wood',shape:'Block',ao:false});const at=probe(put(g,0,-.1,0),'z'),d=marks(at,'z',.004);for(let i=0;i<24;i++)d.line(R.r(-2.3,1.8),R.r(-.17,-.04),R.r(-.02,.02),R.r(.3,1),R.r(.003,.006),i,{n:6,jit:.06});for(let i=0;i<13;i++)d.line(R.r(-1.6,1.4),-.02,-PI/2+R.r(-.3,.3),R.r(.05,.14),.005,i+40,{n:2});
  m.piece('scars','Root',d.geo(),{color:'#2a1a0f',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  const wr=[];for(const s of[-1,1])for(let i=0;i<4;i++)wr.push(put(L.move(tor(.16,.017,12,3),(x,y,z)=>[x*.56,y*.82,z]),s*2.2+(i-1.5)*.036,-.1,.0,0,PI/2+R.r(-.05,.05),0));m.piece('ties','Root',J(wr),{color:'#b79a68',mat:'Fabric',shape:'Block',shadow:false});out.push(diet(m,{e:.008,cw:.09},{scars:false,ties:false}))}
 {// ---- treadle: a pegged frame. The board is dished and pale where one foot has always gone; one peg is new
  const m=mk('bench_treadle',.4);const ft=(x,z)=>exp(-(((x-.1)/.36)**2)-(((z+3.55)/.3)**2));
  const bd=board({x:[-1.45,1.75],z:[-3.95,-3.12],y:.11,t:.13,r:.03,nx:44,nz:14,rows:1,h:(x,z)=>-.06*ft(x,z)-.014*fbm(x*2,z*6,2),s:L.woody({f:5,sd:12,py:-.6,pz:-3.4,k:.45,wear:(x,y,z)=>lerp(.8,1.5,ft(x,z))*lerp(1,.75,ss(-3.15,-3.05,z))})});
  m.piece('board','Root',bd,{color:'#94683f',mat:'Wood',shape:'Block',ao:false});const at=probe(bd,'y'),d=marks(at,'y',.004);for(let i=0;i<30;i++)d.line(R.r(-1.4,1.2),R.r(-3.9,-3.17),R.r(-.03,.03),R.r(.2,.9),R.r(.003,.007),i,{n:5,jit:.06});for(let i=0;i<9;i++)d.line(.1+R.r(-.35,.35),-3.55+R.r(-.25,.2),PI/2+R.r(-.4,.4),R.r(.1,.25),.004,i+50,{n:2});for(let i=0;i<16;i++)d.chip(R.r(-1.3,1.6),-3.93+R.r(0,.05),R.r(.01,.02),i);
  m.piece('scars','Root',d.geo(),{color:'#24170d',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  const bar=(x0,z0,x1,z1,w,h,sd,y=-.03)=>{const l=hypot(x1-x0,z1-z0);return put(timber(l,h,w,{ax:'z',n:Math.ceil(l*5),m:4,f:5.5,sd,rough:.022,k:.45}),(x0+x1)/2,y,(z0+z1)/2,0,Math.atan2(x0-x1,z0-z1),0)};
  m.piece('frame','Root',J(bar(1.75,.05,1.2,-3.75,.2,.16,1),bar(-1.1,.05,-.95,-3.75,.2,.16,2),put(timber(3.3,.17,.18,{n:16,m:4,f:5.5,sd:7,k:.45,rough:.02}),.5,-.02,-1.9),put(limb([[-1.6,0,0],[0,.01,0],[2.2,0,0]],()=>.085,8,9),0,0,0)),{color:'#a27549',mat:'Wood',shape:'Block'});
  const pg=[],nw=[];for(const[x,z,n]of[[1.23,-3.36,0],[1.2,-3.72,1],[-.93,-3.36,0],[-.95,-3.7,0]])(n?nw:pg).push(put(lat([[0,0],[.055,0],[.06,.012],[.052,.05],[0,.06]],9),x,.105,z));
  m.piece('pegs','Root',J(pg),{color:'#7c5737',mat:'Wood',shape:'Cylinder',shadow:false});m.piece('newpeg','Root',J(nw),{color:'#efcc90',mat:'Wood',shape:'Cylinder',shadow:false});
  // the knot where the cord is tied round the crossbar
  const kn=[];for(let i=0;i<3;i++)kn.push(put(L.move(tor(.135,.03,14,5),(x,y,z)=>[x,y*.95,z]),1.72+(i-1)*.062,-.02,-1.9,0,PI/2+R.r(-.08,.08),0));kn.push(limb([[1.72,.1,-2.02],[1.78,.16,-1.95],[1.74,.2,-1.86],[1.66,.17,-1.86],[1.68,.12,-1.96],[1.8,.1,-2.05],[1.95,.02,-2.1],[2.02,-.1,-2.08]],t=>.034*(t>.94?1.25:1),18,5));m.piece('knot','Root',J(kn),{color:'#c2a673',mat:'Fabric',shape:'Ball',shadow:false});
  out.push(diet(m,{e:.008,cw:.055},{scars:false,pegs:false,newpeg:false,knot:false}));
  const f=mk('bench_treadle_foot',.4);const bl=[];for(const x of[-1.42,2.0])bl.push(put(block(.26,.36,.6,[2,4,5],.03,{fn:(a,b,c)=>[a,b-(b>0?.1*abs(c)*2:0),c]}),x,.18,0));f.piece('blocks','Root',tone(J(bl),L.woody({ax:'z',f:5,sd:2,v:.8})),{color:'#6d4b31',mat:'Wood',shape:'Block'});out.push(diet(f,{e:.012,cw:.06}))}
 {// ---- pole: an ash sapling, six lengths so that it can bend. Bark still on at the butt, whittled bare at the tip
  const N=6,LEN=5.3,len=LEN/N,rad=t=>lerp(.17,.055,t**.85),kn=[[.09,.6],[.27,2.1],[.41,4.2],[.56,1.1],[.71,3.3],[.86,5]];
  for(let i=0;i<N;i++){const m=mk('bench_pole_'+(i+1),.3),nv=12,na=11;const at=(q,t)=>{let r=rad(t)*(1+.05*sin(t*40+q)+.05*(n2(q*2+5,t*30)-.5));for(const[kt,kq]of kn)r+=.035*exp(-(((t-kt)*LEN/.075)**2))*max(0,.35+.65*cos(q-kq));return r};
   const g=surf((u,v)=>{const q=u*TAU,z=lerp(i?-.02:0,len+(i<N-1?.02:0),v),t=(i*len+z)/LEN,r=at(q,min(1,t));return[cos(q)*r,sin(q)*r,-z]},na,nv,true);
   const bark=t=>ss(.36,.3,t+.05*sin(t*60));const caps=[];if(i==0){const c=new T.CircleGeometry(rad(0),11);caps.push(c)}if(i==N-1){const c=new T.CircleGeometry(rad(1),11);c.rotateY(PI);c.translate(0,0,-len);caps.push(c)}
   m.piece('wood','Root',tone(J(g,caps),(x,y,z)=>{const t=(i*len-z)/LEN,q=Math.atan2(y,x);let s=lerp(lerp(.82,1.1,fbm(q*2,t*14+3,2)),lerp(.25,.6,fbm(q*3,t*50,3)),bark(t+.03*(n2(q*2,3)-.5)));for(const[kt,kq]of kn)s*=1-.5*exp(-(((t-kt)*LEN/.05)**2))*max(0,cos(q-kq));return s}),{color:'#b8925f',mat:'Wood',shape:'Block',ao:false});
   if(i==N-1){m.piece('tie','Root',J([0,1,2].map(j=>put(tor(.085,.03,14,6),0,0,-len+.16+j*.055,R.r(-.08,.08),0,0)),limb([[0,-.07,-len+.2],[.04,-.12,-len+.14],[.09,-.1,-len+.24],[.13,-.2,-len+.27]],t=>.03,12,6)),{color:'#c2a673',mat:'Fabric',shape:'Ball',shadow:false})}
   out.push(diet(m,{e:.005,cw:.06}))}
  const b=mk('bench_pole_butt',.6);b.piece('block','Root',put(timber(1.0,.7,.3,{ax:'y',n:6,m:4,sd:4,k:.45}),0,0,0),{color:'#6a4a31',mat:'Wood',shape:'Block',ao:false});b.piece('iron','Root',J(put(tor(.21,.04,14,5,PI),0,.0,-.28,0,0,0),[-1,1].map(s=>rivet(s*.27,-.12,-.15,.05,6)),put(block(.7,.12,.03,[1,1,1],.01),0,-.08,-.17)),{color:IRON,mat:'CorrodedMetal',shape:'Block',shadow:false});out.push(diet(b,{e:.012,cw:.06}));
  const s=mk('bench_sling',1);const pts=[];for(let i=0;i<=20;i++){const a=PI*.5+i/20*TAU,c=cos(a),n=sin(a);pts.push([c*lerp(.19,.05,ss(-.2,1,n)),n>0?.02+n*.85-.0:n*.19,.02*sin(a*3)])}s.piece('rope','Root',J(limb(pts,()=>.034,40,7,(t,q)=>1+.16*cos(q*3+t*150))),{color:'#a88a58',mat:'Fabric',shape:'Ball',shadow:false});out.push(s)}
 {// ---- cord: three strands. Up and down lengths are 1 long so that a script can stretch them; the wrap goes round the spool
  const rope=(len,n,w)=>limb([[0,0,0],[0,-len/2,0],[0,-len,0]],()=>w,n,7,(t,q)=>1+.2*cos(q*3-t*n*TAU/6*1));
  for(const[nm,len,n]of[['up',4.4,72],['down',3.4,56]]){const m=mk('bench_cord_'+nm,1);const g=rope(len,n,.036);g.scale(1,1/len,1);m.piece('cord','Root',tone(J(g),(x,y,z)=>lerp(.5,1.08,ss(.027,.042,hypot(x,z)))),{color:'#c2a673',mat:'Fabric',shape:'Cylinder',ao:false});out.push(m)}
  const m=mk('bench_cord_wrap',.6);const tn=2,rr=.236,pts=Array.from({length:49},(_,i)=>{const t=i/48,b=t*tn*TAU;return[(.5-t)*.2,-sin(b)*rr,-cos(b)*rr]}); // comes down on the front, twice round, leaves down the front
  m.piece('cord','Root',J(limb(pts,()=>.036,66,7,(t,q)=>1+.18*cos(q*3+t*tn*62))),{color:'#c2a673',mat:'Fabric',shape:'Ball'});out.push(m)}
 return out};
