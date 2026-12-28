// The head of the `customer`: skulls, faces, eyes, lips, beards, hair. (Owner: people. Built by people_customer.mjs.)
import {T,sin,cos,PI,abs,min,max,exp,sqrt,lerp,cl,ss,V,rng,curve,merge,put,ball,strands,mirror,cyl,lathe,rbox} from '../lib/kit.mjs';
import * as L from './people_lib.mjs';
export const HEADS={long:{h:.55,w:.385,chin:.08,jaw:.2,gaunt:.05},round:{w:.45,h:.505,cheek:.15,chin:.03,jaw:.1,brow:.08},square:{sq:.42,jaw:.08,w:.415,brow:.14,mouthW:.26,chin:.09,cheek:.06},young:{h:.5,w:.4,brow:.05,bags:0,lines:0,chin:.05,jaw:.26,cheek:.1,sock:.14}};

export default ()=>[]; // built through people_customer.mjs
export function head(X0){const {m,P,at,SKIN,FAB,sides,C,HS,SH,SY,EL,WR,HK}=X0;
 const h0=X0.h0;
 /* ---- heads ---- */
 const heads={};for(const n in HEADS){const M=heads[n]=L.head(HEADS[n]);P('head_'+n,'Head',at(L.skull(M,{neck:n=='young'?.155:.175})),{...SKIN,group:'head:'+n});P('jaw_'+n,'Jaw',at(L.jaw(M)),{...SKIN,group:'head:'+n})}
 // nose and cheeks sit on their own skull shape: derived group face = head_nose
 for(const n in L.NOSES)for(const h in heads)P(`nose_${h}_${n}`,'Head',at(L.nose(heads[h],{kind:n,cheekR:h=='round'?1.12:h=='square'?.9:1,bend:n=='hook'?.05:0})),{color:"#e3b08f",slot:"blush",group:`face:${h}_${n}`});
 const E0=h0;L.eyes(m,E0,C,{s:HS});
 const BR={bushy:{r:.042,shag:1,arch:.07,y:.37},soft:{r:.028,arch:.085,y:.36,shag:.2},thin:{r:.018,arch:.12,y:.37,n:7,shag:.1},heavy:{r:.05,arch:.03,y:.34,shag:.5,x0:.09,x1:.68}};
 for(const n in BR)for(const[s,q]of sides)P(`brow${q}_${n}`,'Brow'+q,at(L.brow(E0,s,BR[n],3+s)),{color:'#6b4a30',slot:'hair',tint:.86,group:'brow:'+n});
 for(const n in HEADS){const M=heads[n],x=n=='long'?'':'_'+n;for(const[s,q]of sides)P('lip'+q+x,'Mouth'+q,at(L.lip(M,s)),{color:'#c98672',slot:'lips',group:'lips:bare'+x});P('lip_low'+x,'Jaw',at(L.lipLow(M)),{color:'#c98672',slot:'lips',group:'head:'+n})}
 // WrongEyes: the pupil is a tall slit
 for(const[s,q]of sides)P('slit'+q,'Eye'+q,at(L.S((u,v)=>{const e=L.eyeAt(E0.H),a=u*2*PI,r=e.r*1.055,x=sin(a)*.17*v*(1-.35*abs(cos(a))),y=cos(a)*.5*v;return[s*e.x+x*r,e.y+y*r,e.z-sqrt(max(0,1-x*x-y*y))*r]},12,2,{closed:true,out:[0,0,-1],ao:()=>1})),{color:'#08060a',group:'slit:on',shadow:false});
 /* ---- beards: one sculpted sheet of combed locks (deep grooves, ragged tips) with loose strands on top; split in two so the tip can swing ---- */
 {const M=heads.long,A=1.34;
 // X -1..1 round the jaw from ear to ear, v 0 at the skin .. 1 at the tip. o: len, side (length at the ears), nar (how much it gathers), n locks
 const sheet=o=>(X,v,off=0)=>{const ax=abs(X),top=lerp(-.57,.02,ss(.3,1,ax))+.05*exp(-((X/.16)**2)),p=M.P(...M.dir(X*A,Math.asin(cl(top,-.95,.95))),0),n=o.n||7,ph=X*n*PI+sin(v*3+X*2)*.55,g=abs(cos(ph))**.55,yT=-.5-o.len*(1-ax**1.7*(1-o.side))-.07*g,w=1-o.nar*v**1.3*(1-.2*ax),bul=sin(min(1,v*1.02)**.62*PI)*(o.fat||.13)+.02,th=bul*(.55+.45*g)+off,d=lerp(1,.35,ss(0,.8,v)*ax),nx=sin(X*A),nz=cos(X*A);
   return[p[0]*w*(1+.05*v)+nx*th*.8+.012*sin(v*7+X*9)*v,lerp(p[1],yT,v**.92),lerp(p[2],lerp(p[2],-.42,ss(.1,.75,v)),.8)-nz*th-.07*v*(1-ax)]};
 const mass=(o,v0,v1,nu,nv,x=1)=>{const f=sheet(o),n=o.n||7;return L.cloth((u,t)=>f((u*2-1)*x,lerp(v0,v1,t)),nu,nv,{out:[0,0,-1],t:.16,k:3,ku:2,kv:2,lin:.45,topOpen:v0==0,ao:(u,t)=>{const X=(u*2-1)*x,v=lerp(v0,v1,t);return lerp(.5,1,abs(cos(X*n*PI+sin(v*3+X*2)*.55))**.8)*lerp(.7,1,ss(0,.55,v))}})};
 const wisps=(o,n,v0,v1,r,seed=11,sp=1)=>{const R=rng(seed),f=sheet(o),l=[];for(let i=0;i<n;i++){const X=((i+.5)/n*2-1)*sp+R.r(-.05,.05),a=R.r(v0,lerp(v0,v1,.45)),b=min(v1+.12,a+R.r(.4,.62)),j=R.r(-.05,.05);l.push({pts:[0,1,2,3].map(k=>f(X+j*k*.5,lerp(a,b,k/3),.012+.03*sin(k/3*PI)+(k==3?.015:0))),r:r*R.r(.7,1.15),c:R.r(.8,1)})}return strands(l,4,3)};
 const B=(id,bone,g,n)=>P(id,bone,at(g),{color:'#a07a55',slot:'beard',group:'beard:'+n}),LO={len:.52,side:.42,nar:.3,n:6.5,fat:.15},SO={len:.2,side:.35,nar:.22,n:7.5,fat:.09},BO={len:.34,side:.18,nar:.72,n:6.5,fat:.1};
 B('beard_long1','Beard1',merge(mass(LO,0,.64,30,7),wisps(LO,26,0,.6,.017)),'long');B('beard_long2','Beard2',merge(mass(LO,.5,1,24,5,.8),wisps(LO,20,.5,1,.018,5,.72)),'long');
 B('beard_short1','Beard1',merge(mass(SO,0,1,30,7),wisps(SO,26,0,1,.02)),'short');B('beard_braided1','Beard1',merge(mass(BO,0,1,30,7),wisps(BO,22,0,1,.02)),'braided');
 {const g=[];g.push(L.plait([[0,-.6,-.46],[0,-.85,-.53],[0,-1.08,-.565],[0,-1.31,-.58]],.05,.06,2.6));g.push(strands([0,1,2,3,4,5].map(i=>({pts:[[0,-1.3,-.58],[sin(i)*.05,-1.42,-.58+cos(i)*.03],[sin(i)*.07,-1.52,-.56+cos(i)*.04]],r:.03,c:.9})),2,3));
 B('beard_braided2','Beard2',merge(...g),'braided');P('beard_ring','Beard2',at(put(cyl(.075,.075,.09,9),0,-1.3,-.58)),{color:'#d9a648',slot:'metal',mat:'Metal',group:'beard:braided'})}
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
 {const R=rng(4),SHP=q=>(q<.2?.6+q*2:1)*sqrt(max(0,1-q**3)),g=[cape(.62,-.42,{off:.05,side:-.12,nu:44,nv:8,n:30,groove:.016})],t=[];for(let r=0;r<3;r++)for(let i=0;i<16-r*2;i++){const n=16-r*2,a=((i+.5*(r%2))/(n-1)*2-1)*(1.45-.15*r)+.05;t.push(lk(R,a*.6-.5,1.42-r*.06,0,a*.4+.62+R.r(-.1,.1),-.8+r*.13-R()*.12-abs(a)*.1,.07+r*.03+R()*.03,.05,{end:.015,th:.024,sh:SHP}))}
 for(const s of[-1,1])for(let r=0;r<3;r++)for(let i=0;i<7;i++)g.push(lk(R,s*(1.2+i*.27+r*.12),.62-r*.26-i*.03,0,s*.34,-.55,.03,.042,{th:.02,sh:SHP}));P('hair_short','Head',at(merge(...g)),HO('short'));P('hairtop_short','Head',at(merge(...t)),TO('short'))}
 // swept: a proud quiff
 {const R=rng(8),g=[cape(.7,-.5,{off:.06,side:-.3,nv:6,n:22})],t=[];for(let i=0;i<8;i++){const x=(i/7*2-1);t.push(L.lock([root(x*.75,.72,.0),root(x*.7+.06,.86,.15),root(x*.6+.2,1.1,.24-abs(x)*.05),root(x*.5+.75,1.35,.15),root(x*.8+2,1.2,.04)],.095,.05,[0,1,-.4],6,{c:R.r(.84,1),root:.6}))}
 for(const s of[-1,1])for(let i=0;i<4;i++)g.push(lk(R,s*(1.2+i*.3),.35-i*.08,0,s*.55,-.3,.05,.075));P('hair_swept','Head',at(merge(...g)),HO('swept'));P('hairtop_swept','Head',at(merge(...t)),TO('swept'))}
 // curly: a dark cap buried under snail curls of three sizes, each a tapering rope wound out from the skull
 {const R=rng(6),g=[cape(.72,-.55,{off:.05,nv:5,nu:24})],t=[];let R1=1;const curl=(a,p,r,th,turns=1.35)=>{const c1=R1,d=M.dir(a,p),q=M.P(d[0],d[1],d[2],.05),n=V(d[0]*.9,d[1],-d[2]*.9).normalize(),e=V(0,1,0).addScaledVector(n,-n.y).normalize(),f=V(0,0,0).crossVectors(n,e),s=R()<.5?-1:1,w0=R.r(0,6),k=[];for(let i=0;i<=8;i++){const t=i/8,w=w0+s*t*turns*2*PI,rr=r*lerp(1,.22,t),h=lerp(-.01,.085,t);k.push([q[0]+(e.x*cos(w)+f.x*sin(w))*rr+n.x*h,q[1]+(e.y*cos(w)+f.y*sin(w))*rr+n.y*h,q[2]+(e.z*cos(w)+f.z*sin(w))*rr+n.z*h])}return L.pipe(k,v=>th*(v<.12?.35+v*5.4:1)*(1-.35*v)*(v>.94?.4:1),11,4,{ao:(u,v)=>c1*(.62+.3*v+.1*sin(u*2*PI))})};
 const fill=(L0,n,lo,hi,amin,r0,r1)=>{for(let i=0;i<n;i++){const y=lerp(sin(lo),sin(hi),(i+.5)/n),a=((i*2.39996)%(2*PI))-PI;if(abs(a)<amin)continue;R1=R.r(.82,1.05);const r=R.r(r0,r1);L0.push(curl(a+R.r(-.06,.06),Math.asin(y),r,r*.44))}};
 fill(g,52,-.62,.62,1.3,.085,.12);fill(t,30,.72,1.5,-1,.09,.135);for(let i=0;i<6;i++){R1=1;t.push(curl((i/5*2-1)*1.0,.74+.05*(i%2),.095,.045))}
 P('hair_curly','Head',at(merge(...g)),HO('curly'));P('hairtop_curly','Head',at(merge(...t)),TO('curly'))}
 // long: curtains past the shoulders, on a bone that lags
 {const R=rng(9),g=[],bk=[cape(.8,-.3,{off:.06,nv:5,nu:20,n:20})];for(const s of[-1,1])for(let i=0;i<9;i++){const a=s*lerp(1.28,3.1,(i+.5)/9),p=R.r(-.05,.45),q=root(a,p,.02),l=R.r(.62,.95),w=R.r(0,6);g.push(L.lock([q,[q[0]*1.17,q[1]-l*.3,q[2]*1.12+.03],[q[0]*1.24+sin(w)*.03,q[1]-l*.7,q[2]*1.12+.05],[q[0]*1.12+sin(w+1)*.05,q[1]-l,q[2]*1.05+.06+cos(w)*.04]],.1,.036,out(q),4,{c:R.r(.75,1),root:.5}))}
 g.push(L.S((u,v)=>{const a=lerp(1.35,2*PI-1.35,u),q=root(a,lerp(.62,-.2,v),.03);return[q[0]*lerp(1,1.08,v),lerp(.33,-.62,v),q[2]*lerp(1,1.05,v)+.03]},14,4,{from:[0,-.2,0],ao:(u,v)=>.6+.2*sin(u*60)}));
 P('hair_long','HairB',at(merge(...g)),HO('long'));const t=bk;for(const s of[-1,1])for(let i=0;i<5;i++)t.push(L.lock([root(s*.05,.78+i*.13,.03),root(s*(.5),.8+i*.1,.09),root(s*1.05,.62+i*.05,.08),root(s*(1.4+i*.05),.2,.05)],.1,.04,[s*.4,.9,-.3],5,{c:R.r(.8,1)}));P('hairtop_long','Head',at(merge(...t)),TO('long'))}
 // bun: drawn back, with escaping wisps
 {const R=rng(12),g=[cape(.72,-.5,{off:.06,nv:7,n:26,groove:.016})],t=[];g.push(put(L.S((u,v)=>{const q=u*2*PI,w=(v-.5)*PI,r=.2*(1+.1*sin(q*3+v*9));return[cos(w)*sin(q)*r,sin(w)*r*.9,cos(w)*cos(q)*r*.85]},12,8,{closed:true,ao:(u,v)=>.7+.3*sin(u*6*PI+v*9)}),0,.02,.62));for(const s of[-1,1]){g.push(L.lock([root(s*1.25,.45,.04),[s*.46,.1,-.13],[s*.47,-.16,-.12],[s*.43,-.36,-.15]],.035,.02,[s,0,-.4],5));}
 for(const s of[-1,1])for(let i=0;i<4;i++)t.push(L.lock([root(s*.08,.74+i*.12,.03),root(s*(.75),.72+i*.15,.09),root(s*1.7,.62+i*.1,.07),root(s*2.7,.35,.04)],.1,.035,[s*.6,.7,-.1],5,{c:R.r(.84,1)}));P('hair_bun','Head',at(merge(...g)),HO('bun'));P('hairtop_bun','Head',at(merge(...t)),TO('bun'))}
 // braids: two plaits over the shoulders
 {const R=rng(14),g=[cape(.74,-.45,{off:.06,nv:6,n:22})],b=[],t=[];for(const s of[-1,1]){b.push(L.plait([[s*.43,-.12,-.02],[s*.46,-.35,-.12],[s*.44,-.65,-.24],[s*.43,-.88,-.29],[s*.43,-1.08,-.3]],.058,.066,3.2));b.push(put(cyl(.06,.06,.05,8),s*.43,-1.08,-.3));b.push(L.lock([[s*.43,-1.08,-.3],[s*.44,-1.2,-.32],[s*.42,-1.3,-.3]],.06,.05,[0,0,-1],3))}
 for(const s of[-1,1])for(let i=0;i<4;i++)t.push(L.lock([root(s*.03,.8+i*.13,.03),root(s*.6,.75+i*.12,.09),root(s*1.25,.45+i*.1,.07),[s*.42,-.12,-.1+i*.05]],.1,.04,[s*.6,.7,-.2],5,{c:R.r(.84,1)}));P('hair_braids','Head',at(merge(...g)),HO('braids'));P('hair_braids2','HairB',at(merge(...b)),HO('braids'));P('hairtop_braids','Head',at(merge(...t)),TO('braids'))}
 // wild: as if struck by lightning
 {const R=rng(21),g=[cape(.75,-.5,{off:.06,nv:5})],t=[];const sp=(a,p,l)=>{const q=root(a,p,.02),d=M.dir(a,p),n=[d[0]*.9,d[1]*.8+.55,-d[2]*.7+.3],j=()=>R.r(-.09,.09);return L.lock([q,[q[0]+n[0]*l*.35,q[1]+n[1]*l*.35,q[2]+n[2]*l*.35],[q[0]+n[0]*l*.7+j(),q[1]+n[1]*l*.62+j(),q[2]+n[2]*l*.7+j()],[q[0]+n[0]*l+j(),q[1]+n[1]*l*.75+j(),q[2]+n[2]*l+j()]],.12,.055,[-d[0]*.3,.6,-1],4,{c:R.r(.8,1)})};
 for(const s of[-1,1])for(let i=0;i<9;i++)g.push(sp(s*lerp(1.3,3,(i%5)/4.5),i<5?.15:-.25,R.r(.26,.4)));for(let i=0;i<15;i++)t.push(sp(i*2.4,i<9?.8+R()*.15:1.2,R.r(.28,.46)));P('hair_wild','Head',at(merge(...g)),HO('wild'));P('hairtop_wild','Head',at(merge(...t)),TO('wild'))}
 // fringe: bald on top, tufts round the ears
 {const R=rng(31),g=[];for(const s of[-1,1])for(let i=0;i<13;i++){const a=s*lerp(1.3,3.12,(i+.5)/13),p=R.r(0,.3);g.push(lk(R,a,p,0,s*.1,-.42,.09,.09,{end:.05}))}g.push(L.S((u,v)=>root(lerp(1.35,2*PI-1.35,u),lerp(-.4,.32,v),lerp(-.02,.045,sin(v*PI))),16,3,{from:[0,0,0],ao:()=>.6}));P('hair_fringe','Head',at(merge(...g)),HO('fringe'))}}
}
