// THE MAKER'S BOARD: what a wand lies on when a player picks it up to look at it (select, inspect, reveal). Owner: away team (shop look).
// A dark plank board and the curios of a wandmaker's bench. Authored at wand scale (a wand is 3.2 long); world/Inspect.luau places them 4x bigger.
// Models: still_lamp_base, still_lamp_arm, still_board, still_burl, still_feather, still_ammonite, still_pinecone, still_lichen, still_sprig, still_anise, still_orb, still_censer, still_rose, still_card.
// All detail is geometry + vertex shade (grain, barbs, ribs), so it survives a camera 5 studs away. Origin of every curio = where it touches the board.
import {C,T,V,J,sh,lat,lathe,limb,surf,tube,tor,rod,pin,ball,put,twoSided,move,flat,bake,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,strands,text,quadsZ,flatUp,deform,TAU,n2,fbm,tone} from './_still.mjs';
const S={pack:'still'};
export default k=>{const out=[];const R=rng(1907);
 {// ---- board: six old planks, each with its own grain, a knot or two, worn edges, gaps you could lose a coin in
  const m=k.model('still_board',{height:.3,...S}).bone('Root',null,[0,0,0]);const NU=24,NV=48,W=1.22,L=7.6,G=.035;
  const scores=[[-1.9,.6,.5,.87,1.5],[-1.75,.75,.45,.9,1.1],[1.3,-1.2,-.3,.95,1.7],[.2,2.3,.8,.6,.9],[2.4,.2,.1,1,1.2]],cup=[-.15,1.95,.36];
  const mark=(x,z)=>{let m=0;for(const[sx,sz,dx,dz,l]of scores){const n=hypot(dx,dz),ux=dx/n,uz=dz/n,t=(x-sx)*ux+(z-sz)*uz,d=abs((x-sx)*uz-(z-sz)*ux);if(t>0&&t<l)m=max(m,(1-ss(.012,.045,d))*sin(t/l*PI)**.4)}return m};
  const mk=i=>{const x0=(i-3)*(W+G)+G/2,z0=-L/2+R.r(-.12,.12),z1=L/2+R.r(-.12,.12),sd=R.r(0,90),hue=R.r(.8,1.12),kn=Array.from({length:i%2?1:2},()=>[x0+R.r(.3,W-.3),R.r(z0+1,z1-1),R.r(.1,.18)]);
   const across=j=>{const e=min(j,NU-j);return e==0?[j<NU/2?0:W,-.26]:e==1?[j<NU/2?.004:W-.004,-.03]:e==2?[j<NU/2?.03:W-.03,-.006]:[lerp(.07,W-.07,(j-3)/(NU-6)),0]};
   const fig=(x,z)=>{let g=(x-x0)*6.4+1.5*fbm((x-x0)*1.3+sd,z*.3+sd,3)+.4*sin(z*.7+sd),core=0,ring=0;for(const[kx,kz,kr]of kn){const dx=x-kx,dz=(z-kz)*.5,d=hypot(dx,dz);g+=2.2*(dx>0?1:-1)*exp(-(d*d)/(kr*kr*6));core=max(core,1-ss(kr*.45,kr*1.05,d));ring=max(ring,(1-ss(kr*.9,kr*1.6,d))*(.5+.5*sin(d/kr*14)))}
    const line=max(ss(.5,.95,.5+.5*sin(g*TAU))*(1-core),ring*.8);return[line,core]};
   const geo=surf((u,v)=>{const j=Math.round(u*NU),n=Math.round(v*NV),[ax,ay]=across(j),x=x0+ax,z=lerp(z0,z1,v);if(n==0||n==NV)return[x,-.26,z+(n==0?.004:-.004)];const[line,core]=fig(x,z);const e=min(j,NU-j);
     return[x,ay-(e<2?0:.013*line+.026*core+.012*fbm(x*2.6+sd,z*6,2)+.014*mark(x,z))-(n==1||n==NV-1?.03:0),z]},NU,NV);
   return tone(geo,(x,y,z)=>{if(y<-.03)return .34;const[line,core]=fig(x,z),cr=hypot(x-cup[0],z-cup[1]);return hue*lerp(1,.5,line)*lerp(1,.36,core)*lerp(.78,1.06,fbm(x*.7+sd,z*.25+sd,2))*lerp(.72,1,ss(0,.05,min(x-x0,x0+W-x)))*lerp(1,.5,mark(x,z))*lerp(1,.74,(1-ss(.0,.05,abs(cr-cup[2])))*(.6+.4*n2(x*9,z*9)))})};
  for(let p=0;p<3;p++)m.piece('planks'+p,'Root',J(mk(p*2),mk(p*2+1)),{color:'#3d2a1f',mat:'Wood',shape:'Block',ao:false});
  // three hand-forged nail heads, sunk a little
  m.piece('nails','Root',J([[-3.1,-2.9],[-.55,-3.05],[1.9,-2.95],[-1.8,3.0],[.7,3.1],[3.2,2.9]].map(([x,z])=>put(flat(ball(.045,.02,.045,6,3)),x+.6,-.004,z))),{color:'#2a2726',mat:'CorrodedMetal',shape:'Ball',shadow:false});out.push(m)}
 {// ---- burl: the lump of root the wand's handle rests on. Lobed, fissured, with a worn saddle on top
  const m=k.model('still_burl',{height:.3,...S}).bone('Root',null,[0,0,0]);const rid=(x,y,z)=>{const v=1-abs(2*fbm(x*5+z*2.1+3,y*7-z*4.3+1,4)-1);return v*v};
  const disp=(x,y,z)=>.74+.3*fbm(x*3.1+y*2+5,z*3.4-y*1.5,2)+.16*sin(x*9+z*4)*sin(z*8-1)+.26*rid(x,y,z);
  const g=deform(ball(.36,.15,.27,56,34),(x,y,z)=>{const f=disp(x,y,z),sad=.06*exp(-(((x-.02)/.14)**2))*ss(0,.08,y);return[x*f,max(-.01,y*f-sad)+.115,z*f]});
  m.piece('root','Root',J(tone(g,(x,y,z)=>{const c=rid(x/1.0,(y-.115),z);return lerp(.36,1.1,c)*lerp(.8,1.08,fbm(x*16,z*16+y*20,2))*lerp(.5,1,ss(-.02,.08,y))})),{color:'#57382a',mat:'Wood',shape:'Ball'});out.push(m)}
 {// ---- feather: quill, rachis, two vanes of barbs with the splits a real one gets, down at the base
  const m=k.model('still_feather',{height:.2,...S}).bone('Root',null,[0,0,0]);const LEN=2.7,arc=t=>[.16*sin(t*PI*.9)-.05*t,.035+.05*sin(t*PI)*(1-t*.3),t*LEN];
  const splits=[.34,.58,.8].map(t=>[t+R.r(-.01,.01),R.r(.004,.007)]),NV=110,NA=7;
  const vane=side=>surf((u,v)=>{const t=lerp(.2,1,v),[x,y,z]=arc(t);let w=(side>0?.36:.2)*sin(cl(v*1.03)*PI)**.55*(1-.25*v);if(side>0)for(const[st,sw]of splits)w*=1-.8*exp(-(((t-st)/sw)**2));const s=u*w;
    return[x+side*s*.92,y-.07*u*u-.004*sin(t*TAU*34)+.012*sin(u*PI),z+s*.55-.02]},NA,NV);
  const barb=(x,y,z)=>{const t=z/LEN;return(.8+.2*sin(t*TAU*34))*lerp(.6,1,ss(.15,.5,t))*lerp(1,1.5,ss(.55,1,.5+.5*sin(t*TAU*5.5+x*6)))*lerp(1,1.35,ss(.82,1,t))};
  m.piece('vane','Root',twoSided(J(tone(vane(1),barb),tone(vane(-1),barb))),{color:'#4d4a56',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  m.piece('quill','Root',J(limb(Array.from({length:9},(_,i)=>arc(i/8)),t=>lerp(.024,.004,t**.8),40,7)),{color:'#d9cbb2',mat:'SmoothPlastic',shape:'Cylinder',shadow:false});
  m.piece('down','Root',strands(Array.from({length:46},(_,i)=>{const t=R.r(.14,.3),[x,y,z]=arc(t),s=i%2?1:-1,l=R.r(.1,.24);return{pts:[[x,y,z],[x+s*l*.5,y+R.r(.01,.06),z+l*.3],[x+s*l,y+R.r(-.02,.05),z+l*R.r(.3,.8)]],r:.007,c:R.r(.7,1)}}),4,3),{color:'#b9ad9c',mat:'Fabric',shape:'Ball',shadow:false,ao:false});out.push(m)}
 {// ---- ammonite: a tight ribbed coil, each whorl half hiding the last, lying flat
  const m=k.model('still_ammonite',{height:.3,...S}).bone('Root',null,[0,0,0]);const turns=3.8,A=turns*TAU,b=.105,R0=.034,NV=380,NU=9,RIB=26;
  const g=surf((u,v)=>{const a=v*A,Rr=R0*exp(b*a),rho=.37*Rr*(1+.11*sin(a*RIB)+.03*sin(a*RIB*2+1))*ss(1,.99,v)*ss(0,.02,v),q=u*TAU;return[cos(a)*(Rr+cos(q)*rho),.008+rho*.7*(1+sin(q)),sin(a)*(Rr+cos(q)*rho)]},NU,NV,true);
  m.piece('shell','Root',J(tone(g,(x,y,z)=>{const a=Math.atan2(z,x),r=hypot(x,z),tu=Math.log(max(r,.03)/R0)/b;return lerp(.5,1.08,.5+.5*sin(RIB*(a+TAU*Math.round((tu-a)/TAU))))*lerp(.72,1.05,fbm(x*11,z*11,2))*lerp(.6,1,ss(0,.03,y))})),{color:'#a09582',mat:'Slate',shape:'Cylinder'});out.push(m)}
 {// ---- pine cone, seen from its base like a wooden rose
  const m=k.model('still_pinecone',{height:.5,...S}).bone('Root',null,[0,0,0]);const N=76,sc=[],tips=[];
  for(let i=0;i<N;i++){const t=(i+.5)/N,th=i*2.39996,ph=lerp(.12,1.75,t**.85),s=lerp(.5,1.12,sin(t*PI)**.6),r=.3,px=sin(ph)*cos(th)*r,py=.3+cos(ph)*r*.8,pz=sin(ph)*sin(th)*r;
   const body=move(ball(.075*s,.022*s,.1*s,7,4),(x,y,z)=>[x*(1-.45*ss(0,.1,z)),y+.05*s*ss(.02,.1,z)**2+.25*abs(x)*.2,z]);
   const tilt=lerp(-.25,.55,t);sc.push(put(put(body,0,0,.1*s,tilt,0,0),px,py,pz,0,-th+PI/2,0));tips.push(put(put(flat(ball(.02*s,.012*s,.016*s,4,2)),0,.05*s,.19*s,tilt,0,0),px,py,pz,0,-th+PI/2,0))}
  m.piece('scales','Root',J(sc.map(g=>tone(g,(x,y,z)=>lerp(.5,1.05,ss(.1,.4,hypot(x,z)))))),{color:'#8a5a36',mat:'Wood',shape:'Ball'});
  m.piece('tips','Root',J(tips),{color:'#c9a26e',mat:'Wood',shape:'Ball',shadow:false});
  m.piece('heart','Root',J(put(ball(.2,.2,.2,10,6),0,.22,0)),{color:'#3f2a1c',mat:'Wood',shape:'Ball'});out.push(m)}
 {// ---- reindeer lichen: pale cushions of forked threads, three loose clumps so the wand can lie through them
  const m=k.model('still_lichen',{height:.4,...S}).bone('Root',null,[0,0,0]);
  const clump=(cx,cz,sz,n)=>{const L=[];const grow=(p,d,len,rad,dep)=>{const q=[p[0]+d[0]*len,max(.015,p[1]+d[1]*len),p[2]+d[2]*len],mid=[(p[0]+q[0])/2+R.r(-.015,.015),(p[1]+q[1])/2+R.r(0,.02),(p[2]+q[2])/2+R.r(-.015,.015)];L.push({pts:[p,mid,q],r:rad,c:lerp(.5,1.05,cl(q[1]/(sz*.55)))});
    if(dep>0)for(let i=0;i<2;i++){const e=[d[0]+R.r(-1,1),d[1]*.75+R.r(-.2,.6),d[2]+R.r(-1,1)],l=hypot(...e)||1;grow(q,e.map(v=>v/l),len*R.r(.62,.8),rad*.76,dep-1)}};
   for(let i=0;i<n;i++){const a=i*2.39996,r0=sz*.62*Math.sqrt((i+.5)/n),e=[cos(a)*.45*r0/sz,1,sin(a)*.45*r0/sz],l=hypot(...e);grow([cx+cos(a)*r0,.008,cz+sin(a)*r0*.8],e.map(v=>v/l),sz*R.r(.13,.19),.024,3)}return strands(L,3,4)};
  m.piece('tuft_a','Root',clump(0,0,.46,21),{color:'#a9b29b',mat:'Fabric',shape:'Ball',ao:false});
  m.piece('tuft_b','Root',clump(.66,-.2,.4,20),{color:'#9fa993',mat:'Fabric',shape:'Ball',ao:false});
  m.piece('tuft_c','Root',clump(-.5,.28,.34,19),{color:'#b6bba5',mat:'Fabric',shape:'Ball',ao:false});out.push(m)}
 {// ---- dried sprigs: heather gone purple-brown, tansy gone mustard
  const m=k.model('still_sprig',{height:.2,...S}).bone('Root',null,[0,0,0]);const st=[],ba=[],bb=[],lf=[];
  const sprig=(x0,z0,ang,len,buds,kind)=>{const c=cos(ang),s=sin(ang),P=t=>[x0+c*len*t-s*.08*sin(t*5),.03+.03*sin(t*PI),z0+s*len*t+c*.08*sin(t*5)];st.push(limb([0,.25,.5,.75,1].map(P),t=>lerp(.014,.006,t),14,5));
   for(let i=0;i<buds;i++){const t=kind?R.r(.82,1):R.r(.35,1),p=P(t),o=kind?R.r(.0,.09):R.r(.02,.07),a=R.r(0,TAU),q=[p[0]+cos(a)*o,p[1]+abs(sin(a*1.7))*o*.6+.01,p[2]+sin(a)*o];if(!kind)st.push(rod(p,q,.004,3,.003));(kind?bb:ba).push(put(flat(ball(kind?R.r(.022,.034):R.r(.014,.024),kind?.016:R.r(.02,.03),kind?R.r(.022,.034):R.r(.014,.022),5,3)),...q,R.r(-.5,.5),a,0))}
   for(let i=0;i<5;i++){const t=R.r(.08,.6),p=P(t),a=ang+(i%2?1:-1)*R.r(.6,1.1);lf.push(put(twoSided(surf((u,v)=>[(u-.5)*.03*sin(v*PI),.01*sin(v*3),v*.12],2,4)),p[0],p[1],p[2],0,-a+PI/2,0))}};
  sprig(0,0,.25,1.5,46,0);sprig(.1,.16,.42,1.25,38,0);sprig(.15,-.2,-.05,1.35,16,1);sprig(-.05,-.1,.1,1.1,12,1);
  m.piece('stems','Root',J(st),{color:'#6e5a3e',mat:'Wood',shape:'Cylinder',shadow:false});m.piece('heather','Root',J(ba),{color:'#7d4f6c',mat:'Fabric',shape:'Ball',shadow:false});
  m.piece('tansy','Root',J(bb),{color:'#c2a03c',mat:'Fabric',shape:'Ball',shadow:false});m.piece('leaves','Root',J(lf),{color:'#59603f',mat:'Fabric',shape:'Ball',shadow:false,ao:false});out.push(m)}
 {// ---- star anise: eight split pods, a seed shining in each
  const m=k.model('still_anise',{height:.15,...S}).bone('Root',null,[0,0,0]);const pods=[],seeds=[];
  for(let i=0;i<8;i++){const a=i/8*TAU+R.r(-.07,.07),l=R.r(.26,.34),pod=deform(ball(.05,.045,l/2,10,10),(x,y,z)=>{const t=z/(l/2),tip=ss(.3,1,t);return[x*(1-.75*tip)*(1+.2*ss(0,-1,t)),(y-(y>0?.032*exp(-((x/.016)**2))*(1-tip):0))*(1-.6*tip)+.02*tip,z]});
   pods.push(put(put(tone(pod,(x,y,z)=>lerp(.5,1.05,cl(hypot(x/.05,y/.045)))),0,.05,l/2+.03),0,0,0,R.r(-.12,.12),a,0));if(i!=5)seeds.push(put(put(ball(.014,.014,.03,6,4),0,.066,l*.42+.03),0,0,0,0,a,0))}
  m.piece('pods','Root',J(pods,put(ball(.05,.03,.05,8,4),0,.04,0)),{color:'#7a3f22',mat:'Wood',shape:'Ball'});m.piece('seeds','Root',J(seeds),{color:'#a4683a',mat:'SmoothPlastic',shape:'Ball',refl:.25,shadow:false});out.push(m)}
 {// ---- the scrying glass on its turned foot
  const m=k.model('still_orb',{height:1.7,...S}).bone('Root',null,[0,0,0]);
  m.piece('foot','Root',J(lat([[.0,0],[.46,0],[.5,.03],[.5,.07],[.42,.1],[.36,.16],[.4,.22],[.44,.25],[.4,.29],[.3,.25],[.24,.18],[0,.16]],40,.008)),{color:'#2e211b',mat:'Wood',shape:'Cylinder'});
  m.piece('glass','Root',J(put(ball(.82,.82,.82,40,26),0,1.02,0)),{color:'#6f8787',mat:'Glass',shape:'Ball',trans:.7,refl:.4,ao:false});out.push(m)}
 {// ---- censer: a small pierced brass pot, lid slightly askew
  const m=k.model('still_censer',{height:.9,...S}).bone('Root',null,[0,0,0]);const holes=[];
  for(let i=0;i<10;i++){const a=i/10*TAU;holes.push(put(ball(.035,.05,.02,6,4),cos(a)*.385,.36,sin(a)*.385,0,-a+PI/2,0));holes.push(put(ball(.02,.02,.012,5,3),cos(a+.31)*.33,.52,sin(a+.31)*.33,-.5,-a-.31+PI/2,0))}
  for(let i=0;i<6;i++){const a=i/6*TAU+.2;holes.push(put(put(ball(.028,.012,.07,6,4),0,.085,.19,-.62,0,0),.015,.56,0,.05,a,0))}
  m.piece('pot','Root',J(lat([[0,0],[.2,0],[.24,.02],[.22,.05],[.17,.08],[.2,.11],[.3,.16],[.38,.26],[.4,.36],[.37,.45],[.33,.5],[.345,.52],[.345,.55],[.3,.56],[0,.56]],36,.006)),{color:'#9a7430',mat:'Metal',shape:'Cylinder',refl:.12});
  m.piece('lid','Root',J(put(lat([[.33,0],[.35,.01],[.35,.04],[.31,.06],[.25,.14],[.15,.21],[.07,.24],[.05,.27],[.075,.3],[.09,.34],[.06,.385],[.02,.4],[0,.4]],36,.006),.015,.56,0,.05,.3,0)),{color:'#a67d34',mat:'Metal',shape:'Cylinder',refl:.12});
  m.piece('holes','Root',J(holes),{color:'#14100c',mat:'SmoothPlastic',shape:'Ball',shadow:false,ao:false});
  m.piece('bands','Root',J([.2,.3,.47].map((y,i)=>put(tor([.345,.402,.36][i],.008,36,4),0,y,0,PI/2,0,0))),{color:'#6b4f1f',mat:'Metal',shape:'Cylinder',shadow:false});out.push(m)}
 {// ---- desert rose: sand crystal grown in cupped blades, ring inside ring like a flower made of biscuit
  const m=k.model('still_rose',{height:.6,...S}).bone('Root',null,[0,0,0]);const bl=[];
  for(const[n,d,lean,r0,y0]of[[5,.05,.35,.13,.2],[8,.13,.62,.16,.15],[11,.22,.9,.17,.09],[13,.3,1.15,.15,.05]])for(let i=0;i<n;i++){const az=i/n*TAU+R.r(-.22,.22)+d*9,r=r0*R.r(.8,1.2),ln=lean+R.r(-.14,.14);
   const g=tone(deform(ball(r,.014+r*.03,r*R.r(.8,1),14,5),(x,y,z)=>[x,y+.35*(x*x+z*z)/r+.012*sin(x*17+i)*sin(z*13),z]),(x,y,z)=>lerp(.5,1.14,ss(.25,1,hypot(x,z)/r))*lerp(.86,1.05,n2(x*30+i,z*30)));
   // stand the blade up (its face toward the middle), lean it outward, send it round
   bl.push(put(put(put(g,0,0,0,0,0,PI/2-ln),d+R.r(-.02,.02),y0+r*.5*cos(ln),0),0,0,0,0,az,0))}
  m.piece('blades','Root',J(bl),{color:'#a08c72',mat:'Sandstone',shape:'Ball'});m.piece('core','Root',J(deform(ball(.3,.1,.27,14,6),(x,y,z)=>[x,max(0,y+.07),z])),{color:'#6f6152',mat:'Sandstone',shape:'Ball'});out.push(m)}
 {// ---- almanac card: our own engraving, a crooked wand across a horned moon. Ink is raised a hair so it reads in any light
  const m=k.model('still_card',{height:.05,...S}).bone('Root',null,[0,0,0]);const W=1.9,H=3.0,L=[];
  const curl=(x,z)=>.012+.07*ss(.55,1,(x/(W/2)+z/(H/2))/2+.35)**2+.004*sin(x*5+z*3);
  m.piece('card','Root',twoSided(tone(surf((u,v)=>{const x=(u-.5)*W,z=(v-.5)*H;return[x,curl(x,z),z]},10,14),(x,y,z)=>lerp(.8,1.03,fbm(x*3+2,z*3,3))*lerp(.74,1,ss(0,.12,min(W/2-abs(x),H/2-abs(z)))))),{color:'#bfa97c',mat:'Plaster',shape:'Block',ao:false});
  const line=(a,b,c,d,w=.014)=>L.push([a,b,c,d,w]),poly=(pts,w)=>{for(let i=0;i<pts.length-1;i++)line(...pts[i],...pts[i+1],w)},arcP=(cx,cy,r,a0,a1,n=18)=>Array.from({length:n+1},(_,i)=>{const a=lerp(a0,a1,i/n);return[cx+cos(a)*r,cy+sin(a)*r]});
  // double border with corner ticks
  for(const[i,w]of[[.1,.02],[.16,.008]]){const x=W/2-i,y=H/2-i;poly([[-x,-y],[x,-y],[x,y],[-x,y],[-x,-y]],w)}
  for(const sx of[-1,1])for(const sy of[-1,1])poly([[sx*(W/2-.16),sy*(H/2-.34)],[sx*(W/2-.34),sy*(H/2-.34)],[sx*(W/2-.34),sy*(H/2-.16)]],.008);
  // horned moon, hatched night, the wand, seven stars
  const cy=-.1;poly(arcP(0,cy,.56,-.35*PI,1.35*PI,30),.02);poly(arcP(.2,cy+.14,.44,-.2*PI,1.2*PI,26),.012);
  for(let i=-9;i<=9;i++){const x=i*.085,h=Math.sqrt(max(0,.5-x*x))*.98;if(abs(x)>.3||i%2)line(x,cy-h,x-.05,cy+h*.2-.25,.005)}
  line(-.62,cy-.78,.6,cy+.66,.03);line(-.62,cy-.78,-.5,cy-.63,.05);poly(arcP(.6,cy+.66,.07,0,TAU,8),.008);
  for(const[x,y,s]of[[-.55,.95,.07],[.5,-.85,.06],[-.7,.2,.045],[.68,.1,.05],[.1,1.02,.04],[-.25,-.98,.045],[.62,.98,.035]]){line(x-s,y,x+s,y,.01);line(x,y-s,x,y+s,.01);line(x-s*.6,y-s*.6,x+s*.6,y+s*.6,.006);line(x-s*.6,y+s*.6,x+s*.6,y-s*.6,.006)}
  const ink=flatUp(J(quadsZ(L),put(text('IX',.16,{w:.2}),0,1.28,0),put(text('THE MAKER',.13,{w:.2}),0,-1.25,0)),0,0,0,0);
  m.piece('ink','Root',move(ink,(x,y,z)=>[x,curl(x,z)+.004,z]),{color:'#2b2320',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});out.push(m)}
 {// ---- the bench lamp, in two models so that the arm can swing: a weighted brass foot and post, and an arm with an enamelled hood and a bull's-eye lens
  const m=k.model('still_lamp_base',{height:2,...S}).bone('Root',null,[0,0,0]);
  m.piece('foot','Root',J(lat([[0,0],[.34,0],[.36,.02],[.36,.05],[.3,.07],[.2,.1],[.12,.16],[.1,.22],[.13,.25],[.13,.28],[.07,.31],[.05,.36],[.045,.5],[0,.5]],40,.006)),{color:'#8f6c2c',mat:'Metal',shape:'Cylinder',refl:.12});
  m.piece('post','Root',J(lat([[.034,.45],[.034,1.78],[.05,1.8],[.055,1.84],[.05,1.88],[.03,1.9],[0,1.9]],16,.004),[.8,1.1,1.4].map(y=>put(tor(.036,.006,16,4),0,y,0,PI/2,0,0))),{color:'#a67d34',mat:'Metal',shape:'Cylinder',refl:.12});
  m.piece('felt','Root',J(put(new T.CylinderGeometry(.35,.35,.012,28),0,.004,0)),{color:'#2f4a3e',mat:'Fabric',shape:'Cylinder',shadow:false});out.push(m);
  // arm: origin = the pivot on top of the post. It reaches along -Z, the hood hangs at the end and looks down and forward; a counterweight rides behind
  const a=k.model('still_lamp_arm',{height:1,...S}).bone('Root',null,[0,0,0]);const tilt=.86,hx=0,hy=-.06,hz=-1.22;
  const H=g=>put(put(g,0,0,0,tilt-PI,0,0),hx,hy,hz); // +Y of the lathe becomes the direction the light leaves
  a.piece('arm','Root',J(rod([0,0,.34],[0,0,-1.2],.022,10),put(ball(.085,.085,.11,14,10),0,0,.4),put(lat([[0,-.03],[.06,-.03],[.065,0],[.06,.03],[0,.03]],20,.004),0,0,0),put(ball(.04,.04,.04,10,8),0,-.01,-1.21),rod([0,-.01,-1.21],[hx,hy,hz],.016,8),
    put(tor(.03,.007,14,5),0,.03,-.6,PI/2,0,0)),{color:'#a67d34',mat:'Metal',shape:'Cylinder',refl:.12});
  a.piece('hood','Root',J(H(lat([[.07,-.02],[.085,0],[.1,.06],[.17,.2],[.27,.36],[.3,.43],[.31,.45],[.3,.455],[.29,.44]],36,.004))),{color:'#2f5a49',mat:'SmoothPlastic',shape:'Cylinder',refl:.22});
  a.piece('lining','Root',J(H(put(twoSided(lathe([[.065,-.005],[.095,.06],[.165,.2],[.265,.36],[.29,.43]],32)),0,.006,0))),{color:'#e9d9ae',mat:'SmoothPlastic',shape:'Cylinder',shadow:false,ao:false});
  a.piece('cap','Root',J(H(put(lat([[0,0],[.075,0],[.08,-.02],[.07,-.05],[.045,-.07],[.05,-.09],[.03,-.11],[0,-.115]],24,.004),0,-.02,0)),Array.from({length:8},(_,i)=>H(put(sh(ball(.012,.018,.006,5,3),.2),cos(i/8*TAU)*.074,-.04,sin(i/8*TAU)*.074,0,-i/8*TAU+PI/2,0)))),{color:'#8f6c2c',mat:'Metal',shape:'Cylinder',refl:.12});
  a.piece('lens','Root',J(H(put(ball(.12,.05,.12,20,8),0,.25,0))),{color:'#ffdca8',mat:'Neon',shape:'Ball',shadow:false,ao:false});out.push(a)}
 return out};
