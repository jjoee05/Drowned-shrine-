// THE FIFTY, round two: wand_x clerk's quill, wand_y rolling pin (talk/12_WANDS.md). The other three of the round have had their models since December. Owner: wands. Built like wandfine_kinds1.mjs.
import {C,T,V,J,lat,lathe,tor,ball,put,limb,surf,twoSided,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,TAU,n2,fbm,tone} from './_still.mjs';
import {fine,band,wind,onS,seam} from './wandfine_set.mjs';
const A=-.42,B=2.78,near=(q,a,w)=>exp(-((Math.atan2(sin(q-a),cos(q-a))/w)**2));
export default k=>{const out=[],both=(id,o)=>{for(const lo of[0,1]){const p=o(lo);out.push(fine(k,lo?`wand_${id}`:`wand_${id}_fine`,lo?{...p,seg:p.lo||min(20,p.seg||20),nh:p.even?52:38,ns:p.nsLo||24,seg2:p.lo||16}:p))}};
 // x: the clerk's quill. Ash turned as thin as a pen, a goose feather let into it on both sides, a steel nib split down the middle, and ink that has soaked up to the second knuckle and will never come out.
 both('x',lo=>({seed:80,wood:'#c8ab7c',contrast:.6,oval:.01,groove:.006,fig:{f:28,px:.3,lean:.02,wob:.6,seed:35},metalColor:'#aeb6c2',coreColor:'#8fb4ff',seg:30,nh:80,ns:60,end:2.46,tip:[0,2.77,0],
  fx:y=>.03*sin(y*1.15+.2)-.05*ss(1.4,2.5,y)**2,fz:y=>.012*sin(y*1.7),
  prof:[[0,A],[.03,A+.004],[.05,A+.022],[.054,A+.05],[.044,A+.085],[.05,-.26],[.064,-.1],[.068,.06],[.062,.22],[.05,.36],[.042,.46],[.05,.5],[.05,.525],[.04,.55],[.037,.7],[.034,1.2],[.032,1.8],[.033,2.15],[.04,2.25],[.041,2.34],[.036,2.46]],
  cuts:[[-.3,.1,.004],[.43,.1,.004],[2.2,.12,.004]],
  tint:(y,q)=>lerp(1,.05,ss(1.9,2.2,y+.16*(n2(q*2.2,y*3)-.5)+.05*sin(q*3)))*lerp(1,.5,exp(-(((y-.02)/.07)**2)-((Math.atan2(sin(q-1),cos(q-1))/.5)**2))*.8),
  metal:c=>{const nib=s=>surf((u,v)=>{const t=v,y=2.4+.37*t,w=lerp(.043,.003,ss(.25,1,t))*(1+.16*exp(-(((t-.3)/.14)**2))),a=lerp(.06,PI*.62,u)*s,g=.0035*ss(.3,.45,t);return[c.fx(2.44)-.012*t+sin(a)*w+s*g,y,c.fz(2.44)+cos(a)*w*.8]},lo?5:12,lo?8:20);
   return[twoSided(nib(1)),twoSided(nib(-1)),band(c,2.3,.006,.4),band(c,2.39,.0055,.4),band(c,.512,.008,.35),c.at(put(ball(.022,.022,.022,12,8),0,A-.004,0),A)]},
  core:c=>[seam(c,.62,2.1,PI/2,.0035,.5,lo?24:50),put(ball(.007,.007,.004,8,5),c.fx(2.5),2.53,c.fz(2.44)+.037)],
  extra:(m,c)=>{const R=rng(81),vane=(s,y0,y1,w)=>{const n=lo?26:72,g=[];for(let i=0;i<n;i++){const t=i/(n-1),y=lerp(y0,y1,t),l=w*sin(cl(t*.94+.05)*PI)**.55*(1+R.r(-.05,.05)),gap=(i==floor_(n*.37)||i==floor_(n*.71)||i==floor_(n*.74))?.35:1,W=(y1-y0)/n*1.25;
      g.push(twoSided(tone(surf((u,v)=>{const x=.028+l*v*(gap<1?.55:1),d=.34*l*v*v;return[c.fx(y)+s*x,y-d-.15*l*v+(u-.5)*2*W*(1-.55*v),c.fz(y)+.035*sin(v*2.2)*s*.5-.02*v*v+.004*(i%2)]},1,lo?3:5),(x,yy)=>lerp(.7,1.08,ss(.9,.1,abs(x)/w))*(i%3?1:.93)*lerp(1,.42,ss(y1-.25,y1+.02,yy)))))}return g};
   m.piece('feather','Root',c.up(J(vane(1,.74,2.02,.25),vane(-1,.66,1.9,.17))),{color:'#efe8d8',mat:'Fabric',shape:'Block',shadow:false});
   m.piece('thread','Root',c.up(J(wind(c,.58,.66,7,.0055,0,.5,5),wind(c,2.05,2.1,5,.005,1,.5,5))),{color:'#2b3a66',mat:'Fabric',shape:'Block',shadow:false,ao:false})}}));
 // y: the rolling pin. Oak, fat in the middle where it works and thin where it is held, with forty years of flour in the grain and a thumb worn into the handle.
 both('y',lo=>({seed:84,even:1,wood:'#a9763f',contrast:.5,oval:.012,groove:.012,fig:{f:15,px:.35,pz:.1,lean:.03,wob:1.2,seed:38},metalColor:'#b9853c',coreColor:'#fff2d6',seg:40,nh:84,ns:70,nsLo:34,split:.5,end:2.76,tip:[0,2.76,0],bend:[.006,.004,.003],
  prof:[[0,A],[.05,A+.004],[.088,A+.03],[.098,A+.075],[.088,A+.12],[.064,A+.16],[.062,-.18],[.072,-.04],[.078,.1],[.072,.24],[.06,.34],[.056,.4],[.062,.43],[.13,.47],[.158,.5],[.168,.56],[.172,.8],[.174,1.3],[.172,1.8],[.168,2.04],[.158,2.1],[.13,2.13],[.062,2.17],[.056,2.2],[.06,2.27],[.072,2.4],[.068,2.5],[.056,2.56],[.078,2.62],[.084,2.68],[.07,2.735],[.03,2.757],[0,2.76]],
  cuts:[[A+.155,.1,.004],[.62,.035,.004],[.645,.035,.004],[1.98,.035,.004],[2.005,.035,.004]],
  warp:(y,q)=>1-.11*near(q,1.1,.4)*exp(-(((y-.12)/.07)**2))-.03*near(q,2.5,.5)*exp(-(((y-1.5)/.12)**2)),
  tint:(y,q)=>{const f=ss(.5,.56,y)*ss(2.1,2.04,y),a=fbm(y*5+q*1.5,q*4,3);return lerp(1,lerp(1,1.75,ss(.44,.72,a)),f)*lerp(1,.7,ss(.1,-.3,y)*.6)},
  metal:c=>[band(c,.405,.01,.35),band(c,2.19,.01,.35),c.at(lat([[.104,2.128],[.136,2.126],[.139,2.13],[.136,2.138],[.1,2.14]],lo?20:40,.002),2.13),c.at(lat([[.1,.462],[.136,.464],[.139,.472],[.136,.476],[.104,.474]],lo?20:40,.002),.47)],
  core:c=>[.9,1.3,1.7].map((y,i)=>c.bowed(limb(Array.from({length:lo?24:60},(_,j)=>{const t=j/((lo?24:60)-1),q=t*TAU;const yy=y+.035*sin(q*4);const r=c.rad(yy,q)+.0015;return[cos(q)*r,yy,sin(q)*r]}),()=>.0042,lo?24:60,4))),
  extra:(m,c)=>{const R=rng(85),g=[];for(let i=0;i<(lo?10:34);i++){const y=R.r(.58,2.02),q=R.r(0,TAU),p=onS(c,y,q,-.001),s=R.r(.006,.017);const b=ball(s,s*R.r(1,2.2),.003,6,5);g.push(put(put(b,0,0,0,0,PI/2-q,0),p[0],p[1],p[2]))}
   m.piece('flour','Root',c.up(J(g)),{color:'#f3ecdc',mat:'Fabric',shape:'Block',shadow:false,ao:false})}}));
 return out};
const floor_=Math.floor;
