// THINGS THAT STAND IN LANTERN LANE, rebuilt to THE BAR (talk/07_THE_BAR.md): not the old shapes in new paint, but made the way the wagon is. Owner: old PM chat.
//   real_well    a ring of the street's own setts (their relief from the scan), nine coping stones, a hewn frame, a windlass with its rope, a clapboard roof. Same footprint as `well`; the map hangs real_bucket in it
//   real_stall   a barrow stall: boarded bed (top y 3.3), turned posts, a striped canvas awning that sags and has a scalloped valance, shafts to -X. Same place as `market_cart`; the map adds two cart wheels at x 2.9
import fs from 'fs';import path from 'path';
import {T,V,sin,cos,PI,abs,min,max,exp,floor,hypot,sqrt,lerp,cl,ss} from '../lib/kit.mjs';
import {Bag} from './shop_wagon.mjs';
const REL=fs.readFileSync(path.resolve(import.meta.dirname,'../scans/relief_setts.bin')),RW=512;
const H=(u,v)=>{u=(u-floor(u))*RW;v=(v-floor(v))*RW;const i=floor(u),j=floor(v),f=u-i,g=v-j,q=(x,y)=>REL[(y&511)*RW+(x&511)]/255;return lerp(lerp(q(i,j),q(i+1,j),f),lerp(q(i,j+1),q(i+1,j+1),f),g)};
const h1=n=>{const s=sin(n*127.1+3.7)*43758.5453;return s-floor(s)};
const h3=(x,y,z)=>{const s=sin(x*127.1+y*311.7+z*74.7)*43758.5453;return s-floor(s)};
const vn=(x,y,z)=>{const xi=floor(x),yi=floor(y),zi=floor(z),f=t=>t*t*(3-2*t),u=f(x-xi),v=f(y-yi),w=f(z-zi);let r=0;for(let i=0;i<8;i++){const a=i&1,b=i>>1&1,c=i>>2&1;r+=h3(xi+a,yi+b,zi+c)*(a?u:1-u)*(b?v:1-v)*(c?w:1-w)}return r*2-1};
const fbm=(x,y,z)=>vn(x,y,z)*.6+vn(x*2.1+7,y*2.1,z*2.1)*.28+vn(x*4.3,y*4.3+3,z*4.3)*.12;
// a round rod or rope along a path p(t), t 0..1
const tube=(B,p,r,n,rs,o={})=>{const e=1e-3,fr=t=>{const a=V(...p(max(0,t-e))),b=V(...p(min(1,t+e))),d=b.sub(a).normalize(),up=abs(d.y)>.9?V(1,0,0):V(0,1,0),s=V(0,0,0).crossVectors(up,d).normalize(),q=V(0,0,0).crossVectors(d,s);return[s,q]};
 return B.grid((u,v)=>{const c=p(u),[s,q]=fr(u),a=v*2*PI,rr=typeof r=='function'?r(u,a):r;return[c[0]+(s.x*cos(a)+q.x*sin(a))*rr,c[1]+(s.y*cos(a)+q.y*sin(a))*rr,c[2]+(s.z*cos(a)+q.z*sin(a))*rr]},n,rs,o)};
export default k=>{const out=[];
 const mk=(name,h,pieces)=>{const m=k.model(name,{height:h,pack:'town'});m.bone('Root',null,[0,0,0]);for(const[id,B,o]of pieces)m.piece(id,'Root',B.geo(),{shape:'Block',mat:'Wood',...o});out.push(m)};
 // ───────── the well ─────────
 { const RO=2.2,RI=1.62,WH=2.3,ring=new Bag('setts'),cope=new Bag('lichen'),wood=new Bag('beam'),roof=new Bag('beam'),rope=new Bag('jute'),iron=new Bag(null),water=new Bag(null);
  ring.grid((u,v)=>{const a=u*2*PI,y=v*WH,h=H(u,y/11.3+.13),r=RO-.05+.12*h+.1*exp(-y/.35);return[cos(a)*r,y,sin(a)*r]},110,20,{flip:true,uv:(u,v)=>[u,v*WH/11.3+.13],c:(u,v,p)=>lerp(.45,1,ss(.1,.7,H(u,v*WH/11.3+.13)))*lerp(.55,1,ss(0,.7,p.y))});
  ring.grid((u,v)=>{const a=u*2*PI,y=WH-v*3.6;return[cos(a)*RI,y,sin(a)*RI]},40,6,{uv:(u,v)=>[u*.8,v*.3+.6],c:(u,v)=>lerp(.5,.12,v)});
  for(let i=0;i<9;i++){const a0=i/9*2*PI+.03,a1=(i+1)/9*2*PI-.03,sd=i*3.7,tilt=(h1(sd)-.5)*.05,rc=1.93,hw=.47+.03*h1(sd+1),hh=.17;
   cope.grid((u,v)=>{const a=lerp(a0,a1,u),q=v*2*PI,sp=(c,e)=>Math.sign(c)*abs(c)**e,end=ss(0,.08,min(u,1-u)),rr=rc+sp(cos(q),.35)*hw*(.93+.07*end),y=WH+.15+sp(sin(q),.35)*hh*(.9+.1*end)+tilt*(rr-rc)+.012*fbm(rr*3,a*5,sd)-.03*max(0,fbm(a*4,q,sd)-.3)*max(0,sin(q));return[cos(a)*rr,y,sin(a)*rr]},10,14,{uv:(u,v)=>[u*1.4/4+sd*.11,v*1.3/4+sd*.07],c:(u,v,p,n)=>(.84+.2*h1(sd+2))*lerp(.6,1,ss(-.6,.3,n.y))});
   for(const e of[0,1])cope.grid((u,v)=>{const a=e?a1:a0,q=v*2*PI,sp=(c,x)=>Math.sign(c)*abs(c)**x,rr=rc+sp(cos(q),.35)*hw*.93*u,y=WH+.15+sp(sin(q),.35)*hh*.9*u;return[cos(a)*rr,y,sin(a)*rr]},2,14,{uv:(u,v)=>[u*.1+sd,v*.2],c:.45})}
  for(const e of[-1,1]){wood.board(e*2.42,3.35,0,.34,6.7,.34,'y',{seed:e+5});wood.board(e*2.42,.25,0,.5,.5,1.5,'z',{seed:e+9,tone:.8});for(const z of[-1,1])wood.board(e*2.42,1.0,z*.55,.2,1.9,.2,'y',{seed:e*3+z+20,rx:z*.52})}
  tube(wood,t=>[lerp(-2.6,2.6,t),4.7,0],(u,a)=>.2*(1+.04*vn(u*9,a,1))*(u<.02||u>.98?.7:1),30,10,{uv:(u,v)=>[v*.5,u*5.2/4.6],c:(u,v,p,n)=>lerp(.6,1,ss(-.6,.5,n.y))});
  for(const[x,y,z,w,h,d]of[[2.75,4.7,0,.1,.12,.9],[2.75,4.7,.45,.1,.1,.1],[3.02,4.7,.45,.5,.09,.09],[2.42,4.7,0,.36,.5,.5],[-2.42,4.7,0,.36,.5,.5]])iron.add(new T.BoxGeometry(w,h,d),{c:.85},new T.Matrix4().makeTranslation(x,y,z));
  tube(rope,t=>{const a=t*7*2*PI;return[lerp(-.62,.5,t),4.7+cos(a)*.245,sin(a)*.245]},.04,150,6,{uv:(u,v)=>[u*40,v*.5],c:(u,v,p,n)=>lerp(.5,1,ss(-.5,.5,n.y))*(.85+.15*sin(u*900))});
  tube(rope,t=>[.5+.02*sin(t*5),lerp(4.46,3.9,t),.245],.04,8,6,{uv:(u,v)=>[u*2,v*.5],c:.9});
  // the roof: two A-frames, a ridge, clapboards lapped like a boat's
  for(const e of[-1,1])for(const s of[-1,1])wood.board(e*2.42,7.45,s*1.2,.26,.22,2.9,'z',{seed:e*7+s+40,rx:s*.62});
  wood.board(0,8.32,0,5.9,.2,.2,'x',{seed:50});
  for(const s of[-1,1])for(let i=0;i<7;i++){const t=(i+.5)/7,z=s*(.12+t*2.42),y=8.38-t*1.72;roof.board((h1(i*3+s)-.5)*.12,y+.1,z,6.3-.1*h1(i+s*5),.07,.6,'x',{seed:60+i*2+s,rx:s*(.62+.09),tone:.92})}
  roof.board(0,8.5,0,6.4,.09,.34,'x',{seed:80});
  water.add(new T.CircleGeometry(RI,20).rotateX(-PI/2),{c:1},new T.Matrix4().makeTranslation(0,.85,0));
  mk('real_well',8.6,[['ring',ring,{mat:'Slate'}],['coping',cope,{mat:'Slate',color:'#d6d1c6'}],['wood',wood,{color:'#b89a7a'}],['roof',roof,{color:'#a59884'}],['rope',rope,{mat:'Fabric',color:'#e8d9b8',shadow:false}],['iron',iron,{mat:'CorrodedMetal',color:'#2e2926',shadow:false}],['water',water,{mat:'Glass',color:'#0c1218',refl:.25,shadow:false,ao:false}]])}
 // ───────── the stall ─────────
 { const wood=new Bag('beam'),paint=new Bag('board'),red=new Bag('canvas'),cream=new Bag('canvas'),TOPY=3.3,X=4.5,Z=1.5;
  for(let i=0;i<5;i++)wood.board(0,TOPY-.06,-Z+.3+i*.6,2*X,.12,.57,'x',{seed:i});                                  // the bed
  for(const z of[-Z,Z])wood.board(0,TOPY-.3,z,2*X+.1,.36,.14,'x',{seed:10+z,tone:.85});for(const x of[-X,X])wood.board(x,TOPY-.3,0,.14,.36,2*Z,'z',{seed:14+x,tone:.85});
  for(let i=0;i<3;i++)paint.board(0,TOPY-.78-i*.42,-Z-.02,2*X-.2,.4,.08,'x',{seed:20+i,tile:5});                    // the painted apron
  for(const x of[-X+.5,0,X-.5])wood.board(x,TOPY-1.1,0,.16,.14,2*Z-.2,'z',{seed:25+x,tone:.7});
  for(const z of[-Z+.2,Z-.2]){wood.board(-3.9,1.45,z,.22,2.9,.22,'y',{seed:30+z,rz:.05});tube(wood,t=>[lerp(-X,-7.1,t),TOPY-.3-.25*t**2,z*(1-.15*t)],(u)=>lerp(.14,.09,u),14,8,{uv:(u,v)=>[v*.4+z,u*.6],c:(u,v,p,n)=>lerp(.65,1,ss(-.5,.5,n.y))})}
  wood.board(2.9,1.56,0,.3,.3,3.9,'z',{seed:36,tone:.7});                                                             // the axle
  const post=(x,z,top)=>tube(wood,t=>[x+.03*sin(t*3+x),lerp(TOPY,top,t),z],(u,a)=>.1*(1+.3*exp(-((u-.12)**2)/.002)+.22*exp(-((u-.9)**2)/.002))*(1+.03*vn(u*20,a,x)),26,8,{uv:(u,v)=>[v*.35+x,u*(top-TOPY)/4.6],c:(u,v,p,n)=>.9});
  const FY=8.15,BY=9.35,FZ=-2.35,BZ=1.55;post(-X+.25,-Z+.15,FY+.15);post(X-.25,-Z+.15,FY+.15);post(-X+.25,Z-.15,BY+.05);post(X-.25,Z-.15,BY+.05);
  wood.board(0,BY+.05,Z-.15,2*X+.5,.14,.14,'x',{seed:40});wood.board(0,FY+.2,-Z+.15,2*X+.5,.14,.14,'x',{seed:41});tube(wood,t=>[lerp(-X-.5,X+.5,t),FY-.02,FZ],.055,12,6,{uv:(u,v)=>[v*.3,u*2],c:.8});
  for(const x of[-X+.25,X-.25])wood.board(x,(FY+BY)/2+.12,0,.12,.12,3.0,'z',{seed:44+x,rx:-.31});
  // the awning: one sagging sheet cut into nine stripes, then a valance of nine scallops hanging from its front edge
  const N=9,W=2*X+1.3,sheet=(u,v)=>{const x=(u-.5)*W,t=v,z=lerp(BZ+.25,FZ,t),sag=.16*sin(PI*t)*(1-.5*abs(u-.5)*2)+.05*sin(PI*u)*sin(PI*t),y=lerp(BY+.2,FY+.06,t)-sag+.02*fbm(x*1.2,t*5,3)+.03*sin(u*N*PI)**2*sin(PI*t);return[x,y,z]};
  const val=(u,v)=>{const p=sheet(u,1),sc=abs(sin(u*N*PI)),len=.42+.3*sc;return[p[0],p[1]-v*len,p[2]-.02-.09*v*sin(u*N*2*PI+1)+.05*v**2]};
  for(let i=0;i<N;i++){const B=i%2?cream:red,u0=i/N,u1=(i+1)/N,m=(f,nv,flip,c)=>B.grid((u,v)=>f(lerp(u0,u1,u),v),6,nv,{flip,uv:(u,v)=>[lerp(u0,u1,u)*W/2.4,v*4.2/2.4+(f==val?.5:0)],c});
   m(sheet,18,false,(u,v,p,n)=>(.88+.12*fbm(p.x*1.5,v*4,7))*lerp(.8,1,ss(-.2,.7,n.y)));m((u,v)=>{const p=sheet(u,v);return[p[0],p[1]-.015,p[2]]},18,true,.55);
   m(val,6,false,(u,v)=>.92-.2*v);m((u,v)=>{const p=val(u,v);return[p[0],p[1],p[2]+.015]},6,true,.5)}
  mk('real_stall',9.6,[['wood',wood,{color:'#c4a584'}],['paint',paint,{color:'#6fa493'}],['red',red,{mat:'Fabric',color:'#a43a3c',slot:'cloth'}],['cream',cream,{mat:'Fabric',color:'#fff2d6'}]])}
 return out};
