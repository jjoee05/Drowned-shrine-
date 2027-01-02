// THE GUILD HALL'S OWN THINGS (owner: day; world/Hall.luau, talk/11_GUILD_HALL.md). Fronts look to -Z. Our own drawing, every one.
//   hall_shield_1..13  the thirteen makers of the Lane, in the order of Shared/DayMakers.LIST: a painted shield of planks with a gilt rim, and on it in gilt what that maker left behind. 3.7 wide, 4.5 high, origin in the middle of its back
//   hall_banner        a long banner with the Guild's crooked wand, hangs down 9.6 from its pole (the origin). Slot cloth
//   hall_cloth         the trading cloth on a table 5.2 x 3.4: lies on y = 0, hangs .95 down all round in folds, a gilt hem. Slot cloth
//   hall_case          a maker's glass case, 4.7 wide, 2.5 deep, 9.3 high, origin on the floor in the middle: walnut foot with a velvet bed (y 2.76), brass-edged glass to 8.5, a cornice with the lamp in it. Slot velvet
//   hall_gate          one leaf of the carriage door, 5.9 wide, 12.2 high, hinge at the origin, it reaches to -X; seen from both sides
//   hall_sand          the sand of the proving floor, 19.6 across: raked in rings, trodden in the middle, three scorch marks. Top at about y .1
//   hall_shield_14 (a lantern) under hall_veil (grey linen): Shared/HallHonour
//   hall_papers        what is nailed to the board: eleven sheets, curled, each with its nail. Middle at the origin, 8.4 wide, 5.4 high, back on z = 0
import {T,V,sin,cos,PI,abs,min,max,exp,sqrt,hypot,lerp,cl,ss,put,tube,lathe,extrude,merge,rbox} from '../lib/kit.mjs';import {noise} from './_nature.mjs';import {Bag} from './shop_real.mjs';
const N=noise;
const add=(B,g,c=1,s=.35)=>{g=g.index?g.toNonIndexed():g;g.computeVertexNormals();const P=g.attributes.position,M=g.attributes.normal,q=[];for(let i=0;i<P.count;i++){const p=V(P.getX(i),P.getY(i),P.getZ(i)),n=V(M.getX(i),M.getY(i),M.getZ(i)),a=[abs(n.x),abs(n.y),abs(n.z)],k=typeof c=='function'?c(p,n):c*lerp(.72,1.1,ss(-.6,.8,n.y*.6-n.z*.5));q.push([p,n,...(a[2]>=a[0]&&a[2]>=a[1]?[p.x*s,p.y*s]:a[0]>=a[1]?[p.z*s,p.y*s]:[p.x*s,p.z*s]),k])}for(let i=0;i<q.length;i+=3)B.tri(q[i],q[i+1],q[i+2]);return B};
const HW=u=>1.78*(u<.34?1:max(0,1-((u-.34)/.66)**2.1)**.72),H=4.4,TOP=2.15;
const bow=(x,w=1.78)=>-.16-.36*(1-min(1,(x/w)**2)); // how far the face stands out
const glove=(s,mir=1,o={})=>{const P=[[-.34,-1],[.3,-1],[.27,-.62],[.34,-.35],[.62,-.18],[.74,.12],[.64,.2],[.46,0],[.36,.02],[.4,.62],[.3,.7],[.2,.64],[.17,.16],[.13,.16],[.14,.84],[.03,.92],[-.07,.84],[-.07,.16],[-.11,.16],[-.14,.74],[-.24,.8],[-.33,.72],[-.31,.12],[-.35,.1],[-.42,.46],[-.52,.5],[-.58,.42],[-.52,-.05],[-.44,-.4],[-.36,-.62]].map(p=>[p[0]*s*mir,p[1]*s]);return extrude(mir<0?P.reverse():P,.1,.035)};
const CH=[
 ()=>[tube([[-.42,1.25,0],[-.42,.2,0],[-.3,-.12,0],[0,-.28,0],[.3,-.12,0],[.42,.2,0],[.42,1.25,0]],.1,34,8),tube([[0,-.28,0],[0,-1.05,0]],.095,6,8),put(new T.SphereGeometry(.17,12,9),0,-1.15,0)],
 ()=>[put(extrude([[-.24,0],[.24,0],[.2,1.25],[-.2,1.5]],.09,.03),.1,-.05,0,0,0,-.5),put(lathe([[0,-1.15],[.2,-1.1],[.24,-.8],[.15,-.35],[.19,-.1],[.17,.02],[0,.02]],14),.1,-.05,0,0,0,-.5)],
 ()=>{const o=[tube([[-1,.72,0],[-.5,.84,0],[0,.8,0],[.5,.84,0],[1,.72,0]],.065,24,7),tube([[0,1.2,0],[0,-.95,0]],.07,6,8),put(new T.SphereGeometry(.12,10,8),0,1.22,0),put(extrude([[-.5,-1.15],[.5,-1.15],[.2,-.92],[-.2,-.92]],.14,.03),0,0,0)];for(const s of[-1,1]){for(const d of[-.34,.34])o.push(tube([[s*1,.72,0],[s*1+d,-.1,-.04]],.022,4,5));o.push(put(lathe([[0,-.34],[.2,-.3],[.4,-.12],[.42,-.08],[.36,-.1],[0,-.2]],18),s*1,0,-.05))}return o},
 ()=>[-1,1].map(s=>put(new T.TorusGeometry(.5,.075,8,30),s*.62,0,0)).concat([tube([[-.16,.16,0],[0,.3,0],[.16,.16,0]],.06,10,7),tube([[-1.1,.1,0],[-1.28,.34,.02],[-1.2,.62,.06]],.05,10,6),tube([[1.1,.1,0],[1.28,.34,.02],[1.2,.62,.06]],.05,10,6)]),
 ()=>{const leaf=[[0,0],[.16,.14],[.2,.34],[.1,.56],[0,.72],[-.1,.56],[-.2,.34],[-.16,.14]];return[tube([[-.5,-1.3,0],[-.3,-.7,0],[.25,-.25,0],[.3,.1,0],[-.2,.42,0],[-.1,.85,0],[.35,1.3,0]],.095,40,7),put(extrude(leaf,.05,.03),.28,-.2,0,0,0,-1.2),put(extrude(leaf,.05,.03),-.2,.45,0,0,0,1.1),put(extrude(leaf,.05,.03),.02,1,0,0,0,-1),tube([[-.28,-.66,0],[-.6,-.4,0]],.05,5,6)]},
 ()=>[put(glove(.92,1),.38,.12,.02,0,0,-.28),put(glove(.92,-1),-.38,-.02,-.07,0,0,.28)],
 ()=>[put(new T.BoxGeometry(1.5,.78,.3,1,1,1),0,.62,0,0,0,-.35),put(lathe([[0,-1.9],[.15,-1.85],[.17,-1.5],[.1,-.6],[.12,.2],[0,.2]],12),.1,.5,0,0,0,-.35)],
 ()=>[lathe([[0,.72],[.28,.66],[.4,.4],[.46,-.2],[.62,-.6],[.86,-.84],[.84,-.92],[0,-.9]],26),put(new T.SphereGeometry(.17,12,9),0,-1.04,0),put(new T.TorusGeometry(.2,.07,7,18),0,.9,0)].map(g=>put(g,0,0,0,0,0,0,1,1,.45)),
 ()=>[[-.3,1.02],[.3,1.02],[0,1.48]].map(p=>put(new T.TorusGeometry(.27,.075,8,20),p[0],p[1]-.1,0)).concat([tube([[0,.72,0],[0,-1.3,0]],.09,8,8),put(new T.BoxGeometry(.52,.17,.14),.28,-1.18,0),put(new T.BoxGeometry(.36,.17,.14),.22,-.86,0),put(new T.TorusGeometry(.13,.05,6,14),0,.58,0,PI/2)]),
 ()=>[put(new T.TorusGeometry(.95,.1,8,40),0,.18,0,0,0,0,1,.82,1),put(extrude([[-.2,-.16],[.2,-.16],[.2,.16],[-.2,.16]],.1,.03),0,.98,-.03),put(new T.SphereGeometry(.3,16,12),0,-.88,-.04,0,0,0,1,1,.6),put(new T.TorusGeometry(.1,.04,6,12),0,-.56,-.04),put(new T.BoxGeometry(.34,.05,.1),0,-.95,-.2)],
 ()=>[0,1,2,3,4,5,6,7,8].map(i=>{const r=i/3|0,c=i%3;return put(lathe([[0,-.05],[.27,-.05],[.3,-.02],[.3,.03],[.25,.05],[.23,.03],[0,.03]],20),(c-1)*(.74-.06*r),.86-r*.78,0,-PI/2+.05*sin(i*2.3),0,0)}).concat([tube([[-.9,1.3,0],[-.74,.86,0],[0,.84,.02],[.74,.86,0]],.03,16,5)]),
 ()=>[put(glove(1.25,-1),0,.05,0),tube([[-.42,-1.02,-.06],[0,-.96,-.1],[.42,-1.02,-.06]],.06,10,6)],
 ()=>{const o=[put(lathe([[0,-1.5],[.17,-1.45],[.2,-1.2],[.12,-1.05],[.16,-.9],[.13,-.3],[.12,0],[0,0]],12),0,0,0,0,0,-.55),put(extrude([[-.15,0],[.16,.02],[.12,.5],[.15,.9],[.05,1.5],[-.08,1.42],[-.14,.8],[-.1,.4]],.2,.02),0,0,0,0,0,-.55)];for(let i=0;i<4;i++){const a=i*PI/4;o.push(tube([[.86-cos(a)*.34,1.32-sin(a)*.34,0],[.86+cos(a)*.34,1.32+sin(a)*.34,0]],.03,3,5))}return o},
 // the fourteenth: a lit lantern
 ()=>{const o=[put(new T.TorusGeometry(.2,.065,7,20),0,1.42,0),lathe([[0,1.2],[.12,1.16],[.2,1.02],[.62,.66],[.66,.58],[0,.58]],6),lathe([[0,-1.16],[.62,-1.16],[.66,-1.06],[.56,-.94],[0,-.94]],6),lathe([[0,-.9],[.16,-.86],[.3,-.5],[.27,-.2],[.13,.12],[.05,.42],[0,.5]],12)];for(const s of[-1,1]){o.push(tube([[s*.56,-.96,0],[s*.6,-.2,.0],[s*.56,.6,0]],.06,10,6));for(const a of[-.5,0,.5])o.push(tube([[s*(.86+.1*abs(a)),a*1.05-.15,0],[s*(1.2-.08*abs(a)),a*1.5-.15,.05]],.045,4,6))}return o.map(g=>put(g,0,0,0,0,0,0,1,1,.6))},
];
const FIELD=['#8f2f2c','#3c6b50','#2f4a7c','#a8742c','#6a3a68','#2f6a70','#9a4a26','#4a6a34','#3c3f86','#5c4636','#8a2a48','#66702e','#27375f','#5a1a20'];
import {lighter} from './_light.mjs';import strawMan from './straw_man.mjs';import coach from './day_coach.mjs';
export default k=>{const out=[];
 const mk=(name,h,pieces)=>{const m=k.model(name,{height:+h.toFixed(2),pack:'hall'});m.bone('Root',null,[0,0,0]);for(const[id,g,o]of pieces)m.piece(id,'Root',g.geo?g.geo():g,{shape:'Block',mat:'Wood',color:'#ffffff',...o});out.push(m)};
 CH.forEach((ch,i)=>{const f=new Bag('board'),r=new Bag(null),c=new Bag(null),sd=i*3.7;
  const P=(u,q)=>{const v=q*2-1,w=HW(u),x=w*v,pl=abs(((x+1.8)/.9)%1-.5)*2;return[x,TOP-u*H+.1*(u<.02?(abs(v)**2-.4):0),bow(x)+.035*ss(.9,1,pl)+.012*N(x*2+sd,u*9,1)]};
  f.grid(P,20,20,{uv:(u,q)=>[u*1.6+i*.13,(HW(u)*(q*2-1)+1.8)*.16+i*.21],c:(u,q)=>{const v=q*2-1,x=HW(u)*v,pl=abs(((x+1.8)/.9)%1-.5)*2;return lerp(1.25,.8,ss(.7,1,abs(v)))*(1-.55*ss(.93,1,pl))*(.86+.2*N(x*1.3+sd,u*5,2))*lerp(.8,1.1,ss(-.6,.3,N(x*4+sd,u*17,5)))}});
  const edge=t=>{ // once round: down the left, up the right, across the top
   if(t<.4){const u=t/.4;return[HW(u),TOP-u*H]}if(t<.8){const u=1-(t-.4)/.4;return[-HW(u),TOP-u*H]}const q=(t-.8)/.2;return[lerp(-HW(0),HW(0),q),TOP+.1*((2*q-1)**2-.4)]};
  r.grid((u,v)=>{const p=edge(u%1),q=edge((u+.004)%1),d=hypot(q[0]-p[0],q[1]-p[1])||1,nx=(q[1]-p[1])/d,ny=-(q[0]-p[0])/d,a=v*2*PI;return[p[0]+nx*cos(a)*.11,p[1]+ny*cos(a)*.11,bow(p[0])*.6-.02+sin(a)*.2-.06]},56,6,{uv:(u,v)=>[u*7,v*.3],c:(u,v)=>.9+.25*N(u*60,v*3,sd)});
  for(let j=0;j<12;j++){const p=edge((j+.4)/12);add(r,put(new T.SphereGeometry(.085,8,5),p[0],p[1],bow(p[0])*.6-.25))}
  for(const g of ch())add(c,put(g,0,.28,bow(0)-.1,0,0,0,1,1,1),(p,n)=>lerp(.62,1.25,ss(-.7,.8,n.y*.5-n.z*.6))*(.9+.18*N(p.x*5,p.y*5,sd)));
  mk('hall_shield_'+(i+1),4.5,[['field',f,{color:FIELD[i],slot:'field'}],['rim',r,{mat:'SmoothPlastic',color:'#a87a38',shadow:false}],['charge',c,{mat:'SmoothPlastic',color:'#e0ac50',slot:'charge',shadow:false}]])});
 { const c=new Bag('room_velvet'),g=new Bag(null),p=new Bag('beam'),W=3.3,L=9.4,fold=(u,v)=>(.05+.17*u)*sin(v*19+1.3*sin(v*5+2)+u*1.6)+.08*u*N(v*3,u*4,1);
  const at=(u,v)=>{const x=(v-.5)*W*(1-.06*sin(PI*u)),tail=1.5*(1-abs(v*2-1)**.9);return[x,-.1-u*(L-tail),fold(u,v)-.05]};
  for(const s of[0,1])c.grid((u,v)=>{const q=at(u,v);return s?[q[0],q[1],q[2]+.03]:q},s?7:12,s?18:22,{flip:!!s,uv:(u,v)=>[v*1.6,u*4.4],c:(u,v)=>lerp(.55,1.1,ss(-.18,.18,-fold(u,v)))*(s?.5:1)*lerp(.9,1,u)});
  const em=(pts,r)=>g.grid((a,b)=>{const q=a*(pts.length-1),i=min(pts.length-2,q|0),t=q-i,x=lerp(pts[i][0],pts[i+1][0],t),y=lerp(pts[i][1],pts[i+1][1],t),u=cl((-y-.1)/8.4),v=x/W+.5,w=b*2*PI;return[x+cos(w)*r,y+.02*cos(w),fold(u,v)-.085+sin(w)*.03]},(pts.length-1)*4,4,{uv:(a,b)=>[a*3,b*.2]});
  em([[.5,-6.3],[.3,-5.5],[-.15,-4.9],[-.1,-4.3],[.35,-3.8],[.2,-3.1],[-.35,-2.4]],.12);for(let i=0;i<4;i++){const a=i*PI/4+.2;em([[-.45-cos(a)*.62,-1.75-sin(a)*.62],[-.45+cos(a)*.62,-1.75+sin(a)*.62]],.045)}
  for(const s of[-1,1])em([[s*1.45,-.2],[s*1.42,-3],[s*1.42,-6],[s*1.45,-7.6]],.05);
  p.grid((u,v)=>{const a=v*2*PI;return[lerp(-2,2,u),.02+.09*cos(a),.09*sin(a)]},6,9,{uv:(u,v)=>[u*1.2,v*.2]});for(const s of[-1,1])add(g,put(new T.SphereGeometry(.17,12,9),s*2.1,.02,0));
  mk('hall_banner',9.6,[['cloth',c,{mat:'Fabric',color:'#5a2233',slot:'cloth'}],['gilt',g,{mat:'SmoothPlastic',color:'#cf9c48',shadow:false}],['pole',p,{color:'#a58a70',shadow:false}]])}
 { const c=new Bag(null),g=new Bag(null),X=2.62,Z=1.72,D=.95;
  c.grid((u,v)=>{const x=(u-.5)*2*X,z=(v-.5)*2*Z;return[x,.03+.012*N(x*2,z*2,3)+.02*exp(-(((x-.7+z*.4)/.12)**2)),z]},30,22,{flip:true,uv:(u,v)=>[u*2.6,v*1.7],c:(u,v)=>.95+.12*N(u*6,v*5,1)});
  const per=t=>{const w=2*X,d=2*Z,l=2*(w+d),s=((t%1)+1)%1*l;if(s<w)return[-X+s,-Z,0,-1];if(s<w+d)return[X,-Z+s-w,1,0];if(s<2*w+d)return[X-(s-w-d),Z,0,1];return[-X,Z-(s-2*w-d),-1,0]};
  const skirt=(u,v)=>{const q=per(v),c0=min(abs(abs(q[0])-X)+abs(abs(q[1])-Z),1),k=1-ss(0,.5,c0),f=(.03+.12*u)*sin(v*150+2*sin(v*31))*(1-k*.4)+.26*k*u,nx=q[2]+k*Math.sign(q[0])*.7*(1-abs(q[2])),nz=q[3]+k*Math.sign(q[1])*.7*(1-abs(q[3]));return[q[0]+nx*(f+.03),.035-u*D*(1+.05*sin(v*40)+.14*k),q[1]+nz*(f+.03)]};
  c.grid(skirt,7,190,{uv:(u,v)=>[v*8.5,u*.5],c:(u,v)=>lerp(.6,1.1,.5+.5*sin(v*150+2*sin(v*31)))});
  g.grid((u,v)=>{const p=skirt(1,u),b=v*2*PI;return[p[0]+.03*cos(b),p[1]+.05*sin(b),p[2]+.03*cos(b)]},190,5,{uv:(u,v)=>[u*20,v*.1]});
  mk('hall_cloth',1,[['cloth',c,{mat:'Fabric',color:'#1f4435',slot:'cloth'}],['hem',g,{mat:'SmoothPlastic',color:'#c4923f',shadow:false}]])}
 { const p=new Bag(null),n=new Bag(null),S=[[-3.4,1.3,1.5,2,.05],[-1.7,1.5,1.3,1.7,-.06],[.1,1.2,1.7,2.3,.02],[2,1.45,1.3,1.6,.07],[3.5,1.2,1.3,2,-.04],[-3.3,-1.2,1.6,2,-.05],[-1.5,-.9,1.4,1.9,.04],[.3,-1.45,1.5,1.7,-.03],[1.9,-.75,1.2,1.5,.09],[3.4,-1.35,1.5,2,.03],[-2.4,.25,1,1.1,.12]];
  S.forEach(([x,y,w,h,a],i)=>{const f=(u,v)=>{const X=(v-.5)*w,Y=(.5-u)*h,lift=.035+.02*i%3*.01+.16*ss(.55,1,u)**2*(.4+.6*abs(sin(i*1.7)))+.1*ss(.7,1,abs(v*2-1))*ss(.4,1,u)*abs(sin(i*2.9+1));return[x+X*cos(a)-Y*sin(a),y+X*sin(a)+Y*cos(a),-lift-.01*(i%3)]};
   for(const s of[0,1])p.grid((u,v)=>{const q=f(u,v);return s?[q[0],q[1],q[2]+.012]:q},6,5,{flip:!s,c:(u,v)=>(s?.5:1)*(.9+.14*N(u*4+i,v*4,2))*lerp(.8,1,ss(0,.12,min(u,v,1-u,1-v)))*[1,.9,1.05,.84][i%4]});
   add(n,put(new T.SphereGeometry(.06,8,6),x-sin(a)*(h/2-.16),y+(h/2-.16)*cos(a),-.1))});
  mk('hall_papers',5.4,[['sheets',p,{mat:'Fabric',color:'#cdb98c',shadow:false}],['nails',n,{mat:'Metal',color:'#2c2825',shadow:false}]])}
 { const w=new Bag('room_walnut'),v=new Bag('room_velvet'),b=new Bag('room_brass'),g=new Bag(null),W=4.6,D=2.3,bx=(B,x,y,z,X,Y,Z,r=.04,c=1)=>add(B,put(r>=.05?rbox(X,Y,Z,r,1):new T.BoxGeometry(X,Y,Z),x,y,z),c);
  bx(w,0,.17,0,W+.25,.34,D+.25,.06,.8);bx(w,0,1.45,0,W-.12,2.3,D-.12,.04,.82);bx(w,0,2.55,0,W+.16,.26,D+.16,.07);
  for(const z of[-1,1]){for(const x of[-1,0,1]){bx(w,x*1.5,1.45,z*(D/2-.05),1.18,.1+1.55,.06,.02,.62);for(const e of[-1,1]){bx(w,x*1.5+e*.62,1.45,z*(D/2-.02),.1,1.85,.1,.03);bx(w,x*1.5,1.45+e*.87,z*(D/2-.02),1.34,.1,.1,.03)}}}
  for(const x of[-1,1])for(const e of[-1,1]){bx(w,x*(W/2-.02),1.45+e*.87,0,.1,.1,1.7,.03);bx(w,x*(W/2-.02),1.45,e*.85,.1,1.85,.1,.03)}
  v.grid((u,q)=>{const x=(u-.5)*(W-.3),z=(q-.5)*(D-.3),e=min(1,min(.5-abs(u-.5),.5-abs(q-.5))*9);return[x,2.68+.09*sqrt(max(0,e))+.012*N(x*2,z*2,4),z]},14,8,{flip:true,uv:(u,q)=>[u*2.2,q*1.1],c:(u,q)=>.8+.3*ss(0,.1,min(.5-abs(u-.5),.5-abs(q-.5)))});
  // the back: one flat dark cloth pulled tight, a shade lighter behind the wand, so that the wand is what one sees
  const k2=new Bag(null);k2.grid((u,q)=>[(u-.5)*(W-.16),lerp(2.7,8.45,q),D/2-.13],8,8,{flip:true,c:(u,q)=>lerp(1,.55,ss(.1,.62,hypot((u-.5)*.9,q-.3)))});add(w,put(rbox(W-.1,5.9,.07,.02,1),0,5.6,D/2-.06));
  const H0=2.68,H1=8.5,X=W/2-.05,Z=D/2-.05;for(const x of[-X,X])for(const z of[-Z,Z])bx(b,x,(H0+H1)/2,z,.1,H1-H0,.1,.03);for(const y of[H0+.04,H1-.05]){for(const z of[-Z,Z])bx(b,0,y,z,W,.1,.1,.03);for(const x of[-X,X])bx(b,x,y,0,.1,.1,D,.03)}for(const x of[-X,X])for(const z of[-Z,Z])add(b,put(new T.SphereGeometry(.1,8,6),x,H1+.72,z));
  g.grid((u,q)=>[(u-.5)*(W-.16),lerp(H0+.05,H1-.08,q),-Z],1,1,{flip:true});for(const x of[-X,X])g.grid((u,q)=>[x,lerp(H0+.05,H1-.08,q),(u-.5)*(D-.16)],1,1,{flip:x>0});
  bx(w,0,H1+.14,0,W+.1,.28,D+.1,.05);bx(w,0,H1+.38,0,W+.36,.22,D+.36,.08);bx(w,0,H1+.56,0,W+.1,.16,D+.1,.05);
  mk('hall_case',9.3,[['wood',w,{color:'#c9a07a'}],['velvet',v,{mat:'Fabric',color:'#2a0f15',slot:'velvet',shadow:false}],['back',k2,{mat:'Fabric',color:'#0c100e',shadow:false,ao:false}],['brass',b,{mat:'Metal',color:'#e2b765',shadow:false}],['glass',g,{mat:'Glass',color:'#5d686c',trans:.93,refl:.05,shadow:false,ao:false}]])}
 { const w=new Bag('oak'),b=new Bag('iron'),W=5.85,H=12.2,bx=(B,x,y,z,X,Y,Z,r=.03,c=1)=>add(B,put(r==.035?rbox(X,Y,Z,r,1):new T.BoxGeometry(X,Y,Z),x,y,z),c,.22);
  let x=-.02;for(let i=0;i<7;i++){const q=.78+.1*sin(i*2.7),e=i==6?-W:x-q;bx(w,(x+e)/2,H/2+.05,.01*sin(i*4),x-e-.03,H-.1,.24,.035,.84+.16*sin(i*5.1));x=e}
  for(const y of[1.3,6.1,10.9])for(const z of[-1,1])bx(w,-W/2,y,z*.19,W-.1,.62,.16,.05,.8);for(const z of[-1,1])for(const k of[0,1]){const g=rbox(.5,5.3,.14,.04,1);add(w,put(g,-W/2,k?8.5:3.7,z*.18,0,0,z*0+(.83)),.78,.22)}
  for(const z of[-1,1])for(const y of[2.05,10.1]){for(let i=0;i<9;i++){const u=i/9,h=.44*(1-.5*u);bx(b,-.3-i*.56,y,z*.3,.57,h,.07,.02)}add(b,put(new T.TorusGeometry(.3,.08,6,16),-5.5,y,z*.3,0,0,0,1,1,.6));for(let i=0;i<6;i++)add(b,put(new T.SphereGeometry(.09,7,5),-.5-i*.86,y,z*.35));}
  for(const z of[-1,1])for(let i=0;i<7;i++)for(const y of[1.3,6.1,10.9])add(b,put(new T.SphereGeometry(.085,5,3),-.45-i*.82,y+.17*(i%2?1:-1),z*.28));
  for(const z of[-1,1]){add(b,put(new T.TorusGeometry(.42,.07,8,22),-5.15,5.1,z*.38,.18*z,0,0));add(b,put(rbox(.5,.7,.08,.03,1),-5.15,5.55,z*.3))}
  mk('hall_gate',12.2,[['boards',w,{color:'#8d6a4a'}],['iron',b,{mat:'Metal',color:'#6a6560',shadow:false}]])}
 { const s=new Bag('room_plaster'),R=9.8,foot=[];for(let i=0;i<46;i++){const a=i*2.399,r=1+5.6*((i*.618)%1)**.8,t=a*1.7;foot.push([cos(a)*r,sin(a)*r,cos(t),sin(t),i%2?1:-1])}const burn=[[3.1,-2.2,1.5],[-2.6,3.4,1.1],[-4.4,-3.1,.8]];
  const ht=(x,z)=>{const r=hypot(x,z),tr=1-ss(4.2,7.4,r);let y=.1+.035*sin(r*12.5+.9*N(x*.5,z*.5,1))*(1-tr*.85)*(1-ss(9.2,9.7,r))+.05*N(x*.55,z*.55,3)*tr+.03*N(x*1.9,z*1.9,5)*tr+.1*ss(8.9,9.7,r);
    for(const f of foot){const dx=x-f[0],dz=z-f[1];if(dx*dx+dz*dz>1)continue;const u=dx*f[2]+dz*f[3],v=-dx*f[3]+dz*f[2];const q=(u/.5)**2+(v/(.2+.04*u))**2;y+=-.075*exp(-q*q*1.2)+.03*exp(-(((q-1.6)/.6)**2))}
    for(const b of burn){const d=hypot(x-b[0],z-b[1])/b[2];y-=.06*exp(-d*d*1.5)}return y};
  const col=(x,z)=>{let c=.95+.14*N(x*.9,z*.9,2)+.1*N(x*4,z*4,6);const h=ht(x,z),e=(ht(x+.1,z+.06)-h)*3;c+=cl(-e,-.35,.35);for(const b of burn){const d=hypot(x-b[0],z-b[1])/b[2]*(1+.3*N(x*2.4,z*2.4,b[2]*9));c*=1-.78*exp(-d*d*1.3)}return c};
  s.grid((u,v)=>{const r=R*u**.72,a=v*2*PI;return[cos(a)*r,ht(cos(a)*r,sin(a)*r),sin(a)*r]},42,92,{flip:true,uv:(u,v)=>{const r=R*u**.72,a=v*2*PI;return[cos(a)*r*.22,sin(a)*r*.22]},c:(u,v,p)=>col(p.x,p.z)});
  mk('hall_sand',.3,[['sand',s,{mat:'Sand',color:'#b3966c',shadow:false}]])}
 // hall_lantern: the lantern on its chain, as lantern_hang (origin = top of the chain, 3 long), with a fifth of its corners: thirteen of them hang in the hall
 { const b=new Bag('iron'),g=new Bag(null),f=new Bag(null),w=new Bag(null),bx=(x,y,z,X,Y,Z,rz=0)=>add(b,put(new T.BoxGeometry(X,Y,Z),x,y,z,0,0,rz));
  for(let i=0;i<8;i++)add(b,put(new T.TorusGeometry(.075,.02,4,8),0,-.08-i*.13,0,0,i%2?PI/2:0,0,.8,1.25,1));
  add(b,put(new T.TorusGeometry(.14,.025,4,10),0,-1.2,0));add(b,put(new T.ConeGeometry(.6,.5,6,1,true),0,-1.55,0));add(b,put(new T.CylinderGeometry(.62,.62,.06,6),0,-1.82,0));add(b,put(new T.CylinderGeometry(.46,.4,.1,6),0,-2.84,0));add(b,put(new T.ConeGeometry(.14,.2,6),0,-2.97,0,PI,0,0));
  for(let i=0;i<6;i++){const a=i*PI/3;add(b,put(new T.BoxGeometry(.05,1,.05),sin(a)*.45,-2.32,cos(a)*.45,0,a,0))}for(const y of[-2.05,-2.55])add(b,put(new T.TorusGeometry(.45,.02,4,6),0,y,0,PI/2,0,PI/6));
  add(g,put(new T.CylinderGeometry(.43,.4,.94,6,1,true),0,-2.32,0),1);add(w,put(new T.CylinderGeometry(.1,.12,.42,8),0,-2.56,0),1);add(f,put(new T.SphereGeometry(.07,8,6),0,-2.24,0,0,0,0,1,1.9,1),1);
  mk('hall_lantern',3,[['iron',b,{mat:'Metal',color:'#5a544e'}],['glass',g,{mat:'Glass',color:'#ffdca0',trans:.72,shadow:false,ao:false}],['wax',w,{mat:'SmoothPlastic',color:'#e8d6b0',shadow:false}],['flame',f,{mat:'Neon',color:'#ffb14a',slot:'flame',shape:'Ball',shadow:false,ao:false}]])}
 out.push(lighter(k,strawMan,'straw_man','hall_straw_man',.5),lighter(k,coach,'day_coach','hall_coach',.55));
 // hall_fire: what burns on the two logs of the great hearth: nine tongues, every one a piece of its own so that client/HearthFire can let it leap. Origin on the coals, 5.6 wide, 1.4 deep, the tallest 3.6
 { const S=[[0,.1,3.6,.52,0],[-.75,-.12,2.9,.44,1.7],[.8,.05,3.05,.42,3.1],[-1.45,.14,2.1,.36,4.4],[1.5,-.1,2.3,.37,.8],[-2.15,-.05,1.35,.28,2.5],[2.2,.1,1.5,.29,5.2],[.38,-.32,1.9,.3,2.1],[-.42,.36,1.7,.28,3.9]];
  const lick=(B,x,z,h,w,ph,k)=>B.grid((u,v)=>{const q=v*h*k,a=u*2*PI,body=sin(PI*min(1,v*.86+.14))**.8*(1-v)**.35,r=w*k**.5*body*(1+.22*sin(a*2+v*6+ph)*v),sway=.34*w*sin(v*5.2+ph)*v+.5*w*sin(v*2.1+ph*1.7)*v*v;return[x+sway+cos(a)*r,q,z+sin(a)*r*.55+.25*w*cos(v*4.4+ph)*v]},12,14,{flip:true,c:(u,v)=>lerp(1.1,.5,ss(.25,1,v))});
  const P=[];S.forEach(([x,z,h,w,ph],i)=>{const a=new Bag(null),b=new Bag(null),c=new Bag(null);lick(a,x,z,h,w*1.35,ph,1);lick(b,x,z,h,w*.95,ph,.72);lick(c,x,z,h,w*.6,ph,.42);const o={mat:'Neon',shadow:false,ao:false,shape:'Ball'};
   P.push(['tongue'+(i+1),a,{...o,color:'#d8430f',trans:.48}],['inner'+(i+1),b,{...o,color:'#ff8420',trans:.3}]);if(i<5)P.push(['heart'+(i+1),c,{...o,color:'#ffc65c',trans:.12}])});
  const e=new Bag(null);for(let i=0;i<34;i++){const a=i*2.4,d=sqrt((i+.5)/34);add(e,put(new T.IcosahedronGeometry(.1+.07*abs(sin(i*3.3)),0),cos(a)*d*2.5,.03+.1*(1-d)+.05*sin(i*5),sin(a)*d*.6,i,i*2,0))}
  P.push(['coals',e,{mat:'Neon',color:'#c93a0e',trans:.1,shadow:false,ao:false}]);mk('hall_fire',3.6,P)}
 // hall_veil: what has hung over the fourteenth for fifteen years: grey linen on two nails, over the shape of a shield. Origin as the shield's, back on z = 0
 { const c=new Bag(null),n=new Bag(null),W=4.5,L=5.2,sag=u=>.34*(4*u*(1-u)),f=(u,v)=>{const x=(u-.5)*W*(1-.1*sin(PI*min(1,v*1.2))*.8),y=2.5-sag(u)*(1-v)**2-v*L*(1+.03*sin(u*23)),b=1.24*ss(0,.1,v)*(1-abs(u*2-1)**5)*(1-.35*ss(.72,1,v)),fo=(.05+.13*v)*sin(u*26+2.2*sin(u*6+v*2))*(.4+.6*abs(u*2-1))+.1*N(u*5,v*6,3)+.14*exp(-(((u-.5-.42*(v-.1))/.05)**2))*(1-v)+.14*exp(-(((u-.5+.42*(v-.1))/.05)**2))*(1-v);return[x,y,-.1-b-fo]};
  for(const s of[0,1])c.grid((v,u)=>{const q=f(u,v);return s?[q[0],q[1],q[2]+.03]:q},26,34,{flip:!s,c:(v,u)=>{const e=.012,z=f(u,v)[2],zx=f(min(1,u+e),v)[2]-f(max(0,u-e),v)[2];return(s?.5:1)*(.86+2.3*zx)*lerp(1.08,.72,v)*(.9+.2*N(u*9,v*9,7))}});
  for(const s of[-1,1])add(n,put(new T.SphereGeometry(.13,10,7),s*(W/2-.12),2.46,-.14));
  mk('hall_veil',5.2,[['linen',c,{mat:'Fabric',color:'#8a8378'}],['nails',n,{mat:'Metal',color:'#3a342e',shadow:false}]])}
 // window_stand: for one wand in the emporium's great window (Shared/GreatWindow): a turned walnut foot with a brass rim, two forked arms that hold a wand leaning at 35 degrees with its tip to the right, a small hooded lamp on a swan's neck. 2.9 high, front = -Z (the street). The wand's middle: (0, 1.15, -.12)
 { const w=new Bag(null),b=new Bag('room_brass'),l=new Bag(null),t=.61;
  add(w,lathe([[0,0],[.72,0],[.74,.07],[.66,.14],[.6,.17],[.5,.3],[.3,.38],[.2,.44],[0,.44]],26));add(b,put(new T.TorusGeometry(.67,.035,7,34),0,.145,0,PI/2));
  add(b,lathe([[0,.42],[.13,.42],[.09,.5],[.055,.6],[.05,.72],[0,.72]],12));
  const at=(s)=>[s*.55*cos(t),1.15+s*.55*sin(t),-.12];for(const s of[-1,1]){const[x,y,z]=at(s);add(b,tube([[0,.68,0],[x*.5,lerp(.68,y,.35),.03],[x,y-.2,z+.02]],.035,12,7));for(const q of[-1,1])add(b,tube([[x,y-.2,z+.02],[x-q*.05*sin(t),y-.12,z+q*.1],[x-q*.02,y+.04,z+q*.12]],.026,8,6));add(b,put(new T.SphereGeometry(.05,9,7),x,y-.2,z+.02))}
  add(b,tube([[.1,.3,.4],[.12,1.2,.55],[.08,2.1,.5],[0,2.62,.2],[0,2.62,-.12],[0,2.5,-.2]],.032,26,7));add(b,put(lathe([[.05,.2],[.09,.16],[.26,-.06],[.28,-.1],[.25,-.09],[.06,.13]],20),0,2.4,-.2,.25));
  add(l,put(new T.SphereGeometry(.1,12,9),0,2.33,-.22));
  mk('window_stand',2.9,[['foot',w,{color:'#3b2218'}],['brass',b,{mat:'Metal',color:'#e2b765',shadow:false}],['glow',l,{mat:'SmoothPlastic',color:'#6a5a44',slot:'glow',shadow:false}]])}
 return out};
