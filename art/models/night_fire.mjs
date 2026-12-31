// A camp fire that has been burning a while. Owner: nights. Logs charred through and split with heat, a bed of ash and coals, a ring of sooty stones, and tongues of flame that lean together, twist and come to a point. Particles go on top in the game (world/lib/night_fire).
import {noise,bark} from './_nature.mjs';import {rock} from './_nature.mjs';import {photo} from './_real.mjs';
export default k=>{const{T,V,rng,limb,merge,shade,lerp,ss,sin,cos,PI,surf}=k,TAU=2*PI,R=rng(41),ni=g=>g.index?g.toNonIndexed():g,m=k.model('night_fire',{height:2.4,pack:'night'});m.bone('Root',null,[0,0,0]);
 const logs=[],em=[],st=[],fl=[],ht=[];
 for(let i=0;i<7;i++){const a=i/7*TAU+R.r(-.2,.2),L=R.r(1.25,1.75),h=R.r(.55,1.05),r=R.r(.13,.2),c=cos(a),s=sin(a),b=V(c*L,.14,s*L),t=V(c*-.12,h,s*-.12);
  logs.push(ni(shade(limb([b,b.clone().lerp(t,.5).add(V(0,.03,0)),t].map(p=>p.toArray()),t=>r*(1-.35*t),8,9,bark(i+3,.16,5)),(x,y,z)=>{const d=Math.hypot(x,z);return lerp(.12,.95,ss(.55,1.35,d))*(.8+.35*noise(x*8,y*8,z*8))})));
  for(let e=0;e<3;e++){const p=b.clone().lerp(t,R.r(.5,.92)),q=limb([p.clone().add(V(0,-r*.55,0)),p.clone().lerp(t,.35).add(V(R.r(-.05,.05),-r*.6,R.r(-.05,.05)))].map(p=>p.toArray()),()=>r*.55,2,5);em.push(ni(shade(q,()=>R.r(.6,1))))}}
 for(let i=0;i<26;i++){const a=R()*TAU,d=Math.sqrt(R())*.85,g=new T.IcosahedronGeometry(R.r(.06,.15),0);g.scale(1,.6,1);g.rotateY(R()*6);g.translate(cos(a)*d,.1+.12*(1-d),sin(a)*d);(R()<.6?em:logs).push(ni(shade(g,()=>R.r(.35,1))))}
 for(let i=0;i<11;i++){const a=i/11*TAU+R.r(-.1,.1),g=rock(R,R.r(.34,.5),R.r(.24,.38),R.r(.32,.42),{d:1,cuts:5});g.rotateY(R()*6);g.translate(cos(a)*1.95,.1,sin(a)*1.95);st.push(ni(shade(g,(x,y,z)=>lerp(.62,1.1,ss(1.55,2.1,Math.hypot(x,z)))*(.85+.2*noise(x*5,y*5,z*5)))))}
 const tongue=(x,z,h,w,ph,tw)=>surf((u,v)=>{const a=-u*TAU,g=v*h,r=w*(.55+.9*sin(PI*Math.min(1,v*1.15+.1))**1.2)*(1-v)**.55*(1+.16*sin(a*3+v*5+ph)),lean=v*v;return[x*(1-lean*.75)+cos(a+tw*v)*r+.16*h*.5*sin(v*4.2+ph)*v,.16+g,z*(1-lean*.75)+sin(a+tw*v)*r*.8+.16*h*.5*cos(v*3.6+ph)*v]},9,11);
 for(const[x,z,h,w,p]of[[0,0,2.35,.36,0],[.34,.12,1.75,.25,2],[-.33,.2,1.6,.26,4],[.05,-.36,1.85,.24,1],[-.2,-.3,1.2,.2,5],[.5,-.2,1.05,.17,3],[-.55,-.02,.95,.16,.5],[.2,.5,1.1,.18,2.6]]){fl.push(ni(tongue(x,z,h,w,p,1.6)));if(h>1.5)ht.push(ni(tongue(x,z,h*.55,w*.6,p,1.6)))}
 const lp=photo(merge(logs),'oak',1.6);lp.userData={skin:'oak'};m.piece('logs','Root',lp,{color:'#8b7a6a',mat:'Wood',ao:false,shape:'Cylinder'});
 const sp=photo(merge(st),'stone',2);sp.userData={skin:'stone'};m.piece('stones','Root',sp,{color:'#9a9a9c',mat:'Slate',ao:false,shape:'Cylinder'});
 m.piece('coals','Root',merge(em),{color:'#e2501c',slot:'coal',mat:'Neon',trans:.12,shape:'Cylinder',shadow:false,ao:false});
 m.piece('flame','Root',shade(merge(fl),(x,y,z)=>lerp(1.05,.62,ss(.3,2.3,y))),{color:'#ff8a2c',slot:'flame',mat:'Neon',trans:.42,shape:'Ball',shadow:false,ao:false});
 m.piece('heart','Root',shade(merge(ht),()=>1),{color:'#ffd27a',slot:'heart',mat:'Neon',trans:.25,shape:'Ball',shadow:false,ao:false});
 return[m]}
