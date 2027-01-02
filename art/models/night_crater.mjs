// The shore of the moon, where the third night ends. Owner: nights. night_crater_a/b: the rim of an old crater, 10 studs to its crest, standing in still water (y = 0 is the water: the floor inside and the foot outside lie under it).
// Broken all the way round: high where the light falls, worn down to a few stones elsewhere, with a smaller crater fallen into its edge.
import {noise} from './_nature.mjs';
export default k=>{const{T,lerp,ss,sin,cos,PI,exp,abs,max,min,hypot}=k,TAU=2*PI,out=[];
 for(const[n,s,low,hx,hz,hr]of[['a',3,.75,7.4,-6.6,3.1],['b',19,1.0,-8.8,-3.2,2.5]]){
  const h=(x,z)=>{const r0=hypot(x,z),a=Math.atan2(z,x),r=r0*(1+.07*noise(cos(a)*1.6,sin(a)*1.6,s)+.03*noise(cos(a)*5,sin(a)*5,s+1)),e=r/10;
   const high=max(.06,.55+.85*noise(cos(a)*1.1+s,sin(a)*1.1,2)+.3*noise(cos(a)*3.4,sin(a)*3.4,s+4))*low;
   let y=(e<1?lerp(-1.1,2.9*high,ss(.58,1,e)**1.5):2.9*high*exp(-(((e-1)/.34)**1.25)))-(e>1?.9*ss(1.25,1.9,e):0);
   const t=.5*noise(x*.55,z*.55,s+6)+.24*noise(x*1.5,z*1.5,s+7)+.1*noise(x*4,z*4,s+8);y+=t*(.35+.65*ss(.3,1.4,y+.5));
   const q=hypot(x-hx,z-hz)/hr;if(q<1.7)y+=q<1?lerp(-1.5,.5,ss(.35,1,q)):.5*(1-ss(1,1.7,q));return y};
  const A=96,Rr=[];for(let i=0;i<=8;i++)Rr.push(5+i*.5);for(let i=1;i<=9;i++)Rr.push(9+i*.28);for(let i=1;i<=9;i++)Rr.push(11.5+i*.75);
  const P=[],N=[],U=[],C=[],v=(i,j)=>{const a=j/A*TAU,x=cos(a)*Rr[i],z=sin(a)*Rr[i];return[x,h(x,z),z]},nn=(x,z)=>{const e=.12,q=new T.Vector3(h(x-e,z)-h(x+e,z),2*e,h(x,z-e)-h(x,z+e));return q.normalize()};
  const tri=(...t)=>{if(max(...t.map(p=>p[1]))<-.55)return;for(const p of t){const m=nn(p[0],p[2]);P.push(...p);N.push(m.x,m.y,m.z);U.push(p[0]/3.2,p[2]/3.2+p[1]/3.2);const c=min(1,max(.45,.72+.3*noise(p[0]*.8,p[2]*.8,s+9)+.16*p[1]))*lerp(.62,1,ss(-.1,.5,p[1]));C.push(c,c,c)}};
  for(let i=0;i<Rr.length-1;i++)for(let j=0;j<A;j++){const a=v(i,j),b=v(i,j+1),c=v(i+1,j),d=v(i+1,j+1);if((i+j)%2){tri(a,b,c);tri(b,d,c)}else{tri(a,b,d);tri(a,d,c)}}
  const g=new T.BufferGeometry();for(const[q,w,z]of[['position',P,3],['normal',N,3],['color',C,3],['uv',U,2]])g.setAttribute(q,new T.Float32BufferAttribute(w,z));g.userData.skin='crag';
  const m=k.model('night_crater_'+n,{height:4,pack:'night'});m.bone('Root',null,[0,0,0]);m.piece('rim','Root',g,{shape:'Block',mat:'Slate',color:'#dfe2ec',shadow:false});out.push(m)}
 return out}
