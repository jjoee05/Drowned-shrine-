// THE STRAW MAN by the shop, to try a wand on. Owner: hands. Two sacks, a dead man's waistcoat, a hat nobody would steal. 6.6 high, foot at the origin, front = -Z
// Bones: Root > Post > Body > Head > Hat; Arms (the crossbar, turns about the post) > Mitt (a wooden spoon tied to its right end: what he hits with)
import {photo} from './_real.mjs';import {noise} from './_nature.mjs';
export default k=>{const{V,rng,limb,merge,shade,lerp,ss,sin,cos,PI,abs,max,min,exp,surf,put,ball,tube,strands,cyl}=k,TAU=2*PI,R=rng(31);
 const m=k.model('straw_man',{height:6.6,pack:'strawman'}).bone('Root',null,[0,0,0]).bone('Post','Root',[0,.1,0]).bone('Body','Post',[0,2.5,0]).bone('Arms','Post',[0,4.15,.06]).bone('Mitt','Arms',[2.15,4.2,.0]).bone('Head','Body',[0,4.75,-.03]).bone('Hat','Head',[0,5.75,0]);
 // a sack: (height, radius) with lumps where the straw has settled and tucks where it is tied
 const cr=(p,q,j)=>{const i=min(p.length-2,Math.floor(q)),f=q-i,g=n=>p[Math.max(0,min(p.length-1,n))][j],a=g(i-1),b=g(i),c=g(i+1),d=g(i+2);return b+.5*f*(c-a+f*(2*a-5*b+4*c-d+f*(3*(b-c)+d-a)))};
 // where the cloth is at (angle, height): straw lumps, sharp gathers running away from every rope, soft rolls where it hangs over the lower one
 const cloth=(prof,o)=>{const n=prof.length-1,top=prof[n][0],hq=y=>{let a=0,b=n;for(let i=0;i<22;i++){const c=(a+b)/2;cr(prof,c,0)<y?a=c:b=c}return a};
  const fold=(a,y)=>{let f=0;for(const[t,w,k]of o.ties){const g=exp(-abs(y-t)/w),s=1-abs(sin(a*k*.5+1.7*noise(cos(a)*1.6+t,y*1.3,sin(a)*1.6)+t));f=max(f,g*s**2.2)}
    const roll=o.roll?o.roll(y)*(1-abs(sin(y*8.5+1.6*sin(a+1)+2.2*noise(cos(a)*1.4,y,sin(a)*1.4))))**3:0;return min(1,f+roll*.8)};
  const rad=(a,y,q=hq(y),flat=0)=>cr(prof,q,1)*(1+o.lump*noise(cos(a)*2.2+o.seed,y*2.1,sin(a)*2.2)+(flat?0:.035*noise(cos(a)*7,y*6,sin(a)*7+o.seed)-o.deep*fold(a,y)));
  const at=(a,y,off=0,q)=>{const r=rad(a,y,q)+off;return[cos(a)*r,y,sin(a)*r*o.sz]};
  return{fold,rad,at,skin:(nu,nv)=>surf((u,v)=>{const q=v*n;return at((1-u)*TAU,cr(prof,q,0),0,q)},nu,nv,true),
   dirt:(x,y,z)=>{const a=Math.atan2(z/o.sz,x);return 1.12-.62*fold(a,y)+.16*noise(x*3,y*3,z*3)-.3*ss(.25,.62,noise(x*2.1+o.seed,y*.8,z*2.1))-.22*ss(.62,.95,sin(a*9+3*noise(x*2,1,z*2)))*ss(.2,.6,noise(x*3+4,y*.5,z*3))}}};
 // a line of big stitches across a seam; a patch with its edge turned and sewn by somebody in a hurry
 const stitch=(c,pts,n,len,w=.013,off=.016)=>{const l=[];for(let i=0;i<n;i++){const t=(i+.5+R.r(-.18,.18))/n*(pts.length-1),j=min(pts.length-2,Math.floor(t)),f=t-j,A=pts[j],B=pts[j+1],a=lerp(A[0],B[0],f),y=lerp(A[1],B[1],f),dx=(B[0]-A[0])*.6,dy=B[1]-A[1],d=Math.hypot(dx,dy)||1,k=len*R.r(.7,1.25)/2,sl=R.r(-.4,.4)*k,ea=(-dy/d*k+dx/d*sl)/.6,ey=dx/d*k+dy/d*sl;
   l.push(limb([c.at(a-ea,y-ey,off-.02),c.at(a,y,off+w),c.at(a+ea,y+ey,off-.02)],()=>w,2,4))}return merge(...l)};
 const patch=(c,a0,y0,wa,h,rot,off=.02)=>{const f=(u,v)=>{const e=.06,x=(u-.5)*wa*(1+e*sin(v*7+a0)),y=(v-.5)*h*(1+e*sin(u*6+y0));return[a0+x*cos(rot)-y*sin(rot)/.6,y0+x*sin(rot)*.6+y*cos(rot)]};
   const g=surf((u,v)=>{const[a,y]=f(1-u,v),ed=min(u,1-u,v,1-v);return c.at(a,y,ed<.001?-.02:off+.012*sin(u*9)*sin(v*8))},14,12);
   const pts=[];for(const[u,v]of[[.06,.06],[.5,.05],[.94,.06],[.95,.5],[.94,.94],[.5,.95],[.06,.94],[.05,.5],[.06,.06]])pts.push(f(1-u,v));return[g,stitch(c,pts,22,.075,.011,off+.012)]};
 const jute=(g,o=1.1)=>photo(g,'jute',o);
 // the post: a fence stake, driven in, split at the top by the mallet
 m.piece('post','Post',photo(shade(limb([[.05,-.5,.05],[.02,.9,.03],[-.03,2.3,.04],[0,3.9,.03],[.02,4.7,.02]],t=>.15-.02*t+.012*sin(t*31),16,12),(x,y,z)=>.72+.3*ss(0,1.2,y)),'wood',1.4),{color:'#8d7355',mat:'Wood',skin:'wood',shape:'Cylinder',shadow:true,ao:false});
 const stones=[];for(let i=0;i<9;i++){const a=i/9*TAU+R()*.5,r=R.r(.27,.42),g=ball(R.r(.13,.24),R.r(.09,.16),R.r(.12,.2),9,7);stones.push(put(k.deform?k.deform(g,(x,y,z)=>[x*(1+.25*noise(x*9+i,y*9,z*9)),y,z*(1+.2*noise(z*9,i,x*9))]):g,cos(a)*r,.05,sin(a)*r,R()*.5,R()*6,R()*.5))}
 m.piece('stones','Root',photo(merge(...stones),'stone',1),{color:'#8c8880',mat:'Slate',skin:'stone',shape:'Block',shadow:false,ao:false});
 // the body, and the waistcoat over it
 const bodyP=[[2.02,.12],[2.12,.34],[2.45,.62],[2.95,.72],[3.5,.66],[4.05,.6],[4.42,.44],[4.62,.2],[4.78,.17]];
 const B=cloth(bodyP,{lump:.12,seed:2,sz:.86,deep:.2,ties:[[2.1,.3,13],[4.6,.24,15]],roll:y=>exp(-(((y-2.62)/.32)**2))});
 m.piece('body','Body',jute(shade(B.skin(56,38),B.dirt),3.1),{color:'#efe6d0',mat:'Fabric',skin:'jute',shape:'Cylinder',shadow:true,ao:false});
 const open=y=>.36+.1*ss(3.9,4.3,y)+.12*ss(3.1,2.7,y),hem=a=>2.76+.1*abs(cos(a*.5+.8))+.03*sin(a*5),vr=(a,y)=>B.rad(a,y,undefined,1)+.045+.1*ss(3.5,2.7,y)**2+(.022+.03*ss(3.6,2.7,y))*sin(a*9+2.4*noise(cos(a)*2,y*1.6,sin(a)*2))+.02*noise(a*5,y*7,3);
 const VA=(u,y)=>lerp(PI*1.5-open(y),-PI*.5+open(y),u),vp=(u,v,off=0)=>{const a1=lerp(PI*1.4,-PI*.4,u),y=lerp(hem(a1),4.3,v),a=VA(u,y),r=vr(a,y)+off;return[cos(a)*r,y,sin(a)*r*.88]},vest=surf(vp,60,16);
 m.piece('vest','Body',photo(shade(vest,(x,y,z)=>{const a=Math.atan2(z/.88,x);return .85+.4*sin(a*9+2.4*noise(cos(a)*2,y*1.6,sin(a)*2))+.35*noise(x*6,y*4,z*6)-.35*ss(2.98,2.78,y)}),'wool',1.5),{color:'#7d5560',mat:'Fabric',skin:'wool',shape:'Cylinder',shadow:false,ao:false});
 const edge=(f,n)=>{const p=[];for(let i=0;i<=n;i++)p.push(f(i/n));return limb(p,()=>.028,n,5)};
 m.piece('binding','Body',merge(edge(t=>vp(t,.0,.0),40),edge(t=>vp(0,t),14),edge(t=>vp(1,t),14),edge(t=>vp(t,1),36),edge(t=>vp(.2+.07*t,.36+.02*t,.012),4)),{color:'#3f2a2c',mat:'Fabric',shape:'Block',shadow:false,ao:false});
 // how far forward the front of him is at (x, y): sack, or waistcoat where there is waistcoat
 const front=(x,y)=>{let a=-PI/2;for(let i=0;i<5;i++)a=-PI/2+Math.asin(max(-.98,min(.98,x/B.rad(a,y))));const on=y>2.8&&y<4.28&&abs(a+PI/2)>open(y)-.02;return min(B.at(a,y)[2],on?sin(a)*vr(a,y)*.88:9)};
 // a target, chalked on by somebody with a string and a nail; and what has happened to it
 const ringAt=(r,w)=>{const p=[];for(let i=0;i<=60;i++){const a=i/60*TAU,x=cos(a)*r,y=3.36+sin(a)*r+.006*sin(a*5);p.push([x,y,front(x,y)-.004])}return limb(p,t=>w*(1+.35*sin(t*47)),60,4)};
 m.piece('chalk','Body',shade(merge(ringAt(.42,.021),ringAt(.25,.018),ringAt(.085,.013)),(x,y)=>.7+.5*noise(x*30,y*30,2)),{color:'#efe8d8',mat:'SmoothPlastic',shape:'Cylinder',shadow:false,ao:false});
 const scars=[];for(const[x,y,r]of[[.2,3.72,.075],[-.24,3.1,.1],[.33,3.02,.055],[-.12,3.62,.05]]){const z=front(x,y)-.004;scars.push(put(ball(r,r*.85,.02,12,8),x,y,z,0,0,R()*3))}
 m.piece('scorch','Body',merge(...scars),{color:'#1d1410',mat:'Fabric',shape:'Ball',shadow:false,ao:false});
 // buttons, one of them a coin
 const bt=[];for(const[x,y]of[[.36,3.86],[-.37,3.82],[.42,2.98]]){const z=front(x,y)-.02;bt.push(put(cyl(.05,.05,.03,14),x,y,z,PI/2,0,0))}m.piece('buttons','Body',merge(...bt),{color:'#c2933c',mat:'Metal',shape:'Cylinder',shadow:false});
 // seams, patches, and where the seam has given up
 const seam=[];{const f=[];for(let i=0;i<=8;i++)f.push([-PI/2+.07*sin(i),lerp(2.2,2.9,i/8)]);seam.push(stitch(B,f,11,.13));const g=[];for(let i=0;i<=5;i++)g.push([-PI/2-.05*i/5,lerp(3.86,4.42,i/5)]);seam.push(stitch(B,g,8,.12));for(const s of[.15,PI-.15]){const h=[];for(let i=0;i<=4;i++)h.push([s,lerp(2.18,2.7,i/4)]);seam.push(stitch(B,h,7,.12))}}
 const[p1,s1]=patch(B,-PI/2-.62,2.52,.62,.36,.12),[p2,s2]=patch(B,-PI/2+1.05,2.46,.5,.3,-.2),[p3,s3]=patch(B,PI/2+.3,2.5,.6,.34,.08);
 m.piece('patch','Body',photo(shade(merge(p1,p3),(x,y,z)=>.9+.4*noise(x*7,y*7,z*7)),'canvas',1.2),{color:'#7f93a0',mat:'Fabric',skin:'canvas',shape:'Block',shadow:false,ao:false});
 m.piece('patch2','Body',photo(shade(p2,(x,y,z)=>.9+.4*noise(x*7,y*7,z*7)),'wool',1.2),{color:'#a8874a',mat:'Fabric',skin:'wool',shape:'Block',shadow:false,ao:false});
 m.piece('stitches','Body',merge(...seam,s1,s2,s3),{color:'#2b2018',mat:'Fabric',shape:'Block',shadow:false,ao:false});
 // the crossbar, sleeves of sacking, rope where it is lashed
 m.piece('bar','Arms',photo(limb([[-2.0,4.1,.1],[-1,4.2,.08],[0,4.17,.12],[1.1,4.22,.07],[2.25,4.19,.02]],t=>.085+.008*sin(t*40),18,10),'wood',1.2),{color:'#7c6246',mat:'Wood',skin:'wood',shape:'Cylinder',shadow:true,ao:false});
 const sf=(a,x)=>{const c=(t,w,k)=>exp(-abs(abs(x)-t)/w)*(1-abs(sin(a*k+2*noise(cos(a)*2,x*2,sin(a)*2))))**2;return min(1,c(1.68,.2,4)+c(.5,.25,3)+.75*exp(-(((abs(x)-1.05)/.3)**2))*(1-abs(sin(x*13+2*sin(a)+x)))**3)};
 const sleeve=s=>surf((u,v)=>{const a=(s>0?u:1-u)*TAU,x=s*lerp(.42,1.72,v),r=(.29-.05*v+.045*sin(v*7+s))*(1+.2*noise(cos(a)*2,x*3,sin(a)*2+s)-.3*sf(a,x))*(v>.94?.72+4*(1-v):1);return[x,4.17+cos(a)*r-.09*sin(v*PI)*(cos(a)<0?1.5:.6),.08+sin(a)*r*.9]},30,24,true);
 m.piece('sleeves','Arms',jute(shade(merge(sleeve(1),sleeve(-1)),(x,y,z)=>1.1-.6*sf(Math.atan2(z-.08,y-4.13),x)+.2*noise(x*3,y*3,z*3)-.25*ss(.25,.6,noise(x*2,y*2+5,z*2))),3.1),{color:'#e6dcc4',mat:'Fabric',skin:'jute',shape:'Cylinder',shadow:true,ao:false});
 m.piece('cuffs','Arms',photo(merge(...[1,-1].flatMap(s=>[0,1,2].map(j=>{const p=[];for(let i=0;i<=16;i++){const a=i/16*TAU;p.push([s*(1.6+.035*j)+.012*sin(a+j),4.15+cos(a)*.2,.08+sin(a)*.18])}return limb(p,()=>.023,16,4)}))),'jute',1.6),{color:'#e8dcc0',mat:'Fabric',skin:'jute',shape:'Block',shadow:false,ao:false});
 // straw: bursts out of the cuffs, the neck, the hem, one split seam
 const straw=(list)=>{const l=[];for(const[c,d,n,len,sp]of list)for(let i=0;i<n;i++){const j=()=>R.r(-1,1)*sp,q=[c[0]+j()*.25,c[1]+j()*.25,c[2]+j()*.25],L=len*R.r(.55,1.2),e=[d[0]+j()*.8,d[1]+j()*.8,d[2]+j()*.8],w=R.r(-.25,.25);l.push({pts:[q,[q[0]+e[0]*L*.5,q[1]+e[1]*L*.5,q[2]+e[2]*L*.5],[q[0]+e[0]*L+w*.2,q[1]+e[1]*L-.12*L,q[2]+e[2]*L+w*.2]],r:.02,c:R.r(.65,1.15)})}return strands(l,3,3)};
 const so={color:'#d9b45c',mat:'Fabric',shape:'Block',shadow:false,ao:false};
 m.piece('straw_arms','Arms',straw([[[1.74,4.17,.07],[1,-.05,0],30,.6,.55],[[-1.74,4.12,.08],[-1,-.1,0],34,.65,.55]]),so);
 m.piece('straw_body','Body',straw([[[0,4.7,-.05],[0,.12,-.5],36,.5,1],[[0,2.08,0],[0,-1,0],46,.62,.95],[[-.72,2.62,-.2],[-.9,.1,-.5],20,.34,.5],[[.02,3.0,-.62],[.1,-.5,-1],11,.24,.6],[[.56,4.2,-.14],[.5,.7,-.5],13,.3,.7],[[-.56,4.2,-.14],[-.5,.7,-.5],15,.3,.7],[[.3,4.3,.4],[.2,.6,.8],12,.3,.8]]),so);
 const coil=(y0,y1,r,n,cx=0,cz=.03,sq=1)=>{const p=[];for(let i=0;i<=n*14;i++){const a=i/14*TAU;p.push([cx+cos(a)*r,lerp(y0,y1,i/(n*14)),cz+sin(a)*r*sq])}return limb(p,()=>.032,n*16,6)};
 const knot=(x,y,z)=>merge(limb([[x,y,z],[x+.09,y-.12,z-.05],[x+.07,y-.34,z-.04]],()=>.024,8,5),limb([[x,y,z],[x-.07,y-.1,z-.06],[x-.12,y-.28,z-.03]],()=>.024,8,5),put(ball(.055,.05,.05,8,6),x,y,z));
 m.piece('rope','Body',photo(merge(coil(4.55,4.72,.235,4,0,0,.9),knot(.05,4.62,-.23),coil(2.1,2.2,.36,2,0,0,.86),knot(-.1,2.16,-.32)),'jute',1.6),{color:'#e8dcc0',mat:'Fabric',skin:'jute',shape:'Block',shadow:false,ao:false});
 // the head: a smaller sack, a face in tar and thread. He is trying to be brave
 const headP=[[4.7,.17],[4.8,.32],[4.98,.5],[5.25,.56],[5.6,.5],[5.88,.36],[5.98,.05]],H=cloth(headP,{lump:.1,seed:9,sz:.95,deep:.2,ties:[[4.76,.17,13]],roll:y=>.7*exp(-(((y-4.98)/.13)**2))});
 m.piece('head','Head',jute(shade(H.skin(48,30),H.dirt),2.7),{color:'#f4ecd8',mat:'Fabric',skin:'jute',shape:'Ball',shadow:true,ao:false});
 const[p4,s4]=patch(H,-PI/2+.72,5.12,.5,.26,.2,.016);m.piece('patch_head','Head',photo(shade(p4,(x,y,z)=>.9+.4*noise(x*7,y*7,z*7)),'wool',1.2),{color:'#8c4a42',mat:'Fabric',skin:'wool',shape:'Block',shadow:false,ao:false});
 const hs=[];for(let i=0;i<=5;i++)hs.push([-PI/2-.98+.06*sin(i*2),lerp(4.86,5.62,i/5)]);m.piece('stitches_head','Head',merge(s4,stitch(H,hs,10,.11)),{color:'#2b2018',mat:'Fabric',shape:'Block',shadow:false,ao:false});
 // a parsnip for a nose
 m.piece('nose','Head',shade(limb([[0,5.3,-.44],[.01,5.29,-.6],[.03,5.25,-.74],[.05,5.23,-.84]],t=>.082*(1-t*.86)*(1+.07*sin(t*34)),14,12),(x,y,z)=>.8+.3*noise(x*20,y*20,z*30)),{color:'#b58d5e',mat:'SmoothPlastic',shape:'Cylinder',shadow:false,ao:false});
 const fz=(x,y)=>{let a=-PI/2;for(let i=0;i<5;i++)a=-PI/2+Math.asin(max(-.98,min(.98,x/H.rad(a,y))));return H.at(a,y)[2]-.012};
 const thread=(p,w=.017)=>limb(p.map(([x,y])=>[x,y,fz(x,y)]),()=>w,p.length*5,5);const cross=(x,y,s)=>merge(thread([[x-s,y+s],[x,y],[x+s,y-s]],.024),thread([[x+s,y+s],[x,y],[x-s,y-s]],.024));
 const mouth=[];for(let i=0;i<=8;i++){const x=lerp(-.25,.25,i/8);mouth.push([x,5.08+.035*sin(i*1.9)+.05*(x/.25)**2])}const st=[thread(mouth,.02)];for(let i=1;i<8;i++){const[x,y]=mouth[i];st.push(thread([[x-.01,y+.055],[x+.008,y],[x+.012,y-.05]],.013))}
 m.piece('face','Head',merge(cross(-.19,5.42,.075),...st,thread([[-.32,5.6],[-.2,5.63],[-.09,5.585]],.022),thread([[.3,5.68],[.2,5.67],[.08,5.6]],.022)),{color:'#21160f',mat:'Fabric',shape:'Block',shadow:false,ao:false});
 m.piece('eye','Head',put(cyl(.088,.088,.035,18),.19,5.42,fz(.19,5.42)-.005,PI/2,0,0),{color:'#b9863a',mat:'Metal',shape:'Cylinder',shadow:false}); // the other eye is a button
 // the hat: leans, has been sat on, a moth has been at the brim
 const brim=surf((u,v)=>{const a=(1-u)*TAU,b=v<.5?v*2:2-v*2,r=lerp(.44,.92+.05*sin(a*3+1)-.12*exp(-(((a-4.4)/.22)**2)),b),y=5.72+.11*sin(a*2+.6)*b*b-.08*b*b+(v<.5?.014:-.014);return[cos(a)*r,y,sin(a)*r]},52,12,true);
 const crown=surf((u,v)=>{const a=(1-u)*TAU,t=v,r=t<.78?lerp(.475,.33,t/.78):lerp(.33,.0,(t-.78)/.22),y=5.7+(t<.78?t/.78*.72:.72-.05*sin((t-.78)/.22*PI*.5)),d=.1*exp(-(((a-5)/.7)**2))*ss(.15,.7,t);return[cos(a)*r*(1-d)+.16*t*t,y-.12*d*4*t,sin(a)*r*(1-d)]},40,18,true);
 m.piece('hat','Hat',photo(shade(merge(brim,crown),(x,y,z)=>.75+.25*ss(5.6,6.3,y)+.3*noise(x*4,y*4,z*4)),'wool',1),{color:'#4c4034',mat:'Fabric',skin:'wool',shape:'Cylinder',shadow:true,ao:false});
 m.piece('band','Hat',photo(coil(5.78,5.84,.478,1,.01,0),'jute',.5),{color:'#8c1f2a',mat:'Fabric',shape:'Cylinder',shadow:false,ao:false});
 m.piece('straw_head','Head',straw([[[.42,5.62,.0],[.8,-.6,-.2],13,.46,.45],[[-.42,5.62,.0],[-.8,-.6,-.2],12,.44,.45],[[0,5.66,.4],[0,-.7,.8],12,.42,.5]]),so);
 // the spoon he hits with: from a very large pot
 m.piece('spoon','Mitt',photo(shade(merge(limb([[1.55,4.36,-.02],[2.3,4.3,-.03],[3.0,4.27,-.05]],t=>.062-.01*t,14,8),put(ball(.34,.26,.1,18,12),3.26,4.26,-.06)),(x,y,z)=>.8+.25*noise(x*4,y*9,z*4)),'beam',1),{color:'#9a7142',mat:'Wood',skin:'beam',shape:'Block',shadow:true,ao:false});
 m.piece('lash','Mitt',photo((()=>{const p=[];for(let i=0;i<=70;i++){const a=i/14*TAU;p.push([lerp(1.95,2.2,i/70),4.27+cos(a)*.15,.0+sin(a)*.115])}return limb(p,()=>.028,80,5)})(),'jute',1.6),{color:'#e8dcc0',mat:'Fabric',skin:'jute',shape:'Block',shadow:false,ao:false});
 return m}
