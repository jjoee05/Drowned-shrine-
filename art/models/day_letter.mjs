// THE LETTER OVER THE COUNTER (owner: day): one sheet of laid paper with torn edges, folded once, brown where hands had it, hung from an iron nail; and the same sheet as two halves with a ragged tear.
// Its face looks to -Z, 0.98 wide, 1.32 high, middle at the origin; the nail stands at y 0.6. No writing on it: that is ink on the screen's side (client/DayLetter). Clock and places: src/shared/DayLetter.luau
import {surf,shade,merge,lathe,put,sin,cos,PI,abs,min,max,exp,ss,lerp,rng} from '../lib/kit.mjs';
export default k=>{
 const W=.98,H=1.32,n=(a,b)=>.5*sin(a*71+b*13)+.3*sin(a*137+b*5+1)+.2*sin(a*263+b*3+2);
 const L=y=>-W/2+.007*n(y,1),R=y=>W/2+.007*n(y,2),B=x=>-H/2+.008*n(x,3),T=x=>H/2+.006*n(x,4);
 const tear=y=>.012*sin(y*5+1)+.020*n(y*.45,5)+.007*n(y*1.7,6); // it never goes straight
 // away from us (+Z) only, so that the ink before it is never cut: it bows, stands off along the fold, and its two lower corners turn back
 const z=(x,y)=>.012*(1-cos(x*3.0))+.005*(1+sin(y*7+x*3))+.010*exp(-((y/.035)**2))+.075*ss(.50,.86,abs(x)/W*.62+(-y)/H*.80)**2+.02*ss(.40,.66,y);
 const tone=(x,y)=>{const e=min(x-L(y),R(y)-x,y-B(x),T(x)-y);return (.97+.030*sin(y*210)*.5+.025*sin(x*23+y*9)*sin(y*31-x*7))*(1-.34*exp(-e/.035))*(1-.16*exp(-(((y+.004)/.010)**2)))*(1-.12*exp(-(((x-.36)**2+(y+.50)**2)/.02)))*(1-.30*exp(-((x*x+(y-.6)**2)/.0016)))};
 const sheet=(l,r)=>{const f=(u,v,s)=>{const y0=lerp(-H/2,H/2,v),x=lerp(l(y0),r(y0),u),y=lerp(B(x),T(x),v);return[x,y,z(x,y)+(s<0?.0035:0)]};
  const a=surf((u,v)=>f(1-u,v,1),30,44),b=surf((u,v)=>f(u,v,-1),30,44);const sh=g=>{g.computeVertexNormals();return shade(g,(x,y)=>tone(x,y))};return merge(sh(a),sh(b))};
 const o={mat:'Fabric',color:'#e6d7b2',ao:false,shadow:true};
 const m=k.model('day_letter',{height:H,pack:'day'}).bone('Root',null,[0,0,0]);
 m.piece('page','Root',sheet(L,R),o);
 const h=k.model('day_letter_l',{height:H,pack:'day'}).bone('Root',null,[0,0,0]);h.piece('half','Root',sheet(L,tear),o);
 const g=k.model('day_letter_r',{height:H,pack:'day'}).bone('Root',null,[0,0,0]);g.piece('half','Root',sheet(tear,R),o);
 const q=k.model('day_letter_nail',{height:.2,pack:'day'}).bone('Root',null,[0,0,0]);
 q.piece('nail','Root',put(shade(lathe([[0,.030],[.018,.028],[.030,.017],[.033,.006],[.027,0],[.010,-.004],[.009,-.10],[0,-.12]],12),(x,y,z)=>.8+.2*sin(x*160+z*90)),0,0,0,-PI/2),{mat:'Metal',color:'#4c453e',refl:.1,shadow:true});
 return[m,h,g,q]};
