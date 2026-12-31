// Grumbold, the bridge troll: 24 studs, hunched, mossy, lonely; hat far too small, scarf he knitted himself, an empty jam jar on his belt. Owner: creatures.
// Look: groups {hold:'cup'|'jam'|'none'} (Anim/troll.luau sets it); colours: skin, skin2 (hands/face), nose, moss, stone, whisker, scarf, scarf2, cloth, patch, rope, hat, ribbon, eye, tooth, horn
import * as K from '../lib/kit.mjs';
import * as B from './_creature_lib.mjs';
import {photo} from './_photo.mjs';
const {T,V,lerp,cl,ss,sin,cos,PI,abs,max,min,exp,merge,mirror,put,limb,ball,shade}=K,{sweep,solid,horn,fbm,noise}=B;
export default function(k){
const m=k.model('troll',{height:24,pack:'creatures'}),R=K.rng(17);
const SK='#7c8569',SK2='#8b8f72';
m.bone('Root',null,[0,0,0]).bone('Hips','Root',[0,8.8,.4]).bone('Spine','Hips',[0,10.8,.4]).bone('Chest','Spine',[0,14.2,.6]).bone('Neck','Chest',[0,17.8,-1.2]).bone('Head','Neck',[0,18,-2.6]);
const rough=(g,a=.16,f=.75,s=0)=>{g=K.deform(g,(x,y,z)=>[x,y,z]);const p=g.attributes.position,n=g.attributes.normal;for(let i=0;i<p.count;i++){const d=(fbm(p.getX(i)*f+9+s,p.getY(i)*f+3,p.getZ(i)*f+5)-.5)*2*a;p.setXYZ(i,p.getX(i)+n.getX(i)*d,p.getY(i)+n.getY(i)*d,p.getZ(i)+n.getZ(i)*d)}g.computeVertexNormals();return g};
const mott=(g,lo=.68)=>shade(solid(g),(x,y,z)=>lerp(lo,1.05,ss(.25,.7,fbm(x*.55+4,y*.55+8,z*.55+1)))*lerp(.8,1,ss(.3,.6,noise(x*2.2,y*2.2,z*2.2))));
// ---- torso
const TP=[[0,21.2,1],[0,20,.7],[0,17.8,.2],[0,14.8,.1],[0,11.9,.1],[0,9.6,.3],[0,7.6,.4]],TF=[{w:1.6,a:1.2,b:.8},{w:4.1,a:2.9,b:2},{w:5.5,a:3.9,b:2.9},{w:5.3,a:3.4,b:3.6},{w:5.3,a:3,b:4.6},{w:4.5,a:2.9,b:3.8},{w:2.2,a:1.6,b:1.6}];
const tm=v=>{const{x,y,z}=v;let d=0;const ax=abs(x);
 d+=.55*K.gauss(ax,y,z,3,17.2,-3.1,2.1);// sagging chest
 d-=.4*K.gauss(ax,y,z,0,17,-3.4,1.2);d-=.35*K.gauss(x,y,z,0,16,4.2,1.6);// spine furrow
 const n=V(x,(y-14)*.25,z).normalize();return v.addScaledVector(n,d)};
const TS=sweep(TP,TF,{mod:tm});
const chest=rough(TS.mesh(0,.66,24,13,{r1:.84}),.32,.6),belly=rough(TS.mesh(.42,1,22,10,{sc:x=>lerp(.93,1,ss(0,.35,x))}),.2,.7);
const navel=shade(solid(put(ball(.32,.22,.2,8,6),0,11.4,-4.62)),()=>.25);
// stones that have grown into the shoulders
const stones=[];const stone=(x,y,z,r,s=1)=>{const g=K.deform(new T.IcosahedronGeometry(r,r>1.22?1:0),(a,b,c)=>{const h=.78+.42*noise(a*1.7+x*3,b*1.7+y,c*1.7+z);return[a*h,b*h*.8*s,c*h]});stones.push(shade(K.flat(put(solid(g),x,y,z,R()*3,R()*3,R())),(X,Y,Z,nx,ny)=>.75+.25*ny+R()*.1))};
for(const[x,y,z,r,s]of[[-3.3,19.8,2,1.7],[-4.9,18.7,1.2,1.25],[-1.6,20.9,2.1,1.2],[1.1,20.6,2.9,1.05],[3.9,19.4,2.2,1.35],[-4.2,17.2,3.1,1.1],[5,18.4,.8,.8],[-.4,18.6,4,.95],[2.6,17.6,3.9,.85]])stone(x,y,z,r,s);
m.piece('chest','Chest',mott(chest),{color:SK,slot:'skin',mat:'Slate'});
m.piece('belly','Spine',merge(mott(belly),navel),{color:SK2,slot:'skin2',mat:'Slate'});
m.piece('stones','Chest',merge(...stones),{color:'#6f6d66',slot:'stone',mat:'Rock',shape:'Block'});
// moss: blankets that follow the back + hanging strands
const mk=(u,t)=>{const n=fbm(u*9+3,t*11,2);return u>.02&&u<.48&&n>.36+.5*ss(.2,.62,t)?.6+n*.9:0};
const ragged=[];for(const s of[-1,1])for(let i=0;i<8;i++){const a=i/7*PI,p=V(s*(4.9+.7*sin(a)),19.75-i*.13-.3*cos(a)**2,2-i*.5),l=R.r(1.7,3.6);ragged.push({pts:[p,p.clone().add(V(s*1.5,-l*.28,0)),p.clone().add(V(s*(2.05-.2*abs(i-3.5)*.3),-l,-.1))],r:R.r(.3,.5),c:R.r(.75,1)})}for(let i=0;i<9;i++){const x=R.r(-1.7,1.7),y=R.r(14.6,16.6),z=-3.75-.12*(16.6-y)+abs(x)*.12,l=R.r(.7,1.4);ragged.push({pts:[[x,y,z+.25],[x,y-l*.4,z-.3],[x*1.05,y-l,z-.12]],r:R.r(.13,.22),c:R.r(.7,1)})}
m.piece('moss','Chest',merge(B.shingle(TS.S,.06,.6,13,30,{lift:.38,len:2.6,R,mask:mk,wd:.75,jit:.2,shade:.6}),B.shingle(TS.S,.08,.6,9,21,{lift:.62,len:3.1,R,mask:(u,t)=>mk(u+.07,t+.04),wd:.6,jit:.2}),K.strands(ragged,4,3)),{color:'#5f7a3a',slot:'moss',mat:'Grass',shape:'Block'});
// little garden: toadstools, a fern and a nest
const caps=[],stems=[];for(const[x,y,z,h,r]of[[-2.4,21.2,1.1,1,.55],[-1.75,21.6,1.7,.7,.38],[-2.9,20.9,.5,.6,.32],[3.1,20.2,2.9,.85,.45],[3.8,19.9,3.2,.55,.3]]){stems.push(solid(limb([[x,y-.4,z],[x+.05,y+h*.5,z],[x+.16,y+h,z-.05]],t=>r*(.34-.1*t),2,5)));caps.push(solid(put(K.lathe([[.001,.55],[.5,.42],[1,-.12],[.8,-.1],[.001,.05]],8),x+.16,y+h,z-.05,.12,0,-.15,r)))}
m.piece('caps','Chest',merge(...caps),{color:'#a8452c',slot:'caps',mat:'SmoothPlastic',shadow:false});
const twigs=[];for(let i=0;i<20;i++){const a=R()*6.28,r=R.r(.75,1),y=R.r(-.1,.4);twigs.push(solid(K.tube([[4.4+cos(a)*r,20.4+y,1+sin(a)*r],[4.4+cos(a+.5)*r*1.08,20.45+y,1+sin(a+.5)*r*1.08],[4.4+cos(a+1.1)*r,20.4+y*.8,1+sin(a+1.1)*r]],.075,2,3)))}
m.piece('nest','Chest',merge(...twigs,...stems),{color:'#a38a5e',slot:'twig',mat:'Wood',shadow:false});
// ---- head
const hc=[0,18.2,-4.6];
const hs=(X,Y,Z)=>{const x=abs(X),s=X<0?-1:1;let dx=0,dy=0,dz=0;const G=(cx,cy,cz,r)=>K.gauss(x,Y,Z,cx,hc[1]+cy,hc[2]+cz,r);
 dz-=.75*G(1.15,.95,-2.6,.85)+.35*G(0,1,-2.7,.7);dy+=.15*G(1.2,1.1,-2.5,.8);// brow
 dz+=.85*G(1.2,.18,-2.75,.62);// sockets
 dx+=.55*G(2.3,-.55,-1.7,1);dz-=.45*G(1.7,-.65,-2.3,.75);dy-=.25*G(2.2,-1,-1.7,1);// cheeks (sagging)
 dz-=.55*G(0,-1.05,-2.7,1.2);// muzzle
 dy-=.5*G(1.2,2.7,-.2,1.6)*0;
 return[X+s*dx,Y+dy,Z+dz]};
const headG=rough(K.deform(put(ball(2.75,2.55,2.6,28,20),...hc),hs),.1,1.1,3);
const bags=[1,-1].map(s=>solid(limb([[s*.62,hc[1]-.1,hc[2]-2.42],[s*1.2,hc[1]-.36,hc[2]-2.5],[s*1.85,hc[1]-.05,hc[2]-1.98]],t=>.24*sin(PI*cl(t,.05,.95)),7,7)));
const wr=[];for(let i=0;i<3;i++)wr.push(solid(limb([[-1.5+i*.2,hc[1]+1.3+i*.32,hc[2]-1.95+i*.3],[0,hc[1]+1.62+i*.33,hc[2]-2.16+i*.3],[1.5-i*.25,hc[1]+1.3+i*.32,hc[2]-1.95+i*.3]],t=>.12*sin(PI*cl(t,.05,.95)),7,5)));
const warts=[];for(const[x,y,z,r]of[[1.75,-1,-2.35,.19],[-2.05,.5,-1.9,.16],[-1.3,-1.35,-2.5,.14],[.9,1.75,-1.9,.17],[-2.35,-.2,-1.75,.22]])warts.push(solid(put(ball(r,r,r,5,4),x,hc[1]+y,hc[2]+z)));
m.piece('head','Head',merge(mott(headG,.74),...bags,...wr,...warts),{color:SK2,slot:'skin2',mat:'Slate'});
const neck=rough(sweep([[0,19,-.2],[0,18.4,-1.8],[0,17.7,-3.4]],[{w:2.9,a:2.6,b:2.6},{w:2.6,a:2.1,b:2.2},{w:1.7,a:1.4,b:1.7}],{}).mesh(0,1,18,7),.15);
m.piece('neck','Neck',mott(neck),{color:SK,slot:'skin',mat:'Slate',shadow:false});
// eyes
for(const[s,n]of[[1,'R'],[-1,'L']]){const l=n.toLowerCase(),e=[s*1.13,hc[1]+.2,hc[2]-2.12];m.bone('Eye'+n,'Head',e).bone('Lid'+n,'Head',e).bone('Brow'+n,'Head',[s*1.15,hc[1]+.95,hc[2]-2.6]);
 m.piece('eye_'+l,'Eye'+n,put(ball(.48,.48,.48,12,8),...e),{color:'#efe3c0',slot:'white',refl:.06,shadow:false});
 m.piece('iris_'+l,'Eye'+n,put(ball(.24,.24,.1,10,4),e[0],e[1],e[2]-.41),{color:'#8f5a1f',slot:'eye',refl:.05,shadow:false});
 m.piece('pupil_'+l,'Eye'+n,merge(shade(put(ball(.13,.135,.06,7,4),e[0],e[1],e[2]-.485),()=>1)),{color:'#160f0a',slot:'pupil',shadow:false});
 const lid=K.surf((u,v)=>{const a=lerp(-1.5,1.5,u),b=lerp(.3,3.1,v),r=.545;return[e[0]+r*sin(a)*(.15+abs(cos(b*.5))),e[1]+r*sin(b)*cos(a*.55),e[2]-r*cos(b)*cos(a*.75)]},8,6);
 m.piece('lid_'+l,'Lid'+n,B.both(lid),{color:SK2,slot:'skin2',mat:'Slate',shadow:false,tint:.92});
 // eyebrows of moss: droop outwards = sad
 const br=[];for(let i=0;i<10;i++){const q=i/9,x=s*lerp(.34,2.05,q),y=hc[1]+1.3-.05*sin(q*PI)-.62*q,z=hc[2]-2.95+.72*q*q;br.push({pts:[[x,y+.1,z+.15],[x+s*.18,y+.14,z-.28],[x+s*.42,y-.22-.25*q,z-.38]],r:.22,c:R.r(.75,1)})}
 m.piece('brow_'+l,'Brow'+n,K.strands(br,3,4),{color:'#5f7a3a',slot:'moss',mat:'Grass',shadow:false});
 // ear
 m.bone('Ear'+n,'Head',[s*2.5,hc[1]+.35,hc[2]+.35]);const er=K.surf((u,v)=>{const q=u*2*PI,w=[.45,1.05,1.12,.75,.08][Math.round(v*4)]||.1,t=v;const cx=2.35+t*2.6,cy=hc[1]+.45-t*t*1.7+.35*sin(t*PI),cz=hc[2]+.35+t*.75;return[cx+.25*sin(q)*w,cy+cos(q)*w*.85,cz+sin(q)*w*.32-.16*cos(2*q)*w]},14,4);
 const E=merge(mott(er,.8),shade(solid(put(ball(.75,.5,.12,10,6),3.3,hc[1]+.42,hc[2]+.32,0,-.32,-.35)),()=>.55));m.piece('ear_'+l,'Ear'+n,s>0?E:mirror(E),{color:SK2,slot:'skin2',mat:'Slate',shape:'Block'});
 // whiskers: long, stiff, catching light
 m.bone('Whisk'+n,'Head',[s*.95,hc[1]-1.05,hc[2]-3.1]);const wh=[];for(let i=0;i<6;i++){const a=lerp(.42,-.5,i/5),L=R.r(2.7,3.9)*(1-.1*abs(i-2.5));wh.push({pts:[[s*(.85+.05*i),hc[1]-.95-.1*i,hc[2]-3.05],[s*(.85+L*.45),hc[1]-.95-.1*i+a*L*.5+.2,hc[2]-3.35],[s*(.85+L),hc[1]-1.15-.1*i+a*L*.75-.35,hc[2]-2.7]],r:.055})}
 m.piece('whisk_'+l,'Whisk'+n,K.strands(wh,4,3),{color:'#e9dcb0',slot:'whisker',mat:'SmoothPlastic',refl:.1,shadow:false,shape:'Block'})}
// nose: a great sad potato
m.bone('Nose','Head',[0,hc[1]-.05,hc[2]-2.7]);
const nz=rough(K.deform(sweep([[0,hc[1]+.75,hc[2]-2.35],[0,hc[1]+.35,hc[2]-3.05],[0,hc[1]-.35,hc[2]-3.7],[0,hc[1]-1.05,hc[2]-3.85],[0,hc[1]-1.55,hc[2]-3.45]],[{w:.3,a:.3,b:.3},{w:.46,a:.45,b:.45},{w:.84,a:.84,b:.75},{w:.98,a:.92,b:.85},{w:.35,a:.35,b:.35}]).mesh(0,1,14,9),(x,y,z)=>{const g=K.gauss(abs(x),y,z,.95,hc[1]-1.05,hc[2]-3.4,.45);return[x+(x<0?-1:1)*g*.3,y-g*.05,z]}),.07,1.6);
const nost=[1,-1].map(s=>shade(solid(put(ball(.2,.13,.22,8,5),s*.45,hc[1]-1.62,hc[2]-3.72,.5)),()=>.12));
m.piece('nose','Nose',merge(mott(nz,.8),...nost),{color:'#a08268',slot:'nose',mat:'Slate',shadow:false});
// jaw with underbite and two blunt tusks, moss beard on its own spring bone
m.bone('Jaw','Head',[0,hc[1]-1.1,hc[2]-.2]);
const jw=rough(sweep([[0,hc[1]-1.75,hc[2]-3.15],[0,hc[1]-1.85,hc[2]-2.6],[0,hc[1]-1.85,hc[2]-1.4],[0,hc[1]-1.6,hc[2]-.1],[0,hc[1]-1.3,hc[2]+.7]],[{w:.75,a:.2,b:.35,e:2.6},{w:1.75,a:.38,b:.85,e:2.6},{w:2.3,a:.45,b:1.1},{w:2.35,a:.6,b:1},{w:1.4,a:.4,b:.5}]).mesh(0,1,18,8),.08,1.2);
const lip=solid(limb([[-1.75,hc[1]-1.62,hc[2]-2.2],[-1,hc[1]-1.42,hc[2]-3.02],[0,hc[1]-1.36,hc[2]-3.3],[1,hc[1]-1.42,hc[2]-3.02],[1.75,hc[1]-1.62,hc[2]-2.2]],t=>.2+.12*sin(PI*t),8,6));
m.piece('jaw','Jaw',merge(mott(jw,.74),shade(lip,()=>.86)),{color:SK2,slot:'skin2',mat:'Slate',shape:'Ball'});
m.piece('tusks','Jaw',merge(...[1,-1].map(s=>horn([[s*1.12,hc[1]-1.65,hc[2]-2.75],[s*1.25,hc[1]-1.1,hc[2]-3.05],[s*1.16,hc[1]-(s>0?.35:.6),hc[2]-2.98]],s>0?.25:.21,{seg:6,rs:7})),...[-.55,-.15,.3].map(x=>solid(put(new T.BoxGeometry(.3,.42,.2),x,hc[1]-1.28,hc[2]-2.95,0,0,x*.3)))),{color:'#d9c89a',slot:'tooth',shadow:false,shape:'Block'});
m.piece('mouth','Head',solid(put(ball(1.75,.42,1.5,12,6),0,hc[1]-1.45,hc[2]-1.4)),{color:'#3a1f1c',slot:'mouth',shadow:false});
m.bone('Beard','Jaw',[0,hc[1]-2.5,hc[2]-2.2]);const bd=[];for(let i=0;i<26;i++){const q=R.r(-1,1),d=R(),x=q*2.05,z=hc[2]-2.75+abs(q)**2*1.9+d*.7,y=hc[1]-2.05-.3*d+.35*q*q,l=R.r(1.4,3.1)*(1-.45*abs(q));bd.push({pts:[[x,y+.25,z+.15],[x*1.04,y-l*.45,z-.32],[x*.92+R.r(-.2,.2),y-l,z+.12]],r:R.r(.2,.34),c:R.r(.7,1)})}
m.piece('beard','Beard',K.strands(bd,4,3),{color:'#6d8443',slot:'moss',mat:'Grass',shape:'Block'});
// moss hair fringe + the hat
const hr=[];for(let i=0;i<26;i++){const a=lerp(-2.6,2.6,i/25)+R.r(-.1,.1),r=2.35,x=sin(a)*r,z=hc[2]+cos(a)*r*.95+.1,y=hc[1]+1.45+.35*cos(a);const l=R.r(.9,2.1);hr.push({pts:[[x*.8,y+.55,z-(z-hc[2])*.2],[x*1.12,y,z+(z-hc[2])*.1],[x*1.18,y-l,z+(z-hc[2])*.06]],r:R.r(.27,.42),c:R.r(.7,1)})}
m.piece('hair','Head',K.strands(hr,4,3),{color:'#5f7a3a',slot:'moss',mat:'Grass',shape:'Block'});
m.bone('Hat','Head',[.55,hc[1]+2.45,hc[2]-.2]);
const hp=g=>put(g,.55,hc[1]+2.42,hc[2]-.2,-.1,.3,-.24);
m.piece('hat','Hat',merge(solid(hp(K.lathe([[.001,1.75],[.72,1.72],[.88,1.6],[.84,1.0],[.8,.16],[1.3,.1],[1.42,.2],[1.44,.1],[1.3,0],[.001,0]],14))),shade(solid(hp(put(ball(.3,.06,.22,6,4),.3,1.76,.1))),()=>.4)),{color:'#3b3230',slot:'hat',mat:'Fabric',shape:'Cylinder'});
m.piece('ribbon','Hat',merge(solid(hp(K.cyl(.845,.835,.3,18).translate(0,.34,0))),solid(hp(horn([[.8,.4,-.1],[1.05,1.1,0],[.95,1.9,.35]],.13,{seg:6,rs:5,flat:.4})))),{color:'#7c1526',slot:'ribbon',mat:'Fabric',shadow:false,shape:'Cylinder'});
// ---- scarf (stripes = two pieces) with a tail on its own bone
const sr=q=>{const a=q*2*PI;return V(sin(a)*(3.5+.15*sin(a*3)),17.35+.75*cos(a)+.12*sin(a*5),-1.35+cos(a)*2.9)};const sf=(o,par)=>{const g=[];for(let i=0;i<14;i++)if(i%2==par){const a=i/14,b=(i+1.05)/14;g.push(solid(limb([sr(a),sr((a+b)/2),sr(b)],t=>.8,2,8)))}return g};
m.bone('Scarf','Chest',[-1.7,17,-4]);
const tail=par=>{const g=[];for(let i=0;i<8;i++)if(i%2==par){const y=16.9-i*.72,x=-1.75-.05*i,z=-4.35-.25*sin(i*.6)-.05*i;g.push(solid(put(sweep([[0,.42,0],[0,0,0],[0,-.42,0]],[{w:.6,a:.13,b:.13,e:3},{w:.64,a:.19,b:.19,e:3},{w:.6,a:.13,b:.13,e:3}]).mesh(0,1,10,2),x,y,z,-.12+.05*i,.12,.04*sin(i))))}if(par)for(let i=0;i<6;i++)g.push(K.strands([{pts:[[-2.65+i*.21,11.55,-4.9],[-2.65+i*.22,11.1,-4.95],[-2.68+i*.23,10.7,-4.85]],r:.08}],3,4));return g};
m.piece('scarf_a','Chest',merge(...sf(0,0)),{color:'#b5622d',slot:'scarf',mat:'Fabric',shape:'Block'});m.piece('scarf_b','Chest',merge(...sf(0,1)),{color:'#71828e',slot:'scarf2',mat:'Fabric',shape:'Block'});
m.piece('tail_a','Scarf',merge(...tail(0)),{color:'#b5622d',slot:'scarf',mat:'Fabric',shape:'Block'});m.piece('tail_b','Scarf',merge(...tail(1)),{color:'#71828e',slot:'scarf2',mat:'Fabric',shape:'Block'});
// ---- kilt of old sailcloth, rope belt, dangling treasures
const kilt=K.surf((u,v)=>{const q=u*2*PI,f=sin(q*9)*.22*v+sin(q*5+1)*.18*v,w=lerp(4.95,5.5,v)+f,d=lerp(3.95,4.4,v)+f,hem=(.35*sin(q*7)+.25*sin(q*13))*ss(.7,1,v);return[cos(q)*w,lerp(9.9,5.5,v)+hem,sin(q)*d+lerp(-.35,0,v)]},38,4,true);
m.piece('kilt','Hips',shade(B.both(solid(kilt)),(x,y,z)=>{const q=Math.atan2(z,x);return lerp(1,.62,ss(-.2,.9,-sin(q*9)))*lerp(.7,1,ss(5,7,y))*(.9+.1*noise(x*3,y*3,z*3))*(1-.42*ss(.45,.6,noise(x*.55,y*.5,z*.55+9)))*(1-.4*ss(7.2,5.4,y+1.4*noise(x*.8,1,z*.8)))}),{color:'#8f7c5a',slot:'cloth',mat:'Fabric',shape:'Cylinder'});
const pat=[];for(const[q,v,w,h,r]of[[-1.2,.55,1.5,1.4,.1],[-2.1,.4,1.1,1.5,-.15],[.9,.6,1.6,1.2,.2],[2.3,.5,1.3,1.5,-.1],[-.3,.35,1,1.1,.12]]){const g=K.surf((a,b)=>{const qq=q+(a-.5)*w/5,vv=v+(b-.5)*h/4.4,f=sin(qq*9)*.22*vv+sin(qq*5+1)*.18*vv;return[cos(qq)*(lerp(5.02,5.57,vv)+f),lerp(9.9,5.5,vv)+(a-.5)*r*2,sin(qq)*(lerp(4.02,4.47,vv)+f)+lerp(-.35,0,vv)]},6,3);pat.push(B.both(g))}
m.piece('patches','Hips',merge(...pat),{color:'#5d6f7d',slot:'patch',mat:'Fabric',shadow:false,shape:'Block'});
const belt=[0,.33].map(o=>solid(new T.TubeGeometry(new T.CatmullRomCurve3(Array.from({length:16},(_,i)=>{const q=i/16*2*PI;return V(cos(q)*5.0,9.75-o+.1*sin(q*4+o*9),sin(q)*4.0-.35)}),true),28,.24,5,true)));
const knot=[solid(put(ball(.5,.45,.4,8,6),1.6,9.55,-4.35)),K.strands([{pts:[[1.6,9.5,-4.5],[1.9,8.6,-4.85],[1.7,7.4,-4.9]],r:.2},{pts:[[1.6,9.5,-4.5],[1.3,8.8,-4.85],[1.15,8,-4.85]],r:.2}],4,4)];
m.piece('rope','Hips',merge(...belt,...knot),{color:'#b79c66',slot:'rope',mat:'Fabric',shape:'Cylinder'});
m.bone('Dangle','Hips',[-2.6,9.5,-4.1]);
const J0=[-2.7,7.6,-4.75];m.piece('jar','Dangle',solid(put(K.lathe([[.001,-.7],[.58,-.7],[.66,-.55],[.66,.4],[.5,.62],[.5,.8],[.001,.8]],9),...J0,0,0,.06)),{color:'#b9d2c8',slot:'glass',mat:'Glass',trans:.45,shadow:false,shape:'Cylinder'});
m.piece('jar_lid','Dangle',merge(solid(put(K.lathe([[.001,.98],[.5,.96],[.58,.88],[.56,.7],[.001,.7]],9),...J0,0,0,.06)),solid(K.tube([[-2.6,9.4,-4.2],[-2.75,8.9,-4.7],[-2.72,8.5,-4.76]],.07,5,5)),...[0,1,2].map(i=>solid(put(new T.TorusGeometry(.32,.08,4,8),-3.75-i*.1,8.6-i*.5,-3.9+.05*i,.2,.9+i*.5,0)))),{color:'#a4552f',slot:'metal2',mat:'CorrodedMetal',shadow:false,shape:'Cylinder'});
// ---- limbs
function side(s,n){const X=g=>s>0?g:mirror(g),x=v=>[v[0]*s,v[1],v[2]],l=n.toLowerCase();
 const sh=[4.7,17.3,.4],el=[7.1,11.6,1.2],wr=[7.6,6,-1.2];m.bone('Shoulder'+n,'Chest',x(sh)).bone('Elbow'+n,'Shoulder'+n,x(el)).bone('Hand'+n,'Elbow'+n,x(wr));
 const ua=rough(sweep([[3.6,18.6,.4],[5,17.6,.4],[6.3,15,.7],[7,12.2,1.1],[7.2,10.8,1.1]],[{w:1.2,a:1.5,b:1.4},{w:2.0,a:2.3,b:2.2},{w:1.75,a:1.95,b:1.95},{w:1.45,a:1.5,b:1.5},{w:.6,a:.7,b:.7}]).mesh(0,1,12,8),.18,.9,s);
 m.piece('uparm_'+l,'Shoulder'+n,X(mott(ua)),{color:SK,slot:'skin',mat:'Slate'});
 const fa=rough(sweep([[7.1,12.5,1.5],[7.2,11.3,1.1],[7.5,9,.2],[7.6,6.7,-.9],[7.6,5.6,-1.3]],[{w:.7,a:.8,b:.7},{w:1.55,a:1.7,b:1.55},{w:1.85,a:1.95,b:1.85},{w:1.3,a:1.3,b:1.3},{w:.8,a:.8,b:.8}]).mesh(0,1,12,8),.18,.9,s+4);
 m.piece('forearm_'+l,'Elbow'+n,X(mott(fa,.7)),{color:SK,slot:'skin',mat:'Slate'});
 // hand: palm, four fingers on one curling bone, thumb. relaxed, knuckles forward
 const palm=rough(sweep([[7.6,6.5,-1.1],[7.55,5.4,-1.4],[7.45,4.2,-1.6],[7.4,3.6,-1.65]],[{w:.7,a:1,b:.95},{w:.85,a:1.35,b:1.3},{w:.8,a:1.45,b:1.45},{w:.5,a:1.2,b:1.2}]).mesh(0,1,12,6),.08);
 m.piece('palm_'+l,'Hand'+n,X(mott(palm,.8)),{color:SK2,slot:'skin2',mat:'Slate'});
 m.bone('Fingers'+n,'Hand'+n,x([7.4,4,-1.6])).bone('Tips'+n,'Fingers'+n,x([7.3,2.3,-1.75])).bone('Thumb'+n,'Hand'+n,x([7,5,-2.6]));
 const f1=[],f2=[],nl=[];for(let i=0;i<4;i++){const z=-2.85+i*.86,r=[.42,.46,.45,.37][i],dl=[0,-.15,-.1,.3][i];f1.push(solid(limb([[7.4,4.5,z*.95-.02],[7.42,3.5,z],[7.32,2.45+dl,z],[7.25,2.1+dl,z]],t=>r*(1+.12*sin(t*9))*(t>.97?.5:1),4,7)));f2.push(solid(limb([[7.32,2.6+dl,z],[7.2,1.9+dl,z],[6.95,1.15+dl,z],[6.85,.95+dl,z]],t=>r*(1.02-.16*t)*(t>.97?.35:1),4,7)));nl.push(solid(put(ball(.12,.26,.27,5,4),7.18,1.3+dl,z,0,0,-.35)))}
 m.piece('fingers_'+l,'Fingers'+n,X(mott(merge(...f1),.82)),{color:SK2,slot:'skin2',mat:'Slate',shape:'Block'});
 m.piece('tips_'+l,'Tips'+n,X(merge(mott(merge(...f2),.82),...nl.map(g=>shade(g,()=>.55)))),{color:SK2,slot:'skin2',mat:'Slate',shape:'Block'});
 m.piece('thumb_'+l,'Thumb'+n,X(mott(solid(limb([[7.35,5.4,-2.1],[6.95,4.8,-2.75],[6.6,3.9,-3.1],[6.45,3.1,-3.05],[6.4,2.85,-3]],t=>.5*(1.05-.25*t)*(t>.97?.4:1),6,7)),.82)),{color:SK2,slot:'skin2',mat:'Slate',shape:'Block'});
 // legs
 const hi=[2.5,8.4,.4],kn=[3.3,4.9,-.7],an=[3.3,1.7,.6];m.bone('Hip'+n,'Hips',x(hi)).bone('Knee'+n,'Hip'+n,x(kn)).bone('Foot'+n,'Knee'+n,x(an));
 m.piece('thigh_'+l,'Hip'+n,X(mott(rough(sweep([[2.3,9.3,.5],[2.7,8,.3],[3.15,5.9,-.4],[3.3,4.7,-.7],[3.3,4.1,-.6]],[{w:1.4,a:1.6,b:1.5},{w:2.0,a:2.2,b:2.1},{w:1.8,a:1.9,b:1.8},{w:1.45,a:1.45,b:1.45},{w:.6,a:.6,b:.6}]).mesh(0,1,12,6),.15))),{color:SK,slot:'skin',mat:'Slate'});
 m.piece('shin_'+l,'Knee'+n,X(mott(rough(sweep([[3.3,5.8,-.5],[3.3,4.8,-.7],[3.35,3.2,-.1],[3.3,1.9,.5],[3.3,1.2,.7]],[{w:.7,a:.7,b:.8},{w:1.5,a:1.45,b:1.6},{w:1.5,a:1.65,b:1.45},{w:1.3,a:1.3,b:1.3},{w:1,a:1,b:1}]).mesh(0,1,12,6),.14))),{color:SK,slot:'skin',mat:'Slate'});
 const ft=[rough(sweep([[3.4,.95,-2.2],[3.4,1.05,-1.2],[3.35,1.25,.2],[3.3,1.15,1.3],[3.3,.95,1.8]],[{w:1.4,a:.45,b:.8,e:2.4},{w:1.7,a:.75,b:.95,e:2.5},{w:1.5,a:1.05,b:1.15,e:2.5},{w:1.25,a:.95,b:1.1,e:2.4},{w:.6,a:.5,b:.7}]).mesh(0,1,14,7),.07)];const tn=[];
 for(const[tx,r,z]of[[2.25,.66,-3.1],[3.2,.52,-3.3],[4.05,.46,-3.1],[4.75,.4,-2.7]]){ft.push(solid(limb([[lerp(tx,3.4,.25),.75,-1.9],[tx,r*1.05,z+.5],[tx+.02,r*.95,z-.1],[tx+.02,r*.9,z-.3]],t=>r*(.95+.15*sin(t*7))*(t>.97?.4:1),5,7)));tn.push(shade(solid(put(ball(r*.62,r*.2,r*.55,6,3),tx,r*1.62,z-.05,.45)),()=>.55))}
 m.piece('foot_'+l,'Foot'+n,X(merge(mott(merge(...ft),.76),...tn)),{color:SK2,slot:'skin2',mat:'Slate',shape:'Block'})}
side(1,'R');side(-1,'L');
// ---- things he holds in his left hand (between finger and thumb)
m.bone('Hold','HandL',[-6.6,3,-3.1]);const H=[-6.45,2.75,-3.5];
m.piece('cup','Hold',merge(solid(put(K.lathe([[.001,-.42],[.3,-.42],[.34,-.34],[.62,.05],[.72,.42],[.66,.42],[.56,.06],[.001,-.2]],12),...H,0,0,0,1.25)),solid(put(new T.TorusGeometry(.3,.08,5,10),H[0]+.95,H[1]+.05,H[2]))),{color:'#e9e2cf',slot:'china',mat:'SmoothPlastic',refl:.06,group:'hold:cup',shadow:false,shape:'Cylinder'});
m.piece('jam','Hold',merge(solid(put(K.lathe([[.001,-.6],[.52,-.6],[.6,-.45],[.6,.35],[.46,.55],[.46,.62],[.001,.62]],14),...H))),{color:'#8e1f3a',slot:'jam',mat:'Glass',trans:.12,group:'hold:jam',shadow:false,shape:'Cylinder'});
// he is made of the hill he sits on: photographed stone with the lichen still on it, real moss, sacking and canvas
photo(m,{skin:'boulder',slots:['skin','skin2','stone'],tile:7,lift:1.15});photo(m,{skin:'boulder',slots:['nose'],tile:4,tint:'#e0b79c',lift:1.1});photo(m,{skin:'moss',slots:['moss'],tile:4,lift:1.5});
photo(m,{skin:'canvas',slots:['cloth'],tile:3.2,tint:'#d8c9a6',lift:1.25});photo(m,{skin:'jute',slots:['rope'],tile:2.5});photo(m,{skin:'canvas',slots:['patch'],tile:2.5,tint:'#7f97a8'});photo(m,{skin:'canvas',slots:['scarf'],tile:2,tint:'#b5622d'});photo(m,{skin:'canvas',slots:['scarf2'],tile:2,tint:'#8396a3'});photo(m,{skin:'canvas',slots:['hat'],tile:2.5,tint:'#4d423f'});photo(m,{skin:'canvas',slots:['ribbon'],tile:2.5,tint:'#8f1c30'});
return m}
