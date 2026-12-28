// Bark-wight: what was asleep inside the oak. Stooping, all roots and elbows, a lit hollow for a chest, a snapped twig for a nose with one leaf on it. Owner: creatures.
// Colours: bark, bark2 (hands, face), root (dark inside), moss, leaf, glow (eyes, heart: driven by Anim/bark_wight.luau), tooth
import * as K from '../lib/kit.mjs';import * as B from './_creature_lib.mjs';import * as P from './creature_parts.mjs';
const {T,V,lerp,cl,ss,sin,cos,PI,abs,max,min,merge,mirror,put,ball,shade}=K,{sweep,solid}=B,{bark,rootlet,braid,leaves,branch}=P;
export default function(k){const m=k.model('bark_wight',{height:6.8,pack:'creatures'}),R=K.rng(23);const BK='#7a6042',B2='#937650',DK='#3a2c1f';
m.bone('Root',null,[0,0,0]).bone('Hips','Root',[0,2.6,.15]).bone('Spine','Hips',[0,3.2,.2]).bone('Chest','Spine',[0,4,.2]).bone('Neck','Chest',[0,4.95,-.2]).bone('Head','Neck',[0,5.15,-.5]).bone('Jaw','Head',[0,4.95,-.62]).bone('Heart','Chest',[0,4.25,-.1]).bone('Moss','Chest',[0,5.1,.35]);
// ribcage: roots bowed round a hollow, open at the front
const TS=sweep([[0,5.25,.05],[0,4.85,.12],[0,4.2,.18],[0,3.5,.2],[0,2.9,.15]],[{w:.35,a:.3,b:.25},{w:.92,a:.6,b:.5},{w:.86,a:.62,b:.56},{w:.46,a:.4,b:.36},{w:.5,a:.42,b:.4}]);
const BS=sweep([[0,5.3,.2],[0,4.85,.42],[0,4.1,.55],[0,3.5,.42],[0,3,.35]],[{w:.3,a:.24,b:.2},{w:.78,a:.36,b:.24},{w:.66,a:.36,b:.2},{w:.36,a:.26,b:.22},{w:.3,a:.24,b:.2}]);const back=merge(bark(BS.mesh(0,1,11,7),{a:.06,f:5}),braid(BS.S,6,{turns:.12,r:.09,R,seg:7,rs:4,u0:.02,u1:.5,lift:.02}));
const ribs=[];for(let i=0;i<5;i++)for(const s of[1,-1]){const y=4.95-i*.27,w=lerp(.98,.56,(i/4)**1.6),z=lerp(-.52,-.34,i/4);ribs.push(rootlet([[s*.12,y+.1,.62],[s*w*.8,y+.08,.45],[s*w,y,.02],[s*w*.72,y-.12-R()*.08,z+.05],[s*R.r(.12,.3),y-.2-R()*.12,z-.12]],.125-.008*i,.035,9,6))}
m.piece('ribs','Chest',merge(back,...ribs),{color:BK,slot:'bark',mat:'Wood'});
m.piece('hollow','Chest',shade(solid(TS.mesh(.12,.8,12,6,{lift:-.16})),(x,y,z)=>.35+.4*ss(.1,-.4,z)*0),{color:DK,slot:'root',mat:'Wood',shadow:false});
m.piece('heart','Heart',merge(solid(put(new T.IcosahedronGeometry(.2,1),0,4.25,-.42,0,0,0,[.8,1.15,.6])),...[0,1,2,3].map(i=>solid(put(ball(.045,.045,.045,5,4),[.28,-.3,.16,-.12][i],[4.55,4.4,3.95,4.75][i],-.45)))),{color:'#ffb14a',slot:'glow',mat:'Neon',shadow:false,ao:false});
// spine + hips
m.piece('waist','Spine',merge(braid(sweep([[0,4.1,.3],[0,3.4,.22],[0,2.6,.15]],[{w:.4,a:.3,b:.3},{w:.27,a:.24,b:.24},{w:.42,a:.3,b:.3}]).S,7,{turns:.55,r:.12,R,seg:8})),{color:BK,slot:'bark',mat:'Wood'});
const HP=sweep([[0,3.15,.18],[0,2.7,.16],[0,2.2,.1]],[{w:.34,a:.28,b:.26},{w:.52,a:.36,b:.32},{w:.2,a:.18,b:.16}]);
m.piece('hips','Hips',merge(shade(solid(HP.mesh(0,1,8,4)),()=>.4),braid(HP.S,7,{turns:.35,r:.14,R,seg:5,rs:5,end:.4}),...[0,1,2,3,4,5,6,7,8].map(i=>{const a=i/9*6.28+.4;return rootlet([[cos(a)*.46,2.75,sin(a)*.32+.12],[cos(a)*.6,2.3,sin(a)*.45+.12],[cos(a)*.52,R.r(1.3,1.9),sin(a)*.42+.14]],.08,.01,5,4)})),{color:BK,slot:'bark',mat:'Wood'});
// ---- head: a long carved mask that grew by itself
const hc=[0,5.35,-.72];const mask=(X,Y,Z)=>{const x=abs(X),s=X<0?-1:1,G=(cx,cy,cz,r)=>K.gauss(x,Y,Z,cx,hc[1]+cy,hc[2]+cz,r);let dx=0,dy=0,dz=0;dz+=.3*G(.22,.12,-.46,.17);dz-=.16*G(.2,.36,-.42,.17)+.1*G(0,.34,-.45,.2);dx+=.1*G(.36,-.12,-.3,.18);dz+=.16*G(.22,-.24,-.42,.15);dz-=.08*G(0,-.32,-.44,.2);dy-=.12*G(0,-.5,-.3,.25);return[X+s*dx,Y+dy,Z+dz]};
const mk=bark(K.deform(put(ball(.44,.62,.5,24,16),...hc,-.12),mask),{a:.06,f:9,lo:.38,k:.13});
const brow=[1,-1].map(s=>rootlet([[s*.02,hc[1]+.2,hc[2]-.56],[s*.2,hc[1]+.33,hc[2]-.55],[s*.42,hc[1]+.42+(s>0?.06:0),hc[2]-.32],[s*.56,hc[1]+.62,hc[2]-.06]],.085,.02,7,5));
const crown=[];for(let i=0;i<9;i++){const a=lerp(-1.9,1.9,i/8);crown.push(rootlet([[sin(a)*.3,hc[1]+.4,hc[2]+.12+cos(a)*.24],[sin(a)*.4,hc[1]+.68,hc[2]+.18+cos(a)*.34],[sin(a)*R.r(.42,.6),hc[1]+R.r(.8,1.15),hc[2]+.3+cos(a)*.45]],.085,.012,5,5))}
m.piece('mask','Head',merge(mk,...brow,...crown),{color:B2,slot:'bark2',mat:'Wood'});
m.piece('nose','Head',merge(rootlet([[0,hc[1]+.1,hc[2]-.46],[.01,hc[1]-.02,hc[2]-.74],[.05,hc[1]+.0,hc[2]-1.05]],.105,.06,7,7,.16),rootlet([[.02,hc[1]-.01,hc[2]-.8],[-.06,hc[1]+.1,hc[2]-.93],[-.08,hc[1]+.2,hc[2]-.95]],.035,.012,4,4)),{color:BK,slot:'bark',mat:'Wood',shadow:false});
m.piece('sockets','Head',merge(...[1,-1].map(s=>solid(put(ball(.15,.13,.1,10,7),s*.215,hc[1]+.12,hc[2]-.36)))),{color:'#1c130c',slot:'dark',shadow:false});
m.piece('eyes','Head',merge(solid(put(ball(.085,.075,.05,10,7),.215,hc[1]+.11,hc[2]-.445)),solid(put(ball(.07,.06,.05,10,7),-.215,hc[1]+.125,hc[2]-.445))),{color:'#ffb14a',slot:'glow',mat:'Neon',shadow:false,ao:false});
// jaw: splinters above and below
const jw=bark(sweep([[0,hc[1]-.42,hc[2]-.46],[0,hc[1]-.5,hc[2]-.3],[0,hc[1]-.42,hc[2]+.02],[0,hc[1]-.25,hc[2]+.16]],[{w:.13,a:.07,b:.12},{w:.27,a:.1,b:.17},{w:.33,a:.14,b:.16},{w:.2,a:.1,b:.1}]).mesh(0,1,14,6),{a:.03,f:7,ax:2});
const beard=[];for(let i=0;i<9;i++){const q=(i/8-.5)*2;beard.push(rootlet([[q*.24,hc[1]-.58,hc[2]-.34+q*q*.2],[q*.28,hc[1]-.85,hc[2]-.36+q*q*.2],[q*.22+R.r(-.06,.06),hc[1]-R.r(1,1.45)+.25*q*q,hc[2]-.24+q*q*.2]],.05,.008,6,4))}
m.piece('jaw','Jaw',merge(jw,...beard),{color:B2,slot:'bark2',mat:'Wood',shadow:false});
const tt=[];for(let i=0;i<7;i++){const q=(i/6-.5)*2;tt.push(B.spike([q*.2,hc[1]-.42,hc[2]-.5+q*q*.16],[q*.21,hc[1]-.42+R.r(.1,.2),hc[2]-.52+q*q*.16],.036,4))}
m.piece('teeth','Jaw',merge(...tt),{color:'#d8bd8a',slot:'tooth',shadow:false,shape:'Block'});
// antlers: two living branches, one snapped short
const lv=[];for(const[s,n]of[[1,'R'],[-1,'L']]){const o=[],tips=[];m.bone('Antler'+n,'Head',[s*.26,hc[1]+.5,hc[2]+.12]);if(s>0)branch(R,[s*.26,hc[1]+.45,hc[2]+.12],[s*.55,1,.3],.72,.1,2,o,tips,{up:.3,spread:.7});else{o.push(rootlet([[s*.26,hc[1]+.45,hc[2]+.12],[s*.5,hc[1]+.85,hc[2]+.24],[s*.58,hc[1]+1.12,hc[2]+.3]],.1,.075,5,6));for(let i=0;i<4;i++)o.push(B.spike([s*.58+R.r(-.05,.05),hc[1]+1.08,hc[2]+.3+R.r(-.04,.04)],[s*.6+R.r(-.06,.06),hc[1]+R.r(1.2,1.34),hc[2]+.3+R.r(-.05,.05)],.035,4));branch(R,[s*.44,hc[1]+.75,hc[2]+.2],[-1,.35,.5],.42,.05,1,o,tips)}
 m.piece('antler_'+n.toLowerCase(),'Antler'+n,merge(...o),{color:BK,slot:'bark',mat:'Wood',shape:'Block'});const L=tips.flatMap(t=>Array.from({length:3},()=>({p:t.p.clone().add(V(R.r(-.05,.05),R.r(-.05,.05),R.r(-.05,.05))),d:t.d.clone().add(V(R.r(-1,1),R.r(-.9,.5),R.r(-1,1))),l:R.r(.17,.3),c:R.r(.65,1)})));m.piece('leaf_'+n.toLowerCase(),'Antler'+n,leaves(L,R),{color:'#a86a2c',slot:'leaf',mat:'Grass',shadow:false,shape:'Block',ao:false})}
m.piece('noseleaf','Head',leaves([{p:[-.08,hc[1]+.19,hc[2]-.95],d:[-.5,.6,-.4],l:.24,w:.09}],R),{color:'#6f8f3a',slot:'leaf2',mat:'Grass',shadow:false,shape:'Block',ao:false});
m.piece('neck','Neck',braid(sweep([[0,4.8,.15],[0,5.05,-.2],[0,5.25,-.55]],[{w:.34,a:.28,b:.28},{w:.22,a:.2,b:.2},{w:.24,a:.2,b:.2}]).S,6,{turns:.4,r:.09,R,seg:6,rs:5,end:.7}),{color:BK,slot:'bark',mat:'Wood',shadow:false});
// moss mantle, with bracket fungus on the shoulders
const ms=[];for(let i=0;i<34;i++){const a=lerp(-1.75,1.75,R()),r=R.r(.75,1.02),x=sin(a)*r,z=.28+cos(a)*.38,l=R.r(.7,1.9)*(.6+.5*cos(a*.7));ms.push({pts:[[x*.62,5.2-abs(a)*.08,z*.55],[x*1.02,4.98-l*.25,z+.16],[x*1.0+R.r(-.08,.08),4.95-l,z+.1]],r:R.r(.075,.14),c:R.r(.6,1)})}
m.piece('moss','Moss',K.strands(ms,4,3),{color:'#66793a',slot:'moss',mat:'Grass'});
m.piece('fungus','Chest',merge(...[[.8,4.95,.42,.2],[.93,4.7,.4,.15],[-.82,4.78,.46,.22],[-.62,4.5,.62,.14]].map(([x,y,z,r])=>solid(put(ball(r,r*.3,r,9,5),x,y,z,.3,0,x>0?-.3:.3)))),{color:'#c98f55',slot:'fungus',shadow:false});
// ---- limbs
function side(s,n){const X=g=>s>0?g:mirror(g),x=v=>[v[0]*s,v[1],v[2]],l=n.toLowerCase();
 const sh=[.86,4.8,.1],el=[1.4,3.45,.45],wr=[1.55,1.95,-.05];m.bone('Shoulder'+n,'Chest',x(sh)).bone('Elbow'+n,'Shoulder'+n,x(el)).bone('Hand'+n,'Elbow'+n,x(wr)).bone('Claws'+n,'Hand'+n,x([1.55,1.5,-.12]));
 const UA=sweep([[.62,4.95,.12],[.95,4.72,.12],[1.2,4.1,.3],[1.4,3.4,.45]],[{w:.12,a:.16,b:.16},{w:.24,a:.26,b:.24},{w:.13,a:.15,b:.14},{w:.17,a:.18,b:.18}]),FA=sweep([[1.38,3.62,.5],[1.42,3.3,.42],[1.5,2.6,.15],[1.55,1.9,-.05]],[{w:.1,a:.12,b:.1},{w:.2,a:.24,b:.2},{w:.16,a:.17,b:.16},{w:.12,a:.13,b:.13}]);
 m.piece('uparm_'+l,'Shoulder'+n,X(merge(bark(UA.mesh(0,1,10,8),{a:.035,f:6,s}),braid(UA.S,3,{turns:.7,r:.055,R,seg:8,rs:5}))),{color:BK,slot:'bark',mat:'Wood'});
 m.piece('forearm_'+l,'Elbow'+n,X(merge(bark(FA.mesh(0,1,10,8),{a:.035,f:6,s:s+3}),braid(FA.S,4,{turns:.8,r:.05,R,seg:8,rs:5}),B.spike([1.42,3.45,.55],[1.55,3.85,1.0],.07,5))),{color:BK,slot:'bark',mat:'Wood'});
 m.piece('palm_'+l,'Hand'+n,X(merge(bark(sweep([[1.55,2.1,-.02],[1.55,1.8,-.1],[1.54,1.45,-.14]],[{w:.1,a:.12,b:.12},{w:.12,a:.24,b:.24},{w:.09,a:.22,b:.22}]).mesh(0,1,9,5),{a:.025,f:8}),rootlet([[1.52,1.85,-.25],[1.38,1.6,-.45],[1.3,1.25,-.5]],.07,.012,6,5))),{color:B2,slot:'bark2',mat:'Wood',shadow:false});
 const cw=[];for(let i=0;i<4;i++){const z=-.36+i*.15,L=[.78,.92,.86,.66][i];cw.push(rootlet([[1.54,1.52,z],[1.62,1.5-L*.42,z*1.2-.03],[1.5,1.5-L*.75,z*1.35-.02],[1.3,1.5-L,z*1.4]],.07,.01,7,5,.2))}
 m.piece('claws_'+l,'Claws'+n,X(merge(...cw)),{color:B2,slot:'bark2',mat:'Wood',shape:'Block'});
 const hi=[.4,2.55,.15],kn=[.62,1.5,-.25],an=[.66,.42,.25];m.bone('Hip'+n,'Hips',x(hi)).bone('Knee'+n,'Hip'+n,x(kn)).bone('Foot'+n,'Knee'+n,x(an));
 const TH=sweep([[.36,2.75,.15],[.46,2.4,.08],[.58,1.85,-.12],[.62,1.45,-.25]],[{w:.16,a:.18,b:.18},{w:.24,a:.28,b:.25},{w:.17,a:.19,b:.18},{w:.17,a:.17,b:.19}]),SH=sweep([[.62,1.68,-.24],[.63,1.35,-.2],[.65,.8,.1],[.66,.3,.28]],[{w:.12,a:.12,b:.12},{w:.17,a:.17,b:.19},{w:.13,a:.15,b:.13},{w:.15,a:.16,b:.15}]);
 m.piece('thigh_'+l,'Hip'+n,X(merge(bark(TH.mesh(0,1,10,7),{a:.035,f:6,s}),braid(TH.S,3,{turns:.6,r:.06,R,seg:7,rs:5}))),{color:BK,slot:'bark',mat:'Wood'});
 m.piece('shin_'+l,'Knee'+n,X(merge(bark(SH.mesh(0,1,10,7),{a:.03,f:6,s}),braid(SH.S,3,{turns:.6,r:.05,R,seg:7,rs:5}))),{color:BK,slot:'bark',mat:'Wood'});
 const ft=[bark(sweep([[.66,.5,.32],[.66,.3,.1],[.66,.16,-.25]],[{w:.13,a:.13,b:.13},{w:.2,a:.17,b:.17},{w:.18,a:.08,b:.1}]).mesh(0,1,9,5),{a:.02,f:7,ax:2})];for(const[a,L]of[[-.55,.75],[-.1,.95],[.4,.8],[2.7,.5],[3.7,.45],[1.5,.4],[-1.6,.35]])ft.push(rootlet([[.66,.26,.05],[.66+sin(a)*L*.45,.2,.05-cos(a)*L*.5],[.66+sin(a+.2)*L,.04,.05-cos(a+.2)*L]],.09,.015,6,5,.18));
 m.piece('foot_'+l,'Foot'+n,X(merge(...ft)),{color:B2,slot:'bark2',mat:'Wood',shape:'Block'})}
side(1,'R');side(-1,'L');return m}
