// Day one: a tiny handcart, second-hand twice over. Origin = ground under its middle, front (customers) to -Z, counter top at y 2.62. Owner: inside (row SHOP).
// cart_tiny: bed of odd planks, two spoked wheels that do not match, shafts and a prop leg to the shopkeeper's side, Gran's cloth, a patched awning on four thin poles.
import {bx,rb,cy,one,wood,metal,rod,beam} from './_shop_lib.mjs';
import {photo} from './_real.mjs';
import {Bag} from './shop_real.mjs';import {noise} from './_nature.mjs';import {hypot,ss} from '../lib/kit.mjs';
import {surf,twoSided,cb,put,J,shade,ball,tor,tube,rng,lerp,cl,sin,cos,PI,abs,exp,min,max} from './_props.mjs';
export default k=>{const M=[],R=rng(41);
 const W=4.7,D=2.1,TOP=2.62,B0=1.32; // bed bottom
 const old=(g,v=1,mud=0)=>{const s=R.r(0,20);return shade(g,(x,y,z)=>v*(1+.06*sin(x*2.3+s)+.05*sin(y*11+z*3+s))*(1-mud*exp(-y/.55)))};
 // one skin, turned to face up and out: two skins in the same place flicker
 const up=g=>{const n=(g.index?g.toNonIndexed():g);n.computeVertexNormals();const p=n.attributes.position,q=n.attributes.normal;let y=0;for(let i=0;i<q.count;i++)y+=q.getY(i);if(y<0){for(const t of Object.values(n.attributes))for(let i=0;i<t.count;i+=3)for(let j=0;j<t.itemSize;j++){const k=(i+1)*t.itemSize+j,l=(i+2)*t.itemSize+j,h=t.array[k];t.array[k]=t.array[l];t.array[l]=h}n.computeVertexNormals()}return n};
 const up2=g=>twoSided(g);
 const cloth=(c,o={})=>({color:c,mat:'Fabric',shape:'Block',...o});
 { const pale=[],mid=[],dark=[],iron=[],nail=[];const bins=[pale,mid,dark];const any=()=>bins[Math.floor(R.r(0,2.999))];
  // sides: three planks a side, not one of them the same width; the front a little proud, chewed at the ends
  const hs=[[0,.38],[.4,.33],[.75,.42]];
  for(const[y,h]of hs){for(const s of[-1,1]){any().push(old(rb(W-.12+R.r(-.03,.06),h-.025,.13,R.r(-.03,.03),B0+y+h/2,s*(D/2-.065),0,0,R.r(-.006,.006),.025),R.r(.85,1.1),.18));any().push(old(rb(.13,h-.025,D-.27,s*(W/2-.12),B0+y+h/2,0,0,0,0,.025),R.r(.85,1.1),.18))}}
  // corner stiles, chamfered, and one split and bound with wire
  for(const sx of[-1,1])for(const sz of[-1,1])dark.push(old(rb(.2,1.36,.2,sx*(W/2-.14),B0+.6,sz*(D/2-.02),0,0,0,.035),.95,.15));
  for(const sx of[-1,0,1])dark.push(old(rb(.17,1.18,.07,sx*(W/2-1.25),B0+.6,-D/2-.03,0,0,0,.02),1.02,.15));
  for(let i=0;i<4;i++)iron.push(put(tor(.145,.012,12,5),W/2-.14,B0+.75+i*.045,-D/2-.02,PI/2,0,0));
  // floor and undercarriage
  mid.push(old(rb(W-.2,.1,D-.2,0,B0+.02,0),.6,0));for(const z of[-.6,.6])dark.push(old(rb(W+.1,.2,.18,0,B0-.1,z,0,0,0,.03),.9,.2));for(const x of[-1.7,1.7])dark.push(old(rb(.16,.18,D+.2,x,B0-.26,0,0,0,0,.03),.85,.2));
  dark.push(old(rb(W+.35,.2,.2,0,1.12,0,0,0,0,.04),.85,.3));
  // the counter: four boards lying on it, polished in the middle by elbows
  let z=-D/2-.17;const ws=[.66,.52,.7,.57];for(const w of ws){const s=R.r(0,9);(z<0?pale:mid).push(shade(rb(W+.42+R.r(-.08,.08),.1,w-.02,R.r(-.04,.04),TOP-.05+R.r(-.006,.006),z+w/2,0,0,0,.022),x=>1)&&shade(rb(W+.42+R.r(-.08,.08),.1,w-.02,R.r(-.04,.04),TOP-.05,z+w/2,0,0,0,.022),(x,y,q)=>(.92+.2*exp(-x*x/2.2))*(1+.05*sin(q*14+s)+.04*sin(x*1.6+s))));for(const x of[-W/2+.14,-1.1,1.1,W/2-.14])for(const d of[-.14,.14])nail.push(put(cy(.024,.03,.03,7),x+R.r(-.03,.03),TOP+.002,z+w/2+d));z+=w}
  // straps, bolts
  for(const x of[-W/2+.36,W/2-.36]){iron.push(rb(.13,1.2,.03,x,B0+.6,-D/2-.075,0,0,0,.01));for(const y of[.15,.58,1.0])nail.push(put(ball(.045,.045,.03,8,5),x,B0+y,-D/2-.1))}
  // shafts to the shopkeeper, a grip worn pale, and the leg it stands on
  for(const s of[-1,1]){dark.push(old(beam([s*1.55,1.5,.9],[s*1.4,2.0,3.0],.17,.15),1.05));dark.push(old(beam([s*1.6,1.35,.95],[s*1.72,.02,1.25],.17,.17),.9,.3))}
  pale.push(shade(put(cy(.075,.075,2.95,10),0,2.0,3.02,0,0,PI/2),x=>.85+.3*exp(-x*x/.8)));
  // poles: ash saplings, not straight, front pair taller
  const poles=[];for(const sx of[-1,1])for(const sz of[-1,1]){const x=sx*(W/2-.1),z0=sz*(D/2-.08),h=sz<0?7.05:6.35;poles.push(old(tube([[x,B0+.3,z0],[x+.05*sx,3.6,z0+.05],[x-.03*sx,5.2,z0-.04],[x,h,z0+sz*.12]],.068,14,8),R.r(.9,1.1)))}
  poles.push(old(tube([[-W/2-.35,7.02,-D/2-.05],[0,6.93,-D/2-.05],[W/2+.35,7.05,-D/2-.05]],.06,12,7)),old(tube([[-W/2-.35,6.33,D/2+.05],[0,6.27,D/2+.05],[W/2+.35,6.36,D/2+.05]],.06,12,7)));
  // twine where pole meets pole
  const tw=[];for(const sx of[-1,1])for(const[z,y]of[[-D/2-.05,7],[D/2+.05,6.32]])for(let i=0;i<4;i++)tw.push(put(tor(.085,.014,10,5),sx*(W/2-.1)+(i-1.5)*.03,y-.05+(i%2)*.03,z,0,i%2?.5:-.5,0));
  for(let i=0;i<5;i++)tw.push(put(tor(.105,.013,10,5),-W/2+.1,3.05+i*.03,-D/2+.08,PI/2,0,0));
  M.push(one(k,'cart_tiny',7.1,[['pale',J(pale),wood('#9c7850')],['mid',J(mid),wood('#7a5a3c')],['dark',J(dark),wood('#5b4029')],['poles',J(poles),wood('#8f7350')],['iron',J(iron),{...metal('#3a3531'),shadow:false}],['nails',J(nail),{...metal('#4a433c'),shadow:false}],['twine',J(tw),cloth('#b79c6b',{shadow:false})]]))}
 // ── wheels: origin = hub, axle along X, outside to +X. a: the good one. b: off some other cart, a spoke splinted with twine
 const wheel=(name,r,n,sp,paint)=>{const fe=[],sk=[],hub=[],ir=[],tw=[],s0=R.r(0,9);
  const mud=(g,v=1)=>shade(g,(x,y,z)=>v*(1-.42*exp(-(y+r)/.42))*(1+.05*sin(y*9+z*7+s0)));
  const seg=n/2;for(let i=0;i<seg;i++){const a0=i/seg*2*PI+.012,a1=(i+1)/seg*2*PI-.012;fe.push(mud(surf((u,v)=>{const a=lerp(a0,a1,v),q=u*2*PI,ro=r-.1+.085*cos(q),x=.085*sin(q)*1.05;return[x,cos(a)*ro,sin(a)*ro]},9,7),R.r(.92,1.08)))}
  ir.push(mud(surf((u,v)=>{const a=v*2*PI,q=u*2*PI,ro=r+.0+.02*cos(q),x=.085*max(-1,min(1,1.5*sin(q)));return[x,cos(a)*ro,sin(a)*ro]},8,44),1));
  for(let i=0;i<n;i++){const a=(i+.5)/n*2*PI,l=r-.32,odd=sp&&i==3;sk.push(mud(put(put(shade(cy(.036,.056,l,8),()=>odd?1.35:R.r(.92,1.08)),0,.16+l/2,0),0,0,0,a,0,0)));if(odd)for(let j=0;j<6;j++)tw.push(put(put(tor(.058,.012,10,5),0,.5+j*.028,0,PI/2,0,0),0,0,0,a,0,0))}
  hub.push(put(k.lathe([[0,-.2],[.12,-.2],[.13,-.12],[.19,-.08],[.2,.08],[.14,.13],[.12,.24],[.08,.27],[0,.27]],18),0,0,0,0,0,-PI/2));ir.push(put(tor(.135,.014,18,6),.17,0,0,0,PI/2,0),put(tor(.2,.014,18,6),.0,0,0,0,PI/2,0),put(cy(.05,.05,.1,10),.3,0,0,0,0,PI/2));
  M.push(one(k,name,2*r,[['felloe',photo(J(fe),'beam',3,{grain:'y'}),wood(paint)],['spokes',photo(J(sk),'beam',3,{grain:'y'}),wood(paint,{shadow:false})],['hub',photo(J(hub),'beam',3),wood('#a88e74')],['tyre',J(ir),metal('#38332f')],...(tw.length?[['twine',J(tw),cloth('#b79c6b',{shadow:false})]]:[])]))};
 wheel('cart_wheel_a',1.2,12,false,'#b0605a');wheel('cart_wheel_b',1.2,10,true,'#c4ad8c');
 // ── the awning: old sailcloth in seven strips, sun-bleached, hanging between its two rails, with patches sewn on. Same origin as the cart
 { const L=W+.75,N=7,cr=[],gr=[],pt=[],st=[];const z0=-D/2-.95,z1=D/2+.28;
  const at=(u,v)=>{const x=(u-.5)*L,q=v;let z,y;const edge=.17; // v: 0 = the hanging front edge, .17 = front rail, 1 = back rail
   if(q<edge){const t=q/edge;z=lerp(-D/2-.2,-D/2-.05,t);y=7.04-.62*(1-t)+.06*sin(x*3.1)*(1-t);z+=.09*sin(x*4.3)*(1-t)}
   else{const t=(q-edge)/(1-edge);z=lerp(-D/2-.05,z1,t);y=lerp(7.1,6.4,t)-.3*sin(t*PI)*(1-.25*cos(x*2.1))-.03*sin(x*7)*sin(t*PI)}
   const ragged=q<.001?.05*abs(sin(x*6.5)):0;return[x,y+ragged,z]};
  for(let i=0;i<N;i++){const u0=i/N,u1=(i+1)/N,s=R.r(0,9),v0=R.r(.92,1.06);const g=shade(twoSided(surf((u,v)=>at(lerp(u0,u1,u),v),5,22)),(x,y,z)=>v0*(1-.16*exp(-((z-.1)**2)/.5))*(1+.05*sin(x*5+z*3+s)+.04*sin(z*13+s))*(z<-D/2-.1?.93:1));(i%2?cr:gr).push(g);if(i)for(let j=0;j<30;j++){const p=at(u0,.02+j/30*.96);st.push(put(bx(.05,.008,.022),p[0],p[1]+.012,p[2],0,R.r(-.4,.4),0))}}
  const patch=(u0,v0,w,h,rot)=>{const c=[],m=at(u0,v0);const g=surf((u,v)=>{const a=(u-.5)*w,b=(v-.5)*h,x=a*cos(rot)-b*sin(rot),z=a*sin(rot)+b*cos(rot),p=at(u0+x/L,v0+z/(z1+D/2)*.83);return[p[0],p[1]+.022,p[2]]},5,5);pt.push(twoSided(g));for(let j=0;j<20;j++){const e=j/20*4,sd=Math.floor(e),t=e-sd-.5,a=(sd==0?t:sd==1?.46:sd==2?-t:-.46)*w,b=(sd==0?-.46:sd==1?t:sd==2?.46:-t)*h,x=a*cos(rot)-b*sin(rot),z=a*sin(rot)+b*cos(rot),p=at(u0+x/L,v0+z/(z1+D/2)*.83);st.push(put(bx(.02,.01,.08),p[0],p[1]+.036,p[2],0,(sd%2?PI/2:0)+rot,0))}};
  patch(.3,.55,.8,.7,.2);patch(.72,.4,.55,.6,-.3);patch(.86,.75,.5,.45,.5);
  M.push(one(k,'cart_awning',7.1,[['cream',J(cr),cloth('#c9b78e')],['green',J(gr),cloth('#4a6350')],['patches',J(pt),cloth('#8a4a36',{shadow:false})],['stitches',J(st),cloth('#e6d8b2',{shadow:false})]]))}
 // ── Gran's cloth: runs over the counter and hangs down the front in folds, a stitched border and a fringe. Same origin as the cart
 { const w=2.7,at=(u,v)=>{const x=(u-.5)*w,L1=1.75,t=v*3.05;if(t<L1)return[x,TOP+.03+.012*sin(x*7+t*5),D/2-.05-t*1.36];const h=t-L1,f=min(1,h*2);return[x*(1+.03*f*sin(h*3)),TOP+.02-h,-D/2-.2-.05*f+.055*f*sin(x*8.2+.5)+.02*f*sin(x*17)]};
  const fr=[],q0=surf(at,34,30),rug=(()=>{const g=up(shade(q0,(x,y,z)=>(1+.13*sin(x*8.2+.5+PI/2)*(y<TOP-.1?1:0))*(y>TOP-.05?1.04+.1*exp(-x*x):1))),P=g.attributes.position,U=new Float32Array(P.count*2);
   for(let i=0;i<P.count;i++){const x=P.getX(i),y=P.getY(i),z=P.getZ(i),t=y>TOP-.02?D/2-.05-z:1.75+max(0,TOP+.02-y);U[i*2]=cl(.012+(3.05-t)*.172,.004,.996);U[i*2+1]=cl(x/2.72+.5,.004,.996)}g.setAttribute('uv',new k.T.Float32BufferAttribute(U,2));g.userData.skin='room_rug';return g})(); // the old family runner: one end of a real rug, its border hanging down the front
  for(let i=0;i<46;i++){const p=at((i+.5)/46,1);fr.push(put(cy(.009,.014,.15,4),p[0],p[1]-.07,p[2],R.r(-.15,.15),0,R.r(-.15,.15)))}
  M.push(one(k,'cart_cloth',2.7,[['cloth',rug,cloth('#e8dccb')],['fringe',J(fr),cloth('#c9ad74',{shadow:false})]]))}
 // ── the chopping block: ridged bark, a sawn face hacked and grey at the rim, pale where the axe lands, chips and needles about its foot. Top at y 2.2 (third chat; the first one had been inside out)
 { const nz=(x,y,z)=>noise(x,y,z),rad=(a,y)=>1.0+.06*sin(a*3+1)+.045*sin(a*5+2)+.2*exp(-y/.3)*(1+.55*sin(a*4+.5)),ridge=(a,y)=>{const t=a*11+1.4*nz(cos(a)*2,y*.9,sin(a)*2)*2.2;return abs(sin(t))**.7*(.65+.35*nz(a*4,y*2.2,7))};
  const bark=new Bag('oak'),face=new Bag('beam'),chips=new Bag('beam');
  bark.grid((u,v)=>{const a=v*2*PI,y=u*2.33-.15,r=rad(a,max(0,y))-.05+.085*ridge(a,y)+.02*nz(cos(a)*6,y*5,sin(a)*6);return[cos(a)*r,y,sin(a)*r]},38,130,{uv:(u,v,p)=>[v*2.9,p.y/2.3],c:(u,v,p,n)=>{const a=v*2*PI;return lerp(.42,1.12,ridge(a,p.y))*lerp(.55,1,ss(-.05,.5,p.y))}});
  const cut=(x,z)=>{let d=0;for(let i=0;i<13;i++){const a=i*2.4,cx=.12+.34*sin(i*7.3),cz=-.1+.34*cos(i*4.1),X=(x-cx)*cos(a)+(z-cz)*sin(a),Z=-(x-cx)*sin(a)+(z-cz)*cos(a);d=max(d,exp(-((Z/.013)**2))*(abs(X)<.16+.05*sin(i)?1:0))}return d},hit=(x,z)=>exp(-((x-.12)**2+(z+.1)**2)/.12);
  face.grid((u,v)=>{const a=v*2*PI,t=1-u,r=(rad(a,2.05)+.0)*t,x=cos(a)*r,z=sin(a)*r;return[x,2.2-.045*hit(x,z)-.05*t**14-.03*cut(x,z)+.012*nz(x*3,1,z*3)-.05*max(0,t>.25?exp(-(((Math.atan2(sin(a-.8),cos(a-.8)))/.035)**2))*t:0),z]},36,100,{uv:(u,v,p)=>[p.x*.16+.42,p.z*.16+.58],c:(u,v,p)=>{const r=hypot(p.x,p.z),a=Math.atan2(p.z,p.x);return(.8+.12*sin(r*52+1.4*sin(a*3)+nz(p.x*2,3,p.z*2)*3))*(1+.28*hit(p.x,p.z))*(1-.55*cut(p.x,p.z))*lerp(1,.6,ss(.78,1.02,r))*(1-.45*exp(-((Math.atan2(sin(a-.8),cos(a-.8))/.05)**2))*ss(.2,.5,r))}});
  for(let i=0;i<46;i++){const a=R.r(0,6.28),r=R.r(1.15,2.1),l=R.r(.08,.26),w=R.r(.03,.09),yw=R.r(0,6.28),y=.05+R.r(0,.04),cx=cos(a)*r,cz=sin(a)*r,q=R.r(-.35,.35);chips.grid((u,v)=>{const x=(u-.5)*l,z=(v-.5)*w*(1-.5*u);return[cx+cos(yw)*x-sin(yw)*z,y+x*q+.02*sin(u*3),cz+sin(yw)*x+cos(yw)*z]},2,1,{flip:true,uv:(u,v)=>[v*w/2+i*.13,u*l/2+i*.21],c:1.1})}
  M.push(one(k,'cart_stump',2.2,[['bark',bark.geo(),wood('#d2c4b2')],['face',face.geo(),wood('#dcc096')],['chips',chips.geo(),wood('#e6cba0',{shadow:false})]]))}
 // ══ SHOP TWO: the bigger sister. Origin = ground under its middle, front to -Z, counter top at y 3.62 ══════════════════════════════════
 { const W=9.8,D=2.9,TOP=3.62,B0=1.55,dark=[],mid=[],pale=[],paint=[],gilt=[],iron=[],nail=[],poles=[],tw=[];
  const rub=(g,v=1)=>{const q=R.r(0,20);return shade(g,(x,y,z)=>v*(1+.07*sin(x*3.1+q)+.05*sin(y*9+q)+.04*sin(x*17+y*5))*(.78+.22*cl((y-B0)/.7)))};
  // framed front and back: five panels of old green paint, a rolled moulding, a gilt wand carved crooked in the middle one, stars in the rest
  const n=5,pw=(W-.3)/n;for(const s of[-1,1]){const z=s*(D/2-.08);
   for(const[y,h]of[[.13,.26],[1.86,.28]])dark.push(old(rb(W,h,.18,0,B0+y,z,0,0,0,.035),1,.12));
   for(let i=0;i<=n;i++)dark.push(old(rb(.22,1.5,.17,-W/2+.15+pw*i,B0+1,z,0,0,0,.035),R.r(.92,1.08),.12));
   for(let i=0;i<n;i++){const x=-W/2+.15+pw*(i+.5),a=pw-.24;for(let j=0;j<4;j++)paint.push(rub(rb(a/4-.012,1.44,.06,x-a/2+a/8+j*a/4,B0+1,z-s*.02,0,0,0,.014),R.r(.9,1.1)));
    if(s<0){for(const t of[-1,1])mid.push(old(put(cy(.045,.045,1.42,7),x+t*(a/2-.04),B0+1,z-.05)),old(put(cy(.045,.045,a,7),x,B0+1+t*.69,z-.05,0,0,PI/2)));
     if(i==2){gilt.push(shade(tube([[x-.62,B0+.62,z-.09],[x-.25,B0+.82,z-.11],[x-.02,B0+.98,z-.1],[x+.12,B0+1.2,z-.11],[x+.55,B0+1.36,z-.09]],.05,22,8),(a1,y)=>.8+.35*cl((y-B0-.6)/.8)));for(const[q,w,r]of[[.72,1.5,.09],[.86,1.28,.05],[.5,1.56,.045]])gilt.push(...[0,1].map(k2=>put(ball(r*.28,r*1.5,.025,8,5),x+q,B0+w,z-.07,0,0,k2*PI/2)))}
     else for(let k2=0;k2<8;k2++)gilt.push(shade(put(put(ball(.045,.2,.035,8,5),0,.2,0),x,B0+1,z-.055,0,0,k2*PI/4),()=>k2%2?1.05:.82))}}}
  for(const s of[-1,1])for(let j=0;j<4;j++)mid.push(old(rb(.13,.48,D-.3,s*(W/2-.1),B0+.27+j*.49,0,0,0,0,.025),R.r(.88,1.1),.15));
  mid.push(old(rb(W-.2,.12,D-.2,0,B0+.05,0),.6));for(const z of[-.85,.85])dark.push(old(rb(W+.1,.26,.24,0,B0-.13,z,0,0,0,.04),.9,.25));for(const x of[-3.4,0,3.4])dark.push(old(rb(.2,.2,D+.2,x,B0-.34,0,0,0,0,.03),.85,.25));dark.push(old(rb(W+.75,.26,.26,0,1.42,0,0,0,0,.05),.85,.3));
  // counter: five boards, each its own colour, oiled and rubbed; a lip on the customers' side
  let z=-D/2-.2;const ws=[.6,.72,.58,.74,.66];ws.forEach((w,i)=>{const q=R.r(0,9);(i%2?mid:pale).push(shade(rb(W+.6+R.r(-.06,.06),.12,w-.018,0,TOP-.06,z+w/2,0,0,0,.025),(x,y,k2)=>(.9+.18*exp(-x*x/9))*(1+.05*sin(k2*13+q)+.04*sin(x*1.3+q))));for(const x of[-W/2+.2,-2.6,0,2.6,W/2-.2])for(const d of[-.16,.16])nail.push(put(cy(.026,.032,.02,7),x+R.r(-.04,.04),TOP+.001,z+w/2+d));z+=w});
  dark.push(old(rb(W+.66,.17,.09,0,TOP-.07,-D/2-.235,0,0,0,.03)));
  // props, shafts
  for(const sx of[-1,1])for(const sz of[-1,1])dark.push(old(beam([sx*3.7,1.45,sz*.9],[sx*3.85,.02,sz*1.25],.24,.24),.9,.35));for(const s of[-1,1])dark.push(old(beam([W/2-.4,1.7,s*.8],[W/2+2.2,2.25,s*.7],.2,.18),1.05));pale.push(shade(put(cy(.09,.09,1.9,10),W/2+2.15,2.24,0,PI/2,0,0),(x,y,k2)=>.85+.3*exp(-k2*k2/.3)));
  // turned posts, rails, bent ash ribs, a shelf
  for(const sx of[-1,1])for(const sz of[-1,1])poles.push(old(put(k.lathe([[.14,0],[.14,.3],[.09,.36],[.13,.46],[.085,.6],[.1,2.2],[.085,3.9],[.13,4.05],[.08,4.15],[.12,4.3],[.12,5.1],[0,5.1]],14),sx*4.75,TOP,sz*1.3),R.r(.92,1.08)));
  const arc=t=>{const z2=lerp(-2.45,2.15,t);return[8.72+1.35*sin(PI*lerp(.13,.9,t))-.45,z2]};
  for(const sz of[-1,1])dark.push(old(rb(10.6,.2,.16,0,8.62,sz*1.3,0,0,0,.04)));for(const x of[-5.1,-2.55,0,2.55,5.1]){const pts=[];for(let i=0;i<=8;i++){const[y,q]=arc(i/8);pts.push([x,y-.09,q])}poles.push(old(tube(pts,.055,20,7),R.r(.9,1.1)))}
  for(const sx of[-1,1])for(let i=0;i<4;i++)tw.push(put(tor(.13,.015,12,5),sx*4.75,8.5+i*.035,-1.3,PI/2,0,0));
  for(const x of[-W/2+.4,W/2-.4]){iron.push(rb(.15,2,.03,x,B0+1,-D/2-.03,0,0,0,.01));for(const y of[.2,1,1.8])nail.push(put(ball(.055,.055,.035,8,5),x,B0+y,-D/2-.055))}
  M.push(one(k,'cart_big',10.2,[['dark',photo(J(dark),'beam',4.5),wood('#8f7862')],['mid',photo(J(mid),'beam',4.5,{shift:.31}),wood('#c2a688')],['pale',photo(J(pale),'beam',4.5,{shift:.57}),wood('#ead4b4')],['paint',photo(J(paint),'board',5),wood('#5f8f7c')],['gilt',J(gilt),{...metal('#b08a45'),shadow:false}],['posts',photo(J(poles),'beam',4,{grain:'y'}),wood('#cdb293')],['iron',J(iron),{...metal('#3a3531'),shadow:false}],['nails',J(nail),{...metal('#4a433c'),shadow:false}],['twine',J(tw),cloth('#b79c6b',{shadow:false})]]));
  // its canopy: bowed over the ribs, sagging between them; a valance in tongues with a worn braid
  const L=11.3,N=11,ox=[],cr=[],br=[],st=[];
  const cat=(u,v)=>{const x=(u-.5)*L,E=.16;if(v<E){const t=v/E,q=abs(sin(u*N*PI)),h=(.52+.36*Math.sqrt(q));const[y0,z0]=arc(0);return[x,y0-h*(1-t),z0-.05*(1-t)+.07*sin(x*2.9)*(1-t)]}const t=(v-E)/(1-E),[y,z2]=arc(t),sg=abs(((x+5.1)/2.55%1+1)%1-.5)*2;return[x,y+.02-.13*(1-sg*sg)*sin(PI*cl(t))-.02*sin(x*9),z2]};
  for(let i=0;i<N;i++){const q=R.r(0,9),v0=R.r(.9,1.06);const g=shade(up2(surf((u,v)=>cat((i+u)/N,v),8,26)),(x,y,z2)=>v0*(1+.05*sin(x*5+z2*3+q)+.04*sin(z2*12+q))*(1+.14*exp(-((z2)**2)/2)));(i%2?cr:ox).push(g);if(i)for(let j=0;j<34;j++){const p=cat(i/N,.02+j/34*.96);st.push(put(bx(.05,.008,.022),p[0],p[1]+.012,p[2],0,R.r(-.4,.4),0))}}
  for(let i=0;i<110;i++){const p=cat((i+.5)/110,.006);br.push(put(ball(.055,.03,.02,5,3),p[0],p[1],p[2]-.02,0,0,i%2?.5:-.5))}
  M.push(one(k,'cart_canopy',10.2,[['ox',photo(J(ox),'canvas',1.3),cloth('#74332f')],['cream',photo(J(cr),'canvas',1.3,{shift:.4}),cloth('#c4b591')],['braid',J(br),cloth('#a98a4a',{shadow:false})],['stitches',J(st),cloth('#ddcda4',{shadow:false})]]))}
 // ── a pavement board: two slates in chewed frames, chained so that they cannot slide apart. Front to -Z
 { const f=[],sl=[],ch=[];for(const s of[-1,1]){const T1=g=>put(g,0,0,s*.62,s*.19,0,0);for(const x of[-1,1])f.push(T1(old(rb(.2,3.4,.12,x*1.05,1.7,0,0,0,0,.03),R.r(.9,1.1),.3)));for(const y of[.55,3.25])f.push(T1(old(rb(2.2,.22,.13,0,y,0,0,0,0,.03),R.r(.9,1.1),.2)));sl.push(T1(shade(put(cb(1.95,2.6,.05,.006),0,1.9,0),(x,y)=>1+.12*sin(x*3+y*2)+.08*sin(y*7-x*4))))}for(let i=0;i<9;i++)ch.push(put(tor(.045,.012,8,4),1.05,.95-.1*sin(i/8*PI),-.42+i*.105,0,i%2?PI/2:0,0));
  M.push(one(k,'cart_board',3.4,[['frame',J(f),wood('#6a4b30')],['slate',J(sl),{color:'#25292a',mat:'Slate',shape:'Block'}],['chain',J(ch),{...metal('#4a433c'),shadow:false}]]))}
 return M};
