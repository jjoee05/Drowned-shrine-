// The arm that got in: a birch forearm with four long twig fingers and a thumb, reaching along +Z, wrist at the origin, the rest of it (4 studs) behind. Owner: nights. Worn by client/Missions/wood when the hut door slams on it.
// Bones: Arm; F1..F5 the knuckles, G1..G5 the middle joints. night_twig: the finger it leaves on the floor.
import {noise,bark} from './_nature.mjs';import {photo} from './_real.mjs';
export default k=>{const{T,V,rng,limb,merge,shade,lerp,ss,sin,cos,PI}=k,ni=g=>g.index?g.toNonIndexed():g,out=[],R=rng(77);
 const skin=(g,dark=0)=>{const p=photo(shade(g,(x,y,z)=>lerp(.55,1.05,.5+.5*noise(x*3,y*3,z*2.2))*(1-dark)),'birch',3.2,{grain:'z'});p.userData={skin:'birch'};return p};
 const O={color:'#cfcabb',mat:'Wood',ao:false,shape:'Cylinder'};
 const m=k.model('night_arm',{height:1,pack:'night'});m.bone('Root',null,[0,0,0]).bone('Arm','Root',[0,0,0]);
 const arm=[ni(limb([[.35,-.5,-4.2],[.1,-.12,-2.6],[-.06,.1,-1.2],[0,0,-.2],[0,-.02,.22]],t=>lerp(.50,.27,t)*(1+.18*Math.exp(-(((t-.93)/.08)**2))),16,12,bark(3,.12,5)))];
 for(const[z,a,l]of[[-2.9,1.1,.9],[-1.7,-.6,.6],[-.9,2.4,.5]]){const c=cos(a),s=sin(a);arm.push(ni(limb([[c*.2,s*.2,z],[c*.6,s*.6+.05,z+l*.4],[c*.75,s*.8,z+l]],t=>.10*(1-t*.9),5,6,bark(z,.1,3))))}
 for(let i=0;i<6;i++){const a=i*2.4,z=-3.4+i*.6,r=lerp(.46,.27,(z+4.2)/4.4);arm.push(ni(shade(new T.SphereGeometry(.12,7,5),()=>.62).scale(1,1,1.5).translate(sin(a)*r*.93-.03,cos(a)*r*.93,z)))} // knots, half sunk
 m.piece('arm','Arm',skin(merge(arm)),O);
 const F=[[-.24,.04,1.3,1.5],[-.08,.11,1.5,1.75],[.09,.11,1.42,1.65],[.23,.03,1.15,1.4],[.27,-.14,.85,1.0]];
 F.forEach(([x,y,l1,l2],i)=>{const n=i+1;m.bone('F'+n,'Arm',[x,y,.2]).bone('G'+n,'F'+n,[x,y,.2+l1]); // bones and shapes both stand where they are on the whole arm
  m.piece('f'+n,'F'+n,skin(ni(limb([[0,0,-.12],[.02,.05,l1*.5],[0,0,l1+.03]],t=>lerp(.10,.060,t)*(1+.38*Math.exp(-(((t-1)/.1)**2))),7,7,bark(n,.12,3))).translate(x,y,.2)),O);
  m.piece('g'+n,'G'+n,skin(ni(limb([[0,0,-.04],[.02,-.05,l2*.55],[0,-.34,l2]],t=>.064*(1-t*.95),9,6,bark(n+4,.1,3))).translate(x,y,.2+l1),.12),O)});
 out.push(m);
 const t=k.model('night_twig',{height:.3,pack:'night'});t.bone('Root',null,[0,0,0]);t.piece('twig','Root',skin(merge([ni(limb([[-.55,.07,0],[-.1,.12,.06],[.4,.08,0],[1.05,.05,-.2]],t=>.085*(1-t*.9),9,7,bark(2,.12,3))),ni(shade(new T.ConeGeometry(.05,.22,5).rotateZ(PI/2).translate(-.63,.09,.02),()=>1.6))])),O);out.push(t);
 return out}
