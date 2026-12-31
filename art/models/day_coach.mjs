// THE COLLECTOR'S COACH (owner: day): a small black carriage for one, forty years old and polished every one of them. client/DayCoach drives it, with a dark horse and nobody on the box.
// Origin = the ground under its middle, front = +X, 3.3 wide, 7 long, 7.4 high. Wheels are bones (WFR WFL WBR WBL) so that they turn. No pictures: grain, dirt and polish are vertex shade.
import {T,surf,put,ball,limb,shade,merge,deform,rbox,tube,cyl,sin,cos,PI,abs,min,max,sqrt,exp,ss,lerp,rng,strands} from '../lib/kit.mjs';
export default k=>{const m=k.model('day_coach',{height:7.4,pack:'day'}).bone('Root',null,[0,0,0]).bone('WFR','Root',[2.75,1.28,1.5]).bone('WFL','Root',[2.75,1.28,-1.5]).bone('WBR','Root',[-1.75,1.72,1.55]).bone('WBL','Root',[-1.75,1.72,-1.55]).bone('Door','Root',[.66,0,1.44]);
 const paint={mat:'SmoothPlastic',color:'#1d1815',refl:.10},gold={mat:'Metal',color:'#a5813c',refl:.12,ao:false},brass={mat:'Metal',color:'#b48a45',refl:.18},iron={mat:'Metal',color:'#26231f'},lea={mat:'Leather',color:'#3a2219'};
 // the body: straight at the back, a sweep like a boat's under the door, higher at the front
 const X0=-2.35,X1=1.75,prof=x=>{const u=(x-X0)/(X1-X0);return 2.25-.38*sin(PI*min(1,max(0,u)))**1.4+.55*ss(.80,1,u)};
 const body=deform(rbox(X1-X0,4.1,3.0,.14,5).translate((X0+X1)/2,4.3,0),(x,y,z)=>{const u=(x-X0)/(X1-X0),v=(y-2.25)/4.1,b=prof(x);const w=1-.16*(1-ss(-.05,.55,v))-.03*ss(.7,1,v);return[x+.10*sin(v*PI)*(u-.5),b+(6.35-b)*min(1,max(0,v)),z*w]});
 const dirt=(x,y,z)=>min(1,(.62+.38*ss(1.9,3.4,y))*(.94+.06*sin(x*9+y*7)*sin(z*11+y*3))*(.97+.05*sin(y*41+x*3)));
 m.piece('body','Root',shade(body,dirt),{...paint,shadow:true});
 // roof, a hand wider than the walls, with a rail for trunks
 m.piece('roof','Root',merge(deform(rbox(4.42,.22,3.24,.09,5).translate(-.3,6.42,0),(x,y,z)=>[x,y+.24*(1-(z/1.62)**2)*(1-((x+.3)/2.4)**2*.35),z]),put(rbox(4.5,.09,3.32,.04,2),-.3,6.30,0)),{...paint,color:'#171310',shadow:true});
 const rail=[];for(const z of[-1.2,1.2]){rail.push(tube([[-2.1,6.98,z],[-.3,7.06,z],[1.4,6.98,z]],.028,14,6));for(const x of[-2.1,-1.2,-.3,.6,1.4])rail.push(put(cyl(.018,.026,.42,8),x,6.80,z))}for(const x of[-2.1,1.4])rail.push(tube([[x,6.98,-1.2],[x,7.05,0],[x,6.98,1.2]],.028,10,6));
 m.piece('rail','Root',merge(...rail),{...brass});
 // doors, panels, lines of gold leaf: what the light finds
 const line=[],pan=[],wood=[],dl=[],dw=[],dp=[],dc=[],dn=[]; // d.. = on the door that opens (the right one)
 for(const s of[-1,1]){const zf=(y)=>s*(1.5*(1-.16*(1-ss(-.05,.55,(y-2.25)/4.1))-.03*ss(.7,1,(y-2.25)/4.1))+.012);
  const loop=(p,r,d)=>(d&&s>0?dl:line).push(tube([...p,p[0]].map(([x,y])=>[x,y,zf(y)]),r,p.length*3,4));
  const rect=(a,b,c,d,r=.12)=>{const q=[];for(const[cx,cy,h]of[[c-r,d-r,0],[a+r,d-r,1],[a+r,b+r,2],[c-r,b+r,3]])for(let i=0;i<=3;i++){const t=(h+i/3)*PI/2;q.push([cx+cos(t)*r,cy+sin(t)*r])}return q};
  loop(rect(-.98,2.12,.62,6.05),.016,1);loop(rect(-.84,2.28,.48,3.95),.012,1);loop(rect(-2.18,2.5,-1.14,3.95),.012);loop(rect(.78,2.75,1.60,3.95),.012);
  for(const[a,c]of[[-2.12,-1.18],[-.80,.44],[.84,1.56]]){for(const[x0,y0,x1,y1]of[[a,4.22,c,4.30],[a,5.86,c,5.94],[a,4.22,a+.07,5.94],[c-.07,4.22,c,5.94]])(s>0&&a==-.80?dw:wood).push(put(rbox(x1-x0,y1-y0,.09,.02,1),(x0+x1)/2,(y0+y1)/2,zf(5.0)))}
  (s>0?dn:pan).push(put(ball(.05,.05,.05,10,8),.40,3.98,zf(3.98)+s*.06),tube([[.40,3.98,zf(3.98)+s*.06],[.27,3.97,zf(3.98)+s*.10],[.14,3.94,zf(3.98)+s*.08]],.022,8,6));for(const y of[2.7,5.7])pan.push(put(cyl(.035,.035,.2,8),-.95,y,zf(y)));
  // the step
  wood.push(put(rbox(.8,.05,.34,.02,1),-.18,1.42,s*1.52));pan.push(tube([[-.5,2.1,s*1.25],[-.5,1.7,s*1.42],[-.5,1.45,s*1.5]],.025,8,5),tube([[.14,2.1,s*1.25],[.14,1.7,s*1.42],[.14,1.45,s*1.5]],.025,8,5))}
 m.piece('gold','Root',merge(...line),gold);m.piece('frames','Root',merge(...wood),{mat:'Wood',color:'#2b1b12'});m.piece('fittings','Root',merge(...pan),brass);
 // windows: a lamp burns inside, behind silk
 const cur=[],pane=[];for(const s of[-1,1])for(const[a,c]of[[-2.05,-1.25],[-.73,.37],[.91,1.49]]){const z=s*1.452;const dd=s>0&&a==-.73;(dd?dp:pane).push(put(rbox(c-a,1.56,.02,.005,1),(a+c)/2,5.08,z));
  for(const h of[0,1]){const w=(c-a)*.46;(dd?dc:cur).push(surf((u,v)=>{const x=h?c-w*(1-.45*v*(1-ss(.55,1,v)*.2))*(1-u):a+w*(1-.45*v*(1-ss(.55,1,v)*.2))*u;return[x,5.86-1.56*v,z+s*(.022+.022*sin(u*21+v*2))]},13,5));(dd?dc:cur).push(surf((u,v)=>{const x=h?c-w*(1-.45*v*(1-ss(.55,1,v)*.2))*(1-u):a+w*(1-.45*v*(1-ss(.55,1,v)*.2))*u;return[a+c-x,5.86-1.56*v,z+s*(.022+.022*sin(u*21+v*2))]},13,5))}}
 m.piece('panes','Root',merge(...pane),{mat:'Neon',color:'#a8622a',ao:false,shadow:false});m.piece('curtains','Root',shade(merge(...cur),(x,y,z)=>.62+.38*sin(x*46+y*2)**2),{mat:'Fabric',color:'#6d1f22',ao:false,shadow:false});
 // the door itself, and what one sees when it is open: buttoned red velvet and the light of a small lamp
 const wy=y=>1.5*(1-.16*(1-ss(-.05,.55,(y-2.25)/4.1))-.03*ss(.7,1,(y-2.25)/4.1));
 const slab=deform(rbox(1.58,3.90,.05,.02,3).translate(-.18,4.085,0),(x,y,z)=>[x,y,wy(y)+.028+z]);
 m.piece('door','Door',shade(slab,dirt),{...paint,shadow:true});m.piece('door_gold','Door',merge(...dl),gold);m.piece('door_frame','Door',merge(...dw),{mat:'Wood',color:'#2b1b12'});m.piece('door_pane','Door',merge(...dp).translate(0,0,.05),{mat:'Neon',color:'#a8622a',ao:false,shadow:false});
 m.piece('door_curtain','Door',shade(merge(...dc).translate(0,0,.055),(x,y,z)=>.62+.38*sin(x*46+y*2)**2),{mat:'Fabric',color:'#6d1f22',ao:false,shadow:false});m.piece('door_fit','Door',merge(...dn).translate(0,0,.03),brass);
 const vel=surf((u,v)=>{const y=2.23+3.7*v;return[-.91+1.46*u,y,wy(y)+.022]},18,44);
 m.piece('inside','Root',shade(vel,(x,y,z)=>{const u=x*4.2+y*2.6,v=x*4.2-y*2.6,b=(abs(sin(u))*abs(sin(v)))**.5;return y<3.4?(y>3.25?.9:.35+.25*b):.45+.5*b}),{mat:'Fabric',color:'#7a2320',ao:false,shadow:false});
 // the box, where nobody sits; the dashboard; the whip in its socket
 const box=merge(deform(rbox(1.0,.30,2.2,.12,4).translate(2.55,4.62,0),(x,y,z)=>[x,y+.05*cos(z*2.4),z]),deform(rbox(.22,.62,2.2,.09,3).translate(2.06,5.02,0),(x,y,z)=>[x-.12*(y-4.7),y,z]));
 m.piece('seat','Root',shade(box,(x,y,z)=>.70+.30*abs(sin(z*4.3))*abs(sin(x*4.3+y*3))),{...lea,shadow:true});
 m.piece('box','Root',merge(put(rbox(.95,1.55,1.9,.08,3),2.45,3.72,0),deform(rbox(.07,1.35,2.3,.03,2).translate(3.62,3.65,0),(x,y,z)=>[x+.24*(y-3.2)**2*.6,y,z]),put(rbox(1.3,.08,2.2,.03,1),3.05,2.96,0)),{...paint});
 m.piece('whip','Root',merge(tube([[3.0,3.2,1.05],[3.05,5.2,1.1],[3.35,7.3,1.15]],.022,16,5),tube([[3.35,7.3,1.15],[3.75,7.7,1.16],[4.0,7.2,1.15],[3.8,6.5,1.13]],.009,16,4)),{mat:'Wood',color:'#241a14'});
 // underneath: the perch, axles, long flat springs
 const un=[limb([[-2.4,1.75,0],[-.2,1.62,0],[2.9,1.55,0]],()=>.10,18,8)];for(const[x,y]of[[2.75,1.28],[-1.75,1.72]]){un.push(put(cyl(.075,.075,3.0,10),x,y,0,PI/2,0,0));for(const z of[-1.02,1.02]){for(const h of[1,-1])for(let i=0;i<3;i++){const L=.98-.22*i;un.push(surf((u,v)=>{const a=v*2*PI,t=u*2-1;return[x+t*L,y+.34+h*(.30*(1-t*t)+.045*i)+sin(a)*.018,z+cos(a)*.075]},14,8))}}}
 for(const z of[-.9,.9])un.push(tube([[2.9,2.95,z],[2.8,2.4,z],[2.75,1.95,z]],.05,8,6),tube([[-2.2,2.5,z],[-2.35,2.3,z],[-1.95,2.1,z]],.05,8,6));
 m.piece('under','Root',merge(...un),iron);
 // shafts
 const sh=[];for(const z of[-1.15,1.15])sh.push(limb([[3.1,1.75,z*.75],[4.2,2.2,z],[6.2,2.95,z*1.02],[8.3,3.35,z*.92],[9.1,3.62,z*.86]],t=>.085-.03*t,26,8));sh.push(limb([[3.9,2.05,-1.1],[3.95,2.0,0],[3.9,2.05,1.1]],()=>.075,8,8));
 m.piece('shafts','Root',shade(merge(...sh),(x,y,z)=>.85+.12*sin(x*7+z)),{mat:'Wood',color:'#3a2417',shadow:true});
 // lamps: brass, bevelled glass, a flame
 const lb=[],lg=[],lf=[];for(const s of[-1,1]){const x=1.98,y=4.75,z=s*1.62;lb.push(put(rbox(.34,.07,.34,.02,1),x,y-.33,z),put(rbox(.36,.07,.36,.02,1),x,y+.27,z),put(new T.ConeGeometry(.22,.24,4),x,y+.42,z,0,PI/4,0),put(cyl(.05,.07,.12,8),x,y+.58,z),put(ball(.05,.05,.05,8,6),x,y+.67,z),limb([[x,y-.35,z],[x,y-.62,z],[x-.12,y-.8,z*.93]],()=>.035,8,6));for(const a of[-1,1])for(const b of[-1,1])lb.push(put(cyl(.018,.018,.56,6),x+a*.15,y-.03,z+b*.15));lg.push(put(rbox(.29,.52,.29,.01,1),x,y-.03,z));lf.push(put(ball(.045,.12,.045,8,8),x,y-.05,z))}
 m.piece('lamps','Root',merge(...lb),brass);m.piece('glass','Root',merge(...lg),{mat:'Glass',color:'#ffcf8a',trans:.55,ao:false,shadow:false});m.piece('flame','Root',merge(...lf),{mat:'Neon',color:'#ffb658',ao:false,shadow:false});
 // wheels
 const wheel=(r,n)=>{const w=[],tyre=[],g=[];const ring=(R,a,b)=>surf((u,v)=>{const t=u*2*PI,q=v*2*PI;const rr=R+cos(q)*a;return[cos(t)*rr,sin(t)*rr,sin(q)*b]},34,6,true);w.push(ring(r-.10,.075,.07));tyre.push(ring(r-.012,.028,.082));
  for(let i=0;i<n;i++){const a=i/n*2*PI+.07;w.push(limb([[cos(a)*.13,sin(a)*.13,.03],[cos(a)*r*.5,sin(a)*r*.5,.0],[cos(a)*(r-.12),sin(a)*(r-.12),-.0]],t=>.046-.012*sin(t*PI),4,6))}
  w.push(put(cyl(.15,.17,.30,14),0,0,.02,PI/2,0,0));g.push(ring(r-.10,.079,.012).translate(0,0,.066),put(cyl(.09,.12,.12,12),0,0,.21,PI/2,0,0),ring(.165,.012,.012).translate(0,0,.12));return[merge(...w),merge(...tyre),merge(...g)]};
 for(const[b,r,n,p]of[['WFR',1.26,10,[2.75,1.28,1.5]],['WFL',1.26,10,[2.75,1.28,-1.5]],['WBR',1.70,12,[-1.75,1.72,1.55]],['WBL',1.70,12,[-1.75,1.72,-1.55]]]){const f=b.endsWith('L')?PI:0;const q=wheel(r,n).map(g=>put(g,p[0],p[1],p[2],0,f,0));const i=b.toLowerCase();
  m.piece('wood_'+i,b,shade(q[0],(x,y,z)=>.80+.2*sin(x*13+y*9)),{mat:'Wood',color:'#571d1b',shadow:true});m.piece('tyre_'+i,b,q[1],iron);m.piece('gilt_'+i,b,q[2],gold)}
 return m};
