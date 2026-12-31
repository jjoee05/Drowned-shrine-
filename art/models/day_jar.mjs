// THE SAVINGS JAR (owner: day): old green bottle glass, a linen cap tied with string, a paper tag, and as many coins in it as we have of what the next thing costs (client/DayJar shows tier_0 .. tier_9).
// Origin = the middle of its foot. 0.62 wide, 0.92 high. No pictures and no writing: the tag is blank but for a drawn wand.
import {T,surf,put,ball,limb,shade,merge,deform,rbox,tube,cyl,lathe,sin,cos,PI,abs,min,max,sqrt,exp,ss,lerp,rng,strands} from '../lib/kit.mjs';
export default k=>{const out=[];const m=k.model('day_jar',{height:.92,pack:'day'}).bone('Root',null,[0,0,0]).bone('Cap','Root',[0,.80,0]);
 // glass: thick at the foot, a shoulder, a lip; blown, so it is never quite round
 const P=[[.0,.012],[.20,.0],[.275,.012],[.300,.05],[.306,.14],[.302,.34],[.306,.52],[.292,.62],[.246,.69],[.222,.725],[.226,.755],[.246,.772],[.248,.795],[.226,.806]];
 const at=(P,v)=>{const f=v*(P.length-1),i=min(P.length-2,Math.floor(f)),t=f-i,a=P[i],b=P[i+1],p=P[max(0,i-1)],q=P[min(P.length-1,i+2)];const c=j=>.5*((2*a[j])+(-p[j]+b[j])*t+(2*p[j]-5*a[j]+4*b[j]-q[j])*t*t+(-p[j]+3*a[j]-3*b[j]+q[j])*t*t*t);return[max(0,c(0)),c(1)]};
 const wall=(s,out)=>surf((u,v)=>{const[r,y]=at(P,v),a=(out?-1:1)*u*2*PI,w=1+.012*sin(a*2+y*5)+.006*sin(a*5+y*11);return[cos(a)*max(0,r-s)*w,y+(s&&v<.2?.03:0),sin(a)*max(0,r-s)*w]},34,34,true);
 m.piece('glass','Root',shade(wall(0,true),(x,y,z)=>.75+.25*ss(0,.2,y)),{mat:'Glass',color:'#9db8a2',trans:.62,ao:false,shadow:false,refl:.08});
 // seeds and a mould seam: two thin threads of light in the glass
 const rim=[];for(let i=0;i<=30;i++){const a=i/30*2*PI;rim.push([cos(a)*.247,.785,sin(a)*.247])}m.piece('lip','Root',tube(rim,.012,40,6),{mat:'Glass',color:'#c6dac8',trans:.35,ao:false,shadow:false,refl:.1});
 // coins, ten layers of about ten; each lies as it fell
 const R=rng(11);const coin=(r,h)=>merge(lathe([[0,-h],[r*.88,-h],[r,-h*1.05],[r,h*1.05],[r*.9,h*1.25],[0,h]],11));
 for(let l=0;l<10;l++){const g=[];const n=l==0?11:12;for(let i=0;i<n;i++){const big=R()>.35,r=big?.082:.066,a=i/n*2*PI*1.0+R()*.7,d=i<3?.06*R()+.03:.165+.05*R();const y=.052+l*.066+.030*R();g.push(put(shade(coin(r,.0085),(x,yy,z)=>{const e=sqrt(x*x+z*z)/r;return(.72+.28*(.5+.5*sin(x*160)*sin(z*160))*(e<.8?1:0)+.2*(e>.88?1:0))*(.75+.25*((i*7+l*3)%5)/4)}),cos(a)*min(d,.285-r),y,sin(a)*min(d,.285-r),(R()-.5)*1.0,R()*6,(R()-.5)*1.0))}
  m.piece('tier_'+l,'Root',merge(...g),{mat:'Metal',color:l%3==1?'#b8893c':l%3==2?'#a9743a':'#c39a4b',refl:.10,shadow:false})}
 // the cap: a round of linen pushed down over the lip and tied; it lifts when a coin goes in
 const cap=surf((u,v)=>{const a=u*2*PI,p=sin(a*11)*.5+.5*sin(a*7+1);if(v<.45){const r=v/.45*.236;return[cos(a)*r,.020+.012*(1-(v/.45)**2)+.003*sin(r*60+a*3),sin(a)*r]}const t=(v-.45)/.55,r=.236+.022*ss(0,.3,t)-.018*exp(-(((t-.42)/.14)**2))+.055*ss(.5,1,t)*(1+.55*p);return[cos(a)*r,.020-.15*t+.010*p*t,sin(a)*r]},84,18,true);
 m.piece('cap','Cap',shade(cap,(x,y,z)=>{const a=Math.atan2(z,x);return(.80+.2*sin(a*11)*ss(.02,-.12,y))*(.96+.04*sin(x*220)*sin(z*220))}).translate(0,.80,0),{mat:'Fabric',color:'#cbbb98',ao:false,shadow:true});
 const under=surf((u,v)=>{const a=-u*2*PI,p=sin(a*11)*.5+.5*sin(a*7+1),t=v,r=.232+.022*ss(0,.3,t)-.018*exp(-(((t-.42)/.14)**2))+.055*ss(.5,1,t)*(1+.55*p);return[cos(a)*r,.018-.15*t+.010*p*t,sin(a)*r]},84,10,true);
 m.piece('cap_in','Cap',shade(under,()=>.6).translate(0,.80,0),{mat:'Fabric',color:'#a99a7a',ao:false,shadow:false});
 const st=[];for(let w=0;w<3;w++){const q=[];for(let i=0;i<=40;i++){const a=i/40*2*PI;q.push([cos(a)*.249,-.043-.010*w+.003*sin(a*3+w),sin(a)*.249])}st.push(tube(q,.0065,44,5))}
 st.push(tube([[.0,-.05,.25],[.05,-.03,.29],[.09,-.07,.30],[.04,-.10,.285],[.0,-.055,.262]],.0065,18,5),tube([[.0,-.05,.25],[-.05,-.02,.29],[-.09,-.06,.30],[-.05,-.10,.285],[.0,-.055,.262]],.0065,18,5),tube([[.0,-.05,.26],[.03,-.14,.30],[.02,-.24,.315]],.0055,10,5));
 m.piece('twine','Cap',merge(...st).translate(0,.80,0),{mat:'Fabric',color:'#7d6344',ao:false});
 // the tag
 const tag=surf((u,v)=>{const x=.02+(u-.5)*.17,y=-.24-.24*v;return[x+.01*v,y,.322+.012*sin(u*3)+.02*v*v]},8,10);const tag2=surf((u,v)=>{const x=.02-(u-.5)*.17,y=-.24-.24*v;return[x+.01*v,y,.319+.012*sin((1-u)*3)+.02*v*v]},8,10);
 m.piece('tag','Cap',shade(merge(tag,tag2),(x,y,z)=>.82+.12*sin(x*40+y*30)+.06*sin(x*170)).translate(0,.80,0),{mat:'Fabric',color:'#d9c69c',ao:false,shadow:false});
 m.piece('ink','Cap',merge(tube([[-.035,-.42,.338],[.01,-.36,.334],[.06,-.29,.327]],.004,8,4),...[0,1,2,3].map(i=>{const a=i*PI/4;return tube([[.062-cos(a)*.018,-.285-sin(a)*.018,.328],[.062+cos(a)*.018,-.285+sin(a)*.018,.328]],.0025,3,3)})).translate(0,.80,0),{mat:'SmoothPlastic',color:'#3a2a20',ao:false,shadow:false});
 return m};
