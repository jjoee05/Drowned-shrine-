// REAL TREES (owner: ground chat). Photographed bark on trunks that flare into roots which run out and grip the ground; limbs, branches, twigs; crowns made of sprays cut from photographs (art/scans/sprays.json).
//   oak_real_a|b, birch_real_a|b, pine_real_a|b      to stand beside: about 25 thousand triangles
//   oak_mid, birch_mid, pine_mid                     past about 45 studs: a quarter of that
//   pine_far, oak_far                                the ridge line: a few hundred
//   oak_ancient                                      the hero: 60 studs, limbs like trees
// Autumn: the crowns are thin and the branches show, as on the ground below. Slot leaf / leaf2 take a colour (a multiplier: white = as photographed). Origin = foot of the trunk; the roots go under.
import {Bag} from './_wild.mjs';import {noise} from './_nature.mjs';
export default k=>{const{T,V,rng,lerp,ss,cl,sin,cos,PI,min,max,abs,exp,sqrt,hypot}=k;const out=[],UP=V(0,1,0);
 const start=(n,h)=>{const m=k.model(n,{height:h,pack:'wildtrees'});m.bone('Root',null,[0,0,0]);out.push(m);return m};
 // broadleaf. h height, r trunk radius, lod 0 near 1 mid 2 far
 const broad=(name,seed,o)=>{const{h,r,lod=0,from=.3,limbs=9,len=.42,up=.35,gnarl=.3,sprays,bark='oak',size=2.1,bare=.25,roots=7,rootLen=2.6,tile=5,leanK=.05,spread=1,taper=.8,sub=5,droop=0,tint=1}=o,R=rng(seed),m=start(name,h);
  const W=new Bag(R,bark),L=[new Bag(R,'sprays'),new Bag(R,'sprays')],S=new Bag(R,'leaves');
  const H0=h*(o.bole||.74);const la=R()*6.28,tp=[];let sx=0,sz=0;for(let i=0;i<=6;i++){const t=i/6;tp.push(V(sx+cos(la)*leanK*h*t*t,H0*t-(i?0:.5),sz+sin(la)*leanK*h*t*t));sx+=R.r(-1,1)*gnarl*h*.06;sz+=R.r(-1,1)*gnarl*h*.06}
  const ra=[];for(let i=0;i<roots;i++)ra.push(i/roots*6.283+R.r(-.22,.22));
  const flare=(t,a)=>{const y=t*H0;let b=0;for(const q of ra){const d=abs(((a-q+9.42)%6.283)-3.1416);b=max(b,exp(-d*d*14))}return exp(-y/(r*1.5))*(.35+1.05*b)+.22*exp(-y/(r*5))};
  const s=R()*50,wob=(t,a)=>1+flare(t,a)+(lod?0:.055*noise(cos(a)*3+s,t*h*.5,sin(a)*3)+.03*noise(cos(a)*9+s,t*h*.8,sin(a)*9));
  const rad=t=>r*lerp(1,.16,t**taper);
  const shade=(p,n)=>tint*lerp(.38,1,ss(-.1,r*2.2,p.y))*lerp(.7,1,ss(-.7,.3,n.y));
  // the frame of the trunk curve turns, so the roots are set by the real direction of each corner, not by the angle in the ring
  const cv=W.limb(tp,rad,[22,9,4][lod],[20,9,5][lod],{tile,c:shade,wob:(t,a)=>wob(t,-a)});
  if(lod<2)for(const[i,q]of ra.entries()){const l=r*rootLen*R.r(.7,1.5),b=q+R.r(-.5,.5),d=(a,x,y)=>V(cos(a)*x,y,sin(a)*x),r0=r*R.r(.26,.42);W.limb([d(q,r*.55,r*1.25),d(q,r*1.35,r*.42),d(lerp(q,b,.4),r+l*.42,r0*R.r(.2,.6)),d(lerp(q,b,.75),r+l*.76,r0*.02),d(b,r+l*1.25,-r0*.9)],t=>r0*lerp(1.25,.14,t**.8),[9,4][lod],[8,5][lod],{tile:tile*.8,wob:lod?null:(t,a)=>1+.16*noise(cos(a)*2,t*6+i,sin(a)*2),c:(p,n)=>tint*lerp(.36,.95,ss(-.05,r*.7,p.y))*lerp(.65,1,ss(-.5,.5,n.y))});
   if(!lod&&R()<.75){const f=lerp(q,b,.45),g=f+R.pick([-1,1])*R.r(.4,.8);W.limb([d(f,r+l*.38,r0*.3),d(lerp(f,g,.6),r+l*.62,r0*.12),d(g,r+l*.95,-r0*.8)],t=>r0*.5*lerp(1.1,.35,t),5,6,{tile:tile*.7,c:(p,n)=>tint*lerp(.4,.9,ss(-.05,r*.4,p.y))*lerp(.65,1,ss(-.5,.5,n.y))})}
   if(!lod)for(let j=0;j<3;j++){const t=R.r(.15,.8),x=(r+l*t*.7),a=lerp(q,b,t*.6)+R.r(-.16,.16);S.cushion(V(cos(a)*x,r*.42*(1-t)**2+r0*.2,sin(a)*x),R.r(.25,.6),R.r(.2,.45),R.r(.12,.24),{c:R.r(.6,.9),nu:11,nv:4})}}
  // branches
  const tips=[];const seg=[[7,5,3],[4,2,0]][min(lod,1)],rs=[[8,6,4],[5,3,0]][min(lod,1)];
  const arm=(p,d,l,rr,depth,R0=0)=>{ // R0: how far off the parent's bark is: there the branch swells into it
   const n=depth?3:5,e=[p.clone().addScaledVector(d,-rr*.6)];let q=p.clone(),dd=d.clone().normalize();for(let i=0;i<n;i++){dd.add(V(R.r(-1,1),R.r(-.7,.9)+up*.35*(i/n)-droop*(depth?1:.4)*(i/n),R.r(-1,1)).multiplyScalar(gnarl*(depth?.85:.75))).normalize();q=q.clone().addScaledVector(dd,l/n);e.push(q)}
   const f=t=>rr*lerp(1.12,.2,t**.8)+rr*.55*exp(-(((max(0,t*l-R0))/(rr*1.3))**1.3));let c2;if(lod<2&&(depth<2||!lod))c2=W.limb(e,f,seg[depth],rs[depth],{tile:tile*(depth?.7:.9),c:(P,N)=>tint*lerp(.55,1,ss(-.6,.6,N.y))});else c2=new T.CatmullRomCurve3(e);
   const kids=depth==0?sub+Math.floor(l/6):depth==1?(lod?3:4):0;for(let i=0;i<kids;i++){const t=lerp(depth?.25:.3,.98,(i+R()*.8)/kids),pp=c2.getPoint(t),tt=c2.getTangent(t),sd=(i%2?1:-1),sv=V(-tt.z,0,tt.x).normalize().multiplyScalar(sd*R.r(.55,1.25));arm(pp,tt.clone().add(sv).add(V(R.r(-.2,.2),R.r(-.25,.7),R.r(-.2,.2))).normalize(),l*lerp(.62,.34,t)*R.r(.8,1.2),f(t)*.66,depth+1,f(t))}
   if(depth==2)tips.push([c2,l,1]);else if(depth==1)tips.push([c2,l,.6])};
  for(let i=0;i<limbs;i++){const t=lerp(from,.97,(i+R()*.55)/limbs),p=cv.getPoint(t),a=la+i*2.4+R.r(-.35,.35),u=lerp(up*.55,up*2.6,t);arm(p,V(cos(a),u,sin(a)).normalize(),h*len*spread*lerp(1.08,.42,(t-from)/(1-from))*R.r(.85,1.15),rad(t)*lerp(.6,.95,t)*(o.thin||1),0,rad(t))}
  // the crown: sprays along every fine branch, thicker at the outside and the top
  const cen=V(cv.getPoint(.75).x,h*.62,cv.getPoint(.75).z),lo=h*from*.8;const n0=(o.count||900)/tips.length;let ix=0;
  for(const[c2,l,w]of tips)for(let i=0,n=max(1,Math.round(n0*w*R.r(.6,1.4)));i<n;i++){if(R()<bare*(1.2-.6*w))continue;const t=R.r(.35,1),p=c2.getPoint(t),tt=c2.getTangent(t),ou=p.clone().sub(cen).multiply(V(1,1.3,1)).normalize(),d=tt.multiplyScalar(.8).add(V(R.r(-1,1),R.r(-.9,.6)-droop,R.r(-1,1))).addScaledVector(ou,.35).normalize(),fc=V(R.r(-1,1),R.r(-.5,1)*(i%2?1:-1),R.r(-1,1)).addScaledVector(ou,i%3?.5:-.4).normalize();
   const deep=ss(.25,1,hypot((p.x-cen.x)/(h*len*spread*.95),(p.y-cen.y)/(h*.42),(p.z-cen.z)/(h*len*spread*.95)));const nn=ou.clone().multiplyScalar(.7).add(UP.clone().multiplyScalar(.35)).addScaledVector(fc,.35).normalize();const pick=sprays[Math.floor(R()*sprays.length*.999)];
   L[(ix++>>2)%2].spray(pick,p,d,fc,size*R.r(.72,1.25)*(lod==1?2.05:lod==2?3.2:1)/* past forty studs the gaps show more than the leaves do: fewer, larger, closed up (2 Jan: thin poles with a few tufts) */,{n:nn,c:lerp(.42,1.02,deep*.6+.4*ss(lo,h,p.y))*R.r(.82,1.1),cup:.2,pts:[11,8,7][lod]})}
  m.piece('trunk','Root',W.geo(),{mat:'Wood',slot:'bark',shape:'Cylinder'});for(const[i,b]of L.entries())if(b.tris)m.piece(i?'leaves2':'leaves','Root',b.geo(),{mat:'LeafyGrass',slot:i?'leaf2':'leaf',shadow:lod<2});if(S.tris)m.piece('moss','Root',S.geo(),{mat:'LeafyGrass',slot:'moss',shadow:false})};
 const AUT=['oak_rus','oak_bro','oak_bro','oak_gold','oak_rus','oak_green2'];
 broad('oak_real_a',5,{h:34,r:1.35,sprays:AUT,count:1050,limbs:9,gnarl:.36});
 broad('oak_real_b',17,{h:30,r:1.6,sprays:['oak_bro','oak_rus','oak_bro','oak_gold'],count:900,limbs:8,gnarl:.44,bare:.4,from:.24,spread:1.1});
 broad('oak_mid',29,{h:33,r:1.35,lod:1,sprays:AUT,count:330,limbs:8,gnarl:.36});
 broad('oak_far',31,{h:32,r:1.4,lod:2,sprays:AUT,count:95,limbs:6,bare:0});
 broad('oak_bare',37,{h:31,r:1.4,sprays:['oak_bro'],count:60,limbs:10,gnarl:.5,bare:.5,from:.22,spread:1.05,sub:6}); // dead or stripped: all bone
 broad('bare_mid',37,{h:31,r:1.4,lod:1,sprays:['oak_bro'],count:60,limbs:10,gnarl:.5,bare:.5,from:.22,spread:1.05,sub:6});
 broad('oak_ancient',41,{h:58,r:3.6,sprays:AUT,count:1300,limbs:9,gnarl:.42,size:3.1,from:.22,len:.5,up:.28,roots:11,rootLen:3,tile:8,taper:.7,sub:6});
 const YEL=['birch_yel','birch_yel','birch_yel','birch_green'];
 broad('birch_real_a',51,{h:33,r:.62,bark:'birch',thin:.5,sprays:YEL,count:1150,limbs:14,len:.23,up:.95,gnarl:.2,size:1.35,bole:.93,from:.34,droop:.35,roots:5,rootLen:2.2,tile:3.6,sub:4,bare:.35,taper:1.05,tint:1.05});
 broad('birch_real_b',57,{h:28,r:.52,bark:'birch',thin:.5,sprays:YEL,count:950,limbs:13,len:.25,up:.8,gnarl:.26,size:1.3,bole:.93,from:.3,droop:.45,roots:5,rootLen:2.2,tile:3.6,sub:4,bare:.45,leanK:.14,taper:1.05,tint:1.05});
 broad('birch_mid',59,{h:32,r:.6,lod:1,bark:'birch',thin:.5,sprays:YEL,count:340,limbs:12,len:.23,up:.95,gnarl:.2,size:1.35,bole:.93,from:.34,droop:.35,roots:5,tile:3.6,sub:3,bare:.3,taper:1.05,tint:1.05});
 broad('pale_real',79,{h:46,r:1.5,bark:'birch',sprays:['birch_yel'],count:8,limbs:11,len:.27,up:.7,gnarl:.36,bole:.9,from:.34,roots:8,rootLen:3,tile:7,sub:5,bare:.9,tint:1.05,thin:.75}); // bone-white and bare
 broad('pale_mid',79,{h:46,r:1.5,lod:1,bark:'birch',sprays:['birch_yel'],count:8,limbs:11,len:.27,up:.7,gnarl:.36,bole:.9,from:.34,roots:8,rootLen:3,tile:7,sub:5,bare:.9,tint:1.05,thin:.75}); // the same past thirty studs (nights, 31 Dec: 52 of the near one were a fifth of all the glade draws)
 broad('thorn_real',83,{h:14,r:.75,sprays:['oak_green2','oak_green','birch_green'],count:620,limbs:7,len:.62,up:.3,gnarl:.75,size:1.15,from:.32,leanK:.34,roots:7,rootLen:3,tile:3.5,sub:5,bare:.2,taper:.6}); // bent by the wind off the sea
 // conifers: a scanned trunk with its own mossy foot, boughs in loose whorls that sweep down and lift at the tips, flat sprays of needles; bare dead sticks below
 const fir=(name,seed,{h,lod=0,w=8.4,from=.13,dens=1,s0=2.5})=>{const R=rng(seed),m=start(name,h),Tr=new Bag(R,'pinetrunk'),W=new Bag(R,'pine'),L=[new Bag(R,'sprays'),new Bag(R,'sprays')];
  const tw=h/15.2*[1,1,1][lod];if(lod<2)Tr.scan(lod?'pine_trunk_mid':'pine_trunk',{at:V(0,-.55,0),yaw:R()*6,s:[tw*1.25,h/15.1,tw*1.25],c:(p,n)=>lerp(.5,1,ss(0,2,p.y))*lerp(1,.6,ss(h*.2,h*.7,p.y))});else W.limb([V(0,-1,0),V(0,h*.5,0),V(0,h*.97,0)],t=>lerp(.8,.05,t),2,5,{});
  const step=[.62,1.25,2.6][lod];let ix=0,a=R()*6;for(let y=h*from;y<h*.985;y+=step*lerp(1.15,.55,y/h)*R.r(.8,1.2)){const t=(y/h-from)/(1-from),n=[lerp(4,3,t),lerp(4,3,t),4][lod];for(let i=0;i<n;i++){a+=2.4+R.r(-.4,.4);if(!lod&&t<.35&&R()<.18)continue;
    const l=w*(1-t)**.95*lerp(.72,1,ss(0,.18,t))*R.r(.66,1.14)+.18,D=V(cos(a),0,sin(a)),A=V(-sin(a),0,cos(a)),sag=lerp(.42,-.25,t),pts=[];for(let j=0;j<=4;j++){const q=j/4;pts.push(V(0,y,0).addScaledVector(D,l*q).add(V(0,-l*sag*(q-.35*q*q*q*1.6),0)).addScaledVector(A,l*.06*sin(q*3+i)))}
    const c2=lod?new T.CatmullRomCurve3(pts):W.limb(pts,q=>lerp(.045+l*.013,.012,q),3,3,{tile:2.5,c:.55});
    const s=s0*[1,2.35,3.5][lod]*lerp(1,.42,t),ns=max(2,Math.round(l/(s*.36)*dens));for(let j=0;j<ns;j++){const q=lerp(.2,1,(j+.7)/ns),p=c2.getPoint(q),tt=c2.getTangent(q),sd=j==ns-1?0:(j%2?1:-1),d=tt.clone().addScaledVector(A,sd*R.r(.5,.95)).add(V(0,-.1-.45*R(),0)).normalize();const upn=UP.clone().addScaledVector(A,R.r(-.85,.85)).addScaledVector(D,R.r(0,.7)),dn=(ix%3==2);
     L[(ix++>>3)%2].spray(R.pick(['fir_a','fir_a','fir_b','fir_c']),p,d,dn?upn.clone().negate():upn,s*R.r(.8,1.2)*(sd?1:.85),{n:V(D.x*.7,.65,D.z*.7),c:lerp(.34,1.05,q**1.3)*lerp(.72,1.05,t)*(dn?.6:1)*R.r(.85,1.1),cup:.3,pts:[10,8,7][lod]})}}}
  if(!lod)for(let i=0;i<16;i++){const y=R.r(h*.05,h*(from+.05)),b=R()*6.28,l=R.r(.7,2.4);W.limb([V(cos(b)*.3,y,sin(b)*.3),V(cos(b)*l*.6,y-l*.08,sin(b)*l*.6),V(cos(b+.2)*l,y-l*.3,sin(b+.2)*l)],q=>.05*(1-.8*q),3,4,{tile:2,c:.7})}
  if(Tr.tris)m.piece('trunk','Root',Tr.geo(),{mat:'Wood',slot:'bark',shape:'Cylinder'});if(W.tris)m.piece('boughs','Root',W.geo(),{mat:'Wood',slot:'bark',shadow:false});for(const[i,b]of L.entries())m.piece(i?'leaves2':'leaves','Root',b.geo(),{mat:'LeafyGrass',slot:i?'leaf2':'leaf',shape:'Cylinder',shadow:lod<2})};
 fir('pine_real_a',61,{h:46});fir('pine_real_b',67,{h:38,w:7.2,from:.2});fir('pine_mid',71,{h:44,lod:1,from:.08,dens:1.3});fir('pine_far',73,{h:42,lod:2,from:.06,w:8.8,dens:1.15});
 return out}
