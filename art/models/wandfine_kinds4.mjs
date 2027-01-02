// THE FIFTY, round four: wand_ab latchkey, wand_ac granny knot, wand_ad the hinge (talk/12_WANDS.md). Owner: wands. Built like wandfine_kinds1.mjs.
import {C,T,V,J,lat,lathe,tor,ball,put,limb,surf,twoSided,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,TAU,n2,fbm,tone,cb} from './_still.mjs';
import {fine,band,wind,onS,seam} from './wandfine_set.mjs';
const A=-.42,B=2.78,near=(q,a,w)=>exp(-((Math.atan2(sin(q-a),cos(q-a))/w)**2));
export default k=>{const out=[],both=(id,o)=>{for(const lo of[0,1]){const p=o(lo);out.push(fine(k,lo?`wand_${id}`:`wand_${id}_fine`,lo?{...p,seg:p.lo||min(20,p.seg||20),nh:p.even?52:38,ns:p.nsLo||24,seg2:p.lo||16}:p))}};
 // ab: the latchkey. Oak, with an iron bow for a pommel that hung on a nail for a hundred years, and at the other end the teeth of a lock nobody has found. A scrap of a label still on its string.
 both('ab',lo=>({seed:100,wood:'#6f4a2c',contrast:.5,oval:.008,groove:.012,fig:{f:17,px:.3,pz:.1,lean:.03,wob:1.1,seed:51},metalColor:'#6a675f',metalMat:'CorrodedMetal',coreColor:'#cfe3ff',seg:32,nh:90,ns:44,split:.66,end:2.16,tip:[0,2.74,0],bend:[.006,.004,0],
  prof:[[0,A+.14],[.05,A+.14],[.062,A+.152],[.064,A+.18],[.054,A+.2],[.06,-.19],[.071,-.05],[.073,.1],[.067,.26],[.055,.37],[.05,.42],[.064,.45],[.066,.475],[.05,.5],[.048,.7],[.046,1.2],[.044,1.8],[.043,2.16]],
  cuts:[[.58,.1,.004],[.61,.1,.004],[1.96,.1,.004]],
  metal:c=>{const bow=[];for(const[x,y,r]of[[-.066,A+.05,.058],[.066,A+.05,.058],[0,A-.05,.058]])bow.push(put(tor(r,.0155,lo?16:34,lo?6:10),x,y,0));
   const bit=(x0,x1,y0,y1)=>put(cb(x1-x0,y1-y0,.042,.006),(x0+x1)/2,(y0+y1)/2,0);
   return[bow,c.at(lat([[.02,A+.105],[.052,A+.107],[.056,A+.12],[.05,A+.14],[.03,A+.145]],lo?18:34,.002),A),lathe([[.046,2.1],[.05,2.102],[.052,2.13],[.046,2.15],[.0445,2.2],[.0445,2.66],[.05,2.675],[.046,2.7],[.03,2.722],[0,2.728]],lo?16:30),
    bit(.03,.235,2.28,2.35),bit(.03,.185,2.35,2.40),bit(.03,.235,2.40,2.47),bit(.03,.15,2.47,2.52),bit(.03,.235,2.52,2.60),bit(.2,.235,2.33,2.42),band(c,.462,.007,.5)]},
  core:c=>[put(ball(.012,.012,.008,10,7),0,2.44,.0445),seam(c,.68,1.94,PI/2,.0035,0,lo?20:44),put(ball(.01,.01,.01,8,6),0,2.735,0)],
  extra:(m,c)=>{const tag=twoSided(tone(surf((u,v)=>{const x=(u-.5)*.1,y=-v*.17;return[x*(v<.18?.45+.55*v/.18:1),y,.012*sin(v*3.4)+.006*sin(u*5)]},4,lo?4:10),(x,y)=>lerp(.82,1.08,n2(x*60,y*40))*(abs(y+.16)<.012?.7:1)));const p=onS(c,.56,-.6,.05);
   m.piece('label','Root',c.up(put(tag,p[0]+.03,p[1]+.02,p[2]+.02,.25,.5,PI-.35)),{color:'#dccfa6',mat:'Fabric',shape:'Block',shadow:false});
   m.piece('string','Root',c.up(J(wind(c,.53,.565,3,.0055,0,.5,5),limb([onS(c,.56,-.6,.005),[p[0]*.9,.575,p[2]*.9],[p[0]+.025,p[1]+.045,p[2]+.02]],()=>.0045,lo?5:10,4))),{color:'#a98a5c',mat:'Fabric',shape:'Block',shadow:false,ao:false});
   const R=rng(101),ink=[];for(let i=0;i<3;i++)ink.push(0);}}));
 // ac: the granny knot. A birch rod that has never been straight, and one length of tarred cord that goes round it, through itself and round again, eleven times. Nobody has ever undone one.
 both('ac',lo=>{const R=rng(110),K=[.56,.78,.99,1.19,1.38,1.56,1.73,1.89,2.04,2.18,2.31];
  return{seed:110,wood:'#d9c6a0',contrast:.75,oval:.03,groove:.01,fig:{f:14,px:.35,lean:.03,wob:1.2,seed:55},metalColor:'#8a6a42',metalMat:'Fabric',coreColor:'#ffe6b0',seg:30,nh:84,ns:54,end:2.66,tip:[.05,2.7,0],
  fx:y=>.035*sin(y*2.1+.5)+.05*ss(1.9,2.66,y),fz:y=>.026*sin(y*2.7+1.4),
  prof:[[0,A],[.045,A+.003],[.07,A+.022],[.074,A+.06],[.066,A+.12],[.064,-.2],[.07,-.05],[.07,.12],[.064,.28],[.06,.42],[.056,.7],[.05,1.2],[.043,1.7],[.035,2.2],[.026,2.55],[.017,2.63],[.004,2.66]],
  knots:[[.1,2.4,.04],[1.1,-.4,.04]],
  metal:c=>K.map((y,i)=>{const r=c.r(y),w=lerp(.0185,.012,i/10),n=lo?12:26,q0=i*2.1,D=r+w*.8; // each one: two turns that cross, and a bight pulled through on top
    const turn=s=>limb(Array.from({length:n},(_,j)=>{const t=j/(n-1),q=q0+t*TAU,cr=near(q,q0,.55);return[cos(q)*(D+w*.9*cr*(s>0?1:.15)),y+s*(.022*cos(q-q0+PI)+.004)+.012*s,sin(q)*(D+w*.9*cr*(s>0?1:.15))]}),()=>w,n-1,lo?4:5);
    const P=(q,yy,o)=>[cos(q0+q)*(D+o),y+yy,sin(q0+q)*(D+o)];
    const bight=limb([P(-.55,-.045,0),P(-.3,.0,w*1.5),P(0,.03,w*2.1),P(.3,.0,w*1.5),P(.5,-.045,0)],()=>w*.96,lo?6:12,lo?4:6);
    return c.bowed([turn(1),turn(-1),bight].reduce((a,b)=>a.concat(b),[]).length?J(turn(1),turn(-1),bight):0)}),
  core:c=>[...K.slice(0,-1).map((y,i)=>c.bowed(seamPiece(c,y+.07,K[i+1]-.06,i*2.1+1.2,lo)))],
  extra:(m,c)=>{const e=onS(c,2.33,11*2.1,.02),g=[limb([e,[e[0]+.05,2.4,e[2]+.05],[e[0]+.075,2.5,e[2]+.03],[e[0]+.06,2.585,e[2]+.05]],t=>.0125*(t>.95?1.3:1),lo?8:18,6),...Array.from({length:lo?4:9},(_,i)=>limb([[e[0]+.06,2.575,e[2]+.05],[e[0]+.06+.03*cos(i*2.4),2.65+.008*(i%3),e[2]+.05+.03*sin(i*2.4)]],t=>.004*(1-.5*t),2,4)),c.bowed(wind(c,-.08,.2,lo?8:11,.0105,0,.3,6))];
   m.piece('cord','Root',c.up(J(g)),{color:'#8a6a42',mat:'Fabric',shape:'Block',shadow:false})}}});
 // ad: the hinge. Two lengths of oak on one brass pin. The top one is folded open now; when something hits it, it is not. Worn bright where the two halves meet.
 both('ad',lo=>({seed:120,wood:'#8a5c34',contrast:.55,oval:.01,groove:.012,fig:{f:18,px:.3,pz:.08,lean:.02,wob:.9,seed:58},metalColor:C.brass,coreColor:'#ffdf9a',seg:36,nh:96,ns:8,nsLo:6,split:1.02,end:1.06,tip:[.17,2.72,0],bend:[0,0,0],
  prof:[[0,A],[.055,A+.004],[.082,A+.028],[.086,A+.07],[.07,A+.11],[.062,A+.15],[.066,-.18],[.074,-.04],[.075,.12],[.069,.28],[.06,.38],[.058,.44],[.07,.47],[.072,.7],[.07,.92],[.062,1.02],[.06,1.06]],
  cuts:[[.5,.07,.004],[.53,.07,.004],[.86,.07,.004]],
  warp:(y,q)=>{const s=ss(.8,.94,y);return lerp(1,min(1.06,.055/max(.05,abs(sin(q))*.066)),s*ss(.5,1,abs(sin(q))))},
  metal:c=>{const cy=1.13,plate=s=>{const z=s*.052;return[put(cb(.085,.3,.011,.004),0,.98,z),put(new T.CylinderGeometry(.062,.062,.012,lo?16:32),0,cy,z,PI/2,0,0),...[.87,.95].map(y=>put(ball(.0115,.0115,.007,8,5),.018*(y>.9?1:-1),y,z+s*.007))]};
   const a=-.1,up=(x,y)=>[x*cos(a)-(y-cy)*sin(a),cy+x*sin(a)+(y-cy)*cos(a)],strap=s=>{const[x,y]=up(0,1.3);return[put(cb(.066,.36,.01,.004),x,y,s*.036,0,0,a),...[1.34,1.43].map(v=>{const[u,w]=up(.012*(v>1.4?1:-1),v);return put(ball(.01,.01,.006,8,5),u,w,s*.043)})]};
   return[plate(1),plate(-1),strap(1),strap(-1),put(new T.CylinderGeometry(.056,.056,.098,lo?16:32),0,cy,0,PI/2,0,0),put(new T.CylinderGeometry(.02,.02,.15,lo?10:20),0,cy,0,PI/2,0,0),put(lathe([[0,0],[.034,0],[.036,.008],[.028,.02],[0,.024]],lo?14:26),0,cy,.062,PI/2,0,0),put(lathe([[0,0],[.034,0],[.036,.008],[.028,.02],[0,.024]],lo?14:26),0,cy,-.062,-PI/2,0,0),band(c,.455,.008,.4),band(c,A+.13,.006,.4)]},
  core:()=>[put(tor(.0455,.0042,lo?18:36,5),0,1.13,.0615),put(tor(.0455,.0042,lo?18:36,5),0,1.13,-.0615)],
  extra:(m,c)=>{const a=-.1,cy=1.13,r=y=>{const t=(y-1.1)/1.6;return lerp(.058,.019,cl(t)**.9)*(1+.35*exp(-(((y-1.56)/.035)**2)))*ss(2.745,2.68,y)**.5+.0008};const ny=lo?26:78,nq=lo?16:30;
   const g=surf((u,v)=>{const q=u*TAU,y=lerp(1.09,2.75,v),R=r(y),fl=ss(1.5,1.36,y),z=sin(q)*R,zz=lerp(z,max(-.03,min(.03,z*1.2)),fl),x=cos(q)*R*(1-.012*figureish(cos(q)*R,y));return[x*cos(a)-(y-cy)*sin(a),cy+x*sin(a)+(y-cy)*cos(a),zz]},nq,ny,true);
   m.piece('leaf2','Root',c.up(J(tone(g,(x,y,z)=>lerp(1.06,.58,ss(.5,.95,.5+.5*sin((x-.1*y)*120+5*fbm(y*1.4,z*20+3))))*lerp(1.3,1,ss(1.1,1.45,y))))),{color:'#8a5c34',slot:'wood',mat:'Wood',shape:'Cylinder'})}}));
 return out};
const figureish=(x,y)=>.5+.5*Math.sin(x*140+y*3);
const seamPiece=(c,y0,y1,q,lo)=>limb(Array.from({length:lo?4:8},(_,i,n=lo?4:8)=>{const y=lerp(y0,y1,i/(n-1)),R=c.rad(y,q)+.0005;return[cos(q)*R,y,sin(q)*R]}),t=>.0042*sin(cl(t)*PI)**.4,lo?4:8,4);
