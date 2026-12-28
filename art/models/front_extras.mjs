// What the player buys and then sees from the street. sandwich_board: "WANDS. Pip insisted on the full stop." Stands on y=0, faces -Z, written on both sides.
import {J,put,cb,rod,limb,tor,ball,shade,rng,bake,V,T,sin,cos,PI,abs,n2,lerp,Soup,board,letters,finish,plate,starG} from './front_lib.mjs';
export default k=>{const out=[];
 {const R=rng(77),m=k.model('front_board',{height:3.7,pack:'frontd'}).bone('Root',null,[0,0,0]),W=2.5,H=3.55,TILT=.235,wood=[],slate=[],chalk=[],gold=[],iron=[],rope=[];
  // one leaf, upright, front at z = 0 looking to -Z; then leaned about the hinge
  const leaf=back=>{const q=g=>put(put(g,0,-H,0),0,H,0,(back?1:1)*TILT,0,0),turn=g=>back?put(q(g),0,0,.0,0,PI,0):q(g),add=(L,g)=>L.push(turn(put(g,0,0,-.05)));
   const rail=(p,a,w,l)=>{const b=board([0,0,0],l,w,0,R,{nails:[]});return put(put(b.wood,0,0,0,0,0,a),p[0],p[1],-.03)};
   for(const s of[-1,1])add(wood,rail([s*(W/2-.13),H/2-.2+R.r(-.03,.03)],PI/2+R.r(-.012,.012),.3,H+.42));
   add(wood,rail([0,H-.2],R.r(-.012,.012),.36,W+.12));add(wood,rail([0,.62],R.r(-.015,.015),.3,W-.1));
   // slate: chipped, with old chalk wiped into it
   const S=new Soup(),nx=22,ny=24,x0=-W/2+.2,x1=W/2-.2,y0=.72,y1=H-.32,f=(i,j)=>{const x=lerp(x0,x1,i/nx),y=lerp(y0,y1,j/ny);return[x,y,-.02-.02*n2(x*3,y*3)]},c=(i,j)=>.62+.5*n2(i*.22+3,j*.09+i*.05)+.28*n2(i*.9,j*.8);
   for(let i=0;i<nx;i++)for(let j=0;j<ny;j++)S.quad(f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1),[c(i,j),c(i+1,j),c(i+1,j+1),c(i,j+1)],[0,0,-1]);add(slate,S.geo());
   add(gold,letters('WANDS.',.265,dx=>(u,v,t)=>[dx+u,2.55+v+.03*sin((dx+u)*3),-.06+t*.4]));
   // a wand in chalk, its tip throwing stars, and an arrow to the door
   const line=(p,w)=>limb(p.map(a=>[a[0],a[1],-.055]),t=>w*(1-.35*abs(sin(t*9+p[0][0]*7))),18,5);
   add(chalk,line([[.72,1.2],[.1,1.62],[-.42,1.98]],.034));add(chalk,line([[.76,1.17],[.6,1.28],[.46,1.38]],.062));
   for(const[x,y,r]of[[-.58,2.08,.11],[-.82,1.86,.06],[-.72,1.58,.045],[-.32,2.2,.05]])add(chalk,put(starG(r,4,.36,.02,false),x,y,-.05));
   const d=back?-1:1;add(chalk,line([[-.75*d,1.0],[0,.92],[.72*d,1.02]],.026));
   for(const s of[-1,1])add(iron,put(cb(.2,.34,.05,.02),s*.8,H-.12,-.17));for(const[x,y]of[[-1.12,H-.2],[1.12,H-.2],[-1.1,.62],[1.1,.62]])add(iron,put(ball(.055,.055,.03,8,5),x,y,-.2))};
  leaf(0);leaf(1);
  const zf=y=>-(H-y)*sin(TILT);iron.push(put(rod([-1,H-.0,0],[1,H-.0,0],.055),0,0,0));
  for(const s of[-1,1])rope.push(limb([[s*1.15,1.1,zf(1.1)],[s*1.17,.86,zf(1)*.4],[s*1.17,.82,0],[s*1.17,.86,-zf(1)*.4],[s*1.15,1.1,-zf(1.1)]],()=>.04,16,6));
  const o={still:true};finish(m,'wood',wood,{...o,color:'#7a5232',mat:'Wood'});finish(m,'slate',slate,{...o,color:'#2c3336',mat:'Slate',shadow:false});finish(m,'letters',gold,{...o,color:'#f0dfb2',mat:'SmoothPlastic',shadow:false});finish(m,'chalk',chalk,{...o,color:'#d9ded6',mat:'SmoothPlastic',shadow:false});finish(m,'iron',iron,{...o,color:'#4a4744',mat:'CorrodedMetal',shadow:false});finish(m,'rope',rope,{...o,color:'#b59a6a',mat:'Fabric',shadow:false});
  bake(m,{floor:true,k:.6,res:90,reach:2});out.push(m)}
 return out};
