// THE GREAT OAK OF THE FIRST NIGHT JOB (owner: night). Local space and cutting lines = src/shared/OakCut.luau: change both or neither.
// night_oak: stump (bark, roots, torn top) · heart · 48 blocks of bark b_<sector>_<row> · 144 blocks of wood c_<sector>_<ring>_<row> · Top (falls): trunk, limbs, leaves, the hollow; burst = the
//   lower trunk split open from end to end, shown lying down (its gash faces +X; the map turns it) · splinters (stump, after the fall).
// bark = the photographed oak bark (skin 'oak'), leaves = photographed leaves (skin 'leaves'), rocks = scans (skin 'boulder', 'stone'): the bar of talk/07_THE_BAR.md. Fresh wood = the photographed Wood.
// night_rock_a..d: scanned boulders with their own rubble at the foot. night_billet: one split length of oak, lies along X, 4.2 long. night_billet_heart: the same from the middle of the tree, with the light still in it.
import {noise,bark} from './_nature.mjs';
import {Bag,scan} from './_wild.mjs';
import fs from 'fs';import path from 'path';
const CELL=JSON.parse(fs.readFileSync(path.resolve(import.meta.dirname,'../scans/leafsheet.json')));
export default k=>{const{T,V,rng,limb,merge,put,shade,lerp,ss,sin,cos,PI,exp,abs,min,max,surf,cl}=k;const TAU=2*PI;const out=[];
 const outer=(a,y)=>{const l=.5+.5*sin(a*5+.6+sin(a)),f=6-.05*y+4.4*exp(-max(y,0)/3)*(.4+.6*l*l);return f*(1+.045*sin(a*9+y*.35)+.03*sin(a*17-y*.5)+.025*sin(a*5+y*.9))};
 // bark: deep upright furrows that wander and join, plates between them. Only ever cut INWARD from outer(), so the sums stay true
 const furrow=(a,y)=>{const w=.55*noise(cos(a)*3,y*.35,sin(a)*3)+.25*noise(cos(a)*7,y*.9,sin(a)*7,3);const f=abs(sin(a*12+w*2.02))**.55,g=abs(sin(a*29+w*4.7+1.3+y*.12))**.7;const c=.5+.5*noise(cos(a)*5,y*1.1,sin(a)*5,8);return{d:.85*(1-f)+.26*(1-g)+.2*c,s:lerp(.42,1,f)*lerp(.78,1,g)*lerp(.85,1,c)}};
 const wear=(g,skin,f)=>{g=g.index?g.toNonIndexed():g;const p=g.attributes.position,u=new Float32Array(p.count*2);for(let i=0;i<p.count;i+=3){const q=[0,1,2].map(j=>f(p.getX(i+j),p.getY(i+j),p.getZ(i+j),g,i+j));for(let j=1;j<3;j++){while(q[j][0]-q[0][0]>1.5)q[j][0]-=q[j][2]||0;while(q[0][0]-q[j][0]>1.5)q[j][0]+=q[j][2]||0}for(let j=0;j<3;j++){u[(i+j)*2]=q[j][0];u[(i+j)*2+1]=q[j][1]}}g.setAttribute('uv',new T.Float32BufferAttribute(u,2));g.userData={skin};return g};
 const tag=(g,skin)=>{g.userData={skin};return g};
 const TURN=7,TILE=5.6;/* the bark's picture goes seven times round the trunk */
 const round=(x,y,z)=>[Math.atan2(z,x)/TAU*TURN,-y/TILE,TURN];
 const RB=[4.7,3.3,2],YB=[4.2,5.6,7,8.4],S=16;
 const hides=(y0,y1,nu,nv,a0=0,a1=TAU,rad=outer)=>{const g=surf((u,v)=>{const y=lerp(y0,y1,v),a=lerp(a1,a0,u),r=rad(a,y)-furrow(a,y).d*(rad(a,y)/6.5);return[cos(a)*r,y,sin(a)*r]},nu,nv,a1-a0>6.2);return wear(shade(g,(x,y,z)=>furrow(Math.atan2(z,x),y).s),'oak',round)};
 const m=k.model('night_oak',{height:66,pack:'nature'});m.bone('Root',null,[0,0,0]);m.bone('Top','Root',[0,8.4,0]);const R=rng(777);
 const BARK={color:'#ffffff',slot:'bark',mat:'Wood',shape:'Cylinder',ao:false},WOOD={color:'#c08a52',slot:'wood',mat:'Wood',ao:false};
 // torn end grain: rings, cracks from the middle, darker to the bark
 const end=(rad,y,up,rough,n=64)=>{const g=surf((u,v)=>{const a=u*TAU*(up?-1:1),r=rad(a)*v;return[cos(a)*r,y+(up?1:-1)*rough*(.5+.5*noise(cos(a)*r*1.3,sin(a)*r*1.3,y))*ss(0,.15,v)*ss(1,.9,v),sin(a)*r]},n,12,true);return shade(g,(x,yy,z)=>{const r=Math.hypot(x,z),a=Math.atan2(z,x);return lerp(.68,1,.5+.5*sin(r*9+noise(x,z,1)*2))*lerp(1,.7,ss(3.5,6,r))*(abs(sin(a*3.5+noise(r,a,2)))<.05?.5:1)})};
 const lw=(g,a,b)=>{const u=g.attributes.uv;for(let i=0;i<u.count;i++)u.setXY(i,u.getX(i)*a,u.getY(i)*b);g=g.toNonIndexed();return tag(g,'oak')};
 // stump and roots that grip the hill
 m.piece('stump','Root',hides(-1.6,4.2,176,14),{...BARK});
 const rt=[];for(let i=0;i<13;i++){const a=i/13*TAU+R.r(-.16,.16),l=R.r(7,14),b=a+R.r(-.6,.6),r0=R.r(.75,1.35),p=(q,d,y)=>[cos(q)*d,y,sin(q)*d];const f=(t,q)=>bark(i,.16,5)(t,q)*(1.06-.2*(1-abs(sin(q*5+1.4*noise(t*5,q,i)+i))**.6)*(1-t*.6));rt.push(lw(limb([p(a,4.4,2.7),p(a,7.6,1.15),p(lerp(a,b,.4),7.6+l*.35,.45),p(lerp(a,b,.75),7.6+l*.7,.02),p(b,7.6+l,-1.5)],t=>r0*lerp(1.1,.16,t),18,24,f),2,(7.6+l)/TILE));
  if(i%2){const c=lerp(a,b,.4),s=R.pick([-1,1]);rt.push(lw(limb([p(c,7.6+l*.3,.7),p(c+s*.22,7.6+l*.55,.45),p(c+s*.45,7.6+l*.85,-.9)],t=>r0*.5*lerp(1,.2,t),9,10,bark(i,.12,3)),1,.8))}}
 m.piece('roots','Root',tag(shade(tag(merge(rt),'oak'),(x,y,z,nx,ny)=>lerp(.35,1,ss(-.5,1.6,y))*lerp(.62,1,ss(-.7,.5,ny))),'oak'),{...BARK});
 m.piece('stump_end','Root',end(a=>outer(a,4.2)-.5,4.18,true,.3),{...WOOD,color:'#b98650'});
 m.piece('heart','Root',shade(surf((u,v)=>{const a=-u*TAU,y=lerp(4.1,8.5,v),r=2.02+.12*noise(cos(a)*4,y*.4,sin(a)*4);return[cos(a)*r,y,sin(a)*r]},40,8,true),(x,y,z)=>lerp(.7,1,.5+.5*sin(Math.atan2(z,x)*21+noise(x,y*.3,z)*3))),{color:'#a65a26',slot:'heart',mat:'Wood',ao:false});
 // the blocks
 const block=(s,r0,r1,y0,y1,seed)=>{const am=(s+.5)/S*TAU,half=PI/S;
  // torn, not sawn: the ends are broken fibre, the sides follow the grain, the faces are ridged. u v t = -1..1 across, up, out
  const P=(u,v,t)=>{const a=am+u*half,o=r1(a,(y0+y1)/2),q=lerp(r0,o,(t+1)/2);const w=u*half*q;const fib=noise(w*7+seed*3,q*6,v>0?1:9),fib2=noise(w*2.3+seed,q*2.1,v>0?3:12);
   const y=lerp(y0,y1,(v+1)/2)+v*abs(v)**3*(.34*fib+.3*fib2),side=u*abs(u)**2*(.2*noise(y*.9+seed,q*1.6,u>0?2:7)+.05*noise(y*2,q*7,seed)),out=t*abs(t)**2*(.26*noise(w*1.7+seed,y*.7,t>0?4:8)+.13*abs(noise(w*6.5,y*.5,seed+t*3)));
   const A=a+side/q,r=q+out;return[cos(A)*r,y,sin(A)*r]};
  const N=6,f=fn=>surf((i,j)=>P(...fn(lerp(-1,1,i),lerp(-1,1,j))),N,N);
  const g=[f((i,j)=>[-i,j,1]),f((i,j)=>[i,j,-1]),f((i,j)=>[-1,j,-i]),f((i,j)=>[1,j,i]),f((i,j)=>[-i,1,-j]),f((i,j)=>[-i,-1,j])];
  return shade(merge(g),(x,y,z,nx,ny)=>{const r=Math.hypot(x,z),a=Math.atan2(z,x);return lerp(.55,1,.5+.5*sin(a*r*9+noise(x*2,y*.35,z*2,1)*4))*lerp(.7,1,.5+.5*noise(x*3,y*.3,z*3,4))*lerp(.8,1,ss(2,5,r))*lerp(1,.78,abs(ny))})};
 for(let s=0;s<S;s++)for(let h=0;h<3;h++){m.piece(`b_${s+1}_${h+1}`,'Root',hides(YB[h]-.02,YB[h+1]+.02,12,5,s/S*TAU-.004,(s+1)/S*TAU+.004),{...BARK});
  for(let q=0;q<3;q++)m.piece(`c_${s+1}_${q+1}_${h+1}`,'Root',block(s,RB[q],q?()=>RB[q-1]:(a,y)=>outer(a,y)-.95,YB[h],YB[h+1],s*7+q*3+h),{...WOOD,color:['#c9955c','#c08a52','#b0713c'][q]})}
 // what is left standing when it goes: long torn splinters about the heart
 const sp=[];for(let i=0;i<70;i++){const a=R()*TAU,r=R.r(.3,4.6),h=R.r(.7,3.4)*lerp(1.25,.5,r/5),w=R.r(.14,.42);const g=new T.ConeGeometry(w,h,5,1).translate(0,h/2,0);sp.push(put(g,cos(a)*r,4.05,sin(a)*r,R.r(-.16,.16),R()*3,R.r(-.16,.16),[1,1,R.r(.35,.8)]))}
 m.piece('splinters','Root',shade(merge(sp),(x,y)=>lerp(.6,1,ss(4,6.4,y))),{...WOOD,color:'#c9955c'});
 // the part that falls
 const sway=y=>[.55*sin((y-8.4)*.07)*ss(26,36,y),.5*sin((y-8.4)*.05)*ss(26,36,y)],H=50,SPLIT=30;
 const up=(a,y)=>outer(a,y)*lerp(1,.13,ss(23,H,y)**1.1)+1.3*exp(-((y-24)**2)/40);
 m.piece('trunk','Top',hides(8.38,SPLIT,132,30,0,TAU,up),{...BARK});
 {const g=surf((u,v)=>{const y=lerp(SPLIT-.05,H,v),a=(1-u)*TAU,r=up(a,y)-furrow(a,y).d*up(a,y)/6.5,[x,z]=sway(y);return[x+cos(a)*r,y,z+sin(a)*r]},56,18,true);m.piece('trunk_high','Top',wear(shade(g,(x,y,z)=>furrow(Math.atan2(z-sway(y)[1],x-sway(y)[0]),y).s),'oak',round),{...BARK})}
 m.piece('top_end','Top',end(a=>outer(a,8.4)-.5,8.42,false,.6),{...WOOD,color:'#b98650'});
 // burst: a trough of bark, its two lips curling, torn heartwood inside
 {const gap=y=>lerp(.95,.18,ss(12,SPLIT,y))+.12*noise(y*.8,1,1)+.05*noise(y*3,4,1);const shell=surf((u,v)=>{const y=lerp(8.38,SPLIT,v),g=gap(y),a=lerp(TAU-g,g,u),r=up(a,y)-furrow(a,y).d*up(a,y)/6.5,lip=1+.1*ss(.12,0,min(u,1-u));return[cos(a)*r*lip,y,sin(a)*r*lip]},122,32);
  const inn=surf((u,v)=>{const y=lerp(8.38,SPLIT,v),g=gap(y),a=lerp(g,TAU-g,u),e=min(u,1-u),r=lerp(up(a,y)*lerp(.32,.5,ss(12,28,y)),up(a,y)*.99,ss(.1,0,e)**.7)+.3*noise(cos(a)*3,y*.4,sin(a)*3)+.16*noise(a*9,y*.6,2);return[cos(a)*r,y,sin(a)*r]},70,40);
  m.piece('burst','Top',wear(shade(shell,(x,y,z)=>furrow(Math.atan2(z,x),y).s),'oak',round),{...BARK});m.piece('burst_wood','Top',shade(inn,(x,y,z)=>{const r=Math.hypot(x,z);return lerp(.5,1,ss(1.5,5,r))*lerp(.7,1,.5+.5*sin(Math.atan2(z,x)*40+noise(x,y*.3,z)*5))}),{...WOOD});
  const q=[];for(let i=0;i<60;i++){const y=R.r(8,28),s=R.pick([-1,1]),a=s*(gap(y)+R.r(-.1,.12)),r=up(a,y)*R.r(.82,1.02),h=R.r(1,3.4);q.push(put(new T.ConeGeometry(R.r(.1,.3),h,5).translate(0,h/2,0),cos(a)*r,y,sin(a)*r,R.r(-.5,.5),R()*3,-PI/2*R.r(.25,.75),[1,1,.5]))}m.piece('burst_splinters','Top',merge(q),{...WOOD,color:'#cf9c62'})}
 // limbs: long level arms low down, climbing above
 const bits=[],tips=[];const arm=(p,d,l,r,depth,u)=>{const e=[p];let q=p.clone(),dd=d.clone().normalize();const n=depth?3:5;for(let i=0;i<n;i++){dd.add(V(R.r(-.36,.36),u*(i<n/2?.4:1.1)+R.r(-.24,.2),R.r(-.36,.36))).normalize();q=q.clone().addScaledVector(dd,l/n);e.push(q)}bits.push(lw(limb(e,t=>r*lerp(1.3,.15,t**.7),depth==0?16:depth==1?7:3,depth==0?14:depth==1?6:3,bark(R()*9,depth?.1:.15,depth?3:5)),depth==0?2:1,l/TILE));
  const cv=new T.CatmullRomCurve3(e),m2=depth==0?6:depth==1?3:0;for(let i=0;i<m2;i++){const t=lerp(.32,.96,(i+R()*.7)/m2),pp=cv.getPoint(t),tt=cv.getTangent(t),s=(i%2?1:-1),sd=V(-tt.z,0,tt.x).multiplyScalar(s*R.r(.5,1.1));arm(pp,tt.add(sd).add(V(0,R.r(-.1,.6),0)),l*lerp(.58,.36,t)*R.r(.9,1.15),r*lerp(1.1,.25,t)*.6,depth+1,.12)}tips.push({p:q,depth,l})};
 for(const[y,a,u,l,r]of[[17,.35,.2,25,1.7],[19.5,2.5,.16,27,1.9],[22,4.4,.26,24,1.7],[25,1.4,.32,24,1.55],[28,5.5,.45,22,1.45],[31,3.4,.7,21,1.3],[35,.8,.9,20,1.15],[39,4.9,1.1,18,1],[42,2.2,1.9,20,1.1]]){const[x,z]=sway(y);arm(V(x+cos(a)*3,y,z+sin(a)*3),V(cos(a),u,sin(a)),l,r,0,.1)}
 m.piece('limbs','Top',tag(shade(tag(merge(bits),'oak'),(x,y,z,nx,ny)=>lerp(.5,1,ss(-.7,.6,ny))),'oak'),{...BARK});
 // the owl's hollow, facing the way you come (+Z), and its swollen lip
 {const a=1.72,r=outer(a,14.5)-.2;const lip=put(new T.TorusGeometry(1.25,.5,8,22),cos(a)*r,14.5,sin(a)*r,0,PI/2-a,0,[.85,1.35,1]);m.piece('hollow_lip','Top',wear(shade(lip,(x,y,z,nx,ny)=>lerp(.5,1,ss(-1,.6,ny))),'oak',(x,y,z)=>[x/3,y/3,0]),{...BARK});m.piece('hollow','Top',put(new T.CircleGeometry(1.2,20),cos(a)*(r+.12),14.5,sin(a)*(r+.12),0,PI/2-a,0,[.85,1.35,1]),{color:'#0d0a08',mat:'SmoothPlastic',ao:false,shadow:false})}
 const c=tips.filter(t=>t.depth>=1).map(t=>({p:[t.p.x,t.p.y+.5,t.p.z],r:[R.r(3.6,5.6),R.r(2.2,3.2),R.r(3.6,5.6)]}));for(let i=c.length-1;i>0;i--){const j=Math.floor(R()*(i+1));[c[i],c[j]]=[c[j],c[i]]}
 const use=[];for(const q of c)if(use.every(u=>Math.hypot(u.p[0]-q.p[0],(u.p[1]-q.p[1])*1.4,u.p[2]-q.p[2])>4.6))use.push(q);console.log('  night oak clusters',use.length);
 const FALL=['tan','russet','brown','rust','ochre','russet','brown','tan'];const ys=use.map(q=>q.p[1]),lo=min(...ys),hi=max(...ys);
 for(let g=0;g<4;g++){const B=new Bag(R,'leaves'),mine=use.filter((_,i)=>i%4==g),n=Math.floor(4600/mine.length);for(const q of mine)for(let i=0;i<n;i++){const u=1-2*(i+.5)/n,t=i*2.39996+R()*.8,w=Math.sqrt(max(0,1-u*u)),N=V(w*cos(t),u,w*sin(t)),rr=R.r(.35,1.05),p=V(q.p[0]+N.x*q.r[0]*rr,q.p[1]+N.y*q.r[1]*rr,q.p[2]+N.z*q.r[2]*rr);
  const d=V(R.r(-1,1),R.r(-1.1,.5),R.r(-1,1)).addScaledVector(N,.5).normalize(),sd=V(0,0,0).crossVectors(d,V(R.r(-1,1),1,R.r(-1,1))).normalize(),l=R.r(.85,1.5),h=l*R.r(.3,.42);const up2=V(0,0,0).crossVectors(sd,d).normalize();if(up2.y<0)up2.negate();const nn=N.clone().multiplyScalar(.8).addScaledVector(up2,.5).add(V(0,.25,0)).normalize();
  const[cx,cy,cw,ch]=CELL[R.pick(FALL)].map(v=>v/1024),k=lerp(.34,1,.45*ss(-.8,.9,N.y)+.3*ss(lo,hi,p.y)+.25*rr)*R.r(.8,1.1);const a=[p,nn,cx+cw*.5,cy+ch*.95,k*.7],b=[p.clone().addScaledVector(d,l*.48).addScaledVector(sd,h).addScaledVector(up2,l*.12),nn,cx+cw*.95,cy+ch*.45,k],c=[p.clone().addScaledVector(d,l).addScaledVector(up2,-l*.06),nn,cx+cw*.5,cy+ch*.05,k],e=[p.clone().addScaledVector(d,l*.48).addScaledVector(sd,-h).addScaledVector(up2,l*.12),nn,cx+cw*.05,cy+ch*.45,k];
  const dk=o=>[o[0],o[1],o[2],o[3],o[4]*.7];B.tri(a,b,c);B.tri(a,c,e);B.tri(dk(a),dk(c),dk(b));B.tri(dk(a),dk(e),dk(c))}m.piece('leaves'+(g+1),'Top',B.geo(),{color:'#d8b48c',slot:'leaf',mat:'LeafyGrass',ao:false})}
 out.push(m);
 // ── rock: scanned boulders, sunk, with rubble and leaves gathered at the foot of them
 for(const[i,q]of[['a',[['boulder_a',0,0,7.5,0],['boulder_d',4.2,2.2,4,2]]],['b',[['boulder_b',0,0,8.5,1],['boulder_e',-4.4,1.8,3.6,.4]]],['c',[['boulder_c',0,0,6.4,2.2],['boulder_f',3.4,-2.6,4.4,1]]],['d',[['boulder_f',0,0,3.4,.6]]]]){const Q=rng(900+i.charCodeAt(0)),r=k.model('night_rock_'+i,{height:4,pack:'nature'});r.bone('Root',null,[0,0,0]);const B=new Bag(Q,'boulder'),S=new Bag(Q,'stone'),L=new Bag(Q,'leaves');
  for(const[n,x,z,sz,yaw]of q){const h=scan(n).size[1]*sz;B.scan(n,{at:V(x,-h*.24,z),yaw,s:sz,c:(p,nn)=>lerp(.38,1,ss(-.15,h*.3,p.y))*lerp(.72,1,ss(-.6,.4,nn.y))});for(let j=0;j<11;j++){const a=Q()*TAU,d=sz*Q.r(.44,.62),t=Q.r(.25,1);S.scan((t>.8?'stone_':'pebble_')+Q.pick([...'abcdefg']),{at:V(x+cos(a)*d,-.16*t,z+sin(a)*d*.85),yaw:Q()*TAU,s:t,c:p=>lerp(.4,.95,ss(-.05,.3,p.y))})}
   for(let j=0;j<46;j++){const a=Q()*TAU,d=sz*Q.r(.42,.6);L.leaf(Q.pick(FALL),V(x+cos(a)*d,.05+Q()*.08,z+sin(a)*d*.85),Q()*TAU,V(Q.r(-.4,.4),1,Q.r(-.4,.4)).normalize(),Q.r(.35,.6),{curl:Q.r(.1,.6),fold:Q.r(.1,.6),lobes:Q()<.4?3:0,st:4,c:Q.r(.6,1)})}}
  r.piece('rock','Root',B.geo(),{mat:'Slate'});r.piece('stones','Root',S.geo(),{mat:'Slate',shadow:false});r.piece('litter','Root',L.geo(),{mat:'LeafyGrass',shadow:false});out.push(r)}
 // the scanned stump and the scanned bank of roots, the size of the old drawn ones
 for(const[n,src,s,h]of[['night_stump','stump',6.4,.1],['night_roots','roots_bank',8,.12]]){const w=k.model(n,{height:2.6,pack:'nature'});w.bone('Root',null,[0,0,0]);const B=new Bag(rng(77),'wood'),H=scan(src).size[1]*s;B.scan(src,{at:V(0,-H*h,0),s,c:(p,nn)=>lerp(.4,1.05,ss(-.1,H*.35,p.y))*lerp(.7,1,ss(-.6,.4,nn.y))});w.piece('wood','Root',B.geo(),{mat:'Wood'});out.push(w)}
 // ── what you carry: a quarter of the trunk's heart, riven along the grain. Bark on its round back
 const riven=(name,heart)=>{const b=k.model(name,{height:1.5,pack:'nature'});b.bone('Root',null,[0,0,0]);const L=4.2,Q=rng(heart?31:30);
  const prof=(u,x)=>{/* a wedge of the round: point down-left, back up */const t=u*3;let p;if(t<1)p=[lerp(-.74,.74,t),-.45];else if(t<2)p=[lerp(.74,.14,t-1),lerp(-.45,.8,t-1)];else p=[lerp(.14,-.74,t-2),lerp(.8,-.45,t-2)];const n=.09*noise(p[0]*2,x*.5,p[1]*2,1)+.05*noise(p[0]*6,x*.7,p[1]*6,2);return[p[0]*(1+n),p[1]*(1+n)+.05*sin(x*.8)]};
  const body=surf((u,v)=>{const x=lerp(-L/2,L/2,v),e=ss(0,.03,min(v,1-v)),[z,y]=prof(1-u,x);return[x+.12*noise(z*3,y*3,v>.5?1:2)*(1-e),y*lerp(.93,1,e)+.5,z*lerp(.93,1,e)]},36,26,true);
  const cap=s=>surf((u,v)=>{const x=s*L/2,[z,y]=prof(s>0?1-u:u,x);return[x+s*.1*noise(z*v*4,y*v*4,3),y*v*.93+.5,z*v*.93]},36,5,true);
  const grain=(x,y,z)=>lerp(.62,1,.5+.5*sin((y*13+z*9)+noise(x*.35,y*4,z*4)*5))*lerp(.8,1,.5+.5*noise(x*.6,y*5,z*5,7));
  b.piece('wood','Root',shade(merge(body,cap(1),cap(-1)),grain),{color:heart?'#a65a26':'#c9955c',slot:'wood',mat:'Wood',ao:false});
  const bk=surf((u,v)=>{const x=lerp(-L/2+.05,L/2-.05,v),z=lerp(.78,-.78,u),d=.1*(1-abs(sin(z*9+noise(x*.6,z*2,1)*1.5))**.6);return[x,.5-.5-.12+.14*(z*z)-(-d),z]},22,30),bk2=surf((u,v)=>{const x=lerp(-L/2+.05,L/2-.05,v),z=lerp(-.78,.78,u);return[x,.08+.1*(z*z),z]},8,6);
  if(!heart)b.piece('bark','Root',wear(shade(merge(bk,bk2),(x,y,z)=>lerp(.55,1,abs(sin(z*9+noise(x*.6,z*2,1)*1.5))**.6)),'oak',(x,y,z)=>[z/5,x/5,0]),{color:'#ffffff',mat:'Wood',ao:false});
  else{const g=[];for(let i=0;i<7;i++){const pts=[];const z0=Q.r(-.3,.3);for(let j=0;j<=5;j++){const x=lerp(-L/2+.1,L/2-.1,j/5),f=lerp(.15,.85,i/6);const y=lerp(-.42,.72,f)+.5,z=(i%2?lerp(.72,.18,f):lerp(-.72,.1,f))+(i%2?.02:-.0);void z0;pts.push([x,y+.05*noise(x*2,i,1),z*1.02+(i%2?.02:-.02)+.03*noise(x*3,i,2)])}g.push(limb(pts,t=>.028*(.5+sin(t*PI)),16,4))}b.piece('glow','Root',merge(g),{color:'#ffb04a',mat:'Neon',ao:false,shadow:false})}
  out.push(b)};riven('night_billet',false);riven('night_billet_heart',true);
 return out}
