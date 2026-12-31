// THE INSPECTOR'S BOARD (owner: day): a thin board covered in oxblood leather with a brass clip, his sheet on it, a pen and a brass stamp with a turned handle. client/DaySheet holds them in his hands (client/Anim/day_sheet).
// Board: lies in x/z, writing up (+Y), top at -Z, 0.78 wide, 1.06 long. Pen and Stamp: origin = the point that touches the paper. No writing: ruled lines and pen strokes that are no letters. mark = a ring, star_0..4 = what he thinks of us.
import {T,surf,put,ball,limb,shade,merge,deform,rbox,tube,cyl,lathe,sin,cos,PI,abs,min,max,sqrt,exp,ss,lerp,rng,strands} from '../lib/kit.mjs';
export default k=>{const m=k.model('day_sheet',{height:1.06,pack:'day'}).bone('Root',null,[0,0,0]).bone('Pen','Root',[0,0,0]).bone('Stamp','Root',[0,0,0]);
 const W=.78,L=1.06,R=rng(5);
 m.piece('board','Root',shade(rbox(W,.034,L,.014,3).translate(0,-.022,0),(x,y,z)=>{const e=max(ss(W/2-.06,W/2,abs(x)),ss(L/2-.06,L/2,abs(z)));return (.80+.10*sin(x*47+z*19)*sin(z*61-x*13))*(1+.45*e*(.5+.5*sin(x*31+z*27)))}),{mat:'Leather',color:'#4a221d',shadow:true});
 // two sheets that have been in a coat: they do not lie flat, the corner by the thumb turns up
 const PW=.66,PL=.90,h=(x,z,o)=>.004+o+.010*ss(.10,.45,z)*(.5+.5*sin(x*6+1))+.055*ss(.30,.62,(x/PW+z/PL)*.62)**2+.004*sin(z*14+x*5);
 const page=(o,dx,rot,up)=>surf((u,v)=>{const x=(u-.5)*PW*(up?1:-1),z=.03+(v-.5)*PL;const c=cos(rot),s=sin(rot);return[dx+x*c-z*s,h(x,z,o),x*s+z*c]},22,30);
 const face=o=>{const a=page(o,0,0,true);a.computeVertexNormals();const n=a.attributes.normal.getY(20);return n>0?a:page(o,0,0,false)};
 m.piece('under','Root',shade(face(0).rotateY(.05).translate(.012,0,.006),()=>.72),{mat:'Fabric',color:'#cdbb92',ao:false,shadow:false});
 m.piece('page','Root',shade(face(.006),(x,y,z)=>.90+.05*sin(x*9+2)*sin(z*7)-.16*exp(-(((abs(x)-PW/2)/.03)**2))-.10*exp(-(((z-.03)/.006)**2))),{mat:'Fabric',color:'#e6d8b4',ao:false,shadow:false});
 const H=(x,z)=>h(x,z,.006)+.0035;
 // printed: a double frame at the head, ruled lines; then his own small upright hand
 const ln=(x0,z0,x1,z1,r)=>tube(Array.from({length:9},(_,i)=>{const t=i/8,x=lerp(x0,x1,t),z=lerp(z0,z1,t);return[x,H(x,z-.0),z]}),r,8,4);
 const rules=[ln(-.27,-.345,.27,-.345,.0035),ln(-.27,-.33,.27,-.33,.0015)];for(let i=0;i<4;i++)rules.push(ln(-.27,.16+i*.072,.27,.16+i*.072,.0014));
 m.piece('rules','Root',merge(...rules),{mat:'SmoothPlastic',color:'#6b4a35',ao:false,shadow:false});
 const hand=(z,x0,x1,s)=>{const g=[];let x=x0;while(x<x1){const w=s*(2+5*R());const p=[];const n=Math.max(6,Math.round(w/s*8));for(let i=0;i<=n;i++){const t=i/n,a=t*w/s*2.6;const px=x+t*w+.25*s*sin(a*2),pz=z-(.45+.45*sin(a*2+.6))*s*(R()<.12?1.8:1);p.push([px,H(px,pz),pz])}g.push(tube(p,.0024,n*2,3));x+=w+s*1.1}return g};
 const ink=[...hand(.15,-.26,.10,.026),...hand(.222,-.26,.16,.026),...hand(.294,-.26,.02,.026),...hand(-.375,-.17,.17,.034)];
 m.piece('ink','Root',merge(...ink),{mat:'SmoothPlastic',color:'#1d1a2b',ao:false,shadow:false});
 m.piece('last','Root',merge(...hand(.366,-.22,.14,.030),ln(-.21,.385,.16,.378,.0026)),{mat:'SmoothPlastic',color:'#1d1a2b',ao:false,shadow:false});
 // clip
 m.piece('clip','Root',merge(put(rbox(.24,.014,.075,.005,2),0,.016,-.487),put(cyl(.013,.013,.20,10),0,.026,-.515,0,0,PI/2),tube([[-.07,.024,-.515],[-.06,.05,-.545],[0,.058,-.555],[.06,.05,-.545],[.07,.024,-.515]],.007,16,6)),{mat:'Metal',color:'#a98545',refl:.12,shadow:false});
 // the mark: round, 0.40 across, with up to five stars in it; printed by hand, so not every bit of it took
 const cx=.02,cz=-.10,flat=(pts)=>pts;const ring=(r,w)=>surf((u,v)=>{const a=-u*2*PI,q=r+w*(v-.5)*(1+.35*sin(a*5+r*40)*sin(a*3));const x=cx+cos(a)*q,z=cz+sin(a)*q;return[x,H(x,z)+.0045,z]},64,3,true);
 const upw=g=>{g.computeVertexNormals();if(g.attributes.normal.getY(9)<0){g.scale(1,1,-1);g.translate(0,0,2*cz);const i=g.index;if(i){for(let j=0;j<i.count;j+=3){const a=i.getX(j);i.setX(j,i.getX(j+1));i.setX(j+1,a)}}}return g};
 m.piece('mark','Root',merge(ring(.205,.019),ring(.180,.006)),{mat:'SmoothPlastic',color:'#7a1f24',ao:false,shadow:false});
 const star=(x0,z0,r)=>surf((u,v)=>{const a=-u*2*PI-PI/2,f=((u*5)%1),d=abs(f-.5)*2,q=r*lerp(.42,1,d**1.0)*v;const x=x0+cos(a)*q,z=z0+sin(a)*q;return[x,H(x,z)+.0055,z]},40,3,true);
 [[0,-.085],[-.098,-.012],[.098,-.012],[-.060,.092],[.060,.092]].forEach(([a,b],i)=>m.piece('star_'+i,'Root',star(cx+a*1.04,cz+b*1.04,.066),{mat:'SmoothPlastic',color:'#7a1f24',ao:false,shadow:false}));
 // pen: a steel nib on a bone holder. It leans the way a pen leans
 const lean=g=>g.rotateX(.55).rotateZ(-.45);
 m.piece('nib','Pen',lean(lathe([[.0,0],[.004,.02],[.009,.05],[.010,.075]],8)),{mat:'Metal',color:'#8d8a86',refl:.15,ao:false,shadow:false});
 m.piece('pen','Pen',lean(lathe([[.010,.07],[.017,.09],[.019,.14],[.015,.22],[.012,.40],[.008,.50],[.0,.505]],12)),{mat:'SmoothPlastic',color:'#d8c9a4',ao:false,shadow:false});
 // stamp: a brass foot, a turned pear wood handle polished by one hand
 m.piece('foot','Stamp',lathe([[0,0],[.195,0],[.204,.010],[.204,.030],[.190,.042],[.12,.052],[.050,.066],[.040,.090],[.052,.100],[.052,.112],[.0,.114]],36),{mat:'Metal',color:'#a37c3c',refl:.14,shadow:true});
 m.piece('grip','Stamp',shade(lathe([[.0,.110],[.044,.112],[.050,.125],[.036,.150],[.034,.185],[.050,.235],[.078,.285],[.086,.330],[.074,.370],[.040,.395],[.0,.400]],26),(x,y,z)=>.82+.12*sin(y*90+sin(x*40)*2)+.1*ss(.24,.36,y)),{mat:'Wood',color:'#5a2f1b',refl:.05,shadow:true});
 return m};
