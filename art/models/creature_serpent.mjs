// The serpent of the drowned church: ~66 studs of old bronze going green, like the bells it listens to. 26 body lengths, all children of Root: Anim/serpent.luau lays them along a curve. Owner: creatures.
// Colours: scales, scales2 (verdigris), belly, fin, spine, tooth, eye (driven), barnacle, weed, skin
import * as K from '../lib/kit.mjs';import * as B from './_creature_lib.mjs';import * as P from './creature_parts.mjs';
const {T,V,lerp,cl,ss,sin,cos,PI,abs,max,min,exp,merge,mirror,put,ball,shade}=K,{sweep,shingle,solid,spike,horn,both}=B;
export const N=26,L=2.35;
export default function(k){const m=k.model('serpent',{height:16,pack:'creatures'}),R=K.rng(77);const Y=2.4,Z=-18;m.bone('Root',null,[0,0,0]);
const BZ='#9a7238',VG='#4f8c7a',FN='#2e6a66',BL='#c9b88a',SP='#d9c79a';const LEN=N*L;
const prof=[[0,1.12],[.05,1.2],[.14,1.62],[.28,1.95],[.5,1.8],[.7,1.3],[.86,.75],[1,.2]].map(([t,w])=>[t,w]);const W=B.spline(prof);
const BS=sweep(Array.from({length:14},(_,i)=>[0,Y,Z+i/13*LEN]),Array.from({length:14},(_,i)=>{const w=W(i/13);return{w:w*.92,a:w*1.08,b:w*.95}}));
const jit=(a,b)=>B.hash(Math.round(a*97),Math.round(b*811),5);
// fin membrane between spines: list of [root,tip]
const web=(sp,sag=.25)=>{const g=[];for(let i=0;i<sp.length-1;i++){const[a,b]=sp[i],[c,d]=sp[i+1];g.push(both(K.surf((u,v)=>{const p=a.clone().lerp(c,u).lerp(b.clone().lerp(d,u),v*(1-sag*sin(u*PI)*v)*.97);return p.toArray()},2,2)))}return merge(...g)};
for(let i=0;i<N;i++){const n=i+1,t0=i/N,t1=(i+1)/N,tm=(t0+t1)/2,w=W(tm),b='S'+n;m.bone(b,'Root',[0,Y,Z+i*L]);const small=i>19;
 const cols=small?7:9,rows=small?4:5;
 const top=(p)=>(u,t)=>{const v=jit(u*cols*2,t*rows*N),g=.1+.5*B.noise(u*5+3,t*22,1);return(p==(v<g))?1:0};
 const S=BS.S,o={lift:.11+.05*w,len:1.75,u0:-.07,u1:.57,wd:.62,round:i<6,jit:.18,shade:.42};
 m.piece('body'+n,b,merge(shade(BS.mesh(max(0,t0-.004),min(1,t1+.004),11,2,{r0:.95,r1:.95}),()=>.4),shingle(S,t0,t1,rows,cols,{...o,R,mask:top(false)})),{color:BZ,slot:'scales',mat:'Metal',refl:.05,shape:'Ball',shadow:i%2==0||undefined});
 // sail: two spines a length, skin running on into the next one
 const h=t=>(1.9*exp(-(((t-.07)/.09)**2))+.62+1.2*exp(-(((t-.9)/.07)**2)))*(t>.985?.5:1),sp=[];for(let j=0;j<3;j++){const t=min(.995,lerp(t0,t1,j/2+.12)),r=S(.25,t,-.1),e=r.clone().add(V((j%2-.5)*.12,h(t)*lerp(.9,1.08,jit(i,j%2+(j==2?0:0))),h(t)*.85));sp.push([r,e])}
 const lo=[];if(i>=N-4)for(let j=0;j<3;j++){const t=min(.995,lerp(t0,t1,j/2+.12)),r=S(.75,t,-.05),e=r.clone().add(V(0,-h(t)*.8,h(t)*.8));lo.push([r,e])}
 const SPN=()=>sp.slice(0,2).concat(lo.slice(0,2)).map(([a,e])=>spike(a,e.clone().lerp(a,-.09),.085*(.6+.4*w),4,[0,.05,-.12]));
 // its underside: one smooth skin from flank to flank, in a snake's own plates (tools/snake_bake.py; nights). U runs across, V along: a tile to a length, so that the plates go on from one to the next
 let bl=K.surf((u,v)=>S(lerp(.5,1,u),min(1,lerp(t0-.003,t1+.003,v)),.02+.05*w*sin(u*PI)).toArray(),14,3);bl=bl.index?bl.toNonIndexed():bl;{const a=bl.attributes.normal;let q=0;for(let j=0;j<a.count;j++)q+=a.getY(j);if(q>0)bl=B.flip(bl)}
 {const p=bl.attributes.position,c0=[S(.75,t0,0),S(.75,t1,0)],a=new Float32Array(p.count*2);for(let j=0;j<p.count;j++){const x=p.getX(j),y=p.getY(j)-Y,t=(p.getZ(j)-Z)/LEN;const an=Math.atan2(x/(w*.92),-y/w);a[j*2]=cl(.5+an/PI*.98,.004,.996);a[j*2+1]=-t*N}bl.setAttribute('uv',new T.Float32BufferAttribute(a,2))}
 const own=i<5||i>=N-3,scale=g=>{g=g.index?g.toNonIndexed():g;const p=g.attributes.position,a=new Float32Array(p.count*2);for(let j=0;j<p.count;j+=3){const o=(jit(j,i)*3|0);for(let e=0;e<3;e++){a[(j+e)*2]=.02+.2*abs(((p.getX(j+e)+p.getY(j+e))*.23+9)%2-1);a[(j+e)*2+1]=-p.getZ(j+e)/L}}g.setAttribute('uv',new T.Float32BufferAttribute(a,2));return g},bone=g=>{g=g.index?g.toNonIndexed():g;const n=g.attributes.position.count,a=new Float32Array(n*2);for(let j=0;j<n;j++){a[j*2]=.5;a[j*2+1]=.12+(j%3)*.01}g.setAttribute('uv',new T.Float32BufferAttribute(a,2));return g};
 const grey=(g,f)=>{const p=g.attributes.position,a=new Float32Array(p.count*3);for(let j=0;j<p.count;j++){const k=f(p.getX(j),p.getY(j),p.getZ(j));a[j*3]=a[j*3+1]=a[j*3+2]=k}g.setAttribute('color',new T.Float32BufferAttribute(a,3));return g};
 {const parts=[grey(bl,()=>1),grey(scale(shingle(S,t0,t1,rows,cols,{...o,R,mask:top(true)})),(x,y,z)=>.85+.3*jit(z,x)),...(own?[]:SPN().map(g=>grey(bone(g),()=>1.15)))],g=new T.BufferGeometry();for(const[k,z]of[['position',3],['normal',3],['uv',2],['color',3]]){const l=parts.map(q=>q.attributes[k].array),n=l.reduce((a,b)=>a+b.length,0),a=new Float32Array(n);let e=0;for(const b of l){a.set(b,e);e+=b.length}g.setAttribute(k,new T.Float32BufferAttribute(a,z))}
 g.userData={skin:'snake'};m.piece('belly'+n,b,g,{color:'#f4f4ee',slot:'scales2',mat:'CorrodedMetal',shadow:false,shape:'Ball'})}
 m.piece('sail'+n,b,merge(web(sp),...(lo.length?[web(lo)]:[])),{color:FN,slot:'fin',mat:'SmoothPlastic',trans:.12,shadow:false,shape:'Block',ao:false});
 if(own)m.piece('spines'+n,b,merge(...SPN()),{color:SP,slot:'spine',shadow:false,shape:'Block'})}
// limpets, barnacles and weed: it has not moved much this century
const ba=[],wd=[];for(const[i,u,t]of[[4,.1,.3],[4,.42,.6],[6,.05,.5],[9,.36,.3],[7,.12,.7]]){}
const barn=(seg,list)=>{const g=[];for(const[u,t,r]of list){const T0=(seg-1+t)/N,p=BS.S(u,T0,.12),d=BS.S(u,T0,1).sub(p).normalize(),q=new T.Quaternion().setFromUnitVectors(V(0,1,0),d),c=K.lathe([[.001,r*.35],[r*.4,r*.42],[r*.5,r*.85],[r*.62,r*.8],[r,0]],7);c.applyQuaternion(q);c.translate(p.x,p.y,p.z);g.push(solid(c))}return g};
[[3,[[.08,.4,.24],[.12,.62,.17],[.05,.7,.14],[.44,.3,.2]]],[6,[[.38,.4,.3],[.43,.55,.2],[.35,.66,.16],[.41,.2,.14]]],[10,[[.1,.5,.28],[.06,.3,.18],[.14,.32,.15]]]].forEach(([s,l])=>m.piece('barn'+s,'S'+s,merge(...barn(s,l)),{color:'#cfc6b4',slot:'barnacle',mat:'Slate',shadow:false,shape:'Block'}));
for(const[s,u0]of[[4,.45],[8,.06]]){const l=[];for(let i=0;i<7;i++){const T0=(s-1+R.r(.1,.9))/N,p=BS.S(u0+R.r(-.05,.05),T0,.1),x=Math.sign(p.x)||1;l.push({pts:[p,p.clone().add(V(x*.45,-.5,.5)),p.clone().add(V(x*.4,-R.r(1.2,2.4),1.4))],r:R.r(.08,.14),c:R.r(.6,1)})}m.bone('Weed'+s,'S'+s,BS.S(u0,(s-.5)/N,.1).toArray());m.piece('weed'+s,'Weed'+s,K.strands(l,4,3),{color:'#5d6b2f',slot:'weed',mat:'Grass',shadow:false,shape:'Block'})}
// pectoral fins
for(const[n,s]of[['R',1],['L',-1]]){const r=V(s*1.25,Y-.75,Z+L*2.5);m.bone('Fin'+n,'S3',r.toArray());const sp=[0,1,2,3,4].map(j=>{const a=lerp(.25,1.25,j/4),l=[3.4,3.7,3.3,2.6,1.8][j];return[r.clone().add(V(0,0,j*.16)),r.clone().add(V(s*cos(a)*l,-.5-.12*j,sin(a)*l+.2))]});m.piece('fin_'+n.toLowerCase(),'Fin'+n,web(sp,.3),{color:FN,slot:'fin',trans:.12,shadow:false,shape:'Block',ao:false});m.piece('finsp_'+n.toLowerCase(),'Fin'+n,merge(...sp.map(([a,e],j)=>spike(a,e.clone().lerp(a,-.05),j?.09:.16,4,[0,.12,-.1]))),{color:SP,slot:'spine',shadow:false,shape:'Block'})}
// ================= head: the joint is the back of the skull, it reaches 5.4 forward
const h=(x,y,z)=>[x,Y+y,Z+z],H=(p)=>p.map(q=>h(...q));m.bone('Head','Root',h(0,0,0)).bone('Jaw','Head',h(0,-.42,-.7));
const SK=sweep(H([[0,-.02,-5.5],[0,.04,-5],[0,.06,-3.9],[0,.12,-2.7],[0,.22,-1.6],[0,.15,-.4],[0,0,.9]]),[{w:.3,a:.22,b:.14},{w:.72,a:.42,b:.26},{w:.74,a:.44,b:.3},{w:.95,a:.62,b:.36},{w:1.34,a:.92,b:.5},{w:1.4,a:1.0,b:.78},{w:1.0,a:.98,b:.9}],{mod:v=>{const x=abs(v.x),s=v.x<0?-1:1,y=v.y-Y,z=v.z-Z,G=(cx,cy,cz,r)=>K.gauss(x,y,z,cx,cy,cz,r);v.y+=.3*G(.85,.75,-2.2,.55)-.12*G(0,.6,-3.2,.8);v.x+=s*(.22*G(.9,.6,-2.1,.5)-.2*G(1,.3,-2.55,.42)+.1*G(.6,.2,-5,.4));return v}});
m.piece('skull','Head',merge(shade(SK.mesh(0,1,20,14),(x,y,z)=>lerp(.5,.8,B.noise(x*3,y*3,z*3))),shingle(SK.S,.42,.99,8,13,{lift:.13,len:1.9,u0:-.1,u1:.6,round:true,R,wd:.6}),shingle(SK.S,.08,.44,8,9,{lift:.06,len:1.6,u0:-.02,u1:.52,R,wd:.58})),{color:BZ,slot:'scales',mat:'Metal',refl:.05});
const JW=sweep(H([[0,-.52,-5.15],[0,-.6,-4.7],[0,-.66,-3.4],[0,-.72,-2],[0,-.68,-.6],[0,-.5,.5]]),[{w:.25,a:.08,b:.16},{w:.6,a:.12,b:.3},{w:.62,a:.12,b:.38},{w:.98,a:.16,b:.5},{w:1.18,a:.3,b:.6},{w:.8,a:.3,b:.45}]);
m.piece('jaw','Jaw',merge(shade(JW.mesh(0,1,16,9),(x,y,z)=>.6+.35*B.noise(x*3,y*3,z*3)),shingle(JW.S,.1,.95,9,9,{lift:.07,len:1.7,u0:.46,u1:1.04,R,wd:.6})),{color:VG,slot:'scales2',mat:'CorrodedMetal',shadow:false});
m.piece('mouth','Head',shade(solid(put(ball(.78,.16,2.1,12,6),...h(0,-.22,-2.9))),()=>1),{color:'#3c1a22',slot:'mouth',shadow:false});m.piece('tongue','Jaw',merge(solid(put(ball(.9,.12,1.9,10,5),...h(0,-.52,-2.3))),solid(K.limb(H([[0,-.48,-1.6],[0,-.38,-3],[.05,-.42,-4.1]]),t=>.24*(1-t*.75),6,6))),{color:'#7c2f3c',slot:'mouth2',shadow:false});
const tu=[],tl=[];for(const s of[1,-1]){for(let i=0;i<9;i++){const z=-5.2+i*.42,x=[.3,.6,.72,.74,.74,.76,.82,.9,.96][i]*s*.96,l=[.42,.95,.6,.42,.75,.45,.4,.34,.28][i];tu.push(spike(h(x,-.06,z),h(x*1.04,-.1-l,z+.12),.085,4,[s*.05,0,-.06]))}for(let i=0;i<8;i++){const z=-4.98+i*.42,x=[.3,.52,.6,.62,.64,.72,.82,.92][i]*s,l=[.7,.5,.85,.4,.55,.38,.32,.26][i];tl.push(spike(h(x,-.55,z),h(x*1.12,-.5+l,z-.02),.075,4,[s*.06,0,-.06]))}}
m.piece('teeth','Head',merge(...tu),{color:'#e8dcb4',slot:'tooth',shadow:false,shape:'Block'});m.piece('teeth2','Jaw',merge(...tl),{color:'#e8dcb4',slot:'tooth',shadow:false,shape:'Block'});
// brow horns, chin
const hn=[];for(const s of[1,-1]){for(const[x,y,z,a,b,c,r]of[[.85,.95,-1.75,1.25,1.7,-.1,.24],[1.15,.6,-1.2,1.9,1.05,.4,.17],[.42,1.05,-1.2,.6,1.75,.3,.17],[1.2,-.05,-.6,1.95,-.1,.8,.14]])hn.push(horn([h(s*x,y,z),h(s*lerp(x,a,.45),lerp(y,b,.62),lerp(z,c,.42)),h(s*a,b,c)],r,{seg:6,rs:6,rings:4}));hn.push(solid(put(new T.TorusGeometry(.13,.05,5,8),...h(s*.32,.42,-5.05),.9,s*.4,0)))}
m.piece('horns','Head',merge(...hn),{color:SP,slot:'spine',mat:'Slate',shadow:false,shape:'Block'});
for(const[n,s]of[['R',1],['L',-1]]){const l=n.toLowerCase(),e=h(s*1.02,.5,-2.2);m.bone('Eye'+n,'Head',e).bone('Lid'+n,'Head',e);const f=(g,o=0)=>put(g,e[0]+s*o*.86,e[1]+o*.2,e[2]-o*.45,0,-s*1.05,0);
 m.piece('eye_'+l,'Eye'+n,solid(f(ball(.27,.25,.2,12,8))),{color:'#c8ffd8',slot:'eye',mat:'Neon',shadow:false,ao:false});m.piece('pupil_'+l,'Eye'+n,solid(f(ball(.035,.19,.05,6,6),.19)),{color:'#0e1a16',slot:'pupil',shadow:false});
 m.piece('lid_'+l,'Lid'+n,both(f(K.surf((u,v)=>{const a=lerp(-1.5,1.5,u),b=lerp(-1.25,.95,v);return[.34*sin(a),.31*cos(b)*(.35+.65*cos(a)),-.3*sin(b)*(.2+.8*cos(a))-.02]},8,6))),{color:'#6d5228',slot:'lid',mat:'Metal',shadow:false});
 // ear fins
 const r=V(...h(s*1.18,.1,-.45));m.bone('Frill'+n,'Head',r.toArray());const sp=[0,1,2,3,4,5].map(j=>{const a=lerp(1.15,-.95,j/5),q=[2.0,2.7,3,2.8,2.3,1.6][j];return[r.clone().add(V(0,.55-j*.22,.1)),r.clone().add(V(s*(.55+.4*cos(a))*q*.55,sin(a)*q,cos(a)*q*.72+.3))]});
 m.piece('frill_'+l,'Frill'+n,web(sp,.28),{color:'#b0613a',slot:'frill',trans:.1,shadow:false,shape:'Block',ao:false});m.piece('frillsp_'+l,'Frill'+n,merge(...sp.map(([a,b])=>spike(a,b.clone().lerp(a,-.1),.09,4))),{color:SP,slot:'spine',shadow:false,shape:'Block'});
 // barbels
 const w=[h(s*.45,-.02,-5.1),h(s*1.35,-.3,-4.7),h(s*1.9,-1,-3.7),h(s*2.05,-1.7,-2.4)];m.bone('Whisk'+n,'Head',w[0]).bone('Whisk2'+n,'Whisk'+n,w[1]);
 m.piece('whisk_'+l,'Whisk'+n,solid(K.limb([w[0],[(w[0][0]+w[1][0])/2,Y+.02,Z-5.05],w[1]],t=>.1-.03*t,5,5)),{color:SP,slot:'whisker',shadow:false,shape:'Block'});m.piece('whisk2_'+l,'Whisk2'+n,solid(K.limb(w.slice(1),t=>.07*(1-t*.85),7,5)),{color:SP,slot:'whisker',shadow:false,shape:'Block'})}
const bd=[];for(let i=0;i<9;i++){const q=(i/8-.5)*2;bd.push({pts:[h(q*.55,-.95,-3.4-.3*abs(q)),h(q*.7,-1.5,-3.2),h(q*.6,-2-R.r(0,.9)*(1-abs(q)*.5),-2.6)],r:.09,c:R.r(.7,1)})}m.bone('Beard','Jaw',h(0,-1,-3.4));m.piece('beard','Beard',K.strands(bd,4,3),{color:'#5d6b2f',slot:'weed',mat:'Grass',shadow:false,shape:'Block'});
return m}
