// tree_oak_great — the Falling Oak (owner: wilds). 80 tall, limbs 36 out. Pieces called base* belong to the stump (below the saw line at y=6.5); the rest hangs on bone Top
// (joint at the hinge height) so it can topple. bark, leaf, leaf2 are recolourable. The map puts base* in OakStump and the others in OakTop.
import {leaves,grow,toes,blob,noise,bark,leaf,Cards} from './_nature.mjs';
export default k=>{const{T,V,rng,limb,merge,put,shade,lerp,ss,sin,cos,PI,exp,abs,min,max,surf,ball}=k;const R=rng(404);
 const m=k.model('tree_oak_great',{height:80,pack:'nature'});m.bone('Root',null,[0,0,0]);m.bone('Top','Root',[0,6.5,0]);
 const CUT=6.5,ridge=(y,q)=>1+.055*sin(q*9+y*.35)+.04*sin(q*17-y*.5)+.03*sin(q*5+y*.9)+.05*noise(cos(q)*2.5,y*.22,sin(q)*2.5);
 const flare=(y,q)=>{const b=max(0,sin(q*3.5+.6+sin(q)*1.2));return 6.1-.055*y+5.2*exp(-y/3.2)*(.45+.75*b*b)};
 const cx=y=>1.1*sin(y*.07),cz=y=>.9*sin(y*.05+1)-.76;
 const col=(y0,y1,nv,nu)=>surf((u,v)=>{const y=lerp(y0,y1,v),q=u*2*PI,r=flare(max(0,y),q)*ridge(y,q);return[cx(y)+cos(q)*-r,y,cz(y)+sin(q)*r]},nu,nv,true);
 const crease=(g,h)=>shade(g,(x,y,z)=>{const q=Math.atan2(z-cz(y),-(x-cx(y))),r=Math.hypot(x-cx(y),z-cz(y))/max(.1,flare(max(0,y),q));return lerp(.45,1,ss(.88,1.09,r))*lerp(.7,1,ss(-1,h,y))});
 // stump with its great knuckled roots
 const rt=[];for(let i=0;i<11;i++){const a=i/11*2*PI+R.r(-.2,.2),l=R.r(8,15),b=a+R.r(-.55,.55),r0=R.r(1.1,1.9);const p=(q,d,y)=>[cos(q)*d,y,sin(q)*d];rt.push(limb([p(a,5,4.2),p(a,8.4,2.1),p(lerp(a,b,.4),8+l*.35,.95),p(lerp(a,b,.75),8+l*.7,.35),p(b,8+l,-1.4)],t=>r0*lerp(1.15,.2,t),8,7,bark(i,.13,4)));
  if(i%2){const c=lerp(a,b,.4),s=R.pick([-1,1]);rt.push(limb([p(c,8+l*.3,.9),p(c+s*.22,8+l*.55,.6),p(c+s*.42,8+l*.8,-.9)],t=>r0*.55*lerp(1,.2,t),6,6,bark(i,.1,3)))}}
 m.piece('base','Root',crease(col(-1.4,CUT,8,50),3),{color:'#80664b',slot:'bark',mat:'Wood',shape:'Cylinder'});
 m.piece('base_roots','Root',shade(merge(rt),(x,y)=>lerp(.55,1,ss(-.4,2.4,y))),{color:'#77604a',slot:'bark',mat:'Wood',shape:'Cylinder'});
 // trunk rises, swells where the great limbs leave
 const H=54,trunk=surf((u,v)=>{const y=lerp(CUT,H,v),q=u*2*PI,r=flare(y,q)*ridge(y,q)*lerp(1,.12,ss(24,H,y)**1.1)+1.3*exp(-((y-25)**2)/40);return[cx(y)+cos(q)*-r,y,cz(y)+sin(q)*r]},44,22,true);
 const bits=[],tips=[],L=[];const cpt=y=>V(cx(y),y,cz(y));
 const arm=(p,d,l,r,depth,up)=>{const e=[p];let q=p.clone(),dd=d.clone().normalize();const n=depth?3:4;for(let i=0;i<n;i++){dd.add(V(R.r(-.32,.32),up*(i<n/2?.5:1)+R.r(-.18,.2),R.r(-.32,.32))).normalize();q=q.clone().addScaledVector(dd,l/n);e.push(q)}bits.push(limb(e,t=>r*lerp(1.25,.16,t**.75),depth==0?10:depth==1?5:3,depth==0?9:depth==1?5:3,bark(R()*9,depth?.08:.12,depth?3:5)));
  const cv=new T.CatmullRomCurve3(e);const m2=depth==0?5:depth==1?2:0;for(let i=0;i<m2;i++){const t=lerp(.34,.95,(i+R()*.7)/m2),pp=cv.getPoint(t),tt=cv.getTangent(t);const s=(i%2?1:-1);const sd=V(-tt.z,0,tt.x).multiplyScalar(s*R.r(.5,1.1));arm(pp,tt.add(sd).add(V(0,R.r(-.1,.55),0)),l*lerp(.6,.38,t)*R.r(.9,1.15),r*lerp(1.1,.25,t)*.62,depth+1,.12)}
  if(depth>=1||1)tips.push({p:q,depth,l})};
 // limbs low and wide, then climbing: long level arms are what makes an oak old
 for(const[y,a,u,l,r]of[[19,2.7,.22,31,2],[21.5,.5,.12,33,2.1],[24,4.35,.3,29,1.9],[27,1.55,.35,28,1.7],[30,5.45,.5,26,1.6],[34,3.5,.75,24,1.4],[38,.9,.9,23,1.25],[42,4.8,1.1,21,1.1],[45,2.4,1.9,24,1.2]])arm(cpt(y).add(V(cos(a)*3,0,sin(a)*3)),V(cos(a),u,sin(a)),l,r,0,.1);
 // hollow where the owl lives (north-east side) with a swollen lip
 const lip=put(new T.TorusGeometry(1.7,.62,7,18),cx(17)+5.2,17,cz(17)+4,0,PI/2-.66,0,[.82,1.35,1]);
 m.piece('trunk','Top',merge(crease(trunk,18),shade(lip,()=>.85)),{color:'#80664b',slot:'bark',mat:'Wood',shape:'Cylinder'});
 m.piece('branches','Top',shade(merge(bits),(x,y,z,nx,ny)=>lerp(.7,1,ss(-.6,.6,ny))),{color:'#74604a',slot:'bark',mat:'Wood'});
 const c=tips.filter(t=>t.depth==2||(t.depth==1)).map(t=>({p:[t.p.x,t.p.y+.8,t.p.z],r:[R.r(5.6,7.8),R.r(3.3,4.5),R.r(5.6,7.8)]}));for(let i=c.length-1;i>0;i--){const j=Math.floor(R()*(i+1));[c[i],c[j]]=[c[j],c[i]]}
 const use=[];for(const q of c){if(use.every(u=>Math.hypot(u.p[0]-q.p[0],(u.p[1]-q.p[1])*1.4,u.p[2]-q.p[2])>7.2))use.push(q)}for(const q of use)q.n=Math.floor((10300/use.length-80)/4);
 console.log('  oak clusters',use.length);const A=use.filter((_,i)=>i%2),B=use.filter((_,i)=>!(i%2));
 m.piece('leaves','Top',leaves(R,A,{size:3.1,wide:.6}),{color:'#b0702c',slot:'leaf',mat:'LeafyGrass'});m.piece('leaves2','Top',leaves(R,B,{size:3.1,wide:.6}),{color:'#c98f35',slot:'leaf2',mat:'LeafyGrass'});
 return m}
