// hand_fine_right: the player's own hand for the maker's board, where it is seen four times life size. Owner: hands.
// props_hands.mjs stays the hand for walking about; this one is sized to the fine wands (wrist to finger tip 1.7, a grip is .2 thick) and is made to HOLD one.
// Origin = WRIST. Fingers along -Z, palm faces -X, thumb up (+Y), back of the hand +X. Root > Forearm, Root > Hand > {Thumb1>2>3, Index1>2>3, Middle.., Ring.., Pinky..}.
// Every finger is straight at rest: curl = Angles(0, +a, 0) on 1, 2, 3; spread = Angles(b, 0, 0) on 1. The thumb is modelled already turned toward the fingers; its axes are in src/shared/HandBones.luau,
// which this file writes, so that choreography and mesh can never disagree about a joint. Every joint is a ball of the same radius on both of its bones: it can bend without opening.
// Slots: skin, nail, linen, cuff, trim, sleeve.
import fs from 'fs';import path from 'path';
import {T,V,J,limb,surf,shade,bake,cl,ss,lerp,sin,cos,PI,max,min,abs,sqrt,exp,hypot,lathe} from './_props.mjs';
import {nets} from './props_hands.mjs';
const norm=a=>{const l=hypot(...a)||1;return a.map(v=>v/l)},sub=(a,b)=>a.map((v,i)=>v-b[i]),add=(a,b,k=1)=>a.map((v,i)=>v+b[i]*k),dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],mix=(a,b,t)=>a.map((v,i)=>lerp(v,b[i],t));
const smin=(a,b,k)=>{const h=max(k-abs(a-b),0)/k;return min(a,b)-h*h*k/4},smax=(a,b,k)=>-smin(-a,-b,k);
const seg=(p,a,b,r1,r2)=>{const X=b[0]-a[0],Y=b[1]-a[1],Z=b[2]-a[2],x=p[0]-a[0],y=p[1]-a[1],z=p[2]-a[2],t=cl((x*X+y*Y+z*Z)/(X*X+Y*Y+Z*Z+1e-9));return hypot(x-X*t,y-Y*t,z-Z*t)-lerp(r1,r2,t)};
const ell=(p,c,r)=>{const k=hypot((p[0]-c[0])/r[0],(p[1]-c[1])/r[1],(p[2]-c[2])/r[2]);return(k-1)*min(...r)};
// name, first joint, lengths, radii at the three joints and the tip
const F=[['Index',[.035,.245,-.86],[.375,.235,.15],[.112,.099,.09,.079]],['Middle',[.055,.082,-.9],[.415,.265,.16],[.114,.101,.092,.081]],['Ring',[.045,-.085,-.865],[.385,.25,.155],[.108,.095,.087,.077]],['Pinky',[.01,-.238,-.78],[.295,.18,.135],[.095,.083,.076,.067]]];
const TP=[[-.05,.17,-.17],[-.215,.36,-.44],[-.335,.355,-.725],[-.425,.285,-.905]],TR=[.15,.122,.107,.09]; // thumb joints, tip centre
const TD=[0,1,2].map(i=>norm(sub(TP[i+1],TP[i]))),tn=norm([.42,-.35,-.84]);
const TN=TD.map(d=>norm(add(tn,d,-dot(tn,d)))),TX=TD.map((d,i)=>norm(cross(d,TN[i]))); // pad side, and the axis that flexes toward it
// one bone from a to b: back = the back of the finger (unit), tip = it ends in a pad and a nail
function bone3(a,b,r0,r1,back,o={}){const t=norm(sub(b,a)),L=hypot(...sub(b,a)),w=cross(back,t);const pad=add(add(a,t,L*.86),back,-r1*.16),pr=r1*.985;
 const loc=p=>{const q=sub(p,a);return[dot(q,back),dot(q,w),dot(q,t)]},nl=[.62,.8]; // up, across, along; nail half width and half length in tip radii
 const nailE=(c,z)=>(abs(c/(r1*nl[0]))**2.6+abs((z-(L-r1*.12))/(r1*nl[1]))**2.6)**(1/2.6);
 const f=p=>{const[u,c,z]=loc(p),k=cl(z/L),r=lerp(r0,r1,k)*(1-(o.tip?.03:.06)*sin(k*PI));let d=hypot(u*(u>0?1.05:1),c,z-L*k)-r;
  if(o.tip)d=smin(d,hypot(...sub(p,pad))-pr,.03);
  else d=smin(d,ell([u,c,z],[-r*.38,0,L*(o.base?.6:.52)],[r*.74,r*.78,L*.3]),.05); // the soft cushion between two joints
  if(!o.base||o.thumb)d=smin(d,ell([u,c,z],[r0*.42,0,.01],[r0*.62,r0*.8,r0*.7]),.04); // knuckle
  const fold=(h,rr,side)=>exp(-(((z-h)/(rr*.085))**2))*ss(.15,.7,side*u/rr); // wrinkles over the knuckle, folds under the joint
  if(!o.base||o.thumb)for(const h of[-.32,-.05,.24])d+=.0075*fold(h*r0,r0,1)*ss(1.1,.3,abs(c)/r0);
  if(!o.base)d+=.011*fold(.12*r0,r0,-1);
  if(o.base&&!o.thumb)d+=.008*fold(L*.36,r0,-1);
  if(!o.tip)d+=.008*fold(L-r1*.25,r1,-1);
  if(o.tip&&u>0){const e=nailE(c,z);d+=.012*exp(-(((e-1.05)/.13)**2))+.006*ss(1,.8,e)}
  return d*.92};
 const tone=(x,y,z)=>{const[u,c,h]=loc([x,y,z]);let k=0;const rr=lerp(r0,r1,cl(h/L));
  if(!o.base||o.thumb)for(const q of[-.32,-.05,.24])k=max(k,.2*exp(-(((h-q*r0)/(r0*.1))**2))*ss(.2,.7,u/rr)*ss(1.1,.4,abs(c)/r0));
  if(!o.base)k=max(k,.26*exp(-(((h-.12*r0)/(r0*.12))**2))*ss(.1,.6,-u/rr));
  if(!o.tip)k=max(k,.24*exp(-(((h-L+r1*.25)/(r1*.12))**2))*ss(.1,.6,-u/rr));
  if(o.tip&&u>0)k=max(k,.34*exp(-(((nailE(c,h)-1.08)/.14)**2)));
  return .95-k};
 const lo=[0,1,2].map(i=>min(a[i],b[i])-max(r0,r1)*1.35),hi=[0,1,2].map(i=>max(a[i],b[i])+max(r0,r1)*1.35);
 const g=shade(nets(f,lo,hi,o.cell||.0175),tone);let nail=null;
 if(o.tip){const m=new T.Matrix4().makeBasis(V(...w),V(...back),V(...t)),c=add(a,t,L-r1*.12);if(m.determinant()<0)throw Error('nail basis');
  nail=surf((v,k)=>{const q=v*2*PI,e=2/2.6,x=Math.sign(cos(q))*abs(cos(q))**e*k*r1*nl[0],cz=Math.sign(sin(q))*abs(sin(q))**e*k,z=cz*r1*nl[1],over=max(0,z-r1*.12);
   return[x,sqrt(max(1e-4,r1*r1-x*x*1.05-over*over*.9))/1.05+.004-(k>.93?.014:0)+(cz>.8?.006*ss(.8,1,cz):0),z]},26,9,true);
  const probe=nail.attributes.normal;if(probe.getY(26*4+6)<0){const ix=nail.index.array;for(let i=0;i<ix.length;i+=3)[ix[i+1],ix[i+2]]=[ix[i+2],ix[i+1]];nail.computeVertexNormals()}
  nail=shade(nail,(x,y,z)=>{const h=z/(r1*nl[1]);return lerp(.86,.98,ss(-1,.4,h))+.1*exp(-(((x/(r1*.42))**2+((h+.86)/.36)**2)))});nail.applyMatrix4(m);nail.translate(...c)}
 return{g,nail,pad:[pad,pr]}}
function palm(){const B=F.map(([,p,,r])=>({p,r:r[0]}));
 const crease=[[[-.27,-.62],[-.12,-.7],[.08,-.76],[.2,-.83]],[[-.2,-.44],[0,-.56],[.18,-.66],[.29,-.68]],[[.03,-.13],[.02,-.34],[.1,-.52],[.28,-.67]]];
 const line=(y,z,pts)=>{let m=9;for(let i=0;i<pts.length-1;i++){const a=pts[i],b=pts[i+1],X=b[0]-a[0],Y=b[1]-a[1],t=cl(((y-a[0])*X+(z-a[1])*Y)/(X*X+Y*Y));m=min(m,hypot(y-a[0]-X*t,z-a[1]-Y*t))}return m};
 const f=p=>{const[x,y,z]=p;let d=(hypot(x/.155,y/.225)-1)*.15;d=smax(d,z-.3,.04);d=smax(d,-.2-z,.1); // wrist, oval
  for(const{p:k,r}of B)d=smin(d,seg(p,[.0,k[1]*.62,-.16],[k[0]-.012,k[1],k[2]],.13,r*1.02),.1);
  d=smin(d,seg(p,[-.05,.12,-.2],mix(TP[0],TP[1],.72),.15,.118),.12); // ball of the thumb
  d=smin(d,seg(p,[-.045,-.14,-.24],[-.05,-.215,-.58],.12,.095),.1); // heel
  d=smin(d,seg(p,[-.03,.2,-.36],[-.075,.3,-.5],.085,.05),.12); // the web between thumb and finger
  for(let i=0;i<4;i++){const{p:k,r}=B[i];d=smin(d,seg(p,[k[0]-.055,k[1],k[2]+.08],[k[0]-.05,k[1],k[2]-.02],r*.74,r*.74),.05);
   if(i<3){const q=B[i+1].p;d=smin(d,seg(p,mix(k,q,.5),add(mix(k,q,.5),[-.03,0,-.075]),.07,.05),.045)} // webs
   d=smin(d,seg(p,[.085,k[1]*.5,-.24],[k[0]+.078,k[1],k[2]+.08],.012,.018),.055);d=smin(d,ell(p,[k[0]+.052,k[1],k[2]+.01],[.066,.076,.1]),.05)} // sinew and knuckle
  d=smax(d,-ell(p,[-.36,.02,-.52],[.27,.25,.34]),.09); // hollow
  if(x<0)for(const c of crease)d+=.0085*exp(-((line(y,z,c)/.013)**2));
  if(x>.05)for(const{p:k}of B)for(const o of[-.045,-.01,.03])d+=.005*exp(-(((z-k[2]-o)/.008)**2))*exp(-(((y-k[1])/.055)**2));
  if(x<0)for(const o of[-.02,.02])d+=.005*exp(-(((z-o)/.01)**2));
  return d};
 return shade(nets(f,[-.36,-.45,-1.06],[.26,.5,.2],.028),(x,y,z,nx)=>{let k=0;if(nx<-.1)for(const c of crease)k=max(k,.3*exp(-((line(y,z,c)/.016)**2)));if(nx>.3)for(const{p:q}of B)k=max(k,.13*exp(-(((y-q[1])/.05)**2))*max(...[-.045,-.01,.03].map(o=>exp(-(((z-q[2]-o)/.011)**2)))));
  return .94-k-(nx>.5?.05*exp(-((line(y,z,[[.02,-.1],[.06,-.35],[.17,-.5],[.165,-.72]])/.014)**2)):0)})}
export default k=>{const m=k.model('hand_fine_right',{height:3.2,pack:'handfine'}).bone('Root',null,[0,0,0]).bone('Forearm','Root',[0,0,0]).bone('Hand','Root',[0,0,0]);
 for(let i=0;i<3;i++)m.bone('Thumb'+(i+1),i?'Thumb'+i:'Hand',TP[i]);
 const skin={color:'#e9b48f',slot:'skin',shape:'Ball',shadow:true,ao:false},nailO={color:'#f0c4ab',slot:'nail',shape:'Ball',shadow:false,ao:false,refl:.04},rows={};
 m.piece('palm','Hand',palm(),{...skin,shape:'Block'});
 const put3=(n,P,R,backs,th)=>{for(let i=0;i<3;i++){const b=bone3(P[i],P[i+1],R[i],R[i+1],backs[i],{tip:i==2,base:i==0,thumb:th,cell:th?.024:n=="Pinky"?.0195:.0215});m.piece(n.toLowerCase()+(i+1),n+(i+1),b.g,skin);if(b.nail)m.piece(n.toLowerCase()+'_nail',n+'3',b.nail,nailO);if(i==2)rows[n]={P,R,pad:sub(b.pad[0],P[2]),pr:b.pad[1]}}};
 for(const[n,p,L,R]of F){const P=[p];for(let i=0;i<3;i++)P.push(add(P[i],[0,0,-L[i]]));for(let i=0;i<3;i++)m.bone(n+(i+1),i?n+i:'Hand',P[i]);put3(n,P,R,[[1,0,0],[1,0,0],[1,0,0]])}
 put3('Thumb',TP,TR,TN.map(v=>v.map(q=>-q)),true);
 // ---- the sleeve: shirt linen, a turned-back velvet cuff with braid and two buttons, wool behind it
 const OV=1.18; // taller than wide, like the wrist
 const ring=(fr,fz,nu,nv)=>surf((v,t)=>{const q=v*2*PI,r=fr(t,q);return[sin(q)*r,cos(q)*r*OV,fz(t,q)]},nu,nv,true);
 const frill=q=>.016*sin(q*9+sin(q*2)*2)+.01*sin(q*17+1);
 m.piece('linen','Forearm',shade(ring((t,q)=>(t<.5?lerp(.3,.262,t*2):lerp(.243,.2,t*2-1))+frill(q)*(1-abs(t*2-1))**2*1.1,(t,q)=>.42-(1-abs(t*2-1))*.36+.012*sin(q*5),64,14),(x,y,z)=>lerp(1,.72,ss(.12,.34,z))-.1*exp(-(((z-.115)/.01)**2))),{color:'#efe3c6',slot:'linen',mat:'Fabric',shape:'Cylinder',shadow:true,ao:false});
 const notch=(q,s)=>.16*exp(-(((q-1.75)/.12)**2))*s,along=(q,e)=>lerp(.98,.2,ss(0,1,e)**.9)+notch(q,e)+.012*sin(q*2)*e;
 const cr=(t,q)=>(t<.46?lerp(.405,.45,t/.46):t<.54?.45:lerp(.415,.3,(t-.54)/.46))+.008*sin(q*3+1)+.006*sin(q*7+t*5);
 m.piece('cuff','Forearm',shade(ring(cr,(t,q)=>along(q,t<.5?t*2:2-t*2),64,16),(x,y)=>1-.1*sin(Math.atan2(x,y)*23)**8),{color:'#7c1526',slot:'cuff',mat:'Fabric',shape:'Cylinder',shadow:true,ao:false});
 const at=(q,e,o=0)=>{const r=lerp(.405,.45,e)+o+.008*sin(q*3+1);return[sin(q)*r,cos(q)*r*OV,along(q,e)]};
 const cord=(e,w,ph)=>limb(Array.from({length:97},(_,i)=>at(i/96*2*PI,e,.008)),()=>w,192,5,(t,a)=>1+.32*sin(a*2+t*420+ph));
 const btn=(q,e)=>{const p=at(q,e,.004),g=lathe([[0,.05],[.02,.049],[.028,.04],[.04,.043],[.05,.034],[.056,.018],[.052,0]].reverse(),18);g.applyQuaternion(new T.Quaternion().setFromUnitVectors(V(0,1,0),V(sin(q),cos(q)/OV,0).normalize()));g.translate(...p);return g};
 m.piece('trim','Forearm',J(cord(.93,.014,0),cord(.8,.009,2),btn(1.18,.52),btn(1.18,.2)),{color:'#d9a648',slot:'trim',mat:'Metal',shape:'Cylinder',shadow:false,ao:false});
 const pleat=(q,z)=>z*8.5+sin(q)*1.9+cos(q*2)*.8;
 m.piece('sleeve','Forearm',shade(ring((t,q)=>{const z=t*2.9;return lerp(.375,.53,ss(0,.8,t))+.03*sin(pleat(q,z))*ss(.02,.12,t)*(1-.6*t)+.018*sin(z*4+q*2)+.01*sin(q*5+z*6)},t=>.82+t*2.9,44,46),(x,y,z)=>.98-.24*max(0,-sin(pleat(Math.atan2(x,y),z-.82)))**1.5),{color:'#3d4a73',slot:'sleeve',mat:'Fabric',shape:'Cylinder',shadow:true,ao:false});
 const n=v=>+v.toFixed(5),v3=a=>`Vector3.new(${a.map(n)})`;let L='--!strict\n-- GENERATED by art/models/hands_fine.mjs. Do not edit. Joints of hand_fine_right: at = joint positions from the wrist (the fourth is the middle of the finger tip), r = radii there,\n-- axis = what a curl turns about, back = the back of each bone, pad = middle of the finger pad from the last joint, pr = its radius.\nreturn {\n';
 for(const k2 of['Thumb','Index','Middle','Ring','Pinky']){const q=rows[k2],th=k2=='Thumb';L+=`\t{ name = "${k2}", at = { ${q.P.map(v3).join(', ')} }, r = { ${q.R.join(', ')} }, axis = { ${(th?TX:[[0,1,0],[0,1,0],[0,1,0]]).map(v3).join(', ')} }, back = { ${(th?TN.map(v=>v.map(x=>-x)):[[1,0,0],[1,0,0],[1,0,0]]).map(v3).join(', ')} }, pad = ${v3(q.pad)}, pr = ${n(q.pr)} },\n`}
 fs.writeFileSync(path.resolve(import.meta.dirname,'../../src/shared/HandBones.luau'),L+'}\n');
 return bake(m,{own:true,floor:false,k:.22,res:40})};
