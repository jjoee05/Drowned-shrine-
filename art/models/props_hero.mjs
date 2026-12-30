// Hero props: lantern_hang (origin = TOP of the chain, 3 studs long), lantern_hand (bone Grip = top of the bail), lamp_post, till (keys face −Z), scales.
// The Neon piece called `flame` in every lit prop is what Atmosphere animates near the camera.
import {C,J,sh,lat,lathe,facet,cb,bx,tor,rod,pin,scroll,boss,chain,chainAt,coil,flameGeo,waxG,lean,move,limb,tube,surf,put,ball,cyl,text,scrib,bake,twoSided,rng,lerp,ss,sin,cos,PI,max,min,abs,T,V,extrude} from './_props.mjs';
const M={mat:'Metal'},ring=(n,f)=>Array.from({length:n},(_,i)=>f(i/n*2*PI,i));
export const glassO={color:C.glass,mat:'Glass',trans:.62,slot:'glass',shape:'Cylinder',shadow:false,ao:false};
export const flameO={color:C.flame,mat:'Neon',slot:'flame',shape:'Ball',shadow:false,ao:false};
function hang(k){const R=rng(11),m=k.model('lantern_hang',{height:3}).bone('Root',null,[0,0,0]),Y=-3,at=(g,y=0,x=0,z=0,...r)=>put(g,x,Y+y,z,...r),crook=g=>move(g,(x,y,z)=>[x+(y+1)*.022,y,z-(y+1)*.012]);
 // ceiling hook + chain
 m.piece('chain','Root',J(chain(8,.128,.021,.05),lat([[0,0],[.13,0],[.14,-.03],[.05,-.07],[0,-.075]],12)),{color:C.iron,...M,shape:'Cylinder',shadow:false});
 // roof: six flared panes, curled ridge ribs
 const roof=[[.05,1.72],[.1,1.7],[.115,1.62],[.17,1.56],[.2,1.46],[.27,1.38],[.4,1.29],[.56,1.24],[.575,1.2],[.54,1.17],[.4,1.17],[0,1.17]];
 const ribs=ring(6,a=>limb([[.13,1.6],[.21,1.48],[.29,1.385],[.42,1.3],[.57,1.245],[.66,1.27],[.685,1.34],[.64,1.375],[.61,1.33]].map(([r,y])=>[sin(a)*r,Y+y,cos(a)*r]),t=>.024*(1-.35*t),16,5));
 const vents=ring(6,a=>{const b=a+PI/6;return sh(put(ball(.03,.05,.012,8,6),sin(b)*.175,Y+1.5,cos(b)*.175,-.6,b,0),.18)});
 m.piece('roof','Root',crook(J(at(facet(roof,6)),vents,at(lat([[0,1.93],[.03,1.93],[.05,1.88],[.09,1.86],[.09,1.8],[.05,1.77],[.075,1.71],[.0,1.7]],14)))),{color:C.old,...M,slot:'metal',shape:'Cylinder'});
 // brass frame: base, posts, rings, ribs, drop finial, top ring
 const base=[[0,.02],[.035,.03],[.05,.07],[.03,.11],[.07,.14],[.16,.17],[.2,.22],[.36,.25],[.5,.27],[.53,.31],[.53,.37],[.47,.39],[.44,.43],[0,.43]];
 const posts=ring(6,a=>{const r=.45,g=lat([[.018,0],[.04,.02],[.024,.06],[.022,.33],[.038,.36],[.038,.4],[.022,.43],[.02,.7],[.036,.74],[.02,.77]],6,.01,2);return at(g,.42,sin(a)*r,cos(a)*r)});
 const bars=[.66,1].map(h=>at(facet([[.44,-.012],[.462,-.012],[.462,.012],[.44,.012]],6),h));
 const gallery=ring(12,a=>at(ball(.028,.05,.02,5,3),1.2,sin(a)*.5*(a%(PI/3)>.1?.95:1.02),cos(a)*.5*(a%(PI/3)>.1?.95:1.02),0,a,0));
 m.piece('frame','Root',crook(J(at(lat(base,6)),posts,bars,ribs,gallery,at(tor(.095,.02,18,7),1.99,0,0,0,.4,0),ring(6,a=>at(pin(0,0,0,.032,8),.335,sin(a)*.52,cos(a)*.52)),at(facet([[.4,.42],[.47,.42],[.47,.46],[.4,.46]],6)))),{color:C.brass,...M,slot:'trim',shape:'Cylinder'});
 m.piece('glass','Root',crook(at(facet([[.425,.44],[.432,.6],[.44,.8],[.432,1.05],[.42,1.18]],6))),glassO);
 m.piece('wax','Root',crook(at(J(waxG(.34,.105,R,6),sh(rod([0,.32,0],[.012,.4,0],.009,5),.2),lathe([[0,-.02],[.2,-.01],[.23,.03],[.2,.02],[0,0]],14)),.44)),{color:C.wax,slot:'wax',shape:'Cylinder'});
 m.piece('flame','Root',crook(at(flameGeo(.85),.83)),flameO);return bake(m,{floor:false,k:.5})}
function hand(k){const R=rng(5),m=k.model('lantern_hand',{height:1.75}).bone('Root',null,[0,0,0]).bone('Grip','Root',[0,1.72,0]),A=.36; // the watchman's lantern: fat glass in a wire cage, dented
 const base=[[0,0],[.33,0],[.37,.03],[.37,.09],[.32,.12],[.34,.17],[.31,.21],[0,.21]],cap=[[.27,.95],[.31,.96],[.33,.995],[.3,1.03],[.22,1.07],[.2,1.12],[.12,1.18],[.115,1.25],[.17,1.27],[.17,1.3],[.07,1.36],[0,1.38]];
 const dent=g=>move(g,(x,y,z)=>{const d=.035*Math.exp(-((x-.25)**2+(y-1)**2+(z+.2)**2)*22);return[x-d,y,z+d]});
 m.piece('tin','Root',dent(J(lat(base,20),lat(cap,20),ring(8,a=>sh(put(ball(.022,.03,.012,6,4),sin(a)*.122,1.215,cos(a)*.122,0,a,0),.15)),put(cyl(.05,.05,.12,10),.36,.12,0,0,0,PI/2),put(tor(.045,.012,10,5),.44,.12,0,0,PI/2))),{color:C.green,...M,mat:'CorrodedMetal',slot:'metal',shape:'Cylinder'});
 const cage=ring(4,a=>{const b=a+PI/4;return limb([[.3,.15],[.36,.3],[.385,.55],[.35,.82],[.29,.99]].map(([r,y])=>[sin(b)*r,y,cos(b)*r]),()=>.014,12,5)});
 const bail=limb([[.31,1.0,0],[.4,1.06,0],[.42,1.28,.01],[.26,1.6,.01],[0,1.72,.01],[-.26,1.6,.01],[-.42,1.28,.01],[-.4,1.06,0],[-.31,1.0,0]],()=>.016,30,6);
 m.piece('wire','Root',J(cage,[.38,.7].map((y,i)=>put(tor([.378,.374][i],.012,26,5),0,y,0,PI/2)),bail,[-1,1].map(s=>pin(s*.33,1.0,0,.035)),lat([[.27,.2],[.31,.21],[.31,.25],[.27,.26]],18)),{color:C.brass,...M,slot:'trim',shape:'Cylinder'});
 m.piece('handle','Root',put(lat([[.017,-.15],[.04,-.14],[.052,-.05],[.045,0],[.052,.05],[.04,.14],[.017,.15]],10),0,1.715,.01,0,0,PI/2),{color:C.dark,mat:'Wood',slot:'wood',shape:'Cylinder'});
 m.piece('glass','Root',lathe([[.27,.22],[.33,.33],[.36,.52],[.345,.7],[.29,.88],[.25,.96]],20),glassO);
 m.piece('wax','Root',put(J(waxG(.24,.1,R,5),sh(rod([0,.22,0],[.01,.29,0],.008,5),.2)),0,.2,0),{color:C.wax,slot:'wax',shape:'Cylinder'});
 m.piece('flame','Root',put(flameGeo(.8),0,.47,0),flameO);return bake(m,{k:.5})}
function post(k){const m=k.model('lamp_post',{height:13}).bone('Root',null,[0,0,0]);
 const bent=g=>move(g,(x,y,z)=>[x+.16*ss(5,13,y)*ss(5,13,y)+.05*sin(y*.5),y,z+.03*sin(y*.7)]); // a cart hit it in spring
 const col=[[0,0],[.82,0],[.86,.08],[.86,.3],[.74,.38],[.7,.95],[.76,1.02],[.76,1.14],[.55,1.25],[.42,1.6],[.36,1.9],[.42,2],[.42,2.12],[.28,2.25],[.25,2.6],[.21,6],[.19,8.6],[.28,8.7],[.32,8.82],[.28,8.95],[.18,9.05],[.17,9.6],[.24,9.75],[.3,9.95],[.2,10.1],[.16,10.35],[.34,10.5],[.4,10.62],[0,10.62]];
 const flutes=ring(8,a=>limb([[.25,2.6],[.225,5.5],[.2,8.5]].map(([r,y])=>[sin(a)*r,y,cos(a)*r]),t=>.045*min(1,t*14,(1-t)*14)+.004,6,5));
 const leaves=ring(8,a=>put(ball(.15,.42,.07,8,6),sin(a)*.5,1.45,cos(a)*.5,-.35,a,0));
 const arms=[-1,1].map(s=>[limb([[s*.12,9.8,0],[s*.7,10,0],[s*1.0,9.75,0],[s*.86,9.5,0],[s*.7,9.62,0]],t=>.05*(1-.4*t),20,6),pin(s*.72,9.63,0,.08)]);
 const ladder=[rod([-.95,8.75,0],[.95,8.75,0],.055,7),pin(-.97,8.75,0,.09),pin(.97,8.75,0,.09)];
 m.piece('iron','Root',bent(J(lat(col,14,.03,.9),flutes,leaves,arms,ladder)),{color:'#2f3338',...M,slot:'metal',shape:'Cylinder'});
 // four-sided tapering head, crown roof
 const sq=(pts)=>put(facet(pts,4),0,0,0,0,PI/4),edge=ring(4,a=>{const b=a+PI/4;return rod([sin(b)*.52,10.7,cos(b)*.52],[sin(b)*.86,12.15,cos(b)*.86],.045,6)});
 m.piece('head','Root',bent(J(sq([[0,10.58],[.5,10.6],[.6,10.66],[.6,10.74],[.5,10.76],[0,10.76]]),edge,sq([[.82,12.1],[.95,12.12],[.98,12.2],[.9,12.27],[.62,12.42],[.42,12.62],[.36,12.8],[0,12.8]]),lat([[.0,12.75],[.2,12.78],[.24,12.86],[.1,12.93],[.13,13.02],[.09,13.1],[.02,13.22],[0,13.23]],12,.02),ring(4,a=>[limb([[.5,12.5],[.86,12.3],[1.05,12.34],[1.08,12.5],[.97,12.52]].map(([r,y])=>[sin(a+PI/4)*r,y,cos(a+PI/4)*r]),t=>.05*(1-.4*t),9,5),put(scroll(.12,.024,1.2,1,12),sin(a)*.66+cos(a)*.13,12.3,cos(a)*.66-sin(a)*.13,0,a+PI)]),ring(4,a=>rod([sin(a)*.54,11.45,cos(a)*.54].map((v,i)=>i==1?v:v+(i?-sin(a):cos(a))*-.5),[sin(a)*.54+cos(a)*.5,11.45,cos(a)*.54-sin(a)*.5],.02,5)))),{color:'#3a3a3c',...M,slot:'metal',shape:'Block'});
 m.piece('trim','Root',bent(J(sq([[.61,10.67],[.64,10.68],[.64,10.72],[.61,10.73]]),lat([[.29,8.8],[.345,8.79],[.345,8.85],[.29,8.86]],16),lat([[.76,1.05],[.79,1.05],[.79,1.11],[.76,1.11]],18),put(cyl(.12,.14,.2,10),0,10.85,0))),{color:C.brass,...M,slot:'trim',shape:'Cylinder',shadow:false});
 m.piece('glass','Root',bent(sq([[.5,10.76],[.67,11.45],[.84,12.12]])),{...glassO,trans:.55});
 m.piece('flame','Root',bent(put(flameGeo(1.9),0,10.95,0)),flameO);return bake(m,{k:.55,res:70})}
function till(k){const m=k.model('till',{height:2.05}).bone('Root',null,[0,0,0]).bone('Drawer','Root',[0,.27,-.5]).bone('Crank','Root',[.92,.98,.1]);const w=1.72; // "Old Thunder": S-curved brass body on a walnut drawer
 const foot=[-1,1].flatMap(s=>[-1,1].map(t=>put(lat([[0,0],[.1,0],[.13,.04],[.1,.09],[0,.09]],12),s*.8,0,t*.62)));
 m.piece('wood','Root',J(foot,put(cb(w+.24,.1,1.56,.03),0,.11,0),put(cb(.14,.36,1.42,.03),-.83,.33,0),put(cb(.14,.36,1.42,.03),.83,.33,0),put(bx(1.6,.34,.6),0,.33,.38),put(cb(w+.2,.09,1.52,.035),0,.545,0),put(lat([[.02,-.02],[.06,0],[.085,.05],[.075,.12],[0,.15]],12),1.12,1.36,-.13,0,0,-PI/2)),{color:C.walnut,mat:'Wood',slot:'wood',shape:'Block'});
 // drawer front, slightly open and squint
 const dr=g=>put(g,0,.33,-.72,0,-.02,0);
 m.piece('drawer','Drawer',J(dr(cb(1.5,.3,.09,.025)),dr(put(cb(1.3,.17,.05,.02),0,0,-.045)),put(bx(1.42,.26,.7),0,.33,-.34)),{color:C.oak,mat:'Wood',slot:'wood',shape:'Block'});
 // body: side profile extruded along X
 const S=new T.Shape();S.moveTo(-.62,0);S.lineTo(-.62,.16);S.bezierCurveTo(-.6,.3,-.3,.32,-.08,.62);S.bezierCurveTo(.02,.78,.0,.9,.03,1.0);S.lineTo(.5,1.0);S.bezierCurveTo(.62,.8,.55,.4,.6,0);S.closePath();
 const ex=(x,d,b,g=S)=>{const e=new T.ExtrudeGeometry(g,{depth:d,bevelEnabled:true,bevelSize:b,bevelThickness:b,bevelSegments:1,curveSegments:9});e.translate(0,0,-d/2);return put(e,x,.59,0,0,-PI/2,0)};
 const lid=(y,z,a,b)=>put(cb(a,.05,b,.02),0,y,z);
 m.piece('body','Root',J(ex(0,1.42,.02),put(cb(1.2,.7,.04,.02),0,1.05,.6,.06),put(cb(1.5,.34,.42,.05),0,1.78,.24),lid(1.61,.25,1.62,.56),lid(1.96,.24,1.6,.52)),{color:C.old,mat:'Metal',slot:'metal',shape:'Block'});
 // bright brass: side cheeks with scrolls, crest, key stems, crank, drawer pull, corner studs
 const pos=(r,c)=>{const t=[.17,.3,.45,.62][r];return[-.55+c*.22+(r%2?.03:0),.59+[.24,.36,.51,.68][r],[-.5,-.36,-.24,-.11][r]]};
 const stems=[],caps=[],dark=[];for(let r=0;r<4;r++)for(let c=0;c<6;c++){const[x,y,z]=pos(r,c),dn=r==2&&c==4?.05:0,L=.13-dn;stems.push(rod([x,y,z],[x,y+L*.62,z-L*.78],.016,4));const cap=put(lathe([[.066,-.015],[.074,.002],[.066,.022],[0,.014]],10),x,y+L*.62,z-L*.78,-.9);(r%2?dark:caps).push(cap);stems.push(put(tor(.071,.012,9,3),x,y+L*.62,z-L*.78,-.9+PI/2))}
 const side=[-1,1].flatMap(s=>[put(scroll(.17,.024,1.4,-s,18),s*.755,.86,.12,0,-s*PI/2),put(scroll(.17,.024,1.4,s,18),s*.755,.86,.44,0,-s*PI/2),put(J(boss(.15,7,.03)),s*.75,1.24,.28,0,s*PI/2),put(scroll(.09,.016,1.2,-s,14),s*.755,.8,-.22,0,-s*PI/2)]);
 const crest=[put(scroll(.14,.024,1.3,1,18),-.06,2.03,.12),put(scroll(.14,.024,1.3,-1,18),.06,2.03,.12),put(lat([[0,0],[.05,.02],[.03,.06],[.07,.1],[.06,.15],[0,.19]],10),0,2.0,.13)].map(g=>g);
 // the back is what a customer sees: a chased plate in a beaded frame, four scrolls about a rosette, a moulding at top and foot (30 Dec; it was one bare sheet)
 const Z=.655,back=[put(J(boss(.2,9,.04)),0,1.06,Z,0,PI,0),put(tor(.235,.016,30,6),0,1.06,Z),...[-1,1].flatMap(s=>[-1,1].map(t=>put(scroll(.13,.02,1.35,s,18),s*.27,1.06+t*.17,Z,t<0?PI:0,0,0))),...[-1,1].flatMap(s=>[put(cb(1.2,.035,.035,.012),0,1.06+s*.325,Z-.02+s*-.02),put(cb(.035,.68,.035,.012),s*.6,1.06,Z-.01),...Array.from({length:13},(_,i)=>put(ball(.017,.017,.017,6,4),-.54+i*.09,1.06+s*.285,Z-.005-s*.017))]),put(cb(1.46,.06,.05,.02),0,.66,.61),put(cb(1.46,.045,.05,.02),0,1.57,.53),...[-1,1].map(s=>put(scroll(.09,.016,1.2,s,14),s*.3,1.78,.462)),put(J(boss(.07,7,.025)),0,1.78,.46,0,PI,0)];
 m.piece('trim','Root',J(stems,side,crest,back,rod([.72,.98,.1],[.94,.98,.1],.05,10),limb([[.92,.98,.1],[.97,1.05,.08],[.97,1.24,-.05],[.98,1.36,-.13],[1.06,1.36,-.13]],()=>.032,12,7),put(cyl(.09,.09,.05,14),.93,.98,.1,0,0,PI/2),[[.735,.0],[-.735,0]].map(([x])=>put(cb(.05,.12,1.16,.02),x,.64,0)),put(cb(1.24,.03,.03,.01),0,1.67,.02),put(cb(1.24,.03,.03,.01),0,1.89,.02),[-1,1].map(s=>put(cb(.03,.25,.03,.01),s*.62,1.78,.02)),put(limb([[-.17,.03,0],[-.15,-.04,-.08],[0,-.07,-.1],[.15,-.04,-.08],[.17,.03,0]],()=>.022,10,6),0,.35,-.8),put(cyl(.05,.05,.02,10),0,.42,-.8,PI/2)),{color:C.gold,mat:'Metal',slot:'trim',shape:'Block'});
 // paper key tops, price flags in the window (a stuck 7) ; ebony tops and ink
 const flags=[-.42,-.14,.14,.42].map((x,i)=>put(cb(.22,.21,.02,.006),x,1.78+[0,.012,-.01,.03][i],.018,0,0,[0,.03,-.02,.09][i]));
 m.piece('ivory','Root',J(caps,flags),{color:C.wax,slot:'keys',shape:'Block',shadow:false});
 m.piece('ebony','Root',J(dark,[-.42,-.14,.14,.42].map((x,i)=>put(text('7031'[i],.13,{w:.17}),x,1.78+[0,.012,-.01,.03][i],.003,0,0,[0,.03,-.02,.09][i])),put(bx(1.2,.22,.02),0,1.78,.035)),{color:C.ink,shape:'Block',shadow:false});return bake(m)}
function scales(k){const m=k.model('scales',{height:1.75}).bone('Root',null,[0,0,0]).bone('Beam','Root',[0,1.42,0]).bone('PanL','Beam',[-.72,1.36,0]).bone('PanR','Beam',[.72,1.48,0]);
 m.piece('wood','Root',J([[-.72,-.24],[.72,-.24],[-.72,.24],[.72,.24]].map(([x,z])=>put(ball(.07,.05,.07,10,6),x,.04,z)),put(cb(1.72,.1,.72,.035),0,.12,0),put(cb(1.58,.06,.58,.025),0,.19,0)),{color:C.dark,mat:'Wood',slot:'wood',shape:'Block'});
 const col=[[0,.21],[.27,.21],[.29,.25],[.2,.3],[.09,.35],[.06,.42],[.1,.5],[.115,.58],[.08,.66],[.045,.72],[.04,.95],[.065,.98],[.065,1.02],[.038,1.05],[.034,1.32],[.07,1.36],[.08,1.42],[.06,1.5],[.025,1.55],[.05,1.62],[.045,1.7],[.012,1.77],[0,1.78]];
 m.piece('column','Root',J(lat(col,16,.012,.8),ring(6,a=>put(ball(.035,.13,.02,6,4),sin(a)*.075,.47,cos(a)*.075,-.16,a,0)),put(extrude([[-.1,.02],[.1,.02],[.16,-.14],[0,-.18],[-.16,-.14]],.012,.004),0,1.28,-.05),put(cyl(.05,.05,.13,12),0,1.42,0,PI/2)),{color:C.brass,...M,slot:'metal',shape:'Cylinder'});
 const beam=J(limb([[-.72,1.36,0],[-.62,1.42,0],[-.4,1.4,0],[-.18,1.45,0],[0,1.42,0],[.18,1.47,0],[.4,1.46,0],[.62,1.53,0],[.72,1.48,0]],t=>.022+.03*(1-abs(t*2-1)),24,7),rod([0,1.4,-.066],[.012,1.13,-.066],.012,5,.003),put(scroll(.07,.014,1.2,-1,16),-.67,1.41,0),put(scroll(.07,.014,1.2,1,16),.67,1.53,0),[-1,1].map(s=>put(tor(.03,.009,10,5),s*.72,[1.33,1.45][(s+1)/2],0)));
 m.piece('beam','Beam',beam,{color:C.gold,...M,slot:'trim',shape:'Block'});
 const pan=(s,y)=>{const x=s*.72,b=y-.78;return J([0,1,2].map(i=>{const a=i*2*PI/3+.4;return chainAt([x,y-.04,0],[x+cos(a)*.28,b+.04,sin(a)*.28],5,.0095)}),put(lat([[0,-.05],[.05,-.048],[.14,-.035],[.25,.01],[.3,.05],[.29,.06],[.24,.03],[.13,-.015],[0,-.028]],16,.006,1),x,b,0))};
 m.piece('pan_l','PanL',pan(-1,1.36),{color:C.brass,...M,slot:'metal',shape:'Cylinder'});
 const wt=(x,z,s)=>put(lat([[0,0],[.075,0],[.08,.015],[.08,.1],[.035,.125],[.028,.15],[.045,.175],[.03,.2],[0,.205]],8,.008,.9),x,.22,z,0,0,0,s);
 m.piece('pan_r','PanR',pan(1,1.48),{color:C.brass,...M,slot:'metal',shape:'Cylinder'});
 m.piece('weights','Root',J(wt(.46,-.16,1),wt(.62,-.17,.8),wt(.74,-.12,.62),wt(-.66,-.15,.9),put(wt(0,0,.7),-.42,.18,-.28,0,.7,PI/2*.98)),{color:C.old,...M,shape:'Cylinder',shadow:false});return bake(m)}
export default k=>[hang(k),hand(k),post(k),till(k),scales(k)];
