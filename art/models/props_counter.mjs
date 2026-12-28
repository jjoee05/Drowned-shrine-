// Things that live on counters, shelves and walls. Front = −Z. Origin bottom centre on y 0; wall things (clock_wall, certificate_frame, picture_frame) have their BACK on z 0.
// Extra looks: wandbox_open {groups:{wand='yes'}} shows a pale wand in the box; colour slots are named on each piece. hand-held ones have a bone Grip at the place you hold.
import {C,T,V,J,sh,lat,lathe,facet,cb,bx,tor,rod,pin,ball,cyl,put,scroll,boss,limb,surf,tube,extrude,flat,flatUp,text,scrib,quadsZ,twoSided,move,lean,shade,sprof,flameGeo,waxG,coil,chainAt,bake,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,sqrt} from './_props.mjs';
import {glassO,flameO} from './props_hero.mjs';
const Me={mat:'Metal'},ring=(n,f)=>Array.from({length:n},(_,i)=>f(i/n*2*PI,i)),cyS={shape:'Cylinder'},no={shadow:false},pap={color:C.paper,mat:'SmoothPlastic',shape:'Block'};
const mk=(k,n,h,f,b)=>{const m=k.model(n,{height:h}).bone('Root',null,[0,0,0]);f(m);return bake(m,b)};
const inkO={color:'#4a3226',shape:'Block',shadow:false,ao:false};
// a slab of pages with a wavy top: w×d, spine at x 0, side ±1
const pages=(w,d,h,s,curl=.05)=>surf((u,v)=>{const t=u<.5?u*2:2-u*2,top=u<.5,x=s*t*w,y=top?h*(1-.35*t*t)+curl*sin(min(1,t*1.25+.1)*PI*.62):0;return[x,y,(v-.5)*d*(1-.004*t)]},20,3);
const pageTop=(t,h,curl=.05)=>h*(1-.35*t*t)+curl*sin(min(1,t*1.25+.1)*PI*.62);
const onPage=(g,w,h,s,curl)=>move(g,(x,y,z)=>[x,pageTop(cl(abs(x)/w),h,curl)+.012,z]); // drape flat art on the page
// closed book lying flat, spine toward −X·side. returns {cover,pages,trim}
const book=(w,h,d,R)=>{const c=.028;return{cover:J(put(cb(w,c,d,.012),0,h-c/2,0),put(cb(w,c,d,.012),0,c/2,0),put(cyl(h/2,h/2,d,14),-w/2+.03,h/2,0,PI/2,0,0,[.42,1,1]),[-.32,-.12,.12,.32].map(z=>put(cyl(h/2+.012,h/2+.012,.035,12),-w/2+.03,h/2,z*d,PI/2,0,0,[.46,1,1]))),pages:J(shade(put(bx(w-.07,h-c*2,d-.06),.015,h/2,0),(x,y,z)=>.86+.14*sin(y*160))),trim:J([-.22,.22].map(z=>flatUp(quadsZ([[-w*.36,0,w*.36,0,.012]]),.02,h+.002,z*d*1.7)),flatUp(J(boss(.09*w,7,.012)),.02,h,0))}};
export default k=>{const o=[],R=rng(23),add=m=>o.push(m);
 add(mk(k,'candle',.95,m=>{ // chamber-stick with a finger loop
  m.piece('dish','Root',J(lat([[0,0],[.2,0],[.26,.03],[.29,.09],[.27,.09],[.23,.045],[.08,.035],[.07,.06],[.085,.13],[.1,.14],[.1,.155],[0,.155]],18),put(tor(.075,.016,14,6),.34,.1,0,0,0,0),put(cb(.08,.018,.05,.006),.3,.165,0,0,0,.2)),{color:C.brass,...Me,slot:'metal',...cyS});
  m.piece('wax','Root',J(put(J(waxG(.46,.085,R,7)),0,.13,0),sh(rod([0,.56,0],[.015,.63,0],.008,5),.2),put(ball(.07,.02,.05,8,5),.13,.05,.05)),{color:C.wax,slot:'wax',...cyS});
  m.piece('flame','Root',put(flameGeo(.62),.01,.61,0),{...flameO})}));
 add(mk(k,'candle_cluster',1.3,m=>{ // three stubs fused to a slate by years of wax
  const cs=[[.1,.1,.82,.12],[-.3,.02,.5,.105],[.38,-.14,.28,.125],[-.12,-.24,.17,.09]];
  m.piece('slate','Root',flat(move(cyl(.62,.66,.07,9),(x,y,z)=>[x*(1+.12*sin(z*5)),y+.035,z*.72+.04*sin(x*7)])),{color:'#59616b',mat:'Slate',...cyS});
  m.piece('wax','Root',J(cs.map(([x,z,h,r])=>[put(J(waxG(h,r,R,4)),x,.06,z),sh(rod([x,h+.03,z],[x+.015,h+.1,z],.008,5),.2),put(ball(r*1.7,.03,r*1.5,10,5),x,.07,z)])),{color:C.wax,slot:'wax',...cyS});
  m.piece('flame','Root',J(cs.slice(0,3).map(([x,z,h],i)=>put(flameGeo([.68,.55,.48][i]),x+.01,h+.08,z))),{...flameO})}));
 add(mk(k,'ledger',.35,m=>{const w=.78,d=1.08; // the day-book: red-ruled columns, a blot, a ribbon
  m.piece('cover','Root',J(put(cb(1.66,.045,1.16,.02),0,.024,0),ring(4,(a,i)=>put(cb(.16,.056,.16,.02),(i%2?1:-1)*.77,.026,(i<2?1:-1)*.52))),{color:C.leather,mat:'Leather',slot:'cover',shape:'Block'});
  m.piece('pages','Root',put(J(pages(w,d,.14,1),pages(w,d,.12,-1)),0,.045,0),{...pap,slot:'paper'});
  const L=[];const dr=(g,s,h)=>L.push(onPage(g,w,h,s));for(const s of[1,-1]){dr(flatUp(scrib(.36,.86,15,R,{w:.012}),s*.24,0,0),s,s>0?.14:.12);dr(flatUp(scrib(.12,.86,15,R,{w:.013}),s*.57,0,0),s,s>0?.14:.12)}
  m.piece('ink','Root',put(J(L,put(ball(.045,.008,.035,8,3),-.5,.14,-.34)),0,.045,0),inkO);
  const rl=[];for(const s of[1,-1])for(const x of[.46,.68])rl.push(onPage(flatUp(quadsZ([[0,-.5,0,.5,.008]]),s*x,0,0),w,s>0?.14:.12,s));
  m.piece('rule','Root',J(put(J(rl),0,.047,0),limb([[.02,.2,.5],[.03,.21,.1],[.0,.2,-.3],[.05,.18,-.56],[.09,.06,-.63],[.12,.02,-.72]],t=>.018,14,4)),{color:'#a5323a',mat:'Fabric',slot:'ribbon',shape:'Block',shadow:false})}));
 add(mk(k,'quill_ink',1.2,m=>{
  m.piece('pot','Root',lat([[0,0],[.15,0],[.18,.03],[.175,.15],[.1,.21],[.085,.25],[.11,.28],[.11,.3],[.07,.3],[.065,.2],[0,.18]],10),{color:'#1c3342',mat:'Glass',trans:.15,slot:'glass',...cyS});
  m.piece('trim','Root',J(put(tor(.092,.014,14,5),0,.235,0,PI/2),lat([[.17,.0],[.2,0],[.21,.02],[.19,.035]],12),put(cyl(.085,.09,.06,12),.3,.03,.1),rod([.3,.06,.1],[.3,.1,.1],.03,7)),{color:C.brass,...Me,slot:'metal',...cyS,...no});
  // goose feather: curved vane with splits, leaning
  const fea=twoSided(surf((u,v)=>{const s=(u-.5)*2,w=(sin(cl(v*1.08-.14)*PI)**.6*.105+.002)*(s>0?1.15:.75),sp=.02*(abs(s)>.6?1:0)*(floorish(v*13+s)%3==0?-1:.3);return[s*w*(1-.25*v*abs(s)),v*1.02+abs(s)*.07*(1-v*.4)+sp,-v*v*.26+abs(s)*.02]},6,26));
  const q=J(fea,limb([[0,-.16,.02],[0,.3,-.03],[0,.7,-.13],[0,1.0,-.25]],t=>.014*(1-.8*t),12,5));m.piece('feather','Root',put(q,.0,.2,.0,.12,.5,-.3),{color:'#e8e4da',mat:'Fabric',slot:'feather',shape:'Block'})}));
 function floorish(v){return Math.floor(v)}
 add(mk(k,'wand_cushion',.5,m=>{const P=(v,e)=>Math.sign(v)*abs(v)**e;
  m.piece('cloth','Root',(()=>{const g=new T.SphereGeometry(1,40,20);return shade(k.deform(g,(x,y,z)=>{const X=P(x,.5),Z=P(z,.5),pin=exp(-((X*X*6+Z*Z*9)))*.35,groove=.4*exp(-((z/.16)**2))*(1-.4*X*X),c=abs(X*Z);return[X*.92*(1+.05*c-.05*(1-abs(Z))),.2+y*.2*(1-pin*.3-(y>0?groove:0))+c*c*.012,Z*.55*(1+.05*c-.06*(1-abs(X)))]}),(x,y,z)=>.93+.07*sin(x*60+z*3))})(),{color:C.red,mat:'Fabric',slot:'cloth',shape:'Ball'});
  const pip=[];for(let i=0;i<=44;i++){const a=i/44*2*PI,X=P(cos(a),.5),Z=P(sin(a),.5),c=abs(X*Z);pip.push([X*.925*(1+.05*c-.05*(1-abs(Z))),.2+.01*sin(i*1.7),Z*.555*(1+.05*c-.06*(1-abs(X)))])}
  const tas=[-1,1].flatMap(s=>[-1,1].map(t=>put(J(pin(0,.0,0,.05,9),put(lathe([[0,.02],[.03,.0],[.045,-.09],[.055,-.13],[0,-.13]],8),0,-.02,0)),s*.83,.2,t*.5,t*.5,0,-s*.35)));
  m.piece('trim','Root',J(tube(pip,.02,88,5),tas),{color:C.gold,...Me,slot:'trim',shape:'Block',...no})}));
 // wand boxes: 2.0 long along Z, label on the −Z end. A wand fits at scale 0.58
 const lab=(x,y,z)=>[put(cb(.3,.19,.012,.004),x,y,z)],labInk=(x,y,z,t)=>[put(text(t,.07,{w:.16}),x,y+.03,z-.009),put(quadsZ([[-.1,0,.1,0,.012],[-.1,-.03,.05,-.03,.01]]),x,y-.03,z-.009)];
 add(mk(k,'wandbox',.32,m=>{m.piece('box','Root',J(put(cb(.4,.2,1.96,.012),0,.1,0),put(lean(cb(.425,.12,2.0,.014),0,.03),0,.25,0)),{color:C.red,mat:'Fabric',slot:'box',shape:'Block'});
  m.piece('label','Root',J(lab(0,.15,-1.0),put(cb(.02,.33,.012,.004),.0,.155,-.985)),{...pap,...no,slot:'label'});m.piece('ink','Root',J(labInk(0,.15,-1.007,'No.7')),{...inkO});
  m.piece('band','Root',J(put(cb(.44,.325,.07,.01),0,.155,.45)),{color:C.old,mat:'Fabric',slot:'ribbon',shape:'Block',...no})}));
 add(mk(k,'wandbox_open',.4,m=>{const t=.022;
  m.piece('box','Root',J(put(cb(.44,.03,2,.01),0,.015,0),[-1,1].map(s=>[put(cb(t,.2,2,.006),s*.21,.11,0),put(cb(.44,.2,t,.006),0,.11,s*.99)]),put(J(put(cb(.47,.025,2.04,.01),0,.0125,0),[-1,1].map(s=>[put(cb(t,.11,2.04,.006),s*.225,.06,0),put(cb(.47,.11,t,.006),0,.06,s*1.01)])),.56,.0,-.12,0,.13,0)),{color:C.red,mat:'Fabric',slot:'box',shape:'Block'});
  m.piece('silk','Root',J(shade(twoSided(surf((u,v)=>{const x=(u-.5)*.4,z=(v-.5)*1.95;return[x,.1-.055*exp(-((x/.085)**2))+.012*sin(z*14+sin(x*20)*2)*(1-exp(-((x/.12)**2))),z]},10,20)),(x,y,z)=>lerp(.62,1,ss(.04,.1,y)))),{color:'#e9dcc4',mat:'Fabric',slot:'silk',shape:'Block',...no});
  m.piece('paper','Root',J(put(cb(.4,.006,1.9,.002),.56,.03,-.12,0,.13,0),put(cb(.2,.006,.5,.002),.58,.036,-.3,0,.5,.03)),{...pap,...no});
  m.piece('ink','Root',flatUp(scrib(.14,.42,7,R,{w:.012}),.58,.044,-.3,.5),inkO);
  m.piece('wand','Root',put(J(lathe(sprof([[0,-.8],[.04,-.79],[.05,-.74],[.03,-.7],[.045,-.55],[.035,-.42],[.05,-.38],[.028,-.33],[.022,.1],[.012,.78],[0,.8]],2),10),coil(.048,-.68,-.46,5,.006,50,4)),0,.11,.02,-PI/2,0,0),{color:C.pale,mat:'Wood',slot:'wood',group:'wand:yes',...cyS,...no})}));
 add(mk(k,'wandbox_stack',1.25,m=>{const cols=[[],[],[],[]],L=[],I=[],Q=rng(77);let n=0;const one=(x,y,z,ry,rz)=>{const c=n++%4,M=g=>put(g,x,y,z,0,ry,rz);cols[c].push(M(J(put(cb(.4,.18,1.96,.012),0,.09,0),put(cb(.42,.11,2,.012),0,.225,0))));if(n%5!=0){L.push(M(J(put(cb(.29,.17,.012,.004),0,.14,-1.004))));I.push(M(J(put(quadsZ([[-.09,.03,.07,.03,.03],[-.09,-.02,.09,-.02,.012],[-.09,-.045,.03,-.045,.012]]),0,.14,-1.012))))}};
  for(const[x,h]of[[-.46,3],[0,4],[.45,2]])for(let i=0;i<h;i++)one(x+Q.r(-.04,.04),i*.285,Q.r(-.09,.09),Q.r(-.06,.06),0);one(.5,.57,.05,.5,0);
  ['#7c1526','#3d6f5a','#27395c','#a87f4a'].forEach((c,i)=>m.piece('box'+(i+1),'Root',J(cols[i]),{color:c,mat:'Fabric',slot:'box'+(i+1),shape:'Block'}));m.piece('label','Root',J(L),{...pap,...no});m.piece('ink','Root',J(I),inkO)}));
 add(mk(k,'teapot_set',1.05,m=>{const china={color:'#d9c9a3',slot:'china',mat:'SmoothPlastic',refl:.04};
  const cup=(x,z,a)=>put(J(lathe(sprof([[0,.02],[.07,.02],[.1,.05],[.155,.15],[.17,.21],[.155,.205],[.13,.12],[0,.06]],1),12),lathe([[0,0],[.1,0],[.22,.035],[.215,.045],[.1,.022],[0,.02]],12),put(tor(.05,.014,10,5),.19,.13,0)),x,.09,z,0,a,0);
  m.piece('pot','Root',J(put(J(lathe(sprof([[0,0],[.2,0],[.22,.04],[.34,.17],[.37,.33],[.3,.48],[.18,.55],[.17,.57]],2),18),lathe(sprof([[.19,.56],[.17,.6],[.08,.65],[.05,.67],[.075,.72],[.05,.77],[0,.775]],1),12),limb([[-.3,.2,0],[-.45,.25,0],[-.52,.4,0],[-.62,.52,0]],t=>lerp(.085,.04,t),7,8),limb([[.3,.45,0],[.46,.5,0],[.54,.36,0],[.47,.2,0],[.33,.15,0]],()=>.028,10,6)),-.22,.09,.1,0,-.35,0),cup(.5,-.2,.6),cup(.42,.33,-1)),{...china,...cyS});
  m.piece('tray','Root',J(put(J(lat([[0,0],[.86,0],[.9,.03],[.94,.1],[.915,.1],[.87,.045],[0,.04]],24,.014,.9)),0,.0,0,0,0,0,[1,1,.72]),[-1,1].map(s=>limb([[s*.88,.08,-.16],[s*1.03,.14,-.1],[s*1.05,.15,.05],[s*.88,.08,.16]],()=>.02,10,5))),{color:C.brass,...Me,slot:'metal',...cyS});
  m.piece('glaze','Root',J(put(J(put(tor(.368,.012,24,5),0,.32,0,PI/2),ring(6,a=>put(J(boss(.08,6,.02)),sin(a)*.355,.21,cos(a)*.355,.45,a+PI,0,1))),-.22,.09,.1,0,-.35,0),[[.5,-.2],[.42,.33]].map(([x,z])=>put(tor(.163,.007,16,4),x,.295,z,PI/2))),{color:'#2f5c86',slot:'glaze',...no,...cyS});
  m.piece('tea','Root',J([[.5,-.2],[.42,.33]].map(([x,z])=>put(cyl(.143,.143,.01,14),x,.255,z))),{color:'#6b3a1c',...no,...cyS})}));
 // bottles
 const cork=(r,y,h=.1)=>put(lat([[0,0],[r*.85,0],[r,h*.4],[r*1.05,h],[0,h]],9,.01),0,y,0),glO=(c)=>({color:c,mat:'Glass',trans:.35,slot:'glass',shape:'Cylinder',ao:false}),lq=c=>({color:c,mat:'SmoothPlastic',slot:'liquid',...cyS,...no,ao:false});
 const tagB=(w,h,r,y)=>surf((u,v)=>{const a=(u-.5)*w/r;return[sin(a)*r,y+(v-.5)*h,-cos(a)*r]},6,1);const tagF=(...a)=>{const g=tagB(...a);const p=g.attributes.position,n=g.attributes.normal;return twoSided(g)};
 add(mk(k,'bottle_a',.85,m=>{const p=sprof([[0,0],[.16,0],[.25,.1],[.27,.25],[.2,.4],[.08,.5],[.07,.6]],3);m.piece('glass','Root',J(lathe(p,18),lat([[.07,.6],[.1,.61],[.1,.65],[.07,.66]],12)),glO('#3f8f6a'));m.piece('liquid','Root',lathe([...sprof([[0,.025],[.15,.025],[.235,.11],[.252,.25],[.235,.32]],2),[0,.32]],14),lq('#58c08a'));m.piece('cork','Root',J(cork(.066,.62)),{color:C.oak,mat:'Wood',...cyS,...no});m.piece('string','Root',J([.5,.525].map(y=>put(tor(.088,.011,12,4),0,y,0,PI/2)),put(tor(.03,.009,8,4),.09,.49,-.05),limb([[.08,.52,-.03],[.16,.42,-.12],[.2,.33,-.16]],()=>.008,5,4)),{color:C.rope,mat:'Fabric',...no,...cyS});m.piece('label','Root',put(cb(.13,.17,.012,.004),.2,.25,-.19,-.1,-.7,.15),{...pap,...no})}));
 add(mk(k,'bottle_b',.98,m=>{m.piece('glass','Root',J(facet([[0,0],[.15,0],[.18,.03],[.18,.52],[.15,.6],[.06,.68],[.055,.82]],6),facet([[.055,.8],[.09,.82],[.09,.86],[.05,.87]],6)),{...glO('#a83a4c')});m.piece('liquid','Root',facet([[0,.03],[.15,.03],[.155,.4],[0,.41]],6),lq('#d14a52'));m.piece('stopper','Root',J(lathe([[0,.84],[.045,.84],[.05,.89]],8),flat(ball(.075,.085,.075,7,5).translate(0,.95,0))),{color:'#c98a90',mat:'Glass',trans:.2,...no});m.piece('label','Root',tagF(.2,.26,.187,.28),{...pap,...no});m.piece('ink','Root',J(put(text('XII',.09,{w:.2}),0,.33,-.187),put(quadsZ([[-.06,0,.06,0,.012],[-.06,-.04,.03,-.04,.012]]),0,.25,-.187)),inkO)}));
 add(mk(k,'bottle_c',.7,m=>{m.piece('glass','Root',J(lathe(sprof([[0,0],[.24,0],[.28,.06],[.27,.3],[.22,.4],[.12,.44],[.12,.52]],3),18),lat([[.12,.5],[.16,.51],[.16,.55],[.12,.56]],14)),glO('#3b6fb0'));m.piece('liquid','Root',lathe([[0,.025],[.225,.025],[.255,.07],[.25,.24],[0,.245]],14),lq('#4f9be0'));m.piece('cork','Root',J(put(J(lat([[0,0],[.1,0],[.125,.09],[.13,.14],[0,.15]],10,.02)),0,.52,0,.06,0,.08)),{color:C.oak,mat:'Wood',...cyS,...no});m.piece('wax','Root',J(lathe(sprof([[.105,.56],[.155,.57],[.17,.52],[.165,.47],[.13,.46]],2),12),ring(5,(a,i)=>limb([[sin(a)*.163,.5,cos(a)*.163],[sin(a)*.185,.42-.02*(i%3),cos(a)*.185],[sin(a)*.245,.36-.035*(i%3),cos(a)*.245]],t=>.02*(t>.9?.6:1),5,5))),{color:C.red,slot:'wax',...cyS,...no});m.piece('label','Root',tagF(.24,.16,.3,.18),{...pap,...no})}));
 add(mk(k,'jar_samples',1.05,m=>{ // slivers of every wood he ever refused to buy
  m.piece('glass','Root',J(lathe(sprof([[0,0],[.27,0],[.31,.05],[.31,.66],[.25,.76],[.25,.82]],2),20),put(tor(.255,.018,20,5),0,.8,0,PI/2)),glO('#cfe0d8'));
  const st=[[],[]];for(let i=0;i<13;i++){const a=R.r(0,6.28),q=R.r(.03,.2),h=R.r(.4,.7);st[i%2].push(put(cyl(R.r(.014,.024),R.r(.02,.034),h,6),cos(a)*q,.05+h/2,sin(a)*q,sin(a)*.22,0,-cos(a)*.22))}
  m.piece('sticks','Root',J(st[0]),{color:C.pale,mat:'Wood',...no});m.piece('sticks2','Root',J(st[1]),{color:C.dark,mat:'Wood',...no});
  m.piece('lid','Root',J(lat([[0,.8],[.28,.8],[.3,.83],[.3,.88],[.22,.93],[.06,.95],[.04,.98],[.07,1.03],[.05,1.08],[0,1.09]],16)),{color:C.walnut,mat:'Wood',slot:'wood',...cyS});
  m.piece('label','Root',tagF(.34,.24,.332,.36),{...pap,...no});m.piece('ink','Root',J(put(text('ASH.',.075,{w:.18}),0,.4,-.341),put(scrib(.2,.1,2,R,{w:.012}),0,.32,-.341)),inkO)}));
 const bk=(m,id,w,h,d,x,y,z,ry,c)=>{const b=book(w,h,d,R),M=g=>put(g,x,y,z,0,ry,0);m.piece(id,'Root',M(b.cover),{color:c,mat:'Leather',slot:id,shape:'Block'});return[M(b.pages),M(b.trim)]};
 add(mk(k,'book_stack',.95,m=>{const a=[bk(m,'book1',1.2,.27,.88,0,0,0,.06,C.red),bk(m,'book2',1.05,.2,.8,.03,.27,.02,-.16,C.green),bk(m,'book3',.95,.24,.7,-.05,.47,-.01,.3,C.blue)];m.piece('pages','Root',J(a.map(q=>q[0])),{...pap});m.piece('gilt','Root',J(a.map(q=>q[1]),limb([[.3,.72,-.05],[.45,.68,-.36],[.47,.5,-.42],[.44,.38,-.44]],()=>.02,8,4)),{color:C.gold,...Me,shape:'Block',...no})}));
 add(mk(k,'book_open',.35,m=>{const w=.62,d=.88; // a picture book: a dragon drawn by someone who has seen one leave
  m.piece('cover','Root',J(put(cb(1.34,.04,.95,.018),0,.02,0)),{color:C.blue,mat:'Leather',slot:'cover',shape:'Block'});m.piece('pages','Root',put(J(pages(w,d,.15,1),pages(w,d,.1,-1)),0,.04,0),{...pap,slot:'paper'});
  const L=[onPage(flatUp(scrib(.46,.36,7,R,{w:.014}),.31,0,-.2),w,.15,1),onPage(flatUp(text('WYRMS',.075,{w:.2}),.31,0,.05),w,.15,1),onPage(flatUp(scrib(.46,.3,5,R,{w:.014}),.31,0,.26),w,.15,1)];
  const z=(...q)=>quadsZ(q.slice(0,-1).map((p,i)=>[...p,...q[i+1],.016]));L.push(onPage(flatUp(J(z([-.2,-.05],[-.1,.05],[0,.02],[.08,.1],[.16,.12],[.2,.07],[.13,.05]),z([-.1,.05],[-.12,.24],[0,.16],[.05,.25],[.06,.09]),z([-.2,-.05],[-.24,-.12],[-.16,-.13]),z([-.05,.02],[-.05,-.08]),z([.05,.03],[.06,-.08]),scrib(.4,.14,3,R,{w:.013}).translate(0,-.27,0)),-.31,0,.03),w,.1,-1));
  m.piece('ink','Root',put(J(L),0,.04,0),inkO);m.piece('ribbon','Root',limb([[0,.2,.42],[.02,.2,0],[-.02,.19,-.44],[-.07,.05,-.52],[-.1,.02,-.62]],()=>.016,12,4),{color:C.red,mat:'Fabric',slot:'ribbon',...no})}));
 add(mk(k,'records_book',.62,m=>{const w=1.5,h=.5,d=1.2; // three ledgers bound as one, brass-cornered, chained shut on Sundays
  m.piece('cover','Root',J(put(cb(w,.07,d,.025),0,h-.035,0),put(cb(w,.07,d,.025),0,.035,0),put(cyl(h/2,h/2,d,16),-w/2+.05,h/2,0,PI/2,0,0,[.5,1,1]),[-.36,-.12,.12,.36].map(z=>put(cyl(h/2+.022,h/2+.022,.06,16),-w/2+.05,h/2,z*d,PI/2,0,0,[.54,1,1])),put(cb(1.0,.02,.75,.01),.06,h+.005,0)),{color:'#4a2f22',mat:'Leather',slot:'cover',shape:'Block'});
  m.piece('pages','Root',shade(J(move(put(new T.BoxGeometry(w-.1,h-.14,d-.09,1,14,1),.02,h/2,0),(x,y,z)=>[x+.014*sin(y*70),y,z+.01*sin(y*90)])),(x,y)=>.84+.16*sin(y*95)),{...pap});
  const cor=(x,z)=>[-1,1].map(s=>put(extrude([[0,0],[.26,0],[.2,.09],[.09,.2],[0,.26]],.03,.008),x*(w/2+.012),s>0?h+.004:-.0+.0,z*(d/2+.012),PI/2,0,0,[-x,-z,1])),cl2=[-.3,.3].map(z=>[put(cb(.36,.03,.11,.01),w/2-.15,h+.012,z),put(cb(.03,h+.02,.11,.01),w/2+.02,h/2,z),pin(w/2-.27,h+.03,z,.03),put(cb(.05,.1,.15,.015),w/2+.03,h*.52,z)]);
  m.piece('brass','Root',J([-1,1].flatMap(x=>[-1,1].map(z=>cor(x,z)[0])),cl2,put(J(boss(.17,8,.02)),0.02,h+.02,0,PI/2),put(tor(.24,.016,24,5),.02,h+.018,0,PI/2)),{color:C.brass,...Me,slot:'metal',shape:'Block',...no})}));
 return o};
