// FINE WANDS: the close-up version of each wand, shown on the maker's board when a player selects or inspects one. Owner: away team (shop look).
// wand_<letter>_fine matches wand_<letter> in props_wands.mjs (same axis, grip at the origin, pommel z +0.42, tip z -2.78, bone Tip, slots wood / core / metal)
// and keeps its character, but is turned, cut and inlaid at about five times the detail: every bead is round, every groove has a shadow, the grain is in the shape itself.
import {C,T,V,J,sh,lat,lathe,tor,pin,ball,put,rod,limb,surf,flat,twoSided,deform,bake,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,TAU,n2,fbm,profile,rings,figure,turn,cap,bow,tone} from './_still.mjs';
const up=g=>put(g,0,0,0,-PI/2,0,0),A=-.42,B=2.78;
// regular polygon as a radius multiplier (1 at the corners): n sides, turned by ph
export const poly=(n,q,ph=0)=>{const w=TAU/n,a=(((q+ph)%w)+w)%w-w/2;return cos(w/2)/cos(a)};
// o: prof [[r,y]..], cuts [[y,depth,width]..] incised lines, split = y where the handle piece ends, knots [[y,q,size]..], fig {..} grain, bend [ax,az,kink] or fx/fz,
//    warp(y,q,r) extra radius multiplier, tint(y,q,r) extra shade, seg, nh/ns ring counts, flat = faceted handle, metal/core/extra builders
export function fine(k,name,o){const R=rng(o.seed||5),p0=profile(o.prof),cuts=o.cuts||[],knots=o.knots||[];
 const r=y=>{let v=p0(y);for(const[cy,d,w]of cuts)v*=1-d*exp(-(((y-cy)/w)**2));return v};
 const warp=(y,q)=>{const pr=p0(y);let w=1+(o.oval??.025)*cos(2*q+y*.7)-(o.groove??.016)*figure(pr*cos(q),y,pr*sin(q),o.fig)*ss(.02,.05,pr);for(const[ky,kq,ks]of knots){const dq=Math.atan2(sin(q-kq),cos(q-kq))*p0(ky),d=hypot(dq,y-ky)/ks;w+=.16*exp(-d*d)-.1*exp(-d*d*9)}return o.warp?w*o.warp(y,q,pr):w};
 const[bx_,bz_,kk]=o.bend||[.02,.012,.012],fx=o.fx||(y=>bx_*sin((y-A)/(B-A)*PI*1.15)+kk*ss(1.5,2.7,y)),fz=o.fz||(y=>bz_*sin((y-A)/(B-A)*PI*.8+.6));
 const rs=y=>{let s=0;for(let i=-4;i<=4;i++)s+=p0(y+i*.012);return s/9};
 const shade=(x,y,z)=>{const xx=x-fx(y),zz=z-fz(y),q=Math.atan2(zz,xx),rr=hypot(xx,zz);let m=lerp(1.06,o.contrast??.6,figure(xx,y,zz,o.fig));
   m*=lerp(.42,1,cl(1-(rs(y)-rr)/.022));m*=lerp(.9,1.05,fbm(y*3+2,q*1.3,2));
   for(const[ky,kq,ks]of knots){const dq=Math.atan2(sin(q-kq),cos(q-kq))*p0(ky),d=hypot(dq,y-ky)/ks;m*=lerp(1,.45+.3*sin(d*16),exp(-d*d*1.4))}return o.tint?m*o.tint(y,q,rr):m};
 const bowed=g=>bow(g,fx,fz),seg=o.seg||36,part=(y0,y1,n,sg)=>bowed(turn(r,o.even&&y0<0?[...rings(r,y0,y1,floor(n*.42)),...Array.from({length:Math.ceil(n*.58)},(_,i)=>lerp(-.215,.345,i/(n*.58)))].sort((a,b)=>a-b).filter((v,i,l)=>!i||v-l[i-1]>1e-4):rings(r,y0,y1,n),sg,warp)); // even: carving in the grip needs rings where the outline has none
 const E=o.end||B,m=k.model(name,{height:3.2,pack:'wandfine'}).bone('Root',null,[0,0,0]).bone('Tip','Root',o.tip?[o.tip[0],o.tip[2],-o.tip[1]]:[fx(B),fz(B),-B]);const sp=o.split||.62;
 const hand=tone(part(A,sp,o.nh||106,seg),shade);
 m.piece('wood','Root',up(J(o.flat?flat(hand):hand)),{color:o.wood,slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});
 const shaftG=tone(part(sp,E,o.ns||52,o.seg2||32),shade);
 m.piece('shaft','Root',up(J(o.flatShaft?flat(shaftG):shaftG)),{color:o.wood,slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});
 const at=(g,y)=>put(g,fx(y),0,fz(y)),ctx={r,p0,at,R,up,bowed,fx,fz,rad:(y,q)=>r(y)*warp(y,q)};
 if(o.metal)m.piece('metal','Root',up(J(o.metal(ctx))),{color:o.metalColor||C.brass,slot:'metal',mat:o.metalMat||'Metal',shape:'Cylinder',shadow:false,refl:o.metalMat?0:.15});
 if(o.core)m.piece('core','Root',up(J(o.core(ctx))),{color:o.coreColor||'#ffdf9a',slot:'core',mat:'Neon',shape:'Ball',shadow:false,ao:false});
 if(o.extra)o.extra(m,ctx);
 return bake(m,{floor:false,k:.5,res:110,reach:5})}
export const band=(c,y,t=.006,lift=.6)=>c.at(put(tor(c.r(y)+t*lift,t,40,5),0,y,0,PI/2,0,0),y);
// a thread wound on the surface from y0 to y1 (follows facets and swellings)
export const wind=(c,y0,y1,turns,thick,ph=0,lift=.6,rs=5)=>{const n=Math.ceil(turns*14)+2;return c.bowed(limb(Array.from({length:n},(_,i)=>{const t=i/(n-1),y=lerp(y0,y1,t),q=t*turns*TAU+ph,R=c.rad(y,q)+thick*lift;return[cos(q)*R,y,sin(q)*R]}),()=>thick,n-1,rs))};
// a line let into the surface along the wand at angle q (optionally spiralling)
// a point on (or out from) the bent surface at height y and angle q
export const onS=(c,y,q,out=0)=>{const R=c.rad(y,q)+out;return[cos(q)*R+c.fx(y),y,sin(q)*R+c.fz(y)]};
export const seam=(c,y0,y1,q0,thick,twist=0,n=40)=>c.bowed(limb(Array.from({length:n},(_,i)=>{const t=i/(n-1),y=lerp(y0,y1,t),q=q0+twist*t,R=c.rad(y,q)+thick*.15;return[cos(q)*R,y,sin(q)*R]}),t=>thick*sin(cl(t*1.02)*PI)**.35,n,4));
export default k=>{const out=[];
 // f — acorn knuckles (yew). An acorn for a pommel, its cup knobbled; then the wood swells and pinches like finger joints, a silver ferrule in every waist.
 out.push(fine(k,'wand_f_fine',{seed:6,wood:'#4c3a33',contrast:.4,fig:{f:17,px:.3,pz:.1,lean:.06,wob:1.5,seed:4},metalColor:C.silver,coreColor:'#bcd8ff',
  prof:[[0,A],[.012,A+.002],[.022,A+.012],[.064,A+.05],[.09,A+.11],[.094,A+.15],[.095,A+.158],[.113,A+.166],[.116,A+.2],[.102,A+.236],[.072,A+.258],[.05,A+.268],[.05,A+.276],[.086,A+.29],[.091,A+.304],[.061,A+.32],
   [.062,-.08],[.074,-.03],[.087,.06],[.09,.16],[.081,.26],[.067,.33],[.061,.345],[.093,.366],[.097,.386],[.066,.406],[.064,.416],[.082,.431],[.084,.446],[.06,.461],
   [.057,.472],[.1,.5],[.105,.516],[.072,.542],[.059,.6],[.0555,.7],[.052,1.0],[.046,1.5],[.038,2.0],[.03,2.5],[.024,2.72],[.018,2.765],[.004,B]],
  cuts:[[-.02,.09,.0035],[.0,.09,.0035],[.02,.09,.0035],[.2,.07,.003],[.215,.07,.003],[.72,.08,.003],[.74,.08,.003],[2.62,.1,.004]],knots:[[1.34,1.1,.05],[1.92,-2.0,.03]],
  warp:(y,q)=>{const c=ss(A+.16,A+.175,y)*ss(A+.262,A+.24,y);return 1+.07*c*max(0,sin(q*9+(y-A)*170)*sin(q*9-(y-A)*170))},
  tint:(y,q)=>lerp(1,.72,ss(A+.16,A+.175,y)*ss(A+.262,A+.24,y)),
  metal:c=>[band(c,.353),band(c,.467),band(c,A+.272,.005),band(c,-.094,.005)],
  core:c=>Array.from({length:18},(_,i)=>{const a=i/18*TAU,y=.509,rr=c.r(y)+.0005;return c.at(put(ball(.003,.003,.003,6,4),cos(a)*rr,y,sin(a)*rr),y)})}));
 // g — the duellist (walking heartwood). Eight-sided grip bound in twinned gold wire, a faceted nut for a pommel, a small swept guard, then a needle with one bright fuller.
 {const oct=(y,q)=>{const k8=ss(A+.03,A+.06,y)*ss(.375,.345,y);return lerp(1,poly(8,q,.2*ss(-.3,.3,y))/cos(PI/8)*.96,k8)};
  out.push(fine(k,'wand_g_fine',{seed:9,wood:'#3a2a28',contrast:.5,oval:.008,groove:.008,fig:{f:22,px:.25,pz:.05,lean:.03,wob:.8,seed:11},metalColor:C.gold,coreColor:'#ffd37a',seg:40,nh:96,ns:60,seg2:30,split:.5,bend:[.006,.004,.004],
   prof:[[0,A],[.03,A],[.06,A+.012],[.078,A+.04],[.08,A+.085],[.07,A+.112],[.05,A+.126],[.047,A+.14],[.062,A+.15],[.064,A+.162],[.058,A+.172],
    [.066,-.2],[.074,-.08],[.078,.04],[.076,.16],[.068,.27],[.062,.33],[.06,.345],[.058,.352],[.07,.357],[.071,.372],[.06,.378],
    [.05,.39],[.046,.42],[.05,.44],[.058,.455],[.043,.47],[.038,.5],[.037,.6],[.035,1.0],[.031,1.5],[.025,2.0],[.018,2.5],[.013,2.7],[.009,2.76],[.002,B]],
   cuts:[[A+.062,.06,.003],[.405,.1,.003],[.43,.1,.003],[2.55,.12,.004],[2.575,.12,.004]],
   warp:(y,q,pr)=>oct(y,q)*(1-.2*ss(.52,.62,y)*ss(2.45,2.3,y)*exp(-((Math.atan2(sin(q-1.2),cos(q-1.2))/.33)**2))),
   metal:c=>{const g=[];for(const ph of[0,.13])g.push(wind(c,-.21,.3,19,.005,ph*TAU,.5,5));g.push(band(c,-.222,.007),band(c,.312,.007),band(c,A+.133,.005));
    // guard: an oval shell and two arms, one swept toward the point, one curling back over the knuckles
    g.push(c.at(put(deform(ball(.14,.012,.1,22,6),(x,y,z)=>[x,y+.02*(x/.14)**2-.012*abs(z/.1),z]),0,.365,0,0,.35,0),.365));
    g.push(c.at(limb([[.1,.365,.03],[.17,.37,.05],[.2,.42,.06],[.185,.47,.055],[.16,.475,.05]],t=>lerp(.016,.007,t)*(t>.93?1.5:1),20,7),.365));
    g.push(c.at(limb([[-.1,.365,-.03],[-.17,.355,-.05],[-.2,.29,-.06],[-.19,.22,-.05],[-.165,.2,-.045]],t=>lerp(.016,.007,t)*(t>.93?1.5:1),20,7),.365));
    g.push(c.at(put(flat(ball(.018,.012,.018,8,3)),0,A-.004,0),A),band(c,2.73,.004,.4));return g},
   core:c=>[seam(c,.56,2.42,1.2,.0048,0,60)]}))}
 // c — it was a chair leg until Tuesday (fallen oak). The square block where the seat rails went, a mortise still in it and a peg; vase, reel and ring; a ball foot for a tip; one bent nail.
 {const blk=(y)=>ss(A+.01,A+.03,y)*ss(-.1,-.125,y),sq=(y,q)=>lerp(1,min(1.27,poly(4,q,PI/4)/cos(PI/4)),blk(y));
  out.push(fine(k,'wand_c_fine',{seed:3,wood:'#8a5a36',contrast:.45,oval:.012,groove:.02,fig:{f:15,px:.4,pz:.15,lean:.03,wob:1.9,seed:21},metalColor:'#5b5c62',coreColor:'#ffdf9a',seg:36,nh:104,ns:56,seg2:32,split:.78,bend:[.012,.02,.0],
   prof:[[0,A-.02],[.09,A-.02],[.103,A-.005],[.105,A+.02],[.105,-.13],[.1,-.115],[.07,-.095],[.062,-.07],[.066,-.05],[.1,-.03],[.104,-.01],[.07,.01],[.064,.03],
    [.08,.07],[.118,.16],[.128,.26],[.115,.36],[.085,.44],[.066,.5],[.06,.53],[.064,.55],[.094,.57],[.097,.59],[.066,.61],[.062,.63],[.084,.655],[.086,.675],[.066,.7],
    [.07,.8],[.074,1.1],[.072,1.5],[.064,1.9],[.056,2.2],[.05,2.38],[.046,2.44],[.05,2.46],[.068,2.48],[.07,2.5],[.05,2.52],[.044,2.55],[.05,2.6],[.062,2.67],[.058,2.73],[.035,2.77],[.004,B]],
   cuts:[[.2,.05,.003],[.23,.05,.003],[1.0,.06,.003],[1.03,.06,.003],[1.06,.06,.003],[2.0,.06,.003]],knots:[[1.36,.6,.06]],
   warp:(y,q)=>sq(y,q)*(1+.004*sin(y*260)*ss(.7,.8,y)),
   metal:c=>{const y=.92,q=2.2,R=c.r(y),p=[cos(q)*R,y,sin(q)*R],e=[cos(q)*(R+.07),y+.02,sin(q)*(R+.07)],h=[cos(q)*(R+.075)+.03,y+.055,sin(q)*(R+.075)];return[c.at(rod(p,e,.008,6),y),c.at(rod(e,h,.008,6,.011),y),c.at(put(flat(ball(.017,.006,.017,7,3)),h[0],h[1],h[2],.6,0,.5),y)]},
   extra:(m,c)=>{const y=-.27,R=c.r(y)*1.0;m.piece('mortise','Root',c.up(J(c.at(put(sh(new T.BoxGeometry(.012,.13,.045),.5),R-.003,y,0),y))),{color:'#1c130d',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
    m.piece('peg','Root',c.up(J(c.at(put(tone(new T.CylinderGeometry(.021,.021,.012,10),(x,yy,z)=>.75+.25*sin(hypot(x,z)*420)),0,-.2,R-.002,PI/2,0,0),y))),{color:'#c9a878',mat:'Wood',shape:'Cylinder',shadow:false,ao:false})}}))}
 // j — the masterwork (ghostwood). Spiral flutes the whole length, a gold vine climbing them leaf by leaf, a star for a pommel, and light running in one flute from grip to tip.
 {const TW=1.5,fl=(y,q)=>1-.085*ss(-.34,-.28,y)*ss(2.74,2.6,y)*(.5+.5*cos(6*(q-TW*y)))**1.5;
  out.push(fine(k,'wand_j_fine',{seed:12,wood:'#7d2f22',contrast:.6,oval:.006,groove:.006,fig:{f:26,px:.3,pz:.1,lean:.02,wob:.7,seed:31},metalColor:C.gold,coreColor:'#ffe9a8',seg:36,nh:100,ns:64,seg2:36,split:.56,bend:[.008,.005,.004],
   prof:[[0,A+.01],[.02,A+.01],[.034,A+.02],[.036,A+.045],[.05,A+.06],[.07,A+.068],[.072,A+.082],[.052,A+.092],[.05,A+.1],
    [.058,-.26],[.07,-.15],[.079,-.02],[.08,.1],[.074,.22],[.064,.31],[.058,.34],[.056,.35],[.082,.362],[.086,.376],[.064,.39],[.06,.4],[.072,.41],[.074,.422],[.058,.435],[.052,.46],[.05,.5],
    [.048,.6],[.046,1.0],[.041,1.5],[.034,2.0],[.026,2.45],[.02,2.66],[.016,2.74],[.004,B]],
   cuts:[[A+.11,.08,.003],[.47,.1,.003],[2.7,.1,.004]],warp:fl,
   metal:c=>{const g=[],vine=(t)=>{const y=lerp(-.3,2.5,t),q=t*4.2*TAU+1,R=c.rad(y,q);return[y,q,R]},N=150;
    g.push(c.bowed(limb(Array.from({length:N},(_,i)=>{const[y,q,R]=vine(i/(N-1));return[cos(q)*(R+.004),y,sin(q)*(R+.004)]}),t=>lerp(.0075,.0035,t),N-1,5)));
    for(let i=0;i<26;i++){const t=(i+.6)/27,[y,q,R]=vine(t),s=(i%2?1:-1),L=lerp(.075,.04,t),leaf=twoSided(surf((u,v)=>{const w=sin(cl(v*1.03)*PI)**.7*L*.36;return[(u-.5)*2*w,.012*sin(v*PI)+abs(u-.5)*.02*-1+.006,v*L]},4,6));
     g.push(c.at(put(put(put(leaf,0,0,0,-.5,0,0),0,0,0,0,0,0),cos(q)*(R+.006),y,sin(q)*(R+.006),s*.9+PI/2*0,-q+PI/2,s*.7),y))}
    for(let i=0;i<9;i++){const[y,q,R]=vine((i*3+2)/27);g.push(c.at(put(ball(.0075,.0075,.0075,6,4),cos(q+.2)*(R+.012),y+.012,sin(q+.2)*(R+.012)),y))}
    // star pommel: fourteen points round a faceted heart
    const cy=A-.05,dirs=[[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]];for(const a of[-1,1])for(const b of[-1,1])for(const d of[-1,1])dirs.push([a,b,d]);
    for(const d of dirs){const v=V(...d).normalize(),long=d[0]*d[1]*d[2]==0,h=long?.085:.055,co=new T.ConeGeometry(long?.024:.02,h,4);co.translate(0,h/2+.012,0);co.applyQuaternion(new T.Quaternion().setFromUnitVectors(V(0,1,0),v));g.push(c.at(put(flat(co),0,cy,0),A))}
    g.push(c.at(put(flat(ball(.03,.03,.03,6,4)),0,cy,0),A),band(c,.355,.005),band(c,.445,.005),band(c,A+.096,.005),band(c,2.705,.004,.4));return g},
   core:c=>[seam(c,-.24,2.62,TW*-.24,.005,TW*(2.62+.24),90),c.at(put(ball(.012,.012,.012,8,5),0,A-.05,.031),A)]}))}
 // a — a twig. Bark with furrows and pale lenticels, three leaf scars, two side shoots, one leaf that has not let go, a snapped end, and string where a hand goes.
 {const rid=(y,q)=>(1-abs(2*fbm(q*3.4+.7*sin(y*2.6)+3,y*1.5+9,3)-1))**2,node=y=>exp(-(((y-.36)/.03)**2))+exp(-(((y-.9)/.03)**2))+exp(-(((y-1.58)/.03)**2));
  out.push(fine(k,'wand_a_fine',{seed:2,wood:'#7a6248',contrast:.9,oval:.05,groove:0,fig:{f:9,seed:3},metalColor:'#c4a878',metalMat:'Fabric',coreColor:'#ffdf9a',seg:40,nh:84,ns:70,seg2:32,split:.62,
   fx:y=>.045*sin(y*2.1+.4)+.025*sin(y*5.3+1)+.03*ss(2.1,2.7,y),fz:y=>.03*sin(y*3.1+2)+.012*sin(y*7),
   prof:[[0,A],[.05,A+.004],[.082,A+.03],[.086,-.2],[.08,.1],[.076,.3],[.088,.36],[.072,.42],[.068,.8],[.08,.9],[.062,.96],[.056,1.5],[.066,1.58],[.05,1.64],[.045,2.1],[.04,2.55],[.037,2.72],[.033,2.765],[.02,B]],
   warp:(y,q)=>.9+.3*rid(y,q)-.05*node(y)*cos(q*2)+.03*sin(q*6+y*11)*(1-ss(2.3,2.7,y))-.12*exp(-(((y-1.2)/.12)**2))*max(0,cos(q-.6))**2,
   tint:(y,q)=>lerp(.28,1.02,ss(.05,.6,rid(y,q)))*lerp(1,1.5,ss(.8,.86,n2(q*7+2,y*46)))*lerp(1,.6,node(y)),
   metal:c=>[wind(c,-.25,.12,7,.011,0,.45,5),c.bowed(limb([onS(c,.12,7*TAU,.008),onS(c,.17,.6,.05),onS(c,.1,1.0,.12),onS(c,.02,1.2,.16)],()=>.009,10,5)),c.bowed(limb([onS(c,-.25,0,.008),onS(c,-.3,-.5,.04),onS(c,-.27,-.9,.09)],()=>.009,8,5))],
   core:c=>[limb([onS(c,.62,2.2,.004),onS(c,.74,2.35,.006),onS(c,.84,2.3,.004)],t=>.006*sin(t*PI)+.0015,8,4)],
   extra:(m,c)=>{const tw=[],bud=[];for(const[y,q,l,r]of[[.36,.7,.34,.03],[.9,3.6,.42,.028],[1.58,1.9,.22,.02]]){const p0=onS(c,y,q,-.01),p1=onS(c,y+l*.35,q,l*.55),p2=onS(c,y+l*.8,q+.1,l*.8);tw.push(limb([p0,p1,p2],t=>r*(1-.7*t),10,7,(t,a)=>1+.15*sin(a*3+t*8)));bud.push(put(ball(.014,.022,.014,6,5),p2[0],p2[1]+.012,p2[2]),put(ball(.011,.018,.011,6,5),(p1[0]+p2[0])/2+.012,(p1[1]+p2[1])/2,(p1[2]+p2[2])/2))}
    m.piece('shoots','Root',c.up(J(tw,bud)),{color:'#7a6248',slot:'wood',mat:'Wood',shape:'Cylinder'});
    // the snapped end: pale splinters standing in a ragged crown
    m.piece('split','Root',c.up(J(Array.from({length:9},(_,i)=>{const a=i/9*TAU+.3*sin(i*5),h=.03+.07*((i*7)%5)/5,b=onS(c,B-.012,a,-.012),e=[b[0]+cos(a)*.006,B+h,b[2]+sin(a)*.006];return flat(rod(b,e,.009,3,.001))}))),{color:'#d2bb8e',mat:'Wood',shape:'Cylinder',shadow:false});
    // the leaf: midrib, eight veins pressed into it, one edge chewed
    const p2=onS(c,.36+.34*.8,.8,.34*.8),leaf=surf((u,v)=>{const w=sin(cl(v*1.03)*PI)**.75*.12*(1-.2*v)*(u>.5&&v>.45&&v<.62?.72:1),x=(u-.5)*2*w,vein=abs(sin((v*8+abs(u-.5)*3)*PI));return[x,.03*sin(v*2.6)+abs(u-.5)*.06-.006*vein*ss(0,.2,abs(u-.5))-.01*exp(-(((u-.5)/.06)**2)),v*.36]},10,18);
    m.piece('leaf','Root',c.up(J(put(twoSided(tone(leaf,(x,y,z)=>lerp(.62,1.08,abs(sin((z/.36*8+abs(x)*12)*PI)))*lerp(1,.6,exp(-((x/.008)**2))))),p2[0],p2[1],p2[2],.5,.9,-1.0))),{color:'#7f8a3d',mat:'Fabric',shape:'Ball',shadow:false,ao:false})}}))}
 // h — thorn (stormpine). Black briar wrung like a cloth, eleven hooked thorns, an iron band hammered on, and a sullen light lying in the groove.
 {const TW=2.3,lobe=(y,q)=>1+.34*cos(3*(q-TW*y))*ss(-.42,-.34,y)*lerp(1,.6,ss(1.6,2.7,y))+.06*cos(2*(q+1.3*y))+.1*(1-abs(2*fbm(q*2+y,y*4,3)-1))+.22*ss(A+.16,A+.05,y)*fbm(q*2.2+4,y*14,3);
  out.push(fine(k,'wand_h_fine',{seed:17,wood:'#2c2429',contrast:.7,oval:0,groove:0,fig:{f:14,seed:8},metalColor:'#6d6f78',coreColor:'#d06bff',seg:36,nh:92,ns:72,seg2:30,split:.6,bend:[.035,.02,.03],
   prof:[[0,A+.01],[.05,A+.012],[.082,A+.04],[.1,A+.09],[.094,A+.15],[.07,A+.2],[.066,-.16],[.08,-.06],[.088,.08],[.084,.22],[.07,.34],[.064,.42],[.07,.48],[.062,.56],[.056,.8],[.05,1.2],[.043,1.7],[.034,2.2],[.024,2.6],[.014,2.74],[.004,B]],
   warp:lobe,tint:(y,q)=>lerp(.4,1.15,.5+.5*cos(3*(q-TW*y)))*lerp(.75,1.05,fbm(q*3,y*9,2)),
   metal:c=>[band(c,-.19,.012,.2),band(c,.44,.01,.2),c.at(put(flat(ball(.03,.014,.03,6,3)),0,A,0),A),...Array.from({length:7},(_,i)=>{const a=i/7*TAU,R=c.r(-.19)*1.12;return c.at(put(flat(ball(.011,.011,.011,5,3)),cos(a)*R,-.19,sin(a)*R),-.19)})],
   core:c=>[seam(c,-.1,2.5,TW*-.1+PI/3,.0055,TW*2.6,110)],
   extra:(m,c)=>{const th=[];for(let i=0;i<11;i++){const y=lerp(-.02,2.35,(i+.3)/11)+.05*sin(i*4),q=TW*y+(i%3)*TAU/3+.2*sin(i*2.7),l=lerp(.2,.09,i/10),p0=onS(c,y,q,-.012),p1=onS(c,y-.02,q,l*.6),p2=onS(c,y-l*.55,q+.05,l*.85);th.push(limb([p0,p1,p2],t=>lerp(.03,.002,t**.7)*lerp(1,.6,i/10),9,7))}
    m.piece('thorns','Root',c.up(J(th.map(g=>tone(g,(x,y,z)=>1)))),{color:'#2c2429',slot:'wood',mat:'Wood',shape:'Cylinder'})}}))}
 // i — the cathedral (emberwood). A crystal in a cage of four ribs under a finial, a clustered-column grip, collars set with little steeples, a fluted shaft.
 {const cl8=(y,q)=>1+.07*ss(A+.29,A+.31,y)*ss(.3,.28,y)*(abs(cos(4*q))**.7-.5),fl=(y,q)=>1-.075*ss(.5,.56,y)*ss(2.5,2.35,y)*(.5+.5*cos(10*q))**2;
  out.push(fine(k,'wand_i_fine',{seed:23,wood:'#d8c39c',contrast:.72,oval:.004,groove:.006,fig:{f:30,px:.35,pz:.1,lean:.02,wob:.6,seed:14},metalColor:C.silver,coreColor:'#9fe6ff',seg:40,nh:98,ns:60,seg2:40,split:.5,bend:[.006,.004,.003],
   prof:[[0,A+.17],[.05,A+.17],[.074,A+.184],[.078,A+.205],[.06,A+.22],[.056,A+.232],[.07,A+.246],[.072,A+.262],[.058,A+.278],[.06,-.1],[.067,0],[.069,.12],[.064,.24],[.058,.295],[.056,.305],[.08,.32],[.085,.336],[.063,.352],
    [.06,.362],[.074,.376],[.077,.39],[.058,.406],[.052,.43],[.05,.5],[.048,.6],[.046,1.0],[.04,1.5],[.033,2.0],[.026,2.45],[.021,2.6],[.027,2.625],[.028,2.645],[.018,2.69],[.012,2.76],[.003,B]],
   cuts:[[.45,.1,.003],[.47,.1,.003],[2.56,.1,.003]],warp:(y,q)=>cl8(y,q)*fl(y,q),
   metal:c=>{const g=[],cy=A+.075;for(let i=0;i<4;i++){const a=i/4*TAU+PI/4;g.push(c.at(limb([[cos(a)*.07,A+.178,sin(a)*.07],[cos(a)*.1,A+.12,sin(a)*.1],[cos(a)*.1,A+.04,sin(a)*.1],[cos(a)*.05,A-.015,sin(a)*.05],[0,A-.04,0]],t=>.011*(1-.35*t),18,6),A))}
    g.push(c.at(put(tor(.1,.007,32,5),0,cy,0,PI/2,0,0),A),c.at(put(lat([[0,-.01],[.02,-.01],[.03,0],[.014,.012],[.012,.03],[.022,.04],[.012,.056],[0,.075]],12,.003),0,A-.04,0,PI,0,0),A),band(c,A+.212,.005),band(c,.3,.005),band(c,.412,.005),band(c,2.61,.004,.4));
    for(const[y,n,h]of[[.345,10,.05],[.398,8,.04]])for(let i=0;i<n;i++){const a=i/n*TAU,R=c.r(y)*.93,co=new T.ConeGeometry(.011,h,4);co.translate(0,h/2,0);g.push(c.at(put(flat(co),cos(a)*R,y,sin(a)*R),y))}return g},
   core:c=>{const cy=A+.075,cr=lathe([[0,-.075],[.03,-.045],[.052,0],[.03,.05],[0,.085]],6);return[c.at(put(flat(cr),0,cy,0),A),seam(c,.56,2.4,0,.0036,0,50),seam(c,.56,2.4,PI,.0036,0,50)]}}))}
 // b — whittled with a butter knife (ash). Five flat faces that never quite agree, strips of bark the knife missed, a branch stub, and a split end bound with string.
 {const ph=y=>{const v=y*2.6+.4,b=floor(v);return(b+ss(.485,.515,v-b))*.85},fac=(y,q)=>.86*poly(5,q,ph(y))/cos(PI/5)*(1-.05*exp(-(((((y*2.6+.4)%1+1)%1-.5)/.07)**2)));
  out.push(fine(k,'wand_b_fine',{seed:4,wood:'#b08a5c',contrast:.82,oval:0,groove:0,fig:{f:12,px:.3,seed:5},metalColor:'#d9caa0',metalMat:'Fabric',coreColor:'#ffdf9a',seg:30,nh:70,ns:60,seg2:25,split:.62,end:2.14,tip:[.1,2.72,0],flat:true,flatShaft:true,
   fx:y=>.03*sin(y*1.9)-.035*ss(.3,.9,y)+.05*ss(1.3,1.9,y),fz:y=>.02*sin(y*2.7+1),
   prof:[[0,A],[.08,A+.004],[.118,A+.03],[.125,-.2],[.115,.1],[.1,.5],[.09,.9],[.078,1.3],[.066,1.7],[.058,2.0],[.055,2.12],[.05,2.14]],
   warp:fac,tint:(y,q)=>lerp(1,.48,ss(.62,.74,n2(q*1.2+1,y*2.2)))*lerp(.9,1.06,n2(q*4,y*30)),
   metal:c=>[wind(c,1.9,2.13,5,.012,0,.45,5),wind(c,-.2,-.02,4,.014,1,.45,5),c.bowed(limb([onS(c,-.02,4*TAU+1,.01),onS(c,.03,1.6,.06),onS(c,-.06,2.1,.11),onS(c,-.12,2.2,.1)],()=>.011,10,5)),c.bowed(limb([onS(c,2.13,5*TAU,.01),onS(c,2.16,.7,.05),onS(c,2.1,1.2,.08)],()=>.009,8,5))],
   core:c=>[c.at(limb([[0,2.08,0],[.01,2.3,.005],[0,2.5,0]],t=>.012*sin(cl(t*1.05)*PI)+.002,10,5),2.14)],
   extra:(m,c)=>{const pr=sg=>flat(limb([[.0,2.06,sg*.012],[sg*.04,2.25,sg*.02],[sg*.13,2.52,sg*.035],[sg*.11,2.72,sg*.03]],t=>.047*(1-.74*t),12,5,(t,q)=>1+.12*sin(q*2+t*19)));
    m.piece('prongs','Root',c.up(J(c.at(pr(1),2.14),c.at(pr(-.8),2.14),c.at(flat(limb([onS(c,.62,2.6,-.02),onS(c,.7,2.6,.07),onS(c,.74,2.7,.11)].map(p=>[p[0]-c.fx(.62),p[1],p[2]-c.fz(.62)]),t=>.058*(1-.3*t),4,5)),.62))),{color:'#b08a5c',slot:'wood',mat:'Wood',shape:'Cylinder'})}}))}
 // d — two shoots grown round each other (birch). Papery bark with dark dashes, buds, a curl of peel, copper wire at grip and waist; light leaks through the gaps.
 {const m=k.model('wand_d_fine',{height:3.2,pack:'wandfine'}).bone('Root',null,[0,0,0]).bone('Tip','Root',[0,0,-2.76]);const TURN=5.2*PI,sep=t=>.088*(1-.72*t)*(1+.35*exp(-(((t-.32)/.09)**2)))*(1-.5*exp(-(((t-.62)/.05)**2)));
  const path=(t,ph)=>{const q=t*TURN+ph,r=sep(t);return[cos(q)*r,lerp(A,B-.05,t),sin(q)*r]};
  const shoot=ph=>tone(limb(Array.from({length:44},(_,i)=>path(i/43,ph)),t=>lerp(.072,.02,t)*(t>.985?.4:1)*(t<.02?.7:1)*(1+.06*exp(-(((t-.2)/.012)**2))+.06*exp(-(((t-.47)/.012)**2))+.05*exp(-(((t-.74)/.012)**2))),170,12,(t,q)=>1+.03*sin(q*5+t*60)+.05*max(0,sin(t*210+q*2))**6),
    (x,y,z)=>{const dash=ss(.6,.78,n2(Math.atan2(z,x)*1.6+y*2,y*30+ph));return lerp(1.05,.26,dash)*lerp(.8,1.05,n2(x*40+ph,y*9))});
  m.piece('wood','Root',up(J(shoot(0))),{color:'#a99a5e',slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});m.piece('shaft','Root',up(J(shoot(PI))),{color:'#a99a5e',slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});
  const bud=(t,ph)=>{const q=t*TURN+ph,r=sep(t)+.045*(1-t),y=lerp(A,B,t);return[put(ball(.02,.055,.02,7,6),cos(q)*r,y,sin(q)*r,.5*sin(q),0,-.5*cos(q)),put(ball(.024,.02,.024,7,4),cos(q)*(r-.012),y-.04,sin(q)*(r-.012))]};
  const peel=(t,ph)=>{const p=path(t,ph),q=t*TURN+ph;return put(twoSided(surf((u,v)=>{const a=v*3.4;return[(u-.5)*.07,.03*(1-cos(a))*(.4+v),.03*sin(a)*(.4+v)]},3,10)),p[0]+cos(q)*.05,p[1],p[2]+sin(q)*.05,0,-q,PI/2)};
  m.piece('buds','Root',up(J(bud(.38,.5),bud(.52,PI+.4),bud(.66,.3),bud(.8,PI),bud(.9,.2))),{color:'#6f6a3c',slot:'wood',mat:'Wood',shape:'Ball'});
  m.piece('peel','Root',up(J(peel(.26,0),peel(.44,PI),peel(.7,0))),{color:'#e9e2cc',mat:'Fabric',shape:'Block',shadow:false,ao:false});
  m.piece('core','Root',up(J(limb([[0,-.26,0],[0,.6,0],[0,1.6,0],[0,2.55,0]],t=>.034*(1-.72*t),30,6))),{color:'#d9f0a0',slot:'core',mat:'Neon',shape:'Cylinder',shadow:false,ao:false});
  const coil=(y0,y1,turns,R,w)=>{const n=Math.ceil(turns*14);return limb(Array.from({length:n+1},(_,i)=>{const t=i/n,q=t*turns*TAU;return[cos(q)*R,lerp(y0,y1,t),sin(q)*R]}),()=>w,n,5)};
  m.piece('metal','Root',up(J(coil(-.37,-.22,4.5,.156,.011),coil(.5,.62,3.5,.118,.01),coil(1.72,1.8,2.5,.06,.008),put(flat(ball(.03,.02,.03,6,3)),0,A-.005,0))),{color:'#b98a4a',slot:'metal',mat:'Metal',shape:'Cylinder',shadow:false,refl:.15});
  out.push(bake(m,{floor:false,k:.5,res:110,reach:5}))}
 // e — a fern crook (willow). The pommel uncurls like a young frond with its leaflets still folded; nine carved leaves climb the grip, each with a rib and veins.
 {const m=k.model('wand_e_fine',{height:3.2,pack:'wandfine'}).bone('Root',null,[0,0,0]).bone('Tip','Root',[0,0,-B]);
  const sp=Array.from({length:22},(_,i)=>{const t=i/21,q=lerp(-3.9*PI,-.5*PI+.4,t),r=lerp(.022,.2,t**1.15);return[.06+cos(q)*r,A+.04+sin(q)*r,0]}),pts=[...sp,[.1,-.17,0],[.02,-.05,0],[0,.15,0],[0,.5,0],[.02,1.3,.02],[-.01,2.1,0],[0,B,0]];
  const rad=t=>t<.38?lerp(.02,.082,ss(0,.38,t)):lerp(.082,.016,ss(.38,1,t)**.8);
  const crook=tone(limb(pts,rad,230,14,(t,q)=>1+.045*sin(q*7+t*90)*ss(.36,.3,t)+.02*sin(q*3+t*30)),(x,y,z)=>lerp(1.05,.62,figure(x,y,z,{f:16,px:.3,seed:7}))*lerp(.85,1.05,n2(y*30,x*40)));
  m.piece('wood','Root',up(J(crook)),{color:'#7c5a34',slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});
  // folded leaflets along the outside of the curl, smaller toward the middle
  const pin2=[];for(let i=3;i<20;i++){const t=i/21,q=lerp(-3.9*PI,-.5*PI+.4,t),r=lerp(.022,.2,t**1.15),s=lerp(.35,1,t);for(const side of[-1,1])pin2.push(put(deform(ball(.022*s,.034*s,.014*s,7,5),(x,y,z)=>[x,y,z+.5*y*y/.034]),.06+cos(q)*(r+.03*s),A+.04+sin(q)*(r+.03*s),side*.03*s,side*.5,0,q-PI/2))}
  const leaf=(y,a,l)=>{const g=surf((u,v)=>{const w=sin(cl(v*1.04)*PI)**.7*.055*(1-.3*v),x=(u-.5)*2*w,vein=abs(sin((v*7-abs(u-.5)*2.4)*PI));return[x,v*l,-.02+abs(u-.5)*.03+.02*sin(v*PI)-.004*vein*ss(.04,.3,abs(u-.5))+.008*exp(-(((u-.5)/.07)**2))]},8,12);
   return put(twoSided(tone(g,(x,yy,z)=>lerp(.6,1.08,abs(sin((yy/l*7-abs(x)*22)*PI)))*lerp(1,.62,exp(-((x/.006)**2))))),cos(a)*.084,y,sin(a)*.084,.14,PI/2-a,0)};
  const lv=[];for(let i=0;i<9;i++)lv.push(leaf(.1+i*.085,i*2.4,.15-.007*i));
  m.piece('leaves','Root',up(J(lv,pin2)),{color:'#7c5a34',slot:'wood',mat:'Wood',shape:'Ball',ao:false});
  const hel=(y0,y1,turns,R,w,seg)=>limb(Array.from({length:seg},(_,i)=>{const t=i/(seg-1),q=t*turns*TAU;return[cos(q)*R(t),lerp(y0,y1,t),sin(q)*R(t)]}),w,seg-1,5);
  m.piece('core','Root',up(J(hel(.95,2.4,2.2,t=>lerp(.064,.03,t),t=>.008*sin(cl(t*1.03)*PI)**.5+.001,70))),{color:'#b8f0b0',slot:'core',mat:'Neon',shape:'Cylinder',shadow:false,ao:false});
  m.piece('metal','Root',up(J(hel(.84,.93,3,()=>.082,()=>.009,44),put(ball(.03,.03,.022,10,6),.06,A+.04,0),put(new T.TorusGeometry(.036,.006,5,16),.06,A+.04,.0),put(lat([[.022,2.7],[.026,2.705],[.026,2.74],[.016,2.775],[.004,2.79],[0,2.79]],14,.003),0,0,0))),{color:'#c79a50',slot:'metal',mat:'Metal',shape:'Cylinder',shadow:false,refl:.15});
  out.push(bake(m,{floor:false,k:.5,res:110,reach:5}))}
 return out};
