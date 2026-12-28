// THE THREADING DESK: where the core goes into the wand (the CORE step), seen as close as the maker's board. Owner: craftsteps (away).
// Authored at wand scale (a wand is 3.2 long); world/CoreBench.luau places everything 4x bigger. All detail is geometry + vertex shade.
// Models: core_vice (stand, jaws, socket), core_cup (brass threading funnel that sits on the pommel), core_brace (the bit and brace that bores it),
//   core_tray (baize-lined tray with six long troughs, labels at the near end), core_tools (bodkin, tweezers, loupe, wax, brush), core_candle,
//   and the cores themselves, each lying along +Z with its LEADING END at the origin (bone Head), so a script slides it down the bore head first:
//   core_feather (owl), core_whisker (troll), core_hair (unicorn), core_scale (drowned serpent), core_plume (phoenix), core_string (dragon heartstring; slot glow = its colour).
import {C,T,V,J,sh,lat,lathe,limb,surf,tube,tor,rod,pin,ball,put,twoSided,move,flat,bake,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,strands,deform,TAU,n2,fbm,tone,profile,rings,turn,figure} from './_still.mjs';
const S={pack:'core'};
export default k=>{const out=[];const R=rng(4411);const M=(n,h)=>k.model(n,{height:h,...S}).bone('Root',null,[0,0,0]);
 {// ---- vice: a heavy elm foot, a post, two leather-faced jaws on a wing-nut screw, a cork-lined socket for the tip. The wand stands tip down, pommel up, on the Y axis
  const m=M('core_vice',2.2);const grain=(x,y,z)=>lerp(1.05,.6,figure(x,y,z,{f:9,px:.6,seed:3}))*lerp(.8,1.05,fbm(x*6,z*6+y*9,2));
  m.piece('foot','Root',J(tone(deform(new T.BoxGeometry(1.5,.22,1.1,14,3,10),(x,y,z)=>{const e=max(abs(x)/.75,abs(z)/.55);return[x*(1-.03*ss(.8,1,e)),y+.11-.03*ss(.86,1,e)*(y>0?1:0)+.006*fbm(x*8,z*8,2)*(y>0?1:0),z*(1-.03*ss(.8,1,e))]}),grain)),{color:'#5b3f2b',mat:'Wood',shape:'Block'});
  m.piece('post','Root',J(tone(put(lat([[0,0],[.13,0],[.14,.03],[.1,.06],[.085,.12],[.09,.5],[.075,.9],[.085,1.02],[.11,1.05],[.11,1.1],[.07,1.13],[0,1.13]],24,.006),-.42,.22,-.22),grain),
    tone(put(new T.BoxGeometry(.5,.1,.14,6,2,2),-.2,1.0,-.22),grain)),{color:'#5b3f2b',mat:'Wood',shape:'Cylinder'});
  // socket for the tip, cork lined
  m.piece('socket','Root',J(put(lat([[.12,0],[.14,.01],[.14,.09],[.11,.12],[.06,.12],[.045,.04],[0,.04]],24,.005),0,.22,0)),{color:'#3a2c22',mat:'Wood',shape:'Cylinder'});
  m.piece('cork','Root',J(put(tone(lathe([[.058,.125],[.04,.05],[0,.045]],18),(x,y,z)=>lerp(.7,1.05,n2(x*90,z*90+y*60))),0,.22,0)),{color:'#b08a5a',mat:'Fabric',shape:'Cylinder',shadow:false,ao:false});
  // jaws: two curved cheeks round the shaft at y 1.0, leather pads, an iron screw with a butterfly nut
  const cheek=s=>tone(deform(new T.BoxGeometry(.07,.26,.3,2,6,10),(x,y,z)=>[x+s*(.085+.06*(z/.15)**2),y+1.0,z]),grain);
  m.piece('jaws','Root',J(cheek(1),cheek(-1)),{color:'#6a4a32',mat:'Wood',shape:'Block'});
  m.piece('pads','Root',J([1,-1].map(s=>put(deform(new T.BoxGeometry(.016,.2,.2,1,3,6),(x,y,z)=>[x+s*(.058+.05*(z/.15)**2),y+1.0,z]),0,0,0))),{color:'#7a4a2e',mat:'Leather',shape:'Block',shadow:false});
  m.piece('screw','Root',J(rod([-.26,1.0,.11],[.3,1.0,.11],.016,8),put(tor(.03,.012,10,5),.2,1.0,.11,0,PI/2,0),[1,-1].map(s=>put(flat(ball(.05,.016,.028,6,3)),.2,1.0+s*.05,.11,0,0,s*.5)),put(flat(ball(.026,.026,.02,6,3)),-.27,1.0,.11),
    ...Array.from({length:14},(_,i)=>put(tor(.017,.003,8,3),-.2+i*.028,1.0,.11,0,PI/2,0))),{color:'#3d3a3c',mat:'Metal',shape:'Cylinder',shadow:false,refl:.1});out.push(bake(m,{floor:true,k:.5,res:70,reach:6}))}
 {// ---- threading cup: a brass funnel with a knurled rim that sits over the pommel; the core goes in here. Origin = the mouth, opening up (+Y)
  const m=M('core_cup',.4);
  m.piece('cup','Root',J(lat([[.035,-.3],[.12,-.3],[.125,-.28],[.125,-.1],[.1,-.06],[.075,-.03],[.14,0],[.15,.012],[.145,.03],[.07,.004],[.04,-.05],[.034,-.12],[.034,-.3]],36,.004),
    Array.from({length:30},(_,i)=>{const a=i/30*TAU;return put(flat(ball(.008,.012,.008,4,2)),cos(a)*.15,.012,sin(a)*.15)})),{color:'#b08a3c',mat:'Metal',shape:'Cylinder',refl:.18});
  m.piece('dark','Root',J(put(sh(new T.CircleGeometry(.036,16),.2),0,-.11,0,-PI/2,0,0)),{color:'#0d0a08',mat:'SmoothPlastic',shape:'Cylinder',shadow:false,ao:false});
  m.piece('thumb','Root',J(rod([.12,-.2,0],[.2,-.2,0],.012,6),put(flat(ball(.03,.03,.012,6,3)),.21,-.2,0,0,PI/2,0)),{color:'#8f6c2c',mat:'Metal',shape:'Cylinder',shadow:false});out.push(m)}
 {// ---- bit and brace: a cranked beech brace with a brass pad on top and a long spoon bit. Origin = the cutting tip, bit pointing down (-Y)
  const m=M('core_brace',1.6);const g=(x,y,z)=>lerp(1.05,.62,figure(x,y,z,{f:14,px:.3,seed:9}));
  const crank=tone(limb([[0,.62,0],[0,.75,0],[.02,.82,0],[.2,.86,0],[.24,.92,0],[.24,1.18,0],[.2,1.24,0],[.02,1.28,0],[0,1.34,0],[0,1.46,0]],t=>.042*(1+.25*exp(-(((t-.5)/.12)**2))),70,12),g);
  m.piece('brace','Root',J(crank,tone(put(lat([[0,0],[.1,0],[.115,.02],[.11,.05],[.06,.075],[0,.08]],24,.005),0,1.46,0),g)),{color:'#a07a4c',mat:'Wood',shape:'Cylinder'});
  m.piece('bit','Root',J(lat([[0,0],[.012,.004],[.02,.03],[.022,.08],[.02,.5],[.03,.54],[.034,.6],[.03,.64],[0,.64]],12,.003),
    put(deform(new T.CylinderGeometry(.021,.021,.4,10,10,true),(x,y,z)=>{const a=Math.atan2(z,x),k2=cl(.5+.5*cos(a-y*18));return[x*(1-.45*k2),y,z*(1-.45*k2)]}),0,.26,0)),{color:'#6f7178',mat:'Metal',shape:'Cylinder',refl:.2});
  m.piece('ferrule','Root',J(put(tor(.04,.01,14,5),0,.64,0,PI/2,0,0),put(tor(.044,.008,14,5),0,1.44,0,PI/2,0,0)),{color:'#b08a3c',mat:'Metal',shape:'Cylinder',shadow:false});out.push(bake(m,{floor:false,k:.5,res:70,reach:5}))}
 {// ---- tray: walnut, six long troughs lined with green baize, a brass label holder on each, one corner chewed by something
  const m=M('core_tray',.2);const W=2.5,D=2.2,nx=6,nz=1,wall=.05,h=.16;const gs=[],bz=[],lb=[];
  const g=(x,y,z)=>lerp(1.05,.58,figure(x,y,z,{f:11,px:.2,pz:.7,seed:5}))*lerp(.82,1.05,fbm(x*5,z*5,2));
  gs.push(tone(put(new T.BoxGeometry(W,.04,D,16,1,10),0,.02,0),g));
  for(let i=0;i<=nx;i++)gs.push(tone(put(new T.BoxGeometry(wall,h,D,1,3,10),-W/2+i*W/nx,h/2,0),g));for(let j=0;j<=nz;j++)gs.push(tone(put(new T.BoxGeometry(W,h,wall,16,3,1),0,h/2,-D/2+j*D/nz),g));
  for(let i=0;i<nx;i++)for(let j=0;j<nz;j++){const cx=-W/2+(i+.5)*W/nx,cz=-D/2+(j+.5)*D/nz;bz.push(put(tone(deform(new T.PlaneGeometry(W/nx-wall,D/nz-wall,8,8),(x,y,z)=>[x,y,.012*fbm(x*9+i,y*9+j,2)]),(x,y,z)=>lerp(.7,1.08,fbm(x*30+i*7,y*30+j*3,2))),cx,.044,cz,-PI/2,0,0));
   lb.push(put(new T.BoxGeometry(.3,.07,.012),cx,h*.55,cz+D/nz/2-wall/2-.008))}
  m.piece('wood','Root',J(gs),{color:'#4a3122',mat:'Wood',shape:'Block'});m.piece('baize','Root',J(bz),{color:'#2f5a45',mat:'Fabric',shape:'Block',shadow:false,ao:false});
  m.piece('labels','Root',J(lb),{color:'#d8c79a',mat:'Plaster',shape:'Block',shadow:false,ao:false});
  m.piece('holders','Root',J(lb.map(g2=>{g2.computeBoundingBox();const c=g2.boundingBox.getCenter(V(0,0,0));return[put(new T.BoxGeometry(.33,.012,.02),c.x,c.y-.04,c.z+.004),put(new T.BoxGeometry(.012,.09,.02),c.x-.16,c.y,c.z+.004),put(new T.BoxGeometry(.012,.09,.02),c.x+.16,c.y,c.z+.004)]})),{color:'#b08a3c',mat:'Metal',shape:'Block',shadow:false});out.push(bake(m,{floor:true,k:.55,res:80,reach:6}))}
 // ---- the cores. Leading end at the origin, body along +Z, lying just above y = 0
 const core=(n,len)=>k.model(n,{height:.2,...S}).bone('Root',null,[0,0,0]).bone('Head','Root',[0,0,0]).bone('Tail','Root',[0,0,len]);
 {// owl feather: broad, soft-edged, barred brown and cream, a fringe along the leading edge that makes it silent
  const m=core('core_feather',1.9),L=1.9,arc=t=>[.05*sin(t*PI),.03+.03*sin(t*PI),t*L],NV=96;
  const vane=s=>surf((u,v)=>{const t=lerp(.14,1,v),[x,y,z]=arc(t),w=(s>0?.3:.2)*sin(cl(v*1.02)*PI)**.5*(1-.15*v)*(1+.06*sin(t*190)),e=u*w;return[x+s*e*.95,y-.06*u*u+.01*sin(u*PI)+.004*sin(t*TAU*40),z+e*.35]},7,NV);
  const bar=(x,y,z)=>{const t=z/L;return lerp(.5,1.12,ss(.35,.65,.5+.5*sin(t*TAU*6.5+abs(x)*5)))*(.86+.14*sin(t*TAU*40))*lerp(1.15,.9,abs(x)/.3)};
  m.piece('vane','Root',twoSided(J(tone(vane(1),bar),tone(vane(-1),bar))),{color:'#a98f6c',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  m.piece('quill','Root',J(limb(Array.from({length:9},(_,i)=>arc(i/8)),t=>lerp(.02,.004,t**.8),36,7)),{color:'#e2d6bd',mat:'SmoothPlastic',shape:'Cylinder',shadow:false});
  m.piece('fluff','Root',strands(Array.from({length:60},(_,i)=>{const t=R.r(.1,.26),[x,y,z]=arc(t),s=i%2?1:-1,l=R.r(.08,.22);return{pts:[[x,y,z],[x+s*l*.5,y+R.r(.01,.07),z+l*.2],[x+s*l,y+R.r(-.01,.06),z+l*R.r(.2,.7)]],r:.006,c:R.r(.75,1)}}),4,3),{color:'#d9cdb6',mat:'Fabric',shape:'Ball',shadow:false,ao:false});out.push(m)}
 {// troll whisker: thick as wire, kinked where he chewed it, a root bulb with a scrap of grey skin, a fleck of moss
  const m=core('core_whisker',1.7);const P=[[0,.03,0],[.02,.035,.3],[-.05,.04,.6],[.03,.09,.82],[.1,.05,.95],[.02,.035,1.25],[-.03,.03,1.5],[0,.035,1.66]];
  m.piece('whisker','Root',J(tone(limb(P,t=>lerp(.008,.028,t**.7)*(1+.12*sin(t*90)),90,8,(t,q)=>1+.1*sin(q*4+t*40)),(x,y,z)=>lerp(.6,1.05,n2(z*40,x*60)))),{color:'#3c3a34',mat:'SmoothPlastic',shape:'Cylinder',refl:.08});
  m.piece('root','Root',J(put(deform(ball(.05,.04,.06,10,7),(x,y,z)=>[x*(1+.3*n2(z*30,y*30)),y,z]),0,.04,1.68)),{color:'#8a8f86',mat:'Slate',shape:'Ball'});
  m.piece('moss','Root',J(Array.from({length:7},(_,i)=>put(flat(ball(R.r(.012,.02),.01,R.r(.012,.02),4,2)),R.r(-.03,.05),.06,R.r(.75,.95)))),{color:'#6f8a4a',mat:'Fabric',shape:'Ball',shadow:false});out.push(m)}
 {// unicorn hair: a hank of long silver hair, tied twice with blue thread, the free ends fanning
  const m=core('core_hair',1.8);const L=[];for(let i=0;i<90;i++){const a=R.r(0,TAU),r=R.r(0,.028),ox=cos(a)*r,oy=.035+sin(a)*r*.6,sp=R.r(-.12,.12),sv=R.r(0,.05);
   L.push({pts:[[ox*.3,oy,0],[ox,oy,.4],[ox*.6,oy,.9],[ox*.7,oy,1.3],[ox+sp*.5,oy+sv*.4,1.55],[ox+sp,max(.01,oy+sv-.03),1.8]],r:.0045,c:R.r(.8,1.05)})}
  m.piece('hair','Root',strands(L,10,3),{color:'#e8ecf2',mat:'SmoothPlastic',shape:'Cylinder',shadow:false,ao:false,refl:.25});
  m.piece('ties','Root',J([.35,1.3].map(z=>put(tor(.034,.007,14,5),0,.035,z)),limb([[.03,.04,1.3],[.07,.02,1.36],[.05,.012,1.44]],()=>.004,6,4)),{color:'#3b5b8c',mat:'Fabric',shape:'Cylinder',shadow:false});out.push(m)}
 {// drowned serpent scale: five overlapping scales still on a strip of skin, each ridged down the middle, green going to black
  const m=core('core_scale',1.5);const sc=[];for(let i=0;i<6;i++){const z=.08+i*.25,w=.11+.02*sin(i*2),g=surf((u,v)=>{const x=(u-.5)*2*w*sin(cl(v*1.05+.05)*PI)**.6;return[x,.02+.045*v-.5*x*x/w+.012*exp(-((x/.012)**2)),v*.34]},8,8);
   sc.push(put(tone(g,(x,y,z2)=>lerp(.55,1.1,z2/.34)*(.8+.2*sin(z2*120))*lerp(1,.7,exp(-((x/.01)**2)))),R.r(-.01,.01),.012,z-.04,R.r(-.06,.06),R.r(-.1,.1),R.r(-.1,.1)))}
  m.piece('scales','Root',twoSided(J(sc)),{color:'#2f6b5c',mat:'SmoothPlastic',shape:'Ball',refl:.3,ao:false});
  m.piece('skin','Root',J(limb([[0,.012,0],[.01,.014,.5],[-.01,.012,1],[0,.012,1.5]],t=>.03*sin(cl(t*.98+.02)*PI)**.3+.004,24,6)),{color:'#1d2a28',mat:'Leather',shape:'Cylinder'});out.push(m)}
 {// phoenix ember-plume: a curled feather whose barbs end in coals. The coals are a separate glowing piece (slot glow)
  const m=core('core_plume',1.7),L=1.7,arc=t=>[.12*sin(t*2.2),.04+.1*t*t,t*L-.15*t*t],barbs=[],em=[];
  for(let i=0;i<64;i++){const t=.12+.86*(i/63),[x,y,z]=arc(t),s=i%2?1:-1,l=.26*sin(cl(t*1.05)*PI)**.6+.04,q=[x+s*l*.9,y+.05*sin(i)+.02,z+l*.45];barbs.push({pts:[[x,y,z],[(x+q[0])/2,y+.03,(z+q[2])/2+.02],q],r:.009,c:lerp(1.1,.75,i%3/2)});if(i%3==0)em.push(put(ball(.009,.009,.009,5,3),...q))}
  m.piece('barbs','Root',strands(barbs,5,3),{color:'#d4532a',mat:'SmoothPlastic',shape:'Ball',shadow:false,ao:false});
  m.piece('quill','Root',J(limb(Array.from({length:9},(_,i)=>arc(i/8)),t=>lerp(.016,.004,t),30,6)),{color:'#e8b060',mat:'SmoothPlastic',shape:'Cylinder',shadow:false});
  m.piece('embers','Root',J(em),{color:'#ffb04a',slot:'glow',mat:'Neon',shape:'Ball',shadow:false,ao:false});out.push(m)}
 {// dragon heartstring: three sinews laid up like rope, dark outside, with a seam of light where they meet. Slot glow takes the dragon's colour
  const m=core('core_string',1.8),L=1.8,ax=t=>[.04*sin(t*5),.045+.012*sin(t*9),t*L],ply=[];
  for(let p=0;p<3;p++)ply.push(tone(limb(Array.from({length:70},(_,i)=>{const t=i/69,[x,y,z]=ax(t),q=t*26+p*TAU/3,r=.02*(1-.5*t**3);return[x+cos(q)*r,y+sin(q)*r,z]}),t=>.019*(1-.45*t**3)*(t<.03?.6:1),138,7),(x,y,z)=>lerp(.6,1.05,n2(z*50+p*9,x*80))));
  m.piece('sinew','Root',J(ply),{color:'#5a1f1a',mat:'SmoothPlastic',shape:'Cylinder',refl:.12});
  m.piece('seam','Root',J(limb(Array.from({length:30},(_,i)=>ax(i/29)),t=>.011*(1-.5*t**3),58,5)),{color:'#ff7a2a',slot:'glow',mat:'Neon',shape:'Cylinder',shadow:false,ao:false});
  m.piece('knot','Root',J(put(tor(.03,.012,12,6),0,.045,L-.03),put(ball(.03,.03,.04,8,6),0,.045,L+.02)),{color:'#3a1512',mat:'SmoothPlastic',shape:'Ball'});out.push(m)}
 {// ---- small tools laid on the desk: bodkin with an eye, tweezers, loupe, sealing wax and its spoon, a hog-hair brush, a slip of paper
  const m=M('core_tools',.2);
  m.piece('steel','Root',J(lat([[0,0],[.006,.02],[.011,.6],[.014,.62],[.014,.66],[.02,.68],[.02,.74],[.012,.76],[0,.76]],8,.002).rotateX(PI/2).translate(-.5,.02,-.4),put(tor(.014,.004,10,4),-.5,.02,.31,PI/2,0,0),
    ...[1,-1].map(s=>put(deform(new T.BoxGeometry(.03,.008,.7,1,1,12),(x,y,z)=>[x+s*.03*(1-((z+.35)/.7)**2)*1.2-s*.03,y,z]),-.2,.012,-.1,0,.3,0))),{color:'#8f949c',mat:'Metal',shape:'Cylinder',shadow:false,refl:.2});
  m.piece('loupe','Root',J(put(tor(.11,.016,26,6),.35,.02,.25,PI/2,0,0),rod([.35,.02,.36],[.35,.02,.62],.016,8,.02)),{color:'#a67d34',mat:'Metal',shape:'Cylinder',refl:.15});
  m.piece('glass','Root',J(put(ball(.1,.02,.1,18,5),.35,.022,.25)),{color:'#b9cfd0',mat:'Glass',shape:'Ball',trans:.6,refl:.3,ao:false,shadow:false});
  m.piece('wax','Root',J(put(tone(new T.BoxGeometry(.09,.07,.5,2,2,8),(x,y,z)=>lerp(.8,1.05,n2(x*40,z*30))),.7,.036,-.3,0,-.4,0),put(deform(ball(.06,.02,.06,10,4),(x,y,z)=>[x*(1+.4*n2(z*30,x*30)),max(0,y),z]),.56,.004,-.02)),{color:'#7c1526',mat:'SmoothPlastic',shape:'Block',refl:.1});
  m.piece('brush','Root',J(tone(put(lat([[0,0],[.016,0],[.022,.3],[.016,.36],[.02,.38],[0,.38]],8,.003),0,0,0,PI/2,0,0),(x,y,z)=>1).translate(.1,.022,-.55)),{color:'#8a5a36',mat:'Wood',shape:'Cylinder'});
  m.piece('bristle','Root',strands(Array.from({length:26},()=>{const a=R.r(0,TAU),r=R.r(0,.016);return{pts:[[.1+cos(a)*r,.022+sin(a)*r,-.55],[.1+cos(a)*r*1.3,.022+sin(a)*r*1.3,-.63],[.1+cos(a)*r*1.6,.02+sin(a)*r,-.7]],r:.004,c:R.r(.7,1)}}),3,3),{color:'#3b2f26',mat:'Fabric',shape:'Ball',shadow:false,ao:false});out.push(m)}
 {// ---- a stub of candle in a tin saucer, for the wax
  const m=M('core_candle',.5);
  m.piece('saucer','Root',J(lat([[0,0],[.16,0],[.2,.02],[.21,.045],[.19,.04],[.15,.015],[0,.015]],24,.004),put(tor(.03,.008,10,4),.22,.03,0)),{color:'#6f6a62',mat:'Metal',shape:'Cylinder',refl:.08});
  m.piece('wax','Root',J(deform(new T.CylinderGeometry(.06,.068,.24,16,6),(x,y,z)=>{const a=Math.atan2(z,x);return[x*(1+.12*ss(0,-.12,y)*n2(a*3,2)),y+.135+(y>.1?-.02*n2(a*4,7):0),z*(1+.12*ss(0,-.12,y)*n2(a*3,2))]}),put(ball(.05,.02,.04,8,4),.07,.02,.02)),{color:'#e9dcb6',mat:'SmoothPlastic',shape:'Cylinder'});
  m.piece('wick','Root',J(rod([0,.25,0],[.006,.3,0],.004,4)),{color:'#1c1612',mat:'SmoothPlastic',shape:'Cylinder',shadow:false});
  m.piece('flame','Root',J(put(deform(ball(.022,.05,.022,8,8),(x,y,z)=>[x*(1-.6*ss(0,.05,y)),y,z*(1-.6*ss(0,.05,y))]),.006,.34,0)),{color:'#ffd27a',mat:'Neon',shape:'Ball',shadow:false,ao:false});out.push(m)}
 return out};
