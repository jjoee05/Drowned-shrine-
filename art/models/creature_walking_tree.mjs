// The tree that is nearer than it was. Built to be mistaken for tree_pale (nature_trees.mjs) while it stands still. ~33 studs. Owner: creatures.
// Look: groups {seam:'on'} = the one with light in its grain (follow it); colours: bark, moss, dark, eye, glow (driven by Anim/walking_tree.luau)
import * as K from '../lib/kit.mjs';import * as B from './_creature_lib.mjs';import * as P from './creature_parts.mjs';import {photo} from './_photo.mjs';
const {T,V,lerp,cl,ss,sin,cos,PI,abs,max,min,exp,merge,mirror,put,ball,shade}=K,{sweep,solid,crack}=B,{bark,rootlet,braid,branch}=P;
export default function(k){const m=k.model('walking_tree',{height:33,pack:'creatures'}),R=K.rng(61);const BK='#cfcfc4',B2='#b9bab0',N=7;
m.bone('Root',null,[0,0,0]).bone('Base','Root',[0,3,0]);const J3=[];
const TS=sweep([[0,-.9,0],[0,1.4,0],[.15,4.2,0],[.5,9,.1],[.3,14,.15],[-.25,20,0],[.1,26,-.2],[.5,31.5,.1]],[{w:2.0},{w:2.25},{w:1.75},{w:1.6},{w:1.42},{w:1.02},{w:.58},{w:.08}].map(p=>({...p,a:p.w*.95,b:p.w*1.02})));
// buttresses run up out of every root
const flute=(g)=>K.deform(g,(x,y,z)=>{const a=Math.atan2(z,x),f=ss(9,0,y),q=1+(.17*cos(a*N+.5)+.05*sin(a*3+y*.4))*f+.05*sin(a*5+y*.5);return[x*q,y,z*q]});
// the trunk is made once and then cut across, so the joints cannot be seen; a dark ball fills each joint when it bends
const NU=26,NR=40,WH=bark(flute(TS.mesh(0,1,NU,NR)),{a:.17,f:1.9,k:.1,lo:.4});
const seg=(a,b,top)=>{const g=new T.BufferGeometry(),r0=a?a+1:0,r1=b==NR?NR+2:b+1;for(const n of['position','normal','color'])g.setAttribute(n,new T.Float32BufferAttribute(WH.attributes[n].array.slice(r0*NU*18,r1*NU*18),3));if(!top)return g;const c=TS.C.getPoint(b/NR),w=TS.ks[0](b/NR)*.9;
 // and the bark itself goes on up inside the next length like a sleeve: when the trunk bends you see more bark, not the sky
 const sl=new T.BufferGeometry(),s0=(b+1)*NU*18,s1=(b+3)*NU*18;for(const n of['position','normal','color'])sl.setAttribute(n,new T.Float32BufferAttribute(WH.attributes[n].array.slice(s0,s1),3));
 const sp=sl.attributes.position,yb=TS.C.getPoint((b+1)/NR).y,yt=TS.C.getPoint((b+3)/NR).y;for(let i=0;i<sp.count;i++){const y=sp.getY(i),q=1-.02-.08*cl((y-yb)/(yt-yb),0,1),o=TS.C.getPoint(cl((b+1+2*(y-yb)/(yt-yb))/NR,0,1));sp.setXYZ(i,o.x+(sp.getX(i)-o.x)*q,y,o.z+(sp.getZ(i)-o.z)*q)}
 return merge(g,sl,shade(solid(put(ball(w,w*.8,w,14,6),c.x,c.y,c.z)),()=>.4))};
['Trunk1','Trunk2','Trunk3'].forEach((n,i)=>{const c=TS.C.getPoint([9,18,27][i]/NR);J3.push(c.y);m.bone(n,i?'Trunk'+i:'Base',c.toArray())});
const kn=(y,a,s,big)=>{const t=TS;let lo=0,hi=1;for(let i=0;i<20;i++){const c=(lo+hi)/2;t.C.getPoint(c).y<y?lo=c:hi=c}return{t:lo,a,s,big}};
const pt=(q,l=0)=>TS.S(q.a/(2*PI),q.t,l);
// knots: a lip of bark round a dark hole. Angles: front (-Z) is u = .25 … found by trying
// each is a place where a bough once was: the bark swells up round it in rings, folds over the top like a brow, and falls away into a hollow. slant: its inner end hangs lower
const knot=(q,sy=1.2,brow=.35,slant=0)=>{const c=pt(q,-.04),d=pt(q,1).sub(pt(q,0)).normalize(),yaw=Math.atan2(d.x,d.z),y0=TS.C.getPoint(q.t).y,w0=pt(q).sub(TS.C.getPoint(q.t)).length(),id=q.a*7.3+q.s*31,
 g=K.surf((u,v)=>{const A=u*2*PI,r=v<.55?lerp(2.7,1.12,(v/.55)**.8):lerp(1.12,0,(v-.55)/.45),up=max(0,sin(A)),wob=1+.10*sin(A*3+id)+.06*sin(A*5+id*2)+.05*sin(A*9+r*3);const X=cos(A)*r*q.s*wob*1.12,Y=sin(A)*r*q.s*sy*wob*(1+.22*up*ss(1,1.8,r))+slant*X;
  const rim=exp(-(((r-1.14)/.36)**2)),h=.07-.24*ss(1.75,2.7,r)+rim*q.s*(.62+brow*2.1*up*up)+.055*sin(r*15+1.2*sin(A*2+id))*ss(1.1,1.35,r)*ss(2.6,1.7,r)*(.6+.8*up)-.03*ss(.95,.7,r);
  return TS.S(q.a/(2*PI)-X/(2*PI*w0)*-1,kn(y0+Y,0,1).t,h).toArray()},34,20);
 const n=(x,y,z)=>{const p=V(x,y,z).sub(pt(q)),o=p.dot(d),R=p.addScaledVector(d,-o),e=R.length()/q.s;return cl(lerp(.05,1,ss(.8,1.28,e))*(.72+.28*ss(-.02,.2,o))*(.86+.2*B.noise(x*7,y*4,z*7)),.03,1.1)};
 return{c,d,yaw,ring:shade(solid(g),n)}};
const front=(()=>{let b=0,bz=9;for(let i=0;i<64;i++){const p=TS.S(i/64,.35);if(p.z<bz){bz=p.z;b=i/64*2*PI}}return b})();
const eR=knot(kn(9.35,front+.5,.4),.9,.5,.28),eL=knot(kn(10.05,front-.36,.35),1.05,.5,-.3);const side=eR.c.x>eL.c.x?1:-1;const[eyR,eyL]=side>0?[eR,eL]:[eL,eR];
const other=[[7.0,2.1,.5],[12.8,3.4,.42],[15.2,.9,.38],[17,-2.2,.34],[7.4,-1.9,.46],[21.5,2.2,.26]].map(([y,a,s])=>[y,knot(kn(y,front+a,s))]);
const at=(y0,y1)=>other.filter(o=>o[0]>=y0&&o[0]<y1).map(o=>o[1]);
const rags=[];// what hangs under it when it stands up
for(let i=0;i<14;i++){const a=i/14*6.28+R()*.3,r=R.r(.3,1.7);rags.push(rootlet([[cos(a)*r,.6,sin(a)*r],[cos(a)*r*1.05,-.6,sin(a)*r*1.05],[cos(a)*r*1.1+R.r(-.3,.3),-R.r(1.4,2.4),sin(a)*r*1.1]],.17,.02,5,4))}
// where each leg leaves the trunk the wood runs down over it in a rib, so that no leg looks stuck on
const ribs=[];for(let i=1;i<=N;i++){const a=front+((i-1)/N)*2*PI+.2,d=TS.S((a/(2*PI))%1,.12).clone().sub(TS.C.getPoint(.12)).setY(0).normalize(),u=(r,y)=>[d.x*r,y,d.z*r],h=1+.22*sin(i*2.7);
 ribs.push(bark(sweep([u(1.3,7.2*h),u(1.42,5.6*h),u(1.5,4.3),u(1.62,3.2),u(1.95,2.35),u(2.45,1.75)],[{w:.06,a:.1,b:.1},{w:.3,a:.38,b:.3},{w:.52,a:.62,b:.5},{w:.74,a:.86,b:.7},{w:.76,a:.84,b:.74},{w:.4,a:.44,b:.42}],{side:[-d.z,0,d.x]}).mesh(0,1,12,12),{a:.1,f:1.7,k:.4,lo:.5}))}
m.piece('foot','Base',merge(seg(0,9,1),...ribs,...rags),{color:BK,slot:'bark',mat:'Slate',shape:'Cylinder'});
m.piece('trunk1','Trunk1',merge(seg(9,18,1),eyR.ring,eyL.ring,...at(J3[0]+.3,J3[1]-.3).map(o=>o.ring)),{color:BK,slot:'bark',mat:'Slate',shape:'Cylinder'});
m.piece('trunk2','Trunk2',merge(seg(18,27,1),...at(J3[1]-.3,J3[2]).map(o=>o.ring)),{color:BK,slot:'bark',mat:'Slate',shape:'Cylinder'});
m.piece('trunk3','Trunk3',merge(seg(27,40),...at(J3[2],40).map(o=>o.ring)),{color:BK,slot:'bark',mat:'Slate',shape:'Cylinder'});
m.bone('Heart','Trunk1',pt(kn(5.2,front,1),.1).toArray());
// mouth: a crooked split; the dark behind it lies inside the wood (bone Maw) and is pushed out through the bark when it opens
const cp=(y,da,l)=>pt(kn(y,front+da,1),l);const mo=[];for(const[da,y]of[[-.72,8.5],[-.45,8.05],[-.12,8.2],[.2,7.7],[.5,7.75],[.8,7.2]])mo.push(cp(y,da,.0));const mc=cp(7.95,0,0);
m.bone('Jaw','Trunk1',mc.toArray()).bone('Maw','Trunk1',mc.toArray());const lips=[1,-1].map(s=>rootlet(mo.map((p,i)=>V(p.x,p.y+s*.07*sin(i/5*PI),p.z-.03)),.15,.07,14,7,.12));
// the inside: a sheet that follows the trunk, black in the middle, torn at the edge, with the wood splintered into teeth
{const da=u=>lerp(-.74,.8,u),yc=u=>{const Q=[8.5,8.05,8.15,7.72,7.72,7.2],t=u*5,i=min(4,Math.floor(t));return lerp(Q[i],Q[i+1],ss(0,1,t-i))},hh=u=>.50*max(0,sin(PI*u))**.55*(.78+.45*B.noise(u*9,3,1)),fl=u=>.035-.42*cos(da(u));
 const mp=(u,w,o=0)=>cp(yc(u)+w*hh(u)-.12*(1-w*w),da(u),fl(u)+o);
 m.piece('mouth','Maw',shade(B.both(K.surf((u,v)=>{const w=lerp(-1,1,v),j=.86+.2*B.noise(u*26,w>0?7:2,4);return mp(u,w*(abs(w)>.99?j:1),-.05*w*w).toArray()},40,8)),(x,y,z)=>{const u=cl((Math.atan2(x-mc.x,-(z))/1.0+.75)/1.5,0,1);return .16+.5*ss(.25,.5,abs(y-yc(u)))}),{color:'#160d09',slot:'dark',shadow:false});
 const tt=[];for(let i=0;i<19;i++){const u=lerp(.1,.92,(i+R.r(-.3,.3))/18),w=i%2?1:-1,b=mp(u,w*1.05,.0),e=mp(cl(u+R.r(-.03,.03),0,1),w*R.r(.1,.55),.03),c=b.clone().lerp(e,.5);tt.push(K.limb([b,c,e],t=>R.r(.05,.085)*(1-t*.93),4,4))}
 m.piece('teeth','Maw',shade(solid(merge(...tt)),()=>.8),{color:'#b79c78',slot:'splinter',mat:'Wood',shadow:false,shape:'Block'})}
m.piece('lip_top','Trunk1',lips[0],{color:B2,slot:'bark',mat:'Slate',shadow:false,shape:'Block'});m.piece('lip_low','Jaw',lips[1],{color:B2,slot:'bark',mat:'Slate',shadow:false,shape:'Block'});
// eyes: wet amber, shut behind lids of bark
for(const[e,n]of[[eyR,'R'],[eyL,'L']]){const l=n.toLowerCase(),c=e.c.clone().addScaledVector(e.d,-.02);m.bone('Eye'+n,'Trunk1',c.toArray()).bone('Lid'+n,'Trunk1',c.toArray());const f=(g,o)=>put(g,c.x+e.d.x*o,c.y,c.z+e.d.z*o,0,e.yaw,0);
 m.piece('eye_'+l,'Eye'+n,solid(f(ball(.27,.29,.15,12,8),.04)),{color:'#d8b766',slot:'eye',refl:.12,shadow:false});m.piece('pupil_'+l,'Eye'+n,solid(f(ball(.06,.19,.05,7,6),.17)),{color:'#17110c',slot:'pupil',shadow:false});
 for(const[q,s]of[['up',1],['low',-1]]){m.bone('Lid'+q+n,'Lid'+n,c.toArray());const g=B.both(K.surf((u,v)=>{const a=lerp(-1.5,1.5,u),b=v*1.5;return[.37*sin(a)*cos(b*.6),s*.4*sin(b)*(.35+.65*cos(a*.8))*1,.08+.13*cos(b)*cos(a*.8)+.018*sin(b*9+a)]},14,9));m.piece('lid_'+q+'_'+l,'Lid'+q+n,shade(f(g,.05),(x,y,z)=>.34+.3*B.noise(x*6,y*14,z*6)),{color:'#a5a198',slot:'lid',mat:'Slate',shadow:false})}}
// ---- boughs. Two of them are arms, though not until later
const strands=[];const hang=(p,l)=>strands.push({pts:[p,[p[0]+.1,p[1]-l*.5,p[2]+.08],[p[0]-.05,p[1]-l,p[2]]],r:R.r(.07,.13),c:R.r(.65,1)});
for(const[n,s]of[['R',1],['L',-1]]){const l=n.toLowerCase(),sh=[.4+s*.9,14.6-(s<0?1.4:0),-.2],el=[s*4.9,17.6-(s<0?1.6:0),-1.2],wr=[s*7.4,22-(s<0?1.8:0),-1.7];m.bone('Arm'+n,'Trunk2',sh).bone('Fore'+n,'Arm'+n,el).bone('Hand'+n,'Fore'+n,wr);
 const o=[rootlet([[.3,sh[1]-.7,0],sh,[s*3,lerp(sh[1],el[1],.42),-.7],el,[s*5.1,el[1]+.4,-1.25]],.62,.34,10,8,.1)],o2=[rootlet([[s*4.7,el[1]-.3,-1.15],el,[s*6.3,lerp(el[1],wr[1],.45),-1.6],wr],.36,.22,8,7,.1)],tips=[];
 branch(R,[s*2.8,lerp(sh[1],el[1],.4),-.7],[s*.4,1,.8],2.4,.17,1,o,tips,{up:.4,rs:5});branch(R,[s*5.9,lerp(el[1],wr[1],.35),-1.5],[s*.9,.5,.7],2.0,.14,1,o2,tips,{up:.4,rs:5});
 const f=[];for(const[dx,dy,dz,L]of[[.5,1,-.5,3.3],[.05,1.1,-.1,3.7],[.75,.7,.35,2.9],[-.35,.9,.5,2.8],[-.1,.7,-.9,2.4]]){const d=V(s*dx,dy,dz).normalize(),w=V(...wr),b=V(R.r(-.4,.4),R.r(-.1,.3),R.r(-.4,.4)),e=w.clone().addScaledVector(d,L);f.push(rootlet([w.clone().addScaledVector(d,-.25),w.clone().addScaledVector(d,L*.45).add(b),w.clone().addScaledVector(d,L*.75).addScaledVector(b,.3),e],.17,.02,8,5,.2));f.push(rootlet([w.clone().addScaledVector(d,L*.42).add(b),w.clone().addScaledVector(d,L*.65).add(b).add(V(R.r(-.6,.6),.3,R.r(-.6,.6)))],.07,.012,3,4))}
 m.piece('arm_'+l,'Arm'+n,merge(...o),{color:B2,slot:'bark',mat:'Slate',shape:'Block'});m.piece('fore_'+l,'Fore'+n,merge(...o2),{color:B2,slot:'bark',mat:'Slate',shape:'Block'});m.piece('hand_'+l,'Hand'+n,merge(...f),{color:B2,slot:'bark',mat:'Slate',shape:'Block'});
 const h=[];const hh=strands.length;for(let i=0;i<7;i++){const t=R();hang([lerp(sh[0],el[0],t),lerp(sh[1],el[1],t)-.35,lerp(sh[2],el[2],t)],R.r(1,2.8))}m.bone('Moss'+n,'Arm'+n,[(sh[0]+el[0])/2,(sh[1]+el[1])/2,-.7]);m.piece('moss_'+l,'Moss'+n,K.strands(strands.splice(hh),4,3),{color:'#9aa58a',slot:'moss',mat:'Grass',shadow:false,shape:'Block'})}
const boughs=[[21,[1,.8,.5],3.6,.32],[23.4,[-.9,.9,-.3],3.2,.27],[25.6,[.5,.9,-.8],2.6,.2],[18.6,[.2,.7,1],3.4,.3],[27.6,[-.5,1,.5],2,.14]];
boughs.forEach(([y,d,L,r],i)=>{const c=TS.C.getPoint(kn(y,0,1).t),o=[],tips=[],b='Bough'+(i+1);m.bone(b,y<J3[2]?'Trunk2':'Trunk3',c.toArray());branch(R,c,d,L,r,2,o,tips,{up:.35,rs:6,spread:.6});m.piece('bough'+(i+1),b,merge(...o),{color:B2,slot:'bark',mat:'Slate',shape:'Block'})});
// ---- roots that turn out to be legs
for(let i=1;i<=N;i++){const a=front+((i-1)/N)*2*PI*1+.2,c=cos(a),s=sin(a)*0,dir=TS.S((a/(2*PI))%1,.12).clone().sub(TS.C.getPoint(.12)).setY(0).normalize(),u=(r,y,w=0)=>[dir.x*r-dir.z*w,y,dir.z*r+dir.x*w],L=R.r(.9,1.15),bw=R.r(-.35,.35);
 const A=u(1.35,2.4),E=u(3.1,1.55,bw*.4),C=u(5.3*L,.35,bw);m.bone('RootA'+i,'Base',A).bone('RootB'+i,'RootA'+i,E).bone('RootC'+i,'RootB'+i,C);
 m.piece('roota'+i,'RootA'+i,bark(sweep([u(.7,3.6),u(1.5,2.6),u(2.5,1.75,bw*.2),E,u(3.5,1.3,bw*.5)],[{w:.5,a:.6,b:.5},{w:.78,a:.95,b:.8},{w:.62,a:.7,b:.62},{w:.5,a:.55,b:.5},{w:.3,a:.3,b:.3}],{side:[-dir.z,0,dir.x]}).mesh(0,1,9,6),{a:.08,f:1.6,k:.6,lo:.5}),{color:BK,slot:'bark',mat:'Slate',shape:'Block'});
 m.piece('rootb'+i,'RootB'+i,merge(rootlet([u(2.8,1.7,bw*.35),E,u(4.3*L,.8,bw*.8),C,u(5.6*L,.25,bw)],.52,.3,8,7,.1),rootlet([u(3.9,.95,bw*.7),u(4.6,.6,bw+.8),u(5.4,.0,bw+1.3)],.2,.03,5,4)),{color:BK,slot:'bark',mat:'Slate',shape:'Block'});
 m.piece('rootc'+i,'RootC'+i,merge(rootlet([u(5.15*L,.4,bw),u(5.9*L,.18,bw+.1),u(6.7*L,-.05,bw+.35),u(7.6*L,-.5,bw+.2)],.31,.03,6,6,.12),rootlet([u(5.5*L,.25,bw),u(6.3*L,.05,bw-.6),u(7*L,-.4,bw-1)],.17,.02,4,4)),{color:BK,slot:'bark',mat:'Slate',shape:'Block',shadow:false})}
// ---- the seam
const sm=(id,b,y0,y1,w,n)=>{const g=[],line=(a0,a1,Y0,Y1,ww,nn)=>{const p=[];for(let i=0;i<=nn;i++){const t=i/nn,q=kn(lerp(Y0,Y1,t),front+lerp(a0,a1,t)+R.r(-.13,.13),1);p.push([q.a/(2*PI),q.t])}for(const e of[1,-1])g.push(crack(TS.S,p,ww*(e>0?1:.55),e>0?.2:.24))};line(sm.a,sm.a+(y1-y0)*.13,y0,y1,w,n);for(let i=0;i<3;i++){const t=R.r(.15,.8),y=lerp(y0,y1,t),a=sm.a+(y1-y0)*.13*t;line(a,a+R.pick([-1,1])*R.r(.5,.9),y,y+R.r(.8,1.8),w*.45,4)}sm.a+=(y1-y0)*.13;m.piece(id,b,merge(...g),{color:'#ffce7a',slot:'glow',mat:'Neon',group:'seam:on',shadow:false,ao:false,shape:'Block'})};
sm.a=-1.25;sm('seam0','Base',.6,J3[0],.13,8);sm('seam1','Trunk1',J3[0],J3[1],.12,12);sm('seam2','Trunk2',J3[1],J3[2],.09,11);sm('seam3','Trunk3',J3[2],25.5,.06,9);photo(m,{skin:'birch',slots:['bark','lid'],tile:7,trunk:['foot','trunk1','trunk2','trunk3']});photo(m,{skin:'moss',slots:['moss'],tile:3});return m}
