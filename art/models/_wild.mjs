// The ground and the growing things made from real scans and photographs (owner: ground chat; the leading _ keeps it out of the build).
// A piece made here carries a `skin`: the name of a photo sheet assets/textures/wild_<skin>_c|n|r.jpg, drawn in its own colours, with its own texture coordinates.
//   const b=new Bag(R)                      collects triangles, one Bag = one piece = one sheet
//   b.scan('stone_a',{at,yaw,tilt,s})       a scanned thing (art/scans, tools/scans/meshes.mjs)
//   b.leaf(...) b.blade(...) b.twig(...) b.cushion(...) b.frond(...)      cut from the leaf sheet (art/scans/leafsheet.json)
//   floor(R,{skin,r,h,..})                  a piece of real ground: raised by the scan's own height map, dying away under the flat ground at a ragged edge
// Vertex colour is grey only: the dark under and between things. That dark is what gives depth on a phone, where Roblox draws no contact shadow.
import fs from 'fs';import path from 'path';
import {T,V,sin,cos,PI,abs,min,max,exp,hypot,sqrt,floor as fl,lerp,cl,ss} from '../lib/kit.mjs';import {noise} from './_nature.mjs';
const D=path.resolve(import.meta.dirname,'../scans')+'/',IX=JSON.parse(fs.readFileSync(D+'index.json')),CELL=JSON.parse(fs.readFileSync(D+'leafsheet.json')),cache={};
export const scan=n=>{if(cache[n])return cache[n];const q=IX[n];if(!q)throw Error('no scan '+n);const f=fs.readFileSync(D+n+'.bin'),b=f.buffer.slice(f.byteOffset,f.byteOffset+f.length);return cache[n]={v:new Float32Array(b,0,q.v*8),i:new Uint16Array(b,q.v*32,q.i),size:q.size}};
const HM={};export const height=(n,u,v)=>{const a=HM[n]??=fs.readFileSync(D+`height_${n}.bin`),W=256;u=(u-fl(u))*W;v=(v-fl(v))*W;const i=fl(u),j=fl(v),f=u-i,g=v-j,q=(x,y)=>a[(y&255)*W+(x&255)]/255;return lerp(lerp(q(i,j),q(i+1,j),f),lerp(q(i,j+1),q(i+1,j+1),f),g)};
const UP=V(0,1,0);
export class Bag{constructor(R,skin='leaves'){this.R=R;this.skin=skin;this.P=[];this.N=[];this.C=[];this.U=[]}
 get tris(){return this.P.length/9}
 v(p,n,u,w,c){this.P.push(p.x,p.y,p.z);this.N.push(n.x,n.y,n.z);this.U.push(u,w);const k=cl(c);this.C.push(k,k,k)}
 tri(a,b,c){this.v(...a);this.v(...b);this.v(...c)}                      // each corner = [pos, normal, u, v, shade]
 quad(a,b,c,d){this.tri(a,b,c);this.tri(a,c,d)}
 geo(){const g=new T.BufferGeometry();for(const[k,a,n]of[['position',this.P,3],['normal',this.N,3],['color',this.C,3],['uv',this.U,2]])g.setAttribute(k,new T.Float32BufferAttribute(a,n));g.userData.skin=this.skin;return g}
 // c = shade, or shade(p,n) in the finished place
 scan(name,{at=V(0,0,0),yaw=0,up=UP,s=1,c=1,roll=0,flip=false}={}){const q=scan(name),m=new T.Matrix4(),x=V(cos(yaw),0,sin(yaw)),z=V(0,0,0).crossVectors(x,up).normalize();x.crossVectors(up,z).normalize();m.makeBasis(x,up.clone(),z);if(roll)m.multiply(new T.Matrix4().makeRotationX(roll));const S=Array.isArray(s)?V(...s):V(s,s,s),nm=new T.Matrix3().getNormalMatrix(m.clone().scale(S));const pt=[];
  for(let i=0;i<q.v.length;i+=8){const p=V(q.v[i],q.v[i+1],q.v[i+2]).multiply(S).applyMatrix4(m).add(at),n=V(q.v[i+3],q.v[i+4],q.v[i+5]).applyMatrix3(nm).normalize();pt.push([p,n,q.v[i+6],q.v[i+7],typeof c=='function'?c(p,n):c])}
  for(let i=0;i<q.i.length;i+=3)this.tri(pt[q.i[i]],pt[q.i[i+1]],pt[q.i[i+2]]);return this}
 // a leaf: a folded, curled blade cut along the photograph. at = the middle of it, up = the ground's normal, l = length. lobes = an oak's outline. curl lifts both ends, fold lifts both sides
 leaf(cell,at,yaw,up,l,{curl=.25,fold=.35,lobes=0,c=1,wide=.72,two=false,st=5}={}){const[x,y,w,h]=CELL[cell].map(v=>v/1024),R=this.R,dir=V(cos(yaw),0,sin(yaw));dir.addScaledVector(up,-dir.dot(up)).normalize();const side=V(0,0,0).crossVectors(dir,up).normalize(),n=lobes?lobes*2+2:st,tw=R.r(-.5,.5),rows=[];
  for(let i=0;i<=n;i++){const t=i/n,o=max(0,sin(PI*min(1,t**.72*.98+.015)));let k=o*(lobes?.86:1)*(1-.25*t);if(lobes&&i>0&&i<n)k*=i%2?1.12:.52;const hw=k*l*wide*.5,z=(t-.45),lift=curl*l*z*z*2.2,bend=tw*z;
   const mid=at.clone().addScaledVector(dir,(t-.5)*l).addScaledVector(up,lift);const f=fold*hw;const L=mid.clone().addScaledVector(side,-hw).addScaledVector(up,f+bend*hw),Q=mid.clone().addScaledVector(side,hw).addScaledVector(up,f-bend*hw);
   const nl=up.clone().addScaledVector(side,fold*.9).addScaledVector(dir,-curl*z*2.6).normalize(),nr=up.clone().addScaledVector(side,-fold*.9).addScaledVector(dir,-curl*z*2.6).normalize(),nm=up.clone().addScaledVector(dir,-curl*z*2.6).normalize();
   const v=y+h*lerp(.93,.07,t),u=x+w*.5,du=w*.43*min(1,k);const e=c*lerp(.86,1.06,cl(f/(l*.2)+lift/(l*.3)));rows.push([[L,nl,u-du,v,e],[mid,nm,u,v,c*.9],[Q,nr,u+du,v,e]])}
  for(let i=0;i<n;i++){const a=rows[i],b=rows[i+1];const put=(p,q,r)=>{if(p[0].distanceToSquared(q[0])<1e-9||q[0].distanceToSquared(r[0])<1e-9||p[0].distanceToSquared(r[0])<1e-9)return;this.tri(p,r,q);if(two){const m=t=>[t[0].clone().addScaledVector(t[1],-.012),t[1].clone().negate().addScaledVector(UP,.5).normalize(),t[2],t[3],t[4]*.7];this.tri(m(p),m(q),m(r))}};
   put(a[0],a[1],b[1]);put(a[0],b[1],b[0]);put(a[1],a[2],b[2]);put(a[1],b[2],b[1])}return this}
 // a strip of the sheet bent along pts (Vector3), width w(t), across = sideways direction. For grass, fallen or standing
 strip(cell,pts,w,across,{c=t=>1,two=true,n=UP}={}){const[x,y,W,H]=CELL[cell].map(v=>v/1024),m=pts.length-1,row=pts.map((p,i)=>{const t=i/m,h=w(t)/2,k=c(t),v=y+H*lerp(.99,.01,t);return[[p.clone().addScaledVector(across,-h),n,x+W*.04,v,k],[p.clone().addScaledVector(across,h),n,x+W*.96,v,k]]});
  for(let i=0;i<m;i++){const[a,b]=row[i],[d,e]=row[i+1],f=i==m-1;const F=V(0,0,0).crossVectors(b[0].clone().sub(a[0]),e[0].clone().sub(a[0])),s=F.dot(n)<0;const go=(p,q,r)=>{s?this.tri(p,r,q):this.tri(p,q,r);if(two){const k=t=>[t[0],t[1],t[2],t[3],t[4]*.78];s?this.tri(k(p),k(q),k(r)):this.tri(k(p),k(r),k(q))}};if(f){const tip=[pts[m],n,(d[2]+e[2])/2,d[3],d[4]];go(a,b,tip)}else{go(a,b,e);go(a,e,d)}}return this}
 // a standing tuft of grass
 tuft(at,{n=14,h=1.3,r=.25,lean=.5,cells=['blade_a','blade_b','blade_c'],c=1,w=.075,seg=3,up=0}={}){const R=this.R;for(let i=0;i<n;i++){const a=R()*6.283,d=sqrt(R())*r,l=h*R.r(.55,1.15),o=lean*R.r(.3,1.4),b=a+R.r(-.7,.7),D=V(cos(b),0,sin(b)),A=V(-sin(b),0,cos(b)),p0=at.clone().add(V(cos(a)*d,-.05,sin(a)*d)),pts=[];for(let j=0;j<=seg;j++){const t=j/seg;pts.push(p0.clone().addScaledVector(D,l*o*t*t).add(V(0,l*(t-o*.42*t*t),0)))}const q=w*R.r(.7,1.3),nn=V(D.x*.35,.9,D.z*.35).normalize();this.strip(R.pick(cells),pts,t=>q*(1-.75*t**1.7),A,{c:t=>c*lerp(.38,1.02,min(1,t*1.5)),n:nn})}return this}
 // a stick: round, tapering, bent; photographed bark
 twig(pts,r0,r1,{rs=5,c=1,cell='twig'}={}){const[x,y,W,H]=CELL[cell].map(v=>v/1024),cv=new T.CatmullRomCurve3(pts),L=cv.getLength(),m=pts.length*2-1,fr=cv.computeFrenetFrames(m,false),v0=this.R()*.5,row=[];for(let i=0;i<=m;i++){const t=i/m,p=cv.getPoint(t),r=lerp(r0,r1,t)*(1+.16*sin(i*2.3+v0*9)),q=[];for(let k=0;k<=rs;k++){const a=k/rs*2*PI,n=fr.normals[i].clone().multiplyScalar(cos(a)).addScaledVector(fr.binormals[i],sin(a));q.push([p.clone().addScaledVector(n,r),n,x+W*(.05+.9*k/rs),y+H*cl(v0+t*min(.5,L*.25)),c*lerp(.5,1,ss(-.9,.5,n.y))])}row.push(q)}
  for(let i=0;i<m;i++)for(let k=0;k<rs;k++)this.quad(row[i][k],row[i][k+1],row[i+1][k+1],row[i+1][k]);const e=cv.getTangent(1);for(const[q,s]of[[row[m],1],[row[0],-1]]){const p=[cv.getPoint(s>0?1:0),e.clone().multiplyScalar(s),x+W*.5,y+H*.02,c*.9];for(let k=0;k<rs;k++)s>0?this.tri(q[k],q[k+1],p):this.tri(q[k+1],q[k],p)}return this}
 // a cushion of moss: the photographed sprigs on a lumpy dome that sits in the ground
 cushion(at,rx,rz,h,{up=UP,c=1,nu=14,nv=5}={}){const[x,y,W,H]=CELL.moss.map(v=>v/1024),R=this.R,s=R()*50,k=min(.9,max(rx,rz)*.62),ox=x+W*(k/2+R()*(1-k)),oy=y+H*(k/2+R()*(1-k)),X=V(1,0,0).addScaledVector(up,-up.x).normalize(),Z=V(0,0,0).crossVectors(X,up);const g=[];
  for(let j=0;j<=nv;j++){const q=[],t=j/nv;for(let i=0;i<nu;i++){const a=i/nu*6.283,e=1+.26*noise(cos(a)*1.4+s,sin(a)*1.4,3),dx=cos(a)*t*e,dz=sin(a)*t*e,hh=h*(sqrt(max(0,1-t*t))*(1+.34*noise(dx*2.6+s,dz*2.6,7)+.16*noise(dx*7+s,dz*7,9))-.22*t**4);q.push({p:at.clone().addScaledVector(X,dx*rx).addScaledVector(Z,dz*rz).addScaledVector(up,hh),u:ox+dx*W*k/2,v:oy-dz*H*k/2,k:c*lerp(1.05,.42,t**2.2)*(1+.25*noise(dx*2.6+s,dz*2.6,7))})}g.push(q)}
  const nr=(j,i)=>{const a=g[j][(i+1)%nu].p.clone().sub(g[j][(i+nu-1)%nu].p),b=g[min(nv,j+1)][i].p.clone().sub(g[max(0,j-1)][i].p);const n=a.cross(b);if(n.dot(up)<0)n.negate();return n.lengthSq()<1e-12?up.clone():n.normalize()};
  const at2=(j,i)=>{i%=nu;const q=g[j][i];return[q.p,j?nr(j,i):up,q.u,q.v,q.k]};for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=at2(j,i),b=at2(j,i+1),d=at2(j+1,i),e=at2(j+1,i+1);if(j)this.tri(a,b,e);this.tri(a,e,d)}return this}
 // one frond of fern: leaflets cut along the photographed frond, arching. dir = way it leans
 frond(cell,at,yaw,l,{rise=.8,arch=1.15,n=17,c=1,wide=.3,two=true}={}){const[x,y,W,H]=CELL[cell].map(v=>v/1024),R=this.R,D=V(cos(yaw),0,sin(yaw)),A=V(-sin(yaw),0,cos(yaw)),tw=R.r(-.25,.25);const P=t=>at.clone().addScaledVector(D,l*(.25*t+.62*t*t)*arch*.9).add(V(0,l*rise*(t*1.25-.78*t*t*t),0)).addScaledVector(A,tw*l*t*t*.5);const wd=t=>wide*l*(t<.12?0:(sin(PI*min(1,(t-.1)/.9*.86+.13))**.8))*.5;
  const nn=t=>{const d=P(min(1,t+.03)).sub(P(max(0,t-.03))).normalize();return V(0,0,0).crossVectors(A,d).normalize().multiplyScalar(V(0,0,0).crossVectors(A,d).y<0?-1:1)};
  const put=(a,b,e,nv)=>{const f=V(0,0,0).crossVectors(b[0].clone().sub(a[0]),e[0].clone().sub(a[0]));if(f.dot(nv)<0)[b,e]=[e,b];this.tri(a,b,e);if(two){const k=q=>[q[0],q[1],q[2],q[3],q[4]*.72];this.tri(k(a),k(e),k(b))}};
  for(let i=0;i<n;i++){const t=lerp(.13,.965,(i+.5)/n),h=.86/n*.92,p=P(t-h*.4),q=P(min(1,t+h*.5)),nv=nn(t);for(const s of[-1,1]){const w=wd(t)*R.r(.88,1.1),dr=V(0,-w*.2,0),e=P(min(1,t+h*1.05)).addScaledVector(A,s*w).add(dr),m=P(t+h*.05).addScaledVector(A,s*w*.55).add(dr.clone().multiplyScalar(.35)).addScaledVector(nv,.02*l),m2=P(min(1,t+h*.95)).addScaledVector(A,s*w*.6).add(dr.clone().multiplyScalar(.35));
    const uv=(tt,ww)=>[x+W*(.5+s*.46*ww),y+H*lerp(.97,.03,tt)],k=c*lerp(.45,1.05,ss(0,.55,t));const n2=nv.clone().addScaledVector(A,-s*.25).normalize();const a=[p,n2,...uv(t-h*.4,0),k*.75],b=[m,n2,...uv(t+h*.05,.5),k],d=[e,n2,...uv(min(1,t+h*1.05),1),k],f=[m2,n2,...uv(min(1,t+h*.9),.5),k],g=[q,n2,...uv(min(1,t+h*.5),0),k*.75];put(a,b,g,n2);put(b,f,g,n2);put(b,d,f,n2)}}
  const pts=[];for(let i=0;i<=5;i++)pts.push(P(i/5*.97));this.strip('blade_c',pts,t=>.035*l**.5*(1-.8*t),A,{c:t=>c*lerp(.4,.9,t),two,n:UP});return this}}
// a piece of ground. r = half width, h(x,z) = the lie of the land on top of the scan, amp = how much the scan raises, dark = list of [x,z,radius,strength] filled in by whatever stands on it
export function ground(R,{skin,r=5.4,rz=r,seg=58,amp=.22,h=()=>0,base=.13,tile=8,edge=2.4,ragged=.2,deep=.2}){const s=R()*99,ou=R(),ov=R(),dark=[];
 const out=(x,z)=>{const a=Math.atan2(z/rz,x/r),q=1-ragged*(.5+.5*noise(cos(a)*1.7+s,sin(a)*1.7,1))-ragged*.5*(.5+.5*noise(cos(a)*5+s,sin(a)*5,2));return(q-hypot(x/r,z/rz))*min(r,rz)};
 const H=(x,z)=>{const o=out(x,z),e=ss(-.1,edge,o);return lerp(-deep,base+h(x,z)+amp*(height(skin,x/tile+ou,z/tile+ov)-.5)+.07*noise(x*.8+s,z*.8,4),e)};
 const Nn=(x,z,d=.12)=>V(H(x-d,z)-H(x+d,z),2*d,H(x,z-d)-H(x,z+d)).normalize();
 const B=new Bag(R,skin);
 const geo=()=>{const g=[],nx=seg,nz=Math.round(seg*rz/r);const lap=(x,z)=>{const d=.28,m=(H(x-d,z)+H(x+d,z)+H(x,z-d)+H(x,z+d))/4;return cl((H(x,z)-m)*3.2,-.45,.12)};
  const at=(i,j)=>{const jx=(i>0&&i<nx&&j>0&&j<nz)?.3*(noise(i*1.7,j*1.7,s)):0,x=lerp(-r,r,(i+jx)/nx),z=lerp(-rz,rz,(j+jx)/nz);let k=.96+lap(x,z);for(const[a,b,q,w]of dark){const d=hypot(x-a,z-b)/q;if(d<1)k*=1-w*(1-d*d)}return{o:out(x,z),c:[V(x,H(x,z),z),Nn(x,z),x/tile+ou,z/tile+ov,k]}};
  for(let j=0;j<=nz;j++){g.push([]);for(let i=0;i<=nx;i++)g[j].push(at(i,j))}
  for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){const a=g[j][i],b=g[j][i+1],c=g[j+1][i],d=g[j+1][i+1];if(max(a.o,b.o,c.o,d.o)<0)continue;if((i+j)%2){B.tri(a.c,c.c,b.c);B.tri(b.c,c.c,d.c)}else{B.tri(a.c,c.c,d.c);B.tri(a.c,d.c,b.c)}}return B.geo()};
 return{H,N:Nn,out,dark,geo}}
