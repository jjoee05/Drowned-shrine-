// Shop furniture. Origin = floor centre, front looks to -Z, studs.
import {PAL,bx,rb,L,cy,dim,turned,flower,motif,spiral,beam,rod,real as one,wood,metal} from './_shop_lib.mjs';
export default k=>{const {T,put,merge,shade,deform,ball,lathe,tube,limb,extrude,surf,PI,sin,cos,lerp,V}=k;const M=[];
 const R=k.rng(12);
 const cushion=(w,h,d,x,y,z)=>put(deform(new T.SphereGeometry(1,18,12),(X,Y,Z)=>{const f=v=>Math.sign(v)*Math.abs(v)**.45;return[f(X)*w/2,Y*h/2*(1-.25*Math.exp(-(X*X+Z*Z)*2.5)),f(Z)*d/2]}),x,y,z);
 const torus=(r,t,x,y,z,a=0,b=0,c=0,s=16)=>put(new T.TorusGeometry(r,t,6,s),x,y,z,a,b,c);
 // three-legged stool: wonky, one leg patched
 {const seat=put(deform(k.cyl(1.02,.94,.34,20),(x,y,z)=>[x*1.04,y+(y>0?-.08*Math.exp(-(x*x+z*z)*2):0),z*.97]),0,2.05,0,.02,0,-.02);const legs=[0,1,2].map(i=>{const a=i*PI*2/3+.5;return beam([cos(a)*.55,1.95,sin(a)*.55],[cos(a)*1.02,0,sin(a)*1.02],.24,.24)});
  legs.push(rod([cos(.5)*.8,.95,sin(.5)*.8],[cos(.5+PI*2/3)*.8,.95,sin(.5+PI*2/3)*.8],.08),rod([cos(.5)*.8,.75,sin(.5)*.8],[cos(.5+PI*4/3)*.8,.75,sin(.5+PI*4/3)*.8],.08));
  M.push(one(k,'stool',2.25,[['seat',seat,wood(PAL.oak,{shape:'Cylinder'})],['legs',legs,wood(PAL.walnut)],['patch',[torus(.2,.06,cos(.5)*.83,.7,sin(.5)*.83,PI/2-.35,0,0,10),torus(.2,.06,cos(.5)*.85,.58,sin(.5)*.85,PI/2-.35,0,0,10)],{color:'#b9a072',mat:'Fabric',shape:'Block',shadow:false}]]))}
 // spindle-back chair
 {const w=[rb(1.9,.2,1.8,0,1.75,0,0,0,0,.08)];for(const s of[-1,1]){w.push(put(turned(1.7,.13,8),s*.78,0,-.72),beam([s*.8,0,.95],[s*.74,1.7,.72],.2,.2),beam([s*.74,1.7,.75],[s*.8,4.4,1.15],.19,.19));w.push(rod([s*.78,.7,-.7],[s*.78,.7,.85],.07))}
  for(let i=-2;i<=2;i++)w.push(rod([i*.27,1.8,.76],[i*.28,4,1.08],.06));w.push(put(extrude([[-1,0],[1,0],[1.05,.32],[.5,.52],[0,.6],[-.5,.52],[-1.05,.32]],.16),0,4,1.1,.12));
  M.push(one(k,'chair',4.6,[['wood',w,wood(PAL.walnut)],['pad',cushion(1.6,.34,1.5,0,1.95,-.02),{color:PAL.velvet,slot:'pad',mat:'Fabric',shape:'Block'}]]))}
 // deep wing armchair
 {const arch=(x,y,z)=>{const t=(y+1.9)/3.8;return[x*(1-.08*t)+0,y+(1-(x/1.7)**2)*.35*t,z+.35*t*t+(.22*(x/1.6)**2)*-1]};
  const back=put(deform(new T.BoxGeometry(3.1,3.9,.8,10,8,2),arch),0,3.4,1.25,.12),seat=cushion(2.7,.85,2.6,0,1.75,-.1),base=rb(3.1,.8,2.9,0,1.05,.1,0,0,0,.14);
  const arms=[-1,1].flatMap(s=>[put(k.cyl(.36,.4,2.7,12),s*1.5,2.6,-.1,PI/2),rb(.62,1.5,2.6,s*1.5,1.85,-.05,0,0,0,.12),put(deform(new T.BoxGeometry(.5,2.4,1.3,3,6,4),(x,y,z)=>[x,y,z+(y>0?.12*y:0)]),s*1.48,3.9,.65)]);
  const buttons=[];for(let j=0;j<3;j++)for(let i=0;i<(j%2?3:4);i++)buttons.push(put(ball(.07,.07,.05,6,5),(i-(j%2?1:1.5))*.7,3.3+j*.62,.72+j*.12));
  const legs=[-1,1].flatMap(s=>[-1,1].map(q=>L([[.1,0],[.18,.1],[.12,.35],[.2,.68]],8,s*1.3,0,q*1.15+.1)));const scr=[-1,1].map(s=>spiral(s*1.5,2.6,-1.49,.27,1.4,s,1,.035));
  M.push(one(k,'armchair',5.3,[['back',[back,...arms],{color:'#8a3a34',slot:'cloth',mat:'Fabric',shape:'Block'}],['seat',[seat,base],{color:'#96443c',slot:'cloth',mat:'Fabric',shape:'Block'}],['wood',[...legs,...scr],wood(PAL.dark)],['studs',buttons,metal(PAL.oldbrass,{shadow:false})]]))}
 // round pedestal table
 {const top=[put(k.cyl(2.05,2.05,.16,28),0,2.92,0),put(k.cyl(1.9,1.75,.2,28),0,2.74,0)],ped=[L([[.75,.45],[.55,.6],[.28,.9],[.42,1.25],[.5,1.6],[.24,2],[.3,2.3],[.7,2.65]],14)];for(let i=0;i<4;i++){const a=i*PI/2+.4;ped.push(limb([[cos(a)*.2,.75,sin(a)*.2],[cos(a)*.8,.6,sin(a)*.8],[cos(a)*1.25,.2,sin(a)*1.25],[cos(a)*1.45,.12,sin(a)*1.45]],t=>.2-.08*t+(t>.9?.05:0),8,6))}
  M.push(one(k,'table_round',3,[['top',top,wood(PAL.oak,{shape:'Cylinder'})],['pedestal',ped,wood(PAL.walnut,{shape:'Cylinder'})]]))}
 // LATHE: treadle wand lathe with a big flywheel, a blank between centres, drive belt and tool rest. 6.4 wide
 {const w=[rb(6.4,.38,2.2,0,3.2,.1),rb(6.2,.3,.36,0,1,.75)];for(const x of[-2.7,2.7])for(const z of[-.75,.95])w.push(beam([x,3.05,z],[x*1.06,0,z*1.12],.42,.42));w.push(rb(5.4,.2,.9,.2,.55,-.6,.12));w.push(rb(1.1,1.35,1.2,-2.2,4.05,.1,0,0,0,.12),rb(.75,1.15,.9,2.35,3.95,.1,0,0,0,.1));w.push(beam([-2.2,.6,.8],[-2.2,4.6,1.15],.3,.3));
  const wheel=[torus(1.35,.13,-2.2,1.85,1.2,0,0,0,28),cy(.24,.24,.4,10,-2.2,1.85,1.2,PI/2)];for(let i=0;i<6;i++){const a=i*PI/3;wheel.push(rod([-2.2,1.85,1.2],[-2.2+cos(a)*1.3,1.85+sin(a)*1.3,1.2],.06))}
  const brass=[cy(.36,.3,.5,14,-1.4,4.25,.1,0,0,PI/2),cy(.14,.06,.45,10,-1,4.25,.1,0,0,PI/2),cy(.2,.05,.5,10,1.75,4.25,.1,0,0,-PI/2),cy(.42,.42,.18,16,-3,4.25,.1,0,0,PI/2),torus(.36,.05,2.95,4.1,.1,0,PI/2,0),rod([.2,3.35,-.55],[.2,4,-.55],.08),rb(3.1,.12,.2,.2,4.05,-.5)];
  const blank=put(lathe([[0,0],[.13,.02],[.19,.3],[.13,.5],[.2,.75],[.2,1.3],[.17,1.6],[.19,2],[.14,2.4],[.08,2.6],[0,2.62]],10),-.85,4.25,.1,0,0,-PI/2);
  const belt=[tube([[-3,4.62,.1],[-2.75,3.2,.75],[-2.2,.5,1.2],[-1.3,1.6,1.2],[-2.6,3.3,.75],[-3,3.9,.1],[-3,4.62,.1]],.05,24,5)];
  const curls=[];for(let i=0;i<14;i++)curls.push(put(new T.TorusGeometry(R.r(.09,.16),.03,4,8,PI*1.5),R.r(-2,2.6),3.43,R.r(-.9,.3),PI/2+R.r(-.4,.4),R()*3,0));
  M.push(one(k,'lathe',5.3,[['frame',w,wood(PAL.walnut)],['wheel',wheel,metal('#4c433c',{shape:'Cylinder'})],['brass',brass,metal(PAL.oldbrass)],['blank',blank,wood(PAL.honey)],['belt',belt,{color:'#3b2418',mat:'Leather',shape:'Block',shadow:false}],['curls',curls,wood('#e8cf9c',{shadow:false})]]))}
 // workbench: scarred top, vice, drawers, shelf of offcuts. 8 wide
 {const w=[],top=[rb(8,.36,2.9,0,3.2,0,0,0,0,.07)],h=[];for(let i=0;i<3;i++)top.push(rb(7.9,.06,.86,0,3.39,-.95+i*.95,0,0,R.r(-.003,.003)));for(const x of[-3.6,3.6])for(const z of[-1.1,1.1])w.push(beam([x,3,z],[x,0,z],.46,.46));w.push(rb(7.4,.22,2.3,0,.75,0),rb(7.3,.5,.2,0,2.75,1.15),rb(7.3,.2,.2,0,2.95,-1.2));
  for(let i=0;i<3;i++){w.push(rb(1.55,.75,1.8,.7+i*1.1-.05+(i?0:-.3)*0+0,2.55,-.3+R.r(-.05,.1)));h.push(put(ball(.1,.1,.09,8,6),.7+i*1.1,2.55,-1.3))}
  w.push(rb(1.2,.7,.55,-3,3,-1.75,0,0,0,.08),rb(1.2,.7,.3,-3,3,-1.35));h.push(rod([-3,2.95,-2.05],[-3,2.95,-1.2],.1),rod([-3.45,2.95,-2.15],[-2.55,2.95,-2.15],.05));
  const off=[];for(let i=0;i<9;i++)off.push(bx(R.r(1.2,2.8),R.r(.16,.34),R.r(.2,.36),R.r(-2.2,2.4),.98+R.r(0,.45),R.r(-.7,.7),0,R.r(-.2,.2),R.r(-.03,.03)));
  M.push(one(k,'workbench',3.45,[['frame',w,wood(PAL.walnut)],['top',top,wood(PAL.oak)],['iron',h,metal(PAL.oldbrass,{shadow:false})],['offcuts',off,wood(PAL.honey)]]))}
 // glass display case: bow-fronted, velvet inside, brass edge, on turned legs. 5 wide, 3.6 to the glass floor
 {const W=5,w=[rb(W,.5,2.3,0,2.35,0),rb(W+.2,.16,2.5,0,2.65,0),rb(W-.3,.14,1.9,0,.7,0)],b=[];for(const x of[-2.2,2.2])for(const z of[-.85,.85])w.push(put(turned(2.15,.2,10),x,0,z));w.push(rb(W,1.75,.16,0,3.55,1.1),rb(W+.1,.14,.5,0,4.45,.95));
  w.push(motif(0,2.35,-1.17,.9,.4));
  const c=(x)=>[[x,2.75,-1.1],[x,3.7,-1.05],[x,4.2,-.75],[x,4.42,-.2],[x,4.45,.8]];for(const x of[-2.45,2.45])b.push(tube(c(x),.06,12,5));for(const[y,z]of[[2.78,-1.12],[4.42,-.2]])b.push(rod([-2.45,y,z],[2.45,y,z],.055));
  const glass=surf((u,v)=>{const p=new T.CatmullRomCurve3(c(0).map(q=>V(...q))).getPoint(v);return[lerp(-2.42,2.42,u),p.y,p.z]},2,10);const vel=[rb(4.7,.12,2,0,2.78,0),rb(4.7,.3,.5,0,2.95,.7),rb(4.7,.6,.4,0,3.1,.9)];
  M.push(one(k,'display_case',4.5,[['wood',w,wood(PAL.walnut,{skin:['room_walnut',3.4,null,'#dccabe']})],['brass',b,metal(PAL.brass,{shadow:false})],['velvet',vel,{color:PAL.velvet,slot:'velvet',mat:'Fabric',shape:'Block'}],['glass',glass,{color:'#cfe0e6',mat:'Glass',trans:.82,shape:'Block',shadow:false,refl:.1}]]))}
 // tiered window stand with velvet steps, 5 wide
 {const v=[],w=[];for(let i=0;i<3;i++){v.push(rb(4.9-.5*i,.12,.8,0,1.5+i*.72,-.6+i*.62));w.push(rb(4.8-.5*i,1.4+i*.72,.7,0,(1.4+i*.72)/2,-.55+i*.62))}w.push(motif(0,.75,-.93,3.4,1.1));
  M.push(one(k,'display_window_stand',3.1,[['steps',w,wood(PAL.walnut)],['velvet',v,{color:PAL.velvet,slot:'velvet',mat:'Fabric',shape:'Block'}]]))}
 // cash desk: little booth with grille and sloping top, 4.4 wide
 {const w=[rb(4.2,3.1,2.4,0,1.55,.1),rb(4.5,.2,2.8,0,3.2,.05),rb(4.4,.35,2.6,0,.17,.1)],b=[];for(const s of[-1,1]){w.push(put(turned(3.6,.2,10),s*2,3.3,-1));w.push(rb(.2,3.6,.2,s*2,5.1,1))}w.push(put(extrude([[-2.35,0],[2.35,0],[2.2,.5],[1.1,.65],[0,1.1],[-1.1,.65],[-2.2,.5]],.3),0,6.8,-1),rb(4.5,.2,2.5,0,6.85,.05),rb(3.4,.12,1.4,0,3.55,.3,-.22));for(const x of[-1,1])w.push(rb(1.7,2.1,.1,x,1.6,-1.13));
  for(let i=-6;i<=6;i++)if(Math.abs(i)>1)b.push(rod([i*.28,3.3,-1],[i*.28,6.7,-1],.035,5));else b.push(rod([i*.28,4.6,-1],[i*.28,6.7,-1],.035,5));b.push(rod([-1.9,4.6,-1],[1.9,4.6,-1],.06),torus(.45,.05,0,4.6,-1.02),put(ball(.12),0,7.5,-1.15));const f=[motif(-1,1.6,-1.2,1.3,1.7),motif(1,1.6,-1.2,1.3,1.7)];
  M.push(one(k,'cash_desk',7.9,[['wood',w,wood(PAL.walnut,{skin:['room_walnut',3.4,'y','#d8c4b8']})],['carving',f,wood(PAL.carve,{skin:['room_walnut',2.2,null,'#ffe2cc']})],['brass',b,metal(PAL.brass,{shadow:false})]]))}
 // round vault door in a square iron frame, 8 x 8.4
 {const fr=[rb(8,1,.9,0,.5,0),rb(8,1.1,.9,0,7.85,0),rb(.9,8,.9,-3.6,4,0),rb(.9,8,.9,3.6,4,0)];
  const door=[put(L([[0,-.3],[3.05,-.3],[3.25,-.15],[3.25,.25],[2.8,.4],[2.7,.32],[1.2,.32],[1.05,.5],[0,.55]],36),0,4.2,-.35,-PI/2,0,0)];fr.push(put(new T.TorusGeometry(3.35,.24,8,36),0,4.2,-.35));
  const br=[put(new T.TorusGeometry(1,.09,8,24),0,4.2,-1.25),cy(.3,.3,.7,14,0,4.2,-1.1,PI/2)];for(let i=0;i<5;i++){const a=i*PI*2/5+.3;br.push(rod([0,4.2,-1.25],[cos(a)*1.18,4.2+sin(a)*1.18,-1.25],.06),put(ball(.13),cos(a)*1.22,4.2+sin(a)*1.22,-1.25))}
  for(let i=0;i<8;i++){const a=i*PI/4+.39;br.push(cy(.17,.17,.5,10,cos(a)*2.95,4.2+sin(a)*2.95,-.75,PI/2))}for(let i=0;i<8;i++){const a=i*PI/4;br.push(beam([cos(a)*1.4,4.2+sin(a)*1.4,-.72],[cos(a)*2.65,4.2+sin(a)*2.65,-.72],.22,.14))}
  for(const y of[2,6.4])br.push(rb(1.4,.7,.6,3.3,y,-.55),cy(.25,.25,1.1,10,3.75,y,-.6));
  const dk=[bx(7,7.2,.3,0,4.2,.05)];M.push(one(k,'vault_door',8.4,[['frame',fr,metal('#5a514b')],['door',door,metal('#7c7268',{shape:'Cylinder'})],['brass',br,metal(PAL.brass)],['back',dk,{color:'#3a322d',mat:'Metal',shape:'Block'}]]))}
 // pot-bellied stove with pipe collar at y=6.2
 {const s=[L([[.95,1],[1.15,1.15],[1,1.35],[1.42,2.1],[1.5,2.7],[1.3,3.4],[1,3.8],[1.12,3.95],[1.12,4.1],[.4,4.35],[.42,6.2]],20)];for(let i=0;i<3;i++){const a=i*PI*2/3+.5;s.push(limb([[cos(a)*.8,1.2,sin(a)*.8],[cos(a)*1.3,.9,sin(a)*1.3],[cos(a)*1.25,.3,sin(a)*1.25],[cos(a)*1.55,.05,sin(a)*1.55]],()=>.14,8,6))}s.push(rb(1.3,.16,.7,0,1.35,-1.35));
  const fire=[bx(.8,.65,.1,0,2.4,-1.43,.0)];const g=[rb(1.15,.14,.14,0,2.83,-1.5),rb(1.15,.14,.14,0,1.98,-1.42)];for(let i=-2;i<=2;i++)g.push(bx(.1,.8,.1,i*.24,2.4,-1.5));g.push(torus(1.5,.06,0,2.7,0,PI/2,0,0,22),torus(1.14,.06,0,4,0,PI/2,0,0,18),put(ball(.14),.75,2.5,-1.45),torus(.55,.04,0,5.6,0,PI/2));
  M.push(one(k,'stove',6.2,[['iron',s,metal('#3e3733',{shape:'Cylinder'})],['fire',fire,{color:'#ff8a2e',mat:'Neon',shape:'Block',shadow:false}],['trim',g,metal(PAL.oldbrass,{shadow:false})]]))}
 // grandfather clock: leaning, moon dial. 9.6 tall
 {const lean=g=>deform(g.index?g:g,(x,y,z)=>[x+.012*y*y*.5,y,z]);const w=[rb(2.2,1.9,1.5,0,.95,0),rb(1.6,4.2,1.2,0,3.9,0),rb(2.2,2.2,1.5,0,7,0),rb(2.4,.25,1.7,0,5.95,0),rb(2.5,.25,1.8,0,8.1,0),rb(2.4,.3,1.7,0,.15,0),rb(1.8,.2,1.4,0,1.95,0)];w.push(put(extrude([[-1.2,0],[1.2,0],[1.15,.5],[.55,.5],[.35,1],[0,1.15],[-.35,1],[-.55,.5],[-1.15,.5]],.4),0,8.2,-.55));for(const s of[-1,1])w.push(put(turned(2,.13,8),s*.95,6,-.78));
  const face=put(k.cyl(.85,.85,.08,28),0,7.05,-.8,PI/2),br=[torus(.88,.07,0,7.05,-.84,0,0,0,26),rod([0,7.05,-.88],[-.35,7.45,-.88],.035),rod([0,7.05,-.88],[.12,7.7,-.88],.028),put(k.cyl(.38,.38,.08,18),.08,2.95,-.56,PI/2),rod([0,5.6,-.55],[.08,3,-.55],.03),...[-1,0,1].map(i=>put(ball(.13,.2,.13,8,6),i*1.05,i?8.85:9.5,-.55))];for(let i=0;i<12;i++){const a=i*PI/6;br.push(bx(.05,.14,.03,sin(a)*.7,7.05+cos(a)*.7,-.86,0,0,-a))}
  const glass=bx(1,3.3,.06,0,4,-.64);M.push(one(k,'grandfather_clock',9.7,[['case',lean(merge(w)),wood(PAL.dark)],['face',lean(merge(face)),{color:PAL.wax,mat:'SmoothPlastic',shape:'Block'}],['brass',lean(merge(br)),metal(PAL.brass,{shadow:false})],['door',lean(merge(glass)),{color:'#241712',mat:'Glass',shape:'Block',refl:.15,shadow:false}]]))}
 return M}
