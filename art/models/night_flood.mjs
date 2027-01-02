// THE FLOOD IN THE CHURCH (the drowned bell). Owner: nights. It was one flat sheet of teal glass. Black still water with a slow breath in it: blind dark along the foot of every wall, green scum drifted into the corners, and three pale places where the moon comes down through the roof.
//   night_flood   230 by 210, y 0 = the water, origin = its middle (the map puts it at z -8 from the church's own). Half see-through: what swims under it must be seen.
import {noise} from './_nature.mjs';
export default k=>{const{T,V,lerp,ss,sin,max,min,abs}=k,m=k.model('night_flood',{height:.3,pack:'night'});m.bone('Root',null,[0,0,0]);
 const X=[],Z=[];for(let x=-115;x<-35;x+=8)X.push(x);for(let x=-35;x<35;x+=2.5)X.push(x);for(let x=35;x<115;x+=8)X.push(x);X.push(115);for(let z=-105;z<105;z+=z>-75&&z<62?2.5:4.6)Z.push(z);Z.push(105);
 const y=(x,z)=>.022*sin(x*.52+z*.27+1.9*noise(x*.07,z*.07,1))+.018*sin(z*.71-x*.2+1.6*noise(x*.09,z*.09,2))+.03*noise(x*.33,z*.4,3);
 const deep=[.006,.026,.030],mid=[.014,.062,.066],scum=[.040,.058,.020],moon=[.15,.205,.25],warm=[.16,.085,.03];
 const at=(x,z)=>{const zz=z-8/* the church's own z */,ax=abs(x),inside=ax<27&&zz<42&&zz>-76;
  const wall=min(inside||zz>42||zz<-76?99:0,Math.hypot(max(0,abs(ax-25)-1.5),max(0,abs(zz+17)-60)),Math.hypot(max(0,ax-25),abs(zz-42)),Math.hypot(max(0,ax-25),abs(zz+76)));
  const n=noise(x*.05,zz*.05,4),f=noise(x*.19,zz*.23,5),q=deep.map((d,c)=>lerp(d,mid[c],ss(-.35,.5,n+.4*f)));
  const s=ss(.16,.42,noise(x*.06+3,zz*.06,6)+.45*f+.34*ss(9,1,wall)-.05+.12*noise(x*.7,zz*.7,7))*.8;
  const o=ss(0,5,wall),out=q.map((v,c)=>lerp(v,scum[c],s)*lerp(.45,1,o));
  for(const[mx,mz,r]of[[-2,11,8.5],[2,-24,7.5],[-3,-57,6]]){const d=Math.hypot(x-mx,(zz-mz)*.8)/r,g=max(0,1-d*.62)**2*(.72+.5*noise(x*.6,zz*1.3,8));if(g>0)for(let c=0;c<3;c++)out[c]+=moon[c]*g}
  {const d=Math.hypot(x/4,(zz-47)/9),g=max(0,1-d*.7)**2*.5;for(let c=0;c<3;c++)out[c]+=warm[c]*g}
  return out.map(v=>max(.003,v))};
 const P=[],N=[],C=[],U=[],pt=Z.map(z=>X.map(x=>{const e=.3,h=y(x,z);return{p:[x,h,z],n:V((y(x-e,z)-y(x+e,z))/(2*e)*1.7,1,(y(x,z-e)-y(x,z+e))/(2*e)*1.7).normalize().toArray(),c:at(x,z)}})),put=q=>{P.push(...q.p);N.push(...q.n);C.push(...q.c);U.push(q.p[0]/8,q.p[2]/8)};
 for(let j=0;j<Z.length-1;j++)for(let i=0;i<X.length-1;i++){const a=pt[j][i],b=pt[j][i+1],c=pt[j+1][i],d=pt[j+1][i+1];[a,c,d].forEach(put);[a,d,b].forEach(put)}
 const g=new T.BufferGeometry();for(const[n,a,s]of[['position',P,3],['normal',N,3],['color',C,3],['uv',U,2]])g.setAttribute(n,new T.Float32BufferAttribute(a,s));
 m.piece('water','Root',g,{color:'#ffffff',mat:'SmoothPlastic',trans:.17,refl:.2,ao:false,shape:'Block',shadow:false});return[m]}
