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
  // for the tasks that belong to a rune (Shared/CraftTasks): a cup in six pieces with gold along every break, a leaf, a bud, a flower, a brass thimble
 {const prof=[[.27,0],[.33,.07],[.385,.22],[.405,.4],[.41,.6],[.43,.8]],rAt=v=>{const y=v*.8;for(let i=1;i<prof.length;i++)if(y<=prof[i][1]+1e-6){const a=prof[i-1],b=prof[i],q=(y-a[1])/(b[1]-a[1]);return a[0]+(b[0]-a[0])*q}return .43};
  // where the breaks run: three down the side, one round it, none of them straight
  const cut=(s,v)=>s*2*PI/3+.32*sin(v*7+s%3*2)+.14*sin(v*17+s%3),waist=q=>.5+.1*sin(q*3+.6)+.05*sin(q*8);
  const P=(q,v,o)=>{const r=rAt(v)+o;return[cos(q)*r,v*.8,sin(q)*r]};
  for(let i=0;i<6;i++){const s=i%3,up=i>2,m=start('craft_shard_'+(i+1),.8),v0=(q)=>up?waist(q):0,v1=q=>up?1:waist(q);
   const at=(u,v,o)=>{let q=0,y=v;for(let k=0;k<3;k++){q=lerp(cut(s,y),cut(s+1,y)+(s==2?0:0),u);y=lerp(v0(q),v1(q),v)}return P(q,y,o)};
   const g=[surf((u,v)=>at(1-u,v,0),14,12),surf((u,v)=>at(u,v,-.035),14,12)];
   if(!up)g.push(surf((u,v)=>{const p=at(u,0,0);return[p[0]*v,.012,p[2]*v]},14,3),surf((u,v)=>{const p=at(1-u,0,0);return[p[0]*v,0,p[2]*v]},14,3));
   if(i==3)g.push(limb([[.42,.66,0],[.56,.68,0],[.64,.55,0],[.6,.38,0],[.44,.27,0]].map(p=>{const a=1.2;return[p[0]*cos(a),p[1],p[0]*sin(a)]}),()=>.036,18,8));
   m.piece('glaze','Root',shade(merge(g),(x,y,z)=>.86+.14*sin(y*9+x*3)),{color:'#ffffff',mat:'SmoothPlastic',slot:'glaze',ao:false});
   const m2=start('craft_seam_'+(i+1),.8),L=[];const side=u=>Array.from({length:10},(_,k)=>at(u,k/9,-.006)),row=v=>Array.from({length:12},(_,k)=>at(k/11,v,-.006));
   L.push(limb(side(0),()=>.012,18,6),limb(side(1),()=>.012,18,6),limb(row(up?0:1),()=>.012,22,6));m2.piece('gold','Root',merge(L),{color:'#ffc25a',mat:'Neon',shadow:false,ao:false})}}
 {const leaf=(L,w)=>merge(surf((u,v)=>{const q=(u-.5)*2,b=sin(v*PI)**.8*(1-.25*v)*w;return[q*b,.05*Math.abs(q)*b/w*.6+.05*sin(v*3)-.04*v,-v*L]},4,12),surf((u,v)=>{const q=(.5-u)*2,b=sin(v*PI)**.8*(1-.25*v)*w;return[q*b,.05*Math.abs(q)*b/w*.6+.05*sin(v*3)-.04*v-.004,-v*L]},4,12));
  const a=start('craft_leaf',.2);a.piece('leaf','Root',shade(leaf(.36,.1),(x,y,z)=>.72+.28*Math.min(1,Math.abs(x)*30)),{color:'#ffffff',mat:'SmoothPlastic',slot:'leaf',ao:false});
  const b=start('craft_bud',.1);b.piece('leaf','Root',shade(leaf(.17,.045),()=>.95),{color:'#ffffff',mat:'SmoothPlastic',slot:'leaf',ao:false});
  const f=start('craft_flower',.4),ps=[];for(let r=0;r<2;r++)for(let i=0;i<6;i++){const g=leaf(r?.16:.25,r?.06:.085);g.applyMatrix4(new T.Matrix4().makeRotationX(r?.75:.35));g.applyMatrix4(new T.Matrix4().makeRotationY(i*PI/3+r*PI/6));g.applyMatrix4(new T.Matrix4().makeRotationX(-PI/2));ps.push(g)}f.piece('petals','Root',shade(merge(ps),(x,y,z)=>.7+.3*Math.min(1,Math.hypot(x,y)*7)),{color:'#ffffff',mat:'SmoothPlastic',slot:'petal',ao:false})}
 {const m=start('craft_thimble',.6),g=[k.lathe([[.3,0],[.315,.02],[.315,.06],[.292,.085],[.27,.3],[.245,.45],[.2,.53],[.1,.565],[0,.57]],30),k.lathe([[0,.54],[.09,.535],[.185,.5],[.225,.43],[.25,.3],[.275,.08],[.3,0]],30)];
  const d=[];for(let r=0;r<5;r++)for(let i=0;i<16;i++){const a=(i+r%2*.5)/16*2*PI,y=.16+r*.065,R=.288-.055*((y-.085)/.4);d.push(put(k.cyl(.012,.014,.02,5),cos(a)*R,y,sin(a)*R))}
  m.piece('brass','Root',shade(merge(...g,...d),(x,y,z)=>.84+.16*sin(y*40)**2),{color:'#d9a648',mat:'Metal',slot:'brass',ao:false})}
  // the shaping (Shared/CraftCarve): two turned posts with iron points and a rest for the tool, a gouge (its handle at 0, its edge at -Z 1.5), and the pot of lacquer
 {const m=start('craft_lathe',1.6),post=[],iron=[];for(const s of[-1,1]){const x=s*1.86;post.push(put(k.lathe([[0,0],[.3,0],[.32,.05],[.3,.12],[.2,.17],[.15,.26],[.2,.36],[.22,.46],[.17,.56],[.13,.66],[.16,.78],[.21,.88],[.23,1.0],[.235,1.15],[.23,1.3],[.2,1.4],[.12,1.46],[.09,1.52],[.12,1.58],[.1,1.65],[0,1.68]],26),x,0,0));
   iron.push(limb([[x-s*.2,1.15,0],[x-s*.27,1.15,0],[x-s*.36,1.15,0]],t=>.075*(1-t)**.7+.006,8,14),put(cyl(.1,.1,.05,18),x-s*.21,1.15,0,0,0,PI/2));if(s>0)iron.push(limb([[x+.2,1.15,0],[x+.42,1.15,0]],()=>.035,3,10),limb([[x+.42,1.32,0],[x+.42,.98,0]],()=>.028,3,10))}
  m.piece('post','Root',photo(merge(...post),'oak',1.6),{color:'#9a6a42',mat:'Wood',skin:'oak'});
  const rest=[limb([[-1.62,.62,.62],[0,.63,.62],[1.62,.62,.62]],()=>.04,10,10)];for(const x of[-1.2,1.2])rest.push(limb([[x,0,.62],[x,.3,.63],[x,.62,.62]],()=>.035,6,8),put(cyl(.12,.14,.04,14),x,.02,.62));
  m.piece('iron','Root',photo(merge(...iron,...rest),'iron',1.3),{color:'#a39d96',mat:'Metal',skin:'iron'})}
 {const m=start('craft_gouge',.3);const h=limb([[0,0,.62],[0,0,.45],[0,0,.1],[0,0,-.3],[0,0,-.42]],t=>.05+.034*sin(min(1,t*1.15)*PI)**.8,22,16);m.piece('handle','Root',photo(h,'oak',1,{grain:'z'}),{color:'#c08a55',mat:'Wood',skin:'oak'});
  const g=surf((u,v)=>{const a=(u-.5)*2.5,z=lerp(-.42,-1.5,v),w=lerp(.05,.088,ss(.1,.5,v)),nose=-.07*(1-(2*u-1)**2)*ss(.93,1,v);return[sin(a)*w,-cos(a)*w*.75+.03,z+nose]},16,20),g2=surf((u,v)=>{const a=(.5-u)*2.5,z=lerp(-.42,-1.5,v),w=lerp(.04,.078,ss(.1,.5,v)),nose=-.07*(1-(2*u-1)**2)*ss(.93,1,v);return[sin(a)*w,-cos(a)*w*.75+.042,z+nose]},16,20);
  m.piece('steel','Root',shade(merge(g,g2),(x,y,z)=>.8+.2*ss(-1.3,-1.45,z)),{color:'#d6dbe2',mat:'Metal',ao:false});m.piece('brass','Root',limb([[0,0,-.36],[0,0,-.4],[0,0,-.47]],()=>.062,3,16),{color:'#d9a648',mat:'Metal'})}
 {const m=start('craft_pot',.8);const pot=k.lathe([[0,.1],[.26,.1],[.42,.17],[.5,.32],[.49,.48],[.43,.58],[.45,.63],[.49,.66],[.47,.68],[.42,.665],[.4,.6],[.45,.46],[.46,.32],[.38,.2],[0,.14]],34),f=[];for(let i=0;i<3;i++){const a=i*2*PI/3+.5;f.push(limb([[cos(a)*.3,.16,sin(a)*.3],[cos(a)*.4,.07,sin(a)*.4],[cos(a)*.42,0,sin(a)*.42]],()=>.045,6,8))}
  for(const s of[-1,1])f.push(limb([[s*.48,.5,-.08],[s*.6,.52,-.07],[s*.62,.5,0],[s*.6,.52,.07],[s*.48,.5,.08]],()=>.026,12,8));m.piece('iron','Root',photo(merge(pot,...f),'iron',1.4),{color:'#77716c',mat:'Metal',skin:'iron'})}
 return out}
