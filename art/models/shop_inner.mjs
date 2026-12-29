// The inside of the shop, close up: floor boards, fielded panelling, cornice, Wilhelmina's portrait, bundles from the beams. Owner: inside (row SHOP).
// Floor tiles: origin = centre, top at y 0.05, boards run along Z. Wall pieces: back on z 0, front to -Z, origin bottom centre.
import {PAL,rb,cy,real as one,wood,metal} from './_shop_lib.mjs';
import {surf,cb,put,J,shade,sh,ball,rng,lerp,cl,sin,cos,PI,abs,exp,min} from './_props.mjs';
import {Bag as Wild} from './_wild.mjs';
export default k=>{const M=[];
 // ── floor: real boards, 0.6 to 0.75 wide, random joints, hollowed and pale where people walk, dark along the walls
 const floor=(name,W,D,seed,path)=>{const R=rng(seed),lay=[[],[]],nails=[];let x=-W/2;const n=Math.round(W/.69),w=W/n;let was=-1;
  for(let i=0;i<n;i++,x+=w){let z=-D/2;while(z<D/2-.01){let l=R.r(3.2,6.4);if(D/2-z-l<1.6)l=D/2-z;const v=R.r(.86,1.1),dip=R.r(-.012,.004),cx=x+w/2,cz=z+l/2;let b;do b=Math.floor(R.r(0,9.999));while(b==was);was=b;const off=R.r(0,1),fl=R()<.5?-1:1,mi=R()<.5?-1:1;
    // each board: hollowed across its middle, rounded along both edges, ends a little out of true
    const s1=R.r(0,9),g=shade(put(cb(w-.03,.05,l-.03,.013),cx,.025+dip,cz,0,R.r(-.0015,.0015),R.r(-.006,.006)),(px,py,pz)=>{const walk=path?exp(-(((px+path[0])/path[1])**2)):0;return v*(1+.16*walk)*(1+.05*sin(pz*1.7+s1)+.03*sin(pz*5+s1*2))*(py<.03+dip?.5:1)});
    const h=g.index?g.toNonIndexed():g,P=h.attributes.position,U=new Float32Array(P.count*2);for(let q=0;q<P.count;q++){U[q*2]=(b+.5+mi*cl((P.getX(q)-cx)/w,-.5,.5)*.97)/10;U[q*2+1]=off+fl*(P.getZ(q)-cz)/7+P.getY(q)*.4}h.setAttribute('uv',new k.T.Float32BufferAttribute(U,2));lay[i%2].push(h);
    for(const e of[z+.16,z+l-.18])for(const q of[-.2,.2])nails.push(put(cy(.02,.02,.008,6),cx+q+R.r(-.03,.03),.051+dip,e+R.r(-.04,.04)));z+=l}}
  const skin=gs=>{const g=new k.T.BufferGeometry();for(const[a,n]of[['position',3],['normal',3],['color',3],['uv',2]]){const l=gs.flatMap(q=>Array.from((q.attributes[a]||{array:new Float32Array(q.attributes.position.count*n).fill(1)}).array));g.setAttribute(a,new k.T.Float32BufferAttribute(l,n))}g.userData.skin='room_floor';return g};
  M.push(one(k,name,1,[['a',skin(lay[0]),wood('#ffffff',{shadow:false})],['b',skin(lay[1]),wood('#f4ece4',{shadow:false})],['nails',J(nails),metal('#2c2724',{shadow:false})]]))};
 floor('inner_floor_a',4.12,11.7,3);floor('inner_floor_b',4.12,11.7,8,[0,2.6]);floor('inner_floor_c',4.12,11.7,14);floor('inner_floor_d',4.2,14.8,21);
 // ── fielded panelling, 2.4 wide, 3 high: stiles and rails, a rolled moulding, a raised field with bevelled edges. Old paint: rubbed at the edges, darker in the corners
 {const W=2.4,H=3,age=(g,v=1)=>shade(g,(x,y,z)=>v*(.74+.26*cl(y/.9))*(1+.05*sin(x*9+y*3)+.04*sin(y*17+x*2)));
  const fr=[],mo=[],fi=[];
  fr.push(put(cb(W,H-.1,.02,.003),0,H/2,-.012),rb(.34,H-.5,.12,-W/2+.17,H/2+.12,-.06,0,0,0,.025),rb(.34,H-.5,.12,W/2-.17,H/2+.12,-.06,0,0,0,.025),rb(W-.66,.34,.115,0,H-.3,-.058,0,0,0,.025),rb(W-.66,.36,.115,0,.62,-.058,0,0,0,.025));
  const x=W/2-.34,y0=.8,y1=H-.47,c=.055;for(const s of[-1,1])mo.push(put(cy(c,c,y1-y0,8),s*(x-.03),(y0+y1)/2,-.085));for(const y of[y0+.03,y1-.03])mo.push(put(cy(c,c,2*x,8),0,y,-.085,0,0,PI/2));
  { // raised field: a flat top with four sloping sides
   const fx=x-.1,f0=y0+.1,f1=y1-.1,b=.17;fi.push(put(cb(2*fx,f1-f0,.03,.005),0,(f0+f1)/2,-.03),rb(2*(fx-b),f1-f0-2*b,.1,0,(f0+f1)/2,-.05,0,0,0,.045))}
  const base=[rb(W,.42,.2,0,.21,-.1,0,0,0,.03),put(cy(.05,.05,W,8),0,.45,-.13,0,0,PI/2)],cap=[rb(W,.09,.34,0,H-.045,-.17,0,0,0,.035),rb(W,.09,.2,0,H-.13,-.1,0,0,0,.03)];
  M.push(one(k,'inner_panel',3,[['frame',age(J(fr)),{...wood('#3d6353'),slot:'paint',skin:['paint',3.2,null,'#4a7060']}],['field',age(J(fi),1.1),{...wood('#3b6655',{shadow:false}),slot:'field',skin:['paint',3.2,'y','#527a68']}],['mould',age(J(mo),.86),{...wood('#2d4f42',{shadow:false}),slot:'paint',skin:['paint',2.2,null,'#3b5d50']}],['trim',J(age(J(base),.9),J(cap)),wood('#5a3a24')]]))}
 // ── cornice, 4 long: cove, bead, and little blocks. Hangs from its origin (top, back)
 {const g=[rb(4,.16,.62,0,-.08,-.31,0,0,0,.04),rb(4,.12,.48,0,-.22,-.24,0,0,0,.05),rb(4,.3,.22,0,-.42,-.11,0,0,0,.03),put(cy(.06,.06,4,8),0,-.6,-.1,0,0,PI/2)],d=[];for(let i=0;i<10;i++)d.push(rb(.2,.16,.13,-1.8+i*.4,-.38,-.27,0,0,0,.02));
  M.push(one(k,'inner_cornice',1,[['body',J(g),wood('#5a3a24')],['blocks',J(d),wood('#6d482d',{shadow:false})]]))}
 // ── Wilhelmina Wick, who did the carving: heavy gilt frame, dark varnish, one lamp on her left. She holds a knife and the start of a wand
 {const W=2.6,H=3.3,fr=[],R=rng(5);
  for(const s of[-1,1]){fr.push(rb(.3,H,.14,s*(W/2-.15),H/2,-.07,0,0,0,.05),rb(W,.3,.145,0,H/2+s*(H/2-.15),-.07,0,0,0,.05),rb(.1,H-.5,.1,s*(W/2-.27),H/2,-.14,0,0,0,.04),rb(W-.5,.1,.1,0,H/2+s*(H/2-.27),-.14,0,0,0,.04));
   for(let i=0;i<13;i++)fr.push(put(ball(.045,.045,.04,6,4),s*(W/2-.09),.3+i*(H-.6)/12,-.15));for(let i=0;i<10;i++)fr.push(put(ball(.045,.045,.04,6,4),-W/2+.3+i*(W-.6)/9,H/2+s*(H/2-.09),-.15));
   for(const t of[-1,1])for(let i=0;i<5;i++){const a=i/5*2*PI;fr.push(put(ball(.09,.05,.04,6,4),s*(W/2-.15)+cos(a)*.08,H/2+t*(H/2-.15)+sin(a)*.08,-.16,0,0,a))}}
  const lit=(g,v=1,cx=.0,cyy=2.1)=>shade(g,(x,y,z)=>v*cl(.42+.75*exp(-((x-cx-.35)**2)/.55-((y-cyy)**2)/1.4))); // light falls from the upper right of the picture
  const e=(rx,ry,rz,x,y,z,a=0)=>put(ball(rx,ry,rz,14,7),x,y,z,0,0,a);
  const ground=put(surf((u,v)=>[(u-.5)*(W-.5),.25+v*(H-.5),0],10,13),0,0,-.075); // cells, so that the light can fade across it
  const dress=J(e(.76,.42,.07,0,.68,-.09),e(.3,.42,.075,-.42,.95,-.1,.35),e(.3,.42,.075,.42,.95,-.1,-.35),e(.42,.5,.09,0,1.05,-.1));
  const arms=J(e(.15,.42,.06,-.42,.72,-.15,-.7),e(.15,.42,.06,.42,.72,-.15,.75));
  const lace=[];for(let i=0;i<15;i++){const a=PI+i/14*PI;lace.push(e(.055,.075,.02,cos(a)*.27,1.52+sin(a)*.2,-.19,a+PI/2))}for(const s of[-1,1])lace.push(e(.1,.06,.03,s*.17,.52,-.2,s*.5));
  const face=J(e(.255,.34,.09,.0,1.93,-.13),e(.13,.2,.06,0,1.6,-.12),e(.2,.11,.06,0,1.72,-.135)),hands=J(e(.1,.07,.04,-.09,.55,-.2,.4),e(.1,.07,.04,.13,.5,-.2,-.3),...[0,1,2,3].map(i=>e(.026,.07,.02,-.02+i*.045,.6-i*.012,-.225,.9)));
  const nose=J(e(.032,.1,.045,.0,1.9,-.215),e(.045,.03,.035,0,1.82,-.22)),cheeks=J(e(.07,.05,.02,-.13,1.83,-.2),e(.07,.05,.02,.13,1.83,-.2)),lips=J(e(.075,.016,.02,0,1.715,-.208),e(.055,.017,.02,0,1.69,-.206));
  const hair=[e(.31,.3,.075,0,2.12,-.105),e(.17,.15,.07,.02,2.44,-.1),e(.09,.24,.05,-.245,1.98,-.12,.1),e(.09,.24,.05,.245,1.98,-.12,-.1)];for(let i=0;i<9;i++)hair.push(shade(e(.016,.15,.02,-.2+i*.05,2.2,-.165,(i-4)*-.13),()=>i%2?1.35:.75));
  const eyes=J(e(.05,.024,.012,-.1,1.955,-.215),e(.05,.024,.012,.1,1.955,-.215)),dark=J(e(.022,.024,.012,-.093,1.955,-.224),e(.022,.024,.012,.107,1.955,-.224),e(.062,.011,.012,-.1,1.98,-.219,.06),e(.062,.011,.012,.1,1.98,-.219,-.06)),brow=J(e(.07,.012,.012,-.105,2.035,-.206,.12),e(.07,.012,.012,.105,2.035,-.206,-.12));
  const wand=J(put(cy(.022,.032,.95,8),.02,.62,-.245,0,0,1.15)),knife=J(put(cy(.026,.03,.2,8),.2,.45,-.25,0,0,-.5)),blade=J(put(cb(.03,.2,.012,.004),.29,.6,-.25,0,0,-.5));
  const p=(c,o={})=>({color:c,mat:'SmoothPlastic',shape:'Block',shadow:false,...o});
  M.push(one(k,'inner_portrait',3.3,[['frame',J(fr),metal('#9a7434')],['back',put(cb(W-.3,H-.3,.04,.004),0,H/2,-.03),wood('#6a4b30')],['ground',lit(ground,.95,-.55,2.2),p('#5a4a34')],['dress',lit(dress,1.1),p('#2b3a3a')],['sleeves',lit(arms,1.25),p('#33484a')],['lace',lit(J(lace),1.15),p('#d9cba6')],['skin',lit(J(face,hands),1.15,.05,1.9),p('#d6a07c')],['blush',lit(J(nose,cheeks),1.15,.05,1.9),p('#d2937a')],['lips',J(lips),p('#a45a4c')],['hair',lit(J(hair),1.2),p('#6b3f26')],['eyes',J(eyes),p('#e8dcc2')],['pupils',J(dark,brow),p('#3a2618')],['wand',J(wand,knife),p('#a87a48')],['blade',J(blade),p('#c9cfd2')]]))}
 // ── bundles hung from a beam to dry: sprigs, feathers, a bunch of wand blanks. Origin = the nail
 {const R=rng(31),tw=[],bl=[],st=[],herb=new Wild(rng(77),'leaves');const B=[[-.9,.0],[-.3,1],[.35,2],[.95,0]];for(const[x,kd]of B){const L0=.5+R.r(0,.25);st.push(put(cy(.012,.012,L0,5),x,-L0/2,0));if(kd==1){for(let i=0;i<7;i++){const a=i/7*2*PI;bl.push(shade(put(cy(.045,.05,1.5,7),x+cos(a)*.09,-L0-.7,sin(a)*.09,cos(a)*.05,0,sin(a)*.05),()=>.8+.06*(i%4)))}st.push(put(cy(.17,.17,.07,10),x,-L0-.25,0),put(cy(.17,.17,.05,10),x,-L0-1.1,0))}else for(let i=0;i<16;i++){const a=i*2.4,r=.05+.17*(i/16),l=R.r(.8,1.2),tx=x+cos(a)*r*1.5,tz=sin(a)*r*1.5;tw.push(put(cy(.01,.012,l,4),x+cos(a)*r*.75,-L0-l/2,sin(a)*r*.75,sin(a)*-.12,0,cos(a)*.12));for(let j=0;j<5;j++){const o=R.r(0,6.28);herb.leaf(['brown','green','tan','dark','green'][Math.floor(R.r(0,4.99))],k.V(tx+cos(o)*.05,-L0-l*(.4+.14*j),tz+sin(o)*.05),R.r(0,6.28),k.V(cos(o),R.r(-.2,.5),sin(o)).normalize(),kd?.16:.24,{two:true,st:3,curl:R.r(.3,1.1),fold:.5,wide:.5,c:R.r(.7,1.05)})}}}
  M.push(one(k,'inner_bundles',2,[['string',J(st),wood('#b59a6a',{mat:'Fabric',shadow:false})],['stalks',J(tw),wood('#6b5a34',{shadow:false})],['leaves',herb.geo(),{color:'#b9b79a',mat:'Fabric',shape:'Block',shadow:false}],['blanks',J(bl),wood('#a87a4c')]]))}
 // ── the rug: one old Persian, photographed from nothing (sheet room_rug, knot by knot). It lies like wool: a long wave, one ruck, a corner that has turned up, a fringe that is half worn away
 {const W=11.4,D=7.6,R=rng(77),TH=.055;const at=(u,v)=>{const x=-W/2+W*u,z=-D/2+D*v,ed=min(min(u,1-u)*W,min(v,1-v)*D),ruck=.07*exp(-((((x-3.4)+.35*z)/.32)**2))*cl(1-abs(z-1.6)/2.4),co=exp(-((u-1)**2*W*W+(v-1)**2*D*D)/.5);return[x+.04*sin(z*1.3)+.03*sin(z*3.1+1),.012+TH*cl(ed/.05)+.012*sin(x*1.3+z*.8)+.008*sin(z*2.1-x*.5)+ruck+.16*co,z+.03*sin(x*.9)+.02*sin(x*2.7)]};
  const g=surf((u,v)=>at(v,u),44,66);{const h=g.index?g.toNonIndexed():g,P=h.attributes.position,U=new Float32Array(P.count*2);for(let i=0;i<P.count;i++){U[i*2]=cl((P.getX(i)+W/2)/W,.003,.997);U[i*2+1]=cl((P.getZ(i)+D/2)/D,.003,.997)}h.setAttribute('uv',new k.T.Float32BufferAttribute(U,2));h.userData.skin='room_rug';
   const fr=[];for(let j=0;j<120;j++)for(const s of[-1,1]){if(R()<.16)continue;const z=-D/2+.05+j*(D-.1)/119,l=R.r(.12,.34),a=R.r(-.5,.5),e=at(s>0?1:0,(z+D/2)/D);fr.push(shade(put(cb(l,.018,.03,.006),e[0]+s*l*.48*cos(a),e[1]+.004+.01*R(),z+sin(a)*l*.4,0,-s*a,0),()=>R.r(.6,1)))}
   M.push(one(k,'inner_rug',.1,[['pile',h,{color:'#ffffff',mat:'Fabric',shape:'Block',shadow:false}],['fringe',J(fr),{color:'#c9b692',mat:'Fabric',shape:'Block',shadow:false,skin:['jute',1.2,'x','#d8c6a2']}]]))}}
 return M};
