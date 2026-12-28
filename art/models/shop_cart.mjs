// Day one: a tiny handcart, second-hand twice over. Origin = ground under its middle, front (customers) to -Z, counter top at y 2.62. Owner: inside (row SHOP).
// cart_tiny: bed of odd planks, two spoked wheels that do not match, shafts and a prop leg to the shopkeeper's side, Gran's cloth, a patched awning on four thin poles.
import {bx,rb,cy,one,wood,metal,rod,beam} from './_shop_lib.mjs';
import {surf,twoSided,cb,put,J,shade,ball,tor,tube,rng,lerp,cl,sin,cos,PI,abs,exp,min,max} from './_props.mjs';
export default k=>{const M=[],R=rng(41);
 const W=4.7,D=2.1,TOP=2.62,B0=1.32; // bed bottom
 const old=(g,v=1,mud=0)=>{const s=R.r(0,20);return shade(g,(x,y,z)=>v*(1+.06*sin(x*2.3+s)+.05*sin(y*11+z*3+s))*(1-mud*exp(-y/.55)))};
 // one skin, turned to face up and out: two skins in the same place flicker
 const up=g=>{const n=(g.index?g.toNonIndexed():g);n.computeVertexNormals();const p=n.attributes.position,q=n.attributes.normal;let y=0;for(let i=0;i<q.count;i++)y+=q.getY(i);if(y<0){for(const t of Object.values(n.attributes))for(let i=0;i<t.count;i+=3)for(let j=0;j<t.itemSize;j++){const k=(i+1)*t.itemSize+j,l=(i+2)*t.itemSize+j,h=t.array[k];t.array[k]=t.array[l];t.array[l]=h}n.computeVertexNormals()}return n};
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
  M.push(one(k,name,2*r,[['felloe',J(fe),wood(paint)],['spokes',J(sk),wood(paint,{shadow:false})],['hub',J(hub),wood('#5b4029')],['tyre',J(ir),metal('#38332f')],...(tw.length?[['twine',J(tw),cloth('#b79c6b',{shadow:false})]]:[])]))};
 wheel('cart_wheel_a',1.2,12,false,'#7a2f2a');wheel('cart_wheel_b',1.2,10,true,'#6d5a3f');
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
  const red=[],trim=[],fr=[];red.push(shade(up(surf(at,34,30)),(x,y,z)=>(1+.13*sin(x*8.2+.5+PI/2)*(y<TOP-.1?1:0))*(1+.05*sin(x*31))*(y>TOP-.05?1+.12*exp(-x*x):1)));
  for(const v of[.93,.9]){trim.push(twoSided(surf((a,b)=>{const p=at(a,v+b*.012);return[p[0],p[1],p[2]-.014]},34,1)))}for(let i=0;i<13;i++){const p=at((i+.5)/13,.84);trim.push(put(cb(.085,.085,.012,.002),p[0],p[1],p[2]-.016,0,0,PI/4))}
  for(let i=0;i<46;i++){const p=at((i+.5)/46,1);fr.push(put(cy(.009,.014,.15,4),p[0],p[1]-.07,p[2],R.r(-.15,.15),0,R.r(-.15,.15)))}
  M.push(one(k,'cart_cloth',2.7,[['cloth',J(red),cloth('#4e1a1d')],['trim',J(trim),cloth('#c9ad74',{shadow:false})],['fringe',J(fr),cloth('#c9ad74',{shadow:false})]]))}
 // ── the chopping stump: thick bark in ridges, a face hacked and grey at the rim, pale where the axe lands. Top at y 2.2
 { const rad=(a,y)=>1.02+.07*sin(a*3+1)+.05*sin(a*5+2)+.16*exp(-y/.35)*(1+.5*sin(a*5));
  const bark=surf((u,v)=>{const a=v*2*PI,y=u*2.16,r=rad(a,y)+.045*abs(sin(a*19+1.3*sin(y*2.6+a*2)))+.012*sin(y*17+a*7);return[cos(a)*r,y,-sin(a)*r]},16,120);
  const top=surf((u,v)=>{const a=v*2*PI,t=1-u,r=rad(a,2.2)*t*1.0,c=.05*exp(-((cos(a)*r-.1)**2+(sin(a)*r+.12)**2)/.12);return[cos(a)*r,2.2-c-.05*t**9,-sin(a)*r]},26,64);
  const cuts=[];for(let i=0;i<11;i++)cuts.push(rb(R.r(.2,.5),.012,.018,.1+R.r(-.4,.4),2.185,.05+R.r(-.4,.4),0,R.r(0,3),0,.004));
  const hv=(x,z)=>exp(-((x-.1)**2+(z-.12)**2)/.1);
  const crack=[-.6,1.1,2.9].map((a,i)=>beam([cos(a)*.35,2.19,sin(a)*.35],[cos(a+.08)*rad(-a,2.2)*.98,2.15,sin(a+.08)*rad(-a,2.2)*.98],.03-.006*i,.05));
  M.push(one(k,'cart_stump',2.2,[['bark',shade(bark,(x,y,z)=>{const a=Math.atan2(-z,x);return(.62+.5*abs(sin(a*19+1.3*sin(y*2.6+a*2))))*(1-.4*exp(-y/.3))}),{...wood('#5d4836')}],['face',shade(top,(x,y,z)=>{const r=Math.hypot(x,z);return(.8+.13*sin(r*46+sin(Math.atan2(z,x)*3))+.25*hv(x,z))*(r>.86?.72:1)*(1+.05*sin(Math.atan2(z,x)*24))}),wood('#b08d62')],['cuts',J(cuts,crack),wood('#4b3423',{shadow:false})]]))}
 return M};
