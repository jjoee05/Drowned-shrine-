// REAL THINGS: objects that are scans of real objects (CC0, Poly Haven), and the few that cannot be had as a scan, modelled with true relief and dressed in photographs. Owner: old PM chat.
// Jamie, 28 Dec 19:26: "care for the objects like the rope and all of those with that same amount of detail, making them hyper realistic. And then the sign post and everything".
//   real_crate real_barrel real_bucket real_firepit real_axe real_lantern real_stool real_pot real_basket real_seat (a painted street bench, 5.8 long) real_flowerpot     scans: tools/scans/props.mjs → art/scans/p_*.bin, sheets wild_kit_a|b|c
//   real_rope        a hank of three-strand rope: every strand is in the mesh, the grooves between them are dark, the fibre is a photograph of jute
//   real_signpost    a hewn post, cracked and weathered grey, four finger boards split at the nails (arms at y 7.6 6.4 5.2 4, yaw 20 -35 100 200: the same places as `signpost`)
//   real_sack        a full jute sack tied at the neck. real_cloth: washing on a line (hangs down from the origin, 1 wide, 1 long; colour slot `cloth`)
//   real_billet      a split length of firewood: bark outside, torn pale wood on the split faces. real_pole: a stripped green pole 5 studs long, base at the origin, pointing up
//   real_embers      a bed of charcoal with live coals in it and one low flame (a part called `flame`, so client/Flames lights it). real_leanto, real_bedroll: where we sleep
//   real_milestone   a dressed stone with a rounded head, chipped, lichen on it. The map letters its face (z = -0.33, y 1.0 to 2.0)
// Every thing stands on y = 0 with its middle on the origin. Sizes are studs; a scan keeps its real proportions.
import fs from 'fs';import path from 'path';
import {T,V,sin,cos,PI,abs,min,max,exp,floor,hypot,sqrt,lerp,cl,ss} from '../lib/kit.mjs';import {Bag as Wild} from './_wild.mjs';import {along} from './shop_real.mjs';import {Bag as Wag} from './shop_wagon.mjs';
const D=path.resolve(import.meta.dirname,'../scans')+'/',IX=JSON.parse(fs.readFileSync(D+'props.json'));
const h3=(x,y,z)=>{const s=sin(x*127.1+y*311.7+z*74.7)*43758.5453;return s-floor(s)};
const vn=(x,y,z)=>{const xi=floor(x),yi=floor(y),zi=floor(z),f=t=>t*t*(3-2*t),u=f(x-xi),v=f(y-yi),w=f(z-zi);let r=0;for(let i=0;i<8;i++){const a=i&1,b=i>>1&1,c=i>>2&1;r+=h3(xi+a,yi+b,zi+c)*(a?u:1-u)*(b?v:1-v)*(c?w:1-w)}return r*2-1};
const fbm=(x,y,z)=>vn(x,y,z)*.6+vn(x*2.1+7,y*2.1,z*2.1)*.28+vn(x*4.3,y*4.3+3,z*4.3)*.12;
// one Bag = one piece = one photo sheet. Corners are [position, normal, u, v, shade]; shade is grey only (the dark in and under things)
class Bag{constructor(skin){this.skin=skin;this.P=[];this.N=[];this.U=[];this.C=[]}
 get tris(){return this.P.length/9}
 tri(a,b,c){for(const[p,n,u,w,k]of[a,b,c]){this.P.push(p.x,p.y,p.z);this.N.push(n.x,n.y,n.z);this.U.push(u,w);const g=cl(k,0,1.25);this.C.push(g,g,g)}}
 // a surface f(u,v) → [x,y,z]; o.uv(u,v,p) → [s,t]; o.c(u,v,p,n) → shade. Normals from the surface itself, so a seam does not show
 grid(f,nu,nv,o={}){const k0=this.P.length,e=1e-3,pt=(u,v)=>V(...f(u,v)),rows=[];let last=V(0,1,0);
  for(let i=0;i<=nu;i++){const row=[];for(let j=0;j<=nv;j++){const u=i/nu,v=j/nv,p=pt(u,v),du=pt(min(1,u+e),v).sub(pt(max(0,u-e),v)),dv=pt(u,v+e).sub(pt(u,v-e));let n=du.cross(dv);if(n.lengthSq()<1e-16){/* the hub of a round end: every spoke meets there and nothing says which way it looks. Ask a little further out (front, 2 Jan: a black star on every sawn log) */const q=u<.5?min(1,u+.06):u-.06;n=pt(min(1,q+e),v).sub(pt(q-e,v)).cross(pt(q,v+e*5).sub(pt(q,v-e*5)));if(n.lengthSq()<1e-18)n=last.clone();else n.normalize()}else n.normalize();if(o.flip)n.negate();last=n;const[s,t]=o.uv?o.uv(u,v,p):[u,v];row.push([p,n,s,t,typeof o.c=='function'?o.c(u,v,p,n):o.c??1])}rows.push(row)}
  for(let i=0;i<nu;i++)for(let j=0;j<nv;j++){const a=rows[i][j],b=rows[i+1][j],c=rows[i+1][j+1],d=rows[i][j+1];for(const[x,y,z]of[[a,b,c],[a,c,d]]){const fn=y[0].clone().sub(x[0]).cross(z[0].clone().sub(x[0]));if(fn.lengthSq()<1e-14)continue;if(fn.dot(x[1].clone().add(y[1]).add(z[1]))<0)this.tri(x,z,y);else this.tri(x,y,z)}}if(o.flip===undefined)this.out(k0);return this}
 // a closed shape made inside out is turned right side out (Roblox draws one side only). o.flip, given either way, says: leave it
 out(k0){const P=this.P,N=this.N,n=P.length-k0;let c=[0,0,0],v=0,a=0;for(let i=0;i<n;i++)c[i%3]+=P[k0+i]/(n/3);for(let i=k0;i<P.length;i+=9){const q=[0,3,6].map(j=>V(P[i+j]-c[0],P[i+j+1]-c[1],P[i+j+2]-c[2])),t=q[0].dot(q[1].clone().cross(q[2]));v+=t;a+=abs(t)}if(!(a>1e-9&&v/a<-.5))return;
  for(let i=k0;i<P.length;i++)N[i]=-N[i];for(let t=k0/9;t<P.length/9;t++)for(const[A,s]of[[P,3],[N,3],[this.C,3],[this.U,2]])for(let j=0;j<s;j++){const x=(t*3+1)*s+j,y=(t*3+2)*s+j,h=A[x];A[x]=A[y];A[y]=h}}
 // any geometry, dressed by where its faces look: o.uv(p,n) → [s,t], o.c(p,n) → shade, then moved by the matrix m
 add(g,o={},m=null){g=g.index?g.toNonIndexed():g;g.computeVertexNormals();const P=g.attributes.position,N=g.attributes.normal,nm=m&&new T.Matrix3().getNormalMatrix(m),q=[];
  for(let i=0;i<P.count;i++){const p=V(P.getX(i),P.getY(i),P.getZ(i)),n=V(N.getX(i),N.getY(i),N.getZ(i)),[s,t]=o.uv?o.uv(p,n):[p.x,p.y],k=typeof o.c=='function'?o.c(p,n):o.c??1;if(o.bend)o.bend(p);if(m){p.applyMatrix4(m);n.applyMatrix3(nm).normalize()}q.push([p,n,s,t,k])}
  for(let i=0;i<q.length;i+=3)this.tri(q[i],q[i+1],q[i+2]);return this}
 geo(){const g=new T.BufferGeometry();for(const[k,a,n]of[['position',this.P,3],['normal',this.N,3],['color',this.C,3],['uv',this.U,2]])g.setAttribute(k,new T.Float32BufferAttribute(a,n));if(this.skin)g.userData.skin=this.skin;return g}}
// a scanned thing, s studs to the metre, stood on the ground. `from` = the thing whose middle it shares (a lantern and its glass)
const scan=(name,s,{from=name,skin=true,c,turn=false}={})=>{const q=IX[name],o=IX[from],f=fs.readFileSync(D+'p_'+name+'.bin'),b=f.buffer.slice(f.byteOffset,f.byteOffset+f.length),v=new Float32Array(b,0,q.v*8),ix=new Uint16Array(b,q.v*32,q.i),B=new Bag(skin?q.sheet:null),cx=(o.lo[0]+o.hi[0])/2,cz=(o.lo[2]+o.hi[2])/2,y0=o.lo[1],pt=[];
 for(let i=0;i<v.length;i+=8){const p=V((v[i]-cx)*s,(v[i+1]-y0)*s,(v[i+2]-cz)*s),n=V(v[i+3],v[i+4],v[i+5]);if(turn){p.x=-p.x;p.z=-p.z;n.x=-n.x;n.z=-n.z}pt.push([p,n,v[i+6],v[i+7],c?c(p,n):lerp(.6,1,ss(0,.35,p.y))*lerp(.78,1,ss(-1,.1,n.y))])}
 for(let i=0;i<ix.length;i+=3)B.tri(pt[ix[i]],pt[ix[i+1]],pt[ix[i+2]]);return B};
const tall=(name,s)=>(IX[name].hi[1]-IX[name].lo[1])*s;
export default k=>{const out=[];
 const mk=(name,h,pieces)=>{const m=k.model(name,{height:+h.toFixed(2),pack:'realprops'});m.bone('Root',null,[0,0,0]);for(const[id,g,o]of pieces)m.piece(id,'Root',g,{shape:'Block',mat:'Wood',...o});out.push(m)};
 // ── scans ──
 for(const[n,s,mat]of[['barrel',3.5,'Wood'],['bucket',3.4,'Wood'],['firepit',3.3,'Slate'],['axe',5,'Wood'],['stool',3.6,'Wood'],['pot',3.8,'Metal'],['basket',3.8,'Fabric'],['seat',5,'Wood'],['flowerpot',4.6,'Slate'],['statue',4.4,'Metal']])mk('real_'+n,tall(n,s),[['body',scan(n,s,{turn:n=='seat'||n=='statue'}).geo(),{mat,...(n=='stool'?{color:'#7a6b5c'}:{})}]]); // the seat is turned to face -Z, as every front in this game does
 { const s=5.4,g=IX.lantern_glass,o=IX.lantern,mid=[(g.lo[0]+g.hi[0])/2-(o.lo[0]+o.hi[0])/2,(g.lo[1]+g.hi[1])/2-o.lo[1],(g.lo[2]+g.hi[2])/2-(o.lo[2]+o.hi[2])/2].map(x=>x*s);
  const fl=new Bag(null).grid((u,v)=>{const a=v*2*PI,r=.085*sin(PI*u**.6)*(1-.55*u);return[mid[0]+cos(a)*r,mid[1]-.12+u*.34,mid[2]+sin(a)*r]},8,10).geo();
  mk('real_lantern',tall('lantern',s),[['body',scan('lantern',s,{c:(p,n)=>lerp(.7,1.05,ss(-1,.4,n.y))}).geo(),{mat:'Metal'}],['glass',scan('lantern_glass',s,{from:'lantern',skin:false}).geo(),{mat:'Glass',color:'#ffd9a0',trans:.6,shadow:false,ao:false}],['flame','Root'&&fl,{color:'#ffb14a',mat:'Neon',slot:'flame',shape:'Ball',shadow:false,ao:false}]])}
 // ── the crate: every board its own length of wood, battens on the ends, a lid of three that has been off and on, nails that have bled, rope to lift it by. Same size as the scan it takes over from (2.8 x 1.19 x 1.39), many times the detail (third chat)
 { const w=new Wag('beam'),n=new Bag('iron'),ro=new Bag('jute'),X=1.36,Z=.66,low=p=>lerp(.55,1,ss(0,.35,p.y)),nail=(x,y,z,ax)=>{const g=new T.SphereGeometry(.021,6,4);n.add(g,{uv:p=>[p.x*3,p.y*3],c:.8},new T.Matrix4().makeTranslation(x,y,z))};
  [[.2,.36],[.57,.34],[.92,.33]].forEach(([y,h],i)=>{for(const s of[-1,1]){w.board(.012*sin(i*3+s),y,s*Z,X*2-.02,h,.07,'x',{seed:i*3+s*1.7+20,tile:3.4,c:low,tone:1});w.board(s*(X-.04),y,0,.07,h,Z*2-.08,'z',{seed:i*5+s*2.3+40,tile:3.4,c:low});for(const x of[-X+.1,X-.1])for(const q of[-.09,.1])nail(x+.02*sin(i*7+q*40),y+q,s*(Z+.036))}});
  for(const s of[-1,1]){for(const z of[-.52,.52])w.board(s*(X+.03),.56,z,.075,1.02,.17,'y',{seed:60+s+z*3,tile:3.4,c:low,tone:.9});for(const z of[-.52,.52])for(const y of[.2,.57,.92])nail(s*(X+.07),y+.02*sin(z*9+y*20),z);w.board(s*(X+.03),.86,0,.075,.15,.86,'z',{seed:70+s,tile:3.4,tone:.9})}
  [-.46,0,.455].forEach((z,i)=>{w.board(.015*sin(i*5+1),1.125,z,X*2+.1,.07,.44,'x',{seed:80+i*4,tile:3.4,rz:(i==2?.008:0),tone:1.08});for(const x of[-1.0,1.0])for(const q of[-.12,.12])nail(x+.02*sin(i*9+q*30),1.165,z+q)});
  for(const x of[-1,1])w.board(x,1.06,0,.16,.06,Z*2-.2,'z',{seed:90+x,tile:3.4,tone:.7});w.board(0,.05,0,X*2-.1,.06,Z*2-.1,'x',{seed:95,tile:3.4,tone:.5});
  for(const s of[-1,1]){const cv=new T.CatmullRomCurve3([V(s*1.4,.88,-.26),V(s*1.47,.8,-.24),V(s*1.5,.6,-.1),V(s*1.5,.59,.1),V(s*1.47,.8,.24),V(s*1.4,.88,.26)]),L=cv.getLength(),N=54,fr=cv.computeFrenetFrames(N,false);ro.grid((u,v)=>{const a=v*2*PI,[p,N1,B1]=along(cv,fr,N,u,true),r=.034*(.72+.28*abs(cos(1.5*(a-u*N*.42))));p.addScaledVector(N1,cos(a)*r).addScaledVector(B1,sin(a)*r);return[p.x,p.y,p.z]},N,9,{flip:true,uv:(u,v)=>[u*L/.4,v],c:(u,v)=>.6+.5*abs(cos(1.5*(v*6.28-u*N*.42)))})}
  mk('real_crate',1.19,[['body',w.geo(),{color:'#d6bfa4'}],['nails',n.geo(),{mat:'CorrodedMetal',color:'#b9a898',shadow:false}],['rope',ro.geo(),{mat:'Fabric',shadow:false}]])}
 // ── the rope: a hank dropped where it was last used ──
 { const r=.062,TW=2*PI/(r*9.5),pts=[];                                   // one turn of the lay in 9.5 radii
  for(const p of[[2.25,r,.55],[1.95,r,.2],[1.55,r,.28],[1.15,r,.62],[.86,r,.7]])pts.push(V(...p)); // the tail, crossing the ground to the hank
  const N=4.4;for(let i=0;i<=150;i++){const t=i/150,q=t*N*2*PI+1.05,R=.62-.2*t+.05*sin(q*.37)+.035*sin(q*2.3+1),slide=.16*t**2;pts.push(V(cos(q)*R*1.15+.07*sin(q*.5+2)+slide,r+t*N*r*1.45+.014*sin(q*1.5),sin(q)*R*.9+.06*cos(q*.31)-slide*.7))}
  const last=pts[pts.length-1];pts.push(V(last.x-.12,last.y-.02,last.z+.3),V(last.x-.5,last.y-.1,last.z+.5),V(last.x-.95,r*1.6,last.z+.62),V(last.x-1.3,r,last.z+.5)); // the other end falls off the top
  const cv=new T.CatmullRomCurve3(pts,false,'centripetal'),L=cv.getLength(),n=Math.round(L/.042),sp=cv.getSpacedPoints(n),tan=sp.map((p,i)=>sp[min(n,i+1)].clone().sub(sp[max(0,i-1)]).normalize());
  const UP=V(0,1,0),side=tan.map(t=>V(0,0,0).crossVectors(UP,t).normalize()),nor=tan.map((t,i)=>V(0,0,0).crossVectors(t,side[i]).normalize());
  const lobe=x=>abs(cos(1.5*x))**.75;                                       // three strands: three bulges round the rope
  const B=new Bag('jute').grid((u,v)=>{const x=cl(u)*n,i=min(n-1,floor(x)),t=x-i,s=u*L,a=v*2*PI,end=min(1,min(s,L-s)/.05),rad=r*(.68+.32*lobe(a-TW*s))*(.86+.14*end),c=sp[i].clone().lerp(sp[i+1],t),sd=side[i].clone().lerp(side[i+1],t),nr=nor[i].clone().lerp(nor[i+1],t);return[c.x+(sd.x*cos(a)+nr.x*sin(a))*rad,c.y+(sd.y*cos(a)+nr.y*sin(a))*rad,c.z+(sd.z*cos(a)+nr.z*sin(a))*rad]},n,12,
   {uv:(u,v)=>[u*L/.55+v*.9,v*1.5-u*L*TW/(2*PI)*.5],c:(u,v,p,nm)=>{const s=u*L,a=v*2*PI;return lerp(.42,1.1,lobe(a-TW*s)**1.3)*lerp(.5,1,ss(-1,.15,nm.y))*lerp(.72,1,ss(0,.5,p.y))*(.92+.1*vn(s*3,a,0))}});
  // the whipping at each end: twine wound tight, and the cut face
  for(const e of[0,n]){const c=sp[e],t=tan[e].clone().multiplyScalar(e?-1:1),m=new T.Matrix4().makeBasis(side[e],t,nor[e]).setPosition(c.x+t.x*.07,c.y+t.y*.07,c.z+t.z*.07);B.add(new T.CylinderGeometry(r*.93,r*.9,.11,10,4),{uv:(p)=>[p.y*30,Math.atan2(p.z,p.x)],c:(p)=>.5+.12*sin(p.y*230)},m)}
  mk('real_rope',.62,[['rope',B.geo(),{mat:'Fabric',shadow:false}]])}
 // ── the finger post ──
 { const H0=-1,H1=8.85,post=new Bag('beam'),sq=(a,e)=>{const c=cos(a),s=sin(a);return[(c<0?-1:1)*abs(c)**e,Math.sign(s)*abs(s)**e]};
  post.grid((u,v)=>{const y=lerp(H0,H1+.22,u),a=v*2*PI,[cx,cz]=sq(a,.42),tip=1-ss(H1-.02,H1+.22,y),w=lerp(.36,.3,ss(0,8,y))*(1+.06*fbm(cos(a)*1.5,y*.55,sin(a)*1.5))*(1+.2*exp(-max(0,y)/.5))*max(.02,tip);
   const check=.035*max(0,sin(a*2+.4))**24*ss(1,2.2,y)*(1-ss(6.2,7.6,y));                                             // a drying crack down one face
   return[cx*(w-check)+.1*sin(y*.33+.4)-.035,y,cz*(w-check)+.04*sin(y*.5+2)]},110,28,{uv:(u,v)=>[v*1.15+.07*sin(u*9),u*2.5],c:(u,v,p,n)=>{const y=p.y;return lerp(.62,1,ss(-.1,1.1,y))*lerp(1,.82,ss(8.2,8.9,y))*(.9+.12*fbm(p.x*3,y*.8,p.z*3))*lerp(.8,1,ss(-.6,.5,n.y+.4))}});
  const arms=new Bag('board'),nails=new Bag(null),TILE=6.4;
  const arm=(y,yaw,l,i)=>{const hh=.47+.03*sin(i*2.1),sh=new T.Shape(),o=[[.12,-hh],[l-.55,-hh-.02],[l+.2,.02],[l-.55,hh+.02],[.12,hh-.03]],N=26,pp=[];
   for(let e=0;e<o.length;e++){const a=o[e],b=o[(e+1)%o.length];for(let j=0;j<N;j++){const t=j/N,x=lerp(a[0],b[0],t),yy=lerp(a[1],b[1],t),nx=b[1]-a[1],ny=a[0]-b[0],q=hypot(nx,ny)||1,d=.022*fbm(x*3.1+i*9,yy*3.1,i)+(e==4?.05*max(0,fbm(yy*6,i*3,1)):0);pp.push([x+nx/q*d,yy+ny/q*d])}}
   sh.moveTo(...pp[0]);for(const p of pp.slice(1))sh.lineTo(...p);const g=new T.ExtrudeGeometry(sh,{depth:.13,bevelEnabled:true,bevelSize:.022,bevelThickness:.022,bevelSegments:2,curveSegments:1,steps:1});g.translate(0,0,-.065);
   const m=new T.Matrix4().makeRotationY(-yaw*PI/180).multiply(new T.Matrix4().makeRotationZ((i%2?-1:1)*(.03+.02*i))).setPosition(.1*sin(y*.33+.4)-.035,y,.04*sin(y*.5+2));m.multiply(new T.Matrix4().makeTranslation(.12,0,.36*(i%2?-1:1)*0+.0));
   const off=[.07,.33,.61,.84][i];
   arms.add(g,{uv:(p,n)=>abs(n.z)>.5?[p.y/TILE+off,p.x/TILE+i*.23]:[(p.z*1.4+p.y)/TILE+off,p.x/TILE+i*.23],c:(p,n)=>(.86+.14*fbm(p.x*2,p.y*5,i))*lerp(.7,1,ss(-.5,-.3,p.y))*lerp(1,.78,ss(l-.5,l+.2,p.x))*(abs(n.z)>.5?1:.74),bend:p=>{p.z+=.05*sin(p.x*1.1+i)*(p.x/l)**2+.3+.012*sin(p.y*7+i)}},m);
   for(const yy of[-.22,.2]){const hd=new T.SphereGeometry(.035,7,4,0,2*PI,0,PI/2);hd.rotateX(-PI/2);hd.scale(1,1,.6);nails.add(hd,{c:.9},m.clone().multiply(new T.Matrix4().makeTranslation(.34+.03*yy,yy,.3-.068)));const h2=hd.clone();h2.rotateY(PI);nails.add(h2,{c:.9},m.clone().multiply(new T.Matrix4().makeTranslation(.34+.03*yy,yy,.3+.068+.13-.13)))}};
  arm(7.6,20,3.6,0);arm(6.4,-35,3.2,1);arm(5.2,100,3.4,2);arm(4,200,3,3);
  mk('real_signpost',9.9,[['post',post.geo(),{}],['arms',arms.geo(),{}],['nails',nails.geo(),{mat:'CorrodedMetal',color:'#2b2623',shadow:false}]])}

 // ── firewood ──
 { const L=1.8,R=.6,A1=1.75,rr=(x,a)=>R*(1+.045*fbm(x*1.2,a*3,2)+.03*abs(sin(a*17+x*1.3)))*(1-.12*ss(.8,1,abs(x)/(L/2))*abs(vn(a*5,x,3))),bark=new Bag('oak'),wood=new Bag('beam'),Z0=-R*.45;
  bark.grid((u,v)=>{const x=(u-.5)*L,a=v*A1,r=rr(x,a);return[x,r*sin(a),r*cos(a)+Z0]},22,16,{uv:(u,v)=>[v*A1*R/2.2,u*L/2.2],c:(u,v,p,n)=>lerp(.55,1,ss(0,.3,p.y))*(.85+.2*vn(u*9,v*7,1))});
  for(const a of[0,A1])wood.grid((u,v)=>{const x=(u-.5)*L,r=v*rr(x,a),d=(.028*fbm(x*.9,r*9,a+4)+.012*vn(x*3,r*30,a))*sin(PI*v)**.5*(a?1:0);return[x,r*sin(a)+d*cos(a),r*cos(a)-d*sin(a)+Z0]},22,8,{uv:(u,v)=>[v*R/2.4+a,u*L/2.4+a*.3],c:(u,v,p)=>(a?1.25:.6)*(.85+.2*fbm(u*4,v*9,a))});
  for(const e of[-1,1])wood.grid((u,v)=>{const a=v*A1,r=u*rr(e*L/2,a);return[e*(L/2+.02*sin(a*3+e)-.03*u),r*sin(a),r*cos(a)+Z0]},6,10,{uv:(u,v)=>[u*.25+.5,v*.25+e*.2],c:(u,v)=>1.1+.14*vn(u*8,v*8,e)});
  mk('real_billet',.62,[['bark',bark.geo(),{shadow:false}],['wood',wood.geo(),{color:'#ffe6bd',shadow:false}]])}
 { const B=new Bag('beam');B.grid((u,v)=>{const y=u*5.03,a=v*2*PI,r=lerp(.09,.065,u)*(1+.08*vn(y*2,a,1))*(1+.35*exp(-((y-1.7)**2)/.01)*max(0,cos(a-1))+.3*exp(-((y-3.6)**2)/.012)*max(0,cos(a+2)))*(u>.992?.3:1);return[cos(a)*r+.05*sin(y*1.1)-.0,y,sin(a)*r+.035*sin(y*.8+1)]},44,8,{uv:(u,v)=>[v*.35,u*5/2.6],c:(u,v,p,n)=>.85+.15*vn(u*30,v*3,2)});mk('real_pole',5,[['pole',B.geo(),{color:'#c4ae8e',shadow:false}]])}
 // ── the fire: charcoal, live coals, one low flame ──
 { let sd=7;const R=()=>{sd=(sd*16807)%2147483647;return sd/2147483647},coal=new Wild(null,'stone'),hot=new Wild(null,'stone');
  for(let i=0;i<34;i++){const a=R()*6.28,d=sqrt(R())*.95,s=.16+R()*.2,B=i%4==0?hot:coal,k=.75+R()*.4;B.scan('pebble_'+'abcdefg'[floor(R()*7)],{at:V(cos(a)*d,.02+R()*.12+(i%4==0?.06:0),sin(a)*d),yaw:R()*6.28,s:[s,s*(1+R()*.6),s],c:i%4==0?(p,n)=>k*lerp(.55,1.15,ss(-.4,.8,n.y)):(p,n)=>.1+.1*R()})}
  const hg=hot.geo();delete hg.userData.skin;hg.deleteAttribute('uv');
  const fb=new Bag(null);for(const[x,z,h,w]of[[0,0,.4,.1],[.16,.1,.26,.07],[-.14,.12,.22,.06],[.04,-.17,.2,.06]])fb.grid((u,v)=>{const a=v*2*PI,r=w*sin(PI*u**.55)*(1-.5*u)*(1+.25*sin(a*2+x*9));return[x+cos(a)*r+.04*u*sin(x*20+1),.12+u*h,z+sin(a)*r*.8+.03*sin(u*5+z*9)]},7,8);const fl=fb.geo();
  mk('real_embers',.76,[['coal',coal.geo(),{mat:'Slate',shadow:false}],['ember',hg,{mat:'Neon',color:'#ff6a1c',shadow:false,ao:false}],['flame',fl,{color:'#ff7a1c',mat:'Neon',slot:'flame',shape:'Ball',shadow:false,ao:false}]])}
 // ── where we sleep: patched canvas over a ridge pole (ridge along x at y 2.6, z 0; the sheet comes to the ground at z 2.5; a short flap to the front) ──
 { const W=4.3,B=new Bag('canvas'),pt=(u,v)=>{const x=(u-.5)*W,ux=abs(u-.5)*2;let y,z;
    if(v<.1){const t=1-v/.1;y=2.66-t*.34-.05*sin(u*13)*t;z=-.06-t*.1-.04*sin(u*9+1)*t}else{const t=(v-.1)/.9;y=lerp(2.6,.05,t)-.2*sin(PI*t)*(1-.55*ux**2)+.13*t**3*sin(PI*u*3)**2;z=t*2.5}
    const w=.03*fbm(x*1.6,v*7,1)+.02*sin(x*5+v*9)*sin(PI*v);return[x+.03*sin(v*8+u*3),y+w+.05*(1-sin(PI*u)**.4)*sin(PI*min(1,v*1.2)),z+w*.5]};
  const patch=(u,v)=>{const a=ss(.02,0,max(abs(u-.36)-.13,abs(v-.42)-.11)),b=ss(.02,0,max(abs(u-.7)-.1,abs(v-.74)-.14));return 1-.2*a-.14*b};
  B.grid(pt,34,40,{uv:(u,v)=>[u*W/2.4,v*3.6/2.4],c:(u,v,p,n)=>patch(u,v)*(.85+.15*fbm(u*5,v*5,3))*lerp(.8,1,ss(0,.6,p.y))});
  B.grid((u,v)=>{const p=pt(u,v);return[p[0],p[1]-.012,p[2]]},34,40,{flip:true,uv:(u,v)=>[u*W/2.4,v*3.6/2.4],c:(u,v)=>.5*patch(u,v)});
  mk('real_leanto',2.7,[['canvas',B.geo(),{mat:'Fabric',color:'#cdbd9a'}]])}
 { const roll=new Bag('canvas'),sheet=new Bag('canvas'),L=2.7,R0=.33;
  roll.grid((u,v)=>{const x=(u-.5)*L,a=v*2*PI,strap=exp(-((abs(x)-.8)**2)/.004),r=R0*(1+.05*fbm(x*2,a*2,5)-.1*strap+.06*ss(.2,.0,v)*1)*(1-.5*ss(.94,1,abs(u-.5)*2)**2);return[x,R0*.92+sin(a)*r*.92,cos(a)*r*1.06]},40,18,{uv:(u,v)=>[u*L/1.6,v*2.1/1.6],c:(u,v,p,n)=>{const x=(u-.5)*L;return lerp(.5,1,ss(0,.3,p.y))*(1-.45*exp(-((abs(x)-.8)**2)/.004))*(.88+.12*fbm(u*7,v*7,1))}});
  for(const e of[-1,1])roll.grid((u,v)=>{const a=v*2*PI,r=u*R0*.94;return[e*(L/2-.02+.035*sin(u*26-a)*u-.05*(1-u)),R0*.92+sin(a)*r*.92,cos(a)*r*1.06]},10,18,{uv:(u,v)=>[u*.3,v*.3],c:(u,v)=>.55+.3*(.5+.5*sin(u*26-v*6.28))});
  sheet.grid((u,v)=>{const x=(u-.5)*3.5,z=(v-.5)*2.3,edge=max(abs(u-.5),abs(v-.5))*2;return[x+.04*sin(z*3),.03+.035*(fbm(x*1.4,z*1.4,2)+1)+.05*ss(.85,1,edge)*max(0,vn(x*2,z*2,7)),z+.05*sin(x*2)]},28,20,{uv:(u,v)=>[u*3.5/2.4,v*2.3/2.4],c:(u,v,p)=>.8+.2*fbm(u*6,v*6,9)});
  mk('real_bedroll',.66,[['roll',roll.geo(),{mat:'Fabric',color:'#8f7460',shadow:false}],['sheet',sheet.geo(),{mat:'Fabric',color:'#7c705c',shadow:false}]])}

 // it stands on its own weight: a flat seat with two sewn corners, the belly low, the cloth above it slack and lying in folds, the neck tied and fallen over to one side
 { const B=new Bag('jute'),cord=new Bag(null),TIE=.74,mix=(x,p)=>{for(let i=1;i<p.length;i++)if(x<=p[i][0]){const a=p[i-1],b=p[i],k=(x-a[0])/(b[0]-a[0]);return lerp(a[1],b[1],k*k*(3-2*k))}return p[p.length-1][1]};
  const f=(u,v)=>{const q=v*2*PI,cx=cos(q),sz=sin(q);if(u<.09){const p=body(0,q),k=(u/.09)**.6;return[p[0]*k,.015+.05*k**6,p[2]*k]}return body((u-.09)/.91,q);function body(t,q){
    const c=cos(q),s=sin(q),sq=lerp(1,1/(c**4+s**4)**.25,.8*(1-ss(.05,.6,t))),ear=.14*exp(-(((t-.03)/.07)**2))*max(0,abs(c)-.8)/.2;
    let r=mix(t,[[0,.8],[.1,.86],[.34,.8],[.55,.62],[TIE-.03,.21],[TIE+.02,.19],[.86,.36],[1,.47]]);
    const slack=ss(.12,.4,t)*(1-ss(.6,.72,t)),fold=sin(t*19+5*fbm(c*1.1,s*1.1,4)+2.2*sin(q+.8)),pleat=ss(.42,.7,t);
    r*=1+.05*slack*(1-abs(fold)*1.7)*ss(-.35,.5,fbm(c*1.9,t*2.3,s*1.9+6))+.05*fbm(c*1.7+3,t*3,s*1.7)+pleat*(.07+.1*ss(.78,1,t))*sin(q*9+1.4*sin(q*2))+.03*sin(q*2+t*4);
    const lean=ss(.4,1,t);return[c*r*sq*1.04+ear*(c<0?-1:1)+.34*lean**1.3,.05+t*1.72*(1-.07*sin(q+.6)*ss(.1,.6,t))-.16*lean*lean*(1+.6*c)+.03*slack*fold,s*r*sq*.8+.07*lean]}};
  B.grid(f,64,48,{uv:(u,v)=>[v*3.2,u*1.9],c:(u,v,p,n)=>{const t=(u-.09)/.91;return lerp(.42,1,ss(0,.45,p.y))*lerp(.62,1,ss(-.7,.35,n.y))*(1-.5*exp(-((t-TIE)**2)/.0016))*(.86+.16*fbm(u*9,v*7,1))}});
  B.grid((u,v)=>{const p=f(.8+u*.2,v),m=f(1,.25),o=f(1,.75),cx=(m[0]+o[0])/2,cz=(m[2]+o[2])/2,k=.93;return[lerp(cx,p[0],k),p[1]-.004,lerp(cz,p[2],k)]},6,48,{flip:true,uv:(u,v)=>[v*3.2,u*.4],c:.35});
  for(const h of[0,.022,-.024]){const at=v=>V(...f(.09+.91*(TIE+h),v));cord.grid((u,v)=>{const p=at(u),m=at(u+.5).add(p).multiplyScalar(.5),d=p.clone().sub(m).normalize(),a=v*2*PI;return[p.x+d.x*(.012+cos(a)*.022),p.y+sin(a)*.022,p.z+d.z*(.012+cos(a)*.022)]},30,6,{c:(u,v)=>.8+.2*sin(u*150+v*6.28)})}
  mk('real_sack',1.8,[['cloth',B.geo(),{mat:'Fabric',color:'#b4aea0',shadow:false}],['cord',cord.geo(),{mat:'Fabric',color:'#6d5a42',shadow:false}]])}
 { const B=new Bag('canvas'),f=(u,v)=>{const pin=ss(0,.45,v);return[(u-.5)*(1-.16*v*sin(PI*u)-.06*v)+.03*sin(v*4),-v*(1+.1*sin(u*4.2+.7))-.13*sin(PI*u)*(1-v*.6)+.03*sin(u*11)*v,(.1*sin(u*8.5+1)+.05*sin(u*17+v*2))*pin+.03*fbm(u*3,v*3,1)]};
  B.grid(f,16,14,{uv:(u,v)=>[u/1.4,v/1.4],c:(u,v,p,n)=>.82+.18*sin(u*8.5+1)*ss(0,.5,v)});B.grid((u,v)=>{const p=f(u,v);return[p[0],p[1],p[2]+.012]},16,14,{flip:true,uv:(u,v)=>[u/1.4,v/1.4],c:.7});
  mk('real_cloth',1.05,[['cloth',B.geo(),{mat:'Fabric',color:'#d8ccb0',slot:'cloth',shadow:false}]])}
 // ── the milestone ──
 { const B=new Bag('lichen'),Y0=-.6,Y1=2.55,W=.74,TH=.3;
  B.grid((u,v)=>{const y=lerp(Y0,Y1,u),a=v*2*PI,c=cos(a),s=sin(a),arch=y>1.8?sqrt(max(.0004,1-((y-1.8)/(Y1-1.8))**2)):1,ex=.34,x=(c<0?-1:1)*abs(c)**ex*W*arch,z=Math.sign(s)*abs(s)**ex*TH*lerp(1,.8,ss(1.8,Y1,y))*(arch**.35);
   const d=.03*fbm(x*2.2,y*2.2,z*4)+.05*max(0,fbm(x*1.3+5,y*1.3,z*2+3)-.25)*-1;const k=1+d/max(.2,hypot(x,z));return[x*k+.02*sin(y*2),y,z*k+(y-1)*.03]},60,56,
   {uv:(u,v,p)=>{const a=v*2*PI,face=abs(sin(a))>abs(cos(a))*.42;return face?[p.x/2.6+.5+(sin(a)<0?.37:0),p.y/2.6+.1]:[p.z/2.6+.2,p.y/2.6+.1]},c:(u,v,p,n)=>lerp(.55,1,ss(-.1,.9,p.y))*(.9+.14*fbm(p.x*3,p.y*3,p.z*3))*lerp(.8,1,ss(-.7,.3,n.y+.5))});
  mk('real_milestone',2.55,[['stone',B.geo(),{mat:'Slate'}]])}
 return out};
