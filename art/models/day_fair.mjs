// A FAIR DAY (owner: day): what is strung over the pitch when half the road is coming. client/DayFair hangs them on ropes. Origins: pennant = the middle of its hem on the rope, hanging to -Y, 0.62 wide;
// paper lantern = the hook on the rope; pole = its foot, 9.4 high, front = any. No pictures: folds, ribs and grain are vertex shade.
import {T,surf,put,ball,limb,shade,merge,sin,cos,PI,abs,min,max,sqrt,exp,ss,lerp,rng,strands} from '../lib/kit.mjs';
const tri=(n,f,col)=>{const P=[],N=[],C=[];const add=(a,b,c,ca,cb,cc,flip)=>{const A=flip?[a,c,b]:[a,b,c],K=flip?[ca,cc,cb]:[ca,cb,cc];const u=new T.Vector3(...A[1]).sub(new T.Vector3(...A[0])),v=new T.Vector3(...A[2]).sub(new T.Vector3(...A[0])),q=u.cross(v).normalize();for(let i=0;i<3;i++){P.push(...A[i]);N.push(q.x,q.y,q.z);C.push(K[i],K[i],K[i])}};
 for(let i=0;i<n;i++)for(let j=0;j<n;j++){const p=(a,b)=>f(a/n,b/n),c=(a,b)=>col(a/n,b/n);for(const s of[1,-1]){const o=q=>[q[0],q[1],q[2]+s*.004];const a=o(p(i,j)),b=o(p(i+1,j)),d=o(p(i+1,j+1)),e=o(p(i,j+1)),k=s<0?.86:1;add(a,b,d,c(i,j)*k,c(i+1,j)*k,c(i+1,j+1)*k,s>0);add(a,d,e,c(i,j)*k,c(i+1,j+1)*k,c(i,j+1)*k,s>0)}}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('normal',new T.Float32BufferAttribute(N,3));g.setAttribute('color',new T.Float32BufferAttribute(C,3));return g};
export default k=>{const out=[];const o={ao:false,shadow:false};
 {const m=k.model('day_pennant',{height:.9,pack:'day'}).bone('Root',null,[0,0,0]);
  const f=(u,v)=>{const w=.31*(1-v**1.15)+.012*sin(v*9)*v,x=(u*2-1)*w;return[x+.03*v*sin(v*3),-.84*v-.012*sin(u*PI)*(1-v),.05*sin(u*5.2+v*3.4)*v+.035*sin(v*6.5+1)*v]};
  const c=(u,v)=>{const hem=v<.09?.72+.2*sin(u*60)**2:1,fold=.84+.22*sin(u*5.2+v*3.4+1.1),dirt=1-.28*ss(.55,1,v),weave=.965+.035*sin(u*190)*sin(v*230),edge=1-.18*ss(.86,1,abs(u*2-1));return min(1,hem*fold*dirt*weave*edge)};
  m.piece('cloth','Root',tri(18,f,c),{...o,mat:'Fabric',color:'#ffffff',shadow:false});out.push(m)}
 {const m=k.model('day_paperlantern',{height:.95,pack:'day'}).bone('Root',null,[0,0,0]);const R=rng(5);
  const prof=v=>.30*sqrt(max(0,sin(PI*(.10+.80*v))))*(1-.045*abs(sin(v*PI*11))**.6)+.0;const y=v=>-.16-.62*v;
  // the paper in five belts: brightest where the candle stands, brown under the lid; and the wire hoops that hold it, which are what makes it a lantern and not a lamp
  const at=(u,v)=>{const a=-u*2*PI,r=prof(v)*(1+.012*sin(a*7+v*9)+.008*sin(a*17));return[cos(a)*r,y(v),sin(a)*r]};
  [[0,.16,'#59290f'],[.16,.36,'#8a4518'],[.36,.56,'#b3662a'],[.56,.80,'#cf8a42'],[.80,1,'#9a5220']].forEach(([p,q,c],i)=>m.piece('paper_'+'abcde'[i],'Root',shade(merge(surf((u,v)=>at(u,p+(q-p)*v),28,5,true),surf((u,v)=>{const w=at(1-u,p+(q-p)*v);return[w[0]*.985,w[1],w[2]*.985]},28,5,true)),(x,yy,z)=>{const v=(-yy-.16)/.62,a=Math.atan2(z,x);return min(1,(.72+.28*ss(0,.35,abs(sin(v*PI*11))))*(.93+.07*sin(a*9+v*20)))}),{...o,mat:'Neon',color:c}));
  const hoops=[];for(let i=1;i<11;i++){const v=i/11,pts=[];for(let k=0;k<=24;k++){const p=at(k/24,v),l=Math.hypot(p[0],p[2]);pts.push([p[0]*(1+.004/l),p[1],p[2]*(1+.004/l)])}hoops.push({pts,r:.0065,c:.8})}
  m.piece('hoops','Root',strands(hoops,24,3),{...o,mat:'Wood',color:'#3c2415'});
  m.piece('wood','Root',merge(put(limb([[0,-.135,0],[0,-.17,0]],()=>.125,18,2),0,0,0),put(limb([[0,-.775,0],[0,-.80,0]],()=>.115,18,2),0,0,0)),{...o,mat:'Wood',color:'#4a3626'});
  const tas=[];for(let i=0;i<26;i++){const a=R()*2*PI,r=.018*R();tas.push({pts:[[cos(a)*r,-.86,sin(a)*r],[cos(a)*r*2.2,-.95,sin(a)*r*2.2],[cos(a)*r*2.6,-1.05-.03*R(),sin(a)*r*2.6]],r:.005,c:R.r(.7,1)})}
  m.piece('string','Root',merge(limb([[0,.02,0],[0,-.14,0]],()=>.008,6,3),limb([[0,-.79,0],[0,-.86,0]],()=>.008,6,2),ball(.022,.026,.022,8,6).translate(0,-.85,0),strands(tas,2,3)),{...o,mat:'Fabric',color:'#8c3a30'});out.push(m)}
 {const m=k.model('day_fairpole',{height:9.4,pack:'day'}).bone('Root',null,[0,0,0]);const R=rng(8);
  const bend=t=>[.10*sin(t*2.6)+.03*sin(t*9),-.5+9.7*t,.07*sin(t*3.4+1)];const pts=[];for(let i=0;i<=16;i++)pts.push(bend(i/16));
  const pole=limb(pts,t=>.135-.05*t+.012*sin(t*37)+.008*sin(t*71+2),14,64);
  m.piece('pole','Root',shade(pole,(x,y,z)=>.74+.2*sin(y*3.1+x*20)*sin(y*1.7)+.12*(Math.sin(y*13.7+z*31)>.86?-1.6:0)),{mat:'Wood',color:'#a08d74',shadow:true});
  const knobs=[];for(let i=0;i<7;i++){const t=.12+.12*i+.03*R(),p=bend(t),a=R()*2*PI;knobs.push(put(ball(.05,.035,.05,8,6),p[0]+cos(a)*.11,p[1],p[2]+sin(a)*.11))}
  m.piece('knots','Root',merge(...knobs,put(ball(.11,.15,.11,14,10),...bend(1)),put(limb([[0,0,0],[0,.10,0]],()=>.125,14,2),bend(.975)[0],bend(.975)[1],bend(.975)[2])),{mat:'Wood',color:'#6d5a45'});
  const rib=[];for(const[h,s]of[[0,1],[PI,1.0]]){const n=70;const w=.085;const P=[];const f=(u,v)=>{const t=.30+.62*u,p=bend(t),a=h+u*2*PI*3.6,r=.148-.05*t;return[p[0]+cos(a)*r,p[1]+(v-.5)*w*2,p[2]+sin(a)*r]};rib.push(surf((u,v)=>f(u,v),n*2,2))}
  m.piece('ribbon_a','Root',rib[0],{...o,mat:'Fabric',color:'#8a2f2c'});m.piece('ribbon_b','Root',rib[1],{...o,mat:'Fabric',color:'#c9b283'});
  const tails=[];for(let i=0;i<5;i++){const a=i/5*2*PI+.4,l=1.1+.5*R();const p=bend(.985);tails.push(tri(8,(u,v)=>[p[0]+cos(a)*(.12+.16*v)+(u-.5)*.09*-sin(a)+.05*sin(v*5+i)*v,p[1]-l*v,p[2]+sin(a)*(.12+.16*v)+(u-.5)*.09*cos(a)+.05*sin(v*4+i*2)*v],(u,v)=>.75+.25*sin(v*5+i+u)))}
  m.piece('tails','Root',merge(...tails),{...o,mat:'Fabric',color:'#a8442f'});out.push(m)}
 return out};
