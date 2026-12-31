// THE INSPECTOR'S CASE WITH SEVEN HOLLOWS (owner: day): black lacquered wood, worn at the corners, grey silk, and seven round places: six and one in the middle. In each lies, or does not lie, a sliver of a legend.
// Tray in x/z, open upwards (+Y), the lid hinged at the back (-Z), 0.90 wide, 0.84 deep. Bones: Lid (hinge), C_<id> (origin = the middle of that sliver). client/DaySeven, places: client/Anim/day_seven SLOT.
import {T,surf,put,ball,limb,shade,merge,deform,rbox,tube,cyl,lathe,sin,cos,PI,abs,min,max,sqrt,exp,ss,lerp,rng,strands} from '../lib/kit.mjs';
export default k=>{const ids=['oak','wood','bridge','glade','church','cliffs'];const S={dragon:[0,0]};ids.forEach((d,i)=>{const a=i*PI/3-PI/2;S[d]=[.262*cos(a),.262*sin(a)]});
 const m=k.model('day_seven',{height:.9,pack:'day'}).bone('Root',null,[0,0,0]).bone('Lid','Root',[0,.075,-.41]);for(const d in S)m.bone('C_'+d,'Root',[0,0,0]);
 const W=.90,D=.84,lac={mat:'Wood',color:'#17120f',refl:.06,shadow:true},brass={mat:'Metal',color:'#a98545',refl:.14,ao:false,shadow:false},silk={mat:'Fabric',color:'#8f8a86',ao:false,shadow:false};
 const worn=(x,y,z)=>{const e=max(ss(W/2-.035,W/2,abs(x)),ss(D/2-.03,D/2,abs(z)));return .85+.10*sin(x*40+sin(z*30))+1.1*e*max(0,sin(x*37+z*23))**2};
 const wall=(h,y,t=.028)=>merge(put(rbox(W,h,t,.009,2),0,y+h/2,D/2-t/2),put(rbox(W,h,t,.009,2),0,y+h/2,-D/2+t/2),put(rbox(t,h,D-.02,.009,2),W/2-t/2,y+h/2,0),put(rbox(t,h,D-.02,.009,2),-W/2+t/2,y+h/2,0));
 m.piece('tray','Root',shade(merge(wall(.10,-.025),put(rbox(W-.02,.02,D-.02,.008,2),0,-.015,0)),worn),lac);
 // silk drawn over seven hollows: it puckers at each rim, and the light goes down into the empty ones
 const dip=(x,z)=>{let y=0,s=1;for(const d in S){const r=sqrt((x-S[d][0])**2+(z-S[d][1])**2),q=1-ss(.070,.112,r);y-=.052*q;s=min(s,1-.62*q*(1-.35*ss(.0,.09,r)));const a=Math.atan2(z-S[d][1],x-S[d][0]);y+=.0035*exp(-(((r-.122)/.016)**2))*(1+.7*sin(a*17))}return[y,s]};
 m.piece('bed','Root',shade(surf((u,v)=>{const x=(u-.5)*(W-.05),z=(.5-v)*(D-.05);return[x,.062+dip(x,z)[0]+.002*sin(x*21+z*9),z]},60,56),(x,y,z)=>.95*dip(x,z)[1]*(.93+.07*sin(x*90)*sin(z*84))),silk);
 // the bottom of each hollow, where the light hardly comes: an empty one is a dark eye
 const eye=[];for(const d in S)eye.push(put(surf((u,v)=>{const a=-u*2*PI,r=.098*v;return[cos(a)*r,.0165+.020*v**3,sin(a)*r]},26,5,true),S[d][0],0,S[d][1]));m.piece('eyes','Root',shade(merge(...eye),(x,y,z)=>.55+.45*ss(.02,.036,y)),{...silk,color:'#3b3532'});
 const ring=[];for(const d in S)ring.push(put(new T.TorusGeometry(.110,.0055,6,34),S[d][0],.064,S[d][1],PI/2,0,0));m.piece('rings','Root',merge(...ring),{...brass,color:'#8f8c88'});
 m.piece('lid','Lid',shade(merge(put(wall(.045,.0),0,.075,0),put(rbox(W,.022,D,.009,2),0,.128,0)),worn),lac);
 const pad=surf((u,v)=>{const x=(u-.5)*(W-.05),z=(v-.5)*(D-.05);return[x,.112-.016*(abs(sin(x*7))*abs(sin(z*7)))**.6,z]},40,38);
 m.piece('pad','Lid',shade(pad,(x,y,z)=>.5+.5*(abs(sin(x*7))*abs(sin(z*7)))**.4),{...silk,color:'#6e6965'});
 m.piece('metal','Lid',merge(put(rbox(.09,.05,.012,.004,1),0,.088,D/2+.004),...[-.28,.28].map(x=>put(cyl(.011,.011,.12,8),x,.078,-D/2-.006,0,0,PI/2)),...[-1,1].flatMap(a=>[-1,1].map(b=>put(rbox(.07,.026,.07,.008,2),a*(W/2-.032),.129,b*(D/2-.032))))),brass);
 m.piece('clasp','Root',merge(put(rbox(.05,.035,.014,.004,1),0,.045,D/2+.005),put(ball(.010,.010,.008,8,5),0,.045,D/2+.014)),brass);
 const c=(id,name,g,o)=>m.piece(name,'C_'+id,g.scale(1.22,1.22,1.22),{ao:false,shadow:false,...o});
 // oak: a splinter with the bark still on it and one bead of resin
 const spl=(L,w,h,s)=>deform(rbox(L,h,w,.006,4),(x,y,z)=>[x,y*(1-.55*ss(.0,L/2,abs(x+.012)))+.006*sin(x*50+s),z*(1-.7*ss(.02,L/2,abs(x)))+.008*sin(x*32+s)]);
 c('oak','oak_a',shade(spl(.165,.062,.042,1).rotateY(.5),(x,y,z)=>.7+.3*sin((x+z)*150)**2),{mat:'Wood',color:'#a8733f'});
 c('oak','oak_b',merge(put(ball(.020,.018,.020,12,8),.012,.022,.004),put(ball(.011,.010,.011,8,6),-.022,.018,-.012)),{mat:'Glass',color:'#e8932a',refl:.2});
 // the wood's heart: a red knot of roots, closed like a fist
 const kn=[];for(let j=0;j<5;j++){const p=[];for(let i=0;i<=22;i++){const t=i/22,a=t*PI*2.2+j*1.257,r=.056*sin(t*PI)**.7+.006;p.push([cos(a)*r,(t-.5)*.085,sin(a)*r])}kn.push(tube(p,.0125,24,6))}
 c('wood','wood_a',shade(merge(...kn).rotateZ(1.1),(x,y,z)=>.6+.4*ss(-.05,.05,y)),{mat:'Wood',color:'#7c2f1f'});c('wood','wood_b',put(ball(.027,.027,.027,12,8),0,0,0),{mat:'Neon',color:'#c8412a'});
 // the troll: one whisker, thick as string, coiled up
 const wh=[];for(let i=0;i<=70;i++){const t=i/70,a=t*PI*5.2;wh.push([cos(a)*(.074-.022*t),-.010+.034*t+.004*sin(a*3),sin(a)*(.074-.022*t)])}c('bridge','whisker',shade(tube(wh,.0088,90,6),(x,y,z)=>.7+.3*sin(x*300)),{mat:'Fabric',color:'#8f8573'});
 // the unicorn: a lock of her hair tied in a loop
 const ha=[];for(let j=0;j<9;j++){const p=[];for(let i=0;i<=34;i++){const a=i/34*2*PI,r=.066+.006*sin(j*2.1+a*2);p.push([cos(a)*r,.006*sin(a*2+j)+.005*cos(j*1.9),sin(a)*r+.006*cos(j*2.6)])}ha.push(tube(p,.0036,36,4))}
 c('glade','hair',merge(...ha),{mat:'SmoothPlastic',color:'#eef2fb',refl:.15});c('glade','hair_tie',put(rbox(.022,.026,.03,.006,2),.066,0,0),{mat:'Fabric',color:'#59708f'});
 // the drowned bell's serpent: a scale, ribbed, its edge thin as a nail
 c('church','scale',shade(surf((u,v)=>{const a=(u-.5)*2,L=v,w=.074*sqrt(max(0,1-(1-L*1.02)**2))*(1-.35*L**6);return[a*w,.022*(1-a*a)-.012+.004*sin(L*26)*(1-L),(L-.5)*.165]},22,26),(x,y,z)=>.65+.35*ss(-.08,.08,z)),{mat:'SmoothPlastic',color:'#2f7d7a',refl:.25});
 c('church','scale_in',shade(surf((u,v)=>{const a=(.5-u)*2,L=v,w=.074*sqrt(max(0,1-(1-L*1.02)**2))*(1-.35*L**6);return[a*w,.022*(1-a*a)-.017,(L-.5)*.165]},14,16),()=>.5),{mat:'SmoothPlastic',color:'#1d4a4c'});
 // the last ember: the tip of a plume that has not gone out
 const pl=[];for(let i=0;i<26;i++)for(const s of[-1,1]){const t=i/25,z=.080-t*.150,L=.050*sin(PI*(.12+.85*t))**.8;pl.push(tube([[0,.004,z],[s*L*.55,.012,z-.012],[s*L,.006,z-.034]],.0030*(1-.4*t)+.0008,5,4))}
 c('cliffs','plume',merge(...pl),{mat:'SmoothPlastic',color:'#d2571c',refl:.1});c('cliffs','plume_rib',tube([[0,.006,.090],[.002,.010,0],[0,.005,-.080]],.0042,10,5),{mat:'Neon',color:'#ff9a3c'});
 // the dragon: a heartstring, wound like the spring of a clock
 const hs=[];for(let i=0;i<=80;i++){const t=i/80,a=t*PI*7;hs.push([cos(a)*(.012+.062*t),.016*cos(t*PI*2)-.004,sin(a)*(.012+.062*t)])}c('dragon','string',shade(tube(hs,.0072,110,6),(x,y,z)=>.7+.3*sin(x*200+z*170)),{mat:'SmoothPlastic',color:'#a01c22',refl:.18});
 return m};
