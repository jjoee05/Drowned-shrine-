// THE STRAW MAN by the shop, to try a wand on. Owner: hands. Two sacks, a dead man's waistcoat, a hat nobody would steal. 6.6 high, foot at the origin, front = -Z
// Bones: Root > Post > Body > Head > Hat; Arms (the crossbar, turns about the post) > Mitt (a wooden spoon tied to its right end: what he hits with)
import {photo} from './_real.mjs';import {noise} from './_nature.mjs';
export default k=>{const{V,rng,limb,merge,shade,lerp,ss,sin,cos,PI,abs,max,min,exp,surf,put,ball,tube,strands,cyl}=k,TAU=2*PI,R=rng(31);
 const m=k.model('straw_man',{height:6.6,pack:'strawman'}).bone('Root',null,[0,0,0]).bone('Post','Root',[0,.1,0]).bone('Body','Post',[0,2.5,0]).bone('Arms','Post',[0,4.15,.06]).bone('Mitt','Arms',[2.15,4.2,.0]).bone('Head','Body',[0,4.75,-.03]).bone('Hat','Head',[0,5.75,0]);
 // a sack: (height, radius) with lumps where the straw has settled and tucks where it is tied
 const cr=(p,q,j)=>{const i=min(p.length-2,Math.floor(q)),f=q-i,g=n=>p[Math.max(0,min(p.length-1,n))][j],a=g(i-1),b=g(i),c=g(i+1),d=g(i+2);return b+.5*f*(c-a+f*(2*a-5*b+4*c-d+f*(3*(b-c)+d-a)))};
 const sack=(prof,nu,nv,lump,seed,sz=.86)=>surf((u,v)=>{const a=(1-u)*TAU,q=v*(prof.length-1),y=cr(prof,q,0);let r=cr(prof,q,1);const tie=min(1,exp(-(((r-.2)/.12)**2)));
   r*=1+lump*noise(cos(a)*2.2+seed,y*2.1,sin(a)*2.2)+.05*noise(cos(a)*6,y*5,sin(a)*6+seed)+.09*tie*sin(a*11+seed);return[cos(a)*r,y,sin(a)*r*sz]},nu,nv,true);
 const jute=(g,o=1.1)=>photo(g,'jute',o);
 // the post: a fence stake, driven in, split at the top by the mallet
 m.piece('post','Post',photo(shade(limb([[.05,-.5,.05],[.02,.9,.03],[-.03,2.3,.04],[0,3.9,.03],[.02,4.7,.02]],t=>.15-.02*t+.012*sin(t*31),16,12),(x,y,z)=>.72+.3*ss(0,1.2,y)),'wood',1.4),{color:'#8d7355',mat:'Wood',skin:'wood',shape:'Cylinder',shadow:true,ao:false});
 const stones=[];for(let i=0;i<9;i++){const a=i/9*TAU+R()*.5,r=R.r(.27,.42),g=ball(R.r(.13,.24),R.r(.09,.16),R.r(.12,.2),9,7);stones.push(put(k.deform?k.deform(g,(x,y,z)=>[x*(1+.25*noise(x*9+i,y*9,z*9)),y,z*(1+.2*noise(z*9,i,x*9))]):g,cos(a)*r,.05,sin(a)*r,R()*.5,R()*6,R()*.5))}
 m.piece('stones','Root',photo(merge(...stones),'stone',1),{color:'#8c8880',mat:'Slate',skin:'stone',shape:'Block',shadow:false,ao:false});
 // the body, and the waistcoat over it
 const bodyP=[[2.02,.12],[2.12,.34],[2.45,.62],[2.95,.72],[3.5,.66],[4.05,.6],[4.42,.44],[4.62,.2],[4.78,.17]];
 m.piece('body','Body',jute(shade(sack(bodyP,40,34,.13,2),(x,y,z)=>.62+.42*ss(2.1,3.2,y)+.25*noise(x*4,y*4,z*4)-.25*ss(4.35,4.75,y))),{color:'#d6c296',mat:'Fabric',skin:'jute',shape:'Cylinder',shadow:true,ao:false});
 const vest=surf((u,v)=>{const a0=lerp(PI*1.5-.2-.12*v,-PI*.5+.2+.12*v,u),a=a0,y=lerp(2.62+.13*abs(cos(a*.5+.8)),4.28,v),q=(y-2.02)/2.76*8,i=min(7,Math.max(0,Math.floor(bodyP.findIndex((p,j)=>j<8&&y>=p[0]&&y<=bodyP[j+1][0]))));const p=bodyP[i],n=bodyP[i+1],r0=lerp(p[1],n[1],ss(0,1,(y-p[0])/(n[0]-p[0]))),flare=.05+.1*(1-v)**3,hole=.0,r=r0*(1+.1*noise(cos(a)*2.2+2,y*2.1,sin(a)*2.2))+flare+.02*sin(a*7+y*3)*(1-v);return[cos(a)*r,y,sin(a)*r*.88]},54,16);
 m.piece('vest','Body',photo(shade(vest,(x,y,z)=>.7+.3*ss(2.6,3.6,y)+.3*noise(x*5,y*3,z*5)),'wool',1.1),{color:'#7a4656',mat:'Fabric',skin:'wool',shape:'Cylinder',shadow:false,ao:false});
 // a target, chalked on by somebody with a string and a nail; and what has happened to it
 const ringAt=(r,w)=>{const p=[];for(let i=0;i<=44;i++){const a=i/44*TAU,x=cos(a)*r,y=3.36+sin(a)*r+.006*sin(a*5),s=min(.999,abs(x)/.7),r0=Math.hypot(x,.0),z=-(.72*Math.sqrt(1-(x/.86)**2)*.88+.135+.05*ss(3.3,2.9,y));p.push([x,y,z])}return limb(p,()=>w,88,5)};
 m.piece('chalk','Body',shade(merge(ringAt(.42,.021),ringAt(.25,.018),ringAt(.075,.02)),(x,y)=>.7+.5*noise(x*30,y*30,2)),{color:'#efe8d8',mat:'SmoothPlastic',shape:'Cylinder',shadow:false,ao:false});
 const scars=[];for(const[x,y,r]of[[.2,3.72,.075],[-.24,3.1,.1],[.33,3.02,.055],[-.12,3.62,.05]]){const z=-(.72*Math.sqrt(1-(x/.86)**2)*.88+.125);scars.push(put(ball(r,r*.85,.02,12,8),x,y,z,0,0,R()*3))}
 m.piece('scorch','Body',merge(...scars),{color:'#1d1410',mat:'Fabric',shape:'Ball',shadow:false,ao:false});
 // buttons, one of them a coin
 const bt=[];for(const[x,y]of[[.3,3.95],[-.34,3.9],[.36,2.85]]){const z=-(.72*Math.sqrt(1-(x/.86)**2)*.88+.125);bt.push(put(cyl(.05,.05,.03,14),x,y,z,PI/2,0,0))}m.piece('buttons','Body',merge(...bt),{color:'#c2933c',mat:'Metal',shape:'Cylinder',shadow:false});
 // the crossbar, sleeves of sacking, rope where it is lashed
 m.piece('bar','Arms',photo(limb([[-2.0,4.1,.1],[-1,4.2,.08],[0,4.17,.12],[1.1,4.22,.07],[2.25,4.19,.02]],t=>.085+.008*sin(t*40),18,10),'wood',1.2),{color:'#7c6246',mat:'Wood',skin:'wood',shape:'Cylinder',shadow:true,ao:false});
 const sleeve=s=>surf((u,v)=>{const a=(s>0?u:1-u)*TAU,x=s*lerp(.42,1.72,v),r=(.27-.04*v+.05*sin(v*9+s))*(1+.16*noise(cos(a)*2,x*3,sin(a)*2+s))*(v>.94?.72+4*(1-v):1)*(1+.05*sin(a*8)*ss(.75,1,v));return[x,4.17+cos(a)*r-.05*sin(v*PI),.08+sin(a)*r*.9]},26,20,true);
 m.piece('sleeves','Arms',jute(shade(merge(sleeve(1),sleeve(-1)),(x,y,z)=>.7+.3*ss(3.85,4.4,y)+.25*noise(x*5,y*5,z*5)),1),{color:'#cdb888',mat:'Fabric',skin:'jute',shape:'Cylinder',shadow:true,ao:false});
 // straw: bursts out of the cuffs, the neck, the hem, one split seam
 const straw=(list)=>{const l=[];for(const[c,d,n,len,sp]of list)for(let i=0;i<n;i++){const j=()=>R.r(-1,1)*sp,q=[c[0]+j()*.25,c[1]+j()*.25,c[2]+j()*.25],L=len*R.r(.55,1.2),e=[d[0]+j()*.8,d[1]+j()*.8,d[2]+j()*.8],w=R.r(-.25,.25);l.push({pts:[q,[q[0]+e[0]*L*.5,q[1]+e[1]*L*.5,q[2]+e[2]*L*.5],[q[0]+e[0]*L+w*.2,q[1]+e[1]*L-.12*L,q[2]+e[2]*L+w*.2]],r:.02,c:R.r(.65,1.15)})}return strands(l,3,3)};
 const so={color:'#d9b45c',mat:'Fabric',shape:'Block',shadow:false,ao:false};
 m.piece('straw_arms','Arms',straw([[[1.74,4.17,.07],[1,-.05,0],30,.6,.55],[[-1.74,4.12,.08],[-1,-.1,0],34,.65,.55]]),so);
 m.piece('straw_body','Body',straw([[[0,4.7,-.05],[0,.12,-.5],30,.5,1],[[0,2.08,0],[0,-1,0],42,.62,.95],[[-.6,2.75,-.32],[-.7,-.35,-.6],16,.45,.35]]),so);
 const coil=(y0,y1,r,n,cx=0,cz=.03,sq=1)=>{const p=[];for(let i=0;i<=n*14;i++){const a=i/14*TAU;p.push([cx+cos(a)*r,lerp(y0,y1,i/(n*14)),cz+sin(a)*r*sq])}return limb(p,()=>.032,n*16,6)};
 const knot=(x,y,z)=>merge(limb([[x,y,z],[x+.09,y-.12,z-.05],[x+.07,y-.34,z-.04]],()=>.024,8,5),limb([[x,y,z],[x-.07,y-.1,z-.06],[x-.12,y-.28,z-.03]],()=>.024,8,5),put(ball(.055,.05,.05,8,6),x,y,z));
 m.piece('rope','Body',photo(merge(coil(4.55,4.72,.235,4,0,0,.9),knot(.05,4.62,-.23),coil(2.1,2.2,.36,2,0,0,.86),knot(-.1,2.16,-.32)),'jute',.6),{color:'#a98b5a',mat:'Fabric',skin:'jute',shape:'Block',shadow:false,ao:false});
 // the head: a smaller sack, a face in tar and thread. He is trying to be brave
 const headP=[[4.7,.17],[4.82,.3],[5.05,.47],[5.35,.54],[5.65,.5],[5.88,.34],[5.98,.05]];
 m.piece('head','Head',jute(shade(sack(headP,36,26,.08,9,.95),(x,y,z)=>.7+.34*ss(4.75,5.4,y)+.22*noise(x*5,y*5,z*5)),.9),{color:'#dccaa0',mat:'Fabric',skin:'jute',shape:'Ball',shadow:true,ao:false});
 const fz=(x,y)=>{let i=0;while(i<5&&y>headP[i+1][0])i++;const r=lerp(headP[i][1],headP[i+1][1],ss(0,1,(y-headP[i][0])/(headP[i+1][0]-headP[i][0])));return-(Math.sqrt(max(.01,r*r-x*x))*.95+.018)};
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
 m.piece('lash','Mitt',photo((()=>{const p=[];for(let i=0;i<=70;i++){const a=i/14*TAU;p.push([lerp(1.95,2.2,i/70),4.27+cos(a)*.15,.0+sin(a)*.115])}return limb(p,()=>.028,80,5)})(),'jute',.5),{color:'#b3945f',mat:'Fabric',skin:'jute',shape:'Block',shadow:false,ao:false});
 return m}
