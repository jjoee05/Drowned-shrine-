// The townsfolk. One modular model: hundreds of distinct people come out of its Look groups (see src/shared/Looks.luau).
// Raw groups: body, outfit, cloak, head, nose, hair, beard, brow, hat, extra. Derived groups (filled by Looks.finish or, failing that, by the
// Anim module): fit = outfit_slim|outfit_stout, hairtop = hair style when bare-headed, held, and the tells (fingers, glove, mark, puff, prints, moth, eyes).
import {T,sin,cos,PI,abs,min,max,exp,sqrt,lerp,cl,ss,V,rng,curve,merge,put,ball,strands,mirror,cyl,lathe,rbox} from '../lib/kit.mjs';
import * as L from './people_lib.mjs';
const HS=1.13,C=[0,4.99,0],SH=.62,SY=3.95,EL=3.12,WR=2.36,HK=1.08;
export const HEADS={long:{h:.55,w:.385,chin:.08,jaw:.2,gaunt:.05},round:{w:.45,h:.505,cheek:.15,chin:.03,jaw:.1,brow:.08},square:{sq:.42,jaw:.08,w:.415,brow:.14,mouthW:.23,chin:.09,cheek:.06},young:{h:.5,w:.4,brow:.05,bags:0,lines:0,chin:.05,jaw:.26,cheek:.1,sock:.14}};
export default function(k){
 const m=k.model('customer',{height:5.6,pack:'people'});
 L.bones(m,{hip:2.72,chest:3.05,neck:4.24,head:4.46,sh:[SH,SY],el:EL,wr:WR,th:[.25,2.62],kn:1.45,an:.3,hk:HK});
 const h0=L.head(HEADS.long);L.face(m,h0,C,HS);const at=g=>put(g,...C,0,0,0,HS),JH=(n,p,x,y,z)=>m.bone(n,p,[x*HS,C[1]+y*HS,C[2]+z*HS]),J=(n,p,x,y,z)=>m.bone(n,p,[x,y,z]);
 JH('Beard1','Jaw',0,-.36,-.3);JH('Beard2','Beard1',0,-.72,-.46);JH('HairB','Head',0,-.05,.25);JH('HatTip','Hat',.03,.95,.12);
 J('SkirtFL','Hips',-.2,2.95,-.3);J('SkirtFR','Hips',.2,2.95,-.3);J('SkirtB','Hips',0,2.95,.3);
 J('CloakFL','Chest',-.4,4.15,-.15);J('CloakFR','Chest',.4,4.15,-.15);J('CloakBL','Chest',-.3,4.15,.25);J('CloakBR','Chest',.3,4.15,.25);
 J('Satchel','Hips',-.55,2.9,0);J('Moth1','Chest',.35,3.7,.6);J('Moth2','CloakBL',-.35,3.1,.7);J('Moth3','CloakBR',.3,2.2,.8);J('Puff1','Root',0,4.7,-.4);J('Puff2','Root',0,4.7,-.4);J('Puff3','Root',0,4.7,-.4);
 for(let i=1;i<=4;i++)J('Print'+i,'Root',0,0,0);
 const P=(id,bone,g,o)=>m.piece(id,bone,g,{ao:false,...o}),SKIN={color:'#e6b896',slot:'skin'},FAB=(slot,color,x)=>({slot,color,mat:'Fabric',...x}),sides=[[1,'R'],[-1,'L']];
 /* ---- heads ---- */
 const heads={};for(const n in HEADS){const M=heads[n]=L.head(HEADS[n]);P('head_'+n,'Head',at(L.skull(M,{neck:n=='young'?.155:.175})),{...SKIN,group:'head:'+n});P('jaw_'+n,'Jaw',at(L.jaw(M)),{...SKIN,group:'head:'+n})}
 // nose and cheeks sit on their own skull shape: derived group face = head_nose
 for(const n in L.NOSES)for(const h in heads)P(`nose_${h}_${n}`,'Head',at(L.nose(heads[h],{kind:n,cheekR:h=='round'?1.12:h=='square'?.9:1,bend:n=='hook'?.05:0})),{color:"#dfa488",slot:"blush",group:`face:${h}_${n}`});
 const E0=h0;L.eyes(m,E0,C,{s:HS});
 const BR={bushy:{r:.042,shag:1,arch:.07,y:.37},soft:{r:.028,arch:.085,y:.36,shag:.2},thin:{r:.018,arch:.12,y:.37,n:7,shag:.1},heavy:{r:.05,arch:.03,y:.34,shag:.5,x0:.09,x1:.68}};
 for(const n in BR)for(const[s,q]of sides)P(`brow${q}_${n}`,'Brow'+q,at(L.brow(E0,s,BR[n],3+s)),{color:'#6b4a30',slot:'hair',tint:.86,group:'brow:'+n});
 for(const[s,q]of sides){P('lip'+q,'Mouth'+q,at(L.lip(E0,s)),{color:'#c98672',slot:'lips',group:'lips:bare'})}
 /* ---- beards: a sculpted mass with strands over it, pale tips ---- */
 {const M=heads.long,H=M.H,R=rng(11);
 const S0=L.S;const mass=(len,o={})=>S0((u,v)=>{const X=(u-.5)*2,a=X*(o.wrap||1.38),top=lerp(-.6,-.02,ss(.32,1,abs(X)));const s=v*2;if(v<.42){const t=v/.42,p=M.P(...M.dir(a*.98,lerp(Math.asin(cl(top,-.95,.95)),-1.02,t*(1-.45*ss(.5,1,abs(X))))),lerp(-.02,.075,ss(0,.25,t))+.014*sin(X*26));return p}
   const t=(v-.42)/.58,q=M.P(...M.dir(a*.98,lerp(Math.asin(cl(top,-.95,.95)),-1.02,(1-.45*ss(.5,1,abs(X))))),.075+.014*sin(X*26)),w=1-(o.nar??.62)*t**1.2,l=len*(1-.55*abs(X)**1.6);return[q[0]*w+.0*t,q[1]-l*t,lerp(q[2],-.42-.13*sin(t*2.6),ss(0,.6,t)*(1-abs(X)**2*.55))-.02*sin(X*26)*t]},20,o.nv||9,{out:[0,0,-1],ao:(u,v)=>(.62+.3*sin((u-.5)*52+v*4)*.8)*lerp(.72,1,v)});

 const st=(n,len,o={})=>{const l=[];for(let i=0;i<n;i++){const u=((i+.5)/n*2-1)*(o.span||1)+R.r(-.04,.04),v=R(),a=u*1.36,y=lerp(-.52,-.9,v)+.5*ss(.42,1.32,abs(a));if(abs(u)<.2&&v<.35)continue;const p=M.P(...M.dir(a,Math.asin(cl(y,-.95,.9))),.03),L1=len*R.r(.75,1.12)*(1-.42*abs(u)),w=R.r(0,6.3),x=p[0],z=p[2];
   l.push({pts:[p,[x*1.12,p[1]-L1*.22,z*1.08-.05],[x*1.0+sin(w)*.02,p[1]-L1*.55,min(z,-.1)*1.0-.14],[x*.8+sin(w+1)*.03,p[1]-L1*.85,z*.5-.3+cos(w)*.02],[x*.62+sin(w+2)*.04,p[1]-L1*1.08,z*.45-.31+cos(w)*.03]],r:R.r(.017,.03),c:R.r(.74,1)})}return strands(l,4,3)};
 P('beard_long1','Beard1',at(merge(mass(.46,{nar:.34}),st(36,.56))),{color:'#8a6a49',slot:'beard',group:'beard:long'});
 {const l=[];for(let i=0;i<26;i++){const u=(i+.5)/26*2-1,w=R.r(0,6.3),x=u*.27,L1=R.r(.22,.44)*(1-.35*abs(u));l.push({pts:[[x*1.3,-.66+R.r(-.05,.05),-.5+abs(u)*.12],[x*1.25+sin(w)*.02,-.84,-.57+abs(u)*.1],[x*1.0+sin(w+1)*.03,-.74-L1*.7,-.58+abs(u)*.08+cos(w)*.02],[x*.7+sin(w+2)*.05,-.74-L1,-.55+cos(w)*.03]],r:R.r(.02,.036),c:R.r(.76,1)})}
 P('beard_long2','Beard2',at(merge(L.S((u,v)=>{const q=u*2*PI,r=.27*(1-v**1.7*.95);return[sin(q)*r*1.15*sqrt(min(1,v/.22)),-.56-v*.46,-.44-cos(q)*r*.62*(1+.1*sin(q*9))]},12,4,{closed:true,ao:(u,v)=>(.7+.2*sin(u*2*PI*9))*lerp(.8,1,v)}),strands(l,4,3))),{color:'#8a6a49',slot:'beard',group:'beard:long'})}
 P('beard_short1','Beard1',at(merge(mass(.1,{nar:.5,nv:7}),st(34,.27))),{color:'#8a6a49',slot:'beard',group:'beard:short'});
 P('beard_braided1','Beard1',at(merge(mass(.16,{nar:.6,nv:7}),st(30,.32))),{color:'#8a6a49',slot:'beard',group:'beard:braided'});
 {const g=[];for(let i=0;i<5;i++)for(const s of[-1,1])g.push(put(ball(.085-.007*i,.085,.075-.005*i,7,5),s*.035,-.62-i*.115-(s>0?.055:0),-.5-.012*i,0,0,s*.55));g.push(strands([0,1,2,3,4,5].map(i=>({pts:[[0,-1.16,-.56],[sin(i)*.05,-1.28,-.56+cos(i)*.03],[sin(i)*.07,-1.38,-.54+cos(i)*.04]],r:.03,c:.9})),2,3));
 P('beard_braided2','Beard2',at(merge(...g)),{color:'#8a6a49',slot:'beard',group:'beard:braided'});P('beard_ring','Beard2',at(put(cyl(.075,.075,.09,9),0,-1.16,-.56)),{color:'#d9a648',slot:'metal',mat:'Metal',group:'beard:braided'})}
 /* moustache halves live on the mouth bones, so they lift when he smiles */
 for(const[s,q]of sides){const mk=(L0,n,curl,r)=>{const l=[],R=rng(5);l.push({pts:[M.at(.02,-.33,.02),M.at(.2,-.36,.1),M.at(.42,-.44,.09),M.at(.56*L0,-.5+curl*.6,.06)].map(p=>p),r:r*2.6,c:.7});for(let i=0;i<n;i++){const v=i/(n-1),d=(v-.5)*.13;l.push({pts:[M.at(.015+R()*.05,-.335+d*.7,.03),M.at(.17,-.35+d,.115+.02*R()),M.at(.38,-.42+d*1.1+curl*.1,.105),M.at(min(.7,(.55+R()*.1)*L0),-.47+d*1.4+curl+R.r(-.03,.03),.075)],r:r*R.r(.75,1.15),c:R.r(.78,1)})}const g=strands(l,4,3);return at(s>0?g:mirror(g))};
  const o=(b)=>({color:'#8a6a49',slot:'beard',tint:1.07,group:'stache:'+b});P('stache_full'+q,'Mouth'+q,mk(1,9,0,.03),o('full'));P('stache_curl'+q,'Mouth'+q,mk(1.12,8,.2,.022),o('curl'))}}
 /* ---- hair ---- */
 {const M=heads.long,out=(p)=>[p[0],p[1]*.3,p[2]];const HO=(s)=>({color:'#6b4a30',slot:'hair',group:'hair:'+s}),TO=(s)=>({color:'#6b4a30',slot:'hair',group:'hairtop:'+s});
 const line=(f,b)=>a=>lerp(f,b,ss(.75,1.5,a))-.25*ss(1.45,1.62,a)*0; // latitude of the hairline by angle from the front
 const root=(a,p,off=.03)=>M.P(...M.dir(a,p),off);
 const cape=(f,b,o)=>L.cap(M,a=>a<1.2?lerp(f,f-.12,ss(0,1.2,a)):lerp(f-.12,b,ss(1.2,1.75,a))+(o?.side||0)*exp(-(((a-1.35)/.18)**2)),o);
 // short: cropped back and sides + a tousled top
 const lk=(R,a,p,len,da,dp,lift,w,o={})=>{const q=[],n=4;for(let i=0;i<n;i++){const t=i/(n-1);q.push(root(a+da*t,p+dp*t,.02+lift*sin(t*PI*.75)*1.0+(o.end||0)*t*t))}return L.lock(q,w,o.th||.035,out(q[1]),4,{c:R.r(.82,1),root:.6,...o})};
 {const R=rng(4),g=[cape(.62,-.42,{off:.055,side:-.28,nu:28,nv:6})],t=[];for(let i=0;i<9;i++){const a=(i/8*2-1)*1.05;t.push(lk(R,a+.1,1.05-abs(a)*.12,0,.18+R.r(-.1,.1),-.42,.1+R()*.03,.085,{end:.03}))}for(let i=0;i<8;i++){const a=R.r(-3,3);t.push(lk(R,a,1.25,0,R.r(-.3,.3),-.45,.07,.09))}
 for(const s of[-1,1])for(let i=0;i<4;i++)g.push(lk(R,s*(1.35+i*.42),.1-i*.03,0,s*.12,-.42,.05,.085));P('hair_short','Head',at(merge(...g)),HO('short'));P('hairtop_short','Head',at(merge(...t)),TO('short'))}
 // swept: a proud quiff
 {const R=rng(8),g=[cape(.7,-.5,{off:.06,side:-.3,nv:6,n:22})],t=[];for(let i=0;i<8;i++){const x=(i/7*2-1);t.push(L.lock([root(x*.75,.72,.0),root(x*.7+.06,.86,.15),root(x*.6+.2,1.1,.24-abs(x)*.05),root(x*.5+.75,1.35,.15),root(x*.8+2,1.2,.04)],.095,.05,[0,1,-.4],6,{c:R.r(.84,1),root:.6}))}
 for(const s of[-1,1])for(let i=0;i<4;i++)g.push(lk(R,s*(1.2+i*.3),.35-i*.08,0,s*.55,-.3,.05,.075));P('hair_swept','Head',at(merge(...g)),HO('swept'));P('hairtop_swept','Head',at(merge(...t)),TO('swept'))}
 // curly: heaps of ringlets
 {const R=rng(6),g=[cape(.72,-.55,{off:.06,nv:5})],t=[];const curl=(a,p,r)=>{const c=root(a,p,.05+r*.35);return put(L.S((u,v)=>{const q=u*2*PI,w=(v-.5)*PI,k=r*(1+.07*sin(v*9+q));return[cos(w)*sin(q)*k,sin(w)*k,cos(w)*cos(q)*k]},8,6,{closed:true,ao:(u,v)=>.7+.3*sin(v*13+u*2*PI)}),...c,R.r(-.8,.8),0,R.r(-.9,.9))};
 for(const s of[-1,1])for(let i=0;i<9;i++)g.push(curl(s*(1.22+(i%3)*.62+R.r(-.1,.1)),.28-Math.floor(i/3)*.36-R()*.08,.14+R()*.05));for(let i=0;i<15;i++){const a=i*2.4;t.push(curl(a,i<8?.78+R()*.1:1.15+R()*.2,.15+R()*.05))}
 P('hair_curly','Head',at(merge(...g)),HO('curly'));P('hairtop_curly','Head',at(merge(...t)),TO('curly'))}
 // long: curtains past the shoulders, on a bone that lags
 {const R=rng(9),g=[],bk=[cape(.8,-.3,{off:.06,nv:5,nu:20,n:20})];for(const s of[-1,1])for(let i=0;i<9;i++){const a=s*lerp(1.28,3.1,(i+.5)/9),p=R.r(-.05,.45),q=root(a,p,.02),l=R.r(.62,.95),w=R.r(0,6);g.push(L.lock([q,[q[0]*1.17,q[1]-l*.3,q[2]*1.12+.03],[q[0]*1.24+sin(w)*.03,q[1]-l*.7,q[2]*1.12+.05],[q[0]*1.12+sin(w+1)*.05,q[1]-l,q[2]*1.05+.06+cos(w)*.04]],.1,.036,out(q),4,{c:R.r(.75,1),root:.5}))}
 g.push(L.S((u,v)=>{const a=lerp(1.35,2*PI-1.35,u),q=root(a,lerp(.62,-.2,v),.03);return[q[0]*lerp(1,1.08,v),lerp(.33,-.62,v),q[2]*lerp(1,1.05,v)+.03]},14,4,{from:[0,-.2,0],ao:(u,v)=>.6+.2*sin(u*60)}));
 P('hair_long','HairB',at(merge(...g)),HO('long'));const t=bk;for(const s of[-1,1])for(let i=0;i<5;i++)t.push(L.lock([root(s*.05,.78+i*.13,.03),root(s*(.5),.8+i*.1,.09),root(s*1.05,.62+i*.05,.08),root(s*(1.4+i*.05),.2,.05)],.1,.04,[s*.4,.9,-.3],5,{c:R.r(.8,1)}));P('hairtop_long','Head',at(merge(...t)),TO('long'))}
 // bun: drawn back, with escaping wisps
 {const R=rng(12),g=[cape(.72,-.5,{off:.06,nv:7,n:26,groove:.016})],t=[];g.push(put(L.S((u,v)=>{const q=u*2*PI,w=(v-.5)*PI,r=.2*(1+.1*sin(q*3+v*9));return[cos(w)*sin(q)*r,sin(w)*r*.9,cos(w)*cos(q)*r*.85]},12,8,{closed:true,ao:(u,v)=>.7+.3*sin(u*6*PI+v*9)}),0,.02,.62));for(const s of[-1,1]){g.push(L.lock([root(s*1.25,.45,.04),[s*.46,.1,-.13],[s*.47,-.16,-.12],[s*.43,-.36,-.15]],.035,.02,[s,0,-.4],5));}
 for(const s of[-1,1])for(let i=0;i<4;i++)t.push(L.lock([root(s*.08,.74+i*.12,.03),root(s*(.75),.72+i*.15,.09),root(s*1.7,.62+i*.1,.07),root(s*2.7,.35,.04)],.1,.035,[s*.6,.7,-.1],5,{c:R.r(.84,1)}));P('hair_bun','Head',at(merge(...g)),HO('bun'));P('hairtop_bun','Head',at(merge(...t)),TO('bun'))}
 // braids: two plaits over the shoulders
 {const R=rng(14),g=[cape(.74,-.45,{off:.06,nv:6,n:22})],b=[],t=[];for(const s of[-1,1]){for(let i=0;i<6;i++)b.push(put(ball(.1-.006*i,.1,.09-.005*i,7,5),s*(.42+.03*sin(i*2.1)+(i%2?.035:-.01)),-.3-i*.13,-.14-.05*min(i,3),0,0,(i%2?1:-1)*.5));b.push(put(cyl(.06,.06,.05,8),s*.43,-1.08,-.3));b.push(L.lock([[s*.43,-1.08,-.3],[s*.44,-1.2,-.32],[s*.42,-1.3,-.3]],.06,.05,[0,0,-1],3))}
 for(const s of[-1,1])for(let i=0;i<4;i++)t.push(L.lock([root(s*.03,.8+i*.13,.03),root(s*.6,.75+i*.12,.09),root(s*1.25,.45+i*.1,.07),[s*.42,-.12,-.1+i*.05]],.1,.04,[s*.6,.7,-.2],5,{c:R.r(.84,1)}));P('hair_braids','Head',at(merge(...g)),HO('braids'));P('hair_braids2','HairB',at(merge(...b)),HO('braids'));P('hairtop_braids','Head',at(merge(...t)),TO('braids'))}
 // wild: as if struck by lightning
 {const R=rng(21),g=[cape(.75,-.5,{off:.06,nv:5})],t=[];const sp=(a,p,l)=>{const q=root(a,p,.02),d=M.dir(a,p),n=[d[0]*.9,d[1]*.8+.55,-d[2]*.7+.3],j=()=>R.r(-.09,.09);return L.lock([q,[q[0]+n[0]*l*.35,q[1]+n[1]*l*.35,q[2]+n[2]*l*.35],[q[0]+n[0]*l*.7+j(),q[1]+n[1]*l*.62+j(),q[2]+n[2]*l*.7+j()],[q[0]+n[0]*l+j(),q[1]+n[1]*l*.75+j(),q[2]+n[2]*l+j()]],.12,.055,[-d[0]*.3,.6,-1],4,{c:R.r(.8,1)})};
 for(const s of[-1,1])for(let i=0;i<9;i++)g.push(sp(s*lerp(1.3,3,(i%5)/4.5),i<5?.15:-.25,R.r(.26,.4)));for(let i=0;i<15;i++)t.push(sp(i*2.4,i<9?.8+R()*.15:1.2,R.r(.28,.46)));P('hair_wild','Head',at(merge(...g)),HO('wild'));P('hairtop_wild','Head',at(merge(...t)),TO('wild'))}
 // fringe: bald on top, tufts round the ears
 {const R=rng(31),g=[];for(const s of[-1,1])for(let i=0;i<13;i++){const a=s*lerp(1.3,3.12,(i+.5)/13),p=R.r(0,.3);g.push(lk(R,a,p,0,s*.1,-.42,.09,.09,{end:.05}))}g.push(L.S((u,v)=>root(lerp(1.35,2*PI-1.35,u),lerp(-.4,.32,v),lerp(-.02,.045,sin(v*PI))),16,3,{from:[0,0,0],ao:()=>.6}));P('hair_fringe','Head',at(merge(...g)),HO('fringe'))}}
 /* ---- hats ---- */
 {const ho=(n,x)=>({color:'#54392a',slot:'hat',mat:'Fabric',group:'hat:'+n,...x}),HT=(g,rx=-.13,rz=.05,y=.3)=>at(put(g,0,y,.0,rx,0,rz)),B=(q)=>[-sin(q),-cos(q)];const band=(r0,r1,y0,y1,d=1.1)=>L.S((u,v)=>{const q=u*2*PI-PI;return[-sin(q)*lerp(r0,r1,v),lerp(y0,y1,v),-cos(q)*lerp(r0,r1,v)*d]},20,1,{closed:true,ao:(u,v)=>.9});
 // the crumpled wide hat (Ambrose)
 const crown=(r0,hh,o)=>(u,t)=>{const q=u*2*PI-PI,r=r0*(1-t)**o.pw*(1+o.cr*sin(t*26+cos(q)*1.5)*t+.03*sin(q*4+t*7))+.004,b=t*t;return[-sin(q)*r+o.lean*b*t-.03*sin(t*8),.02+t*hh-o.sag*ss(.6,1,t),-cos(q)*r*1.08+o.back*b]};
 const brim=(r0,r1,yf,th=.03)=>L.cloth((u,t)=>{const q=u*2*PI-PI,r=lerp(r0,r1,t),w=t*t;return[-sin(q)*r,.02+w*yf(q),-cos(q)*r*1.06]},24,3,{closed:true,out:[0,1,0],t:th,ku:1,kv:1.4,k:4,topOpen:false,lin:.5,ao:(u,t)=>.8+.2*ss(0,.5,t)-.35*ss(.93,1,t)});
 const wb=q=>.12*cos(q*2+.4)-.07+.05*sin(q*3),cw=crown(.5,1.12,{pw:.72,cr:.05,lean:.4,sag:.32,back:.46});
 P('hat_wide','Hat',HT(merge(brim(.45,1.02,wb),L.S((u,t)=>cw(u,t*.62),18,7,{closed:true,ao:(u,t)=>.85+.15*sin(t*.62*26+cos(u*2*PI-PI)*1.5)-.3*ss(.12,.0,t)}))),ho('wide'));
 P('hat_wide_tip','HatTip',HT(L.S((u,t)=>cw(u,.56+t*.44),14,6,{closed:true,ao:(u,t)=>.85+.15*sin((.56+t*.44)*26+cos(u*2*PI-PI)*1.5)})),ho('wide'));
 P('hat_wide_band','Hat',HT(merge(band(.515,.485,.03,.17),put(L.buckle(.13,.13,.022),-.22,.1,-.51,0,.42,0))),{color:'#3b2516',mat:'Leather',group:'hat:wide'});
 P('hat_wide_feather','Hat',HT(L.cloth((u,t)=>{const x=(u-.5)*2,w=.085*sin(cl(t*.93+.06)*PI)**.55;return[.5+.17*sin(t*1.6)+.06*x*x,.12+t*.42+.1*sin(t*3)+x*w,.95*t-.28+(abs(x)>.7?sin(t*70)*.012:0)]},4,12,{out:[1,0,0],t:.02,ku:1,kv:1.5,ao:(u,t)=>1-.35*exp(-(((u-.5)/.1)**2)),lin:.8})),{color:'#a8502c',slot:'trim',mat:'Fabric',group:'hat:wide'});
 // tall pointy hat with a hooked tip
 const cp=crown(.5,1.5,{pw:.86,cr:.035,lean:-.12,sag:.12,back:.3});P('hat_pointy','Hat',HT(merge(brim(.45,.86,q=>.07*sin(q*2+1)-.05),L.S((u,t)=>cp(u,t*.6),18,7,{closed:true,ao:(u,t)=>.86+.14*sin(t*.6*26)-.3*ss(.1,0,t)})),-.1,-.04),ho('pointy'));
 P('hat_pointy_tip','HatTip',HT(L.S((u,t)=>cp(u,.55+t*.45),12,6,{closed:true}),-.1,-.04),ho('pointy'));P('hat_pointy_band','Hat',HT(merge(band(.515,.47,.03,.2),put(L.buckle(.17,.17,.026),0,.12,-.555,-.12)),-.1,-.04),{color:'#a8502c',slot:'trim',mat:'Fabric',group:'hat:pointy'});
 // a battered top hat
 P('hat_top','Hat',HT(merge(brim(.44,.74,q=>.13*abs(sin(q))**2-.03),L.S((u,t)=>{const q=u*2*PI-PI,r=t<.92?.485*(1-.1*sin(t*3)+.1*t*t):.485*1.09*(1-(t-.92)/.08)+.001,d=.03*sin(t*9+q);return[-sin(q)*r+d*t+.06*t,.02+min(t/.92,1)*.86+.03*sin(q*2)*t,-cos(q)*r*1.07+.05*t]},22,10,{closed:true,vw:v=>v<.8?v*1.13:lerp(.904,1,(v-.8)/.2),ao:(u,t)=>t>.93?.75:.92+.08*sin(t*9)-.25*ss(.1,0,t)})),-.1,.06,.33),ho('top'));
 P('hat_top_band','Hat',HT(band(.5,.49,.03,.2,1.08),-.1,.06,.33),{color:'#7c1526',slot:'trim',mat:'Fabric',group:'hat:top'});
 // bonnet: a deep frilled brim round the face
 P('hat_bonnet','Head',at(merge(L.cloth((u,v)=>{const a=lerp(-2.05,2.05,u),r=lerp(.56,.68,v**.8);return[sin(a)*r*.98*(1+.0*v),cos(a)*r+.06,-.02-.4*v+.12*(1-abs(a)/2.05)*-v]},20,4,{from:[0,0,-.2],t:.03,ku:1.3,ao:(u,v)=>1-.3*ss(.9,1,v)}),L.S((u,v)=>{const q=u*2*PI,a=v*PI/2*1.05,r=.6*(1+.05*sin(q*9)*sin(a));return[sin(a)*sin(q)*r*.97,sin(a)*cos(q)*r+.05,-.08+cos(a)*r*1.35]},20,6,{closed:true,out:[0,0,1],ao:(u,v)=>.86+.14*sin(u*2*PI*9)*v}))),ho('bonnet'));
 {const g=[];g.push(L.cloth((u,v)=>{const a=lerp(-2.05,2.05,u),r=lerp(.6,.76,v)+.02*sin(a*30)*v;return[sin(a)*r*.98,cos(a)*r+.06,-.4-.12*(1-abs(a)/2.05)+.05*sin(a*30+1.5)*v-.03*v]},44,2,{from:[0,0,-.2],t:.012,ku:1,kv:1,lin:.75,ao:(u,v)=>.8+.2*sin(lerp(-2.05,2.05,u)*30)*v}));for(const s of[-1,1]){g.push(L.lock([[s*.52,-.22,-.3],[s*.42,-.46,-.32],[s*.2,-.6,-.33],[s*.03,-.63,-.36]],.04,.015,[s*.4,-.4,-1],5,{sh:()=>1,root:.9}));g.push(put(ball(.12,.07,.04,7,5),s*.11,-.62,-.4,0,0,s*.35));g.push(L.lock([[s*.02,-.63,-.4],[s*.07,-.76,-.42],[s*.1,-.9,-.4]],.035,.012,[0,0,-1],3,{sh:()=>1,root:.9}))}g.push(ball(.045,.045,.04,6,4).translate(0,-.63,-.42));
 P('hat_bonnet_frill','Head',at(merge(...g)),{color:'#efe2c6',slot:'trim',mat:'Fabric',group:'hat:bonnet'})}
 // flat cap
 P('hat_cap','Hat',HT(merge(L.S((u,v)=>{const q=u*2*PI-PI,a=v*PI/2,r=.6*(1+.03*sin(q*8)*sin(a));return[-sin(q)*sin(a)*r*.97,.02+cos(a)*.27*(1-.35*sin(a)*(cos(q)>0?cos(q):0))+.1*(1-sin(a)**6)*0,-cos(q)*sin(a)*r*1.06-.03]},22,7,{closed:true,ao:(u,v)=>.86+.14*cos((u*2*PI-PI)*8)-.2*ss(.92,1,v)}),band(.49,.6,-.05,.03,1.06),L.cloth((u,v)=>{const a=lerp(-1,1,u);return[-sin(a)*lerp(.46,.62,v),-.02-.1*v-.05*a*a*v,-cos(a)*lerp(.5,.92,v**.9)]},10,3,{out:[0,1,0],t:.035,ku:1,kv:1}),put(ball(.045,.03,.045,7,4),0,.3,-.03)),-.02,.05,.3),ho('cap'));
 // hood, worn up
 P('hat_hood','Head',at(L.cloth((u,v)=>{const q=lerp(-2.42,2.42,u),t=v,open=ss(1.5,2.42,abs(q));/* q=0 is the back */const lat=lerp(-1.0,PI/2,t),r=.6*(1+.05*sin(q*5+t*4)),z=cos(q)*cos(lat)*r*1.08;let x=sin(q)*cos(lat)*r*.93,y=sin(lat)*r*1.02+.06;return[x*(1-.0*open),y+.1*ss(.6,1,t)*0-(t<.2?.1*(1-t/.2):0),z-.16*ss(.3,1,t)*0-.05]},22,10,{t:.05,k:14,from:[0,0,.0],lin:.35,topOpen:false,ao:(u,v)=>.86+.14*sin(lerp(-2.42,2.42,u)*5+v*4)})),{...ho('hood'),slot:'cloak',color:'#3d6f5a'})}
 /* ---- clothes ---- */
 for(const fit of['slim','stout']){const f=fit=='stout'?1:0,bel=(y,q)=>f*(.27*exp(-(((y-3.05)/.55)**2))*(.6+.4*cos(q))),W=(y)=>curve([[2.35,.5],[2.95,.42],[3.45,.5],[3.84,.57],[4.02,.55],[4.17,.38],[4.38,.17]])(y)+f*.12*ss(4.3,3.7,y),D=y=>curve([[2.35,.42],[2.95,.345],[3.55,.42],[3.95,.4],[4.2,.28],[4.38,.17]])(y)+f*.06*ss(4.3,3.7,y);
  const grp=o=>'fit:'+o+'_'+fit;
  const wr=(q,y,k=1)=>k*(.012*sin(q*3+y*9)*ss(3.9,3.2,y)+.014*sin(y*21+cos(q*2)*2)*ss(3.35,2.95,y)+.01*sin(q*7+y*5));
  const torso=(k=1,e=0,o={})=>L.S(L.ring((q,t)=>{const y=lerp(2.72,4.38,t),w=wr(q,y,k)+e;return[W(y)+bel(y,q)+w,D(y)+bel(y,q)*1.15+w,y+(o.dy?.(q,y)||0),0,cos(q)>0?.0:.02]}),24,13,{closed:true,ao:(u,t)=>{const q=u*2*PI-PI,y=lerp(2.72,4.38,t);return .88+5*wr(q,y,k)-.25*ss(4.15,4.35,y)}});
  const front=(q,y,e=.012)=>{const r=[W(y)+bel(y,q)+e,D(y)+bel(y,q)*1.15+e];return[-sin(q)*r[0],y,-cos(q)*r[1]]};
  const patch=(q0,q1,y0,y1,e,nu,nv,o={})=>L.S((u,v)=>{const y=lerp(typeof y0=='function'?y0(u):y0,typeof y1=='function'?y1(u):y1,v),a=typeof q0=='function'?lerp(q0(y),q1(y),u):lerp(q0,q1,u),ed=o.ed===0?1:min(1,min(u,1-u)*8,min(v,1-v)*8);return front(a,y,e*lerp(.1,1,ed)+(o.f?.(a,y)||0))},nu,nv,{from:[0,3.4,0],ao:o.ao});
  const buttons=(ys,q=0,r=.034)=>merge(...ys.map(y=>{const p=front(q,y,.012);return put(ball(r,r,r*.55,7,5),p[0],p[1],p[2]-.01)}));
  const belt=(y0,y1,e=.03)=>L.S(L.ring((q,t)=>{const y=lerp(y0,y1,t)+.02*sin(q*2),k=e*(1-.35*abs(t*2-1)**4);return[W(y)+bel(y,q)+k,D(y)+bel(y,q)*1.15+k,y]}),24,3,{closed:true,ao:(u,v)=>.75+.25*sin(v*PI)});
  const wp=(o)=>(v,q)=>{const t=v,y=lerp(3.02,o.hem,t),b=bel(lerp(3.02,2.2,t),q)*(1-.45*t);return[lerp(.44+f*.08,o.w+f*.13,t**.8)+b,lerp(.36+f*.05,o.d+f*.12,t**.8)+b*1.1,y]};
  const pouch=(q,y)=>{const p=front(q,y,.02);return put(merge(rbox(.26,.3,.15,.05),put(new T.BoxGeometry(.28,.13,.17),0,.1,-.01),put(ball(.03,.03,.02,5,3),0,.04,-.1)),p[0],p[1],p[2],0,q,.04)};
  const skirt=(o,name,mat='Fabric',slot='outfit',col='#8a6c4e')=>{const pr=wp(o),n=o.n||9,fold=(ph)=>(q,v)=>{const a=v**.9*(o.amp||.085);return a*(sin(q*n+sin(q*3+ph)*1.2)*.75+.35*sin(q*17+v*3))},op=o.open||0,s=(v)=>v;
   const F=(sg)=>L.panel(sg>0?-1.75:(-.16+op),sg>0?(.16-op):1.75,pr,fold(0),{nu:o.nu||14,nv:o.nv||7,amp:.085,hem:o.hemf});const c=(FAB(slot,col,{group:grp(name),mat}));
   P(`${name}_${fit}_skFR`,'SkirtFR',F(1),c);P(`${name}_${fit}_skFL`,'SkirtFL',put(F(-1),0,0,.012),{...c,tint:.97});P(`${name}_${fit}_skB`,'SkirtB',L.panel(1.3,2*PI-1.3,(v,q)=>{const r=pr(v,q);return[r[0]-.03,r[1]-.02,r[2]-.02]},fold(1),{nu:o.nub||18,nv:o.nv||7,amp:.085,dz:.02}),{...c,tint:.94})};
  // robe: the approved look. Folds to the ankle, four brass buttons, belt and pouch
  P('robe_'+fit,'Chest',merge(torso(1),patch(-.05,.05,2.9,4.28,.016,2,8)),FAB('outfit','#8a6c4e',{group:grp('robe')}));skirt({hem:.2,w:.72,d:.6},'robe');
  P('robe_belt_'+fit,'Hips',merge(belt(2.9,3.08),pouch(-.95,2.86)),{color:'#4a2f1d',slot:'belt',mat:'Leather',group:grp('robe')});
  {const p=front(0,2.99,.05);P('robe_brass_'+fit,'Chest',merge(buttons([3.28,3.52,3.76,3.98]),put(L.buckle(.2,.19,.03),p[0],p[1],p[2])),{color:'#d9a648',slot:'metal',mat:'Metal',group:grp('robe')})}
  // coat: open frock coat over a waistcoat, with a cravat
  {const op=y=>curve([[2.7,.6],[3.1,.42],[3.6,.4],[4.0,.3],[4.3,.18]])(y);P('coat_'+fit,'Chest',merge(L.cloth((u,t)=>{const y=lerp(2.72,4.4,t),o=op(y),q=lerp(o,2*PI-o,u),w=wr(q,y)+.045;return[-sin(q)*(W(y)+bel(y,q)+w),y,-cos(q)*(D(y)+bel(y,q)*1.15+w)+(cos(q)<0?.02:0)]},26,10,{from:[0,3.4,0],t:.04,k:20,ku:2.2,kv:3,ao:(u,t)=>.9-.25*ss(.92,1,t)}),
    ...[-1,1].map(s=>{/* lapels */const g=L.cloth((u,v)=>{const y=lerp(3.35,4.36,v),o=op(y),q=lerp(o-.02,o+lerp(.05,.42,sin(v*PI*.9)**.8*(v>.72?.55+.45*sin((v-.72)*11):1)),u);const p=front(q,y,.085-.02*u);return[p[0],y,p[2]]},3,8,{from:[0,3.8,0],t:.03,ku:1,kv:2});return s>0?g:mirror(g)})),FAB('outfit','#3e4f63',{group:grp('coat')}));
   P('coat_vest_'+fit,'Chest',merge(torso(.5,-.0),),FAB('vest','#7c4a2c',{group:grp('coat')}));P('coat_cravat_'+fit,'Chest',merge(L.S(L.ring((q,t)=>[.225+.02*t+.02*ss(.5,0,abs(q)),.225+.02*t,4.2+t*.2-.07*ss(.4,0,abs(q)),0,.03]),14,2,{closed:true}),put(ball(.12,.09,.07,8,5),.05,4.16,-.27,0,0,.3),put(ball(.12,.09,.07,8,5),-.06,4.16,-.27,0,0,-.3),L.lock([[.02,4.16,-.3],[.05,4.0,-.42],[.06,3.82,-.45+f*-.03]],.1,.035,[0,0,-1],4,{sh:t=>1-.0*t,root:.8}),L.lock([[-.02,4.16,-.29],[-.06,4.04,-.41],[-.09,3.88,-.44+f*-.03]],.09,.03,[0,0,-1],4,{sh:t=>1,root:.8})),{color:'#efe2c6',mat:'Fabric',group:grp('coat')});P('coat_brass_'+fit,'Chest',merge(buttons([3.02,3.2,3.38,3.56,3.74],.07,.028),buttons([3.0,3.25],.62,.036),buttons([3.0,3.25],-.62,.036)),{color:'#d9a648',slot:'metal',mat:'Metal',group:grp('coat')});
   skirt({hem:1.5,w:.62,d:.54,amp:.05,open:.42,nv:5,n:6},'coat','Fabric','outfit','#3e4f63')}
  // dress: laced bodice, full gathered skirt, shawl collar
  P('dress_'+fit,'Chest',merge(torso(.6,-.015),patch(-.36,.36,2.98,3.95,.025,6,5)),FAB('outfit','#6a4a63',{group:grp('dress')}));skirt({hem:.12,w:.88,d:.8,amp:.1,n:12,nu:17,nub:22},'dress','Fabric','outfit','#6a4a63');
  {const g=[L.cloth((u,v)=>{const q=(u-.5)*2*PI*.93,y=4.3-v*lerp(.34,.62,abs(cos(q)))*(1),r=.03+.03*sin(v*PI)+.012*sin(q*11)*v;const p=front(q,max(y,3.4),r+.02);return[p[0]*(1+.1*sin(v*PI)),y,p[2]-(cos(q)<0?-.02:0)]},22,4,{from:[0,4,0],t:.03,ku:2,ao:(u,v)=>.9+.1*sin((u-.5)*2*PI*.93*11)})];for(let i=0;i<4;i++)for(const s of[-1,1]){const a=front(s*.2,3.12+i*.19,.04),b=front(-s*.2,3.22+i*.19,.04);g.push(L.pipe([a,[0,(a[1]+b[1])/2,(a[2]-.012)],b],.012,3,4))}
  P('dress_lace_'+fit,'Chest',merge(...g),{color:'#efe2c6',slot:'trim',mat:'Fabric',group:grp('dress')});P('dress_sash_'+fit,'Hips',merge(belt(2.92,3.1,.035),L.lock([[-.2,3,.42+f*.2],[-.24,2.6,.56+f*.2],[-.27,2.2,.6+f*.2]],.09,.02,[0,0,1],4,{sh:()=>1,root:.8}),L.lock([[-.1,3,.42+f*.2],[-.08,2.7,.56+f*.2],[-.05,2.35,.6+f*.2]],.09,.02,[0,0,1],4,{sh:()=>1,root:.8})),{color:'#c98f4a',slot:'belt',mat:'Fabric',group:grp('dress')})}
  // apron: shirtsleeves, braces and a big working apron
  P('apron_'+fit,'Chest',merge(torso(1.2,.01),L.S(L.ring((q,t)=>{const y=4.24+t*.13;return[.235-.03*t+.03*ss(.4,0,abs(q)),.235-.02*t,y-.05*ss(.35,0,abs(q)),0,.02]}),14,2,{closed:true})),FAB('outfit','#c9b48c',{group:grp('apron')}));
  P('apron_bib_'+fit,'Chest',merge(L.cloth((u,v)=>{const y=lerp(2.9,4.02,v),w=lerp(.95,.55,ss(0,1,v)),q=lerp(-w,w,u);const p=front(q,y,.05);return p},10,6,{from:[0,3.4,0],t:.03,ku:2,kv:2}),...[-1,1].map(s=>L.pipe([front(s*.5,3.98,.05),front(s*.7,4.2,.05),[s*.3,4.34,.05],[s*.12,4.24,.32]],.035,8,5)),belt(2.93,3.03,.055),put(new T.BoxGeometry(.42,.24,.03),...front(0,3.3,.065))),FAB('vest','#6f4a2f',{group:grp('apron'),mat:'Leather'}));
  P('apron_skirt_'+fit,'SkirtFR',L.panel(-1.05,1.05,wp({hem:1.05,w:.6,d:.6}),(q,v)=>.03*v*sin(q*7+1),{nu:14,nv:6,amp:.03}),FAB('vest','#6f4a2f',{group:grp('apron'),mat:'Leather'}));
  // traveller: quilted jerkin, cross strap with a buckle, patched tunic skirt
  {const quilt=(q,y)=>.018*abs(sin(q*7+y*5.5))**.6*abs(sin(q*7-y*5.5))**.6;P('traveller_'+fit,'Chest',merge(L.S(L.ring((q,t)=>{const y=lerp(2.74,4.34,t),w=quilt(q,y)+.02+.03*exp(-(((y-4.24)/.09)**2));return[W(y)+bel(y,q)+w,D(y)+bel(y,q)*1.15+w,y]}),34,16,{closed:true,ao:(u,t)=>.72+15*quilt(u*2*PI-PI,lerp(2.74,4.34,t))})),FAB('outfit','#5b6b43',{group:grp('traveller'),mat:'Leather'}));
      P('traveller_strap_'+fit,'Chest',merge(L.S((u,v)=>{const a=u*2*PI,w=(v-.5)*.13,y=3.6+.5*sin(a)+w;return front(a,y,.05-.03*abs(v-.5)*2)},24,2,{closed:true,from:[0,3.6,0],ao:(u,v)=>v>.2&&v<.8?1:.7}),belt(2.9,3.06,.05),pouch(.8,2.84),pouch(-.9,2.85)),{color:'#4a2f1d',slot:'belt',mat:'Leather',group:grp('traveller')});
   {const p=front(0,2.98,.07),b=front(.62,3.88,.07);P('traveller_brass_'+fit,'Chest',merge(put(L.buckle(.2,.17,.03),...p),put(L.buckle(.12,.15,.024),...b,0,.6,-.5)),{color:'#d9a648',slot:'metal',mat:'Metal',group:grp('traveller')})}
   skirt({hem:1.75,w:.6,d:.52,amp:.045,nv:5,n:7},'traveller','Fabric','trim','#8a7a55')}
 }
 /* ---- arms ---- the joint line hangs straight down from the shoulder */
 {const D0={color:'#8a6c4e',slot:'outfit',mat:'Fabric'},R0=g=>put(g,SH,SY,0),R1=g=>put(g,SH,EL,0),both=(id,bone,g,o)=>{P(id+'R',bone+'R',g,o);P(id+'L',bone+'L',mirror(g),{...o,tint:.96})};
 both('upper','UpperArm',R0(L.sleeve(.92,curve([[0,.2],[.16,.225],[.45,.205],[.85,.18],[1,.17]]),{up:.11,dome:.2,nu:12,nv:10,vw:0})),D0);
 for(const o of['robe','coat','dress','apron','traveller']){const c={...D0,group:'outfit:'+o};
  if(o=='robe')both('lower_robe','LowerArm',R1(merge(L.sleeve(.45,curve([[0,.19],[1,.185]]),{up:.17,nu:10,nv:4}),L.bell(-.25,-.72,.175,.3,{nu:14,nv:4}))),c);
  if(o=='coat')both('lower_coat','LowerArm',R1(merge(L.sleeve(.6,curve([[0,.19],[1,.165]]),{up:.17,nu:11,nv:6}),L.bell(-.44,-.72,.2,.215,{drop:0,back:0,nu:14,nv:3}),put(ball(.03,.03,.02,6,4),.2,-.55,.05),put(ball(.03,.03,.02,6,4),.2,-.64,.05))),c);
  if(o=='dress')both('lower_dress','LowerArm',R1(merge(L.sleeve(.64,curve([[0,.2],[.3,.16],[1,.135]]),{up:.17,nu:11,nv:6}),L.bell(-.58,-.8,.14,.23,{drop:.06,back:0,nu:16,nv:3}))),c);
  if(o=='apron')both('lower_apron','LowerArm',R1(merge(L.sleeve(.2,()=>.205,{up:.17,nu:11,nv:4}),L.S((u,v)=>{const q=u*2*PI,w=v*2*PI;return[sin(q)*(.17+cos(w)*.05),-.2+sin(w)*.06,cos(q)*(.17+cos(w)*.05)]},12,6,{closed:true,from:[0,-.2,0],ao:(u,v)=>.85}))),c);
  if(o=='traveller')both('lower_traveller','LowerArm',R1(merge(L.sleeve(.62,curve([[0,.19],[1,.16]]),{up:.17,nu:11,nv:7,fold:.07}),L.bell(-.56,-.74,.17,.185,{drop:0,back:0,nu:12,nv:2}))),{...c,slot:'trim',color:'#8a7a55'})}
 both('forearm','LowerArm',R1(L.sleeve(.8,curve([[0,.15],[.35,.148],[1,.088]]),{up:-.12,fold:.0,nu:10,nv:6})),{...SKIN,slot:'hand',group:'outfit:apron'});
 both('bracer','LowerArm',R1(L.sleeve(.63,()=>.19,{up:-.22,fold:.03,nf:30,nu:11,nv:4})),{color:'#4a2f1d',slot:'belt',mat:'Leather',group:'outfit:traveller'});
 const h=(g)=>put(g,SH,WR,0);both('hand','Hand',h(L.HAND.palm({k:HK})),{...SKIN,slot:'hand'});both('fingers','Fingers',h(L.HAND.fingers({k:HK})),{...SKIN,slot:'hand'});
 // tells: a sixth finger and joints too long; gloves; the hooked-V mark
 both('fingers_wrong','Fingers',h(L.HAND.fingers({k:HK*1.04,len:1.55,count:6,thin:.92,knob:1.8})),{...SKIN,slot:'hand',tint:.93,group:'fingers:wrong'});
 both('glove_cuff','Hand',h(L.bell(.16,-.1,.15,.135,{drop:0,back:0,nu:12,nv:2})),{color:'#2c2a33',slot:'glove',mat:'Leather',group:'glove:on'});
 P('mark','HandL',mirror(h(merge(L.pipe([[.1,-.02,-.07],[.108,-.16,-.01],[.1,-.03,.045],[.09,.03,.07],[.1,.05,.1]],t=>.014*(1-.5*t),10,4)))),{color:'#7a4b9c',mat:'Neon',group:'mark:on'})}
 /* ---- legs ---- */
 {const both=(id,bone,g,o)=>{P(id+'R',bone+'R',g,o);P(id+'L',bone+'L',mirror(g),{...o})},c={color:'#4d4338',slot:'legs',mat:'Fabric'};for(const o of['coat','apron','traveller']){both('thigh_'+o,'Thigh',put(L.leg(.17,-1.32,.235,.17),.25,2.62,0),{...c,group:'outfit:'+o});both('shin_'+o,'Shin',put(L.leg(.15,-.72,.175,.15,{nv:5,nu:9}),.25,1.45,0),{...c,group:'outfit:'+o})}
 both('boot','Foot',put(L.boot({h:.92,l:.64,w:.185,toe:.16}),.25,0,0),{color:'#4a3222',slot:'boots',mat:'Leather'})}
 /* ---- cloaks ---- lappets down the front (as on the approved customer), two overlapping gores behind */
 {const yk=(y)=>curve([[2.9,.72],[3.5,.76],[3.95,.8],[4.15,.7],[4.3,.44],[4.42,.25]])(y),cl0=n=>FAB('cloak','#3d6f5a',{group:'cloak:'+n});
 const pr=(hem,w,d,S1=0)=>(v,q)=>{const y=lerp(4.36,hem,v),t=v,r=t<.16?lerp(.3,.83,sqrt(t/.16)):lerp(.83,w,((t-.16)/.84)**1.3);return[r,t<.16?lerp(.34,.5+S1*.07,sqrt(t/.16)):lerp(.5+S1*.07,d,((t-.16)/.84)**.7),y-.06*0]};
 const fold=(n,a)=>(q,v)=>a*ss(.1,.7,v)*(sin(q*n+sin(q*2.3)*1.8+v*.8)*.8+.3*sin(q*n*2.1));
 for(const fit of['slim','stout'])for(const n of['long','short','hood']){const S1=fit=='stout'?1:0,push=(y,q)=>S1*(.1+.24*exp(-(((y-3.05)/.6)**2)));const hem=n=='short'?2.55:n=='hood'?.75:.32,w=n=='short'?.82:.92,d=n=='short'?.66:.86;const nv=n=='short'?6:9;
  const cp0=FAB('cloak','#3d6f5a',{group:`cape:${n}_${fit}`});P('cloak_'+n+'_BR_'+fit,'CloakBR',L.panel(-PI-.16,-1.62,pr(hem,w+S1*.1,d+S1*.05,S1),fold(9,.09),{nu:15,nv,amp:.09,top:true,ku:2.2}),cp0);P('cloak_'+n+'_BL_'+fit,'CloakBL',L.panel(1.62,PI+.16,(v,q)=>{const r=pr(hem,w+S1*.1,d+S1*.05,S1)(v,q);return[r[0]-.015,r[1]-.03,r[2]]},fold(9,.09),{nu:15,nv,amp:.09,top:true,ku:2.2}),{...cp0,tint:.95});
  if(n!='short')for(const[s,q]of sides){const g=L.panel(-1.12,-.36,(v,a)=>{const y=lerp(4.3,n=='hood'?1.2:.55,v);const e=push(y)*ss(.05,.3,v);return[lerp(.34,.66,ss(0,.14,v))+.16*v+e*.7,lerp(.3,.53,ss(0,.2,v))+.24*v+e,y]},(a,v)=>.045*ss(.05,.5,v)*sin(a*13+v*1.5),{nu:9,nv,amp:.05,top:true,ku:2});P('cloak_'+n+'_F'+q+'_'+fit,'CloakF'+q,s>0?g:mirror(g),{...cp0,tint:.98})}
  if(S1)continue;// the rolled collar with the hood lying on the back
  const roll=(R0,y,r0,bk)=>L.S((u,v)=>{const q=u*2*PI-PI,w=v*2*PI,b=ss(.2,-1,cos(q)),r=r0+bk*b+.022*sin(q*7+R0*20)+.012*sin(q*13);return[-sin(q)*(R0+cos(w)*r)*1.18,y+b*.12-.09*ss(.1,1,cos(q))+sin(w)*r*.8,-cos(q)*(R0+cos(w)*r)-.03+b*.1]},22,6,{closed:true,from:[0,y,0],ao:(u,v)=>.8+.2*sin((u*2*PI-PI)*7+R0*20)});
  P('cloak_'+n+'_collar','Chest',n=='short'?roll(.34,4.3,.12,.03):merge(roll(.33,4.33,.13,n=='hood'?.12:.06),roll(.43,4.2,.125,n=='hood'?.13:.07)),{...cl0(n),tint:1.05});
  P('cloak_'+n+'_clasp','Chest',merge(put(cyl(.09,.09,.04,12),0,4.02,-.52,PI/2-.25),...(n=='short'?[]:[L.pipe([[-.36,4.12,-.43],[-.18,4.05,-.52],[0,4.03,-.545],[.18,4.05,-.52],[.36,4.12,-.43]],.014,10,4)])),{color:'#d9a648',slot:'metal',mat:'Metal',group:'cloak:'+n});if(n!='short')P('cloak_'+n+'_gem','Chest',put(ball(.045,.045,.035,8,6),0,4.03,-.56),{color:'#8c1f2f',group:'cloak:'+n})}
 // moth-eaten: ragged holes and the culprits
 {const R=rng(3),hole=(q,v)=>{const p=pr(.32,.92,.86)(v,q),r=R.r(.07,.13);const f=fold(9,.09)(q,v)+.02;return put(L.S((u,w)=>{const a=u*2*PI,k=r*w*(1+.25*sin(a*3+q*9)+.12*sin(a*7));return[cos(a)*k,sin(a)*k*1.2,.012*(1-w)]},9,1,{closed:true,out:[0,0,1]}),-sin(q)*(p[0]+f),p[2],-cos(q)*(p[1]+f),0,q-PI,0)};
 P('moth_holesR','CloakBR',merge(hole(-2.0,.5),hole(-2.35,.74),hole(-2.8,.42),hole(-2.55,.6)),{color:'#17130f',group:'moth:on',mat:'Fabric'});P('moth_holesL','CloakBL',merge(hole(1.95,.6),hole(2.3,.4),hole(2.7,.7),hole(2.1,.82)),{color:'#17130f',group:'moth:on',mat:'Fabric'});
 [[.35,3.7,.6],[-.35,3.1,.7],[.3,2.2,.8]].forEach((c,i)=>P('moth'+(i+1),'Moth'+(i+1),put(merge(...[-1,1].map(s=>put(L.S((u,v)=>{const a=lerp(-.3,1.7,u);return[s*v*.13*(cos(a)*1.1),v*.13*sin(a),.02*v]},5,2,{out:[0,0,1]}),0,0,0,0,s*-.35,0)),put(ball(.018,.055,.018,5,4),0,.0,.01)),...c),{color:'#d8cdb4',group:'moth:on',shadow:false}))}}
 /* ---- extras ---- */
 {const X=(n,o)=>({group:'extra:'+n,...o}),e=L.eyeAt(E0.H),br={color:'#d9a648',mat:'Metal',slot:'metal'};const rim=(s,r,t=.012)=>L.S((u,v)=>{const q=u*2*PI,w=v*2*PI;return[s*e.x+cos(q)*(r+cos(w)*t),e.y+sin(q)*(r+cos(w)*t),-.475+sin(w)*t]},16,5,{closed:true,out:[0,0,-1]});
 P('glasses','Head',at(merge(rim(1,.115),rim(-1,.115),L.pipe([[-.04,e.y+.02,-.48],[0,e.y+.05,-.5],[.04,e.y+.02,-.48]],.011,4,4),...[-1,1].map(s=>L.pipe([[s*.265,e.y+.02,-.47],[s*.41,.05,-.2],[s*.43,.04,.03]],.01,5,4)))),X('glasses',br));P('glasses_lens','Head',at(merge(...[-1,1].map(s=>L.S((u,v)=>[s*e.x+cos(u*2*PI)*v*.112,e.y+sin(u*2*PI)*v*.112,-.478-.012*(1-v*v)],12,1,{closed:true,out:[0,0,-1]})))),X('glasses',{color:'#cfe3ee',mat:'Glass',trans:.75,shadow:false}));
 P('monocle','Head',at(merge(rim(1,.12,.015),L.pipe([[.27,.0,-.46],[.36,-.3,-.4],[.3,-.6,-.38],[.2,-.85,-.44]],.008,10,3))),X('monocle',br));P('monocle_lens','Head',at(L.S((u,v)=>[e.x+cos(u*2*PI)*v*.117,e.y+sin(u*2*PI)*v*.117,-.478-.012*(1-v*v)],12,1,{closed:true,out:[0,0,-1]})),X('monocle',{color:'#cfe3ee',mat:'Glass',trans:.75,shadow:false}));
 // scarf: a fat knitted loop with a hanging end
 const kn=(q)=>.018*abs(sin(q*22));P('scarf','Chest',merge(L.S((u,v)=>{const q=u*2*PI-PI,w=v*2*PI,r=.115+kn(q)*.8+.012*sin(q*3);return[-sin(q)*(.27+cos(w)*r)*1.12,4.42+.03*sin(q*2)-.06*cos(q)+sin(w)*r*1.05,-cos(q)*(.29+cos(w)*r)-.03]},34,8,{closed:true,from:[0,4.42,0],ao:(u,v)=>.7+.3*abs(sin((u*2*PI-PI)*22))}),L.lock([[.16,4.4,-.4],[.2,4.1,-.53],[.22,3.75,-.56],[.2,3.4,-.55]],.13,.045,[0,0,-1],8,{sh:()=>1,root:.85,s2:7})),X('scarf',{color:'#a8502c',slot:'trim',mat:'Fabric'}));
 const bag=merge(rbox(.52,.46,.2,.07),put(rbox(.55,.25,.24,.06),0,.13,-.01),put(new T.BoxGeometry(.07,.2,.02),-.13,.0,-.13),put(new T.BoxGeometry(.07,.2,.02),.13,.0,-.13));
 P('satchel','Satchel',put(bag,-.62,2.55,-.02,0,PI/2,.05),X('satchel',{color:'#7a5230',mat:'Leather'}));P('satchel_strap','Chest',L.S((u,v)=>{const a=u*2*PI,w=(v-.5)*.1,y=3.5-.72*sin(a)*.9+w,ww=.6+.05*cos(a);return[-sin(a)*-ww*.98,min(4.25,3.45+.78*sin(a)+w),-cos(a)*(.5)]},24,2,{closed:true,from:[0,3.5,0]}),X('satchel',{color:'#5a3b22',mat:'Leather'}));
 const gx=-(SH-.085*HK),gy=WR-.25*HK;/* things in the left hand, on GripL */
 P('cane','GripL',put(merge(L.pipe([[0,.0,-1.45],[0,0,-.1],[0,.0,.75],[0,-.03,.86],[0,-.16,.92],[0,-.27,.84]].map(p=>[p[0],p[1],p[2]]),t=>.035-.008*(1-t),16,6)),gx,gy,0,PI/2*0+0,0,0),X('cane',{color:'#4a2f1d',mat:'Wood'}));
 {const wv=(q,v)=>.012*sin(q*16+(Math.round(v*10)%2)*PI);P('basket','GripL',put(merge(L.S((u,v)=>{const q=u*2*PI,r=lerp(.24,.36,v)+wv(q,v);return[sin(q)*r*1.2,-.85+v*.4,cos(q)*r]},26,8,{closed:true,ao:(u,v)=>.7+.3*sin(u*2*PI*16+(Math.round(v*10)%2)*PI)}),L.S((u,v)=>{const q=u*2*PI,r=lerp(.34,0.01,v);return[sin(q)*r*1.2,-.5-.0*v,cos(q)*r]},12,1,{closed:true,out:[0,1,0],ao:()=>.35}),L.pipe([[-.4,-.47,0],[-.34,-.1,0],[0,.03,0],[.34,-.1,0],[.4,-.47,0]],.032,10,5)),gx,gy,0,0,PI/2,0),X('basket',{color:'#b98a52',mat:'Wood'}));
 const R=rng(2),g=[];for(let i=0;i<7;i++)g.push(put(ball(.1+R()*.03,.1,.1,8,6),R.r(-.24,.24),-.45+R()*.05,R.r(-.18,.18)));P('basket_apples','GripL',put(merge(...g),gx,gy,0,0,PI/2,0),X('basket',{color:'#a33a2a'}))}
 // the crystal staff (Ambrose). It stands beside the right hand, along the Grip bone's Y
 {const X0=SH-.085*HK,Y0=WR-.25*HK,b=-2.3,p=[];for(let i=0;i<=9;i++){const t=i/9;p.push([.035*sin(t*9),b+t*5.1,.03*sin(t*7+1)])}const g=[L.pipe(p,t=>.052+.008*sin(t*40),20,5,{ao:(u,v)=>.82+.18*sin(u*2*PI*3+v*30)})];for(let j=0;j<4;j++){const c=j*PI/2+.4,q=[];for(let i=0;i<=7;i++){const t=i/7,r=.045+.125*sin(t*PI*.86),a=c+t*1.5;q.push([cos(a)*r,b+5.02+t*.5,sin(a)*r])}g.push(L.pipe(q,t=>.03-.012*t,6,4))}
 P('staff','GripR',put(merge(...g),X0,Y0,0),X('staff',{color:'#5a3a24',mat:'Wood'}));P('staff_crystal','GripR',put(new T.IcosahedronGeometry(.1,0),X0,Y0+b+5.28,0),X('staff',{color:'#ffb648',mat:'Neon',ao:false}));
 /* ---- things people hold while trading: Held attribute ---- */
 const W=(n,o)=>({group:'held:'+n,...o});P('held_wand','GripR',put(lathe([[0,-.23],[.03,-.22],[.025,-.18],[.032,-.06],[.027,.04],[.034,.07],[.02,.1],[.015,.55],[.007,.88],[0,.885]],8),X0,Y0,0,-PI/2+.0),W('wand',{color:'#c79a62',slot:'wand',mat:'Wood'}));
 P('held_papers','GripR',put(merge(L.cloth((u,v)=>[(u-.5)*.55,.16+(v-.5)*.72,.03*sin(u*4)+.02*v],6,5,{t:.012,ku:1,kv:1,lin:.9,out:[0,0,1]}),put(cyl(.05,.05,.02,9),.15,-.08,.03,PI/2)),X0-.02,Y0+.05,-.06,-.5,0,0),W('papers',{color:'#ecdcb4',mat:'SmoothPlastic'}));
 P('held_purse','GripR',put(merge(L.S((u,v)=>{const q=u*2*PI,r=curve([[0,.02],[.25,.15],[.55,.16],[.8,.05],[1,.1]])(v)*(1+.08*sin(q*6)*v);return[sin(q)*r,-.42+v*.42,cos(q)*r]},12,8,{closed:true,ao:(u,v)=>.85+.15*sin(u*12*PI)})),X0,Y0+.02,0),W('purse',{color:'#7c1526',mat:'Leather'}))}}
 // breath / smoke puffs and scorched footprints for the tells
 [1,2,3].forEach(i=>P('puff'+i,'Puff'+i,put(merge(ball(.13,.1,.12,8,6),put(ball(.09,.08,.09,7,5),.1,.05,.02),put(ball(.08,.07,.08,7,5),-.09,.04,-.03)),0,4.7,-.4),{color:'#dfeaf5',slot:'puff',trans:.62,shadow:false,group:'puff:on',ao:false}));
 for(let i=1;i<=4;i++)P('print'+i,'Print'+i,L.S((u,v)=>{const q=u*2*PI,c=cos(q),s=sin(q);return[s*v*.15*(1+.12*sin(q*5+i))*(c<0?.8:1),.03+.015*(1-v),-c*v*.34*(1+.08*sin(q*7+i))-.1]},14,2,{closed:true,out:[0,1,0],ao:(u,v)=>v<.6?.35:1}),{color:'#3a2018',mat:'CrackedLava',shadow:false,group:'prints:on'});
 return m}
