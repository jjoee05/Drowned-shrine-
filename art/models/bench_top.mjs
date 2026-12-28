// The bench itself. Owner: bench. In studs: top at y=3, x -4.9..4.9, front edge at z=-.35, back at z=2.3. The turner works at -Z.
// Models: bench_top (planks, legs, lower shelf with sticks), bench_vice (fixed cheek and nuts, origin on the bench's front face), bench_vice_jaw (moving cheek), bench_vice_screw (screw, head and tommy bar; both slide along Z, the screw turns).
import * as L from './bench_lib.mjs';
const {T,V,J,ok,put,merge,surf,limb,rod,ball,lat,tor,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,fbm,n2,tone,TAU,n3,block,timber,board,probe,marks,diet,turned,grain,bake,DARK,IRON,OAK,PALE}=L;
const S={pack:'bench'};
export default k=>{const out=[];const R=rng(77);
 {const m=k.model('bench_top',{height:3,...S}).bone('Root',null,[0,0,0]);
  const burn=(x,z)=>exp(-(((x-3.35)/.2)**2)-(((z-.55)/.15)**2)),work=(x,z)=>exp(-((x/2.6)**2)-(((z+.1)/.55)**2)),cut=(x,z)=>exp(-(((x+2.9)/.55)**2)-(((z-.35)/.3)**2));
  const PL=[[-.35,.56,1],[.585,1.42,.84],[1.445,2.3,.93]],dogs=[-4.05,-3.15,-2.25,-1.35],pl=[];
  PL.forEach(([a,b,v],i)=>{const sd=i*7+2,kn=[[[2.0,.12,.12],[-.6,.33,.09]],[[-2.6,1.05,.13]],[[.9,1.8,.12],[-3.4,2.0,.1]]][i];
   const h=(x,z)=>-.05*work(x,z)-.035*burn(x,z)-.016*fbm(x*1.2+sd,z*4,3)-.05*cut(x,z)*fbm(x*9,z*9,2)-.012*(1-ss(0,.12,abs(fbm(x*.8+sd*2,z*2.2,2)-.5)))+(i==1?.012:0);
   pl.push(board({x:[-4.9+R.r(-.05,.05),4.9+R.r(-.05,.05)],z:[a,b],y:3,t:.4,r:.045,nx:88,nz:15,rows:3,holes:i==0?dogs.map(x=>[x,.12,.085,.3]):[],h,
    s:L.woody({f:4.7,py:3-R.r(1.2,2.2),pz:(a+b)/2+R.r(-.2,.2),sd,v,k:.45,kn,wear:(x,y,z)=>lerp(1,1.3,work(x,z))*lerp(1,.1,ss(.25,.8,burn(x,z)))*lerp(1,1.25,cut(x,z)*n2(x*14,z*14))*lerp(.4,1,ss(-.02,.05,min(z-a,b-z)+(i==0&&z<0?.1:0)))*lerp(1,.6,ss(2.95,2.6,y))})}))});
  pl.forEach((g,i)=>m.piece('plank'+i,'Root',g,{color:['#93683f','#855d39','#7d5736'][i],mat:'Wood',shape:'Block',ao:false}));
  const all=ok(merge(...pl)),at=probe(all,'y'),af=probe(pl[0],'z'),kf=[],pg=[],d=marks(at,'y',.0035),p=marks(at,'y',.003),fr=marks(af,'z',.004);
  for(let i=0;i<72;i++)d.line(R.r(-4.8,4.2),R.r(-.28,2.25),R.r(-.03,.03),R.r(.3,1.7),R.r(.0025,.007),i,{n:5,jit:.05});       // open grain
  for(let i=0;i<34;i++)d.line(R.r(-3.7,-2.2),R.r(.0,.8),R.r(-1.1,1.1)+(i%3?0:PI/2),R.r(.15,.6),R.r(.003,.006),i+200,{n:3,jit:.05});// knife strokes
  for(const[x,l]of[[-1.02,.36],[-.9,.22],[-.84,.4],[-.63,.28],[-.2,.17],[2.62,.3],[2.7,.44]]){const d0=.06+l*.3,P=[];for(let i=0;i<=3;i++)P.push([x,lerp(2.93-d0,2.9,i/3),-(af(x,lerp(2.93-d0,2.9,i/3))??.35)-.004]);for(let i=0;i<=4;i++){const z=lerp(-.335,-.33+l,(i/4)**1.6);P.push([x+.01*i/4,(at(x,z)??3)+.004,z])}kf.push(L.strip(P.map(p=>({p,w:[.012,0,0]}))))}// kerfs over the front edge
  for(let i=0;i<60;i++)fr.line(R.r(-4.8,4),R.r(2.63,2.86),R.r(-.02,.02),R.r(.3,1.5),R.r(.003,.007),i,{n:5,jit:.05});
  const worm=[];for(let i=0;i<46;i++){const c=R.pick([[3.9,1.9],[-.3,2.05],[1.6,.3]]);d.chip(c[0]+R.r(-.4,.4),c[1]+R.r(-.2,.2),R.r(.007,.012),i,1)}
  for(let i=0;i<26;i++)d.chip(3.35+R.r(-.5,.5),.55+R.r(-.35,.35),R.r(.006,.016),i+60);
  for(const x of[-4.2,.1,4.3])for(const[a,b]of PL.slice(0,3))pg.push(put(L.flat(ball(.055,.012,.055,8,2)),x+a*.1,at(x+a*.1,(a+b)/2),(a+b)/2));
  m.piece('scars','Root',J(d.geo(),fr.geo(),kf),{color:'#1a100a',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  // glue: two pot rings, drips with a shine
  const gl=marks(at,'y',.004);gl.arc(1.95,.98,.27,.016,.3,5.6,4);gl.arc(2.2,1.12,.27,.01,1,4.1,9);gl.arc(-.35,1.7,.21,.012,0,6.1,2);
  const dr=[];for(const[x,z,r]of[[1.62,.72,.05],[1.52,.62,.026],[2.33,.6,.035],[2.42,.68,.018],[-.62,1.52,.03]])dr.push(put(ball(r*1.3,r*.3,r,9,5),x,at(x,z),z));
  m.piece('glue','Root',J(gl.geo(),dr),{color:'#9c6a2c',mat:'SmoothPlastic',shape:'Ball',refl:.12,shadow:false,ao:false});
  for(let i=0;i<16;i++)p.line(R.r(-3.3,-2.5),R.r(.1,.6),R.r(-1,1),R.r(.1,.3),R.r(.004,.008),i,{n:3});for(let i=0;i<14;i++)p.chip(R.r(-4.5,4.5),-.3+R.r(0,.05),R.r(.015,.04),i);
  m.piece('fresh','Root',p.geo(),{color:'#d3a56c',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  // legs, rails, pegs, shelf
  const lg=[];for(const x of[-4.3,4.3])for(const z of[-.02,1.95])lg.push(put(timber(2.6,.5,.46,{ax:'y',n:12,m:4,f:4.6,sd:x+z*3,py:.1,pz:-.3,r:.04,rough:.03,k:.45,v:.9,wear:(a,y)=>lerp(.55,1,ss(-1.3,-.8,y))}),x,1.3,z));
  for(const z of[.0,1.95])lg.push(put(timber(8.7,.38,.2,{n:34,m:4,f:4.8,sd:z+5,rough:.03,k:.45,v:.86}),0,2.4,z),put(timber(8.7,.3,.2,{n:30,m:3,f:4.8,sd:z+8,rough:.03,k:.45,v:.8}),0,.62,z));
  for(const x of[-4.3,4.3])lg.push(put(timber(2.0,.34,.2,{ax:'z',n:8,m:3,sd:x,k:.45,v:.86}),x,2.4,1));
  m.piece('frame','Root',J(lg),{color:'#6d4b31',mat:'Wood',shape:'Block',ao:false});
  for(const x of[-4.3,4.3])for(const y of[.62,2.4])for(const s of[-.09,.09])pg.push(tone(L.rivet(x+s,y+s*.5,-.235,.06,7),()=>R.r(.6,1)));
  m.piece('pegs','Root',J(pg),{color:'#b98d58',mat:'Wood',shape:'Cylinder',shadow:false});
  m.piece('shelf','Root',J([0,1,2].map(i=>board({x:[-4.2,4.2],z:[.05+i*.64,.66+i*.64],y:.86,t:.09,r:.012,nx:20,nz:5,rows:1,open:true,s:L.woody({f:4.5,sd:i+30,v:.72,k:.5})}))),{color:'#6f4f35',mat:'Wood',shape:'Block',ao:false,shadow:false});
  // sticks waiting on the shelf: bark on, ends sawn
  const st=[],en=[];for(let i=0;i<10;i++){const r=R.r(.1,.18),row=i>7?1:0,x=R.r(-.5,.5)+(i%2?-1.9:1.5),y=.86+r+row*.24,z=.25+(i%5)*.3,l=R.r(2.2,3.2),a=R.r(-.06,.06),kx=R.r(-.8,.8),P=[[-l/2,0,0],[-l/5,R.r(-.02,.02),R.r(-.05,.05)],[l/5,R.r(-.02,.03),R.r(-.05,.05)],[l/2,0,0]];
   const g=tone(limb(P,()=>r,10,8,(t,q)=>1+.12*(n2(q*3+i,t*9)-.5)+.25*exp(-((((t-.5)*l-kx)/.07)**2))*max(0,cos(q-1))),(a,b,c)=>lerp(.5,1.05,fbm(a*2+i,b*14+c*14,3)));st.push(put(g,x,y,z,0,a,0));
   for(const s of[-1,1]){const c=new T.CircleGeometry(r*.97,9);c.rotateY(s*PI/2);en.push(put(tone(J(c),(a,b,c)=>hypot(b,c)<r*.2?.6:1),x+s*l/2*cos(a),y,z-s*l/2*sin(a),0,a,0))}}
  m.piece('bark','Root',J(st),{color:'#5e4a38',mat:'Wood',shape:'Block',ao:false});m.piece('sawn','Root',J(en),{color:'#c79c68',mat:'Wood',shape:'Block',shadow:false,ao:false});
  out.push(diet(m,{e:.0065,cw:.05},{scars:false,glue:false,fresh:false,pegs:false,plank1:{e:.009,cw:.06},plank2:{e:.009,cw:.06},shelf:{e:.02},frame:{e:.045,cw:.09},bark:{e:.02,cw:.1},sawn:false}))}
 {// ---- vice. Axis of the screw = Z, origin where it meets the bench's front face
  const jaw=(sd,v)=>block(1.05,1.55,.24,[8,12,3],.05,{fn:(x,y,z)=>{const t=(y+.775)/1.55,w=lerp(.72,1,ss(.15,.75,t));return[x*w,y-.05*ss(.3,.55,abs(x))*(y>0?1:0)+.012*n3(x*4+sd,y*4,z*4),z-(z<0?.05*ss(.4,1,t)*(1-ss(.93,1,t)):0)]}});
  const shd=(sd,v)=>L.woody({ax:'y',f:5,sd,py:.15,pz:-.4,v,k:.45,wear:(x,y,z)=>lerp(1,1.25,ss(.45,.75,y))*lerp(.55,1,ss(.14,.24,hypot(x,y+.05)))});
  const a=k.model('bench_vice',{height:1.6,...S}).bone('Root',null,[0,0,0]);a.piece('cheek','Root',put(tone(jaw(3,1),shd(3,.9)),0,-.33,-.12),{color:'#7d5736',mat:'Wood',shape:'Block',ao:false});
  a.piece('leather','Root',put(block(.92,.4,.025,[8,3,1],.01,{fn:(x,y,z)=>[x,y,z+.012*sin(x*5)]}),0,.2,-.25),{color:'#6b4128',mat:'Leather',shape:'Block',shadow:false});out.push(diet(a,{e:.01,cw:.055}));
  const b=k.model('bench_vice_jaw',{height:1.6,...S}).bone('Root',null,[0,0,0]);const jg=put(tone(jaw(8,1),shd(8,1.05)),0,-.33,-.12);b.piece('cheek','Root',jg,{color:'#8c6240',mat:'Wood',shape:'Block',ao:false});
  const mk=marks(probe(jg,'z'),'z',.005);for(let i=0;i<16;i++)mk.line(R.r(-.4,.4),R.r(-.9,.2),PI/2+R.r(-.05,.05),R.r(.2,.6),R.r(.004,.009),i,{n:6,jit:.08});mk.line(.33,.4,-PI/2-.05,.62,.013,5,{n:8,jit:.15});for(let i=0;i<14;i++)mk.chip(R.r(-.4,.4),R.r(.2,.42),.018,i);
  b.piece('scars','Root',mk.geo(),{color:'#23170e',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});b.piece('leather','Root',put(block(.92,.4,.025,[8,3,1],.01),0,.2,.012),{color:'#74482c',mat:'Leather',shape:'Block',shadow:false});out.push(diet(b,{e:.01,cw:.055},{scars:false}));
  // the screw: a real thread cut in hornbeam, black with tallow; a turned head with a hole for the bar
  const c=k.model('bench_vice_screw',{height:.6,...S}).bone('Root',null,[0,0,0]);const th=surf((u,v)=>{const q=u*TAU,z=v*1.1,ph=((z/.1-u)%1+1)%1,r=.115+.035*(1-abs(ph*2-1));return[cos(q)*r,sin(q)*r,z]},10,44,true);
  c.piece('thread','Root',J(tone(th,(x,y)=>lerp(.4,1,ss(.118,.148,hypot(x,y))))),{color:'#6b4a30',mat:'Wood',shape:'Cylinder',ao:false});
  const hd=turned([[.12,-.02],[.2,0],[.235,.04],[.24,.1],[.2,.14],[.215,.18],[.25,.24],[.255,.33],[.23,.42],[.17,.47],[.04,.49]],{seg:20,n:26,f:7,sd:6,k:.5});c.piece('head','Root',put(hd,0,0,0,-PI/2,0,0),{color:'#8a5e3a',mat:'Wood',shape:'Cylinder'});
  const bar=turned([[.02,-.86],[.075,-.83],[.088,-.76],[.07,-.7],[.045,-.66],[.044,0],[.045,.62],[.07,.66],[.088,.72],[.075,.79],[.02,.82]],{seg:10,n:30,f:9,sd:2,k:.6});c.piece('bar','Root',put(bar,0,0,-.3,0,0,.55),{color:'#c0935c',mat:'Wood',shape:'Cylinder'});out.push(diet(c,{e:.008,cw:.08}))}
 return out};
