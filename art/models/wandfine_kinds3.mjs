// THE FIFTY, round three: wand_z goose crook, wand_aa lamplighter (talk/12_WANDS.md). Owner: wands. Built like wandfine_kinds1.mjs.
import {C,T,V,J,lat,lathe,tor,ball,put,limb,surf,twoSided,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,TAU,n2,fbm,tone} from './_still.mjs';
import {fine,band,wind,onS,seam} from './wandfine_set.mjs';
const A=-.42,B=2.78,near=(q,a,w)=>exp(-((Math.atan2(sin(q-a),cos(q-a))/w)**2));
export default k=>{const out=[],both=(id,o)=>{for(const lo of[0,1]){const p=o(lo);out.push(fine(k,lo?`wand_${id}`:`wand_${id}_fine`,lo?{...p,seg:p.lo||min(20,p.seg||20),nh:p.even?52:38,ns:p.nsLo||24,seg2:p.lo||16}:p))}};
 // z: the goose crook. An ash sapling steamed and bent over a barrel; the crook is worn bright inside where forty years of geese went through it. Down at the neck, and a brass shoe on the heel.
 both('z',lo=>{const X=.016,hook=Array.from({length:lo?16:34},(_,i,n=lo?16:34)=>{const t=i/(n-1);if(t<.18){const u=t/.18;return[X+.015*u,lerp(1.98,2.26,u),.0]}const u=(t-.18)/.82,q=PI-u*PI*1.28,r=.225;return[X+.24+cos(q)*r*(1+.05*u),2.3+sin(q)*r*1.12,.02*u]});const E=hook[hook.length-1];
  return{seed:90,wood:'#a98352',contrast:.55,oval:.02,groove:.012,fig:{f:20,px:.3,lean:.02,wob:.8,seed:41},metalColor:C.brass,coreColor:'#fff1cf',seg:32,nh:84,ns:44,end:2.02,tip:[E[0],E[1],E[2]],bend:[.018,.01,0],
  fx:y=>.016*sin((y-A)*.95)*ss(2.02,1.4,y)+X*ss(1.4,2.02,y),fz:y=>.01*sin(y*1.3)*ss(2.0,1.4,y),
  prof:[[0,A],[.044,A+.003],[.07,A+.02],[.075,A+.05],[.074,A+.16],[.068,A+.175],[.066,-.14],[.071,.02],[.068,.2],[.06,.38],[.056,.55],[.052,.9],[.05,1.4],[.047,1.8],[.046,2.02]],
  knots:[[.72,2.2,.045],[1.34,.5,.04]],
  metal:c=>[c.at(lat([[0,A-.006],[.046,A-.006],[.074,A+.018],[.08,A+.05],[.0805,A+.15],[.077,A+.165],[.066,A+.166]],lo?20:38,.003),A),...[0,2.1,4.2].map(q=>{const p=onS(c,A+.11,q,.006);return put(ball(.009,.009,.009,8,6),...p)}),band(c,.53,.006,.35)],
  core:c=>{const n=hook.length,a=Math.floor(n*.42);return[limb(hook.slice(a,n-1).map(([x,y,z])=>{const dx=x-(X+.24),dy=(y-2.3)/1.12,r=hypot(dx,dy)||1;return[x-dx/r*.041,y-dy/r*.046,z]}),t=>.0062*sin(cl(t)*PI)**.4,lo?10:26,4)]},
  extra:(m,c)=>{const gr=(x,y,z)=>lerp(1.05,.66,ss(.5,.95,.5+.5*sin((hypot(x-.25,y-2.3)*60)+4*fbm(x*6,y*6))));
   const worn=(x,y,z)=>{const r=hypot(x-(X+.24),(y-2.3)/1.12);return lerp(1.35,1,ss(.185,.225,r))};
   m.piece('crook','Root',c.up(J(tone(limb(hook,t=>lerp(.046,.03,ss(.1,1,t))*(t>.97?1.25:1),lo?22:54,lo?8:16),(x,y,z)=>gr(x,y,z)*(y>2.1?worn(x,y,z):1)),put(ball(.041,.041,.041,12,9),...E))),{color:'#a98352',slot:'wood',mat:'Wood',shape:'Ball'});
   const R=rng(91),g=[];for(let i=0;i<(lo?16:54);i++){const q=i*2.39996,y=1.86+.16*((i*.618)%1),p=onS(c,y,q,.0),l=R.r(.07,.15),w=R.r(.018,.03),f=twoSided(surf((u,v)=>{const a=(u-.5)*2;return[a*w*sin(cl(v*.93+.07)*PI)**.6,-v*l,.045*v*v+abs(a)*.006+.012*sin(v*4+i)]},2,lo?3:5));g.push(tone(put(put(f,0,0,0,0,PI/2-q,0),...p),(x,yy)=>lerp(.78,1.1,R.r(0,1))))}
   m.piece('down','Root',c.up(J(g)),{color:'#f1ece0',mat:'Fabric',shape:'Block',shadow:false});
   m.piece('tie','Root',c.up(J(wind(c,1.99,2.05,4,.0075,0,.6,5),wind(c,1.8,1.845,3,.0065,1,.5,5))),{color:'#7a3b2a',mat:'Fabric',shape:'Block',shadow:false,ao:false})}}});
 // aa: the lamplighter. The long pole of the man who lit Lantern Lane, cut down to a wand: the brass head he turned the gas with, its hook, and the slow match still burning in its little cage.
 both('aa',lo=>({seed:94,wood:'#3f3027',contrast:.45,oval:.006,groove:.008,fig:{f:22,px:.3,lean:.02,wob:.6,seed:44},metalColor:'#c0903c',coreColor:'#ffcf7a',seg:30,nh:96,ns:40,split:.64,end:2.2,tip:[.0,2.74,0],bend:[.008,.005,.003],
  prof:[[0,A],[.03,A+.002],[.05,A+.014],[.056,A+.04],[.05,A+.07],[.04,A+.09],[.05,A+.115],[.066,-.27],[.07,-.15],[.068,.0],[.07,.15],[.066,.3],[.056,.38],[.05,.42],[.05,.6],[.049,1.0],[.047,1.5],[.045,2.0],[.045,2.2]],
  cuts:[[-.24,.06,.004],[.27,.06,.004],[.72,.05,.003],[.74,.05,.003]],
  metal:c=>{const Y=2.14,hk=limb([[.045,Y+.1,0],[.12,Y+.1,0],[.19,Y+.14,0],[.215,Y+.22,0],[.18,Y+.29,0],[.125,Y+.285,0],[.115,Y+.24,0]],t=>.0145*(1-.35*t),lo?12:30,lo?5:8),bars=Array.from({length:4},(_,i)=>{const q=i*PI/2+.6;return limb([[cos(q)*.05,2.42,sin(q)*.05],[cos(q)*.074,2.5,sin(q)*.074],[cos(q)*.07,2.6,sin(q)*.07],[cos(q)*.03,2.68,sin(q)*.03]],()=>.0062,lo?6:14,5)});
   return[lathe([[.048,Y-.1],[.058,Y-.1],[.06,Y-.085],[.054,Y-.07],[.054,Y+.04],[.066,Y+.06],[.068,Y+.13],[.056,Y+.16],[.05,Y+.2],[.06,Y+.225],[.074,Y+.25],[.078,Y+.275],[.066,Y+.29],[.03,Y+.292],[0,Y+.292]],lo?16:34),hk,bars,put(lathe([[0,.075],[.007,.07],[.012,.052],[.008,.04],[.014,.03],[.034,.012],[.04,0],[.034,-.006],[0,-.006]],lo?12:24),0,2.675,0),put(ball(.016,.016,.016,10,8),.115,Y+.235,0),
    band(c,.4,.007,.4),band(c,.6,.007,.4),c.at(put(ball(.03,.022,.03,14,9),0,A+.004,0),A),c.at(put(tor(.019,.0045,lo?12:22,5),0,A-.026,0),A),...[0,PI].map(q=>put(ball(.009,.006,.009,8,5),cos(q)*.056,Y-.02,sin(q)*.056))]},
  core:()=>[put(lathe([[0,0],[.014,.006],[.026,.026],[.03,.05],[.026,.08],[.016,.115],[.006,.145],[0,.16]],lo?10:18),0,2.47,0)],
  extra:(m,c)=>{m.piece('match','Root',c.up(J(limb([[0,2.42,0],[.004,2.45,.002],[0,2.485,0]],()=>.009,5,6),wind(c,.42,.58,13,.0062,0,.45,5))),{color:'#8b7a5c',mat:'Fabric',shape:'Block',shadow:false,ao:false});
   m.piece('soot','Root',c.up(J(put(tor(.07,.004,lo?16:30,4),0,2.433,0,PI/2,0,0))),{color:'#1b1714',mat:'Plastic',shape:'Block',shadow:false,ao:false})}}));
 return out};
