// Step 3 of the ladder: THE WAGON. A showman's living wagon on four wheels: plank body, a serving hatch along the front with its shutter propped up as an awning and its flap let down as the counter,
// a bow top of canvas over ash hoops, a footboard and shafts at the driver's end. Built to THE BAR from the start (talk/07_THE_BAR.md): every board is its own piece of wood wearing a photograph. Owner: old PM chat.
// Origin = ground under its middle. Length along X (13), customers to -Z. Counter top y 3.62 (the same as cart_big), z -2.1 to -3.55. Floor y 2.7. Wheel hubs at x ±4.3, y 1.74, z ±2.62 (the map puts cart_wheel_a/b there at 1.45).
//   wagon_body    boards, frame, painted trim, iron         wagon_top    the hoops and the canvas
import {T,V,sin,cos,PI,abs,min,max,exp,floor,hypot,sqrt,lerp,cl,ss,rbox} from '../lib/kit.mjs';
const h1=n=>{const s=sin(n*127.1+3.7)*43758.5453;return s-floor(s)};
const h3=(x,y,z)=>{const s=sin(x*127.1+y*311.7+z*74.7)*43758.5453;return s-floor(s)};
const vn=(x,y,z)=>{const xi=floor(x),yi=floor(y),zi=floor(z),f=t=>t*t*(3-2*t),u=f(x-xi),v=f(y-yi),w=f(z-zi);let r=0;for(let i=0;i<8;i++){const a=i&1,b=i>>1&1,c=i>>2&1;r+=h3(xi+a,yi+b,zi+c)*(a?u:1-u)*(b?v:1-v)*(c?w:1-w)}return r*2-1};
const fbm=(x,y,z)=>vn(x,y,z)*.6+vn(x*2.1+7,y*2.1,z*2.1)*.28+vn(x*4.3,y*4.3+3,z*4.3)*.12;
export class Bag{constructor(skin){this.skin=skin;this.P=[];this.N=[];this.U=[];this.C=[];this.n=0}
 tri(a,b,c){for(const[p,n,u,w,k]of[a,b,c]){this.P.push(p.x,p.y,p.z);this.N.push(n.x,n.y,n.z);this.U.push(u,w);const g=cl(k,0,1.25);this.C.push(g,g,g)}}
 get tris(){return this.P.length/9}
 grid(f,nu,nv,o={}){const e=1e-3,pt=(u,v)=>V(...f(u,v)),rows=[];let last=V(0,1,0);
  for(let i=0;i<=nu;i++){const row=[];for(let j=0;j<=nv;j++){const u=i/nu,v=j/nv,p=pt(u,v),du=pt(min(1,u+e),v).sub(pt(max(0,u-e),v)),dv=pt(u,min(1,v+e)).sub(pt(u,max(0,v-e)));let n=du.cross(dv);if(n.lengthSq()<1e-16){/* the hub of a round end: every spoke meets there and nothing says which way it looks. Ask a little further out (front, 2 Jan: a black star on every sawn log) */const q=u<.5?min(1,u+.06):u-.06;n=pt(min(1,q+e),v).sub(pt(q-e,v)).cross(pt(q,v+e*5).sub(pt(q,v-e*5)));if(n.lengthSq()<1e-18)n=last.clone();else n.normalize()}else n.normalize();if(o.flip)n.negate();last=n;const[s,t]=o.uv?o.uv(u,v,p):[u,v];row.push([p,n,s,t,typeof o.c=='function'?o.c(u,v,p,n):o.c??1])}rows.push(row)}
  for(let i=0;i<nu;i++)for(let j=0;j<nv;j++){const a=rows[i][j],b=rows[i+1][j],c=rows[i+1][j+1],d=rows[i][j+1];for(const[x,y,z]of[[a,b,c],[a,c,d]]){const fn=y[0].clone().sub(x[0]).cross(z[0].clone().sub(x[0]));if(fn.lengthSq()<1e-14)continue;if(fn.dot(x[1].clone().add(y[1]).add(z[1]))<0)this.tri(x,z,y);else this.tri(x,y,z)}}return this}
 add(g,o={},m=null){g=g.index?g.toNonIndexed():g;if(!g.attributes.normal)g.computeVertexNormals();const P=g.attributes.position,N=g.attributes.normal,nm=m&&new T.Matrix3().getNormalMatrix(m),q=[];
  for(let i=0;i<P.count;i++){const p=V(P.getX(i),P.getY(i),P.getZ(i)),n=V(N.getX(i),N.getY(i),N.getZ(i)),[s,t]=o.uv?o.uv(p,n):[p.x,p.y];if(m){p.applyMatrix4(m);n.applyMatrix3(nm).normalize()}q.push([p,n,s,t,typeof o.c=='function'?o.c(p,n):o.c??1])}
  for(let i=0;i<q.length;i+=3)this.tri(q[i],q[i+1],q[i+2]);return this}
 // ONE BOARD: its own length of wood (its own place on the photograph), edges eased, never quite square to its neighbours. grain = the axis the wood runs along
 board(cx,cy,cz,sx,sy,sz,grain='x',o={}){const id=this.n++,sd=o.seed??id,TILE=o.tile||4.6,r=min(.035,sx*.3,sy*.3,sz*.3),g=rbox(sx,sy,sz,r,1),tone=(o.tone??1)*(.84+.22*h1(sd*3.1)),ou=h1(sd*1.7)*3,ov=h1(sd*2.3)*3,ax=['x','y','z'];
  const m=new T.Matrix4().makeRotationFromEuler(new T.Euler((o.rx||0)+(h1(sd*5.1)-.5)*.012,(o.ry||0)+(h1(sd*6.3)-.5)*.012,(o.rz||0)+(h1(sd*7.7)-.5)*.012)).setPosition(cx,cy,cz);
  return this.add(g,{uv:(p,n)=>{const an=[abs(n.x),abs(n.y),abs(n.z)],f=ax[an.indexOf(max(...an))];if(f==grain){const[a,b]=ax.filter(k=>k!=grain);return[p[a]/TILE*2.5+ou,p[b]/TILE*2.5+ov]}const ac=ax.find(k=>k!=grain&&k!=f);return[p[ac]/TILE+ou+(f=='y'?.21:0),p[grain]/TILE+ov]},
   c:(p,n)=>tone*(o.c?o.c(p,n):1)},m)}
 geo(){const g=new T.BufferGeometry();for(const[k,a,n]of[['position',this.P,3],['normal',this.N,3],['color',this.C,3],['uv',this.U,2]])g.setAttribute(k,new T.Float32BufferAttribute(a,n));if(this.skin)g.userData.skin=this.skin;return g}}
export default k=>{const out=[];
 const L=13,X0=-L/2,X1=L/2,ZF=-2.1,ZB=2.1,FL=2.7,TOP=6.4,CT=3.62,HX=4.5,HT=6.02; // hatch from the counter (CT) to HT, between x ±HX
 const walls=new Bag('beam'),deck=new Bag('beam'),frame=new Bag('beam'),paint=new Bag('board'),iron=new Bag(null);
 const low=(p)=>lerp(.62,1,ss(1.6,2.9,p.y)); // the dark under the wagon
 // ── undercarriage: two sills, bearers, two axle beds ──
 for(const z of[-1.72,1.72])frame.board(0,2.36,z,L+.5,.36,.3,'x',{c:low});
 for(let i=0;i<6;i++)frame.board(X0+.6+i*(L-1.2)/5,2.16,0,.24,.2,4.0,'z',{c:low});
 for(const x of[-4.3,4.3]){frame.board(x,1.9,0,.4,.36,5.0,'z',{c:low});frame.board(x,2.1,0,.7,.14,3.7,'z',{c:low});for(const z of[-1.5,1.5])iron.add(new T.BoxGeometry(.5,.5,.07),{c:.9},new T.Matrix4().makeTranslation(x,2.0,z))}
 // ── floor: boards across the wagon ──
 for(let i=0;i<8;i++)deck.board(X0+L/16+i*L/8,FL-.07,0,L/8-.03,.13,4.24,'z',{tone:.8});
 // ── walls: horizontal boards, butted at staggered joints ──
 const ROW=(TOP-FL)/9; // nine boards high
 for(let r=0;r<9;r++){const y=FL+ROW*(r+.5),hgt=ROW-.022;
  const j=-1.4+h1(r*9.1)*2.8; // the back wall: two lengths, the joint wanders
  walls.board((X0+j)/2,y,ZB,j-X0-.02,hgt,.11,'x');walls.board((j+X1)/2,y,ZB,X1-j-.02,hgt,.11,'x');
  for(const x of[X0,X1])walls.board(x,y,0,.11,hgt,ZB-ZF-.14,'z');
  const yLo=y-hgt/2,yHi=y+hgt/2;
  if(yHi<=CT+.03){const j2=-2+h1(r*4.3)*4;walls.board((X0+j2)/2,y,ZF,j2-X0-.02,hgt,.11,'x');walls.board((j2+X1)/2,y,ZF,X1-j2-.02,hgt,.11,'x')}  // under the counter
  else if(yLo>=HT-.03)walls.board(0,y,ZF,L-.02,hgt,.11,'x');                                                                                // over the hatch
  else{const y0=max(yLo,CT),y1=min(yHi,HT);for(const e of[-1,1])walls.board(e*(HX+X1)/2,(yLo+yHi)/2,ZF,X1-HX-.04,hgt,.11,'x');if(yLo<CT)walls.board(0,(yLo+CT)/2,ZF,2*HX,CT-yLo-.01,.11,'x')}}
 // ── frame: corner posts, hatch jambs, plates, the counter's lip ──
 for(const x of[X0,X1])for(const z of[ZF,ZB])frame.board(x,(FL+TOP)/2+.02,z,.3,TOP-FL+.3,.3,'y');
 for(const e of[-1,1])frame.board(e*(HX+.1),(CT+HT)/2,ZF-.02,.24,HT-CT+.3,.22,'y');
 for(const z of[ZF,ZB])frame.board(0,TOP+.1,z,L+.36,.22,.3,'x');
 for(const x of[X0,X1])frame.board(x,TOP+.1,0,.3,.22,ZB-ZF,'z');
 frame.board(0,HT+.1,ZF-.03,2*HX+.4,.2,.2,'x');
 // ── the counter: the flap let down on two turned legs, battens under it ──
 for(let i=0;i<4;i++)deck.board(0,CT-.06,ZF-.2-i*.365,2*HX-.1-(i==3?.16:0),.12,.35,'x',{tone:1.08});
 for(const x of[-3.2,0,3.2])frame.board(x,CT-.17,ZF-.72,.22,.1,1.36,'z');
 for(const e of[-1,1]){const B=frame;B.grid((u,v)=>{const y=u*(CT-.2),a=v*2*PI,r=.085*(1+.35*exp(-((y-2.6)**2)/.02)+.3*exp(-((y-1.1)**2)/.03)-.15*exp(-((y-1.85)**2)/.2))*(u>.98?1.5:1);return[e*3.9+cos(a)*r+.1*e*(1-u),y,ZF-1.42+sin(a)*r-.1*(1-u)]},22,8,{uv:(u,v)=>[v*.4+e,u*.8],c:(u,v,p)=>lerp(.6,1,ss(0,1,p.y))})}
 // ── the shutter, propped up as an awning on two iron stays; painted outside ──
 { const HY=HT+.06,ang=.38,W=2*HX+.3,D=2.15,m=new T.Matrix4().makeTranslation(0,HY,ZF-.1).multiply(new T.Matrix4().makeRotationX(ang));
  for(let i=0;i<6;i++){const z=-(i+.5)*D/6,tmp=new Bag('board');tmp.n=40+i;const g=tmp.board(0,0,z,W,.09,D/6-.02,'x',{tone:1});paint.P.push(...[]);
   // move the board by the hinge: rebuild through add with the matrix
   const q=g.geo();paint.add(q,{uv:(p)=>[p.z/5+i*.17,p.x/5+i*.31],c:(p,n)=>(.8+.2*h1(i*7.7))*(n.y<0?.55:1)},m)}
  for(const x of[-3.6,0,3.6])frame.add(rbox(.2,.1,D-.2,.03,1),{uv:(p)=>[p.x/4+x,p.z/4],c:.7},m.clone().multiply(new T.Matrix4().makeTranslation(x,-.1,-D/2)));
  for(const e of[-1,1]){const a=V(e*(HX+.1),CT+1.0,ZF-.1),b=V(e*(HX+.1),HY,ZF-.1).add(V(0,-sin(ang)*-1*0,0)).add(V(0,sin(ang)*(D-.3),-cos(ang)*(D-.3))),d=b.clone().sub(a),len=d.length(),g=new T.CylinderGeometry(.035,.035,len,6);
   iron.add(g,{c:.8},new T.Matrix4().makeRotationFromQuaternion(new T.Quaternion().setFromUnitVectors(V(0,1,0),d.clone().normalize())).setPosition(a.clone().add(b).multiplyScalar(.5)))}
  for(const x of[-3.4,-1.1,1.1,3.4]){iron.add(new T.BoxGeometry(.16,.5,.04),{c:.8},new T.Matrix4().makeTranslation(x,HY+.14,ZF-.09));iron.add(new T.BoxGeometry(.14,.04,.6),{c:.8},new T.Matrix4().makeTranslation(x,CT+.005,ZF-.3))}}
 // ── painted trim: a fascia under the eaves, a waist rail, corner boards ──
 for(const z of[ZF-.09,ZB+.09])paint.board(0,TOP-.12,z,L+.3,.5,.07,'x',{seed:90+z,tile:5});
 paint.board(0,FL+.16,ZB+.08,L+.2,.3,.06,'x',{seed:95,tile:5});for(const e of[-1,1])paint.board(e*(HX+X1)/2+e*.1,CT+.02,ZF-.08,X1-HX+.2,.26,.06,'x',{seed:96+e,tile:5});
 // ── the driver's end: footboard on brackets, a dash board, the shafts down on a prop ──
 deck.board(X1+.75,FL+.05,0,1.3,.12,3.5,'z',{tone:.9});for(const z of[-1.3,1.3])frame.board(X1+.6,FL-.25,z,1.1,.14,.16,'x',{rz:-.35});
 walls.board(X1+1.38,FL+.5,0,.09,.8,3.5,'z');
 const shafts=new Bag('beam'); // their own piece: in town the map leaves them off (the horse is long gone and the lane is narrow)
 for(const z of[-1.15,1.15])shafts.grid((u,v)=>{const x=X1+.2+u*7.2,a=v*2*PI,r=lerp(.13,.085,u),y=lerp(2.2,.55,ss(0,1,u)**1.2)+.12*sin(u*PI);return[x,y+sin(a)*r,z*(1-.12*u)+cos(a)*r]},30,8,{uv:(u,v)=>[v*.4+z,u*7.2/4.6],c:(u,v,p,n)=>lerp(.7,1,ss(-.5,.5,n.y))});
 shafts.board(X1+6.9,.42,0,.2,.2,2.6,'z');for(const z of[-.6,.6])shafts.board(X1+6.6,.22,z,.16,.5,.16,'y',{rz:.3});
 // ── gables: upright boards filling the bow at each end ──
 const arch=z=>6.5+2.62*sqrt(max(0,1-(z/2.22)**2))**.92;
 for(const x of[X0,X1])for(let i=0;i<10;i++){const z=ZF+.21+i*.42,hh=arch(z)-TOP-.24;if(hh>.1)walls.board(x,TOP+.2+hh/2,z,.09,hh,.4,'y',{seed:200+i+x})}
 // ── the bow top: ash hoops, canvas drawn over them and laced down ──
 const hoops=new Bag('beam'),canvas=new Bag('canvas'),HXs=[X0+.1,X0+2.65,X0+5.2,X1-5.2,X1-2.65,X1-.1];
 const arc=(a,r=0)=>[cos(a)*(2.2+r),6.5+(2.62+r)*max(0,sin(a))**.92+min(0,sin(a))*2.2];
 for(const x of HXs)hoops.grid((u,v)=>{const a=u*PI,[z,y]=arc(a),q=v*2*PI,nz=cos(a),ny=sin(a);return[x+cos(q)*.075,y+ny*sin(q)*.045,z+nz*sin(q)*.045]},26,6,{uv:(u,v)=>[v*.3+x,u*1.6],c:.8});
 const sag=x=>{let d=9;for(const h of HXs)d=min(d,abs(x-h));return .075*ss(0,1.2,d)};
 const cpt=(u,v)=>{const x=lerp(X0-.38,X1+.38,u),a=lerp(-.09,PI+.09,v),w=.022*fbm(x*1.3,v*9,2)+.015*sin(x*7+v*20)*sin(PI*v),[z,y]=arc(a,.07-sag(x)*sin(cl(a,0,PI))+w);return[x,y,z*(1+.02*(a<0||a>PI?1:0))]};
 canvas.grid(cpt,64,40,{uv:(u,v)=>[u*13.8/2.6,v*7.6/2.6],c:(u,v,p,n)=>(.86+.14*fbm(u*9,v*6,5))*lerp(.78,1,ss(-.3,.6,n.y))*(1-.25*sag(p.x)/.075*0)*(1-.12*exp(-((abs(v-.5)*2-.93)**2)/.002))});
 canvas.grid((u,v)=>{const p=cpt(u,v),d=hypot(p[1]-7.2,p[2])||1;return[p[0],p[1]-(p[1]-7.2)/d*.03,p[2]-p[2]/d*.03]},64,40,{flip:true,uv:(u,v)=>[u*13.8/2.6,v*7.6/2.6],c:.55});
 const mk=(name,h,pieces)=>{const m=k.model(name,{height:h,pack:'wagon'});m.bone('Root',null,[0,0,0]);for(const[id,g,o]of pieces)m.piece(id,'Root',g.geo(),{shape:'Block',mat:'Wood',...o});out.push(m)};
 mk('wagon_body',6.7,[['walls',walls,{color:'#d8b991'}],['deck',deck,{color:'#e4cba6'}],['frame',frame,{color:'#a58a6c'}],['shafts',shafts,{color:'#a58a6c'}],['paint',paint,{color:'#6fa493'}],['iron',iron,{mat:'CorrodedMetal',color:'#2e2926',shadow:false}]]);
 mk('wagon_top',9.2,[['hoops',hoops,{color:'#c9b08f',shadow:false}],['canvas',canvas,{mat:'Fabric',color:'#f1e4c6'}]]);
 return out};
