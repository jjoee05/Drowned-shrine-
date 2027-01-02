// THE GUILD HALL'S DOOR ON LANTERN LANE (owner: front; talk/11_GUILD_HALL.md, Day's list 9). Placed by world/lib/hall_door.luau in the Guildhall at the west end.
// Every model: origin = middle of the doorway on the sill, the lane is -Z, the hall is +Z. Opening 7.6 wide, springing at 6.6, round head to 10.4. True size: 3 studs a yard, a public door.
//   hall_arch     jambs, cut arch stones, hood mould, keystone with the two crossed wands, two scanned lanterns (slot flame)     hall_leaf_a / _b   the oak leaves, origin on their own hinge (a: viewer's left, b: right)
//   hall_chain    what has shut them for fifteen years                                                                        hall_porch         what is behind: flags, panelling, a runner, glazed inner doors with the fire beyond
import {T,V,rng,sin,cos,PI,abs,min,max,sqrt,hypot,lerp,ss,merge,put,lathe,tube,extrude,ball,cyl,model} from '../lib/kit.mjs';import {Set0,M,lump,rbox} from '../lib/lanegoods.mjs';
const W=3.8,SP=6.6,TOP=SP+W; // half width, springing, crown
const head=x=>SP+sqrt(max(0,W*W-x*x));
const wand=(l,r)=>lathe([[0,0],[r*1.5,.02],[r*1.9,.1],[r*1.3,.2],[r*1.7,.32],[r*1.2,.5],[r,.6],[r*.8,l*.6],[r*.5,l-.05],[0,l]],9);
const star=(r,k=.42,n=8)=>Array.from({length:n*2},(_,i)=>{const a=i*PI/n+PI/2,q=i%2?r*k:r*(i%4?.8:1);return[cos(a)*q,sin(a)*q]});
// a squared stone with a worn arris, its face a little rough
const stone=(w,h,d,R)=>lump(new T.BoxGeometry(w-.03,h-.03,d,3,3,1),.022,1.7+R()*.8);
function arch(){const s=new Set0(311),R=rng(311),m=model('hall_arch',{height:13,pack:'hall'}).bone('Root',null,[0,0,0]),ST='@slab/5';
 const course=(y0,y1,f)=>{let y=y0,i=0;while(y<y1-.05){let h=min(y1-y,R.r(1,1.45));if(y1-y-h<.5)h=y1-y;f(y+h/2,h,i++);y+=h}};
 for(const e of[-1,1]){ // jambs in three steps back, each of its own stones
  course(0,SP,(y,h,i)=>{s.shade=R.r(.6,.82);s.g(ST+'/y',put(stone(.95+(i%2)*.22,h,.62,R),e*(W+.95+.47+(i%2)*.11),y,-.12+R.r(-.02,.02)));s.g(ST+'/y',put(stone(.62,h,.9,R),e*(W+.62),y,.18));s.g(ST+'/y',put(stone(.34,h,1.5,R),e*(W+.17),y,.62))});
  s.shade=.74;s.g(ST+'/y',put(lathe([[.17,0],[.27,.02],[.27,.34],[.2,.42],[.23,.5],[.165,.6],[.15,1.2],[.15,SP-.9],[.165,SP-.7],[.21,SP-.64],[.17,SP-.56],[.25,SP-.3],[.31,SP-.1],[.31,SP]],12),e*(W+.46),0,-.16)); // a slender shaft in the angle, as masons liked it
  s.g(ST+'/x',put(rbox(2.15,.34,1.1,.05),e*(W+1),SP+.14,.06));s.g(ST+'/x',put(rbox(2,.16,.95,.04),e*(W+.95),SP-.1,.08))}
 const ring=(r0,r1,z0,z1,n,off=0)=>{for(let i=0;i<n;i++){const a0=PI*i/n,a1=PI*(i+1)/n,g=.018/r0,q=[];for(const[r,a]of[[r0,a0+g],[r1,a0+g]])q.push([cos(a)*r,sin(a)*r]);for(let k=1;k<3;k++)q.push([cos(lerp(a0+g,a1-g,k/3))*r1,sin(lerp(a0+g,a1-g,k/3))*r1]);q.push([cos(a1-g)*r1,sin(a1-g)*r1],[cos(a1-g)*r0,sin(a1-g)*r0]);for(let k=2;k>0;k--)q.push([cos(lerp(a0+g,a1-g,k/3))*r0,sin(lerp(a0+g,a1-g,k/3))*r0]);
   s.shade=R.r(.58,.84);const j=R.r(-.02,.02);s.g(ST,put(extrude(q,z1-z0,.02),0,SP+.3,(z0+z1)/2+j))}};
 ring(W,W+.34,-.13,1.37,17);ring(W+.34,W+.94,-.27,.63,15);ring(W+.94,W+1.66,-.43,.25,13);
 // the wall between the round head and the square hole behind it, in courses that die against the arch
 for(const e of[-1,1]){let y=SP-.3,i=0;while(y<12.4){const h=R.r(.55,.8),rr=W+1.45,dy=max(0,y+h-SP-.3),x0=dy<rr?sqrt(rr*rr-dy*dy):0;let x=max(.02,x0-.35);while(x<5.95){const w=min(5.95-x,R.r(1,1.9));if(w>.12){s.shade=R.r(.72,1);s.g('@rubble/6/x',put(stone(w+.02,h+.02,.5,R),e*(x+w/2),y+h/2,.62+R.r(-.03,.03)))}x+=w}y+=h;i++}}
 // hood mould, and its two stops
 {const p=[];for(let i=0;i<=40;i++){const a=PI*i/40;p.push([cos(a)*(W+1.78),SP+.3+sin(a)*(W+1.78),-.5])}s.shade=.7;s.g(ST,tube(p,.17,60,7));for(const e of[-1,1])s.g(ST,put(lump(ball(.34,.4,.3,10,8),.03,4),e*(W+1.78),SP+.1,-.46))}
 // the keystone: two wands crossed under a star. Carved, and touched by more hands than is wise
 s.shade=.86;s.g(ST+'/y',put(extrude([[-.46,-.85],[.46,-.85],[.74,.95],[-.74,.95]],.9,.04),0,SP+.3+W+.93,-.2));s.shade=.82;
 for(const e of[-1,1])s.g(ST,put(wand(1.3,.05),e*.42,SP+W+.55,-.67,0,0,e*.62));s.g(ST,put(extrude(star(.22),.12,.02),0,SP+W+1.78,-.69));s.shade=1;
 // lanterns on wrought arms
 for(const e of[-1,1]){const x=e*(W+2.75),y=6.9;s.g('iron',put(cyl(.3,.3,.07,12),x,y,-.05,PI/2));s.g('iron',tube([[x,y,-.06],[x,y+.5,-.4],[x,y+.75,-1],[x,y+.55,-1.45],[x,y+.25,-1.5]],.055,22,6));s.g('iron',tube([[x,y-.1,-.06],[x,y+.1,-.5],[x,y+.5,-.75],[x,y+.62,-.55],[x,y+.5,-.45]],.035,18,5));s.scan('p_lantern',1.75,M(x,y-1.5,-1.5),1.1);s.g('flame',put(ball(.075,.17,.075,8,8),x,y-.78,-1.5))}
 s.build(m,(x,y,z)=>lerp(.62,1,ss(-.2,1.6,y+.3*sin(x*4)))*lerp(.55,1,ss(.9,0,z)),{});return m}
function leaf(name,e){ // e=-1: viewer's left, hung at x=+W as seen from the lane (viewer's left is +X). Local x runs 0 → inward*3.79
 const k=e<0?-1:1,s=new Set0(400+e),R=rng(77+e),m=model(name,{height:10.4,pack:'hall'}).bone('Root',null,[0,0,0]),B=5,bw=(W-.02)/B,X=t=>k*t; // t: from the hinge inwards
 for(let i=0;i<B;i++){const a=i*bw+.012,b=(i+1)*bw-.012,hx=t=>SP+.3+sqrt(max(0,(W-.03)**2-(W-t)**2)),q=[[X(a),.05],[X(b),.05]];for(let j=3;j>=0;j--)q.push([X(lerp(a,b,j/3)),hx(lerp(a,b,j/3))]);if(k<0)q.reverse();
  s.shade=R.r(.78,1.02);const g=extrude(q,.24,.018);s.g('@room_oak/4/y',put(lump(g,.008,2.3),0,0,R.r(-.012,.012)))}
 s.shade=.6;for(const y of[1.1,4.5,7.6])s.g('@oak/4/x',put(rbox(W-.5,.5,.16,.03),X(W/2-.1),y,.2));s.g('@oak/4/x',put(rbox(.3,7.6,.14,.03),X(.3),4,.2));s.shade=1;
 s.shade=1.7;
 // strap hinges: forged, tapering, split into two curls at the end
 for(const y of[1.45,4.6,7.35]){const L=W*.84;s.g('iron',put(extrude([[0,-.17],[X(L*.75),-.075],[X(L*.75),.075],[0,.17]].slice()[k<0?'reverse':'slice'](),.07,.012),0,y,-.16));for(const u of[-1,1])s.g('iron',tube([[X(L*.72),y,-.17],[X(L*.86),y+u*.07,-.17],[X(L*.95),y+u*.24,-.17],[X(L*.86),y+u*.36,-.17],[X(L*.78),y+u*.27,-.17]],.038,16,5));s.g('iron',put(cyl(.1,.1,.46,10),X(.02),y,-.13));for(let i=0;i<5;i++)s.g('iron',put(ball(.065,.065,.045,7,5),X(.3+i*.5),y,-.215))}
 // studs in rows between them: hand-made, none quite in line
 for(const y of[.55,2.45,3.5,5.65,6.5,8.35])for(let i=0;i<B;i++){const t=(i+.5)*bw;if(y<SP+.1+sqrt(max(0,W*W-(W-t)**2)))s.g('iron',put(lathe([[0,-.075],[.045,-.06],[.085,0]],7),X(t)+R.r(-.03,.03),y+R.r(-.03,.03),-.125,PI/2))}
 // ring handle on its rose, the brass worn bright
 s.g('iron',put(cyl(.27,.27,.05,14),X(W-.55),3.95,-.15,PI/2));s.shade=1.35;s.g('brass',put(new T.TorusGeometry(.3,.055,8,26),X(W-.55),3.66,-.27,-.12));s.g('brass',put(ball(.085,.085,.1,10,8),X(W-.55),3.97,-.21));
 if(k>0){s.g('iron',put(rbox(.3,.62,.05,.02),X(W-.55),2.95,-.14));s.g('leather:#0b0908',put(rbox(.07,.22,.02,.01),X(W-.55),2.9,-.17))}
 s.g('iron',put(rbox(W-.3,.62,.05,.02),X(W/2),.4,-.14)); // kicking plate
 s.build(m,(x,y,z)=>lerp(.6,1,ss(0,1.6,y+.25*sin(x*7)))*lerp(1,.72,ss(7.5,10.4,y)),{});return m}
function chain(){const s=new Set0(9),R=rng(9),m=model('hall_chain',{height:5,pack:'hall'}).bone('Root',null,[0,0,0]);
 const run=(a,b,sag)=>{const n=Math.round(hypot(b[0]-a[0],b[1]-a[1])/.235),P=i=>{const t=i/n;return V(lerp(a[0],b[0],t),lerp(a[1],b[1],t)-sag*4*t*(1-t),-.3+.05*sin(t*PI))};for(let i=0;i<n;i++){const p=P(i),q=P(i+1),d=q.clone().sub(p),g=new T.TorusGeometry(.1,.032,6,12);g.scale(1.55,1,1);g.rotateX(i%2?PI/2+R.r(-.3,.3):R.r(-.3,.3));g.rotateZ(Math.atan2(d.y,d.x));g.translate((p.x+q.x)/2,(p.y+q.y)/2,(p.z+q.z)/2);s.g('iron',g)}};s.shade=1.5;
 run([W-.35,6.3],[-W+.35,2.7],.35);run([-W+.35,6.2],[W-.35,2.6],.3);run([-.5,3.75],[.55,3.72],.28);
 s.shade=1.9;s.g('iron',put(rbox(1,1.1,.36,.1,2),0,3.02,-.5,0,0,.06));s.g('iron',put(new T.TorusGeometry(.27,.07,8,16,PI),.02,3.5,-.46,0,0,.06));s.g('brass',put(cyl(.15,.15,.03,12),0,3.0,-.66,PI/2));s.g('leather:#0b0908',put(rbox(.05,.16,.02,.01),0,2.97,-.685));
 // the Guild's wax over the keyhole, fifteen years dull, and the ribbon it took with it
 s.shade=.7;s.g('wax:#5a120e',put(lathe([[.3,0],[.28,.03],[.23,.09],[.17,.1],[.15,.06],[0,.06]],18),.02,3.34,-.69,-PI/2));for(const e of[-1,1])s.g('wax:#3c0b08',put(wand(.24,.014),.02+e*.07,3.25,-.76,0,0,e*.6));s.shade=1;s.g('wool:#5a1a16',put(rbox(.13,.75,.02,.01),.16,2.72,-.67,0,0,.22));
 s.build(m);return m}
function porch(){const s=new Set0(51),R=rng(51),m=model('hall_porch',{height:13,pack:'hall'}).bone('Root',null,[0,0,0]),X=5.4,D=8.6,H=12;
 for(let i=0;i<4;i++)for(let j=0;j<4;j++){s.shade=R.r(.75,1);s.g('@flagstone/4/x',put(stone(X/2-.02,.16,D/4-.02,R),-X+X/4+i*X/2,-.06+R.r(-.012,.012),.9+D/8+j*D/4))}
 s.shade=.95;s.g('wool:#4a1416',put(lump(new T.BoxGeometry(3.1,.05,D-.6,6,1,14),.012,2),0,.05,.9+D/2));for(const e of[-1,1])for(const[x,w]of[[1.34,.09],[1.18,.035]])s.g('wool:#a8823c',put(new T.BoxGeometry(w,.02,D-.6,1,1,8),e*x,.085,.9+D/2)); // the runner
 for(const e of[-1,1]){ // oak to shoulder height, lime above
  for(let j=0;j<5;j++){const z=.9+D/10+j*D/5;s.shade=R.r(.8,1);s.g('@room_oak/4/y',put(rbox(.12,4.6,D/5-.2,.03),e*(X-.05),2.55,z));s.g('@room_oak/3/y',put(rbox(.24,5,.24,.03),e*(X-.1),2.5,z-D/10));s.g('@room_oak/3/y',put(rbox(.07,3.5,D/5-.75,.02),e*(X-.15),2.6,z))}
  s.shade=.95;s.g('@room_oak/4/z',put(rbox(.42,.3,D,.05),e*(X-.14),5.05,.9+D/2));s.g('@room_oak/4/z',put(rbox(.3,.6,D,.04),e*(X-.12),.3,.9+D/2));s.g('@lime/6',put(new T.BoxGeometry(.2,H-5,D,1,4,4),e*(X+.05),5+(H-5)/2,.9+D/2));
  for(const z of[3.4,7]){const g=new T.PlaneGeometry(1.7,4.4,8,10);g.rotateY(-e*PI/2);const P=g.attributes.position;for(let i=0;i<P.count;i++)P.setX(i,P.getX(i)+.05*sin(P.getZ(i)*6));s.g('wool:#5c1a1c',put(g,e*(X-.28),8,z));s.g('brass',put(cyl(.05,.05,2,8),e*(X-.28),10.25,z,PI/2));s.g('brass',put(extrude(star(.42),.03,.008),e*(X-.33),8.6,z,0,PI/2));for(const u of[-1,1])s.g('brass',put(wand(1.5,.03),e*(X-.33),6.75,z-u*.45,u*.6))}}
 for(let j=0;j<4;j++){s.shade=.75;s.g('@beam/5/x',put(rbox(X*2,.5,.45,.05),0,H-.5,1.6+j*2.3))}s.shade=.6;s.g('@board/5/z',put(new T.BoxGeometry(X*2,.1,D,6,1,1),0,H-.15,.9+D/2));s.shade=1;
 // the inner doors: leaded lights from waist to lintel, and behind them the hall, a good way off, with its fire burning
 const z=6.2;s.g('@room_oak/4/x',put(rbox(X*2,.7,.5,.06),0,10.3,z));for(const x of[-X+.3,-2.95,2.95,X-.3,0])s.g('@room_oak/4/y',put(rbox(x?.5:.34,10,.44,.05),x,5,z));
 const GL={amber:[],honey:[],red:[]},cut=(P,ax,lim,sg)=>{const o=[];P.forEach((p,i)=>{const q=P[(i+1)%P.length],u=(p[ax]-lim)*sg,v=(q[ax]-lim)*sg;if(u<=0)o.push(p);if(u*v<0){const t=u/(u-v);o.push([lerp(p[0],q[0],t),lerp(p[1],q[1],t)])}});return o};
 const quarry=(k,P,cx,cy)=>{if(P.length<3)return;const tx=R.r(-.035,.035),ty=R.r(-.035,.035),mx=P.reduce((a,p)=>a+p[0],0)/P.length,my=P.reduce((a,p)=>a+p[1],0)/P.length,v=[];for(let i=1;i<P.length-1;i++)for(const q of[P[0],P[i+1],P[i]])v.push(cx+q[0],cy+q[1],z+.05+(q[0]-mx)*tx+(q[1]-my)*ty);const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(v,3));g.setAttribute('uv',new T.Float32BufferAttribute(new Float32Array(v.length/3*2),2));g.computeVertexNormals();GL[k].push(g)}; // each quarry sits a hair askew in its lead, so no two catch the light alike
 const lead=(x0,y0,x1,y1,w=.05)=>s.g('iron',put(new T.BoxGeometry(w,hypot(x1-x0,y1-y0),.06),(x0+x1)/2,(y0+y1)/2,z+.03,0,0,Math.atan2(-(x1-x0),y1-y0)));
 for(const x of[-4.1,-1.5,1.5,4.1]){const w=abs(x)>3?1.75:2.55,h=6.9,cy=6.55,B=.2,hw=w/2-B,hh=h/2-B;s.g('@room_oak/4/y',put(rbox(w,2.8,.2,.04),x,1.5,z));s.g('@room_oak/4/y',put(rbox(w-.7,1.9,.1,.03),x,1.55,z-.12));s.g('@room_oak/3/x',put(rbox(w,.3,.34,.04),x,3,z));
  const px=hw*2/(w>2?4:3),py=hh*2/9,nx=Math.round(hw*2/px);
  for(let i=-1;i<=nx*2+1;i++)for(let j=-1;j<=19;j++){if((i+j)%2)continue;const qx=-hw+i*px/2,qy=-hh+j*py/2;let P=[[qx,qy-py/2],[qx+px/2,qy],[qx,qy+py/2],[qx-px/2,qy]];for(const[ax,l,g]of[[0,hw,1],[0,-hw,-1],[1,hh,1],[1,-hh,-1]])P=cut(P,ax,l,g);quarry(R()<.3?'amber':'honey',P,x,cy)}
  for(const e of[-1,1]){quarry('red',[[e*(hw+B/2)-B/2,-hh-B],[e*(hw+B/2)+B/2,-hh-B],[e*(hw+B/2)+B/2,hh+B],[e*(hw+B/2)-B/2,hh+B]],x,cy);quarry('red',[[-hw,e*(hh+B/2)-B/2],[hw,e*(hh+B/2)-B/2],[hw,e*(hh+B/2)+B/2],[-hw,e*(hh+B/2)+B/2]],x,cy);lead(x+e*hw,cy-hh,x+e*hw,cy+hh,.06);lead(x-hw,cy+e*hh,x+hw,cy+e*hh,.06);for(let k=-3;k<=3;k++)lead(x+e*hw,cy+k*hh/3.5,x+e*(hw+B),cy+k*hh/3.5,.035)}
  const m2=py/px;for(const e of[-1,1])for(let k=-30;k<=30;k++){const c=-hh+k*py,pts=[];if(k<-nx-1||k>9+nx+1)continue;const f=q=>c+e*m2*(q+hw);let a=-hw,b=hw;const t=y=>(y-c)/(e*m2)-hw,lo=min(t(-hh),t(hh)),hi=max(t(-hh),t(hh));a=max(a,lo);b=min(b,hi);if(b-a>.03)lead(x+a,cy+f(a),x+b,cy+f(b),.042)}}
 // the hall beyond, built small and close to look far: dark gable, great hearth, roof arches one behind the other, candles down both sides
 s.shade=.5;s.g('@slab/3',put(new T.BoxGeometry(X*2,H,.2,6,6,1),0,H/2,9.35));s.shade=.9;
 for(const e of[-1,1])s.g('@slab/3/y',put(rbox(.5,3.1,.4,.05),e*2.3,4.45,9.05));s.g('@slab/3/x',put(rbox(5.5,.4,.6,.05),0,6.15,8.98));s.shade=.7;s.g('@slab/3/y',put(rbox(3.9,2.9,.3,.06),0,7.75,9.12));s.shade=.12;s.g('@slab/3',put(new T.BoxGeometry(4.2,3,.05),0,4.45,9.2));s.shade=1;
 s.g('brass',put(extrude(star(.5),.04,.01),0,8.3,8.93));for(const e of[-1,1])s.g('brass',put(wand(1.9,.045),e*.85,7,8.93,0,0,e*.75));
 for(let k=0;k<3;k++){const r=5.1-k*.95,zz=6.9+k*.75,y0=5.6+k*.1;s.shade=.8-k*.12;s.g('@beam/3',put(tube(Array.from({length:15},(_,i)=>{const a=i*PI/14;return[cos(a)*r,y0+sin(a)*(4.9-k*.55),0]}),.15-k*.025,24,6),0,0,zz));for(const e of[-1,1])s.g('@beam/3/y',put(rbox(.3-k*.05,y0,.26,.03),e*r,y0/2,zz))}s.shade=1;
 const FL={deep:[],mid:[],core:[]},tongue=(k,x,y,h,r,zz)=>{const g=lathe([[0,0],[r*.8,h*.06],[r,h*.2],[r*.78,h*.45],[r*.36,h*.75],[0,h]],8);const P=g.attributes.position;for(let i=0;i<P.count;i++){const t=P.getY(i)/h;P.setX(i,P.getX(i)+.16*h*t*t*sin(x*9+t*3))}FL[k].push(put(g,x,y,zz))};
 for(let i=0;i<13;i++){const x=-1.68+i*.28,q=1-(x/2.3)**2;tongue('deep',x,3.1,2.3*q*R.r(.6,1.1),.27,9.08);if(i>0&&i<12)tongue('mid',x+R.r(-.07,.07),3.1,1.6*q*R.r(.55,1.1),.19,8.94);if(i>1&&i<11)tongue('core',x+R.r(-.05,.05),3.1,.95*q*R.r(.6,1.1),.13,8.84)}
 for(const e of[-1,1])for(let k=0;k<4;k++){const u=k/3,x=e*lerp(4.5,2.2,u),y=lerp(6.5,5.4,u),zz=lerp(6.9,8.9,u),r=lerp(1,.5,u);s.g('wax:#d8c9a0',put(cyl(.05*r,.05*r,.34*r,6),x,y-.2*r,zz));s.g('brass',put(cyl(.16*r,.06*r,.07*r,8),x,y-.4*r,zz));FL.core.push(put(lathe([[0,0],[.05*r,.06*r],[.035*r,.15*r],[0,.26*r]],6),x,y,zz))}
 s.g('@lime/6',put(new T.BoxGeometry(X*2,1.8,.2),0,11.3,z));for(const e of[-1,1])s.g('brass',put(tube([[0,0,0],[0,0,-.28],[0,.9,-.28],[0,.9,0]],.045,14,6),e*.42,4.1,z-.2));
 s.scan('r_chandelier',2.6,M(0,7.7,4.6),1.15);s.g('iron',put(cyl(.035,.035,1.9,6),0,11.1,4.6));
 s.build(m,(x,y,zz)=>zz>z+.4?1:lerp(.62,1,ss(0,5,zz)),{});
 for(const[k,c,tr]of[['honey','#d8922c',.52],['amber','#b45f16',.4],['red','#7c1c14',.34]])m.piece('light_'+k,'Root',merge(GL[k]),{color:c,mat:'Glass',trans:tr,refl:.04,shadow:false,ao:false});
 for(const[k,c]of[['deep','#c4500f'],['mid','#f08a24'],['core','#ffcf7a']])m.piece('fire_'+k,'Root',merge(FL[k]),{color:c,mat:'Neon',shadow:false,ao:false});return m}
export default ()=>[arch(),leaf('hall_leaf_a',-1),leaf('hall_leaf_b',1),chain(),porch()];
