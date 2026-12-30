// The Bridge Troll (third night). Owner: nights. night_post: a bridge post that was a tree when the bridge was young, bark on, its head cut slanting and gone grey, rope wound round it twice. 11 high, 2.2 thick, foot at the origin
import {noise,bark} from './_nature.mjs';import {Bag} from './_wild.mjs';import {photo} from './_real.mjs';
export default k=>{const{T,V,rng,limb,merge,shade,lerp,ss,sin,cos,PI,surf}=k,TAU=2*PI,out=[];
 for(const [n,seed] of [['night_post',11],['night_post_b',23]]){const m=k.model(n,{height:11,pack:'night3'}),R=rng(seed),B=new Bag(R,'oak');m.bone('Root',null,[0,0,0]);
  const bend=y=>[.16*sin(y*.5+seed),.12*sin(y*.7+seed*2)],P=y=>{const[a,b]=bend(y);return V(a,y,b)},rad=y=>1.02*(1+.42*ss(1.6,-.6,y))*(1-.02*y);
  B.limb([-1.2,0,1.5,3.5,5.5,7.5,9.4,10.9].map(P),t=>rad(lerp(-1.2,10.9,t)),46,22,{wob:bark(seed,.13,7),tile:4,c:(p,q)=>lerp(.45,1,ss(-.4,1.8,p.y))});
  for(const[y,a]of[[4.4,.6],[7.6,3.6]]){const p=P(y),d=V(cos(a),.5,sin(a));B.limb([p.clone().addScaledVector(d,.5),p.clone().addScaledVector(d,1),p.clone().addScaledVector(d,1.5)],t=>lerp(.36,.24,t),6,8,{wob:bark(seed+y,.12,3),tile:2})}
  m.piece('trunk','Root',B.geo(),{color:'#d8cbbb',mat:'Wood',ao:false});
  const top=surf((u,v)=>{const a=(1-u)*TAU,r=(1-v)*.86,[x,z]=bend(10.9);return[x+cos(a)*r,10.86+cos(a)*r*.22+.03*noise(cos(a)*r*6,sin(a)*r*6,seed),z+sin(a)*r]},22,6);const g=photo(shade(top,(x,y,z)=>.7+.3*noise(x*7,z*7,2)),'beam',2);g.userData={skin:'beam'};m.piece('cut','Root',g,{color:'#b5aa9a',mat:'Wood',shape:'Block'});
  const l=[];for(const[y0,turns]of[[8.6,7],[1.5,4]]){const N=turns*18,q=[];for(let i=0;i<=N;i++){const a=i/18*TAU,y=y0+i/N*turns*.27+.03*noise(i*.3,y0,1),[x,z]=bend(y),r=rad(y)+.09;q.push([x+cos(a)*r,y,z+sin(a)*r])}l.push(limb(q,()=>.135,N*2,8));for(let e=0;e<2;e++){const s=q[e?N:0],a=R()*TAU;l.push(limb([s,[s[0]*1.25,s[1]-.3,s[2]*1.25+.1],[s[0]*1.3+.1*cos(a),s[1]-1.1,s[2]*1.3]],t=>.13*(1-.4*t),8,6))}}
  const rope=photo(shade(merge(l),(x,y,z)=>.6+.4*noise(x*9,y*22,z*9)),'jute',1.2);rope.userData={skin:'jute'};m.piece('rope','Root',rope,{color:'#7d766a',mat:'Fabric',shape:'Block'});out.push(m)}
 return out}
