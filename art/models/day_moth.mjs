// THE LAMP MOTH (owner: day). It shows the way to the next thing: client/DayGuide. Faces -Z, 1.25 studs across, a big soft emperor of a moth. No pictures: bands and veins are vertex shade.
import {T,surf,put,ball,limb,shade,merge,sin,cos,PI,abs,min,max,sqrt,exp,ss,lerp,rng,strands} from '../lib/kit.mjs';
const SP=.62;
// a wing seen from above. u = root to tip, v = front edge to hind edge. fore: long, hooked at the tip; hind: round, scalloped
const fore=(u,v)=>{const x=.03+u*SP*(.93+.07*sin(v*PI)),f=-.1-.2*sin(min(1,u*1.05)*PI*.52)**1.3+.05*u*u,b=.03+.13*sin(u*PI*.62)-.17*u**4-.012*abs(sin(u*PI*4.5));return[x,f,b]};
const hind=(u,v)=>{const a=lerp(-.55,1.42,v),r=.44*(.82+.18*sin(v*PI)-.028*abs(sin(v*PI*5)));return[.02+cos(a)*r*u,sin(a)*r*u*.95+.04]};
const pos=(k,u,v)=>{if(k){const[x,z]=hind(u,v);return[x,.03*sin(u*PI*.8)-.02*u*u,z]}const[x,f,b]=fore(u,v),z=lerp(f,b,v);return[x,.045*sin(u*PI*.75)*(1-.6*v)-.02*u*u,z]};
const tone=(k,u,v)=>{const vein=k?abs(sin(v*PI*6)):abs(sin((v+.12*u)*PI*5)),w=.02*sin(v*21)+.012*sin(v*47),band=(c,h)=>exp(-(((u+w-c)/h)**2));
 return min(1,max(.2,(.8+.12*vein)*(1-.55*band(k?.62:.55,.035))*(1-.5*band(k?.72:.66,.02))*(1-.45*ss(.88,1,u))*(1-.35*ss(.25,0,u))+.35*band(k?.67:.605,.03)))};
const wing=k=>{const n=k?14:18,m=k?20:14,P=[],N=[],C=[],q=(u,v,s)=>{const[a,b,c]=pos(k,u,v);return[a,b+s*.006*(1-u*.7),c]},add=(pts,s)=>{for(const[u,v]of pts){P.push(...q(u,v,s));N.push(.0,s,.0);const t=tone(k,u,v)*(s<0?.8:1);C.push(t,t,t)}};
 for(let i=0;i<n;i++)for(let j=0;j<m;j++){const a=[i/n,j/m],b=[(i+1)/n,j/m],c=[(i+1)/n,(j+1)/m],d=[i/n,(j+1)/m];add([a,d,c,a,c,b],1);add([a,c,d,a,b,c],-1)}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('normal',new T.Float32BufferAttribute(N,3));g.setAttribute('color',new T.Float32BufferAttribute(C,3));return g};
const flip=g=>{const o=g.clone(),p=o.attributes.position,c=o.attributes.color,n=o.attributes.normal;for(let i=0;i<p.count;i++)p.setX(i,-p.getX(i));for(let i=0;i<p.count;i+=3)for(const a of[p,c,n])for(let k=0;k<3;k++){const t=a.array[(i+1)*3+k];a.array[(i+1)*3+k]=a.array[(i+2)*3+k];a.array[(i+2)*3+k]=t}return o};
const spot=(k,r)=>{const[a,b,c]=pos(k,k?.6:.6,k?.5:.42);return put(ball(r,.007,r*.85,12,6),a,b+.006,c)};
export default k=>{const R=rng(3),m=k.model('day_moth',{height:.3,pack:'day'}).bone('Root',null,[0,0,0]).bone('ForeR','Root',[.03,.02,-.06]).bone('ForeL','Root',[-.03,.02,-.06]).bone('HindR','Root',[.02,.01,.04]).bone('HindL','Root',[-.02,.01,.04]);
 const o={ao:false,shadow:false,mat:'Fabric'};
 const fur=[];for(let i=0;i<90;i++){const a=R()*2*PI,z=R.r(-.13,.02),r=.075*sqrt(max(.05,1-((z+.055)/.1)**2));fur.push({pts:[[cos(a)*r*.7,sin(a)*r*.7,z],[cos(a)*r*1.25,sin(a)*r*1.25,z+.03],[cos(a)*r*1.4,sin(a)*r*1.4,z+.075]],r:.006,c:R.r(.65,1)})}
 const ring=(x,y,z)=>.7+.3*sin(z*95);
 m.piece('body','Root',merge(ball(.07,.065,.09,14,10).translate(0,0,-.055),shade(limb([[0,0,.0],[0,-.01,.12],[0,-.03,.27]],t=>.06*(1-t**2.4*.85),12,10),ring),ball(.045,.042,.045,12,8).translate(0,.005,-.155),strands(fur,2,3)),{...o,color:'#c98f55'});
 m.piece('eyes','Root',merge(ball(.02,.02,.02,8,6).translate(.034,.008,-.17),ball(.02,.02,.02,8,6).translate(-.034,.008,-.17)),{...o,mat:'SmoothPlastic',color:'#1a120c',refl:.2});
 const horn=[];for(const s of[-1,1]){const at=t=>[s*(.018+.11*t),.03+.07*t-.03*t*t,-.18-.1*t];horn.push({pts:[at(0),at(.5),at(1)],r:.007,c:.9});for(let i=1;i<9;i++){const t=i/9,p=at(t),l=.045*sin(t*PI)+.01;for(const q of[-1,1])horn.push({pts:[p,[p[0]+q*l*.7,p[1]+.004,p[2]-l*.55]],r:.0035,c:.8})}}
 m.piece('horns','Root',strands(horn,2,3),{...o,color:'#e0b070'});
 const F=wing(0),H=wing(1);
 m.piece('fore_r','ForeR',F,{...o,color:'#e2a860'});m.piece('fore_l','ForeL',flip(F),{...o,color:'#e2a860'});m.piece('hind_r','HindR',H,{...o,color:'#f0cd94'});m.piece('hind_l','HindL',flip(H),{...o,color:'#f0cd94'});
 for(const[id,b,q,r]of[['spot_fr','ForeR',0,.05],['spot_hr','HindR',1,.045]]){const g=spot(q,r);m.piece(id,b,g,{...o,mat:'Neon',color:'#ffc668'});const h=g.clone();h.scale(-1,1,1);m.piece(id.replace(/r$/,'l'),b.replace(/R$/,'L'),spot(q,r).translate(-2*pos(q,.6,q?.5:.42)[0],0,0),{...o,mat:'Neon',color:'#ffc668'})}
 return m};
