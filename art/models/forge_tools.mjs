// THE BINDER'S TOOLS: bellows, rune irons and their rack, tongs, poker, crucible, quench bucket. Owner: forge.
// Models: forge_bellows (hinge at the origin, nozzle to +X, boards to -X; pieces top, pleat1..4 turn about Z), forge_iron_<rune> (origin = the ring it hangs by, head at the bottom facing -Z),
//   forge_rack, forge_tongs, forge_poker, forge_crucible, forge_bucket. Authored at wand scale; world/Forge.luau builds them 4x.
import * as L from './forge_lib.mjs';
const {C,T,V,J,ok,sh,lat,lathe,limb,surf,tube,tor,rod,ball,put,flat,twoSided,bake,diet,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,text,strands,TAU,n2,fbm,tone,n3,block,ribbon,arcP,rivet,lump,chunk,flip,twist,coil,figure,runes,IRON,COPPER}=L;
const S={pack:'forge'};
const iron=(x,y,z)=>lerp(.6,1.05,n3(x*9,y*9,z*9,3));
export const PLEATS=4,OPEN=.46; // radians between the boards at rest
export default k=>{const out=[];const R=rng(733);
 {// ---- bellows. Outline: narrow at the hinge, a full round belly, a shallow notch where the handle grows out
  const m=k.model('forge_bellows',{height:1.2,...S}).bone('Root',null,[0,0,0]).bone('Top','Root',[0,0,0]);const LEN=1.75;
  const half=t=>lerp(.13,.62,ss(0,.72,t))*Math.sqrt(max(0,1-max(0,(t-.68)/.32)**2.3)),edge=q=>{/* q 0..1 round the outline, from hinge along +Z side, belly, back along -Z */const s=q<.5?1:-1,u=q<.5?q*2:2-q*2,t=1-(1-u)**1.7;return[-t*LEN,s*half(t)]};
  // a board: polar sheet on both faces plus a rounded rim; grain, turned rings, wear where a thumb goes
  const TH=.055,brd=(inv)=>{const ctr=[-1.02,0],pt=(q,r)=>{const e=edge(q);return[lerp(ctr[0],e[0],r),lerp(ctr[1],e[1],r)]};const rg=[0,.18,.34,.4,.43,.46,.5,.6,.74,.88,.95,.985,1];
   const cut=r=>-.016*(exp(-(((r-.43)/.02)**2))+exp(-(((r-.88)/.02)**2)));
   const face=(s)=>surf((u,v)=>{const j=Math.round(v*(rg.length-1)),r=rg[j],[x,z]=pt(u,r);return[x,s*(TH/2+(s>0?cut(r):0)-(j==rg.length-1?.022:j==rg.length-2?.006:0)-.006*figure(x*.5,z,0,{f:30})),z]},56,rg.length-1);
   const rim=surf((u,v)=>{const e=edge(u),y=lerp(-1,1,v);return[e[0]*(1+.006*(1-y*y)),y*(TH/2-.022),e[1]*(1+.016*(1-y*y))]},56,2);
   const wood=g=>tone(g,(x,y,z)=>{const g1=figure(z*1.1,x*.6,.1+.12*fbm(x*2,z*4),{f:11,wob:.9,run:.9,pz:0,px:.2}),r=hypot((x-ctr[0])/.7,z/.6);return lerp(1,.5,g1)*lerp(.8,1.05,fbm(x*3,z*9,3))*lerp(1,.4,exp(-(((hypot(x-ctr[0],z)/.62-.43)/.05)**2))*.0)*lerp(1,.62,ss(.75,1.05,r))});
   // handle: grows out of the belly, waisted, with a rolled end; grip polished pale
   const hd=limb([[-1.66,0,0],[-1.8,0,0],[-1.95,.004,0],[-2.12,.012,0],[-2.34,.01,0],[-2.42,0,0]],t=>[.13,.082,.062,.07,.088,.05].reduce((a,v,i,A)=>{const f=t*5,j=min(4,floor(f));return lerp(A[j],A[j+1],ss(0,1,f-j))},0),26,14,(t,q)=>1).scale(1,.62,1);
   return[wood(face(1)),wood(face(-1)),wood(rim),tone(hd,(x,y,z)=>lerp(.62,1.1,ss(-1.8,-1.95,x)*ss(-2.42,-2.3,x))*lerp(1,.7,figure(z*2,x,y*2,{f:26}))*lerp(.85,1.05,fbm(x*9,z*20)))]};
  const rot=(g,a)=>put(g,0,0,0,0,0,-a),nails=(y)=>Array.from({length:30},(_,i)=>{const q=.03+.94*(i/29),e=edge(q),n=.94;return abs(q-.5)<.045?null:lathe([[.021,0],[.018,.008],[.009,.014],[0,.016]],7).translate(lerp(-1.02,e[0],n),y,e[1]*n)});
  const wl='#a06c43';m.piece('bottom','Root',ok(L.merge(brd().map(L.fix))),{color:wl,mat:'Wood',shape:'Block',ao:false});
  m.piece('top','Top',rot(ok(L.merge(brd().map(L.fix))),OPEN),{color:wl,mat:'Wood',shape:'Block',ao:false});
  // a brass boss on the top board with a sunburst of eight cuts, and an iron valve hoop
  m.piece('boss','Top',rot(J(put(lat([[.2,0],[.21,.01],[.19,.022],[.13,.026],[.12,.04],[.07,.05],[.05,.075],[0,.085]],26,.005),-1.02,TH/2-.006,0),[...Array(12)].map((_,i)=>{const a=i/12*TAU;return put(ball(.034,.012,.011,6,4),-1.02+cos(a)*.158,TH/2+.02,sin(a)*.158,0,-a,0)}),ball(.012,.03,.05,8,6).translate(-2.42,0,0),nails(TH/2-.012)),OPEN),{color:C.brass,mat:'Metal',shape:'Cylinder',refl:.12,shadow:false});
  // pleats: each one a fold of hide that turns by its own share when the board comes down
  for(let i=0;i<PLEATS;i++){const a0=i/PLEATS*OPEN,a1=(i+1)/PLEATS*OPEN,NV=6;const g=surf((u,v)=>{const q=lerp(.012,.988,u),e=edge(q),f=1-abs(2*v-1),sag=.05*f*sin(q*PI),pk=.014*(fbm(q*46+i*9,v*3+i,2)-.5)*(1+f)+.012*sin(q*TAU*11+i*2)*f*ss(.2,.5,sin(q*PI)),o=.9+.085*f**.8+pk,a=lerp(a0,a1,v),x=lerp(-1.02*.96,e[0],o),z=e[1]*o,r=-x;return[-cos(a)*r,sin(a)*r-sag*.5,z]},84,NV);
   m.piece('pleat'+(i+1),'Root',tone(L.fix(g),(x,y,z)=>{const an=Math.atan2(y+.02,-x),f=1-abs(2*cl((an-a0)/(a1-a0))-1);return lerp(.16,1,f**1.3)*lerp(.6,1.1,fbm(x*11+i,z*11+y*20,3))}),{color:'#94603f',mat:'Leather',shape:'Block',ao:false})}
  // bindings: a hide strip under the nails on both boards, a leather collar whipped with cord at the throat
  const strip=y=>ribbon(Array.from({length:49},(_,i)=>{const e=edge(lerp(.012,.988,i/48));return[lerp(-1.02,e[0],.94),e[1]*.94]}),.075,.014).rotateX(PI/2).translate(0,y,0);
  m.piece('trim_top','Top',rot(tone(J(strip(TH/2-.004)),(x,y,z)=>lerp(.5,1,fbm(x*12,z*12))),OPEN),{color:'#4a2b1c',mat:'Leather',shape:'Block',shadow:false,ao:false});
  m.piece('throat','Root',J(tone(limb([[-.2,.045,0],[-.08,.03,0],[.06,.012,0],[.16,0,0]],t=>lerp(.155,.082,ss(0,.8,t)),20,22,(t,q)=>1+.05*sin(q*9+t*3)*(1-t)),(x,y,z)=>lerp(.4,1,n3(x*14,y*14,z*14)))),{color:'#5b3826',mat:'Leather',shape:'Ball'});
  m.piece('cord','Root',J(put(coil(.105,-.035,.035,5,.0085,54,4),.09,.008,0,0,0,PI/2),put(coil(.13,-.02,.02,3,.0085,36,4),-.045,.026,0,0,0,PI/2)),{color:C.rope,mat:'Fabric',shape:'Cylinder',shadow:false});
  m.piece('nozzle','Root',tone(J(put(lat([[.075,0],[.092,.01],[.092,.05],[.074,.065],[.072,.1],[.084,.115],[.084,.135],[.068,.15],[.056,.34],[.046,.5],[.05,.51],[.05,.535],[.04,.54],[.03,.54],[.03,.4]],24,.005),.13,0,0,0,0,-PI/2)),(x,y,z)=>lerp(1,.45,ss(.4,.67,x))*lerp(.75,1.05,n3(x*9,y*9,z*9))),{color:C.brass,mat:'Metal',shape:'Cylinder',refl:.12});
  out.push(diet(bake(m,{floor:false,res:110,k:.45,reach:6}),{},{boss:{e:.013},cord:{e:.013},bottom:{e:.03,cw:.03},top:{e:.0105},nozzle:{e:.009}}))}
 {// ---- cradle the bellows lie in: two crossed oak legs and a stretcher, pegged
  const m=k.model('forge_cradle',{height:.6,...S}).bone('Root',null,[0,0,0]);const g=[];const oak=(q)=>tone(q,(x,y,z)=>lerp(1,.5,figure(x*1.2,y,z*1.2,{f:13}))*lerp(.75,1.05,fbm(x*8,y*5+z*8,3)));
  for(const x of[-.55,.62])for(const s of[-1,1]){g.push(put(block(.09,.95,.11,[1,6,1],.016,{fn:(a,b,c)=>[a+.004*sin(b*9),b,c*(1+.12*sin(b*5))]}),x+s*.047,.25,0,s*1.0,0,0))}
  g.push(put(block(1.42,.08,.09,[8,1,1],.014,{fn:(a,b,c)=>[a,b-.012*cos(a*2),c]}),.03,.25,0));g.push(rod([-.72,.25,0],[-.6,.25,0],.03,8),rod([.72,.25,0],[.82,.25,0],.03,8));
  m.piece('legs','Root',oak(J(g)),{color:'#6e4a31',mat:'Wood',shape:'Block',ao:false});out.push(diet(bake(m,{res:80,k:.5})))}
 // ---- rune irons, one for each rune in Items.runes (all but "none", which needs no iron). The face reads the way the player traces it.
 const G=.42,HY=-1.62,HZ=-.2;for(const ru of runes()){if(ru.id=='none')continue;const sd=ru.id.length*7+ru.id.charCodeAt(0);
  const m=k.model('forge_iron_'+ru.id,{height:1.9,...S}).bone('Root',null,[0,0,0]);const P=ru.pts.map(([x,y])=>[-(x-.5)*G,HY-(y-.5)*G]);
  const bars=[],W=.042,D=.08;for(let i=0;i<P.length-1;i++){const[a,b]=[P[i],P[i+1]],l=hypot(b[0]-a[0],b[1]-a[1]),an=Math.atan2(b[1]-a[1],b[0]-a[0]);bars.push(put(block(l,W,D,[max(2,floor(l/.06)),1,2],.007,{skip:[],fn:(x,y,z)=>[x,y*(1+.1*sin(x*50+sd)),z+(z<0?.006*n2(x*40+sd,y*60):0)]}),(a[0]+b[0])/2,(a[1]+b[1])/2,HZ,0,0,an))}
  const seen=new Set();for(const p of P){const q=p.map(v=>v.toFixed(3)).join();if(seen.has(q))continue;seen.add(q);bars.push(put(lat([[0,-D/2-.003],[W*.52,-D/2-.001],[W*.64,-D/2+.008],[W*.64,D/2]],10,.003),p[0],p[1],HZ,PI/2,0,0))}
  // the face is its own piece, so that a hot iron shows a bright face on a darker edge: that is what gives the rune its thickness
  const fc=L.split(tone(J(bars),(x,y,z)=>z<HZ-D/2+.004?lerp(.75,1.1,n2(x*50,y*50)):lerp(.4,.75,n3(x*20,y*20,z*20))),4,(x,y,z,nx,ny,nz)=>nz<-.8&&z<HZ-D/2+.006?0:nz>.5?3:z>HZ+.006?2:1);
  m.piece('face','Root',fc[0],{color:'#c4b8ab',slot:'head',mat:'Metal',shape:'Block',ao:false,shadow:false});m.piece('head','Root',fc[1],{color:'#8d8278',slot:'head',mat:'Metal',shape:'Block',ao:false});if(fc[2])m.piece('rim','Root',fc[2],{color:'#83786e',slot:'head',mat:'Metal',shape:'Block',ao:false,shadow:false});if(fc[3])m.piece('back','Root',fc[3],{color:'#6e645b',slot:'head',mat:'CorrodedMetal',shape:'Block',ao:false,shadow:false});
  // spider: the forged plate and arms behind the face
  const far=[...P].sort((a,b)=>hypot(b[0],b[1]-HY)-hypot(a[0],a[1]-HY)).filter((p,i,A)=>A.findIndex(q=>hypot(p[0]-q[0],p[1]-q[1])<.02)==i).slice(0,4);
  // crank, plate and bare shaft, cut into seven lengths that take their own heat (ForgeHeat.PIECES)
  m.piece('plate','Root',tone(J(put(lat([[0,0],[.085,.0],[.09,.02],[.035,.06]],12,.005),0,HY,-.12,PI/2,0,0),far.map(p=>rod([0,HY,-.125],[p[0],p[1],HZ+.03],.014,6))),iron),{color:'#5c5450',slot:'neck',mat:'CorrodedMetal',shape:'Cylinder'});
  const cuts=[-1.5,-1.38,-1.26,-1.14,-1.02,-.9,-9];L.split(tone(J(limb([[0,-.72,0],[0,-1.1,0],[.004,-1.32,0],[.002,-1.48,.012],[0,-1.57,.0],[0,HY,-.05],[0,HY,-.1]],t=>lerp(.024,.03,t),34,8,twist(2.2,.1,.55))),iron),7,(x,y)=>{const i=cuts.findIndex(c=>y<c);return i<0?6:i}).forEach((g,i)=>m.piece('heat'+(i+1),'Root',g,{color:'#5c5450',slot:'neck',mat:'CorrodedMetal',shape:'Cylinder',shadow:i>4?undefined:undefined}));
  m.piece('shaft','Root',tone(J(rod([0,-.76,0],[0,-.6,0],.026,8),put(tor(.052,.011,14,5),0,-.052,0),put(lat([[0,-.0],[.03,.004],[.034,.03],[.026,.05],[.026,.07],[0,.07]],12,.004),0,-.17,0)),iron),{color:IRON,mat:'CorrodedMetal',shape:'Cylinder',shadow:false});
  const hw=t=>L.curve([[0,.036],[.1,.05],[.35,.058],[.6,.046],[.85,.052],[.96,.045],[1,.034]])(t);
  m.piece('handle','Root',J(tone(limb([[0,-.14,0],[0,-.3,0],[0,-.5,0],[0,-.64,0]],hw,18,12,(t)=>1-.09*exp(-(((t-.16)/.02)**2))-.09*exp(-(((t-.22)/.02)**2))),(x,y,z)=>lerp(1.05,.55,figure(x*3,y+sd,z*3,{f:20}))*lerp(1,.35,ss(-.52,-.64,y)))),{color:['#8d5f3c','#a0754a','#74492f','#91663f'][sd%4],mat:'Wood',shape:'Cylinder',ao:false});
  m.piece('ferrule','Root',J(put(lat([[.03,-.06],[.054,-.055],[.05,-.01],[.056,.0],[.046,.035]],9,.004),0,-.625,0)),{color:C.old,mat:'Metal',shape:'Cylinder',refl:.1,shadow:false});out.push(diet(bake(m,{floor:false,own:false,res:90,k:.4,reach:5}),{},{shaft:{e:.016},handle:{e:.011,cw:.12},plate:{e:.008,cw:.12},ferrule:{e:.008},head:{e:.004},rim:{e:.004},back:{e:.004}}))}
 {// ---- the rack: a crooked oak ladder with two rails of hand-bent hooks; the wall of it scorched where warm irons were hung too soon
  const m=k.model('forge_rack',{height:4.4,...S}).bone('Root',null,[0,0,0]);const oak=(q,s=0,lie)=>tone(q,(x,y,z)=>lerp(1,.2,lie?figure(y*1.1+s,x*.5,z,{f:12,wob:1.2,px:0}):figure(x*1.3+s,y*.8,z,{f:12,wob:1.3}))*lerp(.72,1.05,lie?fbm(y*9+s,x*2,3):fbm(x*9+s,y*3,3))*lerp(1,.35,ss(.55,.75,fbm(x*3+4,y*2.2,3))*(z<.12&&abs(x)<1?1:0)));const g=[],b=[];
  for(const s of[-1,1]){g.push(oak(put(block(.15,4.35,.16,[5,14,1],.02,{fn:(x,y,z)=>[x*(1-.12*ss(1.1,2.05,y))+s*.03*sin(y*1.7),y,z+.02*sin(y*2+s)]}),s*1.06,2.2,.1,0,0,s*.012),s*3));g.push(oak(put(block(.17,.13,.95,[1,1,6],.02,{fn:(x,y,z)=>[x,y-(y>0?.05*ss(.2,.47,abs(z)):0),z]}),s*1.05,.065,.1),s*5));
   for(const q of[-1,1])g.push(oak(put(block(.09,.5,.09,[1,4,1],.014),s*1.05,.28,.1+q*.2,q*-.7,0,0),s*7))}
  for(const[y,h]of[[4.15,.17],[2.15,.15]]){g.push(oak(put(block(2.36,h,.1,[12,6,1],.018,{fn:(x,a,z)=>[x,a+.014*sin(x*2.3+y)+.004*sin(x*21),z]}),0,y,-.02,0,0,.008),y,1));for(const s of[-1,1])b.push(rod([s*1.05,y+.03,-.12],[s*1.05,y+.03,0],.02,8))}
  // back boards, three, one split, with gaps
  for(const[y,h,s]of[[3.25,.42,1],[2.77,.42,2],[1.0,.44,3]])g.push(oak(put(block(2.06,h,.045,[12,14,1],.01,{fn:(x,a,z)=>[x,a+.01*sin(x*3+s),z-.008*figure(x*.2,a*3,s,{f:9})]}),0,y,.13,0,0,R.r(-.012,.012)),s*11,1));
  // a cap with a crescent cut in it
  g.push(oak(ribbon([[-1.16,4.38],[-.8,4.43],[-.4,4.55],[0,4.62],[.4,4.55],[.8,4.43],[1.16,4.38]].flatMap((p,i,A)=>i<A.length-1?[p,[(p[0]+A[i+1][0])/2,(p[1]+A[i+1][1])/2+.012]]:[p]),.09,.3).translate(0,0,.07),2,1));
  m.piece('oak','Root',ok(L.merge(g.map(L.fix))),{color:'#9a6b45',mat:'Wood',shape:'Block',ao:false});
  for(const y of[4.15,2.15])for(let i=0;i<4;i++){const x=(i-1.5)*.5;b.push(limb([[x,y+.02,-.06],[x,y+.02,-.15],[x,y-.06,-.2],[x,y-.1,-.25],[x,y-.05,-.31],[x,y+.02,-.31]],t=>lerp(.02,.011,t),16,6),put(block(.07,.12,.02,[1,1,1],.006),x,y+.02,-.075));b.push(rivet(x,y+.055,-.085,.014,6))}
  m.piece('hooks','Root',tone(J(b),iron),{color:IRON,mat:'CorrodedMetal',shape:'Block',shadow:false});out.push(diet(bake(m,{res:110,k:.5,reach:6}),{e:.009},{oak:{e:.016,cw:.05}}))}
 {// ---- tongs, lying down: two reins crossed on a boss rivet, jaws bent to hold a wand's thickness. Along X, jaws to +X
  const m=k.model('forge_tongs',{height:.2,...S}).bone('Root',null,[0,0,0]);const arm=s=>limb([[-1.35,.05,s*.2],[-.9,.05,s*.19],[-.4,.055,s*.1],[0,.06+s*.018,0],[.16,.06,-s*.07],[.3,.06,-s*.115],[.42,.06,-s*.06],[.52,.06,-s*.028],[.7,.06,-s*.03]],t=>t<.03?.03:t>.62?.027:lerp(.019,.027,ss(.2,.6,t)),46,8,(t,q)=>(t>.6?1+.35*cos(2*q):1)*(1+.03*sin(t*70)));
  m.piece('arms','Root',tone(J(arm(1),arm(-1),put(lat([[0,-.055],[.06,-.05],[.066,0],[.06,.05],[.035,.068],[0,.072]],16,.006),0,.06,0),[-1,1].map(s=>put(ball(.044,.044,.044,8,6),-1.36,.05,s*.2)),[...Array(5)].map((_,i)=>put(block(.012,.05,.05,[1,1,1],.003),.5+i*.04,.06,0))),(x,y,z)=>iron(x,y,z)*lerp(1,.5,ss(.35,.7,x))*lerp(1,1.35,ss(-.8,-1.2,x))),{color:'#625c58',mat:'Metal',shape:'Block'});out.push(diet(bake(m,{res:90,k:.45,reach:4}),{e:.012,cw:.1}))}
 {// ---- poker: square bar with a barley twist, a pigtail at one end and a beak at the other. Along +Y, tip at the origin
  const m=k.model('forge_poker',{height:2.7,...S}).bone('Root',null,[0,0,0]);
  m.piece('bar','Root',tone(J(limb([[0,0,0],[0,.3,0],[0,.8,0],[0,1.4,0],[0,2.0,0],[0,2.3,0]],t=>t<.06?lerp(.006,.034,t/.06):.034,60,8,twist(5,.42,.78)),limb([[0,.2,0],[.05,.13,0],[.15,.1,0],[.2,.15,0]],t=>lerp(.034,.006,t),12,7),limb([[0,2.28,0],[.0,2.42,0],[.07,2.53,0],[.17,2.5,0],[.18,2.4,0],[.09,2.35,0],[.02,2.41,.03],[.05,2.5,.07]],t=>lerp(.034,.012,t),30,8)),(x,y,z)=>iron(x,y,z)*lerp(.45,1,ss(0,.7,y))),{color:'#5f5a57',mat:'Metal',shape:'Cylinder'});
  m.piece('collar','Root',J([.98,1.8].map(y=>put(lat([[.03,-.03],[.052,-.025],[.056,0],[.052,.025],[.03,.03]],14,.004),0,y,0))),{color:C.old,mat:'Metal',shape:'Cylinder',refl:.1,shadow:false});out.push(diet(m))}
 {// ---- crucible: a clay pot no bigger than an egg cup, glazed by spills, in a three-legged ring; brass gone solid in it with a skin of slag
  const m=k.model('forge_crucible',{height:.7,...S}).bone('Root',null,[0,0,0]);const lip=(x,y,z)=>{const a=Math.atan2(z,x),s=exp(-(((a+PI/2)/.32)**2))*ss(.5,.68,y);return[x,y-.035*s,z*(1+.28*s)]};
  const pot=L.move(lat([[0,.14],[.12,.14],[.17,.17],[.225,.3],[.245,.45],[.24,.6],[.255,.645],[.25,.67],[.225,.67],[.21,.62],[.205,.5],[0,.5]],34,.008),(x,y,z)=>lip(x*(1+.03*n3(x*6,y*6,z*6)),y,z*(1+.03*n3(x*6,y*6,z*6))));
  const runs=[-1.9,-1.3,.6].map((a,i)=>limb([[cos(a)*.25,.655,sin(a)*.25*(i<2?1.2:1)],[cos(a)*.262,.58,sin(a)*.262],[cos(a)*.252,.5-i*.03,sin(a)*.252],[cos(a)*.246,.42-i*.03,sin(a)*.246]],t=>.012+.009*ss(.6,.92,t)-.012*ss(.93,1,t),12,7));
  m.piece('pot','Root',tone(J(pot),(x,y,z)=>lerp(.35,1,n3(x*8,y*6,z*8,3))*lerp(.45,1,ss(.15,.4,y))*lerp(1,.6,ss(.58,.68,y))),{color:'#8f6d55',mat:'Concrete',shape:'Cylinder'});
  m.piece('runs','Root',J(runs,put(ball(.21,.02,.21,18,6),0,.545,0)),{color:C.brass,mat:'Metal',shape:'Cylinder',refl:.15});
  m.piece('slag','Root',tone(J([...Array(9)].map((_,i)=>{const a=R.r(0,TAU),r=R.r(.05,.17);return put(lump(R.r(.02,.05),i+31,1,{flat:.3}),cos(a)*r,.565,sin(a)*r)})),(x,y,z)=>lerp(.4,1,n2(x*40,z*40))),{color:'#4b4038',mat:'Slate',shape:'Ball',shadow:false});
  const lg=[0,1,2].map(i=>{const a=i/3*TAU+.5;return limb([[cos(a)*.2,.3,sin(a)*.2],[cos(a)*.24,.2,sin(a)*.24],[cos(a)*.27,.08,sin(a)*.27],[cos(a)*.33,.02,sin(a)*.33]],t=>lerp(.026,.018,t),12,7)});
  m.piece('trivet','Root',tone(J(put(tor(.243,.022,30,7),0,.31,0,PI/2,0,0),lg,limb([[.24,.31,0],[.4,.31,.02],[.62,.33,.05],[.8,.35,.06]],t=>.018,12,7),put(tor(.045,.012,12,6),.845,.353,.063,PI/2-.1,0,0)),iron),{color:IRON,mat:'CorrodedMetal',shape:'Block'});out.push(diet(bake(m,{res:90,k:.55,reach:5}),{},{pot:{e:.004,cw:.14},slag:{e:.012},trivet:{e:.02}}))}
 {// ---- quench bucket: fourteen staves with daylight in the seams, two hoops, one slipped; black water with a scum of scale
  const m=k.model('forge_bucket',{height:1.3,...S}).bone('Root',null,[0,0,0]);const N=14,H=.95,r=y=>lerp(.44,.55,y/H),st=[];
  for(let i=0;i<N;i++){const a0=i/N*TAU,w=TAU/N,dy=R.r(-.02,.03),t=R.r(.7,1.05),lift=R.r(-.006,.008);st.push(tone(block(1,H,.055,[3,5,1],.012*4,{fn:(x,y,z)=>{const Y=y+H/2,a=a0+x*w*.965,q=r(Y)+z*1+lift;return[cos(a)*q,Y+(y>0?dy:0),sin(a)*q]}}),(x,y,z)=>{const rr=hypot(x,z),a=Math.atan2(z,x);return t*lerp(1,.5,ss(.5,.95,.5+.5*sin(a*62+3*fbm(y*2+i,a*4)+i)))*lerp(.62,1,ss(.0,.35,y))*(rr<r(y)-.01?lerp(.35,.8,ss(.7,.9,y)):1)}))}
  m.piece('staves','Root',ok(L.merge(st)),{color:'#9a7350',mat:'Wood',shape:'Cylinder',ao:false});m.piece('floor','Root',J(put(L.cyl(.44,.44,.04,20),0,.08,0)),{color:'#2a1f18',mat:'Wood',shape:'Cylinder',shadow:false});
  const hoop=(y,tl)=>put(surf((u,v)=>{const a=u*TAU,Y=[-.045,-.045,.045,.045,-.045][Math.round(v*4)],q=r(y+Y)+[.026,.045,.045,.026,.026][Math.round(v*4)];return[cos(a)*q,Y,sin(a)*q]},40,4,true),0,y,0,tl,0,0);
  m.piece('hoops','Root',tone(J(L.flat(hoop(.2,.0)),L.flat(hoop(.74,.035)),[.2,.74].flatMap(y=>[-.05,.05].map(a=>put(rivet(0,0,0,.018,6),sin(a)*(r(y)+.045),y,-cos(a)*(r(y)+.045)))),[-1,1].map(s=>put(block(.09,.2,.025,[1,1,1],.008),s*(r(.86)+.045),.88,0,0,PI/2,0)),[-1,1].map(s=>put(tor(.035,.012,10,5),s*(r(.9)+.075),.93,0)),limb([[-.64,.93,0],[-.62,.98,.12],[-.45,1.05,.36],[-.0,1.08,.5],[.45,1.05,.36],[.62,.98,.12],[.64,.93,0]],()=>.015,34,7)),iron),{color:'#55504e',mat:'CorrodedMetal',shape:'Cylinder'});
  m.piece('grip','Root',tone(J(put(limb([[-.16,1.077,.49],[0,1.085,.502],[.16,1.077,.49]],t=>.038*(1+.12*sin(t*PI)),10,10),0,0,0)),(x,y,z)=>lerp(1,.6,figure(y*3,x,z*3,{f:20}))),{color:'#a0754a',mat:'Wood',shape:'Cylinder',shadow:false});
  const wy=.76;m.piece('water','Root',ok(L.fix(surf((u,v)=>{const a=u*TAU,q=v*(r(wy)-.03);return[cos(a)*q,wy+.006*sin(q*52+1)*ss(0,.1,q)*(1-q)+.003*sin(a*3+q*9),sin(a)*q]},36,16))),{color:'#25363a',mat:'Glass',shape:'Cylinder',trans:.25,refl:.35,shadow:false,ao:false});
  m.piece('scale','Root',J([...Array(18)].map((_,i)=>{const a=R.r(0,TAU),q=R.r(.2,.46);return put(lump(R.r(.008,.024),i+3,0,{flat:.18}),cos(a)*q,wy+.01,sin(a)*q)})),{color:'#4a4038',mat:'Slate',shape:'Ball',shadow:false});out.push(diet(bake(m,{res:90,k:.45,reach:5})))}
 return out};
