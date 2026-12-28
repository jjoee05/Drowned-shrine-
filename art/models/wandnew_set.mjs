// THE EIGHT NEW WANDS, k to r: each as wand_<letter>_fine (close-up, maker's board and hand) and wand_<letter> (plain twin for shelves and customers). Owner: wands.
// Same axis as wands a to j: grip at the origin, pommel z +0.42, tip z -2.78, bone Tip, slots wood / core / metal. ONLY=k builds one letter.
// k Barrow Bell · l Penny Wand · m Left-Hander · n Marrow's Balance · o Cat's Tail · p Songbird · q The Wilhelmina · r Inside Job
import {C,T,V,J,sh,lat,lathe,tor,pin,ball,put,rod,limb,surf,flat,twoSided,deform,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,TAU,n2,fbm,profile,rings,tone,text,extrude,strands,ok,
 A,B,UP,G,wrap,mesh,cord,body,tarnish,start,strokes,near,coin,CAM} from './_wand.mjs';
const W={};
// k — BARROW BELL (Dob Carraway, carter). The butt of a barrow handle turned out like a bell; through three keyhole slots you see what hangs inside.
// Shaft: a wagon-builder's stopped chamfers, with cart paint left where hands and weather could not reach. Tarred twine at the neck, a coach bolt through it, an iron shoe.
W.k=(k,hi)=>{const bays=[[.62,1.2],[1.28,1.84],[1.92,2.42]],
 bay=y=>{let b=0;for(const[a,c]of bays)b=max(b,ss(a,a+.05,y)*ss(c,c-.05,y));return b},
 sq=y=>ss(.5,.56,y)*ss(2.6,2.5,y),face=q=>1/max(abs(cos(q)),abs(sin(q))),cham=(q,d)=>d/max(.01,cos(wrap(4*(q-PI/4))/4)),
 key=(y,q)=>{const r=.122,x=wrap(3*(q-UP-.55))/3*r,h=y-(A+.105);return min(hypot(x,h-.026)-.03,max(abs(x)-.014-max(0,-h)*.14,abs(h+.016)-.042))};
 const c=body({prof:[[.15,A],[.172,A+.003],[.175,A+.016],[.16,A+.034],[.138,A+.06],[.126,A+.09],[.121,A+.125],[.116,A+.155],[.1,A+.182],[.074,A+.199],[.054,A+.206],[.05,A+.214],[.056,-.198],[.066,-.15],[.079,-.05],[.084,.05],[.08,.15],[.07,.25],[.06,.32],[.057,.36],[.07,.385],[.074,.4],[.068,.415],[.056,.425],[.056,.51],[.066,.53],[.068,.56],[.067,.7],[.062,1.2],[.054,1.8],[.043,2.4],[.036,2.6],[.033,2.7],[.026,2.75],[.004,B]],
  mult:(y,q)=>{const s=sq(y);if(!s)return 1;return lerp(1,min(face(q)*.93,cham(q,lerp(1.2,1.0,bay(y)))),s)*(1+.05*G(wrap(4*(q-PI/4))/4,.3)*0)},
  add:(y,q)=>hi?-.0012*abs(sin(y*61+2.2*sin(q*2)))*sq(y)+.0008*sin(y*330)*ss(-.21,-.24,y):0,
  fx:y=>.022*sin((y+.4)*1.05)-.018*ss(1.7,2.8,y),fz:y=>.014*sin(y*1.7+.5),fig:{f:36,px:.3,pz:.12,lean:.05,wob:1.7,seed:41},contrast:.38,pore:.42,pf:150,relief:.0013,
  hold:[-.17,.3],holes:hi?(y,q)=>y>A+.18?1:key(y,q):null,th:.02,fine:hi,
  dents:hi?[[-.02,1.2,.02,.012,.006],[.11,2.2,.012,.02,.005],[.92,.8,.016,.03,.009],[1.5,2.36,.02,.012,.008],[1.02,2.4,.012,.012,.006],[2.12,.75,.02,.02,.006],[A+.02,1.1,.014,.03,.009],[A+.02,2.6,.016,.02,.007]]:[],
  tint:(y,q)=>lerp(1,.62,ss(.46,.5,y)*ss(.6,.53,y))*lerp(1,.75,ss(2.3,2.65,y))});
 const m=start(k,hi?'wand_k_fine':'wand_k',hi,[c.fx(B),B,c.fz(B)]),wood='#c39a68';
 const hol=y=>max(.004,c.p0(y)-lerp(.02,.024,ss(A,A+.03,y))-.09*ss(A+.13,A+.166,y));
 const inside=mesh((y,q)=>{const r=y>A+.165?.0005:hol(y);return[cos(q)*r+c.fx(y),y,sin(q)*r+c.fz(y)]},hi?Array.from({length:36},(_,i)=>A+.166*i/35):[A,A+.02,A+.045,A+.08,A+.12,A+.15,A+.164,A+.166],hi?72:14,{flip:true,sdf:hi?(y,q)=>key(y,q)-.005:null,rad:y=>.122,tone:y=>lerp(.5,.24,(y-A)/.17)});
 if(hi){m.wood('wood',c.sec([A,-.2,34,116]),wood);m.wood('grip',c.sec([-.2,.44,41,96]),wood);m.wood('shaft',c.sec([.44,1.3,41,96]),wood);m.wood('shaft2',c.sec([1.3,B,46,84]),wood)}
 else m.wood('wood',c.sec([A,B,46,16]),wood);
 m.add('hollow',inside,{color:'#6b4c30',shadow:false});
 // cart paint: gone from every corner, thick in the stops
 const hue=(y,q)=>{const s=sq(y),cor=abs(wrap(4*(q-PI/4))/4);return s*(bay(y)*(.62-1.0*abs(cor-.39))*1.1-.5+1.9*(fbm(y*5+2,q*3.5,4)-.42)+.6*(n2(y*46,q*11)-.5))-(1-s)};
 if(hi)m.add('paint',[c.film(.56,2.5,120,64,(y,q)=>hue(y,q)*(cos(4*q)<.2?1:.0)+(cos(4*q)<.2?0:-1),.001,(y,q)=>.72+.28*fbm(y*9,q*5,3))],{color:'#5a8084',mat:'Wood',shadow:false});
 // iron tyre on the mouth of the bell, its overlap riveted; ferrule, shoe, bolt
 const I='#6f655c',rim=[[-.012,A-.004],[.006,A-.006],[.009,A+.002],[.009,A+.026],[.005,A+.031],[-.012,A+.031]];
 const mt=[c.collar(rim.map(([a,y])=>[a+.0,y]),hi?56:16,3),c.collar([[-.01,2.565],[.004,2.567],[.005,2.575],[.004,2.7],[-.003,2.705]],hi?36:10,5)];
 if(hi){mt.push(c.collar([[-.006,A+.196],[.006,A+.198],[.008,A+.206],[.006,A+.216],[-.006,A+.218]],44,8));for(const q of[UP+.55,UP+.75])mt.push(c.stick(tarnish(ball(.009,.006,.009,10,6)),A+.014,q,.013));
  for(const s of[0,PI]){const q=UP+s;mt.push(c.stick(tarnish(flat(new T.BoxGeometry(.058,.007,.058))),.468,q,.012,.35),s?c.stick(tarnish(flat(new T.CylinderGeometry(.022,.022,.022,6))),.468,q,.024,.2):c.stick(tarnish(ball(.024,.013,.024,16,8)),.468,q,.016))}
  for(const q of[.4,2.9])mt.push(c.stick(tarnish(ball(.006,.004,.006,8,5)),2.59,q,.004))}
 m.metal('metal',mt,'#8b7f73');
 // what hangs inside: a hook, a bronze bead for a clapper, and the light it gives off when you mean well
 const at=(g,y)=>put(g,c.fx(y),0,c.fz(y));
 m.core(at([ball(.058,.062,.058,hi?22:8,hi?14:6)].map(g=>put(g,0,A+.1,0))[0],A+.1),'#ff9f2e');
 m.metal('clapper',[at(rod([0,A+.166,0],[0,A-.0,0],.009,8),A+.1),at(put(ball(.034,.036,.034,hi?18:8,10),0,A-.022,0),A),...(hi?[0,1,2].map(i=>at(put(tarnish(tor(.062,.0045,36,6)),0,A+.1,0,0,i*PI/3,0),A+.1)):[])],'#b98a4a',{slot:undefined});
 if(hi){const tw=c.wound(.33,.445,6,.0098,.4,.7,.004);m.add('twine',[cord(tw,.0098,{seed:4,fine:1.3}),cord([c.on(.442,.1,.008),c.on(.4,.35,.022),c.on(.35,.5,.026),c.on(.3,.62,.03),c.on(.255,.6,.02)],.009,{fray:1,seed:6}),cord([c.on(.335,.2,.018),c.on(.38,.42,.026),c.on(.36,.75,.026),c.on(.3,.95,.022),c.on(.27,1.02,.016)],.009,{fray:1,seed:9})],{color:'#a8926a',mat:'Fabric',shadow:true})}
 else m.add('twine',[c.collar([[0,.33],[.012,.335],[.012,.44],[0,.445]],12,2)],{color:'#8d7a57',mat:'Fabric'});
 return m.done()};
// l — PENNY WAND (Isolde Farthing). Turned by the gross from a broom handle: three lines burnt in with a hot wire, a real penny in a saw cut for a pommel and a holed one for a guard.
// A penny each, and worth two: count them. Three drilled peep-holes with copper eyelets show the core; her tally of fives is scratched along the shaft; the price is on a tag.
W.l=(k,hi)=>{const holeY=[.66,.78,.9],hq=CAM-.12,slot=(y,q)=>y<A+.2?1:1;
 const hs=(y,q)=>{let d=1;for(const h of holeY)d=min(d,hypot(wrap(q-hq)*.052,y-h)-.017);return d};
 const c=body({prof:[[.04,A+.075],[.052,A+.078],[.06,A+.09],[.063,A+.12],[.063,A+.17],[.058,A+.2],[.047,A+.225],[.045,A+.235],[.052,-.17],[.064,-.1],[.072,0],[.071,.1],[.064,.22],[.056,.31],[.056,.335],[.07,.345],[.071,.36],[.071,.375],[.05,.38],[.05,.41],[.056,.43],[.056,.6],[.053,1.0],[.045,1.6],[.036,2.2],[.029,2.6],[.027,2.7],[.02,2.76],[.004,B]],
  add:(y,q)=>{if(!hi)return 0;let d=0;for(const b of[-.02,.03,.08,2.3,2.335,2.37])d-=.0055*G(y-b,.0045);
   // tally: four strokes and one across, over and over, cut with a pin
   const x=wrap(q-CAM+.1)*.05;for(let g=0;g<7;g++){const y0=1.08+g*.155;if(y<y0-.02||y>y0+.12)continue;const u=y-y0;if(g<6||u<.045)for(let i=0;i<4;i++)d-=.004*G(u-.022*i-.004*sin(g*3+i*5)-x*.12*sin(g+i),.0036)*ss(.03,.022,abs(x+.003*sin(i*7+g)));if(g<6){const v=(u-.033)*.5+x*.87;d-=.004*G(v,.0034)*ss(-.02,-.005,u)*ss(.085,.07,u)}}
   return d+.0005*sin(y*410+q)*ss(.45,.5,y)},
  tint:(y,q)=>{let m=1;for(const b of[-.02,.03,.08,2.3,2.335,2.37])m*=1-.82*G(y-b,.008)-.25*G(y-b,.02);return m*lerp(1,.8,ss(2.4,2.75,y))},
  fx:y=>.02*sin(y*1.3)-.03*ss(1.2,2.8,y),fz:y=>.016*sin(y*1.1+1.8),fig:{f:26,px:.22,pz:.3,lean:.1,wob:2.2,seed:77},contrast:.5,pore:.62,pf:150,relief:.0014,knots:[[.53,CAM+.95,.022],[1.98,CAM-.5,.017]],
  hold:[-.14,.3],holes:hi?hs:null,th:.018,fine:hi,dents:hi?[[.12,2.4,.016,.012,.005],[1.0,1.5,.02,.012,.005],[2.1,2.3,.014,.01,.004],[A+.14,2.9,.02,.012,.005]]:[]});
 const m=start(k,hi?'wand_l_fine':'wand_l',hi,[c.fx(B),B,c.fz(B)]),wood='#d9b27a',at=(g,y)=>put(g,c.fx(y),0,c.fz(y));
 if(hi){m.wood('wood',c.sec([A+.075,-.12,40,84]),wood);m.wood('grip',c.sec([-.12,.42,46,84]),wood);m.wood('shaft',c.sec([.42,1.04,56,68]),wood);m.wood('shaft2',c.sec([1.04,2.2,104,38]),wood);m.wood('shaft3',c.sec([2.2,B,60,50]),wood);
  m.add('bore',at(put(ok(tone(new T.CylinderGeometry(.034,.034,.36,20),()=>.35)),0,.78,0),.78),{color:'#5a4028',shadow:false})}
 else m.wood('wood',c.sec([A+.075,B,44,14]),wood);
 // the two pennies
 const legend=(str,r,h)=>{const L=strokes(str,h),f=near(L),k=L.w/r;return(x,y)=>{const R=hypot(x,y),a=Math.atan2(x,y);if(abs(R-r)>h*.8||abs(a)>PI)return 0;return ss(.0062,.003,f(a*r,R-r))}},lg=legend('ONE PENNY . WORTH TWO . ',.112,.021),
  bust=(x,y)=>{const s=(d,w=.006)=>ss(w,-w,d);x+=.005;y+=.004;return cl(max(s(hypot(x/.8,(y-.014))-.043)*.8,s(hypot(x-.034,(y-.03)*.9)-.019)*.95,s(max(abs(x+.002-y*.1)-.021,abs(y+.04)-.03))*.7,s(hypot(x/1.9,y+.075)-.024)*.85,s(max(abs(y-.01-(x+.05)*.2)-.007,abs(x+.043)-.014))*.8)-.5*ss(.0035,.001,abs(hypot(x-.002,y-.02)-.032))*s(-x-.0)-.4*ss(.006,.002,hypot(x+.022,y-.022)))};
 const big=strokes('1',.11),bf=near(big),cop='#c07a48',ca=(x,y)=>max(lg(x,y),bust(x,y),.7*ss(.004,.001,abs(hypot(x,y)-.096))*0),cb2=(x,y)=>max(ss(.012,.006,bf(x,y)),lg(x,y));
 const face=(g,y)=>at(put(put(g,0,0,0,0,0,0),0,y,0,0,-(CAM-PI/2)-.12,0),y);
 const pen=J(coin(.152,.02,hi?{a:ca,b:cb2,nr:34,na:120}:{nr:4,na:18})),P1=face(put(pen,0,0,0,0,0,.35),A+.075),gd=J(coin(.13,.02,hi?{hole:.047,nr:20,na:96,a:(x,y)=>ss(.005,.002,near(strokes('x',.0))(9,9)),b:(x,y)=>0}:{hole:.04,nr:2,na:16}));
 const lg2=legend('ISOLDE FARTHING . HER WAND . ',.098,.018),gd2=hi?J(coin(.13,.02,{hole:.047,nr:22,na:120,a:lg2,b:lg2})):gd;
 const mt=[P1,at(put(gd2,0,.395,0,PI/2+.07,.05,0),.395)];
 if(hi){for(const y of[A+.125,A+.17]){mt.push(c.stick(tarnish(ball(.0095,.007,.0095,10,6)),y,CAM-.12,.001),c.stick(tarnish(ball(.0095,.007,.0095,10,6)),y,CAM-.12+PI,.001))}
  for(const h of holeY)mt.push(c.stick(tarnish(put(tor(.0195,.0055,26,8),0,0,0,PI/2)),h,hq,-.001));mt.push(c.collar([[-.006,2.66],[.004,2.664],[.0045,2.735],[-.006,2.74]],36,3))}
 m.metal('metal',mt,cop,{refl:.08});
 // cheeks of the saw cut close on the penny: dark lines where wood meets copper
 if(hi)m.add('kerf',[1,-1].map(s=>c.bowed?0:at(put(new T.BoxGeometry(.127,.13,.003),0,A+.14,0,0,-(CAM-PI/2)-.12,0),A+.14)),{color:'#2a1c12',mat:'SmoothPlastic',shadow:false});
 m.core(hi?at(put(new T.CylinderGeometry(.0345,.0345,.03,20),0,0,0),.78).clone()&&holeY.map(h=>c.stick(put(ball(.0165,.006,.0165,16,8),0,0,0),h,hq,-.0165)):holeY.map(h=>c.stick(ball(.017,.006,.017,6,4),h,hq,0)),'#ff9f2e');
 if(hi){const tag=(u,v)=>{const w=.062,x=(u-.5)*2*w*(1-.45*ss(.12,0,v)),z=v*.235;return[x,.012*sin(v*3)+.02*(u-.5)*(u-.5)*4+.012*v*v*3*(u-.2),z]},ink=near(strokes('1D',.075)),dot=(x,y)=>hypot(x,y);
  let g=surf(tag,40,64);g=tone(g,(x,y,z)=>{const X=x,Y=z-.135;let m=lerp(1,.8,fbm(x*30,z*30,3));m*=lerp(1,.12,ss(.0075,.004,ink(-Y,X)));m*=lerp(1,.3,ss(.003,.001,abs(X+.045*0+.044)));m*=lerp(1,.72,G(z-.07,.004));return m*lerp(.7,1,ss(0,.012,.062-abs(x)))});
  g=put(g,0,0,0,0,0,0);const T0=.5,Q=CAM+.35;m.add('tag',c.stick(twoSided(g),T0,Q,.022,.16),{color:'#e8d6ab',mat:'Fabric',shape:'Block'});
  const e=c.on(T0+.022,Q,.03);m.add('string',[cord(c.wound(.418,.436,2.6,.0062,CAM+1.2),.0062,{seed:3,fine:1.4}),cord([c.on(.436,CAM+1.2+2.6*TAU,.006),c.on(.46,Q+.5,.022),[e[0],e[1],e[2]],c.on(.545,Q+.1,.012)],.0055,{seed:8}),cord([c.on(.43,CAM+.7,.012),c.on(.46,CAM+.1,.024),c.on(.5,CAM-.25,.014),c.on(.55,CAM-.3,.008)],.0055,{fray:1,seed:5})],{color:'#b9462f',mat:'Fabric'})}
 return m.done()};
export default k=>Object.keys(W).filter(x=>!process.env.ONLY||process.env.ONLY.includes(x)).flatMap(x=>[W[x](k,true),W[x](k,false)]);
