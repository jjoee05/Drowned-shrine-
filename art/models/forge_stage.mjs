// What the binding furnace stands on and against, and the plain furnace for the shop floor. Owner: forge.
// Models: forge_hearth (flagstones, top at y=0), forge_wall (rubble wall behind it, face at z=0), forge_plain (the cheap twin, in studs, feet at y=0, door to -Z).
import * as L from './forge_lib.mjs';
const {C,T,V,J,ok,sh,lat,limb,surf,tor,rod,ball,put,bake,diet,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,text,TAU,n2,fbm,tone,n3,block,brick,ribbon,arcP,arch,rivet,lump,chunk,IRON,COPPER}=L;
const S={pack:'forge'};
export default k=>{const out=[];const R=rng(977);
 {// ---- hearth: worn flags, scorched in front of the mouth, ash trodden into the joints
  const m=k.model('forge_hearth',{height:.3,...S}).bone('Root',null,[0,0,0]);const burn=(x,z)=>exp(-((x/1.5)**2)-(((z+1.9)/1.0)**2))*(.5+.7*fbm(x*2.6,z*2.6,3));
  const cuts=[[-7.8,-5.4,-3.7,-1.75,.35,2.0,3.9,6.1,7.8],[-7.8,-6.1,-4.2,-2.5,-.75,1.05,2.75,4.5,6.4,7.8],[-7.8,-5.2,-2.9,-.5,1.9,4.0,6.3,7.8]],zs=[-3.7,-2.35,-.95,2.3],fl=[[],[]];let i=0;
  for(let r=0;r<3;r++)for(let c=0;c<cuts[r].length-1;c++){i++;const x0=cuts[r][c],x1=cuts[r][c+1],z0=zs[r],z1=zs[r+1],w=x1-x0-.05,d=z1-z0-.05,cx=(x0+x1)/2,cz=(z0+z1)/2,sd=i,v=R.r(.62,1),tx=R.r(-.012,.012),tz=R.r(-.012,.012);
   const crack=(x,z)=>i==5||i==11?abs((x-cx)-.35*(z-cz)-.12*(n2(z*5+i,1)-.5)*2-.1):9;
   const top=(x,z)=>-.022*ss(.35,.75,fbm(x*1.3+sd*5,z*1.3,2))-.026*ss(.55,.62,fbm(x*3.1+sd,z*3.1,3))-.012*fbm(x*9,z*9+sd,2)-.03*exp(-((crack(x,z)/.03)**2));
   const g=surf((u,q)=>{const U=[0,.004,.02,...Array.from({length:19},(_,j)=>.02+.96*(j+1)/16).slice(0,15),.98,.996,1],Q=[0,.006,.03,...Array.from({length:13},(_,j)=>.03+.94*(j+1)/12).slice(0,11),.97,.994,1],a=Math.round(u*(U.length-1)),b=Math.round(q*(Q.length-1)),e=min(a,U.length-1-a,b,Q.length-1-b),x=cx+(U[a]-.5)*w+.03*sin((Q[b])*5+sd),z=cz+(Q[b]-.5)*d+.025*sin(U[a]*6+sd*2);return[x,(e==0?-.2:e==1?-.035:e==2?-.006:0)+(e?top(x,z):0)+(x-cx)*tx+(z-cz)*tz,z]},20,16);
   fl[i%2].push(tone(L.fix(ok(g.toNonIndexed())),(x,y,z)=>v*lerp(.55,1.05,fbm(x*3+sd,z*3,4))*lerp(1,.07,burn(x,z))*lerp(.35,1,ss(-.06,-.02,y))*lerp(.3,1,ss(0,.03,crack(x,z)))))}
  {const at=L.probe(ok(L.merge(...fl)),'y'),dk=L.scars(at,'y',.004),lt=L.scars(at,'y',.003);for(let j=0;j<18;j++)dk.crack(R.r(-5.5,5.5),R.r(-3.6,-.9),R.r(0,TAU),R.r(.35,1.3),R.r(.004,.009),j+50,11);
   for(let j=0;j<90;j++)dk.chip(R.r(-5.5,5.5),R.r(-3.6,-.9),R.r(.006,.02),j);for(let j=0;j<70;j++)lt.chip(R.r(-5.5,5.5),R.r(-3.6,-.9),R.r(.01,.03),j+9);
   m.piece('scars','Root',dk.geo(),{color:'#1c1614',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false});m.piece('spalls','Root',lt.geo(),{color:'#5f564e',mat:'Slate',shape:'Block',shadow:false,ao:false})}
  fl.forEach((f,j)=>m.piece('flags'+j,'Root',ok(L.merge(f)),{color:['#83776a','#6f675f'][j],mat:'Slate',shape:'Block',ao:false,shadow:false}));
  m.piece('joints','Root',put(block(15.6,.1,6,[1,1,1],.01),0,-.17,-.7),{color:'#241f1c',mat:'Slate',shape:'Block',shadow:false});
  // swept-up nothing: clinker, brick crumbs, flakes of scale, a bent nail
  const bits=[];for(let j=0;j<44;j++){const a=R.r(0,TAU),q=R.r(.2,1)**1.5*2.2,x=cos(a)*q*1.1+.2,z=-1.75+sin(a)*q*.55;if(z>-1.15&&abs(x)<1.6)continue;const r=R.r(.012,.05)*(q<1?1.2:.8);bits.push(tone(put(chunk(r,j+400,r>.04?1:0,{flat:.65}),x,r*.35-.02,z,0,R.r(0,6),0),()=>R.r(.25,.9)))}
  m.piece('bits','Root',J(bits),{color:'#4a423c',mat:'Slate',shape:'Ball',shadow:false,ao:false});
  m.piece('beam','Root',tone(block(15.6,.34,.3,[50,5,2],.035,{fn:(x,y,z)=>[x,y+.02*sin(x*1.3)+.018*fbm(x*1.2,z*8,2),z+.02*sin(x*2.1)-.012*L.figure(.3+y,x*.6,z,{f:14})]}),(x,y,z)=>lerp(1,.45,L.figure(z*1.2+.4,x*.7,y,{f:15,wob:1.6}))*lerp(.7,1.05,fbm(x*3,y*9+z*9,3))).translate(0,-.17,-3.88),{color:'#5b3d29',mat:'Wood',shape:'Block',ao:false});
  out.push(L.facing(diet(m,{e:.034,cw:.06},{beam:{e:.015,cw:.06},scars:false,spalls:false,bits:{e:.015}})))}
 {// ---- wall: coursed rubble, darker as it climbs to where the smoke goes
  const m=k.model('forge_wall',{height:7,...S}).bone('Root',null,[0,0,0]);const st=[[],[]];let y=0,i=0;while(y<6.4){const h=R.r(.42,.8);let x=-9+R.r(-.6,0);while(x<9){i++;const w=R.r(.55,1.6);st[i%2].push(tone(put(block(w-.05,h-.05,.3,[2,1,0],.09,{skip:['+z','-y'],fn:(a,b,c)=>[a+.16*(n2(b*3+i,a)-.5),b+.16*(n2(a*2+i,b*2)-.5),c+.3*(n3(a*2.2+i,b*2.2,i)-.5)]}),x+w/2,y+h/2,.1+R.r(-.03,.05),0,0,R.r(-.05,.05)),((v,q)=>(a,b,c)=>v*lerp(.5,1.05,n3(a*2.4+q,b*2.4,c*3,3))*lerp(1,.4,ss(2,6,b))*lerp(1,.45,exp(-((a/1.6)**2))*ss(1.5,3,b)))(R.r(.6,1),i)));x+=w}y+=h}
  st.forEach((g,j)=>m.piece('stones'+j,'Root',ok(L.merge(g)),{color:['#7d7264','#695f58'][j],mat:'Slate',shape:'Block',ao:false,shadow:false}));
  m.piece('fill','Root',put(block(18.8,7.4,.1,[1,1,1],.01),0,3.6,.22),{color:'#2b2623',mat:'Slate',shape:'Block',shadow:false});out.push(diet(m,{e:.08,cw:.05}))}
 {// ---- the plain furnace. Same bones, about a fiftieth of the work: brick box, arched door shut on a warm window, bell hood, leaning flue, on an iron stand. Hood, colours and the leaning flue tie it to the close-up
  const m=k.model('forge_plain',{height:8.4,...S}).bone('Root',null,[0,0,0]);const Y=1.5,W=1.35,D=1.05,H=1.95,br=[];let i=0;
  for(let c=0;c<6;c++){const y=Y+.12+(c+.5)*.3;for(const[len,rot]of[[W,0],[D,PI/2],[D,-PI/2]]){let x=-len+(c%2?.0:-.3);while(x<len){const a=max(x,-len),b=min(x+.62,len);x+=.62;if(b-a<.12)continue;i++;br.push(tone(put(put(block(b-a-.04,.26,.1,[1,1,0],.03,{skip:['+z',...(i%3?['-y']:['-y'])]}),(a+b)/2,y,-(rot?W:D)+.05-R.r(0,.03)),0,0,0,0,rot,0),(v=>(a,b,c)=>v*(rot?1:lerp(1,.3,exp(-((a/.6)**2))*ss(2.6,3.1,b))))(R.r(.6,1.05))))}}}
  m.piece('bricks','Root',J(br),{color:'#a87a55',mat:'Concrete',shape:'Block'});m.piece('mortar','Root',put(L.bx(2*W-.08,1.86,2*D-.08),0,Y+1.02,0),{color:'#6b5c4d',mat:'Concrete',shape:'Block'});
  const I=[],yc=Y+1.0,plate=(w,h,d,x,y,z)=>I.push(put(L.cb(w,h,d,.02),x,y,z));plate(2.95,.12,2.35,0,Y+.05,0);plate(2.95,.1,2.35,0,Y+H,0);
  for(const x of[-1,1]){plate(.2,1.8,.05,x*(W-.06),Y+1,-D-.02);for(const y of[.4,1,1.6])I.push(rivet(x*(W-.06),Y+y,-D-.045,.035,5));for(const z of[-1,1])I.push(limb([[x*1.2,Y,z*.95],[x*1.28,.9,z*1.03],[x*1.2,.35,z*.95],[x*1.38,.05,z*1.13]],t=>lerp(.09,.06,t),6,6));I.push(limb([[x*1.28,Y+H,-D],[x*1.6,Y+H+.4,-D-.1],[x*1.58,Y+H+.72,-D-.12],[x*1.36,Y+H+.62,-D-.1],[x*1.45,Y+H+.48,-D-.1]],t=>lerp(.055,.03,t),12,5))}
  I.push(limb([[1.24,.55,-1],[0,.62,-1],[-1.24,.55,-1]],()=>.04,4,5));
  I.push(put(ribbon(arch(.56,Y+.62,yc,10,2),.1,.08),0,0,-D-.05));plate(1.3,.06,.3,0,Y+.58,-D-.12);plate(.95,.26,.06,0,Y+.33,-D-.02);
  const dr=arch(.5,Y+.64,yc,10,2);const ds=new T.ShapeGeometry(new T.Shape(dr.map(p=>new T.Vector2(...p))));ds.rotateY(0);I.push(put(L.extrude(dr.slice().reverse(),.06,.01),0,0,-D-.07));for(const y of[.76,1.16])plate(.8,.08,.04,.08,Y+y,-D-.12),I.push(rod([.56,Y+y-.09,-D-.12],[.56,Y+y+.09,-D-.12],.045,6));
  I.push(J(surf((u,v)=>{const a=u*TAU,q=1-v,w=lerp(.26,1.24,q**1.9*.86+q*.14),d=lerp(.26,.96,q**1.9*.86+q*.14),p=lerp(2,7,q**2),c=cos(a),s=sin(a),r=(abs(c)**p+abs(s)**p)**(-1/p);return[c*r*w,Y+H+.04+v*1.1,s*r*d]},24,7,true)));
  m.piece('iron','Root',tone(J(I),(x,y,z)=>lerp(.7,1.05,n3(x*3,y*3,z*3))),{color:'#4d4947',mat:'CorrodedMetal',shape:'Block'});
  const fy=Y+H+1.1;m.piece('flue','Root',J(limb([[0,fy,0],[.02,fy+.8,0],[.25,fy+1.7,.02],[.4,fy+2.6,.04],[.42,8.4,.04]],()=>.24,9,12),[.05,1.1,2.2].map(d=>put(tor(.26,.035,12,5),.4*ss(.5,2.4,d),fy+d,.02,PI/2,0,0))),{color:COPPER,mat:'Metal',shape:'Cylinder',refl:.05});
  m.piece('window','Root',J([-1,1].map(s=>put(L.bx(.17,.2,.02),s*.1,Y+.96,-D-.112)),put(L.bx(.8,.04,.02),0,Y+.5,-D-.02)),{color:'#ff8a30',mat:'Neon',shape:'Block',shadow:false,ao:false});
  m.piece('brass','Root',J(put(ball(.05,.05,.05,8,5),-.4,Y+.95,-D-.17),limb([[-.1,Y+.36,-D-.05],[-.09,Y+.27,-D-.12],[.09,Y+.27,-D-.12],[.1,Y+.36,-D-.05]],()=>.022,8,5),rod([0,fy+.35,-.25],[.14,fy+.62,-.32],.022,5),ball(.05,.05,.05,6,4).translate(.15,fy+.64,-.32)),{color:C.old,mat:'Metal',shape:'Ball',refl:.1,shadow:false});
  // bellows hung on the side by a strap, folded shut
  m.piece('bellows','Root',tone(put(J([-.09,.09].map(x=>put(L.extrude(Array.from({length:14},(_,j)=>{const a=j/14*TAU;return[sin(a)*.36*(1+.25*cos(a)*-1),cos(a)*.55]}),.05,.012),0,0,x)),rod([0,.5,0],[0,.95,0],.035,6)),W+.2,Y+.95,.2,0,PI/2,.12),()=>1),{color:'#80583a',mat:'Wood',shape:'Block'});
  m.piece('hide','Root',put(L.extrude(Array.from({length:14},(_,j)=>{const a=j/14*TAU;return[sin(a)*.32*(1-.25*cos(a)),cos(a)*.5]}),.14,.01),W+.2,Y+.95,.2,0,PI/2,.12),{color:'#5b3826',mat:'Leather',shape:'Block',shadow:false});
  out.push(diet(bake(m,{res:60,k:.5}),{e:.02,cw:.06}))}
 return out};
