// Rope that was laid by hand, and a troll's washing. Owner: nights.
// night_rope_a (hand rope, .4 thick, 4.6 long along Z), _b (knee rope and cables, .2), _c (hanger, .15, 3.4 long); night_lash: a lashing round a rope along Z; night_fray: the same, worn nearly through.
// night_wash_sail / _johns / _sock / _towel: hang from the origin, the line runs along X.
import {noise} from './_nature.mjs';import {photo} from './_real.mjs';
export default k=>{const{T,V,rng,limb,merge,shade,lerp,ss,sin,cos,PI,surf}=k,TAU=2*PI,out=[],ni=g=>g.index?g.toNonIndexed():g;
 const hemp=(g,t=1.2)=>{const p=photo(g,'jute',t);p.userData={skin:'jute'};return p};
 // three strands laid together: one tube whose section is a clover that turns; whole turns only, so the ends meet the next length
 const lay=(d,L,turns,A,Z)=>shade(surf((u,v)=>{const a=-u*TAU,tw=v*turns*TAU/3,l=Math.abs(cos(1.5*(a-tw))),r=d/2*(.70+.36*Math.sqrt(l));return[cos(a)*r,sin(a)*r,(v-.5)*L]},A,Z),(x,y,z)=>{const a=Math.atan2(y,x),tw=(z/L+.5)*turns*TAU/3,l=Math.abs(cos(1.5*(a-tw)));return lerp(.32,1.12,l**.7)*(.88+.12*noise(z*3,a*2,4))});
 const hairs=(R,d,L,n)=>{const h=[];for(let i=0;i<n;i++){const a=R()*TAU,z=R.r(-.48,.48)*L,l=R.r(.10,.26)+d*.3,b=[cos(a)*d*.45,sin(a)*d*.45,z];h.push(shade(limb([b,[b[0]*1.5,b[1]*1.5+.02,z+l*.5],[b[0]*1.9+R.r(-.05,.05),b[1]*1.8-.04,z+l]],t=>.012*(1.2-t),2,3),()=>1.1))}return h};
 for(const[n,d,L,turns,A,Z,h]of[['a',.4,4.6,15,12,40,7],['b',.2,4.6,24,9,48,3],['c',.15,3.4,18,6,30,0]]){const R=rng(d*100),m=k.model('night_rope_'+n,{height:d,pack:'night'});m.bone('Root',null,[0,0,0]);
  m.piece('rope','Root',hemp(merge([lay(d,L,turns,A,Z),...hairs(R,d,L,h)].map(ni))),{color:'#8d7a5e',slot:'rope',mat:'Fabric',ao:false,shape:'Block'});out.push(m)}
 for(const[n,worn]of[['night_lash',0],['night_fray',1]]){const R=rng(7+worn),m=k.model(n,{height:.7,pack:'night'}),l=[];m.bone('Root',null,[0,0,0]);
  const turns=worn?6:5,N=turns*12,q=[];for(let i=0;i<=N;i++){const a=i/12*TAU,r=.265+.02*noise(i*.4,1,2);q.push([cos(a)*r,sin(a)*r,(i/N-.5)*turns*.105+.02*noise(i*.3,5,1)])}
  l.push(limb(q,()=>.058,N,5));l.push(limb([[-.2,.28,-.22],[.05,.36,0],[.22,.24,.24]],()=>.06,6,5)); // the turn that holds the turns
  const tails=worn?16:2;for(let i=0;i<tails;i++){const a=worn?R()*TAU:.9+i*2.2,z=worn?R.r(-.3,.3):(i-.5)*.4,L=worn?R.r(.35,1.15):R.r(.5,.8),b=V(cos(a)*.27,sin(a)*.27,z),o=V(cos(a)*R.r(.3,.7),sin(a)*.4+R.r(-.1,.35),R.r(-.6,.6));
   l.push(limb([b,b.clone().addScaledVector(o,L*.5),b.clone().addScaledVector(o,L).add(V(0,-L*.42,0))].map(p=>p.toArray()),t=>(worn?.026:.05)*(1.1-.7*t),5,4))}
  m.piece('rope','Root',hemp(shade(merge(l.map(ni)),(x,y,z)=>.72+.35*noise(x*9,y*9,z*22))),{color:worn?'#a08c6a':'#7b6a51',slot:'rope',mat:'Fabric',ao:false,shape:'Block'});out.push(m)}
 // ── washing: cloth has two sides, folds that start at the pegs and open as they fall, a hem, and it is wet at the bottom
 const two=g=>{const a=ni(g),b=a.clone(),p=b.attributes.position;for(let j=0;j<p.count;j+=3){const s=[p.getX(j),p.getY(j),p.getZ(j)];p.setXYZ(j,p.getX(j+1),p.getY(j+1),p.getZ(j+1));p.setXYZ(j+1,...s)}a.computeVertexNormals();b.computeVertexNormals();return merge([a,b])};
 const fold=(x,y,H,seed)=>{const t=Math.min(1,-y/H);return ss(0,.25,t)*.02+(.05+.17*t)*(sin(x*3.4+seed)*.6+sin(x*7.1+seed*2+t*1.4)*.3)+.22*t*t*sin(seed+x*.7)};
 const wet=(H,seed)=>(x,y,z)=>{const t=-y/H;return(.80+.30*sin(x*7.1+seed*2+t*1.4+.9)*ss(0,.4,t)*.6+.14*noise(x*2.4,y*2.4,seed))*lerp(1.05,.62,ss(.72,1.02,t+.05*noise(x*2,seed,1)))*(t>.975?.7:1)};
 const cloth=(m,id,g,c,H,seed,slot)=>{const p=photo(shade(g,wet(H,seed)),'canvas',2.2);p.userData={skin:'canvas'};m.piece(id,'Root',p,{color:c,slot,mat:'Fabric',ao:false,shape:'Block'})};
 const pegs=(m,xs)=>{const g=[];for(const x of xs)for(const s of[-1,1])g.push(ni(new T.BoxGeometry(.09,.42,.07).rotateX(s*.13).translate(x,-.06,s*.06)));m.piece('pegs','Root',shade(merge(g),(x,y)=>.8+.5*(y+.2)),{color:'#a5855c',mat:'Wood',shadow:false,ao:false,shape:'Block'})};
 const start=n=>{const m=k.model('night_wash_'+n,{height:4,pack:'night'});m.bone('Root',null,[0,0,0]);return m};
 {// a sail, square once; two patches, one torn corner
  const m=start('sail'),W=4.4,H=3.5,s=2,P=(x,v)=>{const sc=.13*Math.abs(sin((x/W+.5)*PI*3)),tear=v>.8&&x>W*.30?-(v-.8)*2.4*ss(W*.30,W*.5,x):0,y=-(sc*(1-v)+v*H*(1+.03*sin(x*5))+tear*H*.4);return[x*(1-.05*v),y,fold(x,y,H,s)]};
  cloth(m,'cloth',two(surf((u,v)=>P((u-.5)*W,v),26,12)),'#cfc3a4',H,s,'cloth');
  const pt=[];for(const[cx,cv,w,h]of[[-.9,.55,.9,.26],[.7,.33,.6,.2]])for(const o of[.03,-.03])pt.push(two(surf((u,v)=>{const p=P(cx+(u-.5)*w+(v-.5)*.12,cv+(v-.5)*h);p[2]+=o;return p},6,4)));
  cloth(m,'patches',merge(pt),'#7d5a48',H,5,'patch');pegs(m,[-2.12,-.73,.73,2.12]);out.push(m)}
 {// a troll's long johns: a waist wider than a door, two legs, one knee gone through and darned
  const m=start('johns'),H=4.1,s=1.1,tube=(P0,P1,w0,w1,d,sd)=>two(surf((u,v)=>{const a=-u*TAU,w=lerp(w0,w1,v**.8)*(1+.05*sin(v*9+sd)),y=lerp(P0[1],P1[1],v),x=lerp(P0[0],P1[0],v);return[x+cos(a)*w+.05*sin(v*7+sd),y,sin(a)*d*lerp(.35,1,ss(0,.3,v))*(1+.3*sin(a*3+sd))+fold(x+cos(a)*w,y,H,s)]},16,12));
  const waist=two(surf((u,v)=>{const a=-u*TAU,x=cos(a)*lerp(1.32,1.42,v),y=-.02-.10*Math.abs(sin((x/2.7+.5)*PI*2))*(1-v)-v*1.35;return[x,y,sin(a)*.17*lerp(.3,1,v)+fold(x,y,H,s)]},24,7));
  cloth(m,'cloth',merge([waist,tube([-.72,-1.2],[-.95,-4.0],.70,.36,.2,1),tube([.72,-1.2],[.82,-3.8],.70,.38,.2,4)]),'#8c4a3f',H,s,'cloth');
  const cuffs=[[-.95,-4.0,.38],[.82,-3.8,.40]].map(([x,y,w])=>two(surf((u,v)=>{const a=-u*TAU;return[x+cos(a)*w*(1+.06*sin(a*9)),y-v*.32,sin(a)*.22*(1+.1*sin(a*9))+fold(x+cos(a)*w,y,H,s)]},22,2)));
  const knee=two(surf((u,v)=>{const x=.55+u*.5,y=-2.35-v*.55;return[x,y,.30+fold(x,y,H,s)-.12*Math.abs(u-.5)]},4,4));
  cloth(m,'cuffs',merge([...cuffs,knee]),'#c9b48d',H,3,'patch');pegs(m,[-1.28,0,1.28]);out.push(m)}
 {// one sock. There is only ever one
  const m=start('sock'),H=2.7,C=[[0,-.02],[0,-.6],[.02,-1.25],[.10,-1.8],[.42,-2.25],[.95,-2.42],[1.35,-2.40]].map(([x,y])=>V(x,y,0)),K=new T.CatmullRomCurve3(C);
  const at=(u,v)=>{const a=-u*TAU,p=K.getPoint(v),t=K.getTangent(v),nx=-t.y,ny=t.x,w=(.44+.08*ss(.45,.65,v)*ss(.9,.7,v))*(v>.86?Math.sqrt(Math.max(0,1-((v-.86)/.14)**2)):1),c=cos(a)*w;return[p.x+nx*c,p.y+ny*c,sin(a)*.17*Math.min(1,w*2.4)*lerp(.4,1,ss(0,.2,v))+.05*sin(p.y*4)+.03*sin(a*4+v*9)]};
  const all=ni(surf(at,18,26)),pos=all.attributes.position,pick=f=>{const q=[];for(let j=0;j<pos.count;j+=3){const v=Math.floor(j/6/18)/26;if(f(v))for(let e=0;e<3;e++)q.push(pos.getX(j+e),pos.getY(j+e),pos.getZ(j+e))}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(q,3));g.setAttribute('uv',new T.Float32BufferAttribute(new Float32Array(q.length/3*2),2));return two(g)};
  const band=v=>v<.8&&v>.08&&Math.floor(v*13)%2==1;cloth(m,'cloth',pick(v=>!band(v)),'#4f6b6c',H,2,'cloth');cloth(m,'bands',pick(band),'#c9b48d',H,2,'patch');pegs(m,[-.2,.2]);out.push(m)}
 {const m=start('towel'),W=1.9,H=2.6,s=4;cloth(m,'cloth',two(surf((u,v)=>{const x=(u-.5)*W*(1-.08*v),y=-(.1*Math.abs(sin(u*PI))*(1-v)+v*H);return[x,y,fold(x,y,H,s)]},14,10)),'#a99c7c',H,s,'cloth');pegs(m,[-.88,.88]);out.push(m)}
 return out}
