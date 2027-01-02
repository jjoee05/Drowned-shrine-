// THE FIFTY, round one: wand_s candle-end, wand_t porridge spoon, wand_u tin whistle, wand_v tent peg, wand_w hearth besom (talk/12_WANDS.md). Owner: wands.
// Built as the others are (wandfine_set.mjs): grip at the origin, pommel z +0.42, tip near z -2.78, slots wood / core / metal. The plain version is the same wand with fewer rings.
import {C,T,V,J,lat,lathe,tor,ball,put,limb,surf,flat,twoSided,deform,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,TAU,n2,fbm,tone,rod} from './_still.mjs';
import {fine,band,wind,onS,seam,poly} from './wandfine_set.mjs';
const A=-.42,B=2.78,near=(q,a,w)=>exp(-((Math.atan2(sin(q-a),cos(q-a))/w)**2));
export default k=>{const out=[],both=(id,o)=>{for(const lo of[0,1]){const p=typeof o=='function'?o(lo):o;out.push(fine(k,lo?`wand_${id}`:`wand_${id}_fine`,lo?{...p,seg:p.lo||min(20,p.seg||20),nh:p.even?52:38,ns:p.nsLo||24,seg2:p.lo||16}:p))}};
 // s: the candle-end. A crooked twig somebody used to push a candle further down its holder, until the candle won. Wax has run over the top half and set in ropes; the wick still burns.
 both('s',lo=>{const R=rng(61),drips=Array.from({length:9},(_,i)=>({q:i*TAU/9+R.r(-.25,.25),y:R.r(1.05,1.95),w:R.r(.2,.34)})),wax=(y,q)=>{let h=0;for(const d of drips)h=max(h,near(q,d.q,d.w)*ss(d.y-.03,d.y+.05,y)*(1+.35*exp(-(((y-d.y-.05)/.05)**2))));return h};
  const top=2.52,wr=y=>lerp(.064,.082,ss(1.2,2.3,y));
  return{seed:61,wood:'#5f4630',contrast:.5,groove:.03,fig:{f:12,px:.3,seed:21},metalColor:'#f0dfb6',metalMat:'Plastic',coreColor:'#ffd27a',seg:30,nh:70,ns:40,end:2.42,tip:[.03,2.74,0],
  fx:y=>.045*sin(y*1.9+.3)+.03*sin(y*4.3)*ss(1.4,.6,y),fz:y=>.03*sin(y*2.3+1.2),
  prof:[[0,A],[.045,A+.003],[.066,A+.02],[.07,A+.06],[.066,-.22],[.068,-.1],[.066,.05],[.069,.2],[.066,.36],[.07,.52],[.086,.585],[.066,.66],[.06,.9],[.056,1.2],[.05,1.6],[.048,2.1],[.046,2.42]],
  knots:[[.06,.9,.05],[.585,2.6,.055],[.95,-.6,.045]],
  warp:(y,q)=>1+lerp(.035,.09,ss(.38,.6,y))*sin(q*3+y*9)+lerp(.015,.05,ss(.38,.6,y))*sin(q*7+y*23),
  metal:c=>{const nq=lo?30:52,ny=lo?34:60,g=surf((u,v)=>{const q=u*TAU,y=lerp(.98,top,v),h=max(wax(y,q),ss(1.75,2.05,y));const lip=.012*exp(-(((y-top+.03)/.03)**2)),b=Math.sqrt(cl(h*1.25)),R=lerp(c.r(y)*.72,c.r(y)*1.04+(wr(y)*.34+.006)*b+lip+.006*sin(q*5+y*6)*b,ss(.06,.3,h));return[cos(q)*R+c.fx(min(y,2.42)),y-.02*near(q,1,.8)*ss(2.3,top,y),sin(q)*R+c.fz(min(y,2.42))]},nq,ny,true);
   const pool=surf((u,v)=>{const q=u*TAU,r=wr(top)*1.0*(1-v)+.001;return[cos(q)*r+c.fx(2.42),top-.045*ss(0,.5,v)-.02*near(q,1,.8)*(1-v),sin(q)*r+c.fz(2.42)]},nq,8,true),stray=[[.56,.3],[.7,1.9],[.8,4.1]].map(([y,q])=>{const p=onS(c,y,q,-.002);return put(ball(.017,.03,.013,10,8),p[0],p[1],p[2],0,-q,0)});
   return[g,pool,stray]},
  core:c=>{const x=c.fx(2.42),z=c.fz(2.42);return[put(lathe([[0,0],[.02,.008],[.036,.03],[.043,.06],[.04,.095],[.029,.14],[.016,.19],[.006,.235],[0,.26]],lo?10:18),x+.006,2.56,z,.03,0,-.07)]},
  extra:(m,c)=>{const x=c.fx(2.42),z=c.fz(2.42);m.piece('wick','Root',c.up(J(limb([[x,2.46,z],[x+.003,2.54,z],[x+.014,2.6,z+.004]],()=>.008,6,6))),{color:'#1d1713',mat:'Fabric',shape:'Block',shadow:false,ao:false});
   m.piece('string','Root',c.up(J(wind(c,.42,.5,5,.0095,.4,.5,5),c.bowed(limb([onS(c,.46,-1.2,.006),onS(c,.53,-1.25,.03),onS(c,.64,-1.2,.05)],()=>.007,8,4)))),{color:'#b99a68',mat:'Fabric',shape:'Block',shadow:false,ao:false});
   const f=(s,l,w,o)=>twoSided(tone(surf((u,v)=>{const a=(u-.5)*2,W=w*sin(cl(v*.96+.04)*PI)**.6;return[a*W,-v*l,.02*sin(v*3)+abs(a)*W*.3]},6,lo?6:14),(x,y)=>lerp(.55,1.1,.5+.5*sin(y*60+abs(x)*70))*o));const p=onS(c,.64,-1.2,.05);
   m.piece('feather','Root',c.up(put(f(1,.36,.05,1),p[0],p[1]-.02,p[2],PI-.2,2.6,.1)),{color:'#b99c74',mat:'Fabric',shape:'Block',shadow:false})}}});
 // t: the porridge spoon. Ash, boiled ten thousand times. One side of the bowl is worn flat from scraping the same pot, and there is a row of teeth marks at the handle.
 both('t',lo=>({seed:64,wood:'#cba873',contrast:.68,oval:.05,groove:.008,fig:{f:22,px:.35,pz:.05,lean:.03,wob:.9,seed:23},metalColor:C.copper,coreColor:'#ffe2b0',seg:34,end:2.5,tip:[0,2.66,-.02],
  fx:y=>.012*sin(y*1.4),fz:y=>.05*ss(1.3,2.2,y)-.018*sin(y*1.1)-.105*ss(2.12,2.5,y),
  prof:[[0,A],[.05,A+.004],[.082,A+.03],[.094,A+.08],[.088,A+.14],[.07,-.2],[.064,-.08],[.068,.06],[.07,.2],[.064,.34],[.056,.48],[.05,.66],[.046,1.0],[.043,1.5],[.044,1.9],[.05,2.08],[.056,2.2],[.052,2.3],[.036,2.4],[.016,2.48],[.002,2.5]],
  cuts:[[-.305,.08,.006],[.56,.1,.004],[.585,.1,.004]],
  warp:(y,q)=>{let w=1;for(let i=0;i<5;i++)w-=.2*near(q,.3+i*.03,.24)*exp(-(((y-.02-i*.062)/.013)**2));return w},
  tint:(y,q)=>lerp(1,.5,ss(1.7,2.3,y)*(.35+.4*n2(q*2,y*7))),
  metal:c=>[band(c,.572,.008,.35),c.at(put(tor(.022,.006,lo?14:26,6),0,A-.012,0),A)],
  core:c=>{const r=.1;return[surf((u,v)=>{const q=u*TAU,s=v*r;return[cos(q)*s*.95,2.545+sin(q)*s*1.25,.05-.058+.16*(s/.2)**2]},lo?18:30,6,true)]},
  extra:(m,c)=>{const nu=lo?24:48,nv=lo?8:16,zc=c.fz(2.14)+.03,W=.205,H=.29,worn=q=>1-.11*near(q,.35,.42),bowl=(d,dz)=>surf((u,v)=>{const q=u*TAU,s=sin(v*PI/2),e=worn(q);return[cos(q)*(W-d)*s*e,2.545+sin(q)*(H-d)*s*e,zc-dz-(.125-d*.6)*cos(v*PI/2)]},nu,nv,true);
   const rim=surf((u,v)=>{const q=u*TAU,e=worn(q),a=v*PI,t=.5-.5*cos(a);return[cos(q)*lerp(W,W-.03,t)*e,2.545+sin(q)*lerp(H,H-.03,t)*e,zc+.014*sin(a)]},nu,5,true);
   const g=(a,b)=>tone(a,(x,y,z)=>b*lerp(1.05,.66,ss(.45,.95,.5+.5*sin(x*95+6*fbm(y*2,x*3))))*lerp(1,.62,ss(.1,.24,hypot(x/.8,(y-2.545)/1.15))*n2(x*9+3,y*9)));
   m.piece('bowl','Root',c.up(J(g(bowl(0,0),.95),g(rim,1.08),twoSided(g(bowl(.03,0),.6)))),{color:'#cba873',slot:'wood',mat:'Wood',shape:'Ball'})}}));
 // u: the tin whistle. An ash stick bored from end to end, six holes, a tin lip where one blows and a tin sleeve where it once split. It is out of tune in a way people remember.
 both('u',lo=>{const H=[.86,1.04,1.22,1.46,1.64,1.82];return{seed:67,wood:'#b48a55',contrast:.6,oval:.006,groove:.007,fig:{f:26,px:.3,lean:.02,wob:.7,seed:27},metalColor:'#b9bfc4',coreColor:'#bfe9ff',seg:36,ns:lo?24:96,nsLo:60,bend:[.006,.004,.003],split:.62,end:2.66,tip:[0,2.7,0],
  prof:[[0,A+.32],[.072,A+.322],[.078,-.08],[.08,0],[.078,.2],[.074,.4],[.072,.62],[.07,1.0],[.066,1.6],[.063,2.2],[.061,2.5],[.07,2.58],[.073,2.63],[.062,2.655],[.04,2.66]],
  cuts:[[.5,.09,.004],[.53,.09,.004],[.56,.09,.004],[2.42,.1,.004]],
  warp:(y,q)=>{let w=1;for(const h of H)w-=.3*exp(-(((y-h)/.027)**2)-((Math.atan2(sin(q-PI/2),cos(q-PI/2))*.068/.027)**2));return w},
  tint:(y,q)=>{let w=1;for(const h of H)w*=1-.92*exp(-(((y-h)/.021)**2)-((Math.atan2(sin(q-PI/2),cos(q-PI/2))*.068/.021)**2)**1.5);return w*lerp(1,.8,ss(.4,.9,cos(q-PI/2))*ss(.7,.8,y)*ss(2,1.9,y)*.6)},
  metal:c=>{const lip=surf((u,v)=>{const q=u*TAU,y=lerp(-.07,A,v),f=ss(.25,1,v),x=lerp(.083,.1,f),z=lerp(.083,.03,f);return[cos(q)*x,y,sin(q)*z-.028*f]},lo?20:36,lo?6:14,true),end=surf((u,v)=>{const q=u*TAU,s=1-v;return[cos(q)*.1*s,A-.004*sin(v*PI),sin(q)*.03*s-.028]},lo?20:36,3,true);
    const sl=lat([[.071,2.1],[.0745,2.1],[.0745,2.3],[.071,2.3]],lo?18:36,.002),riv=[2.13,2.27].map(y=>put(ball(.009,.009,.006,8,6),.0745,y,0));
    return[lip,end,band(c,-.06,.008,.5),sl,riv,band(c,.44,.006,.5)]},
  core:c=>[c.at(put(tor(.05,.0032,lo?18:32,4),0,2.664,0,PI/2,0,0),2.66),],
  extra:(m,c)=>{m.piece('dark','Root',c.up(J(c.at(put(new T.CylinderGeometry(.046,.046,.012,lo?14:28),0,2.659,0),2.66),...H.map(h=>c.at(put(ball(.0195,.0195,.004,lo?8:16,6),0,h,c.r(h)*.99),h)),put(new T.BoxGeometry(.05,.03,.02),0,-.16,.072,.2,0,0),put(new T.BoxGeometry(.12,.006,.012),0,A-.004,-.028))),{color:'#15110e',mat:'Plastic',shape:'Block',shadow:false,ao:false});
   m.piece('cord','Root',c.up(J(wind(c,.06,.2,9,.0085,0,.5,5),c.bowed(limb([onS(c,.07,2.4,.006),onS(c,0,2.5,.05),onS(c,-.16,2.35,.075),onS(c,-.3,2.5,.07)],()=>.0075,10,4)))),{color:'#8c2f2a',mat:'Fabric',shape:'Block',shadow:false,ao:false})}}});
 // v: the tent peg. Short, thick and hit on the head for forty summers. Four-sided below, a notch for the rope, the rope still in it, and the head spread like a mushroom inside its iron ring.
 both('v',lo=>{const sq=q=>poly(4,q,PI/4),beat=(y,q)=>1+.1*ss(A+.13,A,y)*(.5*sin(q*5+1)+.5*sin(q*9));return{seed:70,wood:'#7d5c3b',contrast:.55,oval:.02,groove:.02,fig:{f:13,px:.25,pz:.15,lean:.05,wob:1.5,seed:31},metalColor:'#4a4b50',metalMat:'CorrodedMetal',coreColor:'#ffcf8a',seg:44,nh:90,ns:40,split:.7,end:2.02,tip:[0,2.05,0],
  fx:y=>.012*sin(y*2),fz:()=>0,
  prof:[[0,A],[.1,A+.002],[.137,A+.018],[.143,A+.045],[.124,A+.085],[.108,A+.12],[.097,A+.2],[.092,-.1],[.09,.1],[.09,.3],[.092,.42],[.104,.52],[.118,.62],[.118,.8],[.11,1.05],[.095,1.35],[.072,1.66],[.042,1.9],[.02,1.99],[.004,2.02]],
  warp:(y,q)=>{const s=ss(.46,.6,y);return lerp(beat(y,q),sq(q)*1.1,s)*(1-.62*near(q,0,.62)*exp(-(((y-.66)/.05)**4))-.16*near(q,0,.5)*ss(.66,.72,y)*ss(.9,.74,y))},
  tint:(y,q)=>lerp(1,.45,ss(1.1,1.75,y)*(.6+.5*n2(q*3,y*6)))*lerp(1.12,1,ss(A+.02,A+.09,y)),
  knots:[[.95,1.9,.05]],
  metal:c=>[c.at(lat([[.106,A+.105],[.122,A+.105],[.126,A+.12],[.126,A+.155],[.122,A+.17],[.104,A+.17]],lo?20:40,.004),A),c.at(put(ball(.02,.02,.012,8,6),.02,A+.137,.125),A)],
  core:c=>[.9,1.12,1.34].map(y=>c.at(put(limb([[-.03,0,0],[0,.026,0],[.03,0,0]],()=>.0065,lo?4:8,5),0,y,c.r(y)*.77),y)),
  extra:(m,c)=>{const loop=(y,q0,q1,r)=>Array.from({length:lo?12:26},(_,i)=>{const t=i/((lo?12:26)-1),q=lerp(q0,q1,t);return[cos(q)*(abs(Math.atan2(sin(q),cos(q)))<.7?.07:.128)*r,y+.012*sin(q*3)+.012*t,sin(q)*.122*r]}),tail=limb([[.13,.66,.04],[.19,.69,.09],[.2,.82,.13],[.17,.96,.15]],t=>.019*(t>.96?.75:1),lo?6:14,lo?5:8);
   const strand=g=>tone(g,(x,y,z)=>lerp(.55,1.1,.5+.5*sin(x*130+y*170+z*130)));
   m.piece('rope','Root',c.up(J(strand(limb(loop(.64,.1,TAU+.1,1),()=>.019,lo?18:52,lo?5:8)),strand(limb(loop(.672,.3,TAU+.3,1.03),()=>.019,lo?18:52,lo?5:8)),strand(tail),put(ball(.03,.026,.028,8,6),.13,.655,.035),...Array.from({length:5},(_,i)=>limb([[.17,.95,.15],[.165+.012*cos(i*1.3),1.02+.01*i,.15+.014*sin(i*1.3)]],t=>.006*(1-.6*t),2,4)))),{color:'#b9a070',mat:'Fabric',shape:'Block',shadow:false})}}});
 // w: the hearth besom. A birch handle with the bark left on, and a full head of birch twigs bound on with split willow. Two of the twigs still have a bud and one has a cobweb's worth of ash.
 both('w',lo=>{const N0=lo?34:96,EMB=[],R=rng(73),bark=(y,q)=>{const a=n2(q*1.6+9,y*5.5),b=n2(q*.9+2,y*17);return ss(.6,.68,a)*.7+ss(.74,.8,b)};const ends=(()=>{const Q=rng(173);return Array.from({length:N0},(_,i)=>{const t=(i+.5)/N0,q=i*2.39996,a=Math.sqrt(t);return{r:(.05+.17*a)*Q.r(.88,1.1),L:2.74-.17*a*a+Q.r(-.05,.03),tw:Q.r(-.25,.25),q}})})(),X0=.022*sin(1.86*1.5+.3),Z0=.014*sin(1.86*2.1);ends.forEach((e,i)=>{if(i%(lo?5:9)==2)EMB.push([X0+cos(e.q+e.tw)*e.r,e.L,Z0+sin(e.q+e.tw)*e.r])});return{seed:73,wood:'#e0d8c6',contrast:.9,oval:.03,groove:.004,fig:{f:9,px:.5,seed:3},metalColor:'#b58a4e',metalMat:'Fabric',coreColor:'#fff0c0',seg:36,nh:84,ns:30,split:.62,end:1.86,tip:[0,2.74,0],
  fx:y=>.022*sin(y*1.5+.3),fz:y=>.014*sin(y*2.1),
  prof:[[0,A],[.04,A+.004],[.064,A+.022],[.07,A+.055],[.064,-.3],[.066,-.1],[.07,.1],[.066,.3],[.07,.5],[.066,.7],[.068,1.0],[.064,1.3],[.06,1.6],[.05,1.86]],
  tint:(y,q)=>lerp(1.04,.26,cl(bark(y,q)))*lerp(1,.85,ss(.35,-.3,y)),knots:[[.42,2.1,.05],[1.06,.4,.045]],
  warp:(y,q)=>1+.035*cl(bark(y,q)),
  metal:c=>[1.43,1.56,1.72].map((y,i)=>{const r=[.088,.112,.118][i];return c.bowed(limb(Array.from({length:lo?26:70},(_,j)=>{const t=j/((lo?26:70)-1),q=t*3*TAU;return[cos(q)*r,y-.03+.06*t,sin(q)*r]}),()=>.0125,lo?26:70,lo?4:6))}),
  core:()=>EMB.map(e=>put(ball(.011,.02,.011,lo?5:8,lo?4:6),...e)),
  extra:(m,c)=>{const g=[],N=lo?34:96;for(let i=0;i<N;i++){const t=(i+.5)/N,q=i*2.39996,a=Math.sqrt(t),r0=.03+.055*a,r1=.085*a+.01,{r:r2,L,tw}=ends[i],x=c.fx(1.86),z=c.fz(1.86),P=(r,y,d)=>[x+cos(q+d)*r,y,z+sin(q+d)*r],w=R.r(.0095,.0155);
     g.push(tone(limb([P(r0,1.36+R.r(-.03,.04),0),P(r1+.018,1.62,0),P(lerp(r1,r2,.45)+.01,2.05,tw*.4),P(r2*.95,2.42,tw*.8+R.r(-.06,.06)),P(r2,L,tw)],u=>w*(1-.66*u),lo?5:8,lo?4:4),(X,Y)=>lerp(.8,1.12,(i*7%10)/10)*lerp(.9,1.05,ss(1.9,2.7,Y))));
     if(i%(lo?9:5)==0){const s=P(lerp(r1,r2,.6),2.2,tw*.5),e=P(r2+.05,2.46+R.r(0,.1),tw+.25);g.push(limb([s,e],u=>w*.6*(1-.6*u),3,4))}
     if(!lo&&i%16==0){const e=P(r2*.97,2.45,tw*.8);g.push(put(ball(.014,.026,.014,6,5),e[0],e[1],e[2],0,0,.3*cos(q)))}}
   m.piece('twigs','Root',c.up(J(g)),{color:'#76553a',mat:'Wood',shape:'Ball'});
   m.piece('hang','Root',c.up(J(c.bowed(limb([[.0,A+.05,.066],[.02,A-.02,.1],[0,A-.1,.06],[-.02,A-.02,0],[0,A+.05,-.06]],()=>.0085,lo?8:20,5)))),{color:'#6b3f28',mat:'Fabric',shape:'Block',shadow:false,ao:false})}}});
 return out};
