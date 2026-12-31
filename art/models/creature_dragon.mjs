// The dragon (3 kinds by Look). Owner: creatures. ~74 long nose to tail, ~90 across the wings, 12 at the back, head rests at 25.
// Look: groups {type:'cinder'|'tempest'|'pale', wound:'plate'|'open'}; colours: scales, scales2 (head/legs), horn, membrane, claw, eye, pupil, glow (throat+chest), cracks, sail, moss, mouth, teeth, plate, wound
import * as K from '../lib/kit.mjs';
import {photo} from './_photo.mjs';
import * as B from './_creature_lib.mjs';
const {T,V,lerp,cl,ss,sin,cos,PI,abs,max,min,merge,mirror,put,limb,ball}=K,{sweep,shingle,solid,horn,spike,blade,both,crack}=B;
export default function(k){
const m=k.model('dragon',{height:30,pack:'creatures'}),R=K.rng(41);
// ------------------------------------------------------------ one spine curve from the back of the skull to the tail tip
const P=[],F=[];const A=(y,z,w,a,b,e=2)=>{P.push([0,y,z]);F.push({w,a,b,e})};
A(25.1,-26.6,1.55,1.5,1.35);A(25.3,-23.6,1.65,1.6,1.45);A(24.2,-20.2,1.75,1.7,1.65);A(21.8,-17.4,1.95,1.9,1.9);A(18.9,-15,2.25,2.15,2.2);A(16.1,-12.5,2.7,2.5,2.8);A(14.2,-9.6,3.5,3.1,4);
A(13.6,-6,4.35,3.9,5.3,2.2);A(13.3,-2,4.5,3.9,5.4,2.2);A(13,2.5,4.05,3.5,4.5);A(12.8,6.5,3.7,3.5,3.8);A(12.6,10,3.4,3.4,3.3);A(11.7,14,2.45,2.5,2.4);
A(10.3,18,1.95,2,1.9);A(8.7,22,1.55,1.6,1.5);A(7.2,25.9,1.22,1.25,1.2);A(6,29.8,.95,1,.95);A(5.2,33.6,.72,.75,.72);A(4.8,37.2,.5,.52,.5);A(4.9,40.5,.26,.28,.26);
const D=sweep(P,F),S=D.S,N=P.length-1,tz=i=>i/N; // t at path point i  (centripetal curve: getPoint(i/N) = point i)
const at=i=>P[i];
// ------------------------------------------------------------ bones
m.bone('Root',null,[0,0,0]).bone('Hips','Root',[0,12.7,8]).bone('Belly','Hips',[0,13,4]).bone('Chest','Belly',[0,13.4,-2]);
const nk=[6,5,4,3,2,1].map((i,j)=>['Neck'+(j+1),i]);let par='Chest';for(const[n,i]of nk){m.bone(n,par,at(i));par=n}
m.bone('Head',par,[0,25.1,-26.6]);
par='Hips';for(let j=0;j<8;j++){m.bone('Tail'+(j+1),par,at(11+j));par='Tail'+(j+1)}
// ------------------------------------------------------------ body segments: tube + lapped scales + (horn colour) belly scutes and back spines
const bell=u=>{const q=u*360;return q>228&&q<312}; // where the belly scutes sit
const segs=[ // name, i0, i1, rows, cols, spine count, spine height
 ['Neck6',.15,1.12,5,13,3,1],['Neck5',1,2.12,5,13,3,1.15],['Neck4',2,3.12,5,14,3,1.3],['Neck3',3,4.12,5,15,3,1.5],['Neck2',4,5.15,5,17,3,1.7],['Neck1',5,6.3,6,19,3,1.9],
 ['Chest',5.95,8.5,10,25,5,2.3],['Belly',8.2,10.1,8,25,4,2.2],['Hips',9.8,11.7,8,24,4,2],
 ['Tail1',11.3,12.12,4,19,2,1.8],['Tail2',12,13.12,5,17,3,1.6],['Tail3',13,14.12,6,14,3,1.4],['Tail4',14,15.12,6,12,3,1.2],['Tail5',15,16.12,6,11,3,1],['Tail6',16,17.12,6,9,3,.8],['Tail7',17,18.1,5,8,3,.6],['Tail8',18,19,5,7,0,0]];
const R1=j=>j%2?.93:1;
const spine=(i,h,l)=>{const f=D.fr(tz(i)),p=S(.25,tz(i),-.12);return blade(p,f.up.clone().addScaledVector(f.d,.75),f.d,h,l,.22+h*.09,.35)};
const joined=n=>/Tail[5-8]/.test(n); // thin tail end: one piece per bone
for(const[n,i0,i1,rows,cols,ns,sh]of segs){const t0=tz(i0),t1=tz(i1);
 const body=D.mesh(t0-(i0>.5?.12:0)/N,t1,14,5,{sc:x=>lerp(.9,.97,ss(0,.35,x))});
 const sc=shingle(S,t0-.02/N,t1-.12/N,rows,cols,{lift:.2+.028*F[Math.round(i0)].w*2,len:1.75,R,mask:(u,t)=>bell(u)?0:1+.35*ss(.12,0,abs(u-.25))});
 const skin=[K.shade(body,()=>.5),sc],hard=[];
 // belly scutes: broad overlapping plates
 const nb=n[0]=='N'?4:n[0]=='T'?4:n=='Chest'?7:5,dt=(t1-t0)/nb;
 for(let j=0;j<nb;j++){const a=t0+dt*j-dt*.12,b=a+dt*1.32;const V3=[0,.45,1,1.02],LF=[.02,.3,.62,.05],CO=[.5,.85,1,.45];const w=F[Math.min(N,Math.round(lerp(i0,i1,.5)))].w,pos=[],col=[],nu=6;const pt=(i,k)=>{const u=i/nu,q=lerp(.615,.885,u),e=1-abs(u*2-1)**3,t=lerp(a,b-(1-e)*dt*.4,min(1,V3[k]));return S(q,t,LF[k]*(.55+.45*e)*min(1,.35+w*.2)+.03)};const mid=nearest(pt(3,1));for(let k=0;k<3;k++)for(let i=0;i<nu;i++){const A=pt(i,k),C=pt(i+1,k),E=pt(i,k+1),G=pt(i+1,k+1),out=A.clone().sub(mid),f=C.clone().sub(A).cross(E.clone().sub(A)).dot(out)>0,ca=CO[k]*R1(j),cb=CO[k+1]*R1(j);for(const[tr,cc]of(k==2&&0)?[]:[[[A,C,E],[ca,ca,cb]],[[C,G,E],[ca,cb,cb]]]){const o=f?[0,1,2]:[0,2,1];for(const z of o){pos.push(...tr[z].toArray());col.push(cc[z],cc[z],cc[z])}}}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(pos,3));g.setAttribute('color',new T.Float32BufferAttribute(col,3));g.computeVertexNormals();hard.push(g)}
 // back spines: tall-short rhythm
 for(let j=0;j<ns;j++){const i=lerp(i0+.12,min(i1,11.9+99)-.12,(j+.5)/ns),h=sh*(j%2?.72:1)*R.r(.9,1.1);hard.push(spine(i,h,h*1.15));}
 if(n=='Chest'||n=='Hips'||n=='Belly')for(const s of[-1,1])for(let j=0;j<ns;j++){const i=lerp(i0+.2,i1-.2,(j+.5)/ns),p=S(.25-s*.075,tz(i),-.05),f=D.fr(tz(i));hard.push(blade(p,f.up.clone().addScaledVector(f.s,s*.5).addScaledVector(f.d,.8),f.d,sh*.42,1,.2,.4))}
 if(n=='Tail8'){const f=D.fr(1),p=V(...at(19));/* arrow blade */const bl=K.extrude([[0,-3.6],[.55,-1.6],[1.55,.2],[.62,.1],[.25,1.6],[-.25,1.6],[-.62,.1],[-1.55,.2],[-.55,-1.6]],.16,.1);hard.push(solid(put(bl,p.x,p.y+.1,p.z+.4,-PI/2,0,PI)))}
 if(joined(n))m.piece(n.toLowerCase(),n,merge(...skin,...hard.map(g=>K.shade(g,()=>.8))),{color:'#34343a',slot:'scales',mat:'Slate',shape:'Ball'});
 else{m.piece(n.toLowerCase(),n,merge(...skin),{color:'#34343a',slot:'scales',mat:'Slate',shape:'Ball'});m.piece(n.toLowerCase()+'_horn',n,merge(...hard),{color:'#6d6258',slot:'horn',mat:'Limestone',shape:'Block',shadow:false})}}
function fixW(g){// open sheet: make it face down/out from the spine
 g=K.merge(g);const p=g.attributes.position;let s=0;const a=V(0,0,0),b=V(0,0,0),c=V(0,0,0);for(let i=0;i<p.count;i+=3){a.fromBufferAttribute(p,i);b.fromBufferAttribute(p,i+1).sub(a);c.fromBufferAttribute(p,i+2).sub(a);b.cross(c);const ax=nearest(a);s+=b.dot(a.clone().sub(ax))}return s<0?B.flip(g):B.fixN(g)}
function nearest(a){let best=1e9,r;for(let i=0;i<=80;i++){const q=D.C.getPoint(i/80),d=q.distanceToSquared(a);if(d<best){best=d;r=q}}return r}
// ------------------------------------------------------------ head
const hy=25.1,hz=-26.6;
const skullP=[],skullF=[];const H=(z,y,w,a,b,e=2.3)=>{skullP.push([0,hy+y,hz+z]);skullF.push({w,a,b,e})};
H(1,-.1,1.1,.9,.8);H(0,0,1.75,1.45,1.0);H(-1.3,.05,2.15,1.65,1.0);H(-2.6,.05,2.05,1.6,.75,2.6);H(-3.9,-.05,1.5,1.15,.6,2.6);H(-5.3,-.2,1.18,.85,.5,2.7);H(-6.8,-.3,1.12,.9,.45,2.7);H(-8,-.4,1.0,.85,.45,2.6);H(-8.9,-.6,.55,.45,.35);
const g3=(x,y,z,cx,cy,cz,r)=>K.gauss(x,y,z,cx,hy+cy,hz+cz,r);
const skullMod=(v)=>{const x=abs(v.x),s=v.x<0?-1:1;let y=v.y,z=v.z,dx=0,dy=0;
 const soc=g3(x,y,z,1.95,.75,-2.95,.72);dx-=soc*.75; // eye socket
 dy+=g3(x,y,z,1.55,1.5,-2.7,.8)*.55; // brow
 dx+=g3(x,y,z,1.9,-.35,-1.4,1)*.4; // cheek
 const nz=g3(x,y,z,.62,.45,-8.1,.42);dy+=nz*.4;dx+=g3(x,y,z,.95,.2,-7.9,.5)*.22; // nostril swelling
 const nh=g3(x,y,z,.8,.42,-8.55,.2);z+=nh*.35;dy-=nh*.12;
 dy+=.13*sin((z-hz)*2.1)*ss(-.9,-.2,(y-hy)<0?-1+0:0); // nothing on top
 if(y<hy-.35)dy+=.16*sin((z-hz)*1.7+.6)*ss(-1.5,-3,z-hz); // wavy lip
 return V(s*max(0,x+dx),y+dy,z)};
const SK=sweep(skullP.reverse(),skullF.reverse(),{mod:skullMod}); // front -> back so scales lap backwards
const skull=SK.mesh(0,1,28,26);
const eyeAt=[1.55,hy+.72,hz-3.05];const nos=[.66,hy+.2,hz-8.45];
const skM=(u,t)=>{const v=SK.S(u,t);const d=Math.hypot(abs(v.x)-1.7,v.y-eyeAt[1],v.z-eyeAt[2]);if(d<.66||Math.hypot(abs(v.x)-nos[0],v.y-nos[1],v.z-nos[2])<.3)return 0;if(v.y<(v.z<hz-7.7?hy-.95:hy-.35))return 0;return .55+.45*ss(.2,.8,t)};
const headSc=merge(shingle(SK.S,.004,.98,22,20,{lift:.15,len:1.7,R,mask:skM}));
// lip plates along the upper jaw
const lips=[];for(const s of[0,1])for(let i=0;i<12;i++){const t=lerp(.05,.66,i/11),u=s?.515:.985;const p=SK.S(u,t,0),q=SK.S(u,min(1,t+.03),0).sub(p).normalize();const g=new T.BoxGeometry(.16,.42,.6);const o=new T.Object3D();o.position.copy(p);o.lookAt(p.clone().add(q));o.updateMatrix();lips.push(solid(g.clone().applyMatrix4(o.matrix)))}
// brow shelves + cheek plates that make the scowl
const brow=[1,-1].map(s=>horn([[s*.62,hy+.3,hz-5.3],[s*.95,hy+.92,hz-4.7],[s*1.5,hy+1.22,hz-3.8],[s*2.12,hy+1.28,hz-2.6],[s*2.4,hy+1.55,hz-1.2]],.5,{seg:8,rs:7}));
const rim=[1,-1].flatMap(s=>Array.from({length:9},(_,i)=>{const a=lerp(-2.9,.35,i/8),c=[s*(eyeAt[0]+.33),eyeAt[1]+sin(a)*.5,eyeAt[2]-cos(a)*.52];return solid(put(new T.BoxGeometry(.2,.2,.3),...c,a+PI/2,0,0))}));
// muzzle: rostral shield plates and flared nostrils
const rost=[];{const sh=(w,h)=>[[-w,.3*h],[0,h],[w,.3*h],[w*.72,-.6*h],[0,-h],[-w*.72,-.6*h]];rost.push(solid(put(K.extrude(sh(.5,.62),.12,.09),0,hy-.62,hz-8.93,-.12)));for(const s of[1,-1]){rost.push(solid(put(K.extrude(sh(.4,.52),.1,.08),s*.62,hy-.66,hz-8.62,-.1,-s*.8)));
 rost.push(K.shade(solid(put(ball(.2,.15,.26,8,6),s*.6,hy-.02,hz-8.72,.5,-s*.5)),()=>.04));rost.push(horn([[s*.36,hy-.16,hz-8.85],[s*.42,hy+.18,hz-8.92],[s*.72,hy+.27,hz-8.72],[s*.92,hy+.08,hz-8.3],[s*.98,hy-.1,hz-7.9]],.15,{seg:8,rs:6}))}}
m.piece('skull','Head',merge(...rost,...rim.map(g=>K.shade(g,()=>.75)),K.shade(skull,(x,y,z)=>.62*(1-.6*g3(abs(x),y,z,1.75,.75,-2.95,.6))*(1-.95*K.gauss(abs(x),y,z,...nos,.24))),headSc,...lips,...brow.map(g=>K.shade(g,()=>.9))),{color:'#3a3a41',slot:'scales2',mat:'Slate',shape:'Ball'});
// jaw
m.bone('Jaw','Head',[0,hy-.75,hz-.4]);
const JP=[],JF=[];const J=(z,y,w,a,b)=>{JP.push([0,hy+y,hz+z]);JF.push({w,a,b,e:2.5})};
J(-8.7,-1.05,.4,.12,.25);J(-8,-1.05,.85,.18,.5);J(-6.6,-1,.95,.2,.55);J(-5,-1,1.02,.22,.6);J(-3.4,-1.05,1.3,.25,.75);J(-1.9,-1.05,1.7,.4,.95);J(-.6,-.95,1.75,.6,.95);J(.3,-.85,1.1,.5,.7);
const JW=sweep(JP,JF);const jaw=JW.mesh(0,1,26,16);
const jawSp=[];for(const s of[1,-1]){for(let i=0;i<4;i++){const z=hz-1.1-i*1.35;jawSp.push(spike([s*(1.55-i*.17),hy-1.45,z],[s*(2.25-i*.25),hy-2.35+i*.12,z+1.15],.26-.03*i,5))}jawSp.push(spike([s*.25,hy-1.5,hz-7.7],[s*.4,hy-2.5,hz-7.1],.2,5))}
m.piece('jaw','Jaw',merge(K.shade(jaw,()=>.66),shingle(JW.S,.06,.97,13,20,{lift:.14,len:1.7,R,mask:(u,t)=>{const q=u*360;return q>10&&q<170?0:.9}}),...jawSp.map(g=>K.shade(g,()=>.85))),{color:'#3a3a41',slot:'scales2',mat:'Slate',shape:'Block'});
// teeth: uneven, longer in front, some overlapping the lip
const tooth=(x,y,z,l,s,out,b)=>horn([[x*s,y,z],[x*s*(1+out*.5),y-l*.55,z-.05*l],[x*s*(1+out*.3),y-l,z+b*l]],.13+.055*abs(l),{seg:3,rs:5});
const up=[],lo=[];for(const s of[1,-1]){for(const[z,x,l]of[[-8.35,.45,1.0],[-7.75,.82,1.55],[-7.1,.93,.8],[-6.45,.97,1.15],[-5.85,.98,.7],[-5.25,1.0,.95],[-4.65,1.08,.62],[-4.05,1.2,.78],[-3.5,1.35,.5],[-3.0,1.48,.5]])up.push(tooth(x,hy-.62+.1*sin(z*1.7),hz+z,l*R.r(.88,1.1),s,.14,.22));
 for(const[z,x,l]of[[-8.05,.42,1.05],[-7.4,.74,1.25],[-6.8,.8,.6],[-6.15,.82,.85],[-5.5,.84,.55],[-4.85,.88,.7],[-4.2,.98,.5],[-3.6,1.08,.45]])lo.push(tooth(x,hy-1.02,hz+z,-l*R.r(.88,1.1),s,.1,-.22))}
m.piece('teeth_up','Head',merge(...up),{color:'#e8dcc0',slot:'teeth',mat:'SmoothPlastic',shape:'Block',shadow:false});
m.piece('teeth_low','Jaw',merge(...lo),{color:'#e8dcc0',slot:'teeth',mat:'SmoothPlastic',shape:'Block',shadow:false});
const pal=sweep([[0,hy-.84,hz-8.3],[0,hy-.76,hz-6],[0,hy-.7,hz-3.5],[0,hy-.98,hz-.6]],[{w:.6,a:.1,b:.12},{w:.9,a:.1,b:.12},{w:1.2,a:.1,b:.16},{w:1.4,a:.1,b:.3}]);
const gum=sweep([[0,hy-.86,hz-8],[0,hy-.82,hz-6],[0,hy-.8,hz-3.5],[0,hy-.62,hz-.7]],[{w:.55,a:.1,b:.1},{w:.72,a:.1,b:.1},{w:.98,a:.12,b:.1},{w:1.3,a:.3,b:.1}]);
const tong=sweep([[0,hy-.55,hz-7.3],[0,hy-.62,hz-6.3],[0,hy-.55,hz-4.6],[0,hy-.6,hz-2]],[{w:.12,a:.07,b:.07},{w:.42,a:.14,b:.1},{w:.55,a:.2,b:.12},{w:.6,a:.2,b:.2}]);
m.piece('palate','Head',pal.mesh(0,1,12,8),{color:'#4a1c1c',slot:'mouth',shape:'Block',shadow:false});
m.piece('tongue','Jaw',merge(K.shade(gum.mesh(0,1,12,8),()=>.6),tong.mesh(0,1,10,10)),{color:'#7a2f2c',slot:'mouth',shape:'Block',shadow:false});
// eyes: ball + slit; lids close from above
for(const[s,n]of[[1,'R'],[-1,'L']]){const e=[s*eyeAt[0],eyeAt[1],eyeAt[2]];m.bone('Eye'+n,'Head',e).bone('Lid'+n,'Head',e);
 m.piece('eye_'+n.toLowerCase(),'Eye'+n,put(ball(.43,.43,.43,12,9),...e),{color:'#ff9a2e',slot:'eye',mat:'SmoothPlastic',refl:.08,shadow:false});
 m.piece('pupil_'+n.toLowerCase(),'Eye'+n,put(ball(.09,.34,.085,6,6),e[0]+s*.35,e[1]+.01,e[2]-.16),{color:'#120a08',slot:'pupil',shadow:false});
 // upper lid = part of a sphere shell, hinged at the eye; rest = half open under the brow
 const lid=K.surf((u,v)=>{const a=lerp(-1.75,1.75,u),b=lerp(.12,3.35,v),r=.49;return[e[0]+s*r*cos(a)*cos(b),e[1]+r*sin(b),e[2]-r*sin(a)*cos(b)]},10,4);
 m.piece('lid_'+n.toLowerCase(),'Lid'+n,both(lid),{color:'#4a474c',slot:'scales2',mat:'Slate',shadow:false,tint:1.25})}
// ---- horns per kind
const pair=f=>[f(1),mirror(f(1))];
const crownC=s=>merge(horn([[s*1.1,hy+1.2,hz-.8],[s*1.7,hy+2.3,hz+1.2],[s*2.1,hy+2.9,hz+3.7],[s*2.0,hy+3.9,hz+5.9],[s*1.5,hy+5.3,hz+7.2]],.62,{seg:16,rs:9,rings:9}),horn([[s*1.8,hy+.6,hz-.4],[s*2.6,hy+1.1,hz+1],[s*3,hy+1.1,hz+2.6]],.38,{rings:4}),horn([[s*1.95,hy-.4,hz-.4],[s*2.75,hy-.35,hz+.7],[s*3.05,hy-.75,hz+2]],.32,{rings:3}));
const nose=(h,z=-7.2)=>blade([0,hy+.35,hz+z],[0,1,.55],[0,0,1],h,1.2,.2,.4);const crest=[0,1,2,3].map(i=>blade([0,hy+1.4-i*.16,hz-.6-i*1.15],[0,1,.9],[0,0,1],.95-.15*i,1.2,.2,.45));
m.piece('horns_cinder','Head',merge(...pair(crownC),nose(1),...crest),{color:'#6d6258',slot:'horn',mat:'Limestone',group:'type:cinder',shape:'Block'});
const crownT=s=>merge(horn([[s*.9,hy+1.3,hz-1],[s*1.3,hy+2.1,hz+1.5],[s*1.9,hy+2.1,hz+4.4],[s*2.7,hy+1.7,hz+7.6]],.5,{seg:14,rs:8,rings:6}),horn([[s*1.6,hy+1,hz-.7],[s*2.3,hy+1.7,hz+1.3],[s*3.2,hy+1.7,hz+3.7]],.34,{rings:4}));
m.piece('horns_tempest','Head',merge(...pair(crownT),blade([0,hy+.2,hz-7.3],[0,1,.2],[0,0,1],2.1,1.3,.16,.75)),{color:'#6d6258',slot:'horn',mat:'Limestone',group:'type:tempest',shape:'Block'});
const ram=horn([[1.2,hy+1.1,hz-.6],[2.2,hy+2.5,hz+.8],[3.3,hy+2.2,hz+2.8],[3.7,hy+.4,hz+3.4],[3.5,hy-1,hz+2.1],[3.7,hy-1.3,hz+.4]],.86,{seg:34,rs:9,rings:11});
const stub=solid(limb([[-1.2,hy+1.1,hz-.6],[-2,hy+2.2,hz+.5],[-2.55,hy+2.5,hz+1.5]],t=>t>.97?.05:(.82-.12*t)*(1+.09*sin(t*30)),10,9));
m.piece('horns_pale','Head',merge(ram,stub,...pair(s=>horn([[s*1.9,hy-.3,hz-.3],[s*2.6,hy-.5,hz+.9],[s*2.7,hy-1.2,hz+2]],.34,{rings:4})),nose(.6),...crest.slice(0,3)),{color:'#6d6258',slot:'horn',mat:'Limestone',group:'type:pale',shape:'Block'});
// ------------------------------------------------------------ legs (right side modelled, left mirrored)
function legs(side,s){const X=g=>s>0?g:mirror(g),x=v=>[v[0]*s,v[1],v[2]];
 // front: shoulder, elbow, wrist, toes
 const sh=[3.5,11.6,-6.6],el=[4.9,7,-3.6],wr=[4.9,2.1,-6.6];m.bone('Shoulder'+side,'Chest',x(sh)).bone('Elbow'+side,'Shoulder'+side,x(el)).bone('Hand'+side,'Elbow'+side,x(wr));
 const lg=(id,bone,path,prof,rows,cols,extra=[],o={})=>{const w=sweep(path,prof);m.piece(id+'_'+side.toLowerCase(),bone+side,X(merge(K.shade(w.mesh(0,1,10,7),()=>.55),shingle(w.S,.02,.93,rows,cols,{lift:.24,len:1.7,R,...o}),...extra)),{color:'#3a3a41',slot:'scales2',mat:'Slate',shape:'Ball'})};
 lg('uparm','Shoulder',[[3,13.6,-7],[3.7,11.6,-6.4],[4.7,9,-4.8],[4.95,6.9,-3.6],[4.95,6.2,-3.4]],[{w:.9,a:1.4,b:1.5},{w:1.45,a:1.9,b:1.9},{w:1.25,a:1.5,b:1.4},{w:.95,a:1.05,b:1},{w:.4,a:.5,b:.5}],12,12);
 lg('forearm','Elbow',[[4.9,7.7,-3.3],[4.95,6.6,-3.7],[5,4.6,-5],[4.9,2.4,-6.4],[4.9,1.6,-6.8]],[{w:.5,a:.7,b:.6},{w:1,a:1.15,b:1.05},{w:.9,a:.95,b:1},{w:.68,a:.72,b:.75},{w:.5,a:.5,b:.5}],12,10,[horn([[5,7,-3],[5.1,7.2,-2],[5.2,7.9,-1]],.4)]);
 const toe=(o,d,l,r,lift=.85)=>{const n=Math.hypot(...d),u=[d[0]/n,d[1]/n],p=(k,y)=>[o[0]+u[0]*l*k,y,o[2]+u[1]*l*k];return[solid(limb([p(0,o[1]),p(.3,lift+r*.6),p(.62,r*.95),p(1,r*.8)],t=>r*(1.05-.3*t)*(1+.16*sin(t*19))*(t>.98?.3:1),8,6)),horn([p(.9,r*.95),p(1.12,r*1.5),p(1.36,r*.9),p(1.5,.05)],r*.72,{seg:5,rs:5})]};
 const paw=(o,l,r,back)=>merge([[-.62,-1],[-.12,-1.2],[.42,-1.1]].flatMap(d=>toe(o,d,l,r)),toe(o,back,l*.62,r*.85),K.shade(solid(put(ball(r*1.9,r*1.25,r*2,9,6),o[0],r*1.5,o[2]-.1)),()=>.9));
 m.piece('claws_f_'+side.toLowerCase(),'Hand'+side,X(paw([4.9,1.9,-6.7],2.6,.46,[.9,.75])),{color:'#26242a',slot:'claw',mat:'Slate',shape:'Block'});
 // hind: hip, knee, hock, ball of the foot
 const hp=[3,12.6,8.6],kn=[5,8,4.4],hk=[4.8,3.9,9.6],bl=[4.8,1.3,7.3];m.bone('Hip'+side,'Hips',x(hp)).bone('Knee'+side,'Hip'+side,x(kn)).bone('Hock'+side,'Knee'+side,x(hk)).bone('Toes'+side,'Hock'+side,x(bl));
 lg('thigh','Hip',[[2.4,14.6,9.4],[3.3,12.8,8.4],[4.5,10.3,6.5],[5,8,4.6],[5,7.2,4]],[{w:1.2,a:1.7,b:1.8},{w:1.75,a:2.6,b:2.7},{w:1.55,a:2.1,b:2},{w:1.1,a:1.25,b:1.1},{w:.45,a:.5,b:.5}],14,15);
 lg('shin','Knee',[[5,8.6,3.9],[5,7.6,4.8],[4.95,6,7],[4.85,4.3,9.2],[4.8,3.6,10]],[{w:.55,a:.6,b:.7},{w:1.15,a:1.3,b:1.15},{w:.95,a:1.1,b:1},{w:.62,a:.7,b:.65},{w:.35,a:.4,b:.4}],12,10);
 lg('meta','Hock',[[4.8,4.5,10.3],[4.8,3.7,9.5],[4.8,2.5,8.3],[4.8,1.4,7.4],[4.8,1,7]],[{w:.3,a:.35,b:.35},{w:.66,a:.75,b:.7},{w:.62,a:.66,b:.66},{w:.66,a:.66,b:.66},{w:.35,a:.4,b:.4}],8,9,[spike([4.8,3.9,10],[4.9,4.6,11.6],.35)]);
 m.piece('claws_h_'+side.toLowerCase(),'Toes'+side,X(paw([4.8,1.25,7.3],2.9,.5,[.8,.8])),{color:'#26242a',slot:'claw',mat:'Slate',shape:'Block'})}
legs('R',1);legs('L',-1);
// ------------------------------------------------------------ wings, flat at rest (y=16.4), fan geometry shared with Anim/dragon.luau
const WY=16.4,sho=[3.3,WY,-5],elb=[10.8,WY,2.2],wri=[22.5,WY,-6.5];
const fang=[7,33,59,86].map(a=>a*B.deg),flen=[24.5,25.5,22.5,18.5]; // angle from +X toward +Z, length
const fore=Math.atan2(elb[2]-wri[2],elb[0]-wri[0]); // direction wrist -> elbow
function wing(side,s){const X=g=>s>0?g:mirror(g),x=v=>[v[0]*s,v[1],v[2]],lo=side.toLowerCase();
 m.bone('Arm'+side,'Chest',x(sho)).bone('Fore'+side,'Arm'+side,x(elb)).bone('Wrist'+side,'Fore'+side,x(wri));
 const bon=(id,bone,path,prof,rows,cols,ex=[])=>{const w=sweep(path,prof,{side:[0,0,1]});m.piece(id+'_'+lo,bone+side,X(merge(K.shade(w.mesh(0,1,8,6),()=>.6),shingle(w.S,.02,.95,rows,cols,{lift:.15,len:1.7,R}),...ex)),{color:'#34343a',slot:'scales',mat:'Slate',shape:'Block'})};
 bon('wing_arm','Arm',[[1.8,WY-.6,-6],sho,[7,WY+.35,-1.2],elb,[11.3,WY,2.6]],[{w:1,a:.9,b:.9},{w:1.5,a:1.25,b:1.3},{w:1.05,a:.95,b:.9},{w:.72,a:.7,b:.7},{w:.3,a:.3,b:.3}],11,11);
 bon('wing_fore','Fore',[[10.3,WY,2.7],elb,[14.5,WY+.25,-.8],[19,WY+.1,-4.2],wri,[23,WY,-6.9]],[{w:.3,a:.3,b:.3},{w:.78,a:.75,b:.75},{w:.85,a:.75,b:.7},{w:.6,a:.55,b:.5},{w:.62,a:.6,b:.6},{w:.3,a:.3,b:.3}],14,9);
 const pt=(a,l,y=0)=>[wri[0]+cos(a)*l,WY+y,wri[2]+sin(a)*l];
 fang.forEach((a,i)=>{const L=flen[i],n='Finger'+(i+1)+side;m.bone(n,'Wrist'+side,x(wri));const g=[solid(limb([pt(a,-.3),pt(a-.02,L*.33,.12),pt(a,L*.5),pt(a+.03,L*.8,-.25),pt(a+.075,L+.5,-1)],t=>(.44-.05*i)*(1-t*.82)*(1+.45*K.exp(-(((t-.41)/.035)**2)))*(t>.99?.2:1),22,7))];
  if(i==0){g.push(...[[-1.4,.9],[-.5,1.3]].map(([dx,z])=>horn([[wri[0]+dx,WY,wri[2]],[wri[0]+dx-.2,WY+.5,wri[2]-1.6*z],[wri[0]+dx+.5,WY-.3,wri[2]-2.9*z]],.36,{seg:8,rs:7})))}
  m.piece('finger'+(i+1)+'_'+lo,n,X(merge(...g)),{color:'#34343a',slot:'scales',mat:'Slate',shape:'Block'})});
 // membranes: polar patch from the wrist between angle a0 (bone) and a1 (crease or next bone); trailing edge scalloped, ragged; veins in the shading; slight cup
 const W=(a0,a1,r0,r1,{cup=.5,sc=.12,seed=1,rmin=.6,lead=0}={})=>{const nu=lead?5:9,nv=7;const g=K.surf((u,v)=>{const a=lerp(a0,a1,u),e=4*u*(1-u),R1=lerp(r0,r1,u)*(1-sc*(lead?ss(0,1,u):e)*1.0)+.35*sin(u*9+seed)*(v>.9?1:0),r=lerp(rmin,R1,v);return[wri[0]+cos(a)*r,WY-cup*(lead?ss(0,1,u):e)*v*v*1.6-.05,wri[2]+sin(a)*r]},nu,nv);return veil(g,(x,z)=>{const a=Math.atan2(z-wri[2],x-wri[0]),r=Math.hypot(x-wri[0],z-wri[2]);return[(a-a0)/(a1-a0),r/max(r0,r1)]},seed)};
 const veil=(g,uvf,seed)=>{g=both(g);return K.shade(g,(x,y,z)=>{const[u,v]=uvf(x,z);const b=abs(sin(u*PI*2.5+v*3+seed))**.35;return lerp(.6,1,b)*lerp(1,.72,ss(.55,1.02,v))*lerp(.72,1,ss(0,.25,min(u,1-u)+.08))})};
 const mem=(id,bone,g)=>{const b=id[0].toUpperCase()+id.slice(1)+side;m.bone(b,bone+side,x(bone=='Arm'?sho:wri));m.piece(id+'_'+lo,b,X(g),{color:'#5b2417',slot:'membrane',mat:'Leather',shape:'Block'})};
 const mid=(i)=>(fang[i]+fang[i+1])/2;
 mem('web1','Finger1',W(fang[0],fang[1],flen[0],flen[1]*.97,{seed:1,sc:.17}));mem('web2','Finger2',W(fang[1],fang[2],flen[1]*.97,flen[2]*.97,{seed:2,sc:.18}));
 const c3=mid(2),c4=(fang[3]+fore)/2,r3=17.2,r4=17;
 mem('web3a','Finger3',W(fang[2],c3+.03,flen[2]*.97,r3,{seed:3,lead:1,sc:0,cup:.4}));mem('web3b','Finger4',W(fang[3],c3-.03,flen[3]*.97,r3,{seed:4,lead:1,sc:0,cup:.4}));
 mem('web4a','Finger4',W(fang[3],c4+.07,flen[3]*.97,r4,{seed:5,lead:1,sc:0,cup:.4}));
 // web4b on the forearm: quad wrist, elbow, trailing point, crease end
 const cr=pt(c4-.05,r4+.2,-.7),tr=[8.2,WY-.5,10.6];const quad=(a,b,c,d,seed,edge)=>{const n=6;const g=K.surf((u,v)=>{const p=i=>lerp(lerp(a[i],b[i],u),lerp(d[i],c[i],u),v);const e=4*u*(1-u);return[p(0),p(1)-.35*e*v,p(2)-(edge*e*v*v)]},n,n);return veil(g,(x,z)=>[cl((x-min(a[0],b[0],c[0],d[0]))/12),cl((z+6)/18)],seed)};
 mem('web4b','Fore',quad(pt(c4-.05,.5,-.1),[elb[0]+.2,WY-.05,elb[2]-.1],tr,cr,6,1.4));
 mem('web5','Arm',quad([elb[0]+.5,WY-.2,elb[2]-.3],[sho[0]-.6,WY-.4,sho[2]+.6],[2.9,WY-1.6,9.5],[tr[0]+1.3,tr[1]-.25,tr[2]-.6],7,1.6))}
wing('R',1);wing('L',-1);
// ------------------------------------------------------------ inner fire, mounts
const strip=(i0,i1,n,w)=>{const g=[];for(let j=0;j<n;j++){const i=lerp(i0,i1,(j+.5)/n);for(const s of[-1,1]){const p=S(.75+s*.128,tz(i),.16),q=S(.75+s*.155,tz(i+.35*(i1-i0)/n),.2),r=S(.75+s*.14,tz(i+.8*(i1-i0)/n),.16);g.push(solid(limb([p,q,r],t=>w*sin(PI*cl(t,.04,.96)),4,4)))}}return merge(...g)};
m.piece('glow_throat','Neck5',merge(strip(1.05,2.0,4,.2)),{color:'#40140a',slot:'glow',mat:'Neon',shadow:false,shape:'Block'});
m.piece('glow_neck','Neck3',merge(strip(3.05,4.1,4,.24)),{color:'#40140a',slot:'glow_neck',mat:'Neon',shadow:false,shape:'Block'});
m.piece('glow_chest','Chest',merge(strip(6.1,8.3,6,.3)),{color:'#40140a',slot:'glow_chest',mat:'Neon',shadow:false,shape:'Block'});
m.bone('Mouth','Head',[0,hy-.8,hz-9]).bone('Throat','Neck6',[0,23.6,-24.5]).bone('Back','Chest',[0,17.6,-1.5]).bone('BackRear','Hips',[0,16.6,7]).bone('Breast','Chest',[0,10.6,-12.2]); // where the fire shows when it breathes in: what you shoot at
// ------------------------------------------------------------ the old wound: a slab of mismatched plate grown over a broken ballista bolt, right breast
{const u=.955,t=tz(6.12);const c=S(u,t,.2),n=S(u,t,1.2).sub(S(u,t,.2)).normalize();m.bone('Wound','Chest',c.toArray());const ts=.42/N;
 const pl=[];for(const[du,dt,w,l]of[[-.045,-.9,.05,2],[.03,-.75,.045,2],[-.01,.1,.055,2.1],[.055,.3,.04,1.7],[-.06,.45,.042,1.7]]){const g=K.surf((a,b)=>{const q=(a*2-1),e=sqrt1(1-q*q*.8);return S(u+du+q*w,t+ts*(dt+l*b*e-.2),lerp(.25,.95,b)*(1-.45*q*q)*(b>.95?.5:1)+.12).toArray()},6,4);const cc=g.attributes.position,co=new Float32Array(cc.count*3),kk=R.r(.8,1);for(let i=0;i<cc.count;i++){const v=[.3,.62,.85,1,.6][i/7|0]*kk*(i%2?1:.9);co[i*3]=co[i*3+1]=co[i*3+2]=v}g.setAttribute('color',new T.BufferAttribute(co,3));pl.push(K.flat(fixW(g)))}
 const bolt=[solid(limb([c.clone().addScaledVector(n,-.3),c.clone().addScaledVector(n,1.2),c.clone().addScaledVector(n,2.5).add(V(.1,.35,.2))],t=>.2*(t>.97?.4:1),6,7))];
 m.piece('wound_plate','Wound',merge(...pl,...bolt.map(g=>K.shade(g,()=>.75))),{color:'#8a5a3c',slot:'plate',mat:'Slate',group:'wound:plate',shape:'Block'});
 const cr=[[[-.075,-.9],[-.03,-.35],[-.045,.1],[.0,.55],[.03,1.2],[.07,1.7]],[[-.03,-.35],[.03,-.2],[.06,-.7]],[[0,.55],[-.05,.8],[-.07,1.4]]].map((l,i)=>crack(S,l.map(([a,b])=>[u+a,t+ts*b]),i?.2:.42,.5));
 m.piece('wound_open','Wound',merge(...cr),{color:'#ffb45e',slot:'wound',mat:'Neon',group:'wound:open',shadow:false,shape:'Block'})}
function sqrt1(x){return Math.sqrt(max(0,x))}
// ------------------------------------------------------------ kind dressing
{// molten seams: random walks along the gaps between scales, forking
 const seams=(i0,i1,n,col,list)=>{const o=[],dt=(i1-i0)/n;const walk=(u,i,steps,w)=>{const L=[[u,tz(i)]];let dir=R()<.5?-1:1;for(let k=0;k<steps;k++){if(R()<.45)dir=-dir;u+=dir*.5/col*(R()<.25?2:1);i+=dt*(R()<.2?.35:1);if(i>i1||u>.6||u<-.1)break;L.push([u,tz(i)]);if(w>.08&&R()<.3)walk(u,i,3+R()*3|0,w*.62)}if(L.length>1)o.push(crack(S,L,w,.27))};for(const[u,i,st,w]of list){walk(u,i,st,w);walk(.5-u,i+R.r(-.2,.2),st,w)}return merge(...o)};
 const o={color:'#ff5a14',slot:'cracks',mat:'Neon',group:'type:cinder',shadow:false,shape:'Block'};
 m.piece('cracks_neck','Neck2',seams(4.05,5.15,6,17,[[.06,4.05,6,.1],[-.03,4.2,6,.13]]),o);
 m.piece('cracks_chest','Chest',seams(6,8.5,13,25,[[.1,6.05,10,.13],[.02,6.3,12,.17],[-.05,6.1,12,.14],[.14,7.2,7,.1],[-.06,7.4,8,.12]]),o);
 m.piece('cracks_hips','Hips',seams(9.8,11.7,10,24,[[.08,9.9,10,.13],[-.02,10,9,.14],[.13,10.4,6,.09]]),o)}
{// sail: tall membrane on spines along the back, notch-edged; frill at the jaw hinge
 const sail=(n,i0,i1,h0,h1,bn)=>{const g=both(K.surf((u,v)=>{const i=lerp(i0,i1,u),f=D.fr(tz(i)),p=S(.25,tz(i),-.1),h=lerp(h0,h1,u)*(1-.16*abs(sin(u*PI*4)))*v;return p.addScaledVector(f.up,h).addScaledVector(f.d,h*.55).toArray()},16,4));const rays=[];for(let j=0;j<=4;j++){const i=lerp(i0,i1,min(.99,j/4)),f=D.fr(tz(i)),p=S(.25,tz(i),-.1),h=lerp(h0,h1,j/4)*1.12;rays.push(horn([p,p.clone().addScaledVector(f.up,h*.5).addScaledVector(f.d,h*.24),p.clone().addScaledVector(f.up,h).addScaledVector(f.d,h*.62)],.17,{seg:6,rs:5}))}
  m.piece('sail_'+n,bn,merge(K.shade(g,(x,y,z)=>.62+.38*abs(sin(z*2.2+y))),...rays.map(r=>K.shade(r,()=>.5))),{color:'#7fb0c9',slot:'sail',mat:'Leather',group:'type:tempest',shape:'Block'})};
 sail('chest',6,8.3,3.4,5,'Chest');sail('hips',9.9,11.5,4,2.4,'Hips');
 for(const[s,n]of[[1,'R'],[-1,'L']]){m.bone('Frill'+n,'Head',[s*1.75,hy-.1,hz+.1]);const c=[1.75,hy-.1,hz+.1],A=(q,r)=>{const a=lerp(-1.15,1.25,q);return[c[0]+r*.72*cos(a*.75),c[1]+r*sin(a),c[2]+r*.62*cos(a)]};const rad=q=>4.6*(1-.35*abs(q-.45))*(1-.13*abs(sin(q*PI*4)));
  const g=both(K.surf((u,v)=>A(u,.2+rad(u)*v),16,5));const rays=[];for(let j=0;j<5;j++){const q=j/4;rays.push(horn([A(q,.1),A(q,rad(q)*.55),A(q,rad(q)*1.13+.3)],.16,{seg:5,rs:5}))}
  const G=merge(K.shade(g,(x,y,z)=>.65+.35*ss(.5,3.4,Math.hypot(x-c[0],y-c[1],z-c[2]))),...rays.map(r=>K.shade(r,()=>.5)));m.piece('frill_'+n.toLowerCase(),'Frill'+n,s>0?G:mirror(G),{color:'#7fb0c9',slot:'sail',mat:'Leather',group:'type:tempest',shape:'Block'})}}
{// pale: moss blankets and hanging lichen on the back, pale scars across the face
 const moss=(n,i0,i1,bn,num)=>{const g=[];for(let j=0;j<num;j++){const i=R.r(i0,i1),u=.25+R.r(-.16,.16)*(R()<.3?1.3:1),p=S(u,tz(i),.12),r=R.r(.5,1.35);g.push(solid(put(ball(r,r*.34,r*1.2,7,4),p.x,p.y,p.z,0,R()*3,-(u-.25)*5)))}const L=[];for(let j=0;j<num*2;j++){const i=R.r(i0,i1),sd=R()<.5?-1:1,p=S(.25+sd*R.r(.1,.19),tz(i),.25),l=R.r(1,2.8);L.push({pts:[p,p.clone().add(V(sd*.35,-l*.45,.1)),p.clone().add(V(sd*.25,-l,.25))],r:R.r(.09,.18)})}
  m.piece('moss_'+n,bn,merge(...g,K.strands(L,3,3)),{color:'#66754a',slot:'moss',mat:'Grass',group:'type:pale',shape:'Block',shadow:false})};
 moss('chest',6.4,8.4,'Chest',16);moss('hips',9.7,11.8,'Hips',16);
 const sc=[];for(const[o,l]of[[0,1],[.055,.8],[.11,.9]])sc.push(crack(SK.S,[[.2+o,.34],[.14+o,.45],[.09+o,.56],[.035+o,.63*l+.07]],.1,.2));m.piece('scars','Head',merge(...sc),{color:'#c98f86',slot:'scar',mat:'SmoothPlastic',group:'type:pale',shadow:false,shape:'Block'})}
photo(m,{skin:'boulder',slots:['scales','scales2','claw','plate'],tile:5,keep:2.1,lift:1.1});photo(m,{skin:'canvas',slots:['membrane','sail'],tile:9,keep:1.5});photo(m,{skin:'birch',slots:['horn'],tile:4,keep:1.5});photo(m,{skin:'moss',slots:['moss'],tile:4,lift:1.4});
return m}
