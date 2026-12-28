// MORNING JOB, splitting a log at the stump. Owner: bench. In studs; origin = the stump's top, middle. The crack runs along X (towards the maker), the axe handle to +X.
// bench_log_a / _b (the halves of a standing log, 1.15 tall; a = the +Z half), bench_axe (origin = middle of the cutting edge, blade up +Y, handle along +X), bench_riven (one split length, lies along X, middle at the origin).
import * as L from './bench_lib.mjs';
const {T,J,ok,put,merge,surf,limb,rng,lerp,ss,sin,cos,PI,max,min,abs,hypot,fbm,n2,tone,TAU,block,fix,flip,diet,strip,probe,marks,n3}=L;
const S={pack:'bench'};
export default k=>{const out=[];const R=rng(64),H=1.15;const mk=(n,h)=>k.model(n,{height:h,...S}).bone('Root',null,[0,0,0]);
 const rr=(q,y)=>.31*(1+.05*sin(q*3+2)+.07*(n2(q*3.2,y*2)-.5)-.09*max(0,sin(q*9+3*sin(y*2.3+q))**9));
 // the riven face is never flat: it follows the fibre
 const face=(x,y)=>.022*(fbm(x*4+3,y*1.1,3)-.5)+.02*sin(y*2.2+1)*x;
 const wood={color:'#d9b483',mat:'Wood',shape:'Block',ao:false},bark={color:'#6a543f',mat:'Wood',shape:'Cylinder',ao:false};
 for(const s of[1,-1]){const m=mk('bench_log_'+(s>0?'a':'b'),1.2),q0=a=>(s>0?1:-1)*a*PI;
  const g=ok(surf((u,v)=>{const q=q0(u),y=v*H,r=rr(q,y),x=cos(q)*r,z=sin(q)*r;return[x,y,abs(sin(q))<.02?face(x,y):z]},22,18).toNonIndexed());m.piece('bark','Root',s>0?flip(g):g,{...bark});
  {const p=m.pieces[m.pieces.length-1];tone(p.geo,(x,y,z)=>{const q=Math.atan2(z,x);return lerp(.28,1.12,ss(.35,.72,fbm(q*2.4,y*1.4,3)))*(sin(q*9+3*sin(y*2.3+q))>.82?.35:1)*lerp(.7,1,ss(0,.12,y))})}
  const f=ok(surf((u,v)=>{const y=v*H,a=lerp(-1,1,u),r=a>0?rr(0,y):rr(PI*s,y),x=a*r;return[x,y,face(x,y)]},16,22).toNonIndexed());const grain=(x,y)=>lerp(1,.6,ss(.55,.95,.5+.5*sin((x+.02*sin(y*3))*150+2*fbm(x*9,y*2,2))))*lerp(.8,1.08,fbm(x*6,y*1.3,3))*(hypot((x-.1)*1.6,y-.62)<.1?.5:1);
  m.piece('riven','Root',tone(s>0?f:flip(f),(x,y)=>grain(x,y)*1.05),wood);
  const cap=(y,up)=>{const c=ok(surf((u,v)=>{const q=q0(u),r=rr(q,y)*v,x=cos(q)*r,z=sin(q)*r;return[x,y+(up?.012*fbm(x*8,z*8,2):0),abs(z)<.004?face(x,y):z]},18,8).toNonIndexed());let n=0;const N=c.attributes.normal;for(let i=0;i<N.count;i++)n+=N.getY(i);return(n>0)==up?c:flip(c)};
  m.piece('ends','Root',tone(ok(merge(cap(H,true),cap(0,false))),(x,y,z)=>{const d=hypot(x-.03,z+.02)*(1+.05*sin(Math.atan2(z,x)*3));return lerp(1,.62,ss(.4,.8,.5+.5*sin(d*95)))*lerp(.6,1,ss(0,.05,d))*lerp(.85,1.05,fbm(x*7,z*7,2))}),{...wood,color:'#cfa673'});out.push(diet(m,{e:.004,cw:.06}))}
 {// ---- axe: forged head with a bright ground bit, hammered poll, hickory handle with a swell at the end
  const m=mk('bench_axe',.7);const hw=y=>lerp(.36,.15,ss(0,.5,y)),th=y=>y<.12?lerp(.002,.03,y/.12):lerp(.03,.085,ss(.12,.55,y));const blade=(y0,y1,n)=>{const a=s=>ok(surf((u,v)=>{const y=lerp(y0,y1,v),x=(u*2-1)*hw(y);return[x+.05*ss(.1,.6,y),y+(y<.02?.05*(u*2-1)**2:0),s*th(y)]},8,n).toNonIndexed());const c=a(1),d=flip(a(-1));const e=[-1,1].map(q=>L.twoSided(surf((u,v)=>{const y=lerp(y0,y1,v);return[q*hw(y)+.05*ss(.1,.6,y),y+(y<.02?.05:0),lerp(-1,1,u)*th(y)]},1,n)));return ok(merge(c,d,...e))};
  m.piece('head','Root',tone(ok(merge(blade(.12,.62,8),put(block(.3,.03,.17,[3,1,2],.012),.05,.63,0))),(x,y,z)=>lerp(.55,1.05,n3(x*13,y*13,z*9))*(y>.6?1.15:1)),{color:'#5b5d61',mat:'Metal',shape:'Block',ao:false});m.piece('bit','Root',tone(blade(0,.121,3),(x,y)=>lerp(1.1,.75,ss(0,.12,y))*lerp(.92,1.05,n2(x*60,2))),{color:'#d5dade',mat:'Metal',shape:'Block',refl:.15,ao:false,shadow:false});
  const h=limb([[-.12,.48,0],[.3,.49,0],[1.0,.44,0],[1.7,.5,0],[2.15,.47,0],[2.28,.4,0]],t=>[.062,.06,.055,.055,.06,.075,.05][min(6,Math.floor(t*6.99))],34,10,(t,q)=>1+.28*abs(sin(q))**2*1);m.piece('handle','Root',tone(J(h),(x,y,z)=>lerp(1,.6,ss(.5,.95,.5+.5*sin(y*170+z*60+2*fbm(x*2,y*9,2))))*lerp(1,1.25,ss(1.3,1.9,x))),{color:'#b98d5c',mat:'Wood',shape:'Cylinder',ao:false});out.push(diet(m,{e:.003,cw:.05}))}
 {// ---- a riven length: four torn faces, one still wearing bark
  const m=mk('bench_riven',.2);const g=block(1.12,.17,.16,[16,3,3],.012,{fn:(x,y,z)=>[x,y+.02*(fbm(x*2+3,z*9,2)-.5)+.012*sin(x*4),z+.02*(fbm(x*2,y*9+4,2)-.5)]});m.piece('wood','Root',tone(g,(x,y,z)=>lerp(1,.58,ss(.5,.95,.5+.5*sin((y+z*.6)*140+2*fbm(x*1.5,y*8,2))))*lerp(.85,1.08,fbm(x*2,z*7,2))),{...wood,slot:'wood'});out.push(diet(m,{e:.004,cw:.06}))}
 return out};
