// THE SEA under the cliffs (sixth night). Owner: nights. It was one flat sheet of blue glass up to the shingle. Swells that come in on a slant, shorten and rise over the shallows, and break in ragged lines of foam that run up the stones and are pulled back.
//   night_sea   x -150..150, z 0 (up the beach) .. 170 (out at sea, where it lies level with the flat water); y 0 = still water. Missions/cliffs breathes it in and out. Colours are in the corners: dark under, grey-green on the crest, white where it breaks.
import {noise} from './_nature.mjs';
export default k=>{const{T,V,lerp,ss,sin,cos,PI,min,max,abs,exp}=k,m=k.model('night_sea',{height:2,pack:'night'});m.bone('Root',null,[0,0,0]);
 const Z=[];let z=0;while(z<170){Z.push(z);z+=lerp(1.0,6.5,ss(18,120,z))}Z.push(170);const X=[];for(let x=-150;x<=150.01;x+=5.2)X.push(x); // 5.2, not 2.8: at 2.8 the water was 14,338 triangles, over the 8,000 a piece may have, and the deploy refused the whole build (old PM, 2 Jan)
 const n=(x,y,s=0)=>noise(x+s*17.3,y-s*9.1,s),shape=(x,z)=>{ // how far into its wave this spot is: the crest is steeper toward the land, and no crest runs straight
  const slow=z*.30+2.3*sin(z*.012)+.026*x+3.4*n(x*.022,z*.017,1)+1.3*n(x*.06,z*.045,2)+.35*n(x*.17,z*.12,8),near=ss(75,14,z),ph=slow+.45*near*sin(slow),c=.5+.5*cos(ph),sharp=lerp(1.3,2.6,near);
  const big=lerp(.34,.95,ss(90,24,z))*lerp(.45,1,ss(-.5,.5,n(x*.02,z*.011+Math.floor(slow/(2*PI))*1.7,3)))*ss(170,120,z)*ss(4,16,z);
  const crest=c**sharp,y=big*(crest-.28)+.10*n(x*.22,z*.24,4)*ss(165,120,z);
  const back=.5+.5*cos(ph-.75),rough=.42+.55*n(x*.13,z*.42,5)+.5*n(x*.33,z*.8,6),brk=ss(38,18,z)*ss(.62,.98,c+.45*n(x*.07,z*.05,7))+ss(30,12,z)*ss(.45,.95,back)*.42+ss(16,8,z)*.30;
  return{y,f:min(1,max(0,brk*ss(.25,.85,rough)*1.05)),c:crest}};
 const P=[],N=[],C=[],U=[];const at=X.map(x=>Z.map(z=>{const q=shape(x,z);q.p=V(x,q.y,z);const e=.5;q.n=V((shape(x-e,z).y-shape(x+e,z).y)/(2*e),1,(shape(x,z-e).y-shape(x,z+e).y)/(2*e)).normalize();const deep=[.018,.048,.060],lit=[.060,.135,.145],w=[.62,.70,.73];q.k=[0,1,2].map(i=>lerp(lerp(deep[i],lit[i],min(1,q.c*.75+.25*ss(40,8,z))),w[i],q.f));return q}));
 const put=q=>{P.push(q.p.x,q.p.y,q.p.z);N.push(q.n.x,q.n.y,q.n.z);C.push(...q.k);U.push(q.p.x/8,q.p.z/8)};
 for(let i=0;i<X.length-1;i++)for(let j=0;j<Z.length-1;j++){const a=at[i][j],b=at[i+1][j],c=at[i][j+1],d=at[i+1][j+1];(i+j)%2?[a,c,b,b,c,d].forEach(put):[a,c,d,a,d,b].forEach(put)}
 const g=new T.BufferGeometry();for(const[n_,a,s]of[['position',P,3],['normal',N,3],['color',C,3],['uv',U,2]])g.setAttribute(n_,new T.Float32BufferAttribute(n_=='color'?a.map((v,i)=>{const r=a[i-i%3];return r+(v-r)*.34})/* night water: nearly grey, a breath of blue (it was mixed by a picture that showed only the red of it, and stood in the game as turquoise) */:a,s));
 m.piece('water','Root',g,{color:'#ffffff',mat:'SmoothPlastic',ao:false,shape:'Block',shadow:false});return[m]}
