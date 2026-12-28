// The wood while it is being carved (src/shared/BenchRig.luau). Owner: carve. Along X like the rest of the bench: handle end at +1.4, tip at -1.8, stock radius .2.
//   carve_raw      one continuous barked blank cut into 16 lengths, so that no joint shows; the length under the chisel is shortened from its handle end
//   carve_taper    turned wood, 1/64 of the wand long, big end at +X, in ten slopes (piece t100 = straight … t46): put end to end they make one smooth shape
import {surf,shade,T,n2,fbm} from './_still.mjs';
const {sin,cos,PI,max,min,hypot}=Math,R=.2,TAU=2*PI;
export const SLOPES=[100,95,90,85,79,73,66,59,52,46];
export default k=>{const out=[];
 {const m=k.model('carve_raw',{height:1,pack:'bench'}).bone('Root',null,[0,0,0]);
  // plates of bark split by long fissures; everything is a function of angle and x, so neighbours meet
  const f=(q,x)=>{const c=cos(q)*2.6,s=sin(q)*2.6,w=fbm(c*2.1+x*1.1+9,s*2.1+3,3),r=Math.abs(sin((q*4.5+2.6*fbm(x*1.7+c,s+4,2)+.8*w)));return{r:R*(.985+.055*w-.075*(1-min(1,r*2.6))),sh:.52+.62*min(1,r*1.9)*(.65+.6*w)}};
  for(let i=0;i<16;i++){const x0=1.4-3.2*i/16,x1=1.4-3.2*(i+1)/16,g=surf((a,t)=>{const q=-a*TAU,x=x0+(x1-x0)*t;const{r}=f(q,x);return[x,cos(q)*r,sin(q)*r]},36,6,true);
   m.piece('r'+(i+1),'Root',shade(g,(x,y,z)=>f(Math.atan2(z,y)<0?Math.atan2(z,y)+TAU:Math.atan2(z,y),x).sh),{color:'#8b6a48',mat:'Wood',slot:'raw',ao:false,shape:'Cylinder'})}
  out.push(m)}
 {const m=k.model('carve_face',{height:1,pack:'bench'}).bone('Root',null,[0,0,0]);// the fresh end grain beside the chisel: rings
  const g=surf((a,t)=>[0,cos(-a*TAU)*R*.985*max(.02,t),sin(-a*TAU)*R*.985*max(.02,t)],30,12,true);m.piece('face','Root',shade(g,(x,y,z)=>{const d=hypot(y,z)/R;return .74+.22*sin(d*34+1.5*n2(y*9+4,z*9))}),{color:'#dcb988',mat:'Wood',slot:'wood',ao:false,shape:'Cylinder'});out.push(m)}
 {const m=k.model('carve_taper',{height:1,pack:'bench'}).bone('Root',null,[0,0,0]),h=.0262;
  for(const s of SLOPES){const e=s/100,g=surf((a,t)=>{const q=-a*TAU,r=R*(1+(e-1)*t);return[h-2*h*t,cos(q)*r,sin(q)*r]},32,2,true);
   m.piece('t'+s,'Root',shade(g,(x,y,z)=>{const q=Math.atan2(z,y),c=cos(q),d=sin(q);return .86+.2*n2(c*5+7,d*5+2)-.1*max(0,sin(q*9+3*n2(c*3,d*3+8)))**6}),{color:'#dcb988',mat:'Wood',slot:'wood',ao:false,shape:'Cylinder'})}
  out.push(m)}
 return out}
