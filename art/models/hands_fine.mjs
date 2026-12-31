// hand_fine_right: the player's own hand for the maker's board, where it is seen four times life size. Owner: hands.
// props_hands.mjs stays the hand for walking about; this one is sized to the fine wands (wrist to finger tip 1.7, a grip is .2 thick) and is made to HOLD one.
// Origin = WRIST. Fingers along -Z, palm faces -X, thumb up (+Y), back of the hand +X. Root > Forearm, Root > Hand > {Thumb1>2>3, Index1>2>3, Middle.., Ring.., Pinky..}.
// Every finger is straight at rest: curl = Angles(0, +a, 0) on 1, 2, 3; spread = Angles(b, 0, 0) on 1. The thumb is modelled already turned toward the fingers; its axes are in src/shared/HandBones.luau,
// which this file writes, so that choreography and mesh can never disagree about a joint. Every joint is a ball of the same radius on both of its bones: it can bend without opening.
// Slots: skin, nail, linen, cuff, trim, sleeve.
import {photo} from './_real.mjs';import fs from 'fs';import path from 'path';
import {T,V,J,limb,surf,shade,bake,cl,ss,lerp,sin,cos,PI,max,min,abs,sqrt,exp,hypot,lathe} from './_props.mjs';
import {nets} from './props_hands.mjs';
const norm=a=>{const l=hypot(...a)||1;return a.map(v=>v/l)},sub=(a,b)=>a.map((v,i)=>v-b[i]),add=(a,b,k=1)=>a.map((v,i)=>v+b[i]*k),dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],mix=(a,b,t)=>a.map((v,i)=>lerp(v,b[i],t));
const smin=(a,b,k)=>{const h=max(k-abs(a-b),0)/k;return min(a,b)-h*h*k/4},smax=(a,b,k)=>-smin(-a,-b,k);
const seg=(p,a,b,r1,r2)=>{const X=b[0]-a[0],Y=b[1]-a[1],Z=b[2]-a[2],x=p[0]-a[0],y=p[1]-a[1],z=p[2]-a[2],t=cl((x*X+y*Y+z*Z)/(X*X+Y*Y+Z*Z+1e-9));return hypot(x-X*t,y-Y*t,z-Z*t)-lerp(r1,r2,t)};
const ell=(p,c,r)=>{const k=hypot((p[0]-c[0])/r[0],(p[1]-c[1])/r[1],(p[2]-c[2])/r[2]);return(k-1)*min(...r)};
// colour that rides on the skin: [r,g,b] multipliers. Vertex colours reach Roblox in the GLB packs; the slot colour still sets the complexion.
const paint=(g,fn)=>{g=g.index?g.toNonIndexed():g;const p=g.attributes.position,n=g.attributes.normal,c=new Float32Array(p.count*3);for(let i=0;i<p.count;i++)c.set(fn(p.getX(i),p.getY(i),p.getZ(i),n.getX(i),n.getY(i),n.getZ(i)).map(v=>cl(v)),i*3);g.deleteAttribute('uv');g.setAttribute('color',new T.Float32BufferAttribute(c,3));return g};
const hsh=(x,y,z)=>{const s=sin(x*127.1+y*311.7+z*74.7)*43758.5453;return s-Math.floor(s)},vn=(x,y,z)=>{const i=Math.floor(x),j=Math.floor(y),k=Math.floor(z),f=x-i,g=y-j,h=z-k,S=t=>t*t*(3-2*t),L=lerp,u=S(f),v=S(g),w=S(h);return L(L(L(hsh(i,j,k),hsh(i+1,j,k),u),L(hsh(i,j+1,k),hsh(i+1,j+1,k),u),v),L(L(hsh(i,j,k+1),hsh(i+1,j,k+1),u),L(hsh(i,j+1,k+1),hsh(i+1,j+1,k+1),u),v),w)};
const mul=(a,b,t)=>a.map((v,i)=>v*lerp(1,b[i],cl(t)));
const RED=[1,.8,.755],FOLD=[.7,.5,.45],PALE=[1,1.03,1.03],BLUE=[.88,.95,1];
const skinTone=(x,y,z)=>{const m=vn(x*9+3,y*9,z*9)*.6+vn(x*31,y*31+5,z*31)*.4;return[.965-.03*(m-.5),.95-.1*(m-.5),.945-.11*(m-.5)]};
// name, first joint, lengths, radii at the three joints and the tip
const F=[['Index',[.035,.245,-.86],[.375,.235,.18],[.112,.099,.088,.071]],['Middle',[.055,.082,-.9],[.415,.265,.19],[.114,.101,.09,.073]],['Ring',[.045,-.085,-.865],[.385,.25,.185],[.108,.095,.085,.069]],['Pinky',[.01,-.238,-.78],[.295,.185,.155],[.095,.083,.074,.06]]];
const TP=[[-.05,.17,-.17],[-.2,.4,-.42],[-.33,.452,-.715],[-.452,.382,-.905]],TR=[.15,.12,.105,.084]; // thumb joints, tip centre
const TD=[0,1,2].map(i=>norm(sub(TP[i+1],TP[i]))),tn=norm([.3,-.5,-.8]);
const TN=TD.map(d=>norm(add(tn,d,-dot(tn,d)))),TX=TD.map((d,i)=>norm(cross(d,TN[i]))); // pad side, and the axis that flexes toward it
// one bone from a to b: back = the back of the finger (unit), tip = it ends in a pad and a nail. The skin is found by feeling outward from the bone, so rings can crowd where the wrinkles are
function bone3(a,b,r0,r1,back,o={}){const t=norm(sub(b,a)),L=hypot(...sub(b,a)),w=cross(back,t);const pad=add(add(a,t,L*.8),back,-r1*.16),pr=r1*1.04;
 const loc=p=>{const q=sub(p,a);return[dot(q,back),dot(q,w),dot(q,t)]},nl=[.68,.98],nz=L-r1*.12; // up, across, along; nail half width and half length in tip radii
 const nailE=(c,z)=>(abs(c/(r1*nl[0]))**2.8+abs((z-nz)/(r1*nl[1]))**2.8)**(1/2.8),J0=!o.base||o.thumb,WR=[-.46,-.24,-.03,.2,.44];
 const f=p=>{const[u,c,z]=loc(p),k=cl(z/L),r=lerp(r0,r1,k)*(1-(o.tip?.035:.075)*sin(k*PI));let d=hypot(u*(u>0?1.06:1),c,z-L*k)-r;
  if(o.tip)d=smin(d,hypot(...sub(p,pad))-pr,.03);
  else d=smin(d,ell([u,c,z],[-r*.36,0,L*(o.base?.6:.52)],[r*.76,r*.8,L*.3]),.06); // the soft cushion between two joints
  if(J0)d=smin(d,ell([u,c,z],[r0*.4,0,.0],[r0*.66,r0*.84,r0*.78]),.05); // knuckle
  const fold=(h,wd,side,rr)=>exp(-(((z-h)/wd)**2))*ss(.05,.65,side*u/rr);
  if(J0)WR.forEach((h,i)=>{d+=r0*[.035,.06,.075,.06,.035][i]*fold(h*r0+.06*r0*sin(c/r0*2.4+i*1.7),r0*.075,1,r0)*ss(1.05,.35,abs(c)/r0)});
  if(!o.base){d+=r0*.1*fold(.08*r0,r0*.1,-1,r0);d+=r0*.05*fold(.36*r0,r0*.07,-1,r0)}
  if(o.base&&!o.thumb)d+=r0*.07*fold(L*.34,r0*.1,-1,r0);
  if(!o.tip)d+=r1*.07*fold(L-r1*.22,r1*.1,-1,r1);
  if(o.tip&&u>0){const e=nailE(c,z);d+=r1*(.15*exp(-(((e-1.06)/.11)**2))-.05*exp(-(((e-1.3)/.16)**2))+.09*ss(1,.8,e))} // nail bed, its groove and the fold of skin round it
  return d};
 const tone=(x,y,z)=>{const[u,c,h]=loc([x,y,z]);let q=skinTone(x,y,z);const rr=lerp(r0,r1,cl(h/L)),up=ss(-.1,.7,u/rr),dn=ss(.1,.75,-u/rr);
  q=mul(q,[1,.95,.93],dn*.8);
  if(J0){q=mul(q,RED,.62*up*exp(-((h/(r0*.75))**2)));WR.forEach((v,i)=>{q=mul(q,FOLD,[.25,.42,.5,.42,.25][i]*up*ss(1.05,.4,abs(c)/r0)*exp(-(((h-v*r0-.06*r0*sin(c/r0*2.4+i*1.7))/(r0*.085))**2)))})}
  if(!o.base)q=mul(q,FOLD,.62*dn*exp(-(((h-.08*r0)/(r0*.12))**2))+.3*dn*exp(-(((h-.36*r0)/(r0*.08))**2)));
  if(!o.tip)q=mul(q,FOLD,.5*dn*exp(-(((h-L+r1*.22)/(r1*.12))**2)));
  if(o.base&&!o.thumb)q=mul(q,FOLD,.45*dn*exp(-(((h-L*.34)/(r0*.12))**2)));
  if(o.tip){q=mul(q,RED,.75*ss(L*.25,L*.95,h)*(.45+.55*dn));if(u>0)q=mul(q,[.55,.38,.32],.75*exp(-(((nailE(c,h)-1.07)/.12)**2)));if(o.stain)q=mul(q,[.62,.45,.32],.5*dn*ss(.42,.7,vn(x*14+o.stain,y*14,z*14))*ss(L*.3,L*.8,h))}
  return q};
 // rings: a half ball behind, the shaft (crowded near both joints), a half ball in front
 const NU=o.nu||24,c0=6,c1=o.tip?10:6,nb=o.tip?26:26,rows=[];for(let i=0;i<=c0;i++)rows.push([0,-cos(i/c0*PI/2)]);
 for(let i=1;i<nb;i++){const v=i/nb;let g=0;const den=x=>1+(J0?2.6:.6)*exp(-((x*L/(r0*.6))**2))+1.4*exp(-(((1-x)*L/(r1*.6))**2));let tot=0;for(let q=0;q<60;q++)tot+=den((q+.5)/60);let ac=0;for(let q=0;q<60;q++){const e=den((q+.5)/60)/tot;if(ac+e>=v){g=(q+(v-ac)/e)/60;break}ac+=e}rows.push([g,0])}
 for(let i=0;i<=c1;i++)rows.push([1,sin(i/c1*PI/2)]);
 const P=[],N=[],I=[],e=.0018;for(const[k,s]of rows)for(let i=0;i<NU;i++){const q=i/NU*2*PI,cs=sqrt(max(0,1-s*s)),dir=[0,1,2].map(j=>(back[j]*cos(q)+w[j]*sin(q))*cs+t[j]*s),o0=add(a,t,L*k);let lo=0,hi=max(r0,r1)*1.7;for(let j=0;j<18;j++){const m=(lo+hi)/2;f(add(o0,dir,m))<0?lo=m:hi=m}const x=add(o0,dir,lo);P.push(...x);const g=norm([0,1,2].map(j=>{const u=[...x],v=[...x];u[j]+=e;v[j]-=e;return f(u)-f(v)}));N.push(...g)}
 for(let j=0;j<rows.length-1;j++)for(let i=0;i<NU;i++){const A=j*NU+i,B=j*NU+(i+1)%NU,C=A+NU,D=B+NU;I.push(A,B,C,B,D,C)}
 let G=new T.BufferGeometry();G.setAttribute('position',new T.Float32BufferAttribute(P,3));G.setAttribute('normal',new T.Float32BufferAttribute(N,3));{const v=j=>V(P[j*3],P[j*3+1],P[j*3+2]),j=I.slice(NU*6*12,NU*6*12+3),n=v(j[1]).sub(v(j[0])).cross(v(j[2]).sub(v(j[0])));if(n.dot(V(N[j[0]*3],N[j[0]*3+1],N[j[0]*3+2]))<0)for(let i=0;i<I.length;i+=3)[I[i+1],I[i+2]]=[I[i+2],I[i+1]]}G.setIndex(I);
 const g=paint(G,tone);let nail=null;
 if(o.tip){const m=new T.Matrix4().makeBasis(V(...w),V(...back),V(...t)),c=add(a,t,nz);
  nail=surf((v,k)=>{const q=v*2*PI,e=2/2.8,x=Math.sign(cos(q))*abs(cos(q))**e*k*r1*nl[0],cz=Math.sign(sin(q))*abs(sin(q))**e*k,z=cz*r1*nl[1],zz=z+nz,over=max(0,zz-L);
   return[x,sqrt(max(1e-4,r1*r1-x*x*1.12-over*over*.55))/1.06-r1*.02-(k>.95?r1*.13:0)+r1*.05*ss(.55,1,cz)-r1*.05*ss(-.6,-1,cz),z+(cz>.6?r1*.1*ss(.6,1,cz)*(1-(x/(r1*.7))**2):0)]},28,12,true);
  if(nail.attributes.normal.getY(29*5+7)<0){const ix=nail.index.array;for(let i=0;i<ix.length;i+=3)[ix[i+1],ix[i+2]]=[ix[i+2],ix[i+1]];nail.computeVertexNormals()}
  nail=paint(nail,(x,y,z)=>{const h=z/(r1*nl[1]),e=(abs(x/(r1*nl[0]))**2.8+abs(h)**2.8)**(1/2.8);let q=[1,.86,.82].map(v=>v*(.965+.02*sin(x/r1*34)));q=mul(q,[1,1.14,1.18],exp(-(((x/(r1*.4))**2+((h+1.0)/.42)**2)*1.2)));q=mul(q,[1.02,1.17,1.16],ss(.7,.82,h+.12*(x/(r1*nl[0]))**2));return mul(q,[.42,.33,.28],.75*ss(.93,1.02,e)*(h>.3?.8:.6))});nail.applyMatrix4(m);nail.translate(...c)}
 return{g,nail,pad:[pad,pr]}}
function palm(){const B=F.map(([,p,,r])=>({p,r:r[0]}));
 const crease=[[[-.27,-.62],[-.12,-.7],[.08,-.76],[.2,-.83]],[[-.2,-.44],[0,-.56],[.18,-.66],[.29,-.68]],[[.03,-.13],[.02,-.34],[.1,-.52],[.28,-.67]]];
 const VEIN=[[.03,-.1],[.05,-.3],[.155,-.46],[.165,-.72]],VE2=[[.05,-.3],[-.06,-.45],[-.01,-.75]];
 const line=(y,z,pts)=>{let m=9;for(let i=0;i<pts.length-1;i++){const a=pts[i],b=pts[i+1],X=b[0]-a[0],Y=b[1]-a[1],t=cl(((y-a[0])*X+(z-a[1])*Y)/(X*X+Y*Y));m=min(m,hypot(y-a[0]-X*t,z-a[1]-Y*t))}return m};
 const f=p=>{const[x,y,z]=p;let d=(hypot(x/.155,y/.225)-1)*.15;d=smax(d,z-.3,.04);d=smax(d,-.2-z,.1); // wrist, oval
  for(const{p:k,r}of B)d=smin(d,seg(p,[.0,k[1]*.62,-.16],[k[0]-.012,k[1],k[2]],.13,r*1.02),.1);
  d=smin(d,seg(p,[-.05,.12,-.2],mix(TP[0],TP[1],.72),.15,.118),.12); // ball of the thumb
  d=smin(d,seg(p,[-.045,-.14,-.24],[-.05,-.215,-.58],.12,.095),.1); // heel
  d=smin(d,seg(p,[-.03,.2,-.36],[-.075,.3,-.5],.085,.05),.12); // the web between thumb and finger
  for(let i=0;i<4;i++){const{p:k,r}=B[i];d=smin(d,seg(p,[k[0]-.055,k[1],k[2]+.08],[k[0]-.05,k[1],k[2]-.02],r*.86,r*.84),.07);
   if(i<3){const q=B[i+1].p;d=smin(d,seg(p,mix(k,q,.5),add(mix(k,q,.5),[-.03,0,-.075]),.07,.05),.045)} // webs
   d=smin(d,seg(p,[.085,k[1]*.5,-.24],[k[0]+.078,k[1],k[2]+.08],.012,.018),.055);d=smin(d,ell(p,[k[0]+.052,k[1],k[2]+.01],[.066,.076,.1]),.05)} // sinew and knuckle
  d=smax(d,-ell(p,[-.36,.02,-.52],[.27,.25,.34]),.09); // hollow
  if(x<0)crease.forEach((c,i)=>{d+=[.007,.007,.008][i]*exp(-((line(y,z,c)/.022)**2))});
  if(x>.05)for(const{p:k}of B)for(const o of[-.05,-.01,.035])d+=.006*exp(-(((z-k[2]-o-.01*sin((y-k[1])*40))/.011)**2))*exp(-(((y-k[1])/.055)**2));
  if(x>.05)d-=.012*exp(-((line(y,z,VEIN)/.022)**2))*ss(.05,.12,x);
  if(x<0)for(const o of[-.02,.02])d+=.005*exp(-(((z-o)/.01)**2));
  return d};
 const C=.0215,ZL=-1.06,half=(n0,n1)=>paint(nets(f,[-.36,-.45,ZL+C*n0],[.27,.55,ZL+C*n1-C*.5],C),(x,y,z,nx,ny)=>{let q=skinTone(x,y,z);const dn=ss(.05,.6,-nx),up=ss(.1,.7,nx);q=mul(q,[1,.95,.93],dn);
  crease.forEach((c,i)=>{q=mul(q,FOLD,[.5,.5,.55][i]*dn*exp(-((line(y,z,c)/.019)**2)))});q=mul(q,RED,.55*dn*max(exp(-((hypot(y+.2,z+.45)/.16)**2)),exp(-((hypot(y-.22,z+.3)/.15)**2)),...B.map(({p:k})=>exp(-((hypot(y-k[1],z-k[2]-.05)/.085)**2)))));
  for(const{p:k}of B){q=mul(q,RED,.6*up*exp(-((hypot((y-k[1])/.075,(z-k[2])/.085))**2)));for(const o of[-.05,-.01,.035])q=mul(q,FOLD,.24*up*exp(-(((y-k[1])/.055)**2))*exp(-(((z-k[2]-o-.01*sin((y-k[1])*40))/.013)**2)))}
  q=mul(q,BLUE,.55*up*max(exp(-((line(y,z,VEIN)/.02)**2)),exp(-((line(y,z,VE2)/.017)**2))));
  return mul(q,[1,.72,.68],.55*up*exp(-((line(y,z,[[-.02,-.52],[.06,-.6]])/.012)**2)))}); // an old burn from the furnace door
 return[half(24,60),half(0,26)]}
export default k=>{const m=k.model('hand_fine_right',{height:3.2,pack:'handfine'}).bone('Root',null,[0,0,0]).bone('Forearm','Root',[0,0,0]).bone('Hand','Root',[0,0,0]);
 for(let i=0;i<3;i++)m.bone('Thumb'+(i+1),i?'Thumb'+i:'Hand',TP[i]);
 const skin={color:'#f2bd98',slot:'skin',shape:'Ball',shadow:true,ao:false},nailO={color:'#f6cdb4',slot:'nail',shape:'Ball',shadow:false,ao:false,refl:.04},rows={};
 palm().forEach((g,i)=>m.piece(i?'knuckles':'palm','Hand',g,{...skin,shape:'Block'}));
 const put3=(n,P,R,backs,th)=>{for(let i=0;i<3;i++){const b=bone3(P[i],P[i+1],R[i],R[i+1],backs[i],{tip:i==2,base:i==0,thumb:th,nu:th?26:n=='Pinky'?20:24,stain:{Thumb:3,Index:8,Middle:5}[n]});m.piece(n.toLowerCase()+(i+1),n+(i+1),b.g,skin);if(b.nail)m.piece(n.toLowerCase()+'_nail',n+'3',b.nail,nailO);if(i==2)rows[n]={P,R,pad:sub(b.pad[0],P[2]),pr:b.pad[1]}}};
 for(const[n,p,L,R]of F){const P=[p];for(let i=0;i<3;i++)P.push(add(P[i],[0,0,-L[i]]));for(let i=0;i<3;i++)m.bone(n+(i+1),i?n+i:'Hand',P[i]);put3(n,P,R,[[1,0,0],[1,0,0],[1,0,0]])}
 put3('Thumb',TP,TR,TN.map(v=>v.map(q=>-q)),true);
 // ---- the sleeve: shirt linen, a turned-back velvet cuff with braid and two buttons, wool behind it
 const OV=1.18; // taller than wide, like the wrist
 const ring=(fr,fz,nu,nv)=>surf((v,t)=>{const q=v*2*PI,r=fr(t,q);return[sin(q)*r,cos(q)*r*OV,fz(t,q)]},nu,nv,true);
 const frill=q=>.021*sin(q*15+sin(q*3)*1.6)+.011*sin(q*6+1)+.006*sin(q*31+sin(q*5)); // gathered by hand: no two pleats alike
 m.piece('linen','Forearm',shade(ring((t,q)=>(t<.5?lerp(.3,.262,t*2):lerp(.243,.2,t*2-1))+frill(q)*(1-abs(t*2-1))**1.5*1.15,(t,q)=>.42-(1-abs(t*2-1))*.41+.016*sin(q*5)+.007*sin(q*15+sin(q*3)*1.6),150,14),(x,y,z)=>lerp(1,.72,ss(.12,.34,z))-.1*exp(-(((z-.115)/.01)**2))+7*frill(Math.atan2(x,y/OV))*(1-ss(.1,.4,z))),{color:'#efe3c6',slot:'linen',mat:'Fabric',shape:'Cylinder',shadow:true,ao:false});
 const notch=(q,s)=>.16*exp(-(((q-1.75)/.12)**2))*s,along=(q,e)=>lerp(.98,.2,ss(0,1,e)**.9)+notch(q,e)+.012*sin(q*2)*e;
 // velvet is soft: it sags under the arm, dents, and breaks into a few deep creases where the wrist bends. 0 at the hem, which the braid keeps round
 const crease2=(a,w)=>max(0,1-abs(a)/w)**1.6,soft=(q,e)=>{const h=1-e;return(.026*sin(q*2+h*4.2+.6)+.021*sin(q*3-h*6.5)+.011*sin(q*7+h*9+sin(q*2)))*ss(0,.3,h)-(.062*crease2(sin(h*9.5+1.1*sin(q+.7)+.5*sin(q*3)),.5)*(.62+.38*sin(q*2+1))+.036*crease2(sin(h*6.1-1.5*sin(q-1.1)+2.1),.34))*ss(.1,.34,h)};
 // the velvet's own thickness: outside from the elbow (e 0) to the hem (e 1), and the lining back along it, so that no crease of the one cuts through the other
 const velvet=(q,e)=>soft(q,e)+lerp(.405,.45,e)+.008*sin(q*3+1)+.006*sin(q*7+e*2.3);
 const cr=(t,q)=>{const e=t<.5?t*2:2-t*2;return velvet(q,e)-(t<.5?0:.022*ss(0,.12,e)*(1-ss(.94,1,e)))};
 const under=(q,z)=>{let a=0,b=1;for(let i=0;i<18;i++){const c=(a+b)/2;if(along(q,c)>z)a=c;else b=c}return velvet(q,a)}; // how wide the cuff is at this height
 m.piece('cuff','Forearm',photo(shade(ring(cr,(t,q)=>along(q,t<.5?t*2:2-t*2),88,30),(x,y,z)=>{const q=Math.atan2(x,y/OV),e=1-ss(.2,.98,z),h=max(0,min(1,(.98-z)/.78)),f=soft(q,h);return min(1.9,max(.4,1.12+11*f+.55*exp(-((h/.075)**2))+.12*sin(q*5+z*13)*sin(q*2-z*7)-.5*exp(-(((q+1.9)/.018)**2))))}),'room_velvet',1.2),{color:'#7c1526',slot:'cuff',mat:'Fabric',skin:'room_velvet',shape:'Cylinder',shadow:true,ao:false});
 const at=(q,e,o=0)=>{const r=lerp(.405,.45,e)+o+.008*sin(q*3+1)+soft(q,e);return[sin(q)*r,cos(q)*r*OV,along(q,e)]};
 const cord=(e,w,ph)=>limb(Array.from({length:97},(_,i)=>at(i/96*2*PI,e,.008)),()=>w,128,4,(t,a)=>1+.32*sin(a*2+t*420+ph));
 const btn=(q,e)=>{const p=at(q,e,.004),g=lathe([[0,.05],[.02,.049],[.028,.04],[.04,.043],[.05,.034],[.056,.018],[.052,0]].reverse(),18);g.applyQuaternion(new T.Quaternion().setFromUnitVectors(V(0,1,0),V(sin(q),cos(q)/OV,0).normalize()));g.translate(...p);return g};
 m.piece('trim','Forearm',J(cord(.93,.014,0),cord(.8,.009,2),btn(1.18,.52),btn(1.18,.2)),{color:'#d9a648',slot:'trim',mat:'Metal',shape:'Cylinder',shadow:false,ao:false});
 const pleat=(q,z)=>z*8.5+sin(q)*1.9+cos(q*2)*.8;
 // a wool sleeve pushed up behind the cuff: slim, and slimmest inside it (it used to come through the velvet, a blue hole under every open hand), creased where the arm bends, the cloth itself photographed (canvas weave, dyed)
 // wrinkles run slantwise round the arm, cross, die out and start again: none twice at the same distance (evenly spaced they made him a stack of rings), deepest above the cuff and towards the bend
 const wr=(p,w)=>max(0,1-abs(sin(p*.5))/w)**1.5,fold=(q,z)=>{const g=.3+.7*sin(z*1.35+q*1+.8)**2,h=.3+.7*sin(z*1.05-q*1+2.2)**2;
  return(.12*wr(z*3.1+q+1.2*sin(q*2+z*.9)+.7*sin(z*2.3),.62)*g+.1*wr(z*2.3-q*2+1.1*sin(q-z*1.7),.5)*h+.045*wr(z*5.2+q+1.6*sin(q+z*2.1),.4)*exp(-z/.7)+.016*sin(q*2+z*2.3)+.012*sin(q*3-z*3.7))*(1-.35*ss(2.2,4.6,z))};
 // inside the cuff the wool gives way wherever the velvet sags; it fills out again above it
 const wool=(q,z)=>{const u=max(0,z-.82),t=u/4.6,r=lerp(.31,.46,ss(.03,.6,t))+fold(q,u)*ss(.045,.13,t)+.012*ss(.03,.08,t)*sin(q*3+u*5);let lid=9;for(const d of[-.12,0,.12])for(const g of[-.05,0,.05])lid=min(lid,under(q+d,max(.62,min(.98,z+g))));return lerp(min(r,lid-.045),r,ss(1.0,1.5,z))};
 m.piece('sleeve','Forearm',photo(shade(ring((t,q)=>wool(q,.64+t*4.78),t=>.64+t*4.78,72,96),(x,y,z)=>{const q=Math.atan2(x,y),f=fold(q,z-.82);return(.5+6.5*max(-.02,min(.1,f)))*(1-.45*exp(-(((q-2.6)/.035)**2)))}),'canvas',2.4),{color:'#3d4a73',slot:'sleeve',mat:'Fabric',skin:'canvas',shape:'Cylinder',shadow:true,ao:false});
 const n=v=>+v.toFixed(5),v3=a=>`Vector3.new(${a.map(n)})`;let L='--!strict\n-- GENERATED by art/models/hands_fine.mjs. Do not edit. Joints of hand_fine_right: at = joint positions from the wrist (the fourth is the middle of the finger tip), r = radii there,\n-- axis = what a curl turns about, back = the back of each bone, pad = middle of the finger pad from the last joint, pr = its radius.\nreturn {\n';
 for(const k2 of['Thumb','Index','Middle','Ring','Pinky']){const q=rows[k2],th=k2=='Thumb';L+=`\t{ name = "${k2}", at = { ${q.P.map(v3).join(', ')} }, r = { ${q.R.join(', ')} }, axis = { ${(th?TX:[[0,1,0],[0,1,0],[0,1,0]]).map(v3).join(', ')} }, back = { ${(th?TN.map(v=>v.map(x=>-x)):[[1,0,0],[1,0,0],[1,0,0]]).map(v3).join(', ')} }, pad = ${v3(q.pad)}, pr = ${n(q.pr)} },\n`}
 fs.writeFileSync(path.resolve(import.meta.dirname,'../../src/shared/HandBones.luau'),L+'}\n');
 bake(m,{own:true,floor:false,k:.22,res:40});
 const dir=path.resolve(import.meta.dirname,'../../build/geo');fs.mkdirSync(dir,{recursive:true});fs.writeFileSync(dir+'/hand_fine_right.rgb.json',JSON.stringify(Object.fromEntries(m.pieces.map(p=>[p.id,Array.from(p.geo.attributes.color.array,v=>+v.toFixed(3))])))); // for tools/hands_film.mjs: build/geo keeps grey only
 // the other hand: the same one in a mirror (30 Dec: the walk along the workshop needs two). Its bones are HandBones with x turned round; Shared/CraftWalk mirrors the pose
 const L2=k.model('hand_fine_left',{height:3.2,pack:'handfine'});L2.bones=m.bones.map(b=>[b[0],b[1],-b[2],b[3],b[4]]);
 L2.pieces=m.pieces.map(p=>({...p,geo:k.mirror(p.geo),pos:[-p.pos[0],p.pos[1],p.pos[2]],size:[...p.size]}));
 fs.writeFileSync(dir+'/hand_fine_left.rgb.json',JSON.stringify(Object.fromEntries(L2.pieces.map(p=>[p.id,Array.from(p.geo.attributes.color.array,v=>+v.toFixed(3))]))));
 return [m,L2]};
