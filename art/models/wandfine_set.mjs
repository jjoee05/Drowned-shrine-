// FINE WANDS: the close-up version of each wand, shown on the maker's board when a player selects or inspects one. Owner: away team (shop look).
// wand_<letter>_fine matches wand_<letter> in props_wands.mjs (same axis, grip at the origin, pommel z +0.42, tip z -2.78, bone Tip, slots wood / core / metal)
// and keeps its character, but is turned, cut and inlaid at about five times the detail: every bead is round, every groove has a shadow, the grain is in the shape itself.
import {C,T,V,J,sh,lat,tor,pin,ball,put,rod,limb,surf,flat,twoSided,deform,bake,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,TAU,n2,fbm,profile,rings,figure,turn,cap,bow,tone} from './_still.mjs';
const up=g=>put(g,0,0,0,-PI/2,0,0),A=-.42,B=2.78;
// regular polygon as a radius multiplier (1 at the corners): n sides, turned by ph
export const poly=(n,q,ph=0)=>{const w=TAU/n,a=(((q+ph)%w)+w)%w-w/2;return cos(w/2)/cos(a)};
// o: prof [[r,y]..], cuts [[y,depth,width]..] incised lines, split = y where the handle piece ends, knots [[y,q,size]..], fig {..} grain, bend [ax,az,kink] or fx/fz,
//    warp(y,q,r) extra radius multiplier, tint(y,q,r) extra shade, seg, nh/ns ring counts, flat = faceted handle, metal/core/extra builders
function fine(k,name,o){const R=rng(o.seed||5),p0=profile(o.prof),cuts=o.cuts||[],knots=o.knots||[];
 const r=y=>{let v=p0(y);for(const[cy,d,w]of cuts)v*=1-d*exp(-(((y-cy)/w)**2));return v};
 const warp=(y,q)=>{const pr=p0(y);let w=1+(o.oval??.025)*cos(2*q+y*.7)-(o.groove??.016)*figure(pr*cos(q),y,pr*sin(q),o.fig)*ss(.02,.05,pr);for(const[ky,kq,ks]of knots){const dq=Math.atan2(sin(q-kq),cos(q-kq))*p0(ky),d=hypot(dq,y-ky)/ks;w+=.16*exp(-d*d)-.1*exp(-d*d*9)}return o.warp?w*o.warp(y,q,pr):w};
 const[bx_,bz_,kk]=o.bend||[.02,.012,.012],fx=o.fx||(y=>bx_*sin((y-A)/(B-A)*PI*1.15)+kk*ss(1.5,2.7,y)),fz=o.fz||(y=>bz_*sin((y-A)/(B-A)*PI*.8+.6));
 const rs=y=>{let s=0;for(let i=-4;i<=4;i++)s+=p0(y+i*.012);return s/9};
 const shade=(x,y,z)=>{const xx=x-fx(y),zz=z-fz(y),q=Math.atan2(zz,xx),rr=hypot(xx,zz);let m=lerp(1.06,o.contrast??.6,figure(xx,y,zz,o.fig));
   m*=lerp(.42,1,cl(1-(rs(y)-rr)/.022));m*=lerp(.9,1.05,fbm(y*3+2,q*1.3,2));
   for(const[ky,kq,ks]of knots){const dq=Math.atan2(sin(q-kq),cos(q-kq))*p0(ky),d=hypot(dq,y-ky)/ks;m*=lerp(1,.45+.3*sin(d*16),exp(-d*d*1.4))}return o.tint?m*o.tint(y,q,rr):m};
 const bowed=g=>bow(g,fx,fz),seg=o.seg||36,part=(y0,y1,n,sg)=>bowed(turn(r,rings(r,y0,y1,n),sg,warp));
 const m=k.model(name,{height:3.2,pack:'wandfine'}).bone('Root',null,[0,0,0]).bone('Tip','Root',[fx(B),fz(B),-B]);const sp=o.split||.62;
 const hand=tone(part(A,sp,o.nh||106,seg),shade);
 m.piece('wood','Root',up(J(o.flat?flat(hand):hand)),{color:o.wood,slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});
 m.piece('shaft','Root',up(J(tone(part(sp,B,o.ns||52,o.seg2||32),shade))),{color:o.wood,slot:'wood',mat:'Wood',shape:'Cylinder',ao:false});
 const at=(g,y)=>put(g,fx(y),0,fz(y)),ctx={r,p0,at,R,up,bowed,fx,fz,rad:(y,q)=>r(y)*warp(y,q)};
 if(o.metal)m.piece('metal','Root',up(J(o.metal(ctx))),{color:o.metalColor||C.brass,slot:'metal',mat:'Metal',shape:'Cylinder',shadow:false,refl:.15});
 if(o.core)m.piece('core','Root',up(J(o.core(ctx))),{color:o.coreColor||'#ffdf9a',slot:'core',mat:'Neon',shape:'Ball',shadow:false,ao:false});
 if(o.extra)o.extra(m,ctx);
 return bake(m,{floor:false,k:.5,res:110,reach:5})}
const band=(c,y,t=.006,lift=.6)=>c.at(put(tor(c.r(y)+t*lift,t,40,5),0,y,0,PI/2,0,0),y);
// a thread wound on the surface from y0 to y1 (follows facets and swellings)
const wind=(c,y0,y1,turns,thick,ph=0,lift=.6,rs=5)=>{const n=Math.ceil(turns*14)+2;return c.bowed(limb(Array.from({length:n},(_,i)=>{const t=i/(n-1),y=lerp(y0,y1,t),q=t*turns*TAU+ph,R=c.rad(y,q)+thick*lift;return[cos(q)*R,y,sin(q)*R]}),()=>thick,n-1,rs))};
// a line let into the surface along the wand at angle q (optionally spiralling)
const seam=(c,y0,y1,q0,thick,twist=0,n=40)=>c.bowed(limb(Array.from({length:n},(_,i)=>{const t=i/(n-1),y=lerp(y0,y1,t),q=q0+twist*t,R=c.rad(y,q)+thick*.15;return[cos(q)*R,y,sin(q)*R]}),t=>thick*sin(cl(t*1.02)*PI)**.35,n,4));
export default k=>{const out=[];
 // f — acorn knuckles (yew). An acorn for a pommel, its cup knobbled; then the wood swells and pinches like finger joints, a silver ferrule in every waist.
 out.push(fine(k,'wand_f_fine',{seed:6,wood:'#5a2c1c',contrast:.34,fig:{f:17,px:.3,pz:.1,lean:.06,wob:1.5,seed:4},metalColor:C.silver,coreColor:'#bcd8ff',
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
 return out};
