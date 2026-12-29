// THE PLASTERED WALLS OF THE ROOMS, each one whole, with its own openings, from art/scans/room_walls.json (written by S.plaster in world/lib/shop_lib when a map asks for a wall that is not there yet: build the map, then art, then the map). Owner: third chat (talk/rooms.md)
//   room_wall_<id>   bottom centre at the origin, front to -Z, W x H x T. Pieces: face / back (sheet room_plaster), under (the bricks where plaster has come away), crack
// Nothing on them repeats: they belly, the corners are rubbed round, one or two holes a wall and not a dozen, damp from the floor, soot under the ceiling, a greasy tide at hand height beside every opening, cracks from the corners of the openings.
import fs from 'fs';import path from 'path';
import {T,V,sin,cos,PI,abs,min,max,exp,floor,hypot,sqrt,lerp,cl,ss} from '../lib/kit.mjs';import {noise} from './_nature.mjs';import {Bag} from './shop_real.mjs';
const F=path.resolve(import.meta.dirname,'../scans/room_walls.json');
export default k=>{const out=[];for(const w of fs.existsSync(F)?JSON.parse(fs.readFileSync(F)):[]){const{id,w:W,h:H,d:D}=w,holes=Array.isArray(w.holes)?w.holes:[],sd=id*7.31+2,R=k.rng(id*131+7);
 const m=k.model('room_wall_'+id,{height:H,pack:'rooms'});m.bone('Root',null,[0,0,0]);
 // distance into the wall from the nearest edge of an opening (the outer edges butt on other walls and stay sharp)
 const dh=(x,y)=>{let d=9;for(const[a,b,lo,hi]of holes){const dx=max(a-x,x-b),dy=max(lo-y,y-hi);d=min(d,max(dx,dy)>0?hypot(max(dx,0),max(dy,0)):max(dx,dy))}return d},inside=(x,y)=>holes.some(([a,b,lo,hi])=>x>a+1e-4&&x<b-1e-4&&y>lo+1e-4&&y<hi-1e-4);
 const lines=(a,b,step,cuts,zones)=>{const s=new Set([a,b]);for(const c of cuts)for(const o of[-.14,-.05,0,.05,.14])if(c+o>=a&&c+o<=b)s.add(+(c+o).toFixed(4));for(const[p,q]of zones)for(let t=max(a,p);t<=min(b,q);t+=.085)if(![...s].some(o=>abs(o-t)<.04))s.add(+t.toFixed(4));const l=[...s].sort((p,q)=>p-q),r=[l[0]];for(let i=1;i<l.length;i++){const n=max(1,Math.round((l[i]-l[i-1])/step));for(let j=1;j<=n;j++)r.push(lerp(l[i-1],l[i],j/n))}return r};
 const step=max(.34,sqrt(W*H/6500));
 for(const side of D<.3?[-1]:[-1,1]){const s2=sd+side*3.7;
  // where it has come down: near the floor, at a corner of an opening, or under the ceiling
  const spots=[];const n=1+(R()<.35?1:0);for(let i=0;i<n;i++){let x,y,t=0;do{x=R.r(-W/2+1.4,W/2-1.4);y=R()<.6?R.r(.6,2.4):R.r(H*.55,H-.8)}while((dh(x,y)<.9||spots.some(q=>hypot(q[0]-x,q[1]-y)<7))&&t++<40);spots.push([x,y,R.r(.55,1.25),R.r(.45,.95),R.r(0,9)])}
  const own={'2,-1':[-6.9,7.6,1.15,.8,3],'7,-1':[-7.5,3.4,1.2,.9,5],'3,-1':[9.4,8.6,.95,.7,2]}[id+','+side];if(own){spots.length=0;spots.push(own)} // where it can be seen, and only once in a room
  const X=lines(-W/2,W/2,step,holes.flatMap(h=>[h[0],h[1]]),spots.map(q=>[q[0]-q[2]*1.35,q[0]+q[2]*1.35])),Y=lines(0,H,step,holes.flatMap(h=>[h[2],h[3]]),spots.map(q=>[q[1]-q[3]*1.35,q[1]+q[3]*1.35]));
  const hole=(x,y)=>{let f=-1;for(const[a,b,rx,ry,q]of spots){const u=(x-a)/rx,v=(y-b)/ry;if(abs(u)<2.4&&abs(v)<2.4)f=max(f,1-hypot(u,v)+.38*noise(x*1.5+q,y*1.5,s2)+.16*noise(x*4.5,y*4.5+q,s2)+.05*noise(x*13,y*13,s2))}return f};
  const thin=min(.16,D*.45),dep=(x,y)=>{const e=min(1,min(W/2-abs(x),min(y,H-y))/.7),d=dh(x,y);return e*(.055*noise(x*.23+s2,y*.27,2)+.022*noise(x*.9,y*1.0,s2)+.007*noise(x*3.1,y*2.4,s2+4))-.1*(1-ss(0,.14,d))**2};
  const G=side<0?new Bag('room_plaster'):new Bag('room_plaster'),h0=[];
  const shade=(x,y)=>{const d=dh(x,y),run=noise(x*2.6+s2,y*.12,7),damp=ss(2.7,-.1,y+.9*noise(x*.6+s2,2,3)+.3*noise(x*2.2,y*.7,s2)),soot=ss(H-2.6,H+.2,y+.6*noise(x*.5,1,s2)),hand=exp(-(((y-3.6)/1.1)**2))*(1-ss(.2,1.5,d+.3*noise(x*2,y*2,s2)));
   let c=(1+.12*noise(x*.17+s2,y*.2,9)+.05*noise(x*.6,y*.5,s2+1))*(1-.42*damp)*(1-.38*soot)*(1-.2*hand)*(1-.1*max(0,run)*ss(H*.9,H*.3,y));const f=hole(x,y);c*=f>-.35?lerp(1,.8,ss(-.35,-.04,f))*(f>-.03?1.25:1):1;return c*(1-.25*(1-ss(0,.35,min(W/2-abs(x),H-y))))};
  const P=X.map(x=>Y.map(y=>{const f=hole(x,y),z=dep(x,y)-(f>0?.3*min(1,f/.12):0);return V(-side*0+x,y,side*(D/2-.04+z*1))}));
  const nrm=(i,j)=>{const a=P[max(0,i-1)][j],b=P[min(X.length-1,i+1)][j],c=P[i][max(0,j-1)],d=P[i][min(Y.length-1,j+1)],q=b.clone().sub(a).cross(d.clone().sub(c)).normalize();return side<0?q.negate():q};
  const vt=X.map((x,i)=>Y.map((y,j)=>{const wob=.5*noise(x*.11+s2,y*.11,5);return[P[i][j],nrm(i,j),(x+wob+id*2.7+side*1.9)/7,(-y+.5*noise(x*.13,y*.1+s2,8)+id*1.3)/7,shade(x,y)]}));
  const face=(a,b,c,d)=>{if(side<0){G.tri(a,c,b);G.tri(a,d,c)}else{G.tri(a,b,c);G.tri(a,c,d)}};
  for(let i=0;i<X.length-1;i++)for(let j=0;j<Y.length-1;j++){const cx=(X[i]+X[i+1])/2,cy=(Y[j]+Y[j+1])/2;if(inside(cx,cy))continue;if([[i,j],[i+1,j],[i,j+1],[i+1,j+1]].every(([p,q])=>hole(X[p],Y[q])>.14))continue;face(vt[i][j],vt[i+1][j],vt[i+1][j+1],vt[i][j+1])}
  m.piece(side<0?'face':'back','Root',G.geo(),{shape:'Block',mat:'Plaster',color:'#e9dfcf'});
  // the bricks behind
  const U=new Bag('brick');for(const[a,b,rx,ry]of spots){const w2=rx*2,h2=ry*2,g=(u,v)=>{const x=cl(a+(v-.5)*2*w2,-W/2,W/2),y=cl(b+(u-.5)*2*h2,0,H);return[x,y,side*(D/2-.04-thin+.02*noise(x*4,y*7,s2))]};
    const keep=U.P.length;U.grid(g,8,10,{flip:side<0?false:true,uv:(u,v,p)=>[p.x/6+id*.13,-p.y/6],c:(u,v,p)=>hole(p.x,p.y)>-.6?lerp(.5,.95,ss(0,.3,hole(p.x,p.y))):.4});
    // drop what lies under an opening, turn what faces inwards
    const Q=U.P;for(let i=keep;i<Q.length;i+=9){const cx=(Q[i]+Q[i+3]+Q[i+6])/3,cy=(Q[i+1]+Q[i+4]+Q[i+7])/3;if(dh(cx,cy)<.25)for(let j=0;j<9;j++)Q[i+j]=Q[i+j%3];else{const A=V(Q[i],Q[i+1],Q[i+2]),n=V(Q[i+3],Q[i+4],Q[i+5]).sub(A).cross(V(Q[i+6],Q[i+7],Q[i+8]).sub(A));if(n.z*side<0){const t=i/9;for(const[Z,s]of[[U.P,3],[U.N,3],[U.C,3],[U.U,2]])for(let j=0;j<s;j++){const x=(t*3+1)*s+j,y=(t*3+2)*s+j,h=Z[x];Z[x]=Z[y];Z[y]=h}}for(let j=0;j<3;j++){U.N[i+j*3]=0;U.N[i+j*3+1]=0;U.N[i+j*3+2]=side}}}}
  m.piece(side<0?'under':'under_b','Root',U.geo(),{shape:'Block',mat:'Brick',color:'#a08c80',shadow:false});
  // hair cracks: from the corners of the openings, and one or two that come from nowhere
  const K=new Bag(null),crack=(x,y,a,l,w0)=>{let pts=[[x,y]],q=a;const n=Math.ceil(l/.16);for(let i=0;i<n;i++){q+=R.r(-.55,.55);q=lerp(q,a,.25);x+=cos(q)*.16;y+=sin(q)*.16;if(abs(x)>W/2-.2||y<.1||y>H-.2||inside(x,y)||hole(x,y)>-.05)break;pts.push([x,y]);if(R()<.06&&w0>.02)crack(x,y,q+R.pick([-1,1])*R.r(.5,1),l*.35,w0*.5)}
    for(let i=0;i<pts.length-1;i++){const[ax,ay]=pts[i],[bx,by]=pts[i+1],L=hypot(bx-ax,by-ay)||1,nx=-(by-ay)/L,ny=(bx-ax)/L,g=(t)=>w0*(1-t/pts.length)*.5*(.7+.6*abs(sin(i*2.3))),z=(X,Y2)=>side*(D/2-.04+dep(X,Y2)+.006),p=(X,Y2)=>[V(X,Y2,z(X,Y2)),V(0,0,side),0,0,1],a1=p(ax+nx*g(i),ay+ny*g(i)),a2=p(ax-nx*g(i),ay-ny*g(i)),b1=p(bx+nx*g(i+1),by+ny*g(i+1)),b2=p(bx-nx*g(i+1),by-ny*g(i+1));if(side<0){K.tri(a1,b1,b2);K.tri(a1,b2,a2)}else{K.tri(a1,b2,b1);K.tri(a1,a2,b2)}}};
  for(const[a,b,lo,hi]of holes){if(hi<H-1)crack(R()<.5?a-.02:b+.02,hi+.02,PI/2+R.r(-.6,.6),R.r(1.2,3),.03);if(lo>1)crack(R()<.5?a:b,lo-.02,-PI/2+R.r(-.5,.5),R.r(.8,2),.026)}
  for(let i=0;i<1+W/14;i++)crack(R.r(-W/2+1,W/2-1),R.r(1,H-1),R.r(0,6.28),R.r(1.5,4.5),.024);
  if(K.P.length)m.piece(side<0?'crack':'crack_b','Root',K.geo(),{shape:'Block',mat:'SmoothPlastic',color:'#3c342a',shadow:false,ao:false})}
 // the thickness of the wall inside each opening, meeting both rubbed edges; and its two ends and top
 if(D>=.3&&holes.length){const B=new Bag('room_plaster'),z0=D/2-.14;for(const[a,b,lo,hi]of holes){const strip=(p,q,n)=>{const L=hypot(q[0]-p[0],q[1]-p[1]);B.grid((u,v)=>{const x=lerp(p[0],q[0],u),y=lerp(p[1],q[1],u),z=lerp(-z0,z0,v),e=.012*noise(u*L*.8,z*2,sd);return[x+n[0]*e,y+n[1]*e,z]},max(2,Math.round(L/.6)),2,{flip:false,uv:(u,v)=>[(v*D+sd)/7,u*L/7],c:(u,v)=>.82+.1*noise(u*L,v,sd)});
    const Q=B.P,s=Q.length-max(2,Math.round(L/.6))*2*18;for(let i=max(0,s);i<Q.length;i+=9){const A=V(Q[i],Q[i+1],Q[i+2]),f=V(Q[i+3],Q[i+4],Q[i+5]).sub(A).cross(V(Q[i+6],Q[i+7],Q[i+8]).sub(A));if(f.x*n[0]+f.y*n[1]<0){const t=i/9;for(const[Z,w3]of[[B.P,3],[B.C,3],[B.U,2]])for(let j=0;j<w3;j++){const x=(t*3+1)*w3+j,y=(t*3+2)*w3+j,h=Z[x];Z[x]=Z[y];Z[y]=h}}for(let j=0;j<3;j++){B.N[i+j*3]=n[0];B.N[i+j*3+1]=n[1];B.N[i+j*3+2]=0}}};
   strip([a,lo],[a,hi],[1,0]);strip([b,lo],[b,hi],[-1,0]);if(hi<H-.01)strip([a,hi],[b,hi],[0,-1]);if(lo>.01)strip([a,lo],[b,lo],[0,1])}
  m.piece('reveal','Root',B.geo(),{shape:'Block',mat:'Plaster',color:'#ddd2c2',shadow:false})}
 out.push(m)}return out};
