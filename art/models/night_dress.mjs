// THE NIGHT PLACES' OWN STRUCTURES, brought up to the bar (owner: night; talk/07_THE_BAR.md): photographed bark, scanned stones, nothing smooth.
//   night_pole    a lantern pole: a young oak set in the ground with its bark on, one branch left for an arm, a brace lashed under it, stones packed round the foot. 9 high; the lantern hangs at x 2.35, y 8.15
//   hollow_real   the fallen hollow trunk you can walk through (same size and place as nature_ruins' log_hollow: along X, 22 long, inside 4.7)
import {Bag} from './_wild.mjs';import {noise} from './_nature.mjs';
export default k=>{const{T,V,rng,lerp,ss,sin,cos,PI,abs,min,max}=k;const out=[],TAU=2*PI,FALL=['tan','russet','brown','rust','ochre','dark'];
 const start=(n,h)=>{const m=k.model(n,{height:h,pack:'nature'});m.bone('Root',null,[0,0,0]);out.push(m);return m};
 {const R=rng(501),m=start('night_pole',9),W=new Bag(R,'oak'),S=new Bag(R,'stone'),L=new Bag(R,'leaves');const f=(t,a)=>1+.09*noise(cos(a)*2,t*9,sin(a)*2)+.05*noise(cos(a)*6,t*22,sin(a)*6);const c=(p,n)=>lerp(.4,1,ss(-.1,1.6,p.y))*lerp(.7,1,ss(-.7,.4,n.y));
  W.limb([V(.05,-.8,0),V(0,1.6,.04),V(-.09,4,-.05),V(.03,6.6,.06),V(-.03,9.3,0)],t=>lerp(.34,.2,t)*(t>.985?.55:1),26,12,{tile:3.2,c,wob:f});
  W.limb([V(-.06,8.05,.02),V(.7,8.42,.06),V(1.6,8.5,-.05),V(2.35,8.32,0),V(2.72,8.4,.04)],t=>lerp(.19,.085,t),14,9,{tile:2.6,c,wob:f});
  W.limb([V(-.05,6.55,0),V(.62,7.35,.12),V(1.42,8.38,.02)],t=>lerp(.12,.085,t),8,7,{tile:2.2,c,wob:f});
  for(const[y,a,l]of[[3.1,2.2,.34],[5.4,4.4,.26],[7.2,.9,.3],[8.9,3.3,.4]])W.limb([V(0,y,0),V(cos(a)*(.2+l*.5),y+.1,sin(a)*(.2+l*.5)),V(cos(a)*(.22+l),y+.22,sin(a)*(.22+l))],t=>lerp(.09,.05,t),4,6,{tile:2,c}); // where branches were lopped
  const rope=[];const coil=(x,y,z,r,n,dy,tilt)=>{for(let j=0;j<n;j++){const g=new T.TorusGeometry(r,.045,6,18);g.rotateX(PI/2);g.rotateZ(tilt);g.translate(x,y+j*dy,z);rope.push(g)}};coil(0,6.42,0,.31,4,.085,.12);coil(1.36,8.34,.01,.2,3,.08,1.2);
  for(let i=0;i<9;i++){const a=i/9*TAU+R.r(-.2,.2),s=R.r(.55,.95),d=.5+s*.32;S.scan((i%4?'pebble_':'stone_')+R.pick([...'abcdefg']),{at:V(cos(a)*d,-s*.18,sin(a)*d),yaw:R()*TAU,s,c:p=>lerp(.38,.98,ss(-.05,.4,p.y))})}for(let i=0;i<16;i++){const a=R()*TAU,d=R.r(.8,1.7);S.scan('pebble_'+R.pick([...'abcdefg']),{at:V(cos(a)*d,-.04,sin(a)*d),yaw:R()*TAU,s:R.r(.12,.34),c:.7})}
  for(let i=0;i<34;i++){const a=R()*TAU,d=R.r(.5,1.7);L.leaf(R.pick(FALL),V(cos(a)*d,.04+R()*.1,sin(a)*d),R()*TAU,V(R.r(-.4,.4),1,R.r(-.4,.4)).normalize(),R.r(.3,.5),{curl:R.r(.1,.6),fold:R.r(.1,.6),lobes:R()<.4?3:0,st:4,c:R.r(.6,1)})}L.tuft(V(-.7,0,.5),{n:22,h:.9,r:.2,lean:.6,w:.03,c:.8});L.cushion(V(.5,-.02,-.45),.4,.3,.18,{c:.8});
  m.piece('pole','Root',W.geo(),{mat:'Wood'});m.piece('rope','Root',k.merge(rope),{color:'#a58a5e',mat:'Fabric'});m.piece('stones','Root',S.geo(),{mat:'Slate',shadow:false});m.piece('litter','Root',L.geo(),{mat:'LeafyGrass',shadow:false})}
 {const R=rng(533),m=start('hollow_real',11),W=new Bag(R,'oak'),I=new Bag(R,'oak'),L=new Bag(R,'leaves');const nx=44,na=56;
  // broken ends: the tube is longer here and shorter there
  const jag=(a,s)=>1.7*noise(cos(a)*2.2,s*3,sin(a)*2.2,7)+.7*noise(cos(a)*7,s*3,sin(a)*7,2),edge=(a,s)=>s*11+s*jag(a,s);
  const ro=(x,a)=>5.7*(1+.05*sin(a*9+x*.4)+.05*noise(cos(a)*2,x*.35,sin(a)*2,4))-.35*abs(sin(a*13+noise(cos(a)*3,x*.4,sin(a)*3)*2))**2,ri=(x,a)=>4.75+.22*noise(cos(a)*3,x*.5,sin(a)*3,9);
  const skin=(B,rad,inv,c)=>{const g=[];for(let j=0;j<=nx;j++){const q=[];for(let i=0;i<=na;i++){const a=i/na*TAU,x=lerp(edge(a,-1),edge(a,1),j/nx),r=rad(x,a);q.push(V(x,4.6+sin(a)*r,cos(a)*r))}g.push(q)}
   const v=(j,i)=>{const p=g[j][i],a=i/na*TAU,A=g[j][i==na?1:i+1].clone().sub(g[j][i?i-1:na-1]),Bq=g[min(nx,j+1)][i].clone().sub(g[max(0,j-1)][i]),n=A.cross(Bq).normalize(),o=V(0,sin(a),cos(a));if(n.dot(o)<0!=inv)n.negate();return[p,n,i/na*7,p.x/5.6,c(p,a)]};
   for(let j=0;j<nx;j++)for(let i=0;i<na;i++){const a=v(j,i),b=v(j,i+1),d=v(j+1,i+1),e=v(j+1,i);if(inv){B.tri(a,d,b);B.tri(a,e,d)}else{B.tri(a,b,d);B.tri(a,d,e)}}};
  skin(W,ro,false,(p,a)=>lerp(.35,1,ss(-1,5,p.y)));skin(I,ri,true,(p,a)=>lerp(.16,.62,ss(3,11,abs(p.x))));
  for(const s of[-1,1])for(let i=0;i<na;i++){const q=[0,1].map(d=>{const a=(i+d)/na*TAU,x=edge(a,s),n=V(s,0,0);return[[V(x,4.6+sin(a)*ri(x,a),cos(a)*ri(x,a)),n,(i+d)/na*7,0,.5],[V(x,4.6+sin(a)*ro(x,a),cos(a)*ro(x,a)),n,(i+d)/na*7,.17,.9]]});const[a,b]=q;if(s>0){W.tri(a[0],a[1],b[1]);W.tri(a[0],b[1],b[0])}else{W.tri(a[0],b[1],a[1]);W.tri(a[0],b[0],b[1])}}
  for(let i=0;i<34;i++){const x=R.r(-10,10),a=PI/2+R.r(-.85,.85),r=ro(x,a);L.cushion(V(x,4.6+sin(a)*r-.08,cos(a)*r),R.r(.5,1.5),R.r(.4,1),R.r(.2,.45),{up:V(0,sin(a),cos(a)),c:R.r(.7,1)})}
  for(let i=0;i<130;i++){const x=R.r(-10,10),a=PI/2+R.r(-.6,.6),r=ro(x,a);L.leaf(R.pick(FALL),V(x,4.6+sin(a)*r+.06,cos(a)*r),R()*TAU,V(R.r(-.3,.3),1,cos(a)).normalize(),R.r(.35,.6),{curl:R.r(.1,.6),fold:R.r(.1,.5),lobes:R()<.4?3:0,st:4,c:R.r(.6,1)})}for(let i=0;i<7;i++){const x=R.r(-9,9);L.frond(R.pick(['fern_a','fern_b']),V(x,10.1,R.r(-.6,.6)),R()*TAU,R.r(1.2,2.2),{n:11,c:.85})}
  m.piece('bark','Root',W.geo(),{mat:'Wood'});m.piece('inside','Root',I.geo(),{color:'#d8c2a4',mat:'Wood'});m.piece('moss','Root',L.geo(),{mat:'LeafyGrass',shadow:false})}
 return out}
