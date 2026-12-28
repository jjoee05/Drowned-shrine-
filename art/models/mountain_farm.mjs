// The farm under the dragon's mountain (owner: dragon): sheep, burnt farmhouse, sheep hurdle, pump and trough. Origin on the ground, front = -Z.
import {rock,blob,noise} from './_nature.mjs';
import {dress} from './_photo.mjs';
export default k=>{const{T,V,rng,merge,put,shade,flat,lerp,cl,ss,sin,cos,PI,max,abs,surf,cyl,limb,rbox,ball,deform,mirror}=k;const out=[];
 const start=(n,h)=>{const m=k.model(n,{height:h,pack:'nature'});m.bone('Root',null,[0,0,0]);out.push(m);return m};
 const box=(w,h,d)=>new T.BoxGeometry(w,h,d);
 {// a sheep that has seen something: round, woolly, narrow black face, eyes a size too large
  const R=rng(61),m=start('sheep',3.4);
  const wool=deform(new T.IcosahedronGeometry(1,5),(x,y,z)=>{const c=1+.075*noise(x*5.2,y*5.2,z*5.2,3)+.085*abs(noise(x*10,y*10,z*10,7));const q=1+.1*ss(.2,1,z);return[x*1.12*c*q,y*.98*c*q+(z>0?.05:0),z*1.62*c]});
  const curls=(g)=>shade(g,(x,y,z,nx,ny)=>.62+.38*ss(-.9,.6,ny)-.16*ss(0,.5,noise(x*10,(y-1.95)*10,z*10,7)));
  const cap=deform(new T.IcosahedronGeometry(1,3),(x,y,z)=>{const c=1+.12*noise(x*6,y*6,z*6,5);return[x*.42*c,y*.34*c,z*.4*c]});
  m.piece('wool','Root',merge(curls(put(wool,0,1.95,.15)),curls(put(cap,0,2.98,-1.55)),curls(put(blob(R,.3,.28,.34,2,.25),0,2.1,1.85)),...Array.from({length:64},(_,i)=>{const u=1-2*(i+.5)/64,a=i*2.39996,q=Math.sqrt(1-u*u),r=R.r(.26,.4);return curls(put(blob(R,r,r*.8,r,1,.28),cos(a)*q*1.1,1.97+u*.95,.15+sin(a)*q*1.6,R()*3,R()*3,0))})),{color:'#d9d0bd',slot:'wool',mat:'Fabric',shape:'Ball'});
  const head=limb([[0,2.62,-1.25],[0,2.74,-1.72],[0,2.5,-2.12],[0,2.2,-2.44]],t=>lerp(.36,.19,ss(.1,1,t))*(t>.97?.55:1),14,12);const ear=s=>put(ball(.34,.06,.14,8,6),s*.52,2.78,-1.55,0,s*.25,-s*.42);
  const legs=[[-.5,-.75],[.5,-.75],[-.52,.95],[.52,.95]].map(([x,z],i)=>merge(limb([[x,1.35,z],[x*1.02,.8,z+(i>1?.1:-.03)],[x,.2,z]],t=>lerp(.17,.1,t),6,7),put(box(.2,.17,.28),x,.085,z-.04)));
  m.piece('face','Root',merge(shade(head,(x,y)=>lerp(.7,1,ss(2,2.9,y))),put(ball(.2,.17,.12,10,8),0,2.18,-2.42),ear(1),ear(-1),...legs),{color:'#2c2726',slot:'face',mat:'SmoothPlastic',shape:'Block'});
  m.piece('eyes','Root',merge(...[1,-1].map(s=>put(ball(.13,.15,.09,12,9),s*.27,2.76,-1.86,0,-s*.75,0))),{color:'#efe7d2',mat:'SmoothPlastic',shape:'Ball',shadow:false});
  m.piece('pupils','Root',merge(...[1,-1].map(s=>put(ball(.075,.045,.03,8,6),s*.345,2.77,-1.92,0,-s*.75,0))),{color:'#14100e',mat:'SmoothPlastic',shape:'Ball',shadow:false})}
 {// what is left of the farmhouse: 24 x 16, burnt from the top down along one line. Door in the front wall
  const R=rng(62),m=start('farmhouse_burnt',19),st=[],soot=[];
  const wall=(x0,z0,x1,z1,top,holes=[])=>{const L=Math.hypot(x1-x0,z1-z0),a=Math.atan2(-(z1-z0),x1-x0);let row=0;for(let y=.45;y<13;y+=.98,row++){let u=(row%2)*-.9;while(u<L){const w=R.r(1.35,2.3),c=u+w/2;u+=w;if(c>L+.4)continue;const t=c/L;if(y>top(t)+R.r(-.6,.5))continue;if(holes.some(h=>c>h[0]&&c<h[1]&&y>h[2]&&y<h[3]))continue;const tone=R.r(.72,1);
    const g=put(shade(box(w-.05,.95,1.35+R.r(-.12,.2)),(X,Y)=>(Y<-.4?.8:1)*tone),lerp(x0,x1,t),y,lerp(z0,z1,t),R.r(-.02,.02),a+R.r(-.03,.03),R.r(-.02,.02));(y>top(t)-2.6||holes.some(h=>c>h[0]-1.6&&c<h[1]+1.6&&y>h[3]-1&&y<h[3]+2.4)?soot:st).push(g)}}};
  wall(-12,-8,12,-8,t=>lerp(8.6,2.6,ss(.3,.9,t)),[[10,13.4,0,6.3],[4,6.8,3.2,6]]);wall(12,-8,12,8,t=>lerp(2.6,5,t));wall(12,8,-12,8,t=>lerp(5,8.8,ss(0,.7,t)),[[14,17,3.2,6]]);wall(-12,8,-12,-8,t=>9+4.6*(1-abs(t-.5)*2));
  m.piece('stone','Root',shade(merge(...st),(x,y)=>lerp(.68,1,ss(0,4,y))),{color:'#8b8175',mat:'Slate',shape:'Block'});m.piece('soot','Root',merge(...soot),{color:'#3a3431',mat:'Slate',shape:'Block'});
  const ch=[];for(let y=.5,i=0;y<18;y+=1,i++){const w=y<7?4.4:3-.05*(y-7),d=y<7?2.6:2.2;for(const[a,b,c]of i%2?[[-w/4,0,w/2],[w/4,0,w/2]]:[[0,0,w]])ch.push(put(rbox(c-.06,.95,d+R.r(-.08,.08),.12),-10.3+a+R.r(-.05,.05),y,b,0,R.r(-.03,.03),0))}ch.push(put(rbox(3.6,.5,2.9,.1),-10.3,18.1,0,0,.03,.03),put(cyl(.5,.62,1.3,10),-10.9,18.9,0,.05,0,.1));
  m.piece('chimney','Root',shade(merge(...ch),(x,y)=>lerp(.75,1,ss(0,8,y))-.3*ss(14,18,y)),{color:'#7c6455',mat:'Brick',shape:'Block'});
  const char=(a,b,r)=>limb([a,[lerp(a[0],b[0],.5),lerp(a[1],b[1],.5)-.15,lerp(a[2],b[2],.5)],b],t=>r*(1+.16*sin(t*31))*(t>.96?.35:1),12,5);
  const be=[char([-11.5,12.8,0],[1,10.4,.6],.5),char([-8,8.8,-7.8],[-7.6,13,0],.36),char([-8,8.8,7.8],[-7.6,13,0],.36),char([-4.5,8.4,-7.9],[-4,12.2,.1],.34),char([-4.5,8.8,7.8],[-4,12.2,.1],.34),char([-.8,7.6,-7.8],[-.2,10.4,-1.6],.32),char([1,8.2,8],[2.4,1,1.4],.38),char([4,.4,-4],[10,3.4,5.6],.42),char([3,.4,5],[8.4,1.2,-5],.36),char([-6,.3,-3],[1,.9,3.6],.33),char([7,4.8,8],[6.2,8.3,8.2],.3)];
  m.piece('beams','Root',merge(...be,put(box(4.3,.7,1.7),-.3,6.7,-8),put(rbox(3.1,5.6,.24,.05),2.6,2.6,-9.6,-1.25,.25,.05)),{color:'#1d1918',mat:'Wood',shape:'Block'});
  const rub=[];for(let i=0;i<34;i++){const x=R.r(-10,13.5),z=R.r(-6.4,9);rub.push(put(rock(R,R.r(.4,1.1),R.r(.25,.6),R.r(.4,.9),{d:1,cuts:6}),x,0,z,0,R()*6,0))}m.piece('rubble','Root',merge(...rub),{color:'#55504b',mat:'Slate',shape:'Block'})}
 {// woven sheep hurdle, 7 wide, along X
  const R=rng(63),m=start('hurdle',4),g=[];for(let i=0;i<7;i++){const x=-3.3+i*1.1;g.push(limb([[x,-.5,0],[x+R.r(-.05,.05),2,0],[x+R.r(-.1,.1),R.r(3.6,4.1),0]],t=>lerp(.13,.09,t),5,6))}for(let r=0;r<11;r++){const y=.35+r*.29,p=[];for(let i=0;i<=14;i++)p.push([-3.75+i*.536,y+R.r(-.05,.05),(((i+1)>>1)%2==0?1:-1)*(r%2?1:-1)*(i%2?.2:0)]);g.push(limb(p,t=>.085*(1-.4*t),40,5))}
  m.piece('wattle','Root',shade(merge(...g),(x,y,z,nx,ny,nz)=>.62+.38*ss(-.2,.8,abs(nz)+ny*.4)),{color:'#7a634a',mat:'Wood',shape:'Block'})}
 {// iron pump and a long stone trough
  const R=rng(64),m=start('pump_trough',6.4);const T1=[put(rbox(8,.5,3.1,.12),1.6,.45,0),put(rbox(8,1.5,.45,.12),1.6,1.25,-1.35),put(rbox(8,1.5,.45,.12),1.6,1.28,1.35),put(rbox(.5,1.5,3.1,.12),-2.2,1.25,0),put(rbox(.5,1.45,3.1,.12),5.4,1.22,0)];
  m.piece('trough','Root',shade(deform(merge(...T1),(x,y,z)=>[x+.05*noise(x*2,y*2,z*2),y+.05*noise(x*2,y*2,z*2,4),z+.05*noise(x*2,y*2,z*2,8)]),(x,y)=>lerp(.7,1,ss(0,1.6,y))),{color:'#8d887e',mat:'Slate',shape:'Block'});
  m.piece('water','Root',put(box(7.2,.08,2.4),1.6,1.35,0),{color:'#33474c',mat:'Glass',trans:.25,refl:.1,shape:'Block',shadow:false});
  m.piece('pump','Root',merge(put(cyl(.42,.55,4.2,14),-3.4,2.1,0),put(cyl(.62,.62,.35,14),-3.4,4.2,0),put(cyl(.35,.5,.8,14),-3.4,4.7,0),put(ball(.24,.3,.24,10,8),-3.4,5.3,0),put(cyl(.8,.9,.35,14),-3.4,.17,0),limb([[-3.1,3.6,0],[-2.4,3.75,0],[-1.9,3.5,0],[-1.85,3,0]],t=>lerp(.25,.2,t),12,9),limb([[-3.4,4.75,0],[-4.6,5.5,0],[-5.4,5.1,.05],[-5.8,3.6,.1]],t=>lerp(.15,.1,t),12,7),put(ball(.18,.18,.18,8,6),-5.8,3.5,.1)),{color:'#3f4a47',mat:'CorrodedMetal',shape:'Cylinder'})}
 return dress(out)}
