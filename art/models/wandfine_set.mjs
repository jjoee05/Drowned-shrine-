// FINE WANDS: the close-up version of each wand, shown on the maker's board when a player selects or inspects one. Owner: away team (shop look).
// wand_<letter>_fine matches wand_<letter> in props_wands.mjs (same axis, grip at the origin, pommel z +0.42, tip z -2.78, bone Tip, slots wood / core / metal),
// but is turned, cut and inlaid at about five times the detail: every bead is round, every groove has a shadow, the grain is in the shape itself.
import {C,T,V,J,sh,lat,tor,pin,ball,put,rod,limb,flat,bake,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,TAU,n2,fbm,profile,rings,figure,turn,cap,bow,tone} from './_still.mjs';
const up=g=>put(g,0,0,0,-PI/2,0,0),A=-.42,B=2.78;
// o: prof [[r,y]..], cuts [[y,depth,width]..] incised lines, split = y where handle piece ends, knots [[y,q,size]..], fig {..}, bend [ax,az,kink]
function fine(k,name,o){const R=rng(o.seed||5),p0=profile(o.prof),cuts=o.cuts||[],knots=o.knots||[];
 const r=y=>{let v=p0(y);for(const[cy,d,w]of cuts)v*=1-d*exp(-(((y-cy)/w)**2));return v};
 const warp=(y,q)=>{const pr=p0(y);let w=1+(o.oval??.025)*cos(2*q+y*.7)-(o.groove??.016)*figure(pr*cos(q),y,pr*sin(q),o.fig)*ss(.02,.05,pr);for(const[ky,kq,ks]of knots){const dq=Math.atan2(sin(q-kq),cos(q-kq))*p0(ky),d=hypot(dq,y-ky)/ks;w+=.16*exp(-d*d)-.1*exp(-d*d*9)}return w};
 const[bx_,bz_,kk]=o.bend||[.02,.012,.012],fx=y=>bx_*sin((y-A)/(B-A)*PI*1.15)+kk*ss(1.5,2.7,y),fz=y=>bz_*sin((y-A)/(B-A)*PI*.8+.6);
 const rs=y=>{let s=0;for(let i=-4;i<=4;i++)s+=p0(y+i*.012);return s/9};
 const shade=(x,y,z)=>{const xx=x-fx(y),zz=z-fz(y),q=Math.atan2(zz,xx),rr=hypot(xx,zz);let m=lerp(1.06,o.contrast??.6,figure(xx,y,zz,o.fig));
   m*=lerp(.42,1,cl(1-(rs(y)-rr)/.022));m*=lerp(.9,1.05,fbm(y*3+2,q*1.3,2));
   for(const[ky,kq,ks]of knots){const dq=Math.atan2(sin(q-kq),cos(q-kq))*p0(ky),d=hypot(dq,y-ky)/ks;m*=lerp(1,.45+.3*sin(d*16),exp(-d*d*1.4))}return m};
 const part=(y0,y1,n,seg)=>bow(turn(r,rings(r,y0,y1,n),seg,warp),fx,fz);
 const m=k.model(name,{height:3.2,pack:'wandfine'}).bone('Root',null,[0,0,0]).bone('Tip','Root',[fx(B),fz(B),-B]);const sp=o.split||.62;
 m.piece('wood','Root',up(J(tone(part(A,sp,o.nh||106,36),shade))),{color:o.wood,slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});
 m.piece('shaft','Root',up(J(tone(part(sp,B,o.ns||52,32),shade))),{color:o.wood,slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});
 const at=(g,y)=>put(g,fx(y),0,fz(y));
 if(o.metal)m.piece('metal','Root',up(J(o.metal({r,at,R}))),{color:o.metalColor||C.brass,slot:'metal',mat:'Metal',shape:'Cylinder',shadow:false,refl:.15});
 if(o.core)m.piece('core','Root',up(J(o.core({r,at,R}))),{color:'#ffdf9a',slot:'core',mat:'Neon',shape:'Ball',shadow:false,ao:false});
 if(o.extra)o.extra(m,{r,at,R,up});
 return bake(m,{floor:false,k:.5,res:110,reach:5})}
const band=(r,at,y,t=.006,lift=.6)=>at(put(tor(r(y)+t*lift,t,40,5),0,y,0,PI/2,0,0),y);
export default k=>{const out=[];
 // f — churchyard yew. Turned on a pole lathe by somebody who liked beads: onion pommel, long palm swell, two beads and a saucer, then nothing but taper.
 out.push(fine(k,'wand_f_fine',{seed:6,wood:'#5a2c1c',contrast:.34,fig:{f:17,px:.3,pz:.1,lean:.06,wob:1.5,seed:4},
  prof:[[0,A],[.028,A],[.05,A+.014],[.041,A+.034],[.07,A+.058],[.104,A+.1],[.111,A+.15],[.088,A+.195],[.056,A+.222],[.052,A+.232],[.086,A+.246],[.091,A+.26],[.061,A+.276],
   [.062,-.13],[.074,-.05],[.087,.06],[.09,.16],[.081,.26],[.067,.33],[.061,.345],[.093,.366],[.097,.386],[.066,.406],[.064,.416],[.082,.431],[.084,.446],[.06,.461],
   [.057,.472],[.1,.5],[.105,.516],[.072,.542],[.059,.6],[.0555,.7],[.052,1.0],[.046,1.5],[.038,2.0],[.03,2.5],[.024,2.72],[.018,2.765],[.004,B]],
  cuts:[[-.02,.09,.0035],[.0,.09,.0035],[.02,.09,.0035],[.2,.07,.003],[.215,.07,.003],[.72,.08,.003],[.74,.08,.003],[2.62,.1,.004]],knots:[[1.34,1.1,.05],[1.92,-2.0,.03]],
  metal:({r,at})=>[band(r,at,.353),band(r,at,.467),band(r,at,A+.228,.005),at(put(ball(.022,.012,.022,10,5),0,A-.002,0),A)],
  core:({r,at})=>Array.from({length:18},(_,i)=>{const a=i/18*TAU,y=.509,rr=r(y)+.0005;return at(put(ball(.003,.003,.003,6,4),cos(a)*rr,y,sin(a)*rr),y)})}));
 return out};
