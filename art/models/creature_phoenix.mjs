// The phoenix, twice: Look.groups {form:'dying'} a grey, half-bald, coughing thing the size of a goose; {form:'reborn'} the same bird, 12 studs across, alight at every edge. Owner: creatures.
// Wings are modelled spread along ±X; Anim/phoenix.luau folds them. Colours: down, down2, wing, prim, flame + ember (driven), ash, ash2, beak, leg, eye. Second model: phoenix_ember (what you carry).
import * as K from '../lib/kit.mjs';import * as B from './_creature_lib.mjs';import * as P from './creature_parts.mjs';
const {T,V,lerp,cl,ss,sin,cos,PI,abs,max,min,exp,merge,mirror,put,ball,shade}=K,{sweep,solid,shingle,horn,both,crack}=B,{feather}=P;
export default function(k){const m=k.model('phoenix',{height:4.6,pack:'creatures'}),R=K.rng(202);
m.bone('Root',null,[0,0,0]).bone('Body','Root',[0,1.75,.1]).bone('Neck1','Body',[0,2.15,-.42]).bone('Neck2','Neck1',[0,2.7,-.72]).bone('Head','Neck2',[0,3.25,-.78]).bone('Jaw','Head',[0,3.26,-.98]).bone('Crest','Head',[0,3.5,-.68]);
const F={dying:'form:dying',reborn:'form:reborn'};
const BS=sweep([[0,2.1,-.78],[0,1.95,-.6],[0,1.75,-.15],[0,1.62,.4],[0,1.6,.85],[0,1.62,1.15]],[{w:.12,a:.16,b:.2},{w:.36,a:.36,b:.42},{w:.52,a:.46,b:.56},{w:.44,a:.38,b:.42},{w:.24,a:.22,b:.2},{w:.08,a:.08,b:.08}]);
const NS=sweep([[0,1.95,-.35],[0,2.35,-.62],[0,2.75,-.78],[0,3.15,-.78],[0,3.35,-.72]],[{w:.34,b:.34,a:.32},{w:.23,b:.25,a:.23},{w:.17,b:.18,a:.17},{w:.18,b:.18,a:.18},{w:.12,b:.12,a:.12}]);
const nk=(a,b,l=0)=>NS.mesh(a,b,12,5,{lift:l});
// ===== bare bird, shared by both
m.piece('skin','Body',shade(BS.mesh(0,1,14,9,{lift:-.05}),(x,y,z)=>.7+.3*B.noise(x*7,y*7,z*7)),{color:'#6e3a2e',slot:'skin',shadow:false});
m.piece('skin1','Neck1',shade(nk(0,.52),(x,y,z)=>.75+.2*sin(y*40)),{color:'#7a5148',slot:'skin',shadow:false});m.piece('skin2','Neck2',shade(nk(.44,1),(x,y,z)=>.75+.2*sin(y*40)),{color:'#7a5148',slot:'skin',shadow:false});
const h=(x,y,z)=>[x,3.38+y,-.92+z];const HS=sweep([h(0,-.05,-.36),h(0,0,-.22),h(0,.03,0),h(0,0,.2),h(0,-.05,.34)],[{w:.09,a:.08,b:.08},{w:.15,a:.15,b:.12},{w:.215,a:.22,b:.19},{w:.19,a:.19,b:.17},{w:.07,a:.07,b:.07}]);
m.piece('head','Head',HS.mesh(0,1,14,9),{color:'#7a5148',slot:'skin',shadow:false});
m.piece('beak','Head',merge(solid(K.limb([h(0,.0,-.24),h(0,.03,-.42),h(0,-.03,-.6),h(0,-.17,-.7)],t=>.115*(1-t**1.4*.95),7,8)),...[1,-1].map(s=>shade(solid(put(ball(.012,.012,.03,5,4),...h(s*.075,.04,-.38))),()=>.3))),{color:'#d9a53c',slot:'beak',refl:.08,shadow:false});
m.piece('beak2','Jaw',solid(K.limb([h(0,-.07,-.2),h(0,-.08,-.4),h(0,-.1,-.54)],t=>.075*(1-t**1.6*.9),5,7)),{color:'#b9822c',slot:'beak',tint:.85,shadow:false});
for(const[n,s]of[['R',1],['L',-1]]){const l=n.toLowerCase(),e=h(s*.175,.06,-.1);m.bone('Eye'+n,'Head',e).bone('Lid'+n,'Head',e);const f=(g,o=0)=>put(g,e[0]+s*o,e[1],e[2]-o*.35,0,-s*1.2,0);
 m.piece('eye_'+l,'Eye'+n,solid(f(ball(.072,.072,.05,10,7),.008)),{color:'#ffb52e',slot:'eye',refl:.15,shadow:false});m.piece('pupil_'+l,'Eye'+n,merge(solid(f(ball(.036,.036,.022,8,5),.05))),{color:'#140a08',slot:'pupil',refl:.25,shadow:false});
 m.piece('lid_'+l,'Lid'+n,both(f(K.surf((u,v)=>{const a=lerp(-1.5,1.5,u),b=lerp(-.4,1.2,v);return[.088*sin(a),.086*cos(b)*(.4+.6*cos(a)),-.082*sin(b)*(.2+.8*cos(a))-.004]},6,4),.008)),{color:'#5d3d37',slot:'lid',shadow:false,shape:'Block'});
 const hp=[s*.28,1.5,.12],kn=[s*.32,1.05,-.08],an=[s*.31,.62,.3],ft=[s*.3,.12,.08];m.bone('Thigh'+n,'Body',hp).bone('Shin'+n,'Thigh'+n,kn).bone('Tars'+n,'Shin'+n,an).bone('Foot'+n,'Tars'+n,ft);
 m.piece('shin_'+l,'Shin'+n,solid(K.limb([[kn[0],1.12,-.1],kn,an,[an[0],.58,.32]],t=>.085*(1-.35*t),5,7)),{color:'#b9822c',slot:'leg',shadow:false});m.piece('tars_'+l,'Tars'+n,solid(K.limb([[an[0],.66,.32],an,ft,[ft[0],.08,.06]],t=>.055*(1+.25*sin(t*PI*3)*.4),6,6)),{color:'#d9a53c',slot:'leg',shadow:false});
 const toe=[],cl2=[];for(const[a,L]of[[-.5,.3],[0,.36],[.5,.3],[PI,.24]]){const d=[sin(a),-cos(a)];toe.push(solid(K.limb([[ft[0],.12,.08],[ft[0]+d[0]*L*.5,.1,.08+d[1]*L*.5],[ft[0]+d[0]*L,.05,.08+d[1]*L]],t=>.042*(1-.3*t),4,5)));cl2.push(horn([[ft[0]+d[0]*L*.95,.06,.08+d[1]*L*.95],[ft[0]+d[0]*(L+.08),.07,.08+d[1]*(L+.08)],[ft[0]+d[0]*(L+.15),0,.08+d[1]*(L+.15)]],.034,{seg:3,rs:5}))}
 m.piece('foot_'+l,'Foot'+n,merge(...toe),{color:'#d9a53c',slot:'leg',shadow:false,shape:'Block'});m.piece('claw_'+l,'Foot'+n,merge(...cl2),{color:'#2b211d',slot:'claw',shadow:false,shape:'Block'})}
// ===== plumage, once in ash and once in fire
const up=V(0,1,0);
for(const form of['dying','reborn']){const D=form=='dying',G=F[form],q=(id)=>id+(D?'_d':'_r'),g={group:G,shadow:false,ao:false};const C=D?{a:'#7d746e',b:'#5a5350',c:'#6b625d',d:'#8d837b',t:'#ff6a2a'}:{a:'#b3241c',b:'#e58a2a',c:'#c93a1c',d:'#e2601f',t:'#ffc04a'};
 const patch=D?(u,t)=>B.noise(u*7+2,t*6,3)>.5?1:0:null;const o={lift:D?.05:.07,len:2.1,round:true,R,wd:.62,jit:.2,shade:D?.4:.55};
 m.piece(q('down'),'Body',merge(shingle(BS.S,.05,.95,D?8:10,D?11:13,{...o,u0:-.06,u1:.56,mask:patch})),{color:C.a,slot:D?'ash':'down',mat:'SmoothPlastic',...g,shadow:true});
 m.piece(q('breast'),'Body',shingle(BS.S,.03,.85,D?7:9,D?8:10,{...o,u0:.52,u1:.98,mask:D?(u,t)=>B.noise(u*9,t*7,8)>.42?1:0:null}),{color:C.b,slot:D?'ash2':'down2',mat:'SmoothPlastic',...g});
 // neck feathers run from the head down: shingle wants t rising towards the tips, so the surface is read backwards
 const NB=(u,t,l,s)=>NS.S(u,1-t,l,s);const nm=D?(u,t)=>B.noise(u*8,t*9,4)>.56?1:0:null;
 m.piece(q('neck2'),'Neck2',shingle(NB,.06,.54,D?6:7,10,{...o,lift:.045,mask:nm}),{color:C.a,slot:D?'ash':'down',...g});m.piece(q('neck1'),'Neck1',shingle(NB,.5,1.0,D?5:6,11,{...o,lift:.06,mask:nm}),{color:D?C.c:C.b,slot:D?'ash2':'down2',...g});
 m.piece(q('cap'),'Head',shingle(HS.S,.25,.97,D?5:6,D?9:12,{...o,lift:.03,len:1.9,u0:-.12,u1:.62,mask:D?(u,t)=>t>.45&&B.noise(u*9,t*9,1)>.5?1:0:null}),{color:C.a,slot:D?'ash':'down',...g});
 // crest: flames, or three sad quills
 const cr=[],ct=[];const nc=D?3:9;for(let i=0;i<nc;i++){const x=(i/(nc-1)-.5)*2,L=D?R.r(.25,.5):lerp(1.15,.6,abs(x))*R.r(.9,1.1),f={p:[x*.07,3.5-.03*abs(x),-.78+.1*abs(x)],d:D?[x*.6,.35,.9]:[x*.4,.62,1],n:[0,.6,-1],l:L,w:D?.05:.13,bend:D?.5:-.22,c:R.r(.85,1),seg:3};cr.push(feather({...f,b:.7}));ct.push(feather({...f,a:.62,seg:2}))}
 m.piece(q('crest'),'Crest',merge(...cr),{color:C.d,slot:D?'ash':'wing',...g,shape:'Block'});m.piece(q('crestf'),'Crest',merge(...ct),{color:C.t,slot:D?'ember':'flame',mat:'Neon',...g,shape:'Block'});
 // wings
 for(const[n,s]of[['R',1],['L',-1]]){const X=G2=>s>0?G2:mirror(G2),l=n.toLowerCase(),sh=[.4,2.02,-.3],el=[1.35,2.12,.02],wr=[2.5,2.2,-.28],b=v=>[v[0]*s,v[1],v[2]];if(D)m.bone('Arm'+n,'Body',b(sh)).bone('Fore'+n,'Arm'+n,b(el)).bone('Hand'+n,'Fore'+n,b(wr)).bone('Prim'+n,'Hand'+n,b(wr));
  const rag=D?.75:0,skip=()=>D&&R()<.34,A1=[],F1=[],F2=[],H1=[],H2=[],P1=[],P2=[],A2=[];
  A1.push(solid(K.limb([sh,[.9,2.1,-.1],el],t=>.12-.03*t,4,6)));
  for(let r=0;r<3;r++)for(let i=0;i<6;i++){if(skip())continue;const t=(i+.5*(r%2)+.3)/6;A1.push(feather({p:[lerp(sh[0],el[0],t),lerp(2.1,2.17,t)+.05-r*.03,lerp(-.42,-.1,t)+r*.17],d:[.1,-.1,1],n:up,l:.5+.12*r,w:.24,c:R.r(.8,1),rag,seg:3,two:r==2}))}
  for(let i=0;i<4;i++){if(skip())continue;A2.push(feather({p:[lerp(.45,1.3,i/3),2.06,.05],d:[.05,-.08,1],n:up,l:D?1.0:1.45,w:.36,c:R.r(.75,.95),rag,b:.8}));}
  F1.push(solid(K.limb([el,[1.95,2.2,-.16],wr],t=>.095-.02*t,4,6)));
  for(let r=0;r<3;r++)for(let i=0;i<8;i++){if(skip())continue;const t=(i+.5*(r%2)+.2)/8;F1.push(feather({p:[lerp(el[0],wr[0],t),2.2+.03*t+.05-r*.03,lerp(-.08,-.38,t)+r*.17],d:[.12+.15*t,-.1,1],n:up,l:.46+.14*r,w:.22,c:R.r(.8,1),rag,seg:3,two:r==2}))}
  for(let i=0;i<8;i++){if(skip())continue;const t=(i+.4)/8,f={p:[lerp(el[0],wr[0],t),2.12+.05*t-.004*i,lerp(.05,-.22,t)],d:[.06+.26*t,-.06,1],n:up,l:(D?1.2:1.75)+.25*t,w:.33,c:R.r(.75,1),rag,bend:.1};F2.push(feather({...f,b:D?1:.78}));if(!D)P2.push(feather({...f,a:.74,seg:2}))}
  H1.push(solid(K.limb([wr,[2.8,2.2,-.36],[3.1,2.19,-.32]],t=>.07*(1-.6*t),3,5)));for(let i=0;i<7;i++){if(skip())continue;const t=i/6;H1.push(feather({p:[lerp(2.45,3.05,t),2.26,-.36+.04*t],d:[.3+.9*t,-.06,1-.35*t],n:up,l:.6+.1*t,w:.2,c:R.r(.8,1),rag,seg:3}))}
  const Pt=[];for(let i=0;i<9;i++){if(skip())continue;const t=i/8,f={p:[lerp(2.5,3.1,t),2.17-.006*i,lerp(-.24,-.3,t)],d:[lerp(.38,2.3,t**1.15),-.02,1],n:up,l:(D?1.5:2.35)*(1-.18*abs(t-.6)),w:.3-.05*t,c:R.r(.75,1),rag,bend:.07-.1*t,seg:5};P1.push(feather({...f,b:D?1:.74}));if(!D)Pt.push(feather({...f,a:.7,seg:3}))}
  const w=(id,bn,list,c,slot,ex={})=>list.length&&m.piece(q(id+l),bn+n,X(merge(...list)),{color:c,slot,...g,shape:'Block',...ex});
  w('arm_','Arm',A1,C.a,D?'ash':'down',{shadow:true});w('arms_','Arm',A2,C.c,D?'ash2':'wing');w('fore_','Fore',F1,C.c,D?'ash':'wing',{shadow:true});w('sec_','Fore',F2,C.d,D?'ash2':'prim');w('secf_','Fore',P2,C.t,'flame',{mat:'Neon'});w('hand_','Hand',H1,C.c,D?'ash':'wing');w('prim_','Prim',P1,C.d,D?'ash2':'prim',{shadow:true});w('primf_','Prim',Pt,C.t,'flame',{mat:'Neon'});
  const th=shingle(sweep([[s*.26,1.72,.12],[s*.3,1.4,.06],[s*.32,1.08,-.06],[s*.32,.92,-.06]],[{w:.2,a:.24,b:.24},{w:.2,a:.25,b:.24},{w:.13,a:.15,b:.14},{w:.05,a:.06,b:.05}]).S,.05,.95,6,9,{...o,lift:.05,mask:D?(u,t)=>B.noise(u*7,t*6,s+2)>.42?1:0:null});m.piece(q('thigh_'+l),'Thigh'+n,merge(shade(solid(K.limb([[s*.27,1.6,.12],[s*.3,1.3,.03],[s*.32,1.02,-.08]],t=>.16*(1-.45*t),4,7)),()=>.6),th),{color:C.a,slot:D?'ash':'down',...g})}
 // tail: a short fan and three great plumes with an eye of fire
 if(D)m.bone('Tail','Body',[0,1.62,1.0]);const tf=[],tt=[];for(let i=0;i<7;i++){if(D&&i%3==1)continue;const x=(i/6-.5)*2,f={p:[x*.12,1.64-.02*abs(x),1.0],d:[x*.55,-.08,1],n:up,l:D?R.r(.7,1.2):1.7-.3*abs(x),w:.28,c:R.r(.75,1),rag:D?.8:0,bend:.12};tf.push(feather({...f,b:D?1:.76}));if(!D)tt.push(feather({...f,a:.72,seg:2}))}
 m.piece(q('tail'),'Tail',merge(...tf),{color:C.d,slot:D?'ash2':'prim',...g,shape:'Block'});if(tt.length)m.piece(q('tailf'),'Tail',merge(...tt),{color:C.t,slot:'flame',mat:'Neon',...g,shape:'Block'});
 [['C',0,3.6],['R',1,3.0],['L',-1,3.0]].forEach(([n,s,L])=>{const at=t=>[s*(.1+.42*t+.2*t*t),1.68-.25*t*t,1.0+L*t],mid=at(.45);if(D){m.bone('Plume'+n,'Tail',at(0)).bone('Tip'+n,'Plume'+n,mid);if(s==0){m.piece('plume_d','PlumeC',feather({p:at(0),d:[.05,-.1,1],n:up,l:2.0,w:.2,rag:.85,bend:.2,seg:6}),{color:C.b,slot:'ash2',...g,shape:'Block'})}return}
  const barb=(a,b2,n2,side)=>{const list=[];for(let i=0;i<n2;i++){const t=lerp(a,b2,i/(n2-1)),p=V(...at(t)),d=V(...at(min(1,t+.03))).sub(V(...at(t-.03))).normalize(),S=d.clone().cross(up).normalize();for(const e of[1,-1]){const ln=lerp(.42,.2,t)*R.r(.85,1.15);list.push({pts:[p,p.clone().addScaledVector(S,e*ln*.55).addScaledVector(d,ln*.5).add(V(0,.04,0)),p.clone().addScaledVector(S,e*ln*.8).addScaledVector(d,ln*1.15).add(V(0,-.05,0))],r:.03,c:R.r(.8,1)})}}return K.strands(list,2,3)};
  const sh=(a,b2)=>solid(K.limb([at(a),at((a+b2)/2),at(b2)],t=>.035*(1-.4*lerp(a,b2,t)),4,4));
  m.piece('plume_'+n,'Plume'+n,merge(sh(0,.47),barb(.06,.46,13)),{color:C.d,slot:'prim',...g,shape:'Block'});m.piece('tip_'+n,'Tip'+n,merge(sh(.44,.96),barb(.46,.86,12)),{color:C.b,slot:'down2',...g,shape:'Block'});
  const e=V(...at(.93)),fl=[];for(let i=0;i<9;i++){const a=(i/8-.5)*3.6;fl.push({pts:[e,e.clone().add(V(sin(a)*.3,.05,cos(a)*.3)),e.clone().add(V(sin(a)*.42,.02,cos(a)*.55+.2))],r:.07})}m.piece('eye_'+n,'Tip'+n,merge(K.strands(fl,3,3),solid(put(ball(.11,.06,.16,8,5),...e.toArray()))),{color:C.t,slot:'flame',mat:'Neon',...g,shape:'Block'})})
 if(D){const cks=[[[.1,.3],[.13,.42],[.08,.52],[.14,.66]],[[.4,.25],[.36,.38],[.42,.5]],[[.8,.18],[.74,.3],[.79,.44],[.7,.55]],[[.62,.2],[.66,.34],[.6,.46]],[[.93,.2],[.9,.34],[.95,.5]]];m.piece('embers','Body',merge(...cks.map(c=>crack(BS.S,c,.028,-.02))),{color:'#ff6a2a',slot:'ember',mat:'Neon',group:G,shadow:false,ao:false})}}
// ===== phoenix_ember: what is left of it, small enough to carry
const e=k.model('phoenix_ember',{height:1.05,pack:'creatures'}).bone('Root',null,[0,0,0]).bone('Core','Root',[0,.42,0]);
const shell=(u,v,l=0)=>{const a=u*2*PI,b=(v-.5)*PI,r=.36*(1+.12*(B.fbm(cos(a)*2+3,sin(a)*2+3,v*3)-.5))+l;return V(cos(a)*cos(b)*r,.42+sin(b)*r*1.12*(v>.5?1.06:.9),sin(a)*cos(b)*r)};
e.piece('coal','Core',shade(K.flat(solid(K.surf((u,v)=>shell(u,v).toArray(),16,11,true))),(x,y,z)=>.45+.55*B.noise(x*9,y*9,z*9)),{color:'#3b302c',slot:'coal',mat:'Slate'});
const cks=[];for(let i=0;i<9;i++){let u=i/9+R.r(0,.05),v=R.r(.2,.35);const p=[[u,v]];for(let j=0;j<5;j++){u+=R.r(-.055,.055);v+=R.r(.06,.12);p.push([u,min(.93,v)])}cks.push(crack((a,b,l)=>shell(a,b,l),p,.018,.006));if(i%2)cks.push(crack((a,b,l)=>shell(a,b,l),[p[2],[p[2][0]+.06,p[2][1]+.05],[p[2][0]+.1,p[2][1]+.03]],.011,.006))}
e.piece('cracks','Core',merge(...cks),{color:'#ff7a2c',slot:'ember',mat:'Neon',shadow:false,ao:false});e.piece('heart','Core',solid(put(ball(.17,.07,.17,10,5),0,.79,0)),{color:'#ffd27a',slot:'heart',mat:'Neon',shadow:false,ao:false});
const nest=[];for(let i=0;i<11;i++){const a=i/11*6.28,r=R.r(.2,.3);nest.push(feather({p:[cos(a)*.12,.1,sin(a)*.12],d:[cos(a+.5),R.r(.25,.6),sin(a+.5)],n:[-cos(a),1,-sin(a)],l:R.r(.4,.6),w:.17,bend:-.35,rag:.6,c:R.r(.65,1),seg:3}))}e.piece('ashfeathers','Root',merge(...nest),{color:'#8d837b',slot:'ash',shadow:false,shape:'Block',ao:false});e.piece('goldfeather','Core',feather({p:[.2,.55,.12],d:[.5,.9,.3],n:[-.6,.5,-.4],l:.62,w:.16,bend:-.2,seg:5}),{color:'#e0762a',slot:'prim',shadow:false,shape:'Block',ao:false});
const tongue=(x,z,H,r,s)=>solid(K.limb([[x,.72,z],[x+s*.05,.72+H*.35,z+.02],[x-s*.05,.72+H*.7,z-.02],[x+s*.02,.72+H,z]],t=>r*(t<.25?.6+t*1.6:1)*(1-ss(.25,1,t)*.97),7,6));
[[0,0,.62,.1,1],[.1,.05,.42,.07,-1],[-.1,.03,.46,.075,1],[.0,-.11,.36,.06,-1]].forEach(([x,z,H,r,s],i)=>{e.bone('Flame'+(i+1),'Core',[x,.74,z]);e.piece('flame'+(i+1),'Flame'+(i+1),tongue(x,z,H,r,s),{color:i?'#ff8a2e':'#ffc25a',slot:i?'flame':'flame2',mat:'Neon',trans:i?.25:.1,shadow:false,ao:false,shape:'Ball'})});
return[m,e]}
