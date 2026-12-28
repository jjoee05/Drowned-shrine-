// THE BINDING FURNACE, seen from a hand's width. A wandmaker's bench furnace: the rune iron is heated in it and comes out glowing. Owner: forge.
// Models: forge_body (bricks, straps, hood, flue: nothing moves), forge_door (origin on the hinge pin, at the sill), forge_damper (origin on its axle), forge_tray (origin at its front, on the runners), forge_coals.
// Authored at wand scale (a wand is 3.2 long); world/Forge.luau builds it 4x. Front looks to -Z. The mouth is centred on x=0, sill y=.93, arch centre y=1.4, half width .52.
import * as L from './forge_lib.mjs';
const {C,T,V,J,ok,sh,chunk,lat,lathe,limb,surf,tube,tor,rod,ball,put,flat,twoSided,bake,diet,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,text,scroll,TAU,n2,fbm,tone,n3,block,brick,ribbon,arcP,arch,rivet,flip,lump,IRON,BLUED,COPPER}=L;
const S={pack:'forge'},X=1.3,Z=1.0,Y0=.36,CH=.19,YC=1.4,SILL=.93;
// how sooty a spot on the front is: a plume climbs from the mouth, a smaller one from the ash hole
const soot=(x,y)=>cl(1.3*exp(-((x/(.4+.62*max(0,y-1.62)))**2))*ss(1.42,1.98,y+.12*(fbm(x*7,y*2,2)-.5))*(.7+.6*fbm(x*6,y*2.5,3))+.8*exp(-((x/.6)**2)-(((y-.78)/.09)**2)));
// where the flame licks past the door the brick has been burnt pale: a collar round the mouth, below the soot
const bleach=(x,y)=>exp(-(((hypot(x,max(0,y-YC)*1.1)-.74)/.2)**2))*ss(.86,1.0,y)*ss(2.0,1.6,y);
const iron=(x,y,z)=>lerp(.62,1.05,n3(x*9,y*9,z*9,3));
export default k=>{const out=[];const R=rng(411);
 {const m=k.model('forge_body',{height:5.6,...S}).bone('Root',null,[0,0,0]);const hue=[[],[],[],[],[],[],[]];let sd=3;
  const add=(g,x,y,front)=>{const v=R.r(.6,1),s=sd,pp=g.attributes.position;let mx=0,my=0;for(let i=0;i<pp.count;i++){mx+=pp.getX(i)/pp.count;my+=pp.getY(i)/pp.count}const S0=front?soot(mx,my):0,B0=front?bleach(mx,my):0,r0=R(),r1=R();hue[S0>.6?6:S0>.27?5:B0>.42?4:r0<.52?(front?0:3):r1<.62?1:2].push(tone(g,(a,b,c)=>{const pit=lerp(.16,1,ss(.3,.5,n3(a*21+s,b*26,c*21)))*lerp(.8,1.05,n2(a*5+s,b*9)),so=front?soot(a,b):.25*ss(1.4,2.3,b)*fbm(c*4+s,b*3);return v*pit*lerp(1,.03,so)*lerp(.62,1,ss(Y0,Y0+.3,b))}))};
  // one course from a to b of bricks about .5 long, laid in the wall; place() puts the finished brick on its side of the furnace
  const course=(c,a,b,place,n,front)=>{let x=a;const first=c%2?.26:.5;let i=0;while(x<b-.03){let l=(i++?.5:first)+R.r(-.03,.03);if(b-x-l<.16)l=b-x;const w=min(l,b-x)-.032,cx=x+l/2,cy=Y0+(c+.5)*CH;
    const cracked=front&&((c==3&&cx<-.9)||(c==5&&cx<-.9)||(c==7&&cx>.75)||(c==9&&abs(cx)<.4));sd++;
    const tilt=R.r(-.018,.018),dz=R.r(-.02,.016);const lay=g=>place(put(g,0,0,dz,0,R.r(-.02,.02),tilt),cx,cy);
    if(cracked){const at=R.r(-.08,.08)*w,zig=(y)=>at+.03*(n2(y*55+sd,sd)-.5)+.3*y,hw=w/2;for(const s of[-1,1]){const g=brick(w/2,CH-.026,.12,sd+s,[4,4,0],{r:.007,fn:(x,y,z)=>{const t=x/(w/2)+.5;return s<0?[lerp(-hw,zig(y)-.006,t),y-.003,z]:[lerp(zig(y)+.006,hw,t),y+.004,z+.008]}});add(lay(g),cx,cy,front)}}
    else add(lay(brick(w,CH-.026,.12,sd,n)),cx,cy,front);x+=l}};
  const F=(g,x,y)=>put(g,x,y,-Z+.06),SR=(g,x,y)=>put(put(g,x,y,-X+.06),0,0,0,0,PI/2,0),SL=(g,x,y)=>put(put(g,x,y,-X+.06),0,0,0,0,-PI/2,0);
  for(let c=0;c<10;c++){const ym=Y0+(c+.5)*CH;let g=c<2?.57:c<3?0:ym<YC?.8:abs(ym-YC)<.76?Math.sqrt(.8**2-(ym-YC)**2):0;
   if(g<.1)course(c,-X,X,F,[6,3,0],true);else{course(c,-X,-g,F,[6,3,0],true);course(c,g,X,F,[6,3,0],true)}
   course(c,-Z,Z,SR,[2,1,0],false);course(c,-Z,Z,SL,[2,1,0],false)}
  // jambs and arch: wedge bricks, a little proud, black at the lip
  for(const s of[-1,1])for(let i=0;i<2;i++){sd++;add(put(brick(.265,.222,.3,sd,[3,3,1]),s*.65,SILL+.1175+i*.235,-Z+.1),0,0,true)}
  for(let i=0;i<9;i++){sd++;const a0=(i+.5)/9*PI,key=i==4;add(put(brick(.216,key?.32:.26,key?.34:.3,sd,[3,3,1],{fn:(x,y,z)=>{const a=a0-x/.65,r=.65+y+(key?.03:0);return[cos(a)*r,sin(a)*r,z]}}),0,YC,-Z+.1-(key?.02:0)),0,0,true)}
  // years on the face: hairline cracks creeping out from the mouth, spalls where the glaze has popped off
  {const face=ok(L.merge(hue[0],hue[1],hue[2],hue[4],hue[5],hue[6])),at0=L.probe(face,'z'),at=(x,y)=>{const h=at0(x,y);return h!==null&&h>Z-.05?h:null},dk=L.scars(at,'z'),lt=L.scars(at,'z',.002);
   for(let i=0;i<34;i++){const a=R.r(-.1,PI+.1),q=R.r(.62,1.15),x=cos(a)*q,y=YC+sin(a)*q*.8;dk.crack(x,y,a+R.r(-.6,.6),R.r(.12,.34),R.r(.0022,.005),i+1)}
   for(let i=0;i<150;i++){const x=R.r(-1.18,1.18),y=R.r(Y0,2.2);dk.chip(x,y,R.r(.004,.013),i)}for(let i=0;i<34;i++){const x=R.r(-1.18,1.18),y=R.r(Y0,2.1);if(soot(x,y)<.25)lt.chip(x,y,R.r(.007,.02),i+3)}
   m.piece('scars','Root',dk.geo(),{color:'#24160f',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});m.piece('spalls','Root',lt.geo(),{color:'#c08f64',mat:'Concrete',shape:'Block',shadow:false,ao:false})}
  const hx=['#b5774e','#a8482a','#8c4e36','#b8693f','#cfae84','#673e2d','#2b221d'];hue.forEach((h,i)=>m.piece('bricks'+i,'Root',J(h),{color:hx[i],mat:'Concrete',shape:'Block',ao:false}));
  // mortar: rough beds behind the bricks, open where the mouth and the ash hole are
  const hole=(x,y)=>(abs(x)<.5&&y<.74)||(abs(x)<.56&&y>SILL-.02&&y<YC)||hypot(x,y-YC)<.56;
  const sheet=(nu,nv,W,z,holes)=>{const p=[];const at=(i,j)=>{const x=lerp(-W,W,i/nu),y=lerp(Y0,Y0+10*CH,j/nv);return[x,y,z-.018*fbm(x*14,y*14,2)]};for(let i=0;i<nu;i++)for(let j=0;j<nv;j++){const a=at(i,j),b=at(i+1,j),c=at(i+1,j+1),d=at(i,j+1);if(holes&&hole((a[0]+c[0])/2,(a[1]+c[1])/2))continue;p.push(...a,...c,...b,...a,...d,...c)}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.computeVertexNormals();return ok(g)};
  const mort=(g,f)=>tone(g,(x,y,z)=>lerp(.5,1,fbm(x*9+z*9,y*9,2))*(f?lerp(1,.06,soot(x,y)):.8));
  {const M=L.split(ok(L.merge(mort(sheet(44,34,X,-Z+.046,true),true),mort(ok(surf((u,v)=>{const a=lerp(-.05,1.05,u)*PI,r=lerp(.54,.78,v);return[cos(a)*r,YC+sin(a)*r,-Z+.004-.014*fbm(a*9,r*20,2)]},34,3).toNonIndexed()),true),put(mort(sheet(6,6,Z,-X+.055)),0,0,0,0,PI/2,0),put(mort(sheet(6,6,Z,-X+.055)),0,0,0,0,-PI/2,0),put(mort(sheet(3,3,X,-Z)),0,0,0,0,PI,0))),2,(x,y,z)=>z<-Z+.2&&abs(x)<X&&soot(x,y)>.4?1:0);m.piece('mortar','Root',M[0],{color:'#5e5146',mat:'Concrete',shape:'Block',shadow:false,ao:false});m.piece('mortar_soot','Root',M[1],{color:'#2a211c',mat:'Concrete',shape:'Block',shadow:false,ao:false})}
  // lining: the throat of the fire, courses still showing, glazed by the heat
  const A=arch(.53,SILL-.03,YC,26,4),NA=A.length-1;const LZ=[];for(let c=0;c<6;c++){const z=lerp(-Z+.02,.5,c/6);LZ.push([z,1],[z+.02,1],[z+.032,0],[z+.13,0])}LZ.push([.5,0]);const lin=surf((u,v)=>{const p=A[Math.round(u*NA)],[z,gr]=LZ[Math.round(v*24)],q=1+.035*gr-.035*fbm(p[0]*8+z*5,p[1]*8,2);return[p[0]*q,YC+(p[1]-YC)*q,z]},NA,24);
  const back=surf((u,v)=>{const a=u*TAU,r=v*.72;return[cos(a)*r*.8,1.35+sin(a)*r*.85,.48-.05*fbm(cos(a)*r*6,sin(a)*r*6,2)]},18,5);
  const inward=(g,fx,fy)=>{g=L.fix(g);const p=g.attributes.position,n=g.attributes.normal;let s=0;for(let i=0;i<p.count;i++)s+=n.getX(i)*(fx-p.getX(i))+n.getY(i)*(fy-p.getY(i))-n.getZ(i)*.2;return s<0?flip(g):ok(g)};
  m.piece('lining','Root',ok(L.merge(tone(inward(lin,0,1.2),(x,y,z)=>lerp(.35,1,ss(-Z,-.4,z))*lerp(.45,1,ss(.3,.6,n3(x*7,y*7,z*7)))),tone(inward(back,0,1.35),(x,y)=>lerp(.8,1,n2(x*9,y*9))))),{color:'#a86a45',mat:'Concrete',shape:'Block',shadow:false,ao:false});
  // ash hole: a black box with the grate above
  m.piece('ashpit','Root',J(put(flip(block(1.04,.4,1.2,[1,1,1],.01)),0,.55,-.38),[...Array(7)].map((_,i)=>put(block(.05,.05,1.1,[1,1,2],.012),(i-3)*.14,.735,-.4))),{color:'#1d1917',mat:'CorrodedMetal',shape:'Block',shadow:false,ao:false});
  m.piece('grateglow','Root',J([...Array(6)].map((_,i)=>put(block(.07,.012,.8,[1,1,1],.004),(i-2.5)*.14,.755,-.45))),{color:'#e2440f',mat:'Neon',shape:'Block',shadow:false,ao:false});
  // ---- ironwork
  const I=[],RV=[],PL=[];
  // base plate, sagged between its feet; cornice plate, warped by twenty winters of heat: one corner has lifted
  const wb=(x,y,z)=>[x,y+.012*sin(x*2.4+1)-.018*ss(1,0,abs(x)/1.4)+.004*n3(x*8,y,z*8),z+.01*sin(x*5)];
  PL.push(put(block(2.86,.09,2.2,[12,1,5],.02,{fn:wb}),0,.3,0));
  const wc=(x,y,z)=>[x,y+.075*ss(.7,1.5,x)*ss(.2,-1.1,z)+.018*sin(x*3.1)+.02*ss(-.9,-1.45,x)*sin(z*4),z-.03*exp(-((x/.5)**2))*ss(0,-1,z)];
  PL.push(put(block(2.9,.075,2.24,[16,1,6],.018,{fn:wc}),0,2.31,0));PL.push(put(block(2.66,.06,2.06,[8,1,4],.015),0,2.25,0));
  for(let i=0;i<11;i++){const x=(i-5)*.262;RV.push(rivet(x,.3+wb(x,0,-1.1)[1],-1.105,.026));const c=wc(x,0,-1.1);RV.push(rivet(x,2.31+c[1],-1.115+c[2]+1.1,.024))}
  // corner angles: two leaves, bowed off the brick, running up into a scroll
  for(const sx of[-1,1]){const bowz=(y)=>-.012-.02*sin(cl((y+.95)/1.9)*PI*2+sx);
   I.push(put(block(.2,1.86,.035,[1,12,1],.01,{fn:(x,y,z)=>[x+.006*sin(y*7),y,z+bowz(y)]}),sx*(X-.07),1.3,-Z-.012));
   I.push(put(block(.035,1.86,.2,[1,12,1],.01,{fn:(x,y,z)=>[x-sx*bowz(y)*.7,y,z]}),sx*(X+.02),1.3,-Z+.075));I.push(put(block(.05,1.86,.18,[1,4,1],.01),sx*(X+.02),1.3,Z-.08));
   for(let i=0;i<7;i++){const y=.5+i*.265;RV.push(rivet(sx*(X-.07)+(i%2?.045:-.045),y,-Z-.032+bowz(y-1.3),.03));RV.push(put(rivet(0,0,0,.028),sx*(X+.045),y+.06,-Z+.09,0,-sx*PI/2,0))}
   // the curl: tapering bar that leaves the corner, swells out and rolls up on itself like a fern
   const curl=[[0,0,0],[.1,.12,-.05],[.27,.3,-.12],[.4,.56,-.17],[.36,.8,-.17],[.2,.88,-.15],[.08,.78,-.13],[.12,.66,-.12],[.21,.68,-.12]].map(([a,b,c])=>[sx*(X-.05+a),2.3+b,-Z+.02+c]);
   I.push(limb(curl,t=>lerp(.06,.026,t)*(t>.985?.4:1),44,8,(t,q)=>1+.18*cos(q*4)));I.push(ball(.05,.05,.05,8,6).translate(...curl[8]));
   // feet: cabriole legs with a rolled toe
   for(const sz of[-1,1])I.push(limb([[0,.3,0],[.13,.24,-.08],[.16,.13,-.11],[.09,.05,-.07],[.17,.045,-.12],[.25,.075,-.17],[.22,.12,-.155]].map(([a,b,c])=>[sx*(1.2+a),b,sz*(.9-c)]),t=>lerp(.085,.034,t),22,8))}
  // two flat bands round the belly, bolted at the middle of each side
  for(const[y,b]of[[.84,.0],[2.14,.02]]){for(const s of[-1,1]){const w=y<1?.62:X-.0;const x0=y<1?.68:0;if(y>1&&s>0)continue;const cx=y<1?s*(x0+w/2):0,W=y<1?w:2*X;I.push(put(block(W,.085,.028,[y<1?4:14,1,1],.009,{fn:(x,q,z)=>[x,q+.006*sin(x*6+y),z-.018*sin((x/W+.5)*PI*3)**2]}),cx,y,-Z-.05))}
   for(const s of[-1,1])I.push(put(block(.028,.085,2*Z,[1,1,8],.009,{fn:(x,q,z)=>[x+s*.015*sin(z*4+y)**2,q,z]}),s*(X+.035),y,0))}
  for(const x of[-1.0,-.75,.75,1.0])RV.push(rivet(x,.84,-Z-.07,.026));for(const x of[-1.0,-.68,-.34,0,.34,.68,1.0])RV.push(rivet(x,2.14,-Z-.075,.026));
  for(const s of[-1,1])for(const z of[-.6,-.2,.2,.6])for(const y of[.84,2.14])RV.push(put(rivet(0,0,0,.028),s*(X+.06),y,z,0,-s*PI/2,0));
  // door frame: heavy arched bar, its lip burnt thin; sill shelf with a worn dip where irons have rested
  I.push(ribbon(arch(.555,SILL,YC,22,4),.09,.07,{z:(t,p)=>-.012*sin(t*19)}).translate(0,0,-Z-.065));
  for(let i=0;i<9;i++){const a=(i+.5)/9*PI;RV.push(rivet(cos(a)*.555,YC+sin(a)*.555,-Z-.1,.02,6))}
  I.push(put(block(1.42,.06,.42,[14,1,5],.016,{fn:(x,y,z)=>[x,y-.022*exp(-(((x-.15)/.1)**2))*(y>0?1:0)*ss(.1,-.15,z)-.03*ss(0,-.2,z)*(.6+.4*sin(x*4)),z-.015*sin(x*7)]}),0,.905,-Z-.12));
  for(const s of[-1,1])I.push(put(ribbon([[0,0],[.0,-.1],[.04,-.18],[.12,-.24],[.2,-.25]].map(([a,b])=>[a,b]),.03,.05),s*.6,.9,-Z-.27,0,PI/2,0));
  // fixed halves of the hinges, and the catch for the latch
  for(const y of[1.13,1.5]){I.push(rod([.72,y-.135,-1.15],[.72,y-.05,-1.15],.036,10));I.push(rod([.72,y+.05,-1.15],[.72,y+.135,-1.15],.036,10));for(const q of[-.092,.092])I.push(put(block(.2,.07,.045,[2,1,1],.01),.82,y+q,-1.1));I.push(put(block(.12,.34,.05,[1,2,1],.012),.93,y,-1.06));for(const q of[-.12,.12])RV.push(rivet(.93,y+q,-1.085,.022))}
  I.push(put(ribbon([[0,0],[-.07,.0],[-.1,.03],[-.09,.075],[-.05,.085]],.028,.05),-.66,1.375,-1.13,0,PI/2,0));I.push(put(block(.12,.2,.04,[1,1,1],.01),-.68,1.36,-1.06));RV.push(rivet(-.68,1.43,-1.08,.02),rivet(-.68,1.29,-1.08,.02));
  const dirty=(x,y,z)=>iron(x,y,z)*(y>.9?lerp(1,.25,soot(x,y)*ss(-.9,-1.0,z)):1);
  m.piece('iron','Root',tone(J(I),dirty),{color:IRON,mat:'CorrodedMetal',shape:'Block'});m.piece('plates','Root',tone(J(PL),dirty),{color:'#534e4c',mat:'CorrodedMetal',shape:'Block'});m.piece('rivets','Root',tone(J(RV),(x,y,z)=>min(1,1.25*dirty(x,y,z))),{color:'#5c5856',mat:'Metal',shape:'Block',shadow:false});
  // ---- hood: four-sided at the skirt, round at the neck, drawn in like a bell; plates lapped and riveted up the corners
  const HY=2.36,HH=1.05,hood=(a,t,o=0)=>{const e=ss(0,1,t),q=1-t,w=lerp(.25,1.2,q**1.9*.86+q*.14)+o,d=lerp(.25,.94,q**1.9*.86+q*.14)+o,p=lerp(2,7,(1-e)**1.4),c=cos(a),s=sin(a),r=(abs(c)**p+abs(s)**p)**(-1/p),wr=1+.022*(n3(c*2.2,s*2.2,t*3)-.5)*4*(1-t);return[c*r*w*wr,HY+HH*t-.02*sin(a*4+1)*(1-t),.06*t+s*r*d*wr]};
  const H=J(surf((u,v)=>{const a=u*TAU;return hood(a+.11*sin(4*a)*-1*(1-v),v)},56,20,true));
  const stain=(x,y,z)=>{const t=(y-HY)/HH;return z>0?0:cl(1.25*exp(-((x/lerp(.75,.3,t))**2))*ss(1.05,.05,t)*(.45+.9*fbm(x*11+.6*sin(y*4),y*1.3,3)))};
  m.piece('hood','Root',tone(H,(x,y,z)=>lerp(.42,1.05,n3(x*5,y*7,z*5,3))*lerp(1,.05,stain(x,y,z))*lerp(.5,1,ss(HY,HY+.12,y))*lerp(1,.6,ss(.35,.5,fbm(Math.atan2(z,x)*9,y*.8,2)))),{color:'#a39a90',mat:'CorrodedMetal',shape:'Block'});
  // lay something flat on the front of the hood, at height share t, o out from the skin
  const onHood=(g,x,t,o)=>{const a=hood(-PI/2,t-.08,0),b=hood(-PI/2,t+.08,0),c=hood(-PI/2,t,0),an=Math.atan2(b[2]-a[2],b[1]-a[1]);return put(g,x,c[1]+sin(an)*o,c[2]-cos(an)*o,an,0,.012)};
  const seam=[];for(let i=0;i<4;i++){const a=PI/4+i*PI/2,cor=i==0||i==1?.62:.62;const an=[cor,PI-cor,PI+cor,TAU-cor][i];const pt=t=>{const b=lerp(an,a,ss(.25,.9,t));return hood(b,t,.012)};
   seam.push(limb(Array.from({length:12},(_,j)=>pt(j/11)),()=>.034,24,6,(t,q)=>1+.25*cos(2*q)));if(i>1)for(let j=0;j<9;j++){const t=(j+.5)/9;for(const o of[-.055,.055]){const p=hood(lerp(an,a,ss(.25,.9,t))+o/lerp(1.1,.3,t),t,.01);seam.push(ball(.022,.022,.022,6,4).translate(...p))}}}
  // collar: heat-blued rings where hood becomes flue
  // a patch over an old burn-through, put on in a hurry by somebody who owned more rivets than patience; and the lap of the lower skirt
  const pw=.17,ph=.13;seam.push(onHood(block(pw*2,ph*2,.016,[2,2,1],.006,{fn:(x,y,z)=>[x*(1+.12*y/ph),y+.02*x/pw,z]}),-.13,.56,.012),[-1,0,1].flatMap(i=>[-1,1].map(j=>onHood(rivet(i*pw*.78,j*ph*.72,-.008,.017,6),-.13,.56,.012))));
  m.piece('seams','Root',tone(J(seam),iron),{color:'#6a625c',mat:'Metal',shape:'Block',shadow:false});
  const NK=HY+HH;m.piece('collar','Root',J(put(lat([[.25,-.05],[.34,-.04],[.35,0],[.31,.03],[.31,.09],[.34,.12],[.34,.16],[.25,.18]],28),0,NK,.06),[...Array(10)].map((_,i)=>{const a=i/10*TAU;return ball(.02,.02,.02,6,4).translate(cos(a)*.315,NK+.06,.06+sin(a)*.315)})),{color:BLUED,mat:'Metal',shape:'Cylinder',refl:.08});
  // damper drum: cast iron, with a notched quadrant and the only two settings anyone uses
  const DY=NK+.42;m.piece('drum','Root',tone(J(put(lat([[.24,-.26],[.31,-.25],[.32,-.2],[.275,-.18],[.275,.18],[.32,.2],[.31,.25],[.24,.26]],28),0,DY,.06),
   ribbon(arcP(0,DY,.27,-.25*PI,1.25*PI,26),.05,.02,{z:(t,p)=>-.255+.0*p[0]}).translate(0,0,.0),[...Array(7)].map((_,i)=>{const a=lerp(-.2,1.2,i/6)*PI;return put(block(.016,.05,.03,[1,1,1],.004),cos(a)*.305,DY+sin(a)*.305,-.255,0,0,a-PI/2)}),rod([0,DY,-.3],[0,DY,.0],.035,10),put(block(.4,.06,.05,[2,1,1],.012),0,DY,-.225),[-1,1].map(s=>rod([s*.17,DY,-.25],[s*.17,DY,-.1],.02,7))),iron),{color:'#4d4a4a',mat:'CorrodedMetal',shape:'Cylinder'});
  // flue: copper, dented, seamed, leaning the way everything in Lantern Lane leans
  const FL=t=>{const y=DY+.24+t*2.6;return[.42*ss(.1,.75,t),y,.06+.05*sin(t*5)]};const den=(t,q)=>1-.09*exp(-(((t-.2)/.035)**2)-(((q-4.4)/.5)**2))-.07*exp(-(((t-.52)/.05)**2)-(((q-5.3)/.6)**2))+.008*sin(t*160);
  m.piece('flue','Root',tone(J(limb([...Array(9)].map((_,i)=>FL(i/8)),()=>.235,56,24,den)),(x,y,z)=>lerp(.42,1.06,n3(x*4,y*3.2,z*4,3))*lerp(.55,1,ss(DY+.2,DY+.75,y))),{color:COPPER,mat:'Metal',shape:'Cylinder',refl:.06});
  const fr=[];for(const t of[.02,.33,.36,.68,.71]){const p=FL(t),q=FL(t+.01),lean=-Math.atan2(q[0]-p[0],q[1]-p[1]);fr.push(put(put(tor(.245,.021,24,5),0,0,0,PI/2,0,0),...p,0,0,lean))}for(let i=0;i<14;i++){const t=.38+i*.021,p=FL(t);fr.push(ball(.013,.013,.013,5,3).translate(p[0]-.08,p[1],p[2]-.222))}
  m.piece('fluerings','Root',J(fr),{color:'#8c4f2e',mat:'Metal',shape:'Cylinder',shadow:false});
  // the wind pipe: brass trumpet that takes the bellows' nozzle, copper bend up into the side at the level of the coals. On -X
  const wp=[[-1.72,.62,-.2],[-1.6,.62,-.2],[-1.5,.66,-.2],[-1.47,.8,-.2],[-1.47,.98,-.2],[-1.44,1.1,-.2],[-1.34,1.14,-.2],[-1.22,1.14,-.2]];
  m.piece('windpipe','Root',tone(J(limb(wp,()=>.092,40,14,(t,q)=>1+.012*sin(t*90))),(x,y,z)=>lerp(.5,1.05,n3(x*6,y*6,z*6,3))),{color:COPPER,mat:'Metal',shape:'Cylinder',refl:.06});
  m.piece('brass','Root',tone(J(put(lat([[.09,0],[.105,.02],[.105,.06],[.095,.08],[.1,.12],[.13,.18],[.17,.22],[.175,.24],[.16,.24],[.11,.17],[.08,.1]],22,.006),-1.68,.62,-.2,0,0,PI/2),put(lat([[.09,0],[.16,.0],[.165,.03],[.11,.045],[.1,.07],[.09,.07]],20,.006),-1.32,1.14,-.2,0,0,PI/2),
    put(tor(.1,.016,18,6),-1.47,.88,-.2,PI/2,0,0),
    // the plate on the sill
    onHood(block(1.0,.2,.02,[4,2,1],.007),0,.27,.03),[-1,1].flatMap(s=>[-1,1].map(q=>onHood(rivet(s*.455,q*.06,-.012,.016,6),0,.27,.03)))),iron),{color:C.old,mat:'Metal',shape:'Cylinder',refl:.1});
  m.piece("words","Root",ok(onHood(text('MIND YOUR SLEEVES',.078,{w:.17}),0,.27,.0425)),{color:'#1c1410',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  m.piece('words2','Root',J(put(text('SULK',.05,{w:.18}),.21,DY-.215,-.262),put(text('ROAR',.05,{w:.18}),-.21,DY-.215,-.262)),{color:'#d8b98a',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});
  out.push(L.facing(diet(bake(m,{res:120,k:.55,reach:7}),{},{bricks0:{e:.0085,cw:.1},bricks1:{e:.0095,cw:.1},bricks2:{e:.012,cw:.1},bricks3:{e:.02},scars:false,spalls:false,rivets:{e:.0085,cw:.2},flue:{e:.018,cw:.12},hood:{e:.005,cw:.16},mortar:{e:.012,cw:.06},mortar_soot:{e:.012,cw:.06},bricks4:{e:.006,cw:.07},bricks5:{e:.007},bricks6:{e:.007},iron:{e:.012,cw:.03},plates:{e:.008,cw:.03},seams:{e:.013},fluerings:{e:.022},collar:{e:.016},drum:{e:.017}})))}
 {// ---- the door. Hinge pin at the origin, the plate runs to -X; closed it stands flat against the frame
  const m=k.model('forge_door',{height:1.1,...S}).bone('Root',null,[0,0,0]);const cx=-.72,HW=.6,yc=YC-SILL;
  const hw=y=>y<yc?HW:Math.sqrt(max(0,HW*HW-(y-yc)**2)),xs=[-1,-.93,-.8,-.65,-.5,-.38,-.19,0,.19,.38,.5,.65,.8,.93,1],ys=[.005,.05,.1,.15,.23,.31,.39,yc,.55,.64,.74,.83,.92,.99,1.04,yc+HW-.001];
  const warp=(x,y)=>-.02*sin(cl((x+HW)/(2*HW))*PI)-.03*ss(.8,1.07,y)*ss(-.1,.5,x)+.012*n3(x*6,y*6,1);
  const plate=z=>{const p=[];const at=(i,j)=>{const x=xs[i]*hw(ys[j]);return[cx+x,ys[j],z+warp(x,ys[j])]};for(let i=0;i<xs.length-1;i++)for(let j=0;j<ys.length-1;j++){if(abs(xs[i]+xs[i+1])<.6&&ys[j]>=.15&&ys[j+1]<=yc+1e-6)continue;const a=at(i,j),b=at(i+1,j),c=at(i+1,j+1),d=at(i,j+1);p.push(...a,...c,...b,...a,...d,...c)}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));return ok(L.deform(g,(x,y,z)=>[x,y,z]))};
  const G=[plate(-.025),flip(plate(.03))],RV=[];const shift=g=>g.translate(cx,0,0);
  G.push(shift(ribbon([...arch(HW-.035,.02,yc,24,5),...Array.from({length:7},(_,i)=>[lerp(-HW+.035,HW-.035,(i+1)/8),.03])],.075,.085,{closed:true,z:(t,p)=>warp(p[0],p[1])})));
  // window frame, crossed bars
  const wf=[[.23,.15],[.23,.3],[.23,yc],[.12,yc+.0],[0,yc],[-.12,yc],[-.23,yc],[-.23,.3],[-.23,.15],[0,.15]];G.push(shift(ribbon(wf,.055,.1,{closed:true,z:(t,p)=>warp(p[0],p[1])-.01})));
  G.push(put(block(.02,.32,.05,[1,3,1],.006),cx,.31,-.035),put(block(.44,.02,.05,[3,1,1],.006),cx,.31,-.035));
  // cast ornament over the window: a rising flame made of three curls
  for(const[s,x0]of[[1,.07],[-1,-.07]])G.push(put(limb([[0,0,0],[.1,.06,0],[.15,.17,0],[.09,.25,0],[.03,.2,0],[.07,.15,0]].map(([a,b,c])=>[s*a,b,c]),t=>lerp(.024,.012,t),22,6),cx+x0,.6,-.045));
  G.push(put(limb([[0,0,0],[.05,.1,0],[-.03,.2,0],[.02,.31,0]],t=>.028*(1-t)+.004,16,6),cx,.62,-.05));
  // strap hinges: long tongues ending in a split curl
  for(const y of[.2,.57]){G.push(put(block(.98,.085,.03,[8,1,1],.009,{fn:(x,q,z)=>[x,q*lerp(.55,1.05,ss(-.5,.5,x))+.004*sin(x*9),z]}),-.52,y,-.065+(y>.5?-.012:-.012)));
   for(const s of[-1,1])G.push(put(limb([[0,0,0],[-.07,s*.03,0],[-.12,s*.09,0],[-.07,s*.13,0],[-.03,s*.095,0]],t=>lerp(.022,.012,t),14,6),-1.0,y,-.072));
   G.push(rod([0,y-.045,0-.03],[0,y+.045,-.03],.037,10));G.push(put(block(.09,.085,.03,[1,1,1],.008),-.045,y,-.06));
   for(const x of[-.14,-.3,-.95])RV.push(rivet(x,y,-.092,.026))}
  for(let i=0;i<11;i++){const a=(i+.5)/11*PI,x=cos(a)*(HW-.035),y=yc+sin(a)*(HW-.035);RV.push(rivet(cx+x,y,-.043+warp(x,y),.019,6))}for(const s of[-1,1])for(const y of[.1,.36])if(s<0||y==.36)RV.push(rivet(cx+s*(HW-.035),y,-.043,.019,6));for(const x of[-.38,-.13,.13,.38])RV.push(rivet(cx+x,.03,-.045,.019,6));
  m.piece('plate','Root',tone(J(G,RV),(x,y,z)=>iron(x,y,z)*lerp(1,.55,ss(.55,1.05,y))),{color:'#514d4c',mat:'CorrodedMetal',shape:'Block'});
  m.piece('pins','Root',J([.2,.57].map(y=>[rod([0,y-.17,-.03],[0,y+.16,-.03],.017,8),ball(.03,.03,.03,8,6).translate(0,y+.17,-.03)])),{color:'#8a7a68',mat:'Metal',shape:'Cylinder',shadow:false});
  // inner side: the baffle, standing off on four studs, burnt pale
  m.piece('baffle','Root',tone(J(shift(ribbon([[.36,.09],[.36,.12]],.02,.02)),[[-.36,.1],[.36,.1],[-.33,.62],[.33,.62]].map(([x,y])=>rod([cx+x,y,.02],[cx+x,y,.1],.022,7)),[[-.36],[.36]].map(([x])=>put(block(.17,.72,.022,[2,6,1],.007,{fn:(a,b,c)=>[a,b,c+.008*sin(b*7+x)+.006*n2(a*20,b*12)]}),cx+x,.4,.095)),[[-.36,.1],[.36,.1],[-.36,.45],[.36,.45],[-.25,.72],[.25,.72]].map(([x,y])=>put(rivet(0,0,0,.03,6),cx+x,y,.104,0,PI,0)),put(block(.9,.24,.022,[8,2,1],.007,{fn:(a,b,c)=>[a*(1-.35*ss(-.1,.12,b)),b,c+.008*sin(a*7)+.006*n2(a*12,b*20)]}),cx,.72,.095)),(x,y,z)=>lerp(.45,1.05,n3(x*8,y*8,z*3,3))),{color:'#8a7466',mat:'CorrodedMetal',shape:'Block'});
  // mica: four sheets split by hand, none the same thickness. The fire is low behind them, so the light sits at the bottom and dies toward the middle; every edge is smoked brown
  // each sheet is a smoked base with two smaller pools of light laid on it, on both faces, edges wandering like a tide mark
  const mic=[[],[],[],[]];const M0=1;for(const a of[-1,1])for(const b of[0,1]){const sd=a+3+b*7,X0=cx+a*.112,Yc=.232+b*.158,tw=R.r(-.06,.06),tz=(x,y)=>-.012+tw*(x-X0)+.05*tw*(y-Yc);
   const sheet=ok(surf((u,v)=>{const x=X0+(u-.5)*.204,y=Yc+(v-.5)*.15;return[x,y,tz(x,y)+.004*n2(x*26+sd,y*26)]},9,7).toNonIndexed());
   // smoked brown at the lead, clear amber in the middle, brightest low down where the coals are. The fade is in the vertex shade; three nested sheets carry it if an engine ignores shade on glowing parts
   const lit=(x,y)=>{const e=min(ss(.106,.045,abs(x-X0)),ss(.079,.024,abs(y-Yc)));return cl(.16+.84*e*(1-.62*ss(.2,.47,y))*(.86+.28*(fbm(x*7+sd,y*26,3)-.5)),0,1)};
   // each sheet lies on the one below, on both faces, so that one may fade without leaving a hole
   [-1,.34,.56,.8].forEach((lv,k)=>{const q=k?L.bands(sheet,[lv],lit)[1]:sheet.clone();if(!q)return;tone(q,(x,y)=>lerp(.5,1.1,cl((lit(x,y)-max(0,lv))/.3,0,1)));if(!k)mic[0].push(twoSided(q));else mic[k].push(ok(L.merge([q.clone().translate(0,0,(M0?1:-1)*.0016*k),L.flip(q.clone()).translate(0,0,(M0?-1:1)*.0016*k)])))})}
  mic.forEach((g,i)=>m.piece(['mica_smoke','mica','micaglow','micahot'][i],'Root',ok(L.merge(g)),{color:['#7a3a14','#a4480f','#bd560f','#d8701c'][i],mat:i?'Neon':'SmoothPlastic',shape:'Block',trans:0,refl:i<1?.1:0,shadow:false,ao:false}));
  {const at=L.probe(ok(surf((u,v)=>[cx+(u-.5)*.43,lerp(.155,.468,v),-.026],2,2).toNonIndexed()),'z'),q=L.scars(at,'z',.002);for(let i=0;i<9;i++)q.crack(cx+R.r(-.19,.19),R.r(.18,.42),R.r(0,TAU),R.r(.05,.13),R.r(.0012,.0026),i+300,6);m.piece('micacracks','Root',q.geo(),{color:'#2a140a',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false})}
  // latch: a lift bar on a pivot, with a coiled-wire handle that stays cool
  m.piece('latch','Root',tone(J(put(block(.4,.05,.03,[4,1,1],.009,{fn:(x,y,z)=>[x,y-.02*ss(-.1,-.2,x),z]}),-1.24,.475,-.115),rivet(-1.1,.475,-.13,.034,9),rod([-1.1,.475,-.02],[-1.1,.475,-.12],.024,8),rod([-1.16,.475,-.12],[-1.16,.475,-.2],.016,7)),iron),{color:'#6d6660',mat:'Metal',shape:'Block'});
  m.piece('grip','Root',J(put(L.coil(.036,0,.3,11,.011,120,5),-1.16,.33,-.225),rod([-1.16,.3,-.225],[-1.16,.655,-.225],.014,7),ball(.026,.026,.026,8,6).translate(-1.16,.66,-.225),ball(.022,.022,.022,8,6).translate(-1.16,.3,-.225)),{color:C.old,mat:'Metal',shape:'Cylinder',refl:.12,shadow:false});
  out.push(diet(bake(m,{floor:false,res:110,k:.5,reach:6}),{},{mica:false,micaglow:false,micahot:false,mica_smoke:false,micacracks:false}))}
 {// ---- damper lever: turns about Z through the origin; points up at rest. Weighted end, brass knob
  const m=k.model('forge_damper',{height:.5,...S}).bone('Root',null,[0,0,0]);
  m.piece('lever','Root',tone(J(limb([[0,-.16,0],[0,-.06,0],[0,.08,0],[.012,.2,-.01],[.03,.33,-.04]],t=>lerp(.03,.017,t),18,8),put(lat([[0,-.02],[.05,-.018],[.055,0],[.05,.018],[0,.02]],14,.005),0,0,-.012,PI/2,0,0),ball(.05,.06,.035,10,7).translate(0,-.18,0),rivet(0,0,-.03,.024,8)),iron),{color:'#6b6560',mat:'Metal',shape:'Cylinder'});
  m.piece('knob','Root',J(put(lat([[0,0],[.022,.005],[.024,.03],[.045,.05],[.052,.085],[.035,.12],[0,.13]],16,.004),.028,.31,-.036,-.1,0,-.05)),{color:C.brass,mat:'Metal',shape:'Ball',refl:.18});out.push(diet(m))}
 {// ---- ash tray: slides along Z; heaped with grey ash and clinker, a few sparks left in it
  const m=k.model('forge_tray',{height:.4,...S}).bone('Root',null,[0,0,0]);
  m.piece('tray','Root',tone(J(put(block(1.0,.32,.035,[8,2,1],.01,{fn:(x,y,z)=>[x,y+.012*sin(x*5),z-.02*sin((x+.5)*PI)]}),0,.18,0),put(block(.98,.03,1.0,[4,1,4],.008),0,.03,.5),[-1,1].map(s=>put(block(.03,.22,1.0,[1,1,4],.008),s*.475,.13,.5)),[-.4,-.2,.2,.4].map(x=>rivet(x,.29,-.035,.018,6)),[-.4,.4].map(x=>rivet(x,.08,-.035,.018,6)),[-1,1].map(s=>put(tor(.03,.011,10,5),s*.11,.2,-.05))),iron),{color:'#4f4a48',mat:'CorrodedMetal',shape:'Block'});
  m.piece('pull','Root',J(limb([[-.11,.19,-.045],[-.12,.12,-.075],[-.07,.07,-.09],[.07,.07,-.09],[.12,.12,-.075],[.11,.19,-.045]],()=>.014,22,7),L.coil(.021,-.05,.05,6,.006,60,4).rotateZ(PI/2).translate(0,.07,-.09)),{color:C.old,mat:'Metal',shape:'Cylinder',refl:.1,shadow:false});
  const hp=(x,z)=>.12+.13*exp(-((x/.4)**2))+.08*fbm(x*6+3,z*7,3);
  m.piece('ash','Root',J(tone(ok(surf((u,v)=>{const x=(u-.5)*.92,z=.03+v*.9;return[x,hp(x,z),z]},26,18).toNonIndexed()),(x,y,z)=>lerp(.55,1.05,fbm(x*14,z*14,3))),[...Array(16)].map((_,i)=>{const x=R.r(-.4,.4),z=R.r(.06,.5);return tone(lump(R.r(.02,.05),i+70,1).translate(x,hp(x,z)+.01,z),()=>R.r(.35,.8))})),{color:'#a39b92',mat:'Sand',shape:'Block',ao:false});
  m.piece('sparks','Root',J([...Array(7)].map((_,i)=>{const x=R.r(-.35,.35),z=R.r(.05,.4);return lump(R.r(.008,.017),i+7,0).translate(x,hp(x,z)+.008,z)})),{color:'#ff5a1a',mat:'Neon',shape:'Ball',shadow:false,ao:false});out.push(diet(m,{e:.01},{ash:{e:.018,cw:.09}}))}
 {// ---- coals. Dead ones at the lip, then ones whose crust has split over a glowing middle, then the white-hot heart. Glow is in three pieces so that it can breathe out of step
  const m=k.model('forge_coals',{height:.6,...S}).bone('Root',null,[0,0,0]);const h=(x,z)=>.02+.2*ss(-.95,-.1,z)*(1-.45*(x/.55)**2)+.07*ss(-.1,.4,z);
  // one lump is one surface, its faces sorted by how hot they are: ash on what faces up, black flanks, fire in the splits; the deeper into the heap and the nearer the iron, the more of it burns
  const emb=[[],[],[],[]];const crust=[],glow=[[],[],[],[]],small=[];const heat=(x,z)=>exp(-(((x-.08)/.35)**2)-(((z+.34)/.36)**2));
  const cracks=(s,w)=>{const seeds=Array.from({length:7},(_,i)=>{const y=1-(i+.5)/7*2,q=Math.sqrt(1-y*y),a=i*2.39996+s;return[cos(a)*q+R.r(-.25,.25),y+R.r(-.2,.2),sin(a)*q+R.r(-.25,.25)]});return(x,y,z)=>{const l=hypot(x,y,z)||1;let a=9,b=9;for(const[p,q,t]of seeds){const d=hypot(x/l-p,y/l-q,z/l-t);if(d<a){b=a;a=d}else if(d<b)b=d}return 1-ss(w*.4,w,b-a)}};
  let i=0;for(let zi=0;zi<9;zi++)for(let xi=0;xi<7;xi++){i++;const z=-.9+zi*.155+R.r(-.04,.04),x=(xi-3)*.15+(zi%2?.07:0)+R.r(-.03,.03);if(abs(x)>.5)continue;const H=heat(x,z),r=R.r(.075,.112)*(1+.2*(1-H)),y=h(x,z)+r*.32,f=cracks(i,lerp(.2,.42,H)),spin=R.r(0,6),fine=H>.06;
   {const w=put(chunk(r*1.12,i+90,2),x,y,z,0,spin,0);emb[H>.6?3:H>.3?2:H>.07?1:0].push(tone(w,(a,b,c,nx,ny)=>lerp(.55,1,ss(-.4,.8,ny))))}const g=chunk(r*1.1,i,fine?2:1,{r:(a,b,c)=>1-.2*f(a,b,c)});
   // plates of ash with fire in the splits: only the splits of the hottest lumps get to yellow, and what faces up is always greyer than the flanks
   const hot=(a,b,c)=>{const l=hypot(a,b,c)||1;return .6*H-.5*b/l+.42*(n3(a*13+i,b*13,c*13)-.5)+.3*H*max(0,f(a,b,c)-.45)+.06*(n3(a*60+i,b*60,c*60)-.5)};
   const parts=fine?L.bands(g,[.22,.38,.55,.7],hot):[g];parts.forEach((q,b)=>{if(b&&q)tone(q,(x1,y1,z1)=>lerp(.55,1.15,cl((hot(x1,y1,z1)-[.22,.38,.55,.7][b-1])/.2,0,1)))});
   parts.forEach((q,b)=>{if(!q)return;q=put(q,x,y,z,0,spin,0);if(b)glow[b-1].push(q);else crust.push(tone(q,(a,b2,c,nx,ny)=>lerp(.03,1,ss(.45,.95,ny)*ss(.28,.75,n2(a*34+i,c*34))*lerp(.8,.6,H))*lerp(.8,1.2,n2(a*60,b2*60+c*30))))})}
  for(let j=0;j<26;j++){const x=R.r(-.5,.5),z=R.r(-1.0,-.78);small.push(tone(chunk(R.r(.012,.035),j+200,0).translate(x,h(x,z)+.0,z),()=>R.r(.1,.9)))}
  const bed=ok(surf((u,v)=>{const x=(u-.5)*1.02,z=lerp(-.8,.42,v);return[x,h(x,z)-.01+.015*sin(x*40)*sin(z*37),z]},18,14).toNonIndexed()),bs=L.bands(bed,[.34],(x,y,z)=>heat(x,z)+.5*(n3(x*9,2,z*9)-.5));
  m.piece('bed','Root',bs[0],{color:'#a8300a',mat:'Neon',shape:'Block',shadow:false,ao:false});m.piece('bed_hot','Root',bs[1],{color:'#f0741c',mat:'Neon',shape:'Block',shadow:false,ao:false});
  m.piece('floor','Root',ok(L.fix(block(1.04,.03,.4,[4,1,2],.008))).translate(0,0,-.84),{color:'#3a322d',mat:'Sand',shape:'Block',shadow:false});
  m.piece('crust','Root',ok(L.merge(crust)),{color:'#a0958b',mat:'Slate',shape:'Ball',ao:false,shadow:false});m.piece('dead','Root',J(small),{color:'#8f857c',mat:'Slate',shape:'Ball',ao:false,shadow:false});
  glow.forEach((g,j)=>m.piece('glow'+j,'Root',ok(L.merge(g)),{color:['#8f4a34','#e0602c','#f07a24','#ffbf5a'][j],mat:j>1?'Neon':'Slate',shape:'Ball',shadow:false,ao:false}));
  // what lies under the bed of fire is never seen
  for(const p of m.pieces)if(/crust|glow/.test(p.id)){const f=L.bands(p.geo.index?p.geo.toNonIndexed():p.geo.clone(),[-.02],(x,y,z)=>{const X=x+p.pos[0],Y=y+p.pos[1],Z=z+p.pos[2];return Y-h(X,Z)});if(f[1]){p.geo=f[1];p.tris=f[1].attributes.position.count/3}}
  out.push(L.facing(diet(m,{e:.008,cw:.06},{glow0:{e:.012,cw:.1},crust:{e:.0135,cw:.09}}),[0,.93,0,0]));
  // the same heap for when surfaces carry their own fire (tools/forge_pbr.py, set "ember"): whole lumps sorted by heat, the glow shows through the splits in the surface
  const m2=k.model('forge_embers',{height:.6,...S}).bone('Root',null,[0,0,0]);emb.forEach((g,j)=>m2.piece('e'+j,'Root',ok(L.merge(g)),{color:['#5a5552','#9a3a1a','#e85a18','#ffa040'][j],mat:'Slate',shape:'Ball',shadow:false,ao:false}));out.push(diet(m2,{e:.008}))}
 return out};
