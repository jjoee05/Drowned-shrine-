// HER POOL (the glade, fifth night). Owner: nights. It was a flat blue sheet. Still water shows what stands behind it: from every side the far bank comes out black with pale trunks hanging down in it, and the sky lies open in the middle. So that is painted from the middle outward, and holds from wherever you stand.
//   night_pool   76 by 58, y 0 = the water; breathed on by a wind you cannot feel (ripples a few hundredths high). The shore of the glade hides its rim.
import {noise} from './_nature.mjs';
export default k=>{const{T,V,rng,lerp,ss,sin,cos,PI,min,max,abs}=k,R=rng(77),m=k.model('night_pool',{height:.3,pack:'night'});m.bone('Root',null,[0,0,0]);
 const NA=150,NR=26,A=38,B=29,TR=[];for(let i=0;i<46;i++)TR.push([i/46*2*PI+R.r(-.06,.06),R.r(.010,.026),R.r(.50,.74),R.r(.35,1),R.r(-.05,.05)]);
 const y=(x,z)=>.020*sin(x*.55+z*.31+1.7*noise(x*.07,z*.07,1))+.016*sin(z*.83-x*.22+1.4*noise(x*.09,z*.09,2))+.030*noise(x*.35,z*.5,3);
 const sky=[.030,.052,.112],dark=[.004,.008,.018],pale=[.115,.145,.205];
 const pt=[];for(let j=0;j<=NR;j++){const row=[],t=(j/NR)**.82;for(let i=0;i<NA;i++){const a=i/NA*2*PI,sq=(Math.abs(cos(a))**2.6+Math.abs(sin(a))**2.6)**(-1/2.6),x=cos(a)*A*t*sq,z=sin(a)*B*t*sq,s=Math.hypot(x/33,z/23.5);
   const wob=.012*sin(s*46+noise(x*.3,z*.3,5)*3),top=.60+.16*noise(cos(a)*6,sin(a)*6,7)+.07*noise(cos(a)*19,sin(a)*19,8),trees=ss(top-.05,top+.06,s+wob),q=[0,1,2].map(c=>lerp(sky[c]*lerp(1.12,.86,s),dark[c],trees*.93));
   for(const[b,w,from,br,lean]of TR){let d=abs(((a+wob*.5+lean*(1-s)-b+9*PI)%(2*PI))-PI);const f=ss(w*1.5,w*.4,d)*ss(from,from+.14,s)*br*.75;if(f>0)for(let c=0;c<3;c++)q[c]=lerp(q[c],pale[c]*.7,f)}
   const gl=.012*max(0,noise(x*.5,z*1.1,9))*(1-trees);const e=.25,n=V((y(x-e,z)-y(x+e,z))/(2*e)*1.6,1,(y(x,z-e)-y(x,z+e))/(2*e)*1.6).normalize();row.push({p:V(x,y(x,z),z),n,c:q.map(v=>v+gl)})}pt.push(row)}
 const P=[],N=[],C=[],U=[],put=q=>{P.push(q.p.x,q.p.y,q.p.z);N.push(q.n.x,q.n.y,q.n.z);C.push(...q.c);U.push(q.p.x/8,q.p.z/8)};for(let j=0;j<NR;j++)for(let i=0;i<NA;i++){const e=(i+1)%NA,a=pt[j][i],b=pt[j][e],c=pt[j+1][i],d=pt[j+1][e];if(j)[a,b,d].forEach(put);[a,d,c].forEach(put)}
 const g=new T.BufferGeometry();for(const[n,a,s]of[['position',P,3],['normal',N,3],['color',C,3],['uv',U,2]])g.setAttribute(n,new T.Float32BufferAttribute(n=='color'?a.map((v,i)=>{const r=a[i-i%3];return r+(v-r)*0.26})/* night water: nearly grey, a breath of blue (it was mixed by a picture that showed only the red of it, and stood in the game as turquoise) */:a,s));
 m.piece('water','Root',g,{color:'#ffffff',mat:'SmoothPlastic',refl:.12,ao:false,shape:'Block',shadow:false});return[m]}
