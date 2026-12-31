// FITCH LARKIN'S FIDDLE AND BOW (owner: characters). client/Jig puts the one between his chin and his left hand and the other in his right. 1.8 long, bow 2.2.
// cast_fiddle: origin = the end under his chin, scroll towards -Z, belly up (+Y).   cast_bow: origin = the frog where he holds it, tip towards -Z, hair on -Y. No pictures: grain, edge and wear are vertex shade.
import {T,surf,put,ball,limb,shade,merge,extrude,cyl,rbox,sin,cos,PI,abs,min,max,sqrt,ss,lerp,cl} from '../lib/kit.mjs';
const L=1.09,K=[[0,.0],[.012,.10],[.05,.225],[.12,.295],[.20,.312],[.28,.298],[.36,.245],[.405,.222],[.43,.190],[.50,.166],[.57,.166],[.625,.186],[.65,.215],[.70,.226],[.78,.247],[.85,.240],[.92,.196],[.97,.115],[.992,.05],[1,.0]];
const W=v=>{let i=0;while(i<K.length-2&&v>K[i+1][0])i++;const p=K[max(0,i-1)],a=K[i],b=K[i+1],q=K[min(K.length-1,i+2)],t=cl((v-a[0])/(b[0]-a[0]));const m0=(b[1]-p[1])/(b[0]-p[0])*(b[0]-a[0]),m1=(q[1]-a[1])/(q[0]-a[0])*(b[0]-a[0]);return max(0,(2*t**3-3*t*t+1)*a[1]+(t**3-2*t*t+t)*m0+(3*t*t-2*t**3)*b[1]+(t**3-t*t)*m1)};
const V=v=>.5-.5*cos(PI*v); // closer rows at both ends
const plate=(s,h,arch)=>surf((u,v)=>{v=V(v);const w=W(v)+.012,x=(u*2-1);const k=1-abs(x)**2.4,e=min(1,v*(1-v)*9);return[s*x*w,s*(h+arch*k*e-.006*(abs(x)>.93)),-v*L]},18,42);
export default k=>{const out=[];
 {const m=k.model('cast_fiddle',{height:.4,pack:'props'}).bone('Root',null,[0,0,0]);
  const grain=(x,y,z)=>.80+.10*sin(x*260+.8*sin(z*5))+.05*sin(x*90)-.22*ss(.75,1,abs(x)/(W(-z/L)+.02))-.10*ss(-.62,-.40,z)*ss(.14,.02,abs(x));
  const flame=(x,y,z)=>.78+.13*sin(z*46+3*sin(x*9))-.20*ss(.8,1,abs(x)/(W(-z/L)+.02));
  m.piece('belly','Root',shade(plate(1,.052,.062),grain),{mat:'Wood',color:'#b5652a',skin:undefined});
  const ribs=[];for(const s of[1,-1])ribs.push(surf((u,v)=>{const q=V(s>0?u:1-u);return[s*W(q),lerp(-.055,.055,v),-q*L]},64,3));
  m.piece('back','Root',merge(shade(plate(-1,.052,.05),flame),shade(merge(...ribs),(x,y,z)=>.70+.12*sin(z*52))),{mat:'Wood',color:'#97481d'});
  const top=(x,z)=>{const v=cl(-z/L),w=W(v)+.012,q=x/w;return .052+.062*(1-abs(q)**2.4)*min(1,v*(1-v)*9)};
  const f=[];for(const s of[1,-1]){const pts=[];for(let i=0;i<=22;i++){const t=i/22,z=-.36-.27*t,x=s*(.145-.055*t+.028*sin(t*2*PI));pts.push([x,top(x,z)+.001,z])}
   f.push(put(limb(pts,t=>.0075+.004*sin(PI*t),22,6),0,0,0));for(const e of[pts[1],pts[21]])f.push(put(ball(.017,.004,.017,12,6),e[0]-s*.014*(e===pts[1]?1:-1),e[1]+.002,e[2]))}
  const board=surf((u,v)=>{const a=(u-.5)*2.2,w=lerp(.066,.044,v);return[sin(a)*w/.89,.142-.012*v+cos(a)*.030-.02,-.66-.90*v]},10,12);
  m.piece('black','Root',merge(...f,board,put(surf((u,v)=>[(u-.5)*2*lerp(.045,.062,v),.115+.022*(1-(2*u-1)**2)+.012*v,-.05-.28*v],8,6)),put(ball(.12,.022,.075,16,8),-.11,.128,-.075,0,.25,0), // the chin rest
   ...[[-1,-1.63],[1,-1.67],[-1,-1.72],[1,-1.755]].map(([s,z])=>merge(put(cyl(.009,.012,.19,8),s*.045,.075,z,0,0,PI/2),put(ball(.012,.028,.034,10,8),s*.150,.075,z)))),{mat:'Wood',color:'#1d1512'});
  const neck=limb([[0,.02,-1.05],[0,.050,-1.12],[0,.075,-1.24],[0,.082,-1.50],[0,.075,-1.60]],t=>.047-.010*t+.03*(1-ss(0,.12,t)),24,12);
  const box=put(rbox(.075,.075,.24,.02,2),0,.070,-1.69,.09,0,0);const sc=[];for(let i=0;i<=40;i++){const a=i/40*PI*3.6,r=.062*(1-i/52);sc.push([0,.075+r*sin(a+PI*.5)-.01,-1.835-r*cos(a+PI*.5)])}
  m.piece('neck','Root',shade(merge(neck,box,limb(sc,t=>.026-.010*t,60,8),...[1,-1].map(s=>put(ball(.030-.006,.02,.02,10,8),s*.03,.07,-1.835))),(x,y,z)=>.80+.10*sin(z*60+x*30)),{mat:'Wood',color:'#a9622f'});
  m.piece('bridge','Root',extrude([[-.062,0],[-.030,.004],[0,.022],[.030,.004],[.062,0],[.060,.035],[.050,.060],[.030,.076],[0,.082],[-.030,.076],[-.050,.060],[-.060,.035]],.012,.002).translate(0,.112,-.50),{mat:'Wood',color:'#d9b98a'});
  const st=[];for(let i=0;i<4;i++){const x=(i-1.5);st.push(limb([[x*.018,.137,-.32],[x*.0235,.197-.006*x*x,-.505],[x*.013,.158-.002*x*x,-1.57],[x*.010,.100,-1.66]],()=>.0032,3,4))}
  m.piece('strings','Root',merge(...st),{mat:'Metal',color:'#c9c4b6'});out.push(m)}
 {const m=k.model('cast_bow',{height:.2,pack:'props'}).bone('Root',null,[0,0,0]);
  const pts=[];for(let i=0;i<=14;i++){const t=i/14;pts.push([0,.050-.055*sin(PI*min(1,t*1.02))**1.3+.010*t,.14-2.24*t])}
  m.piece('stick','Root',shade(limb(pts,t=>.0165-.006*t,40,8),(x,y,z)=>.82+.12*sin(z*31)),{mat:'Wood',color:'#6d2f17'});
  m.piece('frog','Root',merge(rbox(.034,.072,.16,.008,2).translate(0,.002,.035),put(limb([[0,.058,-2.09],[0,.02,-2.125],[0,-.025,-2.115]],t=>.016-.006*t,8,8))),{mat:'Wood',color:'#17110f'});
  m.piece('hair','Root',rbox(.030,.006,2.09,.002,1).translate(0,-.032,-1.045),{mat:'Fabric',color:'#e9e1cc'});
  m.piece('silver','Root',merge(cyl(.019,.019,.045,12).rotateX(PI/2).translate(0,.047,.155),cyl(.0185,.0185,.22,10).rotateX(PI/2).translate(0,.045,-.17)),{mat:'Metal',color:'#b9b6ae'});out.push(m)}
 return out};
