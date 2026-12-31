// The unicorn's meadow. Owner: nights. night_meadow_a/b/c: a swathe of long fine grass six studs across, all leaning one way as the night air combs it, dark at the root and silver at the tip; c is thinner, with seed heads standing over it.
import {noise} from './_nature.mjs';
export default k=>{const{T,V,rng,lerp,ss,sin,cos,PI}=k,out=[];
 for(const[n,seed,N,H,seeds]of[['a',5,440,1.45,7],['b',11,420,1.15,4],['c',17,330,1.05,20]]){const R=rng(seed),P=[],C=[],m=k.model('night_meadow_'+n,{height:H,pack:'night'});m.bone('Root',null,[0,0,0]);
  const tri=(a,b,c,ca,cb,cc)=>{P.push(...a,...b,...c);for(const g of[ca,cb,cc])C.push(g,g,g)};
  for(let i=0;i<N;i++){const t=i*2.39996,d=3.1*Math.sqrt((i+.5)/N)*R.r(.88,1.1),x=cos(t)*d,z=sin(t)*d*.86,thin=ss(3.3,1.6,d),h=H*lerp(.42,1,thin)*R.r(.62,1.12)*(.8+.35*noise(x*.6,z*.6,seed)),f=R()*PI*2,one=i%3>0,w=one?R.r(.013,.022):R.r(.014,.024),lx=(.42+.3*noise(x*.4,z*.4,seed+3))*h+R.r(-.3,.3),lz=.16*h+R.r(-.3,.3),dx=cos(f)*w,dz=sin(f)*w;
   const p=(v,s)=>[x+lx*v*v+dx*s*(1-v*.8),-.12+(h+.12)*v*(1-.16*v*v),z+lz*v*v+dz*s*(1-v*.8)],g=v=>lerp(.30,1.12,v**.8)*(.82+.3*R());const g0=.28,g1=g(.5),g2=g(1);
   if(one){tri(p(0,-1.4),p(0,1.4),p(.8,0),g0,g0,g(.7));continue}tri(p(0,-1),p(0,1),p(.5,1),g0,g0,g1);tri(p(0,-1),p(.5,1),p(.5,-1),g0,g1,g1);tri(p(.5,-1),p(.5,1),p(1,0),g1,g1,g2)}
  for(let i=0;i<seeds;i++){const a=R()*6.28,d=R.r(0,2.6),x=cos(a)*d,z=sin(a)*d,h=H*R.r(1.15,1.6),lx=.3*h,s=.012;const q=v=>[x+lx*v*v,-.1+h*v*(1-.12*v*v),z+.12*h*v*v];
   for(const f of[0,2.1,4.2]){const e=[cos(f)*s,0,sin(f)*s],b=q(0),t=q(.82);tri([b[0]-e[0],b[1],b[2]-e[2]],[b[0]+e[0],b[1],b[2]+e[2]],t,.4,.4,.9);for(let j=0;j<4;j++){const v=.72+j*.075,o=q(v),l=.11,c=[o[0]+cos(f+j)*l*.7,o[1]+l,o[2]+sin(f+j)*l*.7];tri(o,[c[0]+.03,c[1]-.05,c[2]],c,1,1.15,1.2)}}}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('uv',new T.Float32BufferAttribute(new Float32Array(P.length/3*2),2));g.computeVertexNormals();
  // lit as a field, not as knives: normals mostly up
  const q=g.attributes.normal;for(let i=0;i<q.count;i++){const v=V(q.getX(i)*.35,1,q.getZ(i)*.35).normalize();q.setXYZ(i,v.x,v.y,v.z)}g.setAttribute('color',new T.Float32BufferAttribute(C,3));
  m.piece('grass','Root',g,{color:'#98a588',slot:'grass',mat:'Fabric',shadow:false,ao:false,shape:'Block'});out.push(m)}
 return out}
