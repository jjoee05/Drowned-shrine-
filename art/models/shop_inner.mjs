// The inside of the shop, close up: floor boards, fielded panelling, cornice, Wilhelmina's portrait, bundles from the beams. Owner: inside (row SHOP).
// Floor tiles: origin = centre, top at y 0.05, boards run along Z. Wall pieces: back on z 0, front to -Z, origin bottom centre.
import {PAL,rb,cy,one,wood,metal} from './_shop_lib.mjs';
import {surf,cb,put,J,shade,sh,ball,rng,lerp,cl,sin,cos,PI,abs,exp,min} from './_props.mjs';
export default k=>{const M=[];
 // ── floor: real boards, 0.6 to 0.75 wide, random joints, hollowed and pale where people walk, dark along the walls
 const floor=(name,W,D,seed,path)=>{const R=rng(seed),lay=[[],[],[]],nails=[];let x=-W/2;const n=Math.round(W/.69),w=W/n;
  for(let i=0;i<n;i++,x+=w){let z=-D/2;while(z<D/2-.01){let l=R.r(3.2,6.4);if(D/2-z-l<1.6)l=D/2-z;const v=R.r(.8,1.12),dip=R.r(-.012,.004),cx=x+w/2,cz=z+l/2;
    const g=put(cb(w-.035,.05,l-.03,.012),cx,.025+dip,cz);const s1=R.r(0,9),t=R.r(-.004,.004);
    lay[Math.floor(R.r(0,2.999))].push(shade(g,(px,py,pz)=>{const walk=path?exp(-(((px+path[0])/path[1])**2)):0;return v*(1+.16*walk)*(1+.05*sin(pz*1.7+s1)+.03*sin(pz*5+s1*2))*(py<.03+dip?.55:1)}));
    for(const e of[z+.16,z+l-.18])for(const q of[-.2,.2])nails.push(put(cy(.022,.022,.01,6),cx+q,.052+dip,e));z+=l}}
  M.push(one(k,name,1,[['a',J(lay[0]),wood('#6a472e',{shadow:false})],['b',J(lay[1]),wood('#75502f',{shadow:false})],['c',J(lay[2]),wood('#5c3c26',{shadow:false})],['nails',J(nails),metal('#2c2724',{shadow:false})]]))};
 floor('inner_floor_a',4.12,11.7,3);floor('inner_floor_b',4.12,11.7,8,[0,2.6]);floor('inner_floor_c',4.12,11.7,14);floor('inner_floor_d',4.2,14.8,21);
 // ── fielded panelling, 2.4 wide, 3 high: stiles and rails, a rolled moulding, a raised field with bevelled edges. Old paint: rubbed at the edges, darker in the corners
 {const W=2.4,H=3,age=(g,v=1)=>shade(g,(x,y,z)=>v*(.74+.26*cl(y/.9))*(1+.05*sin(x*9+y*3)+.04*sin(y*17+x*2)));
  const fr=[],mo=[],fi=[];
  fr.push(put(cb(W,H-.1,.02,.003),0,H/2,-.012),rb(.34,H-.5,.12,-W/2+.17,H/2+.12,-.06,0,0,0,.025),rb(.34,H-.5,.12,W/2-.17,H/2+.12,-.06,0,0,0,.025),rb(W-.66,.34,.115,0,H-.3,-.058,0,0,0,.025),rb(W-.66,.36,.115,0,.62,-.058,0,0,0,.025));
  const x=W/2-.34,y0=.8,y1=H-.47,c=.055;for(const s of[-1,1])mo.push(put(cy(c,c,y1-y0,8),s*(x-.03),(y0+y1)/2,-.085));for(const y of[y0+.03,y1-.03])mo.push(put(cy(c,c,2*x,8),0,y,-.085,0,0,PI/2));
  { // raised field: a flat top with four sloping sides
   const fx=x-.1,f0=y0+.1,f1=y1-.1,b=.17;fi.push(put(cb(2*fx,f1-f0,.03,.005),0,(f0+f1)/2,-.03),rb(2*(fx-b),f1-f0-2*b,.1,0,(f0+f1)/2,-.05,0,0,0,.045))}
  const base=[rb(W,.42,.2,0,.21,-.1,0,0,0,.03),put(cy(.05,.05,W,8),0,.45,-.13,0,0,PI/2)],cap=[rb(W,.09,.34,0,H-.045,-.17,0,0,0,.035),rb(W,.09,.2,0,H-.13,-.1,0,0,0,.03)];
  M.push(one(k,'inner_panel',3,[['frame',age(J(fr)),{...wood('#33594a'),slot:'paint'}],['field',age(J(fi),1.1),{...wood('#3b6655',{shadow:false}),slot:'field'}],['mould',age(J(mo),.86),{...wood('#2d4f42',{shadow:false}),slot:'paint'}],['trim',J(age(J(base),.9),J(cap)),wood('#5a3a24')]]))}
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
 {const R=rng(31),tw=[],lf=[],lf2=[],bl=[],st=[];const B=[[-.9,.0],[-.3,1],[.35,2],[.95,0]];for(const[x,kd]of B){const L0=.5+R.r(0,.25);st.push(put(cy(.012,.012,L0,5),x,-L0/2,0));if(kd==1){for(let i=0;i<7;i++){const a=i/7*2*PI;bl.push(shade(put(cy(.045,.05,1.5,7),x+cos(a)*.09,-L0-.7,sin(a)*.09,cos(a)*.05,0,sin(a)*.05),()=>.8+.06*(i%4)))}st.push(put(cy(.17,.17,.07,10),x,-L0-.25,0),put(cy(.17,.17,.05,10),x,-L0-1.1,0))}else for(let i=0;i<16;i++){const a=i*2.4,r=.05+.17*(i/16),l=R.r(.8,1.2),tx=x+cos(a)*r*1.5,tz=sin(a)*r*1.5;tw.push(put(cy(.01,.012,l,4),x+cos(a)*r*.75,-L0-l/2,sin(a)*r*.75,sin(a)*-.12,0,cos(a)*.12));for(let j=0;j<3;j++)(j%2?lf:lf2).push(put(ball(kd?.03:.05,.11,.022,5,3),tx+R.r(-.06,.06),-L0-l*(.5+.2*j),tz+R.r(-.06,.06),R.r(-.6,.6),R.r(0,3),R.r(-.6,.6)))}}
  M.push(one(k,'inner_bundles',2,[['string',J(st),wood('#b59a6a',{mat:'Fabric',shadow:false})],['stalks',J(tw),wood('#6b5a34',{shadow:false})],['leaves',J(lf),wood('#6d7a4a',{mat:'Fabric'})],['leaves2',J(lf2),wood('#8a8452',{mat:'Fabric',shadow:false})],['blanks',J(bl),wood('#a87a4c')]]))}
 // ── the rug: knotted in small squares, one colour a knot, so nothing lies on top of anything else. Five old dyes, worn pale down the middle where people stand
 {const W=11.4,D=7.6,nx=92,nz=62,R=rng(77),q={red:[],navy:[],cream:[],green:[],rust:[]};const lum={};
  const tri=t=>abs(((t%1)+1)%1-.5)*2;
  const dye=(i,j)=>{const a=min(i,nx-1-i),b=min(j,nz-1-j),e=min(a,b),t=a<b?j:i; // e = knots in from the edge
   if(e<1)return'navy';if(e<2)return'cream';if(e<7){const m=(t+(a<b?1:3))%8,d=abs(m-4)+abs(e-4.5);return d<1.6?'cream':d<2.8?'rust':'navy'}if(e<8)return'cream';if(e<9)return'rust';if(e<10)return'navy';
   const x=(i+.5-nx/2)/(nx/2-10),z=(j+.5-nz/2)/(nz/2-10),A=abs(x),B=abs(z),m=A*1.25+B; // stepped medallion
   if(m<.16)return'cream';if(m<.3)return'navy';if(m<.36)return'cream';if(m<.62)return tri(x*5)+tri(z*4)<.55?'cream':'green';if(m<.7)return'navy';if(m<.74)return'cream';
   if(A+B>1.62)return A+B>1.7?'green':'cream';
   const u=((i%8)+8)%8-4,v=((j%8)+8)%8-4,n=abs(u)+abs(v);return n==0?'cream':n==1?'rust':n==2&&(u==0||v==0)?'navy':'red'};
  const at=(i,j)=>{const x=-W/2+W*i/nx,z=-D/2+D*j/nz;return[x,.045+.02*sin(x*1.3+z*.8)+.012*sin(z*2.1-x*.5),z]};
  for(let i=0;i<nx;i++)for(let j=0;j<nz;j++){const x=-W/2+W*(i+.5)/nx,z=-D/2+D*(j+.5)/nz,v=(.82+.12*R.r(0,1))*(1+.22*exp(-(x*x/9+z*z/5)))*(1+.05*sin(j*2.4));
   q[dye(i,j)].push(shade(surf((a,b)=>at(i+b,j+a),1,1),()=>v))}
  const fr=[];for(let j=0;j<44;j++)for(const s of[-1,1])fr.push(shade(put(cb(.3+R.r(0,.12),.02,.07,.004),s*(W/2+.15),.025,-D/2+.08+j*(D-.16)/43,0,R.r(-.25,.25),0),()=>R.r(.75,1)));
  const f=(c)=>({color:c,mat:'Fabric',shape:'Block',shadow:false});
  M.push(one(k,'inner_rug',.1,[['red',J(q.red),f('#6d1f22')],['navy',J(q.navy),f('#232d44')],['cream',J(q.cream,fr),f('#b9a274')],['green',J(q.green),f('#35503f')],['rust',J(q.rust),f('#8f4a2a')]]))}
 return M};
