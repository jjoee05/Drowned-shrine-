// node tools/place_look.mjs  → /tmp/pl_<name>.png (560 x 560, greys on white): little models of the four towns and the notebook's own things, for tools/engrave.py to cut. All made here, nothing borrowed. Owner: interface.
import {chromium} from 'playwright';import fs from 'fs';
const page=`<body style="margin:0;background:#fff"><script type="importmap">{"imports":{"three":"http://x.test/n/three.module.min.js"}}</script><script type="module">
import * as T from 'three';
let sd=7;const rnd=()=>{sd=(sd*16807)%2147483647;return sd/2147483647},rr=(a,b)=>a+(b-a)*rnd();
const M=(v,o={})=>new T.MeshStandardMaterial({color:new T.Color(v,v,v),roughness:1,side:2,flatShading:!!o.flat});
const R=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});R.setSize(560,560);R.setClearColor(0xffffff);R.shadowMap.enabled=true;R.shadowMap.type=T.PCFSoftShadowMap;document.body.append(R.domElement);
let S;const put=(g,m,x=0,y=0,z=0,rx=0,ry=0,rz=0,p)=>{const o=new T.Mesh(g,m);o.position.set(x,y,z);o.rotation.set(rx,ry,rz);o.castShadow=o.receiveShadow=true;(p||S).add(o);return o};
const B=(w,h,d)=>new T.BoxGeometry(w,h,d),C=(a,b,h,n=14)=>new T.CylinderGeometry(a,b,h,n);
const gable=(w,h,d)=>{const s=new T.Shape();s.moveTo(-w/2,0);s.lineTo(w/2,0);s.lineTo(0,h);s.lineTo(-w/2,0);const g=new T.ExtrudeGeometry(s,{depth:d,bevelEnabled:false});g.translate(0,0,-d/2);return g};
function house(x,y,z,ry,w,h,d,o={}){const g=new T.Group();g.position.set(x,y,z);g.rotation.set(0,ry,o.lean||0);S.add(g);const wall=M(o.wall||.8),beam=M(.12),roof=M(.2),dark=M(.03);
 put(B(w,h,d),wall,0,h/2-1,0,0,0,0,g).scale.y=(h+2)/h;const jut=o.flat?0:.35;if(!o.flat){put(B(w+jut,h*.5,d+jut),wall,0,h*.77,0,0,0,0,g);const rh=w*.8;put(gable(w+jut,rh,d+jut),wall,0,h*1.02,0,0,0,0,g);
  const sl=Math.hypot((w+jut)/2+.35,rh*1.1),an=Math.atan2(rh,(w+jut)/2);for(const s of[-1,1])for(let k=0;k<6;k++){const t=(k+.5)/6;put(B(sl/6*1.12,.16,d+jut+.7),M(.3+.09*(k%2)),s*((w+jut)/2+.25)*(1-t),h*1.02-.12+rh*t*1.04+.1,0,0,0,-s*an+s*.09,g)}
  for(const s of[-1,1])put(B(.16,sl*1.02,.14),beam,s*(w+jut)/4,h*1.02+rh/2,d/2+jut/2+.04,0,0,s*(Math.PI/2-an),g);
  put(B(w+jut,.18,.14),beam,0,h*1.02,d/2+jut/2+.04,0,0,0,g);put(B(w+jut,.18,.14),beam,0,h*.53,d/2+jut/2+.04,0,0,0,g);for(const s of[-.48,-.17,.17,.48])put(B(.14,h*.5,.12),beam,s*(w+jut),h*.77,d/2+jut/2+.04,0,0,0,g);
  put(B(.75,1.6+rh*.5,.75),M(.4),w*.28,h*1.02+rh*.75,-d*.2,0,0,0,g);put(B(.95,.2,.95),M(.3),w*.28,h*1.02+rh*1.0+.8,-d*.2,0,0,0,g)}
 else{put(B(w+.3,.25,d+.3),M(.3),0,h+.1,0,0,0,0,g);for(let i=0;i<=8;i++)for(const q of[-1,1])put(B(.08,.8,.08),beam,(i/8-.5)*w,h+.6,q*d/2,0,0,0,g);for(const q of[-1,1])put(B(w,.1,.12),beam,0,h+1,q*d/2,0,0,0,g);put(B(w*.35,1.4,d*.35),wall,0,h+.9,0,0,0,0,g);put(gable(w*.42,.7,d*.42),roof,0,h+1.6,0,0,0,0,g)}
 const n=o.flat?2:1;for(let f=0;f<2;f++)for(const s of[-1,1]){if(f==0&&s>0)continue;put(B(w*.2,h*.2,.1),dark,s*w*.24,h*(f?.76:.26),d/2+(f&&!o.flat?jut/2:0)+.06,0,0,0,g);put(B(w*.26,.1,.2),M(.9),s*w*.24,h*(f?.65:.15),d/2+(f&&!o.flat?jut/2:0)+.1,0,0,0,g)}
 put(B(w*.26,h*.38,.12),dark,w*.22,h*.19,d/2+.06,0,0,0,g);for(const s of[-1,1])for(let f=0;f<2;f++)put(B(.1,h*.2,d*.22),dark,s*(w/2+(f&&!o.flat?jut/2:0)+.03),h*(f?.76:.28),rr(-.1,.2)*d,0,0,0,g);return g}
function lamp(x,y,z,s=1){const g=new T.Group();g.position.set(x,y,z);g.scale.setScalar(s);S.add(g);put(C(.09,.14,4),M(.08),0,2,0,0,0,0,g);put(C(.3,.2,.12),M(.08),0,.1,0,0,0,0,g);put(C(.36,.22,.75,4),new T.MeshBasicMaterial({color:0xffffff}),0,4.4,0,0,.78,0,g);for(let k=0;k<4;k++){const a=k*1.571;put(B(.06,.8,.06),M(.05),Math.cos(a)*.31,4.4,Math.sin(a)*.31,0,0,0,g)}put(new T.ConeGeometry(.52,.45,4),M(.08),0,5,0,0,.78,0,g);put(C(.05,.05,.3),M(.05),0,5.3,0,0,0,0,g)}
function tree(x,y,z,s,o={}){const g=new T.Group();g.position.set(x,y,z);g.scale.setScalar(s);S.add(g);const bark=M(.16,{flat:1});const limb=(p,dir,len,r,n)=>{const q=p.clone().addScaledVector(dir,len),m=put(C(r*.68,r,len*1.04,8),bark,0,0,0,0,0,0,g);m.position.copy(p).lerp(q,.5);m.quaternion.setFromUnitVectors(new T.Vector3(0,1,0),dir);if(n>0)for(let i=0;i<3;i++){const d=dir.clone().add(new T.Vector3(rr(-.8,.8),rr(-.1,.6),rr(-.8,.8))).normalize();limb(q,d,len*rr(.6,.8),r*.62,n-1)}else if(!o.bare)for(let k=0;k<16;k++)put(new T.IcosahedronGeometry(rr(.2,.46),0),M(rr(.2,.75),{flat:1}),q.x+rr(-1,1),q.y+rr(-.5,.9),q.z+rr(-1,1),rnd()*3,rnd()*3,0,g)};limb(new T.Vector3(0,-.3,0),new T.Vector3(rr(-.1,.1),1,0).normalize(),3.1,.6,3);for(let i=0;i<6;i++){const a=i*1.05;put(new T.ConeGeometry(.35,1.6,6),bark,Math.cos(a)*.65,.2,Math.sin(a)*.65,Math.sin(a)*.8,0,-Math.cos(a)*-.8,g)}}
function hash(x,y){const s=Math.sin(x*127.1+y*311.7)*43758.5453;return s-Math.floor(s)}function noi(x,y){const a=Math.floor(x),b=Math.floor(y),u=x-a,v=y-b,p=u*u*(3-2*u),q=v*v*(3-2*v);return(hash(a,b)*(1-p)+hash(a+1,b)*p)*(1-q)+(hash(a,b+1)*(1-p)+hash(a+1,b+1)*p)*q}
const ridge=(x,y)=>{let r=0,a=1,f=1,w=1;for(let i=0;i<6;i++){let n=1-Math.abs(noi(x*f+9,y*f+4)*2-1);n*=n*w;w=Math.min(1,n*2);r+=n*a;a*=.5;f*=2.03}return r};
function land(w,d,n,fn,col){const g=new T.PlaneGeometry(w,d,n,n);g.rotateX(-Math.PI/2);const p=g.attributes.position,c=[];for(let i=0;i<p.count;i++)p.setY(i,fn(p.getX(i),p.getZ(i)));g.computeVertexNormals();for(let i=0;i<p.count;i++){const v=col(p.getX(i),p.getY(i),p.getZ(i),g.attributes.normal.getY(i));c.push(v,v,v)}g.setAttribute('color',new T.Float32BufferAttribute(c,3));return put(g,new T.MeshStandardMaterial({vertexColors:true,roughness:1,side:2}))}
const V={
Crookwick(cam){const h=(z)=>z*.2; // up the hill away from us
 land(60,90,60,(x,z)=>-z*.2+Math.abs(x)*.02,()=>.9);
 for(let i=0;i<150;i++){const z=rr(-26,9),x=rr(-2.3,2.3);put(B(rr(.4,.7),.12,rr(.3,.5)),M(rr(.35,.6)),x,-z*.2+.03,z,.2,0,0)}
 let k=0;for(const s of[-1,1])for(let z=5;z>-30;z-=5.1){k++;const w=rr(4.3,4.9),hh=rr(4.6,6.2);house(s*(5.5+rr(-.2,.3)),-z*.2-.3,z+(s>0?-1.5:0),-s*Math.PI/2,w,hh,5,{lean:0,wall:rr(.72,.92)}).rotation.x=rr(-.035,.035)}
 for(const[z,s]of[[3.5,1],[-3,-1],[-10,1],[-17,-1],[-24,1]])lamp(s*2.35,-z*.2,z);
 put(B(3.4,14,3.4),M(.6),-1,12,-42);put(new T.ConeGeometry(2.7,10,4),M(.2),-1,24,-42,0,.785,0);put(B(1,2.4,.2),M(.03),-1,15.5,-40.2);
 cam.fov=44;cam.position.set(.9,2.4,12.5);cam.lookAt(-.2,5.1,-10);return[7,13,9]},
Saltmarrow(cam){land(140,120,140,(x,z)=>-.1+.07*Math.sin(z*3.1+Math.sin(x*.5)*1.6)+.06*Math.sin(x*1.3+z*2.7),(x,y,z)=>.72+y*2.6);
 land(60,24,60,(x,z)=>{const t=Math.max(0,(x-1.5+z*.12)/20);return -2+Math.min(3.1,t*9)+noi(x*.5,z*.5)*.35},()=>.5).position.z=-13;
 for(let i=0;i<5;i++)house(6.3+i*4.3,1.1+i*.1,-9-i*2.4,-.35+rr(-.1,.1),3.7,rr(4,5.4),3.6,{flat:i%2==0,wall:rr(.8,.95)});
 put(B(9,1.6,2.2),M(.42),4.4,.3,-5.2,0,.12,0);for(let i=0;i<8;i++)put(C(.16,.18,3),M(.15),.4+i*1.15,.2,-4+i*-.14);
 const boat=(x,z,s,ry,sail)=>{const g=new T.Group();g.position.set(x,.1,z);g.scale.setScalar(s);g.rotation.set(0,ry,rr(-.05,.05));S.add(g);const h=new T.Shape();h.moveTo(-3,1.15);h.quadraticCurveTo(-2.4,-.3,-1,-.35);h.lineTo(1.5,-.35);h.quadraticCurveTo(2.7,0,3.5,1.45);h.quadraticCurveTo(1,.75,-3,1.15);const e=new T.ExtrudeGeometry(h,{depth:1.5,bevelEnabled:true,bevelSize:.18,bevelThickness:.35,bevelSegments:4});e.translate(0,0,-.75);put(e,M(.14),0,0,0,0,0,0,g);put(C(.07,.11,7.4),M(.1),.3,4.2,0,0,0,0,g);
  if(sail){const q=new T.PlaneGeometry(3.4,5.2,12,12),p=q.attributes.position;for(let i=0;i<p.count;i++){const u=p.getX(i)/3.4+.5,v=p.getY(i)/5.2+.5;p.setXYZ(i,-3.1*u*(1-v*.55),v*5.2,.7*Math.sin(u*3.1)*(1-v*.4))}q.computeVertexNormals();put(q,M(.85),.2,1.7,0,0,0,0,g);put(C(.05,.05,3.4),M(.1),-1.4,1.7,.1,0,0,1.57,g)}else{put(C(.06,.06,4),M(.1),-.4,5.4,0,0,0,1.1,g);put(C(.22,.22,3.4),M(.55),-.5,5.3,.1,0,0,1.1,g)}
  for(const t of[-2.8,3.3]){const l=new T.BufferGeometry().setFromPoints([new T.Vector3(t,1.2,0),new T.Vector3(.3,7.7,0)]);g.add(new T.Line(l,new T.LineBasicMaterial({color:0x222222})))}};
 boat(-3.2,-1,1,.25,1);boat(-9.5,-13,.9,-.3,1);boat(1.6,-3,.62,2.7,0);
 for(const[x,y,s]of[[-6,8.4,1],[-3.6,9.8,.75],[1,8.9,.9],[-8,10.4,.6]])for(const q of[-1,1]){const g=new T.TorusGeometry(.62*s,.07*s,5,12,1.9);put(g,M(.03),x+q*.58*s,y,-6,0,0,q>0?.75:.5)}
 cam.fov=46;cam.position.set(-1.2,3.9,17.5);cam.lookAt(.1,3.7,-4);return[-9,10,7]},
Oakhanger(cam){land(70,70,90,(x,z)=>noi(x*.25,z*.25)*.8-.4+Math.max(0,-z-8)*.12,(x,y,z)=>.68+noi(x*2,z*2)*.25);
 tree(-5.6,0,2.4,1.25);tree(7.4,.1,-1.5,1.2);tree(-7.5,.6,-8,1.1);tree(3.2,.8,-12,1.15);tree(9.5,1,-12,1.1);tree(-2.5,1.5,-18,1.2);
 house(-3.1,.5,-8,.42,4.6,3.9,4.2,{wall:.86});
 {const g=new T.Group();g.position.set(3.1,0,3.4);g.scale.setScalar(.92);S.add(g);for(let r=0;r<4;r++)for(let i=0;i<12;i++){const a=(i+r*.5)/12*6.283;put(B(.62,.34,.4),M(rr(.5,.85)),Math.cos(a)*1.15,.2+r*.36,Math.sin(a)*1.15,0,-a+1.57,0,g)}put(C(1,1,.1),M(.02),0,1.3,0,0,0,0,g);for(const s of[-1,1])put(B(.2,3.4,.2),M(.14),s*1.15,2.6,0,0,0,0,g);for(const s of[-1,1])for(let k=0;k<4;k++)put(B(3.3,.1,.5),M(.2+.06*(k%2)),0,4.95-k*.3,s*(.2+k*.32),s*.75,0,0,g);put(C(.16,.16,2.5),M(.3),0,3.3,0,0,0,1.57,g);put(C(.03,.03,1.3),M(.1),.1,2.6,0,0,0,0,g);put(C(.36,.28,.6),M(.18),.1,1.85,0,0,0,0,g)}
 put(new T.SphereGeometry(2.1,20,12,0,6.3,0,1.6),M(.25,{flat:1}),6.2,.1,5.2);
 cam.fov=44;cam.position.set(.4,2.8,14);cam.lookAt(.3,3.9,-4);return[8,13,9]},
'High Tarn'(cam){const H=(x,z)=>{const d=Math.hypot((x+1)/11,(z+5)/6.5);let far=Math.max(0,Math.min(1,(-z-11)/16));let m=ridge(x*.055,z*.055)*13*far*(1.15-Math.abs(x+3)*.012);let side=Math.max(0,Math.abs(x+1)-9)*.2;return m+side+noi(x*.3,z*.3)*.8*Math.min(1,d)-(d<1?1.4*(1-d):0)+.2};
 land(90,80,280,H,(x,y,z,n)=>y>5.6+noi(x*.6,z*.6)*2&&n>.55?.98:z<-11?.55:.85);put(new T.PlaneGeometry(60,24),M(.3),0,.28,-6,-Math.PI/2);
 for(let i=0;i<14;i++)put(B(rr(3,8),.03,.12),M(.9),rr(-9,8),.31,rr(-10.5,-1.5));
 const sheep=(x,z,s,f)=>{const g=new T.Group();g.position.set(x,H(x,z)+.62*s,z);g.scale.set(s*f,s,s);S.add(g);for(let i=0;i<34;i++){const a=rnd()*6.28,b=rr(-1,1);put(new T.IcosahedronGeometry(.27,1),M(.95),Math.cos(a)*.62*Math.sqrt(1-b*b),.35+b*.32,Math.sin(a)*.36,0,0,0,g)}put(new T.SphereGeometry(.24,10,8),M(.06),.86,.5,0,0,0,-.5,g).scale.set(1.25,.85,.8);for(const u of[-.4,.4])for(const v of[-.18,.18])put(C(.06,.05,.7),M(.05),u,-.25,v,0,0,0,g)};
 sheep(-1.7,5.6,1.15,1);sheep(2.3,5,.95,-1);
 cam.fov=42;cam.position.set(0,5.2,15);cam.lookAt(0,3.7,-8);return[-10,9,2]},
story(cam){const t=M(.7);{const g=new T.PlaneGeometry(9,6.4,60,8);g.rotateX(-Math.PI/2);const p=g.attributes.position;for(let i=0;i<p.count;i++){const a=Math.abs(p.getX(i))/4.5;p.setY(i,1.05*Math.sqrt(Math.max(0,a))*(1-a*.75))}g.computeVertexNormals();put(g,M(.97),0,.5,0);put(B(9.4,.3,6.8),M(.14),0,0,0);for(let k=0;k<5;k++)for(const s of[-1,1])put(B(.06,.09,6.4),M(k%2?.4:.8),s*4.5,.2+k*.09,0)
  for(const s of[-1,1])for(let r=0;r<8;r++){let L=r==7?1.5:rr(2.4,2.9);const x=s<0?-3.8:.9;for(let i=0;i<10;i++){const u=x+L*(i+.5)/10,a=Math.abs(u)/4.5;if(rnd()<.12)continue;put(B(L/10*.9,.02,.12),M(.05),u,.56+1.05*Math.sqrt(a)*(1-a*.75),-2.3+r*.6)}}}
 {const g=new T.Group();g.position.set(2.2,1.1,1.9);g.rotation.set(-.25,.2,-.42);S.add(g);put(C(.05,.09,8),M(.75),0,4,0,0,0,0,g);put(new T.ConeGeometry(.09,.6,6),M(.05),0,-.2,0,3.14,0,0,g);for(let i=0;i<46;i++)for(const s of[-1,1]){const u=i/45,w=(.3+1.15*Math.sin(Math.pow(u,.7)*3))*(s>0?1:.62);const q=new T.PlaneGeometry(w,.2);q.translate(w/2*s,0,0);put(q,M(i%5==3?.4:.93),0,2+u*6,.02*(i%2),.25,0,s*.75,g)}}
 {const g=new T.Group();g.position.set(-5.6,-.1,2.9);S.add(g);put(C(.75,1.1,1.5,18),M(.1),0,.75,0,0,0,0,g);put(C(.5,.5,.5,18),M(.16),0,1.65,0,0,0,0,g);put(C(.62,.62,.14,18),M(.5),0,1.9,0,0,0,0,g)}
 cam.fov=41;cam.position.set(-1.5,11,18);cam.lookAt(.6,2.6,0);return[-8,12,4]},
pad(cam){ // a pad of nobody's make, for the pause board. Its spots are printed: UI/Pause PAD
 const s=new T.Shape();s.moveTo(0,2.55);s.bezierCurveTo(1.4,2.55,1.9,2.9,3,2.9);s.bezierCurveTo(4.6,2.9,5.2,1.8,5.7,-.2);s.bezierCurveTo(6.2,-2.2,6.5,-4.1,5.2,-4.4);s.bezierCurveTo(4,-4.65,3.4,-2.3,1.9,-1.9);s.bezierCurveTo(1.2,-1.75,.6,-1.75,0,-1.75);
 s.bezierCurveTo(-.6,-1.75,-1.2,-1.75,-1.9,-1.9);s.bezierCurveTo(-3.4,-2.3,-4,-4.65,-5.2,-4.4);s.bezierCurveTo(-6.5,-4.1,-6.2,-2.2,-5.7,-.2);s.bezierCurveTo(-5.2,1.8,-4.6,2.9,-3,2.9);s.bezierCurveTo(-1.9,2.9,-1.4,2.55,0,2.55);
 const e=new T.ExtrudeGeometry(s,{depth:.5,bevelEnabled:true,bevelSize:.55,bevelThickness:.75,bevelSegments:10,curveSegments:30});e.translate(0,0,-1.25);put(e,M(.42));
 const spot={};const P=(n,x,y,z)=>spot[n]=[x,y,z];
 for(const q of[-1,1]){put(new T.CapsuleGeometry(.42,1.7,6,14),M(.6),q*3.35,3.35,-.35,0,0,1.571-q*.16);put(new T.CapsuleGeometry(.62,1,6,14),M(.34),q*3.5,4.25,-1.2,0,0,1.571-q*.2).scale.y=.9;P(q<0?'LB':'RB',q*3.5,3.4,.1);P(q<0?'LT':'RT',q*3.6,4.4,-.6)}
 const stick=(n,x,y)=>{put(C(1.12,1.2,.22,36),M(.2),x,y,.1,1.571);put(C(.42,.5,.7,20),M(.25),x,y,.4,1.571);put(C(.86,.8,.3,36),M(.55),x,y,.8,1.571);put(new T.TorusGeometry(.74,.1,10,36),M(.75),x,y,.96);P(n,x,y,1)};
 stick('LS',-3.65,1.15);stick('RS',1.95,-.75);
 put(C(1.05,1.12,.16,32),M(.25),-1.95,-.75,.08,1.571);put(B(.52,1.6,.34),M(.72),-1.95,-.75,.26);put(B(1.6,.52,.34),M(.72),-1.95,-.75,.26);P('DR',-1.4,-.75,.45);
 for(const[n,x,y]of[['Y',0,.92],['A',0,-.92],['X',-.92,0],['B',.92,0]]){put(C(.4,.44,.4,24),M(.7),3.65+x,1.15+y,.22,1.571);P(n,3.65+x,1.15+y,.45)}
 put(C(.2,.2,.2,16),M(.75),-.8,1.1,.05,1.571);put(C(.2,.2,.2,16),M(.75),.8,1.1,.05,1.571);P('Menu',.8,1.1,.2);put(new T.TorusGeometry(.42,.07,8,30),M(.9),0,1.95,.06);{const g=new T.ConeGeometry(.3,.12,4);put(g,M(.9),0,1.95,.06,1.571)}
 cam.fov=24;cam.position.set(0,1.6,32);cam.lookAt(0,-.05,0);cam.updateMatrixWorld();cam.updateProjectionMatrix();window.spots={};for(const n in spot){const v=new T.Vector3(...spot[n]).project(cam);window.spots[n]=[+(v.x/2+.5).toFixed(3),+(.5-v.y/2).toFixed(3)]}
 return[-3,6,14]},
almanac(cam){put(B(6,1.3,8),M(.2),0,.65,0);put(B(5.7,1,7.8),M(.92),.22,.65,.12);put(B(6.1,.16,8.1),M(.24),0,1.38,0);for(let k=0;k<4;k++)put(B(.05,.9,1.2),M(.2),-3.05,.65,-2.7+k*1.8);
 put(new T.RingGeometry(1.75,1.95,40),M(.95),0,1.48,-.4,-1.57);for(let i=0;i<16;i++){const a=i/16*6.283;put(new T.ConeGeometry(.17,i%2?.5:.85,3),M(.95),Math.cos(a)*2.25,1.48,-.4+Math.sin(a)*2.25,0,-a,-1.57).scale.z=.1}
 {const s=new T.Shape();s.absarc(0,0,1.25,-1.9,1.9,false);s.absarc(-.75,0,1.32,1.2,-1.2,true);const g=new T.ShapeGeometry(s,24);put(g,M(.95),0,1.49,-.4,-1.57)}
 put(B(4.9,.04,.12),M(.9),0,1.47,-3.5);put(B(4.9,.04,.12),M(.9),0,1.47,3.5);for(const s of[-1,1])put(B(.12,.04,7),M(.9),s*2.45,1.47,0);
 put(B(.5,.03,3),M(.5),1.2,.15,5);{const c=[4.5,1.4];put(C(1.2,1.4,.25,24),M(.35),c[0],.12,c[1]);put(C(.4,.42,3.1,18),M(.95),c[0],1.7,c[1]);const f=new T.SphereGeometry(.24,12,10);put(f,new T.MeshBasicMaterial({color:0xffffff}),c[0],3.75,c[1]).scale.y=2.1;put(new T.TorusGeometry(.55,.1,8,18),M(.3),c[0]+1.6,.55,c[1],0,0,0)}
 cam.fov=36;cam.position.set(-4,13.5,16);cam.lookAt(1.1,.9,.2);return[-8,11,1]},
};
window.names=Object.keys(V);window.shoot=n=>{sd=7;S=new T.Scene();const cam=new T.PerspectiveCamera(40,1,.1,400);const L=V[n](cam);cam.updateProjectionMatrix();S.add(new T.HemisphereLight(0xffffff,0x777777,1.15));const l=new T.DirectionalLight(0xffffff,3.1);l.position.set(...L).multiplyScalar(3);l.castShadow=true;l.shadow.mapSize.set(2048,2048);const c=l.shadow.camera;c.left=c.bottom=-28;c.right=c.top=28;c.far=140;l.shadow.bias=-.0008;l.shadow.normalBias=.04;S.add(l);R.render(S,cam);return R.domElement.toDataURL('image/png')};window.ok=1</script>`;
const b=await chromium.launch({executablePath:'/usr/bin/google-chrome',args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']}),p=await b.newPage({viewport:{width:560,height:560}});
p.on('pageerror',e=>console.log('ERR',e.message));p.on('console',m=>{if(m.type()=='error')console.log(m.text())});
await p.route('http://x.test/**',q=>{const u=new URL(q.request().url()).pathname;if(u.startsWith('/n/'))return q.fulfill({contentType:'text/javascript',body:fs.readFileSync((process.env.THREE_DIR||'/home/claude/three/')+u.slice(3))});return q.fulfill({contentType:'text/html',body:page})});
await p.goto('http://x.test/');await p.waitForFunction('window.ok',null,{timeout:60000});
for(const n of await p.evaluate('names')){const d=await p.evaluate(n=>shoot(n),n);fs.writeFileSync('/tmp/pl_'+n.toLowerCase().replace(' ','')+'.png',Buffer.from(d.split(',')[1],'base64'))}
console.log('pad spots',JSON.stringify(await p.evaluate('spots')));await b.close();
