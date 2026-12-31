// What lies on a bank under trees (first night). Owner: nights. Each is one patch, about 13 long (X) by 9, made to be laid on a slope a little sunk: many small things in two or three pieces, so that a phone draws a few parts, not hundreds
// night_bank_fern: bracken and fern over drifted leaves · night_bank_log: a birch that came down years ago, moss on it, ferns at its ends · night_bank_stone: stones pushed up by roots, moss, tussocks
import {Bag} from './_wild.mjs';import {noise,bark} from './_nature.mjs';import {photo} from './_real.mjs';
export default k=>{const{V,rng,lerp,ss,sin,cos,PI,min,max,abs,surf,shade,merge,put}=k,UP=V(0,1,0),out=[],TAU=2*PI;
 const mod=(n,h)=>{const m=k.model(n,{height:h,pack:'night3'});m.bone('Root',null,[0,0,0]);out.push(m);return m},add=(m,id,b,o={})=>{if(b.tris)m.piece(id,'Root',b.geo(),{mat:'LeafyGrass',shadow:false,ao:false,color:'#ffffff',...o})};
 const LEAF=['brown','russet','dark','tan','rust','ochre'];
 const litter=(L,R,n,rx,rz,f)=>{for(let i=0;i<n;i++){const a=R()*TAU,d=Math.sqrt(R()),x=cos(a)*d*rx,z=sin(a)*d*rz;L.leaf(R.pick(LEAF),V(x,.05+R.r(0,.10)+(f?f(x,z):0),z),R()*TAU,V(R.r(-.5,.5),1,R.r(-.5,.5)).normalize(),R.r(.35,.75),{curl:R.r(.1,.6),fold:R.r(.1,.5),st:2,c:R.r(.6,1),lobes:0})}};
 const fern=(L,R,x,z,s,n=6)=>{for(let i=0;i<n;i++){const a=i*2.4+R.r(-.3,.3);L.frond(i%3?'fern_a':'fern_b',V(x+cos(a)*.08,-.04,z+sin(a)*.08),a,R.r(1.7,2.7)*s,{n:7,rise:R.r(.4,.95),c:R.r(.65,1),wide:.3})}};
 const brk=(B,R,x,z,s,sp,n=5)=>{for(let i=0;i<n;i++){const a=i*2.4+R.r(-.4,.4),h=lerp(.3,1.5,R())*s,D=V(cos(a),0,sin(a)),top=V(x+D.x*h*.45,h,z+D.z*h*.45),d=D.clone().add(V(0,R.r(-.1,.8),0)).normalize(),l=R.r(1.6,2.7)*s,up=UP.clone().add(V(R.r(-.35,.35),0,R.r(-.35,.35))).normalize(),p=R.pick(sp);for(const f of[1,-1])B.spray(p,top,d,up.clone().multiplyScalar(f),l,{c:q=>(f>0?1:.55)*lerp(.5,1.05,ss(.1,2,q.y)),cup:f*.3,n:V(D.x*.35,f>0?.9:.25,D.z*.35)})}};
 {const m=mod('night_bank_fern',2.6),R=rng(5),L=new Bag(R,'leaves'),B=new Bag(R,'sprays');
  for(const[x,z,s,g]of[[-4.6,-1.2,1.1,1],[-1.2,1.7,.95,0],[2.1,-1.6,1.2,0],[5.0,1.1,.9,1],[.4,-3.2,.8,0]])brk(B,R,x,z,s,g?['brk_a','brk_c']:['brk_b','brk_b','brk_a']);
  for(const[x,z,s]of[[-3,2.9,.9],[3.6,2.5,1],[-.6,-.6,.75]])fern(L,R,x,z,s);
  litter(L,R,60,6.8,4.4);for(let i=0;i<9;i++)L.tuft(V(R.r(-6,6),0,R.r(-4,4)),{n:7,h:R.r(.7,1.3),r:.2,lean:.8,w:.07,seg:2,c:R.r(.6,.9)});
  L.twig([V(-5.5,.15,-3),V(-3.2,.3,-2.3),V(-1.2,.12,-2.6),V(1.2,.25,-2.2)],.09,.03,{c:.8});add(m,'low',L);add(m,'bracken',B)}
 {const m=mod('night_bank_log',2.2),R=rng(9),L=new Bag(R,'leaves'),W=new Bag(R,'birch'),B=new Bag(R,'sprays');const ax=t=>V(lerp(-5.8,5.6,t),.34-.35*ss(.75,1,t)+.12*sin(t*5),.7*sin(t*2.4+.4)-.5);
  W.limb([0,.2,.4,.6,.8,1].map(ax),t=>lerp(.82,.6,t)*(1+.05*sin(t*23)),16,11,{wob:bark(9,.08,3),tile:4,c:(p,n)=>lerp(.35,1,ss(-.5,.7,n.y))*(.85+.2*noise(p.x,p.y,p.z))});
  for(const[t,a,l]of[[.3,1.1,1.5],[.62,2.2,1.1]]){const p=ax(t),d=V(.3*cos(a*3),sin(a),cos(a)).normalize();W.limb([p,p.clone().addScaledVector(d,l*.6),p.clone().addScaledVector(d,l*1.1).add(V(.2,.1,0))],s=>lerp(.22,.07,s),4,6,{tile:3,c:.8})}
  for(let i=0;i<13;i++){const t=R.r(.04,.9),p=ax(t),a=R.r(-.9,.9),r=lerp(.82,.6,t);L.cushion(p.add(V(0,cos(a)*r*.95,sin(a)*r*.95)),R.r(.35,.9),R.r(.25,.5),R.r(.12,.24),{up:V(0,cos(a),sin(a)),c:R.r(.6,.95),nu:8,nv:2})}
  for(const[x,z,s]of[[-6,1,1],[-4.4,-2,.8],[4.9,1.4,1.05],[1.2,1.9,.8],[2.6,-2.2,.7]])fern(L,R,x,z,s);brk(B,R,-1.9,2.6,.9,['brk_b','brk_a'],5);brk(B,R,6,-1.6,1,['brk_b'],5);
  litter(L,R,55,6.8,3.8,(x,z)=>.45*Math.exp(-(((z-.9-.7*sin((x+5.8)/11.4*2.4+.4)+.5)/.45)**2)));add(m,'log',W,{mat:'Wood',color:'#cfc6ba'});add(m,'low',L);add(m,'bracken',B)}
 {const m=mod('night_bank_stone',1.8),R=rng(14),L=new Bag(R,'leaves');
  // stones: split along their beds, corners worn (made here: the scanned ones are three thousand triangles each)
  const st=[];for(const[x,y,z,a,b,c]of[[-3.4,.35,-.4,1.8,1.25,1.3],[-.9,.15,1.5,1.05,.75,.95],[3.1,.3,-.9,1.4,1.05,1.05],[1.2,.05,-2.2,.7,.5,.6],[4.9,.05,1.6,.6,.45,.55],[-5.6,0,2.1,.5,.4,.5]]){const P=[...Array(11)].map(()=>{const A=R()*TAU,Y=R.r(-1,1),r=Math.sqrt(1-Y*Y);return[cos(A)*r,Y,sin(A)*r,R.r(.6,.98)]}),yaw=R()*6;st.push(put(shade(surf((u,v)=>{const A=u*TAU,t=v*PI,X=sin(t)*cos(A),Y=-cos(t),Z=sin(t)*sin(A);let q=1;for(const p of P){const d=X*p[0]+Y*p[1]+Z*p[2];if(d>.05)q=min(q,p[3]/d)}q*=1+.05*(noise(X*4+x,Y*4,Z*4)-.5)+.03*(noise(X*11,Y*11,Z*11+x)-.5);return[X*q*a,Y*q*b,Z*q*c]},16,11,true),(X,Y,Z)=>lerp(.42,1,ss(-.5,.7,Y/b))*(.85+.3*noise(X*2,Y*2,Z*2+x))),x,y,z,R.r(-.15,.15),yaw,R.r(-.2,.2)));
   for(let i=0;i<3;i++){const A=R()*TAU,d=Math.sqrt(R())*.55;L.cushion(V(x+cos(A)*d*a,y+b*(.92-.5*d*d)-.06,z+sin(A)*d*c),R.r(.25,.6)*a*.6,R.r(.25,.5)*a*.6,R.r(.1,.18),{up:V(cos(A)*d*.6,1,sin(A)*d*.6).normalize(),c:R.r(.6,.95),nu:8,nv:2})}}
  const sg=photo(merge(...st),'boulder',4);sg.userData={skin:'boulder'};
  for(let i=0;i<12;i++)L.tuft(V(R.r(-6,6),-.02,R.r(-3.8,3.8)),{n:9,h:R.r(.7,1.6),r:.26,lean:.8,w:.07,seg:2,c:R.r(.55,.9)});for(const[x,z,s]of[[-5.4,1.8,.9],[1.2,.4,.7],[5.6,-1.4,.95]])fern(L,R,x,z,s);litter(L,R,55,6.8,4.2);m.piece('stone','Root',sg,{mat:'Slate',color:'#d9d5cc',shadow:false,ao:false,shape:'Block'});add(m,'low',L)}
 return out}
