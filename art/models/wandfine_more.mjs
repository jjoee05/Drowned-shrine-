// THE OTHER EIGHT WANDS (31 Dec): Items.patterns named twenty and only twelve could ever be learned. wand_k … wand_r and their close-up versions. Owner: hands.
// Built as the fine ones are (wandfine_set.mjs: same axis, grip at the origin, pommel z +0.42, tip z -2.78, slots wood / core / metal). The plain version is the same wand with fewer rings.
import {C,T,V,J,lat,lathe,tor,ball,put,limb,surf,flat,twoSided,deform,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,TAU,n2,fbm,tone} from './_still.mjs';
import {fine,band,wind,onS,seam,poly} from './wandfine_set.mjs';
const A=-.42,B=2.78,near=(q,a,w)=>exp(-((Math.atan2(sin(q-a),cos(q-a))/w)**2));
export default k=>{const out=[],both=(id,o)=>{out.push(fine(k,`wand_${id}_fine`,o));out.push(fine(k,`wand_${id}`,{...o,seg:o.lo||min(20,o.seg||20),nh:o.even?52:38,ns:24,seg2:o.lo||16}))};
 // k: the penny wand. A straight honest stick, a copper penny set in the end of it on edge, two more threaded on for a collar, whipped with twine. It cost a penny.
 both('k',{seed:41,wood:'#b8935f',contrast:.5,fig:{f:16,px:.3,seed:3},metalColor:'#b4693c',coreColor:'#ffd9a0',bend:[.022,.012,.02],
  prof:[[0,A+.09],[.05,A+.09],[.062,A+.1],[.066,A+.13],[.064,-.15],[.07,-.02],[.074,.12],[.07,.26],[.06,.36],[.056,.42],[.056,.5],[.052,.6],[.048,1.0],[.042,1.5],[.035,2.0],[.028,2.5],[.022,2.72],[.014,2.765],[.003,B]],
  cuts:[[A+.12,.12,.004],[.6,.1,.003],[.62,.1,.003],[2.55,.1,.003]],knots:[[1.2,.8,.045],[1.86,-1.4,.03]],
  metal:c=>{const penny=(r,t)=>lat([[0,-t],[r*.8,-t],[r*.82,-t*1.5],[r*.97,-t*1.5],[r,-t],[r,t],[r*.97,t*1.5],[r*.82,t*1.5],[r*.8,t],[0,t]],28);const p=put(penny(.1,.0095),0,A+.05,0,PI/2,0,0),head=put(ball(.036,.05,.006,10,6),0,A+.055,.011),head2=put(ball(.03,.045,.006,10,6),.004,A+.052,-.011);
   return[c.at(p,A),c.at(head,A),c.at(head2,A),c.at(put(penny(.098,.008),0,.44,0,.05,0,.03),.44),c.at(put(penny(.09,.008),0,.468,0,-.04,0,-.05),.468)]},
  core:c=>[seam(c,.66,2.3,.6,.0042,.3,44)],
  extra:(m,c)=>m.piece('twine','Root',c.up(J(wind(c,-.16,.0,9,.0075,0,.5,5),wind(c,.29,.37,6,.0065,1,.5,5),c.bowed(limb([onS(c,.0,9*TAU,.006),onS(c,.03,.9,.05),onS(c,-.05,1.3,.08)],()=>.006,8,4)))),{color:'#d8c79c',mat:'Fabric',shape:'Block',shadow:false,ao:false})});
 // l: the left-hander. Everything on it turns the other way: the grip is wrung widdershins, the thumb has its own rest, on the wrong side, and the end leans off to the left. Ringed with old resin.
 {const TW=-1.55,wr=(y,q)=>1+.2*cos(3*(q-TW*y*PI))*ss(-.34,-.26,y)*ss(.5,.36,y)+.55*near(q,PI*.92,.42)*exp(-(((y-.3)/.085)**2))-.12*near(q,PI*.92,.3)*exp(-(((y-.3)/.03)**2));
  both('l',{seed:44,wood:'#6a4429',contrast:.55,oval:.01,fig:{f:14,px:.3,pz:.15,lean:.05,wob:1.4,seed:9},metalColor:'#c9772a',metalMat:'Glass',coreColor:'#e2a6ff',seg:44,nh:88,
   fx:y=>-.03*sin((y+.4)*1.3)-.17*ss(1.5,2.78,y)**1.6,fz:y=>.02*sin(y*1.7+.6),
   prof:[[0,A],[.05,A+.004],[.088,A+.03],[.098,A+.075],[.086,A+.12],[.066,A+.15],[.068,-.22],[.082,-.08],[.088,.06],[.084,.2],[.078,.32],[.066,.42],[.06,.5],[.066,.53],[.056,.57],[.052,.7],[.048,1.1],[.042,1.6],[.034,2.1],[.026,2.5],[.018,2.72],[.003,B]],
   warp:wr,tint:(y,q)=>lerp(1,lerp(.55,1.1,.5+.5*cos(3*(q-TW*y*PI))),ss(-.34,-.26,y)*ss(.5,.36,y)),knots:[[1.0,2.2,.05]],
   metal:c=>[band(c,A+.15,.012,.3),band(c,.475,.011,.3),band(c,.53,.013,.3),c.at(put(ball(.026,.026,.018,12,8),0,A+.0,0),A)],
   core:c=>[seam(c,.6,2.45,PI,.0045,-1.5*TAU,90)]})}
 // m: Marrow's balance. As straight as a rule and marked like one; two brass weights that slide, and the little knife-edge it was hung on while she looked at it and said no.
 both('m',{seed:47,wood:'#c7a05a',contrast:.62,oval:.004,groove:.004,fig:{f:30,px:.2,lean:.01,wob:.5,seed:6},metalColor:C.brass,coreColor:'#cfe8ff',seg:36,bend:[.003,.002,.002],
  prof:[[0,A],[.012,A+.002],[.03,A+.03],[.036,A+.07],[.03,A+.1],[.034,A+.125],[.05,-.26],[.066,-.12],[.072,.04],[.068,.2],[.056,.33],[.05,.4],[.05,.62],[.046,.7],[.042,1.0],[.036,1.5],[.029,2.0],[.022,2.45],[.015,2.7],[.01,2.76],[.001,B]],
  cuts:[...Array.from({length:17},(_,i)=>[.8+i*.1,i%5?.07:.16,.0026]),[-.2,.07,.003],[-.185,.07,.003],[.27,.07,.003],[.285,.07,.003]],
  metal:c=>{const w=(y,r)=>c.at(put(lat([[c.r(y)*.98,-.05],[r*.7,-.05],[r,-.03],[r,.03],[r*.7,.05],[c.r(y)*.98,.05]],26,.003),0,y,0),y),kn=new T.ConeGeometry(.026,.06,4);kn.rotateX(PI);
   return[w(.5,.092),w(1.9,.056),band(c,.4,.006),band(c,.615,.006),band(c,A+.112,.006),c.at(put(flat(kn),0,.5,-.118,PI/2,0,0),.5),c.at(put(tor(.02,.005,18,6),0,.5,.108,0,PI/2,0),.5),c.at(put(ball(.014,.02,.014,8,6),0,A,0),A)]},
  core:c=>Array.from({length:4},(_,i)=>{const y=.8+i*.5;return c.at(put(tor(c.r(y)*.99,.0032,30,4),0,y,0,PI/2,0,0),y)})});
 // n: the barrow bell. The bell from Dob Carraway's barrow hangs where the pommel should be; the grip is bound in his rope. It rings when you mean well.
 both('n',{seed:50,wood:'#8b5736',contrast:.6,fig:{f:15,px:.3,pz:.1,seed:12},metalColor:'#b98d3f',coreColor:'#ffe08a',bend:[.03,.018,.02],
  prof:[[0,A+.2],[.04,A+.2],[.055,A+.212],[.058,A+.235],[.05,A+.26],[.058,-.14],[.07,-.02],[.074,.1],[.07,.22],[.06,.32],[.056,.38],[.07,.4],[.072,.425],[.056,.445],[.054,.5],[.05,.7],[.046,1.1],[.041,1.6],[.034,2.1],[.027,2.5],[.02,2.72],[.003,B]],
  knots:[[.95,.4,.055],[1.5,2.6,.04],[2.05,-1,.03]],
  metal:c=>[c.at(put(lathe([[.0,.0],[.022,.0],[.036,-.012],[.046,-.04],[.052,-.08],[.066,-.118],[.09,-.142],[.093,-.152],[.084,-.155],[.06,-.128],[.044,-.08],[.03,-.03],[0,-.02]],30),0,A+.165,0),A),c.at(put(ball(.017,.02,.017,10,7),0,A+.012,0),A),c.at(limb([[0,A+.12,0],[0,A+.02,0]],()=>.005,3,5),A),
   c.at(put(tor(.022,.0065,20,6),0,A+.182,0),A),band(c,A+.226,.006),band(c,.412,.007),c.at(put(tor(.079,.003,34,4),0,A+.034,0,PI/2,0,0),A)],
  core:c=>[seam(c,.52,2.4,1.2,.0045,1.2,60)],
  extra:(m,c)=>m.piece('rope','Root',c.up(J(wind(c,-.13,.36,15,.0165,0,.35,7))),{color:'#c2a670',mat:'Fabric',shape:'Block',shadow:false,ao:false})});
 // o: the cat's tail. Designed by the nephew, who was a cat. It is striped, it has a collar with a disc on it, and the end will not lie flat.
 {const st=y=>.5+.5*sin(y*11+.7*sin(y*3)),fur=(y,q)=>1+.045*sin(q*13+y*34+3*n2(q*2,y*5))*ss(-.36,-.3,y);
  both('o',{seed:53,even:1,wood:'#b97a3e',contrast:.8,oval:.02,groove:.004,fig:{f:20,px:.2,seed:2},metalColor:C.silver,coreColor:'#a8ff9e',seg:40,nh:98,ns:84,
   fx:y=>.055*sin(y*2.1+.4)+.3*ss(1.75,2.78,y)**2-.13*ss(2.35,2.78,y)**2,fz:y=>.03*sin(y*1.6),
   prof:[[0,A],[.045,A+.004],[.075,A+.028],[.084,A+.07],[.078,A+.12],[.072,-.24],[.078,-.08],[.082,.08],[.078,.24],[.068,.35],[.06,.4],[.058,.43],[.066,.5],[.07,.62],[.069,.9],[.066,1.3],[.062,1.7],[.056,2.1],[.048,2.4],[.036,2.62],[.02,2.74],[.003,B]],
   warp:fur,tint:(y,q)=>lerp(.32,1.12,ss(.3,.55,st(y)+.18*(n2(q*3,y*9)-.5)))*lerp(1,.4,ss(2.5,2.62,y)),
   metal:c=>[band(c,.405,.01,.4),band(c,.435,.01,.4),c.at(put(lat([[0,-.006],[.03,-.006],[.034,0],[.03,.006],[0,.006]],20),.0,.36,-.088,PI/2-.15,0,0),.4),c.at(put(tor(.01,.003,12,5),0,.4,-.08,0,PI/2,0),.4),
    ...[-.05,-.018,.018,.05].map((x,i)=>c.at(put(ball(.014,.012,.014,8,6),x,A-.002+(i%3?0:.006),-.02),A)),c.at(put(ball(.03,.014,.024,10,6),0,A-.004,.026),A)],
   core:c=>[seam(c,.55,2.5,PI*.5,.0038,.4,60)]})}
 // p: the songbird. She sang while she cut it. A small round bird for a pommel, feathers down the grip, and four holes along the top, like a whistle's.
 {const fe=(y,q)=>{const v=(y+.2)*11,b=Math.floor(v),u=((q*6/TAU+b*.5)%1+1)%1,f=v-b,e=1-abs(u*2-1)**2;return 1+.13*ss(-.2,-.15,y)*ss(.4,.33,y)*ss(0,.25,f+e*.5-.25)*(1-f)*(.35+.65*e)};
  both('p',{seed:56,even:1,lo:28,wood:'#a06d3f',contrast:.62,oval:.008,groove:.008,fig:{f:19,px:.25,pz:.1,seed:15},metalColor:C.silver,coreColor:'#fff0a8',seg:42,nh:94,bend:[.012,.008,.01],
   prof:[[0,A+.2],[.03,A+.2],[.04,A+.206],[.046,A+.22],[.058,-.18],[.07,-.06],[.075,.06],[.072,.2],[.064,.3],[.054,.37],[.05,.4],[.064,.42],[.066,.44],[.05,.46],[.047,.52],[.046,1.0],[.041,1.5],[.034,2.0],[.027,2.4],[.022,2.6],[.028,2.66],[.026,2.72],[.014,2.76],[.003,B]],
   cuts:[[.5,.09,.003],[.52,.09,.003],[2.5,.1,.003]],warp:fe,tint:(y,q)=>{const v=(y+.2)*11,b=Math.floor(v),f=v-b,u=((q*6/TAU+b*.5)%1+1)%1,e=1-abs(u*2-1)**2;return lerp(1,lerp(.34,1.15,ss(-.05,.3,f+e*.5-.3))*lerp(1,.72,exp(-(((u-.5)/.05)**2))),ss(-.2,-.15,y)*ss(.4,.33,y))},
   metal:c=>[band(c,A+.212,.007),band(c,.43,.007),band(c,2.655,.005,.4),...[.78,.98,1.18,1.38].map(y=>c.at(put(tor(.0165,.0038,18,5),0,y,c.r(y)*.985),y)),...[put(flat(new T.ConeGeometry(.0105,.036,6)),-.083,A+.042,0,0,0,PI/2),put(ball(.0062,.0062,.0062,8,6),-.048,A+.036,.0325),put(ball(.0062,.0062,.0062,8,6),-.048,A+.036,-.0325)].map(g=>c.at(put(g,0,0,0,0,PI/2,0),A))],
   core:c=>[.78,.98,1.18,1.38].map(y=>c.at(put(ball(.0135,.0135,.004,12,6),0,y,c.r(y)*.985),y)),
   extra:(m,c)=>{const fl=(g,f,s=1)=>tone(g,(x,y,z)=>lerp(.5,1.12,.5+.5*sin(y*f+3*n2(z*50+3,x*50)))*s),R3=(g)=>c.at(put(g,0,0,0,0,PI/2,0),A);
    const body=deform(ball(.058,.082,.054,22,16),(x,y,z)=>[x-.018*cos(y*18),y,z]),wing=s=>put(deform(ball(.036,.075,.012,14,12),(x,y,z)=>[x+.02*(y/.075)**2+.03*max(0,y/.075),y*(1+.35*max(0,y/.075)),z]),.016,A+.125,s*.05,s*.12,0,-.32);
    const tail=surf((u,v)=>{const w=.02+.022*v;return[.05+.055*v,A+.165+.12*v,(u-.5)*2*w+.0]},6,6),tail2=surf((u,v)=>{const w=.02+.022*v;return[.06+.052*v,A+.162+.12*v,(u-.5)*2*w]},6,6);
    m.piece('bird','Root',c.up(J(R3(fl(put(body,0,A+.12,0,0,0,-.3),90)),R3(fl(ball(.041,.038,.037,18,14),20).translate(-.03,A+.045,0)),R3(fl(wing(1),170,.72)),R3(fl(wing(-1),170,.72)),R3(fl(twoSided(tail),0,.7)),R3(fl(twoSided(tail2),0,.7)))),{color:'#a06d3f',slot:'wood',mat:'Wood',shape:'Ball'})}})}
 // q: the Wilhelmina. She did the carving. A full rose for a pommel, the grip cut in diamonds no wider than a grain of rice, and one briar of gold wire from the bud to the point, with leaves.
 {const di=(y,q)=>{const w=ss(-.22,-.18,y)*ss(.35,.31,y),a=abs(sin((y*30+q*4)/2)),b=abs(sin((y*30-q*4)/2));return 1-.13*w*(1-min(1,min(a,b)*1.7))};
  both('q',{seed:59,even:1,lo:28,wood:'#74342b',contrast:.55,oval:.004,groove:.005,fig:{f:22,px:.3,pz:.1,seed:18},metalColor:C.gold,coreColor:'#ffb0c4',seg:46,nh:86,bend:[.008,.006,.006],
   prof:[[0,A+.15],[.04,A+.15],[.052,A+.16],[.044,A+.175],[.05,A+.19],[.06,-.2],[.072,-.06],[.077,.07],[.073,.2],[.064,.31],[.058,.35],[.054,.37],[.068,.385],[.074,.402],[.068,.42],[.052,.436],[.048,.48],[.046,.6],[.044,1.0],[.039,1.5],[.032,2.0],[.025,2.45],[.018,2.7],[.01,2.765],[.002,B]],
   warp:di,tint:(y,q)=>lerp(1,.3+.95*ss(.04,.42,min(abs(sin((y*30+q*4)/2)),abs(sin((y*30-q*4)/2)))),ss(-.22,-.18,y)*ss(.35,.31,y)),cuts:[[2.58,.1,.003],[2.6,.1,.003]],
   metal:c=>{const n=90,g=[c.bowed(limb(Array.from({length:n},(_,i)=>{const t=i/(n-1),y=lerp(.45,2.55,t),q=t*3.1*TAU,R=c.rad(y,q)+.004;return[cos(q)*R,y,sin(q)*R]}),t=>.0062*(1-.5*t),n-1,5)),band(c,.402,.007,.5),band(c,-.226,.006),band(c,.352,.006)];
    for(let i=0;i<9;i++){const t=(i+.6)/9.6,y=lerp(.45,2.55,t),q=t*3.1*TAU,l=lerp(.1,.05,t),lf=twoSided(surf((u,v)=>{const w=sin(cl(v*1.03)*PI)**.75*l*.34;return[(u-.5)*2*w,v*l,.012*sin(v*PI)+abs(u-.5)*.02]},5,7));const p=onS(c,y,q,.004);g.push(put(lf,p[0],p[1],p[2],.32,PI/2-q,(i%2?-.5:.5)))}return g},
   core:c=>[c.at(put(ball(.013,.011,.013,10,7),0,A-.012,0),A)],
   extra:(m,c)=>{const pet=(R,h,a,open,w)=>put(twoSided(tone(surf((u,v)=>{const q=(u-.5)*w,r=R*(.35+.65*sin(v*PI*.5))+open*v*v*R,e=v>.85?(v-.85)*.12:0;return[sin(q)*r,-h*v+.02*(2*(u-.5))**2*v,cos(q)*r+e]},8,8),(x,y,z)=>lerp(.55,1.12,cl(-y/h)))),0,A+.15,0,0,a,0),l=[];for(const[n,R,h,o,w,ph]of[[3,.028,.155,.0,2.3,0],[4,.045,.158,.12,1.9,.5],[5,.066,.148,.3,1.55,.2],[6,.088,.122,.5,1.3,.8]])for(let i=0;i<n;i++)l.push(c.at(pet(R,h,i/n*TAU+ph,o,w),A));
    for(let i=0;i<5;i++)l.push(c.at(put(twoSided(surf((u,v)=>[(u-.5)*.05*(1-v),-.05*v*v,.03+.085*v],3,6)),0,A+.155,0,0,i/5*TAU,0),A));
    m.piece('rose','Root',c.up(J(l)),{color:'#8f3a33',slot:'wood',mat:'Wood',shape:'Ball'})}})}
 // r: the inside job. Signed on the inside, where nobody would look. A sleeve of six flat sides with slits in it, and the light is behind them; a keyhole in the pommel, and no key.
 {const hx=(y,q)=>lerp(1,poly(6,q,0)/cos(PI/6)*.95,ss(A+.02,A+.05,y)*ss(1.32,1.28,y)),sl=(y,q)=>{const s=((q/TAU*6)%1+1)%1,on=ss(.62,.66,y)*ss(1.22,1.18,y);return 1-.42*on*exp(-(((s-.5)/.085)**2))};
  both('r',{seed:62,lo:36,wood:'#3d4240',contrast:.6,oval:0,groove:.004,fig:{f:24,px:.3,seed:21},metalColor:C.brass,coreColor:'#8fe8d0',seg:48,nh:82,ns:70,seg2:48,split:.58,bend:[.004,.003,.003],flat:false,
   prof:[[0,A],[.06,A+.002],[.084,A+.016],[.088,A+.05],[.086,A+.1],[.07,A+.118],[.066,-.28],[.072,-.14],[.077,.04],[.074,.2],[.068,.34],[.064,.42],[.078,.45],[.08,.5],[.078,.56],[.078,1.24],[.08,1.27],[.07,1.31],[.05,1.33],[.044,1.38],[.042,1.6],[.035,2.0],[.027,2.45],[.019,2.7],[.01,2.765],[.002,B]],
   warp:(y,q)=>hx(y,q)*sl(y,q),tint:(y,q)=>{const s=((q/TAU*6)%1+1)%1;return lerp(1,.25,ss(.62,.66,y)*ss(1.22,1.18,y)*exp(-(((s-.5)/.09)**2)))},cuts:[[-.24,.06,.003],[-.22,.06,.003],[.3,.06,.003],[.32,.06,.003],[1.5,.08,.003],[1.52,.08,.003]],
   metal:c=>{const hxb=(y,t=.012,R=.09)=>c.at(put(flat(lat([[c.r(y)*.9,-t],[R,-t],[R+.004,0],[R,t],[c.r(y)*.9,t]],6)),0,y,0,0,PI/6,0),y);return[hxb(.6),hxb(1.255),hxb(.46,.008,.086),hxb(A+.075,.007,.093),c.at(put(lat([[0,-.004],[.034,-.004],[.036,.002],[0,.004]],24),0,A-.001,0),A),band(c,1.335,.007),...Array.from({length:6},(_,i)=>{const a=i/6*TAU+PI/6;return c.at(put(ball(.007,.007,.007,8,6),cos(a)*.088,.6,sin(a)*.088),.6)})]},
   core:c=>Array.from({length:6},(_,i)=>{const a=(i+.5)/6*TAU;return c.bowed(limb([[cos(a)*.05,.68,sin(a)*.05],[cos(a)*.05,.92,sin(a)*.05],[cos(a)*.05,1.17,sin(a)*.05]],t=>.0075*sin(cl(t*1.02)*PI)**.3,14,5))}),
   extra:(m,c)=>m.piece('keyhole','Root',c.up(J(c.at(put(ball(.0105,.004,.0105,12,5),0,A-.005,-.006),A),c.at(put(new T.BoxGeometry(.009,.006,.024),0,A-.005,.008),A))),{color:'#0c0b0a',mat:'SmoothPlastic',shape:'Block',shadow:false,ao:false})})}
 return out};
