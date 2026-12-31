// THE COLLECTOR'S CASE (owner: day): old black hide, brass corners, a bed of green velvet with room for four wands. It stands on our counter: +Z = our side. The lid's hinge is on his (-Z), so that it opens towards us.
// Origin = the middle of its underside. 1.96 wide, 1.1 deep, 0.42 high when shut. client/DayCase.
import {T,surf,put,ball,limb,shade,merge,deform,rbox,tube,cyl,sin,cos,PI,abs,min,max,sqrt,exp,ss,lerp,rng,strands} from '../lib/kit.mjs';
export const SLOTS=[-.33,-.11,.11,.33];
export default k=>{const m=k.model('day_case',{height:.45,pack:'day'}).bone('Root',null,[0,0,0]).bone('Lid','Root',[0,.245,-.545]);
 const W=1.96,D=1.1,hide={mat:'Leather',color:'#241c1a',shadow:true},brass={mat:'Metal',color:'#ab8344',refl:.14,ao:false},vel={mat:'Fabric',color:'#ffffff',ao:false};
 const worn=(x,y,z)=>{const e=max(ss(W/2-.10,W/2,abs(x)),ss(D/2-.08,D/2,abs(z)));return min(1.25,(.78+.12*sin(x*31+z*17)*sin(z*41-x*9))*(1+.55*e*(.5+.5*sin(x*23+z*29))))};
 // tray: floor and four walls
 const walls=(h,y0,t=.05)=>merge(put(rbox(W,h,t,.018,2),0,y0+h/2,D/2-t/2),put(rbox(W,h,t,.018,2),0,y0+h/2,-D/2+t/2),put(rbox(t,h,D-.02,.018,2),W/2-t/2,y0+h/2,0),put(rbox(t,h,D-.02,.018,2),-W/2+t/2,y0+h/2,0));
 m.piece('tray','Root',shade(merge(walls(.245,0),put(rbox(W-.02,.04,D-.02,.015,2),0,.02,0)),worn),hide);
 // the bed: velvet pressed into four long hollows, the pile darker where a wand has lain
 const bed=surf((u,v)=>{const x=(u-.5)*(W-.11),z=(.5-v)*(D-.11);let y=.205;for(const s of SLOTS){const d=abs(z-s)/.075,e=1-ss(.80,.92,abs(x));y-=.075*exp(-d*d*1.4)*e}y+=.004*sin(x*37+z*11)*sin(z*53);y-=.03*ss(.92,1,abs(x)/((W-.11)/2));return[x,y,z]},64,44);
 m.piece('bed','Root',shade(bed,(x,y,z)=>{let q=.92;for(const s of SLOTS){const d=abs(z-s)/.075;q-=.42*exp(-d*d*1.8)*(1-ss(.80,.92,abs(x)));q+=.16*exp(-(((d-1.25)/.35)**2))*(1-ss(.80,.92,abs(x)))}return min(1,max(.2,q*(.93+.07*sin(x*90+z*70)*sin(z*130-x*40))))}),{...vel,color:'#23493a'});
 const cord=[];for(const s of SLOTS)for(const x of[-.55,.55])cord.push(tube([[x,.205,s-.07],[x,.232,s-.035],[x,.205,s-.0]].map(p=>[p[0],p[1]-.02,p[2]]),.006,8,5));
 // lid: shut, it lies on the tray; its inside is padded silk with a crest that is only a stitched star
 m.piece('lid','Lid',shade(merge(put(walls(.15,.0),0,.25,0),deform(rbox(W,.05,D,.02,4).translate(0,.42,0),(x,y,z)=>[x,y+.03*(1-(x/(W/2))**2)*(1-(z/(D/2))**2),z])),worn),hide);
 const pad=surf((u,v)=>{const x=(u-.5)*(W-.11),z=(v-.5)*(D-.11);const a=x*5.2+z*5.2,b=x*5.2-z*5.2;return[x,.385-.05*(abs(sin(a))*abs(sin(b)))**.5,z]},56,34);
 m.piece('pad','Lid',shade(pad,(x,y,z)=>{const a=x*5.2+z*5.2,b=x*5.2-z*5.2;return .45+.55*(abs(sin(a))*abs(sin(b)))**.4}),{...vel,color:'#7f6a44'});
 const btn=[];for(let i=-6;i<=6;i++)for(let j=-6;j<=6;j++){if((i+j)&1)continue;const x=i*PI/5.2/2,z=j*PI/5.2/2;if(abs(x)<.86&&abs(z)<.46)btn.push(put(ball(.018,.010,.018,8,5),x,.383,z))}
 m.piece('buttons','Lid',merge(...btn),{...brass});
 const cor=(y,h,up)=>{const l=[];for(const a of[-1,1])for(const b of[-1,1])l.push(put(rbox(.17,h,.17,.03,3),a*(W/2-.075),y,b*(D/2-.075)));return l};
 // corners only as thin caps outside: boxes a hair larger than the hide
 const cap=(y0,h)=>{const l=[];for(const a of[-1,1])for(const b of[-1,1]){l.push(put(rbox(.18,h,.012,.004,1),a*(W/2-.085),y0+h/2,b*(D/2+.004)),put(rbox(.012,h,.18,.004,1),a*(W/2+.004),y0+h/2,b*(D/2-.085)),put(ball(.012,.012,.012,6,5),a*(W/2-.12),y0+h*.5,b*(D/2+.010)))}return l};
 m.piece('caps','Root',merge(...cap(.0,.12)),brass);
 m.piece('caps_lid','Lid',merge(...cap(.30,.13),...[-.45,.45].flatMap(x=>[put(rbox(.13,.12,.02,.006,1),x,.29,D/2+.008),put(cyl(.018,.018,.03,10),x,.27,D/2+.02,PI/2,0,0)])),brass);
 m.piece('locks','Root',merge(...[-.45,.45].flatMap(x=>[put(rbox(.15,.10,.018,.006,1),x,.175,D/2+.007),put(rbox(.05,.03,.03,.008,1),x,.205,D/2+.022)]),tube([[-.20,.12,D/2+.01],[-.19,.13,D/2+.09],[0,.125,D/2+.115],[.19,.13,D/2+.09],[.20,.12,D/2+.01]],.022,20,8)),brass);
 return m};
