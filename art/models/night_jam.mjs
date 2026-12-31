// The Bridge Troll's jam (third night). Owner: nights. night_jam: a full pot, linen tied over it · night_jar: the same pot, empty and washed. .82 high, foot at the origin, front = -Z
import {noise} from './_nature.mjs';import {photo} from './_real.mjs';
export default k=>{const{V,rng,limb,merge,shade,lerp,ss,sin,cos,PI,abs,max,min,surf}=k,TAU=2*PI,out=[];
 const sk=(g,s,t,o)=>{const q=photo(g,s,t,o);q.userData={skin:s};return q};
 // old glass: thick at the foot, a shoulder, a bead at the rim, never quite round
 const turn=(prof,nu,nv,wob=.006)=>surf((u,v)=>{const a=(1-u)*TAU,q=v*(prof.length-1),i=min(prof.length-2,Math.floor(q)),f=q-i,r=lerp(prof[i][0],prof[i+1][0],f),y=lerp(prof[i][1],prof[i+1][1],f),w=1+wob*sin(a*2+y*3)*(r>.05?1:0);return[cos(a)*r*w,y,sin(a)*r*w]},nu,nv);
 const OUT=[[0,.018],[.2,.012],[.245,.0],[.272,.018],[.284,.06],[.285,.2],[.283,.42],[.277,.485],[.255,.53],[.236,.555],[.236,.585],[.252,.597],[.256,.615],[.247,.632],[.228,.632],[.222,.6],[.224,.55]];
 const pot=(name,full)=>{const m=k.model(name,{height:.82,pack:'night3'}),R=rng(full?4:9);m.bone('Root',null,[0,0,0]);
  m.piece('glass','Root',turn(OUT,26,32),{color:'#dbe6e2',mat:'Glass',trans:full?.87:.7,refl:.12,ao:false,shadow:false});
  m.piece('foot','Root',turn([[0,.05],[.2,.04],[.255,.065],[.258,.03],[.24,.012],[0,.022]],22,5),{color:'#b9ccc6',mat:'Glass',trans:.35,refl:.15,ao:false,shadow:false});
  // a scrap of paper, pasted on by a very big thumb: his writing is a few brown strokes that nobody can read
  const at=(x,y,o)=>{const a=-PI/2+x/.285;return[cos(a)*(.287+o),y,sin(a)*(.287+o)]};
  m.piece('label','Root',sk(shade(surf((u,v)=>{const e=(n,w)=>.012*noise(n*14,w,5),x=lerp(-.135+e(v,1),.13+e(v,2),1-u),y=lerp(.14+e(u,3),.36+e(u,4),v)+x*.05;return at(x,y,.0015+.006*max(0,(1-u)-.9)*10*v)},16,10),(x,y,z)=>.7+.35*noise(x*8,y*8,z*8)),'canvas',.35),{color:'#dccba6',mat:'Fabric',shape:'Block',ao:false,shadow:false});
  const ink=[];for(const[y0,x0,n]of[[.295,-.09,5],[.235,-.095,7],[.185,-.05,4]]){let x=x0;for(let i=0;i<n;i++){const w=R.r(.014,.03);ink.push(limb([at(x,y0+R.r(-.01,.02)+x*.05,.004),at(x+w*.5,y0+R.r(-.025,.03)+x*.05,.004),at(x+w,y0+R.r(-.012,.012)+x*.05,.004)],()=>.0036,5,3));x+=w+R.r(.002,.01)}}
  m.piece('ink','Root',merge(...ink),{color:'#3b2416',mat:'Fabric',ao:false,shadow:false});
  if(!full){out.push(m);return}
  const jam=surf((u,v)=>{const a=(1-u)*TAU;if(v<.72){const t=v/.72,y=lerp(.055,.5,t)+(t>.98?.012*noise(cos(a)*3,2,sin(a)*3):0),r=.262*(1-.12*ss(.14,0,t))*(1+.012*noise(cos(a)*7,y*18,sin(a)*7));return[cos(a)*r,y,sin(a)*r]}const t=(v-.72)/.28,r=.262*(1-t);return[cos(a)*r,.5+.012*noise(cos(a)*3,2,sin(a)*3)*(1-t)-.016*sin(PI*t)+.02*noise(cos(a)*r*22,1,sin(a)*r*22),sin(a)*r]},30,24);
  m.piece('jam','Root',shade(jam,(x,y,z)=>.42+.75*noise(x*13,y*13,z*13)*noise(x*5,y*5,z*5+3)+.2*ss(.3,.5,y)),{color:'#9a1734',mat:'SmoothPlastic',refl:.08,ao:false,shadow:false});
  const fr=[];for(let i=0;i<13;i++){const a=R()*TAU,y=R.r(.1,.46),s=R.r(.03,.055),g=k.ball?k.ball(s,s*.8,.02,9,6):null;if(g)fr.push(k.put(g,cos(a)*.25,y,sin(a)*.25,0,PI/2-a,R()*3))}
  if(fr.length)m.piece('fruit','Root',shade(merge(...fr),(x,y,z)=>.6+.5*noise(x*30,y*30,z*30)),{color:'#3a0616',mat:'SmoothPlastic',refl:.1,ao:false,shadow:false});
  // the cloth: drawn tight over the mouth, gathered under the string, and standing out below it in folds that are none of them the same
  const fold=a=>sin(a*9+1.6*sin(a*2+1))*.6+.4*sin(a*14+sin(a*3)*2);
  const cloth=o=>surf((u,v)=>{const a=(o>0?1-u:u)*TAU,f=fold(a);let r,y;if(v<.42){const t=v/.42;r=.272*t;y=.655+.012*(1-t*t)-.012*noise(cos(a)*r*9,3,sin(a)*r*9)-.004*o*-1}else if(v<.58){const t=(v-.42)/.16;r=.272-.014*t+.006*f*t;y=lerp(.652,.575,t)}else{const t=(v-.58)/.42;r=lerp(.258,.375,t**.8)+f*.034*t**.7+.012*sin(a*2)*t;y=lerp(.575,.40+.05*noise(cos(a)*1.4,8,sin(a)*1.4)+.014*f,t)-.02*t*t}r+=o*.004;return[cos(a)*r,y,sin(a)*r]},84,22);
  m.piece('cloth','Root',sk(shade(merge(cloth(1),cloth(-1)),(x,y,z)=>{const r=Math.hypot(x,z),a=Math.atan2(z,x),f=fold(a);return min(1.05,(y>.6?.95:.72+.3*f*ss(.25,.3,r))*(abs(y-.575)<.02?.6:1))}),'canvas',.8),{color:'#a8565a',mat:'Fabric',shape:'Block',slot:'cloth',ao:false});
  const st=[],q=[];for(let i=0;i<=66;i++){const a=i/22*TAU;q.push([cos(a)*.269,.563+i/66*.034,sin(a)*.269])}st.push(limb(q,()=>.0085,130,5));const kx=0,kz=-.282;for(const s of[-1,1]){st.push(limb([[kx,.58,kz],[s*.06,.612,kz-.03],[s*.115,.585,kz-.045],[s*.1,.545,kz-.05],[s*.04,.56,kz-.03],[kx,.578,kz-.006]],()=>.0075,22,5));st.push(limb([[kx,.575,kz-.004],[s*.035,.52,kz-.04],[s*.05,.44,kz-.075],[s*.075,.385+.02*s,kz-.08]],t=>.0075*(1-.3*t),14,5))}st.push(limb([[-.018,.578,kz-.008],[.018,.582,kz-.012]],()=>.017,4,7));
  m.piece('string','Root',sk(shade(merge(...st),(x,y,z)=>.65+.4*noise(x*70,y*70,z*70)),'jute',.5),{color:'#d9c39a',mat:'Fabric',shape:'Block',ao:false});
  out.push(m)};
 pot('night_jam',true);pot('night_jar',false);return out}
