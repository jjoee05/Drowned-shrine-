// What the walk along the workshop needs and nobody had made (Shared/CraftWalk, world/Workroom). Wand units: the grip of the wand at 0, its tip along -Z, as every fine wand. Owner: next chat, 30 Dec.
//   craft_bark    pieces b01..b28: a hazel stick's bark, slice by slice from the hand to the tip; craft_pale  p01..p28: the fresh wood under it, cut in long flats. The finished wand lies inside both.
//   craft_rune    the leaf rune as a burnt line on the top of the grip     craft_rest  two iron forks on a clay slab, where a wand lies to be branded
//   craft_ribbon_1..3  a shaving, longer and tighter each time (its root at 0, growing along +X, curling up)
import {photo} from './_real.mjs';import {noise} from './_nature.mjs';
export const N=28,Z0=.46,Z1=-2.86;
export default k=>{const{T,V,put,merge,shade,surf,limb,cyl,rbox,lerp,ss,sin,cos,PI,max,min,abs,exp}=k,out=[];
 const start=(n,h=1)=>{const m=k.model(n,{height:h,pack:'craftroom'});m.bone('Root',null,[0,0,0]);out.push(m);return m};
 const mid=z=>[.03*sin(z*1.3+.5)+.012*sin(z*4),.02*sin(z*1.7)]; // no stick is straight
 const barkR=(z,q)=>.168-.018*ss(0,-2.8,z)+.012*sin(q*3+z*2)+.007*noise(cos(q)*3,sin(q)*3,z*7)+.03*exp(-(((z+1.02)/.09)**2))*max(0,cos(q-1))**2+.026*exp(-(((z+2.05)/.08)**2))*max(0,cos(q-3.6))**2;
 const paleR=(z,q)=>{const r=z>-.62?.138:lerp(.128,.098,ss(-.62,-2.7,z)),n=9,a=q*n/(2*PI),f=a-Math.floor(a)-.5;return r*(1-.035*(1-4*f*f)*-1-.035)+.004*sin(z*9+Math.floor(a)*2)};
 const slices=(name,id,R,skin,tile,col)=>{const m=start(name);for(let i=0;i<N;i++){const a=lerp(Z0,Z1,i/N),b=lerp(Z0,Z1,(i+1)/N),nu=26;
   const wall=surf((u,v)=>{const q=u*2*PI,z=lerp(a,b,v),[x,y]=mid(z),r=R(z,q);return[x+cos(q)*r,y+sin(q)*r,z]},nu,3,true);
   const cap=(z,s)=>surf((u,v)=>{const q=u*2*PI*s,[x,y]=mid(z),r=R(z,q)*(.02+.98*v);return[x+cos(q)*r,y+sin(q)*r,z]},nu,1,true);
   const g=merge(wall,cap(a,1),cap(b,-1));m.piece(id+String(i+1).padStart(2,'0'),'Root',skin?photo(g,skin,tile,{grain:'z'}):shade(g,(x,y,z)=>.9+.1*sin(z*31+x*40)),{color:col,mat:'Wood',skin:skin||undefined,ao:false})}};
 slices('craft_bark','b',barkR,'oak',1.5,'#cdb9a4');slices('craft_pale','p',paleR,null,1,'#f7c283');
 {const m=start('craft_rune'),G=[[.5,.95],[.2,.55],[.5,.06],[.8,.55],[.5,.95],[.5,.3]],P=[];for(let i=0;i<G.length-1;i++)for(let j=0;j<6;j++)P.push([0,1].map(c=>lerp(G[i][c],G[i+1][c],j/6)));P.push(G.at(-1));
  const pts=P.map(([u,v])=>{const a=(u-.5)*.26/.118,z=-.2+(v-.5)*.3;return[sin(a)*.118,cos(a)*.118+.004,z]});const line=[];for(let i=0;i<pts.length-1;i++){line.push(limb([pts[i],pts[i].map((x,c)=>(x+pts[i+1][c])/2),pts[i+1]],()=>.0095,2,6))}
  m.piece('line','Root',merge(line),{color:'#ff9a3c',mat:'Neon',shadow:false,ao:false})}
 {const m=start('craft_rest',.6),iron=[],fork=(x)=>{iron.push(limb([[x,.08,0],[x,.26,0],[x+.0,.36,0]],()=>.032,6,8));for(const s of[-1,1])iron.push(limb([[x,.34,0],[x,.38,s*.09],[x,.47,s*.17],[x,.56,s*.19]],t=>.03*(1-.35*t),10,8));iron.push(put(cyl(.09,.12,.05,14),x,.1,0))};fork(-.95);fork(.42);
  m.piece('iron','Root',photo(merge(iron),'iron',1.5),{color:'#8d8a88',mat:'CorrodedMetal',skin:'iron'});
  const g=k.deform(rbox(2.15,.1,.86,.04,3),(x,y,z)=>[x+.02*noise(x*3,y,z*3),y+.012*noise(x*5,0,z*5),z+.02*noise(x*3,1,z*3)]);m.piece('slab','Root',photo(put(g,-.26,.05,0),'lichen',2.2),{color:'#a08a78',mat:'Slate',skin:'lichen'})}
 for(const[n,turns,L]of[[1,1.6,.5],[2,2.6,.8],[3,3.6,1.15]]){const m=start('craft_ribbon_'+n);const f=(u,v,o)=>{const a=v*turns*2*PI,r=(.055+.11*(1-v))*1,x=L*v**.8*.75;const w=(u-.5)*(.085-.03*v);return[x*.8+w*.75,r*(1-cos(a))*1+.0+o*cos(a)*-1,r*sin(a)*.95+w*.55+o*sin(a)]};
  const g=merge(surf((u,v)=>f(u,v,0),3,64),surf((u,v)=>f(1-u,v,.007),3,64));m.piece('curl','Root',shade(g,(x,y,z)=>.86+.14*sin(x*30)),{color:'#f8cd92',mat:'Wood',ao:false})}
  // the hand games of the bench (Shared/CraftPlay, people chat): a silversmith's hammer (its handle at 0, its head towards -Z, its face down), the slate plate silver is poured on, a paper bird and its wing
 {const m=start('craft_hammer',.4);
  const h=limb([[0,0,.5],[0,.012,.25],[0,0,-.1],[0,-.006,-.6],[0,0,-1.12]],t=>.052-.02*ss(.35,.75,t)+.012*ss(.8,1,t),20,12);m.piece('handle','Root',photo(h,'oak',1.2,{grain:'z'}),{color:'#a9794f',mat:'Wood',skin:'oak'});
  const head=put(k.lathe([[0,-.166],[.085,-.166],[.097,-.158],[.099,-.13],[.09,-.1],[.064,-.062],[.06,-.03],[.072,0],[.076,.03],[.07,.062],[.054,.085],[.05,.11],[.056,.14],[.05,.17],[.03,.192],[0,.2]],28),0,0,-1.05);
  m.piece('steel','Root',photo(head,'iron',1.2),{color:'#e4e6ea',mat:'Metal',skin:'iron'});}
 {const m=start('craft_die',.3);const g=k.deform(rbox(1.62,.13,1.62,.05,8),(x,y,z)=>[x+.012*noise(x*4,y,z*4),y+.006*noise(x*6,1,z*6),z+.012*noise(x*4,2,z*4)]);m.piece('slab','Root',photo(g,'lichen',1.7),{color:'#5d5650',mat:'Slate',skin:'lichen'});
  const rim=[];for(const[a,b,c,d]of[[-.72,-.72,.72,-.72],[.72,-.72,.72,.72],[.72,.72,-.72,.72],[-.72,.72,-.72,-.72]])rim.push(limb([[a,.07,b],[(a+c)/2,.07,(b+d)/2],[c,.07,d]],()=>.017,4,8));
  for(const s of[-1,1]){rim.push(limb([[s*.76,0,-.42],[s*.9,0,-.4],[s*.935,0,-.3],[s*.935,0,0],[s*.935,0,.4],[s*.9,0,.52],[s*.76,0,.54]],()=>.046,26,10))}m.piece('iron','Root',photo(merge(rim),'iron',1.3),{color:'#8b8580',mat:'Metal',skin:'iron'})}
 {const tri=(...t)=>{const a=[];for(const[p,q,r]of t){a.push(surf((u,v)=>[0,1,2].map(i=>lerp(lerp(p[i],q[i],u),r[i],v)),1,1),surf((u,v)=>[0,1,2].map(i=>lerp(lerp(q[i],p[i],u),r[i],v)),1,1))}return merge(a)};
  const b=start('craft_bird',.3),n=[0,.15,-.5],be=[0,.08,-.62],c=[0,.06,-.02],l=[-.075,.02,0],r=[.075,.02,0],bot=[0,-.1,.02],t1=[-.03,.17,.52],t2=[.03,.17,.52],nk=[0,.03,-.2];
  b.piece('paper','Root',tri([l,nk,c],[c,nk,r],[l,bot,nk],[bot,r,nk],[l,c,t1],[c,r,t2],[bot,l,t1],[r,bot,t2],[nk,n,[-.03,.02,-.24]],[nk,n,[.03,.02,-.24]],[n,be,[0,.09,-.47]]),{color:'#ffffff',mat:'SmoothPlastic',slot:'paper',ao:false});
  const w=start('craft_wing',.1);w.piece('paper','Root',tri([[0,0,-.2],[.56,.03,-.06],[0,0,.2]],[[.12,0,.15],[.56,.03,-.06],[.3,.0,.2]]),{color:'#ffffff',mat:'SmoothPlastic',slot:'paper',ao:false})}
 return out}
