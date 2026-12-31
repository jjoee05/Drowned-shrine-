// Roots that come in over a threshold, finger by finger. Owner: nights. night_root_a/b/c: one root lying along +X, thick at the origin and seven and a half studs to its tip, bent, knotted, with rootlets. Pushed in from the side by client/Missions/finale.
import {noise,bark} from './_nature.mjs';import {photo} from './_real.mjs';
export default k=>{const{T,V,rng,limb,merge,shade,lerp,ss,sin,cos,PI}=k,ni=g=>g.index?g.toNonIndexed():g,out=[];
 for(const[n,seed,bend]of[['a',3,.5],['b',8,-.4],['c',14,.25]]){const R=rng(seed),m=k.model('night_root_'+n,{height:1.5,pack:'night'}),g=[];m.bone('Root',null,[0,0,0]);
  const P=[];for(let i=0;i<=7;i++){const u=i/7;P.push([-2.5+10*u,bend*sin(u*3.1)*1.2+.35*noise(u*5,seed,1)-.5*u*u,.45*noise(u*4,seed,9)])}
  const C=new T.CatmullRomCurve3(P.map(p=>V(...p)));g.push(ni(limb(P,t=>lerp(.46,.06,t**.85)*(1+.22*Math.max(0,noise(t*9,seed,4)))+.02,30,10,bark(seed,.16,4))));
  for(let i=0;i<7;i++){const u=R.r(.22,.92),b=C.getPoint(u),t=C.getTangent(u),a=R()*2*PI,L=R.r(.7,1.9)*(1.15-u*.6),o=V(0,cos(a),sin(a)*.6).multiplyScalar(L*.45),r=lerp(.46,.06,u**.85);
   g.push(ni(limb([b,b.clone().addScaledVector(t,L*.45).addScaledVector(o,.7),b.clone().addScaledVector(t,L*.8).addScaledVector(o,1.3),b.clone().addScaledVector(t,L*1.1).addScaledVector(o,1.35).add(V(0,-.12,0))].map(p=>p.toArray()),q=>Math.max(.012,r*.45*(1-q*.95)),9,6,bark(i+seed,.12,3))))}
  const q=photo(shade(merge(g),(x,y,z)=>lerp(.5,1.05,.5+.5*noise(x*2.2,y*3,z*3))*lerp(1,.8,ss(3,7,x))),'oak',2.2,{grain:'x'});q.userData={skin:'oak'};m.piece('root','Root',q,{color:'#8d8276',mat:'Wood',ao:false,shape:'Cylinder'});out.push(m)}
 return out}
