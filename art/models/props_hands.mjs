// First-person hands: hands_right / hands_left. Origin = ELBOW (0,0,0); forearm runs along −Z, wrist at z −1.75, finger tips ≈ z −2.85.
// Right hand: palm faces −X (inwards), thumb up (+Y), back of the hand +X. Left hand is the exact mirror.
// Bones: Root > Forearm > Hand > {Thumb1>Thumb2, Index1>2>3, Middle1>2>3, Ring1>2>3, Pinky1>2>3, Grip}. All rest rotations are identity; rest = relaxed, open.
// POSING (right hand; for the left hand negate Y and Z angles): finger curl = CFrame.Angles(0, +a, 0) on X1/X2/X3; spread = CFrame.Angles(±b, 0, 0) on X1.
//   relaxed: all 0        point/baton hold (stick along −Z at Grip): see poses in the `POSES` export below (radians, [x,y,z] per bone).
//   Grip at rest: a stick along −Z lying in the palm (wand, lantern_hand bail turned 90°). For a fist round an upright haft (axe, mug, candle) set
//   Grip pose = CFrame.Angles(math.pi/2,0,0) so that its −Z points up through the thumb side.
// Slots: skin, sleeve, cuff, trim (braid + buttons), linen (shirt cuff). The left index finger wears a linen bandage: whittling.
import {T,V,J,sh,C,put,ball,cb,lat,limb,surf,tor,shade,mirror,bake,cl,ss,lerp,sin,cos,PI,max,min,abs,sqrt,exp,hypot,floor,move,cyl,lathe} from './_props.mjs';
export const POSES={
 wand:{Thumb1:[-.18,-.1,0],Thumb2:[-.1,.05,0],Index1:[0,.55,0],Index2:[0,.75,0],Index3:[0,.45,0],Middle1:[0,1.0,0],Middle2:[0,1.25,0],Middle3:[0,.7,0],Ring1:[0,1.1,0],Ring2:[0,1.35,0],Ring3:[0,.75,0],Pinky1:[0,1.15,0],Pinky2:[0,1.35,0],Pinky3:[0,.7,0]},
 fist:{Thumb1:[-.35,.35,0],Thumb2:[-.35,.55,0],Index1:[0,1.0,0],Index2:[0,1.35,0],Index3:[0,.7,0],Middle1:[0,1.05,0],Middle2:[0,1.4,0],Middle3:[0,.75,0],Ring1:[0,1.1,0],Ring2:[0,1.4,0],Ring3:[0,.75,0],Pinky1:[0,1.15,0],Pinky2:[0,1.35,0],Pinky3:[0,.7,0],Grip:[PI/2,0,0]},
 open:{Thumb1:[.15,-.35,0],Index1:[.12,-.2,0],Index2:[0,-.12,0],Middle1:[.02,-.22,0],Middle2:[0,-.12,0],Ring1:[-.08,-.2,0],Ring2:[0,-.12,0],Pinky1:[-.2,-.15,0],Pinky2:[0,-.12,0]}};
// ---- palm as a signed distance field → surface nets with gradient normals
const seg=(p,a,b,r1,r2,sx=1)=>{const x=(p[0]-a[0])/sx,y=p[1]-a[1],z=p[2]-a[2],X=(b[0]-a[0])/sx,Y=b[1]-a[1],Z=b[2]-a[2],t=cl((x*X+y*Y+z*Z)/(X*X+Y*Y+Z*Z+1e-9));return(hypot(x-X*t,y-Y*t,z-Z*t)-lerp(r1,r2,t))*min(1,sx)};
const smin=(a,b,k)=>{const h=max(k-abs(a-b),0)/k;return min(a,b)-h*h*k/4};
export function nets(f,lo,hi,s){const n=[0,1,2].map(i=>Math.ceil((hi[i]-lo[i])/s)+1),id=(x,y,z)=>x+n[0]*(y+n[1]*z),D=new Float32Array(n[0]*n[1]*n[2]);for(let z=0;z<n[2];z++)for(let y=0;y<n[1];y++)for(let x=0;x<n[0];x++)D[id(x,y,z)]=f([lo[0]+x*s,lo[1]+y*s,lo[2]+z*s]);
 const P=[],ix=new Int32Array(D.length).fill(-1),I=[];for(let z=0;z<n[2]-1;z++)for(let y=0;y<n[1]-1;y++)for(let x=0;x<n[0]-1;x++){let c=0,a=[0,0,0];const v=q=>D[id(x+(q&1),y+(q>>1&1),z+(q>>2))];for(let q=0;q<8;q++)for(const b of[1,2,4])if(!(q&b)){const d0=v(q),d1=v(q|b);if((d0<0)!=(d1<0)){const t=d0/(d0-d1);a[0]+=(q&1)+(b==1?t:0);a[1]+=(q>>1&1)+(b==2?t:0);a[2]+=(q>>2)+(b==4?t:0);c++}}if(c){ix[id(x,y,z)]=P.length/3;P.push(lo[0]+(x+a[0]/c)*s,lo[1]+(y+a[1]/c)*s,lo[2]+(z+a[2]/c)*s)}}
 for(let z=1;z<n[2]-1;z++)for(let y=1;y<n[1]-1;y++)for(let x=1;x<n[0]-1;x++){const d=D[id(x,y,z)]<0;for(const[e,u,w]of[[[1,0,0],[0,1,0],[0,0,1]],[[0,1,0],[0,0,1],[1,0,0]],[[0,0,1],[1,0,0],[0,1,0]]]){if((D[id(x+e[0],y+e[1],z+e[2])]<0)==d)continue;const g=(i,j)=>ix[id(x-u[0]*i-w[0]*j,y-u[1]*i-w[1]*j,z-u[2]*i-w[2]*j)],q=[g(0,0),g(1,0),g(1,1),g(0,1)];if(!d)q.reverse();I.push(q[0],q[1],q[2],q[0],q[2],q[3])}}
 const N=[],e=s*.35;for(let i=0;i<P.length;i+=3){const p=[P[i],P[i+1],P[i+2]],g=[0,1,2].map(k=>{const a=[...p],b=[...p];a[k]+=e;b[k]-=e;return f(a)-f(b)}),l=hypot(...g)||1;N.push(g[0]/l,g[1]/l,g[2]/l)}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('normal',new T.Float32BufferAttribute(N,3));g.setIndex(I);return g}
// fingers: name, knuckle y, knuckle x, knuckle z, fan (toward ±y), lengths, radius
const F=[['Index',.19,.0,-2.33,.03,[.24,.165,.16],.086],['Middle',.06,.018,-2.365,.004,[.265,.185,.17],.089],['Ring',-.073,.01,-2.34,-.026,[.24,.17,.16],.084],['Pinky',-.195,-.02,-2.28,-.07,[.185,.13,.135],.072]];
const joints=F.map(([n,y,x,z,fan,len,r])=>{const p=[[x,y,z]];let a=.16;for(let i=0;i<3;i++){const q=p[i];p.push([q[0]-sin(a)*len[i],q[1]+fan*len[i]*1.6,q[2]-cos(a)*len[i]]);a+=[.24,.2,0][i]}return{n,p,r}});
const TH=[[-.075,.17,-1.99],[-.165,.335,-2.215],[-.2,.41,-2.47]];
function bones(m,s){m.bone('Root',null,[0,0,0]).bone('Forearm','Root',[0,0,0]).bone('Hand','Forearm',[0,0,-1.75]).bone('Thumb1','Hand',[TH[0][0]*s,TH[0][1],TH[0][2]]).bone('Thumb2','Thumb1',[TH[1][0]*s,TH[1][1],TH[1][2]]);
 for(const{n,p}of joints)for(let i=0;i<3;i++)m.bone(n+(i+1),i?n+i:'Hand',[p[i][0]*s,p[i][1],p[i][2]]);return m.bone('Grip','Hand',[-.185*s,.075,-2.27])}
function palm(){const f=p=>{let d=seg(p,[.0,0,-1.5],[.0,.0,-1.84],.165,.17,.78);for(const{p:[k],r}of joints)d=smin(d,seg(p,[.0,k[1]*.55,-1.86],[k[0]-.012,k[1],k[2]+.03],.105,r*1.12),.09);
  d=smin(d,seg(p,[-.045,.09,-1.84],[-.128,.262,-2.115],.118,.098),.07);d=smin(d,seg(p,[-.055,-.12,-1.88],[-.055,-.165,-2.16],.1,.075),.07);
  for(const{p:[k],r}of joints){d=smin(d,seg(p,[k[0]+.035,k[1],k[2]+.03],[k[0]+.03,k[1],k[2]],r*.72,r*.72),.03);d=smin(d,seg(p,[.105,k[1]*.45,-1.92],[k[0]+.075,k[1],k[2]+.05],.012,.017),.05)}
  for(const{p:[k],r}of joints)d=smin(d,seg(p,[k[0]-.045,k[1],k[2]+.05],[k[0]-.045,k[1],k[2]+.05],r*.75,r*.75),.05);
  const h=hypot((p[0]+.2)/.8,(p[1]-.0)/1.5,(p[2]+2.12)/1.6)-.09;return-smin(-d,h,.06)};
 // creases as painted-in shade: heart, head and life lines; wrinkles over the knuckles
 const line=(y,z,pts,w)=>{let m=9;for(let i=0;i<pts.length-1;i++){const[a,b]=[pts[i],pts[i+1]],X=b[0]-a[0],Y=b[1]-a[1],t=cl(((y-a[0])*X+(z-a[1])*Y)/(X*X+Y*Y));m=min(m,hypot(y-a[0]-X*t,z-a[1]-Y*t))}return exp(-((m/w)**2))};
 return shade(nets(f,[-.34,-.36,-2.5],[.27,.44,-1.42],.042),(x,y,z,nx)=>{const k=nx<-.2?max(line(y,z,[[-.2,-2.2],[-.05,-2.24],[.1,-2.3]],.017),line(y,z,[[-.16,-2.06],[.02,-2.14],[.2,-2.2]],.017),line(y,z,[[.06,-1.88],[.07,-2.04],[.2,-2.17]],.02)):0;let w=0;if(nx>.3)for(const{p:[q]}of joints)w=max(w,.5*exp(-(((y-q[1])/.05)**2))*max(...[-.028,0,.028].map(o=>exp(-(((z-q[2]-.02-o)/.009)**2)))));return .92-.3*k-.22*w})}
// one finger bone from a to b: swollen joints, soft pad on the palm side (−X), creases; tip gets a nail
function bone3(a,b,r0,r1,o={}){const A=V(...a),B=V(...b),d=B.clone().sub(A),L=d.length(),t=d.clone().normalize(),side=V(o.nx??1,o.ny??0,0).addScaledVector(t,-V(o.nx??1,o.ny??0,0).dot(t)).normalize(),up=t.clone().cross(side);const S=o.tip?13:10,R=11,e0=r0*.98,e1=o.tip?0:r1*.98,len=L+e0+e1;
 const pr=u=>{const z=u*len-e0;const k=cl(z/L);let r=lerp(r0,r1,k)*(1-.085*sin(cl(k)*PI)**1.0);if(o.tip)r*=1+.06*exp(-(((k-.62)/.2)**2));if(z<0)r=r0*sqrt(max(0,1-(z/r0)**2));const zt=o.tip?L-r1*1.02:L;if(z>zt){const q=(z-zt)/(o.tip?r1*1.02:r1);r=(o.tip?pr1:r1)*sqrt(max(0,1-q*q))}return[z,max(r,1e-4)]};const pr1=r1;
 const pts=u=>{const e=u<.5?.5*(1-cos(u*PI)*1)+0:.5*(1-cos(u*PI));return lerp(u,e,.65)};
 const g=surf((v,uu)=>{const u=pts(uu),[z,r]=pr(u),q=v*2*PI,cs=cos(q),sn=sin(q),k=cl(z/L);const pad=cs<0?(o.tip?.16:.1)*exp(-(((k-(o.tip?.55:.5))/.28)**2))*-cs:0,flatB=cs>0?-.05*cs:0,R1=r*(1+pad+flatB);return[A.x+t.x*z+(side.x*cs+up.x*sn)*R1,A.y+t.y*z+(side.y*cs+up.y*sn)*R1,A.z+t.z*z+(side.z*cs+up.z*sn)*R1]},R,S,true);
 const out=[shade(g,(x,y,z)=>{const p=V(x,y,z).sub(A),h=p.dot(t),c=p.dot(side);let k=0;for(const q of o.tip?[0]:o.base?[L]:[0,L]){k=max(k,c<0?.2*exp(-(((h-q)/(r0*.22))**2)):.13*max(exp(-(((h-q-.017)/.008)**2)),exp(-(((h-q+.017)/.008)**2))))}return .92-k})];
 if(o.tip){const c=A.clone().addScaledVector(t,L-r1*.95).addScaledVector(side,r1*.76),m=new T.Matrix4().makeBasis(up,side,t),n=surf((v,w)=>{const q=v*2*PI,rr=w;const x=cos(q)*rr*r1*.62,z=sin(q)*rr*r1*.86,y=r1*.2*(1-(x/(r1*.8))**2)+(rr>.86?-(rr-.86)*r1*1.6:0)-(z<0?-z*.05:0);return[x,y,z]},12,4,true);n.applyMatrix4(m);n.translate(c.x,c.y,c.z);out.push(sh(n,1))}
 return J(out)}
function sleeve(){ // heavy wool, creased at the elbow and pushed up behind the cuff
 const pr=t=>lerp(.43,.325,ss(0,.85,t))*(1+.07*exp(-(((t-.78)/.06)**2)));
 return shade(surf((v,t)=>{const q=v*2*PI,z=.12-t*1.42,fold=.022*sin(t*26+sin(q)*2.2+cos(q*2)*.8)*(.35+.65*ss(.45,.8,t))*(1-ss(.8,.86,t))+.03*sin(t*9+q)*(1-t)+.012*sin(q*5+t*4),r=pr(t)+fold;return[sin(q)*r*.92,cos(q)*r+.03*sin(t*3)-.03,z]},22,26,true),(x,y,z)=>1-.2*max(0,sin((.12-z)/1.42*26+1.2))*ss(.3,1,(.12-z)/1.42))}
export default k=>[1,-1].map(s=>{const m=bones(k.model(s>0?'hands_right':'hands_left',{height:2.9}),s),X=g=>s>0?g:mirror(g),skin={color:'#eebd9b',slot:'skin',shape:'Ball',shadow:false,ao:false};
 m.piece('sleeve','Forearm',X(sleeve()),{color:'#4b5b86',slot:'sleeve',mat:'Fabric',shape:'Cylinder',shadow:false});
 // turned-back cuff: double wall, a V notch on the outside, wavy edge
 const cuff=(o,z0,z1,r0,r1)=>surf((v,t)=>{const q=v*2*PI,n=exp(-(((q-1.9)/.13)**2)),c=t*2-1,e=1-c*c;const r=(t<.5?lerp(r0,r1,t*2):lerp(r1-.055,r0-.05,t*2-1))+o+(t>.3&&t<.7?.012:0);const z=t<.5?lerp(z0,z1,t*2):lerp(z1,z0,t*2-1);return[sin(q)*r*.94,cos(q)*r-.01,z+n*(z1<z0?.17:-.17)*(1-abs(c))]},26,8,true);
 m.piece('cuff','Forearm',X(cuff(0,-1.07,-1.5,.375,.425)),{color:'#7c1526',slot:'cuff',mat:'Fabric',shape:'Cylinder',shadow:false});
 const at=(q,z,r)=>[sin(q)*r*.94,cos(q)*r-.01,z],btn=(q,z,r)=>{const[x,y,zz]=at(q,z,r);const g=lathe([[.0,.05],[.024,.046],[.034,.03],[.046,.034],[.054,.02],[.05,0]],10);g.applyQuaternion(new T.Quaternion().setFromUnitVectors(V(0,1,0),V(sin(q),cos(q),0)));g.translate(x,y,zz);return g};
 const braid=(z,r,w)=>surf((v,t)=>{const q=v*2*PI,a=t*2*PI;const n=exp(-(((q-1.9)/.13)**2))*.17*ss(-1.1,-1.5,z);return[sin(q)*(r+cos(a)*w*.55)*.94,cos(q)*(r+cos(a)*w*.55)-.01,z+n+sin(a)*w+.006*sin(q*22)]},38,4,true);
 m.piece('trim','Forearm',X(J(braid(-1.465,.428,.02),braid(-1.39,.427,.013),[-1.16,-1.29].map((z,i)=>btn(.95,z,.392+i*.012)),btn(-.75,-1.225,.396))),{color:'#e0b152',slot:'trim',mat:'Metal',shape:'Cylinder',shadow:false});
 m.piece('linen','Forearm',X(shade(surf((v,t)=>{const q=v*2*PI,c=t*2-1,w=.02*sin(q*7+sin(q*2)*2)*ss(0,.6,1-abs(c)),r=(t<.5?.255:.19)+w+(1-abs(c))*.045;return[sin(q)*r*.9,cos(q)*r-.005,-1.42-(1-abs(c))*.23+.012*sin(q*5)]},30,6,true),(x,y,z)=>lerp(1,.7,ss(-1.6,-1.45,z)))),{color:'#efe3c6',slot:'linen',mat:'Fabric',shape:'Cylinder',shadow:false});
 m.piece('palm','Hand',X(palm()),{...skin,shape:'Block'});
 m.piece('thumb1','Thumb1',X(bone3(TH[0],TH[1],.105,.09,{nx:.75,ny:.66,base:1})),skin);m.piece('thumb2','Thumb2',X(bone3(TH[1],TH[2],.09,.079,{nx:.75,ny:.66,tip:1})),skin);
 for(const{n,p,r}of joints)for(let i=0;i<3;i++)m.piece(n.toLowerCase()+(i+1),n+(i+1),X(bone3(p[i],p[i+1],r*[1,.93,.86][i],r*[.93,.86,.78][i],{tip:i==2,base:i==0})),skin);
 if(s<0){const[a,b]=[joints[0].p[1],joints[0].p[2]],w=[];for(let i=0;i<4;i++){const t=.18+i*.21,g=tor(.084,.018,14,5);g.scale(1,1,1.5);g.rotateX([.15,-.2,.1,-.1][i]);g.rotateY(.4);g.translate(lerp(a[0],b[0],t),lerp(a[1],b[1],t),lerp(a[2],b[2],t));w.push(g)}w.push(limb([[a[0]+.07,a[1]+.03,a[2]-.07],[a[0]+.1,a[1]+.07,a[2]-.05],[a[0]+.1,a[1]+.12,a[2]-.02]],t=>.012,6,4));m.piece('bandage','Index2',X(J(w)),{color:'#e9dcc0',slot:'linen',mat:'Fabric',shape:'Cylinder',shadow:false})}
 return bake(m,{own:true,floor:false,k:.35,res:30})});
