// The corner of the workshop that the carving bench stands in. Owner: bench. In studs; world/Bench.luau places everything 4x bigger.
// Models: bench_floor (top at y=0), bench_wall (its face looks to -Z at z=0), bench_window (sits in the wall, middle of the sill at the origin), bench_beam (overhead, along X, centred).
import * as L from './bench_lib.mjs';
const {T,V,J,ok,put,merge,surf,limb,rod,ball,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,fbm,n2,tone,TAU,n3,block,timber,board,probe,marks,diet,rivet,grain,fix,DARK,IRON}=L;
const S={pack:'bench'};
export default k=>{const out=[];const R=rng(411);
 {// ---- floor: wide elm boards. A pale trodden patch where the turner stands, gaps full of dust, one short new board
  const m=k.model('bench_floor',{height:.3,...S}).bone('Root',null,[0,0,0]);const f=[[],[]];let x=-10,i=0;
  const tread=(a,b)=>exp(-(((a-.2)/2.3)**2)-(((b+3.7)/1.0)**2));
  while(x<10){i++;const w=R.r(.72,1.12),x0=x,x1=x+w-.035,cutz=i==11?-1.9:R.r(-6,2),v=R.r(.66,1.02),near=abs(x+.5*w)<6.2;for(const[a,b,q]of cutz>-5&&cutz<1?[[-7,cutz-.02,0],[cutz+.02,2.7,1]]:[[-7,2.7,0]]){const fresh=i==11&&q==0,sd=i*3+q;
    f[i%2].push(board({x:[x0,x1],z:[a,b],t:.22,r:.022,nx:near?12:5,nz:max(3,Math.round((b-a)*(near?3.4:1.4))),rows:1,open:true,ax:'z',h:(p,z)=>-.05*tread(p,z)-.018*fbm(p*3+sd,z*1.1,2)+.012*sin(p*3+i),
     s:L.woody({ax:'z',f:4.6,py:(x0+x1)/2+R.r(-.8,.8),pz:-R.r(.4,1.5),sd,v:fresh?1.25:v,k:.55,kn:near?[[R.r(a,b),0,.1]].map(([l,_,r])=>[l,-.02,r]):[],wear:(p,y,z)=>lerp(1,1.35,tread(p,z))*lerp(.42,1,ss(-.12,-.005,y))*lerp(1,.62,ss(1.2,2.6,z))})}))}x+=w}
  f.forEach((g,j)=>m.piece('boards'+j,'Root',ok(merge(g)),{color:['#7a5a40','#6d4f38'][j],mat:'Wood',shape:'Block',ao:false,shadow:false}));
  const at=probe(ok(merge(...f)),'y'),d=marks(at,'y',.005);for(let j=0;j<70;j++)d.line(R.r(-6,6),R.r(-5.4,1),PI/2+R.r(-.05,.05),R.r(.4,1.6),R.r(.003,.009),j,{n:4,jit:.08});for(let j=0;j<26;j++)d.line(R.r(-2.6,2.6),R.r(-4.6,-2.9),R.r(-.9,.9),R.r(.15,.6),.004,j+90,{n:3});
  m.piece('scars','Root',d.geo(),{color:'#1f1610',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  const nl=[];for(let j=0;j<34;j++){const a=R.r(-6,6),b=R.pick([-5.2,-2.3,.7])+R.r(-.03,.03),h=at(a,b);if(h!=null&&h>-.06)nl.push(put(L.flat(ball(.035,.014,.035,5,2)),a,h,b))}
  m.piece('nails','Root',J(nl),{color:'#2b2826',mat:'CorrodedMetal',shape:'Ball',shadow:false});
  m.piece('under','Root',put(L.bx(20,.05,10),0,-.2,-2.1),{color:'#120d0a',mat:'SmoothPlastic',shape:'Block',shadow:false});out.push(diet(m,{e:.026,cw:.065},{scars:false,nails:false,under:false}))}
 {// ---- wall: old lime plaster between crooked posts. It has come away in one place and shows its laths; hand grease along the bench, smoke above the lamp
  const m=k.model('bench_wall',{height:11,...S}).bone('Root',null,[0,0,0]);const W=20,H=11,hx=4.7,hy=6.75;
  const hole=(x,y)=>{const a=Math.atan2(y-hy,x-hx),q=hypot((x-hx)/1.0,(y-hy)/.62);return q/(.72+.5*fbm(cos(a)*1.6+3,sin(a)*1.6+5,3))};// <1 = bare laths
  const win=(x,y)=>abs(x+5.75)<1.02&&abs(y-6.25)<1.33;
  const lump2=(x,y)=>.1*(fbm(x*.55,y*.55,2)-.5)+.05*(fbm(x*2.1+4,y*2.1,3)-.5);
  const NX=104,NY=62,ps=[],ix=[],xs=Array.from({length:NX+1},(_,i)=>lerp(-W/2,W/2,i/NX)),ys=Array.from({length:NY+1},(_,j)=>lerp(0,H,j/NY));
  const snap=(x,y)=>{const q=hole(x,y);if(q>.78&&q<1.16){const c=[hx,hy];let t=1/q;return[c[0]+(x-c[0])*t,c[1]+(y-c[1])*t]}return[x,y]};
  for(const y of ys)for(const x of xs){const[a,b]=snap(x,y);ps.push(a,b,lump2(a,b)-.02*ss(1.25,1,hole(a,b)))}
  for(let j=0;j<NY;j++)for(let i=0;i<NX;i++){const a=j*(NX+1)+i,b=a+1,c=a+NX+1,d=c+1,cx=(ps[a*3]+ps[d*3])/2,cy=(ps[a*3+1]+ps[d*3+1])/2;if(hole(cx,cy)<.96||win(cx,cy))continue;ix.push(a,c,b,b,c,d)}
  let g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(ps,3));g.setIndex(ix);g.computeVertexNormals();if(g.attributes.normal.getZ(20)>0){g=ok(L.flip(g))}else g=ok(g);
  const post=[[-8.4,.5],[-3.55,.56],[2.9,.58],[8.3,.5]];
  const dirt=(x,y)=>lerp(.62,1,ss(0,1.4,abs(y-3.6)))*lerp(1,.5,ss(7.2,10.5,y))*lerp(.7,1,ss(.0,2.2,y))*min(...post.map(([p,w])=>lerp(.6,1,ss(w*.45,w*1.1,abs(x-p)))))*lerp(1,.45,exp(-(((x-2.25)/.8)**2))*ss(6.6,8.6,y));
  m.piece('plaster','Root',tone(g,(x,y,z)=>dirt(x,y)*lerp(.68,1.08,fbm(x*1.3,y*1.3,4))*lerp(1,.8,ss(.02,-.05,-z))*lerp(1.1,1,ss(1,1.1,hole(x,y)))),{color:'#b09a74',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  // the broken edge has thickness, and laths behind it
  const N=44,rim=surf((u,v)=>{const a=u*TAU,q=.72+.5*fbm(cos(a)*1.6+3,sin(a)*1.6+5,3),x=hx+cos(a)*q,y=hy+sin(a)*q*.62;return[x*1,y,lump2(x,y)-.02+v*.16]},N,1,true);
  m.piece('rim','Root',tone(J(L.twoSided(rim)),()=>.62),{color:'#c9b48c',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  const la=[];for(let j=0;j<9;j++){const y=hy-.98+j*.245;if(j==5)la.push(tone(put(block(1.1,.17,.05,[5,1,1],.01),hx-.75,y-.02,.13,0,0,-.13),()=>.6));else la.push(put(timber(2.9,.17,.05,{n:9,m:1,r:.01,sd:j,rough:.03,v:R.r(.5,.9)}),hx,y,.14,0,0,R.r(-.02,.02)))}
  m.piece('laths','Root',J(la),{color:'#8d6b47',mat:'Wood',shape:'Block',shadow:false,ao:false});m.piece('void','Root',put(L.bx(3.2,2.2,.02),hx,hy,.3),{color:'#0d0a08',mat:'SmoothPlastic',shape:'Block',shadow:false});
  const w=L.probe(g,'z'),cr=marks(w,'z',.006);for(const[x,y,a,l]of[[3.9,6.2,-2.5,1.5],[5.6,7.1,.5,1.7],[4.4,7.5,1.9,1.2],[-4.5,7.6,2.2,1.5],[-6.9,7.6,1.2,1.3],[.3,8.3,-.6,1.8],[-1.7,5.4,-1.1,1.1],[6.4,4.4,-1.8,1.3]]){cr.line(x,y,a,l,.014,x*3+7,{n:14,jit:.75});cr.line(x+cos(a)*l*.45,y+sin(a)*l*.45,a+.9,l*.4,.008,x+31,{n:8,jit:.8})}
  // somebody has kept count of something in charcoal
  const ta=marks(w,'z',.007);for(let r=0;r<2;r++)for(let c=0;c<(r?3:5);c++){const x=6.1-c*.34,y=5.0-r*.36;for(let q=0;q<4;q++)ta.line(x-q*.055,y+R.r(-.01,.01),PI/2+R.r(-.1,.1),.22,.008,q+c*5,{n:3,jit:.1});ta.line(x+.04,y+.03,PI-.62,.27,.008,c+70,{n:3,jit:.1})}
  m.piece('cracks','Root',J(cr.geo(),ta.geo()),{color:'#2e241b',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  // trowel sweeps, damp blooms, flaked limewash and splashes of glue and stain behind the bench, where the camera goes close
  {const li=marks(w,'z',.007),dk=marks(w,'z',.008);for(let i=0;i<70;i++){const x=R.r(-3.2,2.6),y=R.r(3.05,4.7);(i%2?li:dk).line(x,y,R.r(-.5,.5)+(i%5?0:PI/2),R.r(.15,.6),R.r(.0015,.004),i,{n:5,jit:.12})}for(let i=0;i<80;i++){const x=R.r(-3.2,2.6),y=R.r(3.02,4.2)**1;(i%3?li:dk).chip(x,y,R.r(.004,.016),i,1.6)}for(let i=0;i<9;i++){const x=R.r(-2.6,2);dk.line(x,R.r(3.6,4.1),-PI/2,R.r(.15,.5),R.r(.006,.012),i+90,{n:5,jit:.05})}
  m.piece('limewash','Root',li.geo(),{color:'#bda780',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});m.piece('stains','Root',dk.geo(),{color:'#8f7852',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false})}
  m.piece('posts','Root',J(post.map(([p,w],i)=>put(timber(11,w,.42,{ax:'y',n:34,m:5,f:4.5,sd:i+4,r:.04,rough:.05,py:.1,pz:-.4,v:R.r(.8,1),k:.42,bow:R.r(-.08,.08)}),p,5.5,-.1)),put(timber(20,.5,.4,{n:52,m:5,f:4.4,sd:9,r:.04,rough:.05,k:.42,py:.2,pz:-.5}),0,9.2,-.06),put(timber(4.6,.44,.36,{n:20,m:4,f:4.6,sd:19,rough:.05,k:.42,v:.9}),-6.0,4.62,-.05)),{color:'#59402c',mat:'Wood',shape:'Block',ao:false});
  out.push(diet(m,{e:.05,cw:.06},{cracks:false,void:false,limewash:false,stains:false,posts:{e:.08,cw:.09}}))}
 {// ---- side wall: the same plaster, seldom looked at; looks to -X from x=0, runs z -9..0
  const m=k.model('bench_wall_side',{height:11,...S}).bone('Root',null,[0,0,0]);const g=fix(ok(surf((u,v)=>[.1*(fbm(u*6,v*6,3)-.5),v*11,-9*u],24,20).toNonIndexed()));let s=0;const n=g.attributes.normal;for(let i=0;i<n.count;i++)s+=n.getX(i);const f=s>0?L.flip(g):g;
  m.piece('plaster','Root',tone(f,(x,y,z)=>lerp(.6,1.02,fbm(z*1.3+9,y*1.3,3))*lerp(1,.5,ss(7,10.5,y))*lerp(.65,1,ss(0,2.4,y))),{color:'#b09a74',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  m.piece('posts','Root',J([-.15,-4.1,-8.2].map((z,i)=>put(timber(11,.4,.5,{ax:'y',n:20,m:3,f:4.5,sd:i+40,rough:.05,k:.42}),-.06,5.5,z)),put(timber(9,.42,.36,{ax:'z',n:16,m:3,f:4.5,sd:44,rough:.05,k:.42}),-.05,4.3,-4.5)),{color:'#59402c',mat:'Wood',shape:'Block',ao:false});out.push(diet(m,{e:.14,cw:.12}))}
 {// ---- window: leaded quarries, two replaced with odd glass, moonlight behind
  const m=k.model('bench_window',{height:2.7,...S}).bone('Root',null,[0,0,0]);const W=.98,H=2.56,fr=[];
  for(const[x,y,w,h]of[[-W-.02,H/2,.16,H+.3],[W+.02,H/2,.16,H+.3],[0,H+.04,2*W+.3,.18],[0,H/2,.1,H]])fr.push(put(w>h?timber(w,h,.26,{n:8,m:2,sd:x+y,v:.95}):timber(h,w,.26,{ax:'y',n:8,m:2,sd:x+3,v:.95}),x,y,0));fr.push(put(timber(2*W+.6,.13,.6,{n:10,m:4,sd:5,r:.03}),0,-.02,-.16));
  m.piece('frame','Root',J(fr),{color:'#6a4b33',mat:'Wood',shape:'Block'});
  const ca=[],px=.45,py=.62;for(const s of[-1,1]){const x0=s<0?-W:.05,x1=s<0?-.05:W;for(let q=-6;q<14;q++)for(const d of[-1,1]){const seg=[];for(let t=0;t<=40;t++){const y=t/40*H,x=x0+q*px+d*(y/py)*px*.5*1;if(x>x0&&x<x1)seg.push([x,y])}if(seg.length>1)ca.push(rod([...seg[0],-.02],[...seg[seg.length-1],-.02],.016,3))}}
  m.piece('lead','Root',J(ca),{color:'#23262b',mat:'Metal',shape:'Block',shadow:false});
  m.piece('pane','Root',put(L.bx(2*W,H,.02),0,H/2,.03),{color:'#223458',mat:'Neon',shape:'Block',shadow:false,ao:false});
  m.piece('moonlit','Root',J([[-.5,1.7,.2],[.42,.9,.16]].map(([x,y,r])=>put(L.bx(r*1.3,r*1.7,.02),x,y,.015,0,0,PI/4))),{color:'#4a6aa0',mat:'Neon',shape:'Block',shadow:false,ao:false});out.push(diet(m,{e:.02,cw:.07},{pane:false,moonlit:false,lead:false}))}
 {// ---- the beam overhead that the lamp and the pole's fork hang from: hewn, wormed, a row of old hooks
  const m=k.model('bench_beam',{height:.7,...S}).bone('Root',null,[0,0,0]);const g=timber(20,.62,.6,{n:70,m:7,f:4.6,sd:3,rough:.05,r:.05,py:.1,pz:.1,k:.42,warp:(x,y,z)=>[x,y+.02*abs(sin(x*2.4+z*3)),z+.025*abs(sin(x*1.9+y*4))]});
  m.piece('wood','Root',g,{color:'#573d2a',mat:'Wood',shape:'Block',ao:false});const mk=marks(probe(g,'z'),'z',.005);for(let i=0;i<16;i++)mk.line(R.r(-6,5),R.r(-.2,.2),R.r(-.04,.04),R.r(.5,2),R.r(.006,.013),i,{n:8,jit:.08});for(let i=0;i<40;i++)mk.chip(R.r(-6,6),R.r(-.25,.25),.011,i,1);
  m.piece('worm','Root',mk.geo(),{color:'#150e0a',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  m.piece('hooks','Root',J([-3.2,-.66,3.6,4.3].map(x=>limb([[x,-.28,-.3],[x,-.3,-.42],[x,-.42,-.47],[x,-.52,-.4],[x,-.47,-.33]],t=>.026*(1-.5*t),12,5))),{color:IRON,mat:'CorrodedMetal',shape:'Block',shadow:false});out.push(diet(m,{e:.05,cw:.07},{worm:false,hooks:{e:.01}}))}
 return out};
