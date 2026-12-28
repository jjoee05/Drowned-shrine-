// Geometry kit for the shop-inside draft. Collects triangles with material, colour, the stages in which they exist, and which outer side they belong to.
// Axes as in docs/CONTRACTS.md: door on z=0, +Z into the shop, +X = left hand of somebody entering. Studs.
import fs from 'fs';
const {sin,cos,PI,abs,min,max,floor,ceil,hypot,round,sqrt,atan2}=Math;
export const D=PI/180;
export const MAT={plain:0,wood:1,plank:2,fabric:3,brick:4,stone:5,plaster:6,tile:7,metal:8,paper:9,neon:10,ground:11,glass:12};
const RB={Wood:1,WoodPlanks:2,Fabric:3,Leather:6,Brick:4,Cobblestone:5,Slate:5,Rock:5,Limestone:5,Basalt:5,Granite:5,Concrete:6,Plaster:6,RoofShingles:7,ClayRoofTiles:7,Metal:8,CorrodedMetal:8,Foil:8,Neon:10,Glass:12,SmoothPlastic:0,Marble:6,Ground:11,Grass:11,Carpet:3};
let seed=12345;export const R=()=>{seed=(seed*48271)%2147483647;return seed/2147483647};export const r=(a,b)=>a+(b-a)*R();export const pick=l=>l[floor(R()*l.length)];export const reseed=s=>{seed=s};
const hex=h=>{h=h.replace('#','');return[0,2,4].map(i=>parseInt(h.slice(i,i+2),16))};
export const ctx={from:1,to:6,side:0,late:0};
export const S={v:[],i:[],n:0};           // v: x,y,z, nx,ny,nz, u,v, r,g,b, mat, from,to, side, delay
export const lights=[],flames=[],marks={},blocks=[],floors=[],stairs=[],objs=[];
export const withCtx=(o,fn)=>{const k={...ctx};Object.assign(ctx,o);fn();Object.assign(ctx,k)};
export const SIDE={W:1,E:2,S:3,N:4,ROOF:5,GE:6,GS:7,GN:8,GROOF:9,CEIL:10,GW:11}; // which cutaway group a thing belongs to
let obj={d:0};
const newObj=y=>{obj={d:min(250,max(0,round(ctx.late*200+min(1,(y+14)/60)*40+R()*14)))}};
function push(p,n,uv,c,mat){S.v.push(p[0],p[1],p[2],n[0],n[1],n[2],uv[0],uv[1],c[0],c[1],c[2],mat,ctx.from,ctx.to,ctx.side,obj.d);return S.n++}
// 3x3 rotation, order Y then X then Z in degrees (CFrame.Angles(x,y,z) is close enough for small tilts)
export const rot=(x=0,y=0,z=0)=>{const[a,b,c]=[x*D,y*D,z*D],X=[[1,0,0],[0,cos(a),-sin(a)],[0,sin(a),cos(a)]],Y=[[cos(b),0,sin(b)],[0,1,0],[-sin(b),0,cos(b)]],Z=[[cos(c),-sin(c),0],[sin(c),cos(c),0],[0,0,1]];return mm(mm(Y,X),Z)};
export const mm=(A,B)=>A.map(q=>[0,1,2].map(j=>q[0]*B[0][j]+q[1]*B[1][j]+q[2]*B[2][j]));
const ap=(M,v)=>M?[0,1,2].map(i=>M[i][0]*v[0]+M[i][1]*v[1]+M[i][2]*v[2]):v;
const shadeC=(c,o)=>{const k=1+(o.vary===0?0:r(-(o.vary??.07),o.vary??.07));return c.map(v=>max(0,min(255,v*k)))};
// box: centre, size, material, colour, {M|rx,ry,rz, seg, vary, uvs}
export function box(p,s,mat,color,o={}){if(!o.keep)newObj(p[1]);const M=o.M||((o.rx||o.ry||o.rz)?rot(o.rx,o.ry,o.rz):null),c=shadeC(hex(color),o),m=MAT[mat]??1,seg=o.seg||1.7,ou=R()*8,ov=R()*8;
 const long=s.indexOf(max(...s));
 for(let a=0;a<3;a++)for(const sg of[-1,1]){if(o.only&&!o.only.includes((sg<0?'-':'+')+'xyz'[a]))continue;let u=(a+1)%3,v=(a+2)%3;if(s[u]<.001||s[v]<.001)continue;const nu=min(60,max(1,round(s[u]/seg))),nv=min(60,max(1,round(s[v]/seg)));const n=[0,0,0];n[a]=sg;const N=ap(M,n),id=[];
  const [gu,gv]=(o.wuv?(u==1?[v,u]:[u,v]):(s[u]>=s[v])?[u,v]:[v,u]);
  for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){const q=[0,0,0];q[a]=sg*s[a]/2;q[u]=(i/nu-.5)*s[u];q[v]=(j/nv-.5)*s[v];const w=ap(M,q);id.push(push([p[0]+w[0],p[1]+w[1],p[2]+w[2]],N,o.wuv?[(p[gu]+w[gu])/8,(p[gv]+w[gv])/8]:[(q[gu])/8+ou,(q[gv])/8+ov],c,m))}
  for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const A=id[j*(nu+1)+i],B=A+1,C=A+nu+1,E=C+1;if(sg>0)S.i.push(A,B,E,A,E,C);else S.i.push(A,E,B,A,C,E)}}
 return p}
export const bb=(x0,x1,y0,y1,z0,z1,mat,c,o)=>box([(x0+x1)/2,(y0+y1)/2,(z0+z1)/2],[x1-x0,y1-y0,z1-z0],mat,c,o);
export function beam(p,q,w,h,mat,color,o={}){const d=[q[0]-p[0],q[1]-p[1],q[2]-p[2]],L=hypot(...d),z=d.map(v=>v/L);let up=abs(z[1])>.99?[1,0,0]:[0,1,0];let x=[up[1]*z[2]-up[2]*z[1],up[2]*z[0]-up[0]*z[2],up[0]*z[1]-up[1]*z[0]];const l=hypot(...x);x=x.map(v=>v/l);const y=[z[1]*x[2]-z[2]*x[1],z[2]*x[0]-z[0]*x[2],z[0]*x[1]-z[1]*x[0]];const M=[0,1,2].map(i=>[x[i],y[i],z[i]]);box([(p[0]+q[0])/2,(p[1]+q[1])/2,(p[2]+q[2])/2],[w,h,L],mat||'wood',color,{...o,M})}
// turned post / cylinder along Y. prof = [[r,y]...] or a radius and height
export function turn(p,prof,mat,color,o={}){if(!o.keep)newObj(p[1]);const c=shadeC(hex(color),o),m=MAT[mat]??1,k=o.n||12,M=(o.rx||o.ry||o.rz)?rot(o.rx,o.ry,o.rz):null,pr=[];
 for(let i=0;i<prof.length-1;i++){const[a,y0]=prof[i],[b,y1]=prof[i+1],st=max(1,round(abs(y1-y0)/2.2));for(let j=0;j<st;j++)pr.push([a+(b-a)*j/st,y0+(y1-y0)*j/st])}pr.push(prof[prof.length-1]);
 for(let i=0;i<pr.length-1;i++){const[a,y0]=pr[i],[b,y1]=pr[i+1],L=hypot(b-a,y1-y0)||1,ny=-(b-a)/L,nr=(y1-y0)/L,id=[];for(const[rr,y]of[[a,y0],[b,y1]])for(let j=0;j<=k;j++){const t=j/k*2*PI,w=ap(M,[cos(t)*rr,y,sin(t)*rr]);id.push(push([p[0]+w[0],p[1]+w[1],p[2]+w[2]],ap(M,[cos(t)*nr,ny,sin(t)*nr]),[y/8,t*max(a,b,.3)/8],c,m))}
  for(let j=0;j<k;j++){const A=id[j],B=id[j+1],C=id[j+k+1],E=id[j+k+2];S.i.push(A,E,B,A,C,E)}}
 const[lr,ly]=pr[pr.length-1];if(lr>.02){const n=ap(M,[0,1,0]),w=ap(M,[0,ly,0]),c0=push([p[0]+w[0],p[1]+w[1],p[2]+w[2]],n,[0,0],c,m),id=[];for(let j=0;j<=k;j++){const t=j/k*2*PI,q=ap(M,[cos(t)*lr,ly,sin(t)*lr]);id.push(push([p[0]+q[0],p[1]+q[1],p[2]+q[2]],n,[cos(t)*lr/8,sin(t)*lr/8],c,m))}for(let j=0;j<k;j++)S.i.push(c0,id[j+1],id[j])}}
export const post=(p,d,h,mat,c,o)=>turn(p,[[d/2,0],[d/2,h]],mat,c,o);
// quad with explicit corners (a,b,c,d counter-clockwise seen from its front)
export function quad(a,b,c,d,mat,color,o={}){if(!o.keep)newObj(a[1]);const u=[0,1,2].map(i=>b[i]-a[i]),v=[0,1,2].map(i=>d[i]-a[i]);let n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]];const l=hypot(...n)||1;n=n.map(q=>q/l);const cc=shadeC(hex(color),o),m=MAT[mat]??1,seg=o.seg||1.7,nu=max(1,round(hypot(...u)/seg)),nv=max(1,round(hypot(...v)/seg)),id=[],U=hypot(...u),W=hypot(...v);
 for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){const s=i/nu,t=j/nv,p=[0,1,2].map(k=>(a[k]*(1-s)+b[k]*s)*(1-t)+(d[k]*(1-s)+c[k]*s)*t);id.push(push(p,n,U>=W?[s*U/8,t*W/8]:[t*W/8,s*U/8],cc,m))}
 for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const A=id[j*(nu+1)+i],B=A+1,C=A+nu+1,E=C+1;S.i.push(A,B,E,A,E,C)}}
const cache={};export let GEO='';export const setGeo=p=>{GEO=p};
export const model=n=>cache[n]??=JSON.parse(fs.readFileSync(`${GEO}/${n}.json`));
// a mesh from art/models at rest. o: {groups,colors,skip:[ids],only:[ids],solid:pad,rx,rz}
export const missing=new Set();
export function prop(name,p,ry=0,scale=1,o={}){let m;try{m=model(name)}catch{missing.add(name);return}
 newObj(p[1]);const M=rot(o.rx,ry,o.rz),sc=Array.isArray(scale)?scale:[scale,scale,scale];let lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];
 for(const pc of m.pieces){if(pc.group){const[a,b]=pc.group.split(':');if(!o.groups||o.groups[a]!=b)continue}if(o.skip?.includes(pc.id)||(o.only&&!o.only.includes(pc.id)))continue;
  const col=hex((pc.slot&&o.colors?.[pc.slot])||pc.color),mat=/flame|glowcore/.test(pc.id)?MAT.neon:(RB[pc.mat]??0);if(mat==MAT.glass&&!o.glass)continue;
  if(!pc.w){const map=new Map(),P=[],idx=[];for(let i=0;i<pc.p.length/3;i++){const k=[pc.p[i*3],pc.p[i*3+1],pc.p[i*3+2]].map(v=>round(v*500)).join()+'|'+[pc.n[i*3],pc.n[i*3+1],pc.n[i*3+2]].map(v=>round(v*12)).join()+'|'+round(pc.c[i]*12);let id=map.get(k);if(id==null){id=P.length;map.set(k,id);P.push(i)}idx.push(id)}pc.w={P,idx}}
  const fl=name=='column_carved'&&pc.id=='shaft'?-1:1;const base=S.n;for(const i of pc.w.P){const q=[0,1,2].map(k=>(pc.p[i*3+k]+pc.pos[k])*sc[k]),n=[fl*pc.n[i*3],pc.n[i*3+1],fl*pc.n[i*3+2]],w=ap(M,q);for(let k=0;k<3;k++){lo[k]=min(lo[k],w[k]);hi[k]=max(hi[k],w[k])}
   const an=n.map(abs),k=an.indexOf(max(...an)),e=[0,1,2].filter(j=>j!=k);if(pc.size[e[0]]<pc.size[e[1]])e.reverse();push([p[0]+w[0],p[1]+w[1],p[2]+w[2]],ap(M,n),[q[e[0]]/6,q[e[1]]/6],col.map(v=>max(0,min(255,v*pc.c[i]))),mat)}
  for(let t=0;t<pc.w.idx.length;t+=3){const[a,b,c]=[0,1,2].map(j=>pc.w.idx[t+j]);if(a!=b&&b!=c&&a!=c)S.i.push(base+a,base+b,base+c)}}
 if(o.solid!=null)block(p[0]+lo[0]-o.solid,p[0]+hi[0]+o.solid,p[2]+lo[2]-o.solid,p[2]+hi[2]+o.solid,p[1]+lo[1],p[1]+hi[1],name);
 objs.push({name,p,ry,scale,from:ctx.from,to:ctx.to});return{lo,hi}}
export const block=(x0,x1,z0,z1,y0,y1,why='')=>blocks.push({x0,x1,z0,z1,y0,y1,from:ctx.from,to:ctx.to,why});
export const floor2=(x0,x1,z0,z1,y,holes=[],o={})=>floors.push({x0,x1,z0,z1,y,holes,from:ctx.from,to:ctx.to,...o});
// light: colour temperature by name, power in "studs squared"; flame = draw a glow there
export const LC={honey:[1,.62,.28],candle:[1,.55,.2],fire:[1,.38,.1],dusk:[.42,.55,1],moon:[.55,.68,1],green:[.3,.9,.6],violet:[.6,.4,1],white:[1,.86,.68]};
export function light(p,c,pow,o={}){lights.push({p,c:LC[c],pow,n:o.n||null,rad:o.rad??.35,from:ctx.from,to:ctx.to});if(o.glow!==0&&!o.n)flames.push({p,c:LC[c],s:o.glow||1,from:ctx.from,to:ctx.to,side:ctx.side})}
export const mark=(name,x,y,z,lx,lz)=>{(marks[name]??=[]).push({x,y,z,lx,lz,from:ctx.from,to:ctx.to})};
// wall in a plane. ax='x': wall runs along x at z=c; ax='z': runs along z at x=c. holes: {a,b,y0,y1,arch}. arch = height of the pointed top above y1
export function archTop(h,u){if(!h.arch)return h.y1;const w=(h.b-h.a)/2,m=(h.a+h.b)/2,t=min(1,abs(u-m)/w);return h.y1+h.arch*(1-t**1.75)**.72}
export function wall(ax,c,u0,u1,y0,y1,th,holes,mat,color,o={}){const cuts=new Set([u0,u1]);for(const h of holes){if(h.b<=u0||h.a>=u1)continue;cuts.add(max(u0,h.a));cuts.add(min(u1,h.b));if(h.arch){const n=max(8,round((h.b-h.a)/.18));for(let i=1;i<n;i++)cuts.add(h.a+(h.b-h.a)*i/n)}}
 const L=[...cuts].sort((a,b)=>a-b);const top=o.top||(()=>y1);
 const put=(a,b,ya,yb)=>{if(yb-ya<.02||b-a<.005)return;const s=ax=='x'?[b-a,yb-ya,th]:[th,yb-ya,b-a],p=ax=='x'?[(a+b)/2,(ya+yb)/2,c]:[c,(ya+yb)/2,(a+b)/2];box(p,s,mat,color,{vary:0,seg:o.seg||1.5,wuv:mat!='plank',...o})};
 for(let i=0;i<L.length-1;i++){let a=L[i],b=L[i+1];const m=(a+b)/2,n=o.top?max(1,round((b-a)/.7)):1;for(let q=0;q<n;q++){const aa=a+(b-a)*q/n,bb2=a+(b-a)*(q+1)/n,mm2=(aa+bb2)/2,T=o.top?top(mm2):y1;let y=y0;for(const h of holes.filter(h=>h.a<m&&h.b>m).sort((p,q)=>p.y0-q.y0)){put(aa,bb2,y,min(T,h.y0));y=max(y,archTop(h,mm2))}put(aa,bb2,y,T)}}
 if(o.solid!==false){let s=u0;const g=holes.filter(h=>h.y0<=y0+.6&&!h.shut).sort((p,q)=>p.a-q.a);for(const h of[...g,{a:u1,b:u1}]){if(h.a>s+.05)ax=='x'?block(s,h.a,c-th/2,c+th/2,y0,y1,'wall'):block(c-th/2,c+th/2,s,h.a,y0,y1,'wall');s=max(s,h.b)}}}
// moulded arch or square surround of a hole, on face at offset f from the wall's middle
export function surround(ax,c,h,w,d,mat,color,f=0){const P=(u,y)=>ax=='x'?[u,y,c+f]:[c+f,y,u];for(const u of[h.a,h.b])beam(P(u,h.y0),P(u,h.y1),w,d,mat,color,{seg:3});if(h.arch){const n=16;let pr=null;for(let i=0;i<=n;i++){const u=h.a+(h.b-h.a)*i/n,q=P(u,archTop(h,u));if(pr)beam(pr,q,ax=='x'?d:w,ax=='x'?w:d,mat,color,{seg:3,vary:.02});pr=q}}else beam(P(h.a-w/2,h.y1),P(h.b+w/2,h.y1),ax=='x'?d:w,ax=='x'?w:d,mat,color,{seg:3})}
// gothic window filling a hole: mullions, transoms, leading, evening-coloured glass, and light coming in (inn = +1/-1 along the wall's normal)
export function gothic(ax,c,h,inn,o={}){const P=(u,y,f=0)=>ax=='x'?[u,y,c+f*inn]:[c+f*inn,y,u];const n=o.n||3,W=h.b-h.a,tm=o.color||'#3a2c24',ty=o.frame||'wood';surround(ax,c,h,.5,.9,ty,tm,0);
 const cw=W/n;for(let i=1;i<n;i++){const u=h.a+cw*i;beam(P(u,h.y0),P(u,archTop(h,u)-.1),.26,.4,ty,tm,{seg:3})}
 const H=h.y1-h.y0;for(let k=1;k<=(o.bars||2);k++)beam(P(h.a,h.y0+H*k/((o.bars||2)+0)),P(h.b,h.y0+H*k/((o.bars||2)+0)),ax=='x'?.36:.22,ax=='x'?.22:.36,ty,tm,{seg:3});
 beam(P(h.a-.4,h.y0-.12,.35),P(h.b+.4,h.y0-.12,.35),1.5,.32,ty,tm,{seg:3});
 if(h.arch){// tracery: small arches in each light and a ring
  for(let i=0;i<n;i++){const a=h.a+cw*i,b=a+cw,hh={a,b,y1:h.y1,arch:cw*.75};let pr=null;for(let k=0;k<=8;k++){const u=a+(b-a)*k/8,y=min(archTop(hh,u),archTop(h,u));const q=P(u,y);if(pr)beam(pr,q,.2,.28,ty,tm,{seg:4,vary:0});pr=q}}
  if(o.ring!==0){const m=(h.a+h.b)/2,rr=W*.15,cy=h.y1+h.arch*.62;let pr=null;for(let k=0;k<=14;k++){const t=k/14*2*PI,q=P(m+cos(t)*rr,cy+sin(t)*rr);if(pr)beam(pr,q,.18,.26,ty,tm,{seg:4,vary:0});pr=q}}}
 const st=o.step||1.15;for(let s=-1;s<=1;s+=2)for(let k=-60;k<60;k++){// diamond leading
   const u0=h.a+k*st;let pr=null;const seg=st/2;for(let q=0;q<=round((H+(h.arch||0))/seg/1.25);q++){const y=h.y0+q*seg*1.25,u=u0+s*q*seg;const ok=u>=h.a-.01&&u<=h.b+.01&&y<=archTop(h,u);if(ok&&pr){beam(pr,P(u,y,.02),.045,.045,'metal','#2b2725',{seg:9,vary:0})}pr=ok?P(u,y,.02):null}}
 // glass: lit from outside. a few stained panes
 const cols=o.stain||['#54719c','#6b86ad','#4a6690'];const du=st/2,dy=st*.625;newObj(h.y0);for(let u=h.a;u<h.b-.01;u+=du)for(let y=h.y0;y<h.y1+(h.arch||0);y+=dy){const e=min(h.b,u+du),t=min(archTop(h,u),archTop(h,e)),y2=min(t,y+dy);if(y2-y<.03)continue;const q=[P(u,y,-.1),P(e,y,-.1),P(e,y2,-.1),P(u,y2,-.1)];const flip=(ax=='x')?inn>0:inn<0;const col=(o.accent&&R()<(o.accentP||.12))?pick(o.accent):pick(cols);flip?quad(...q,'neon',col,{keep:1,seg:9,vary:.12}):quad(q[1],q[0],q[3],q[2],'neon',col,{keep:1,seg:9,vary:.12})}
 const nz=ax=='x'?[0,-.25*0,inn]:[inn,0,0];const ny=max(1,round((H+(h.arch||0)*.6)/5)),nx=max(1,round(W/6));for(let j=0;j<ny;j++)for(let i=0;i<nx;i++)light(P(h.a+W*(i+.5)/nx,h.y0+(H+(h.arch||0)*.6)*(j+.5)/ny,.5),'dusk',2*(o.pow||16)*W*(H+(h.arch||0)*.6)/(nx*ny)/24,{n:nz,rad:1.2})}
export function planks(x0,x1,z0,z1,y,color,o={}){const hs=o.holes||[],w=o.w||1.15,along=o.along||'z';const A=along=='z'?[x0,x1]:[z0,z1],B=along=='z'?[z0,z1]:[x0,x1];const inHole=(x,z)=>hs.some(h=>h.r?hypot(x-h.x,z-h.z)<h.r:(x>h.x0&&x<h.x1&&z>h.z0&&z<h.z1));
 for(let a=A[0];a<A[1]-.02;a+=w){const e=min(A[1],a+w);let b=B[0]-R()*4;while(b<B[1]){const l=r(5,9),b0=max(B[0],b),b1=min(B[1],b+l);b+=l;if(b1-b0<.05)continue;const n=hs.length?max(1,ceil((b1-b0)/.6)):1;let s=null;const col=pick(o.cols||[color]),vv=r(-.09,.09);const put=(p,q)=>{const m=(p+q)/2,c=(a+e)/2,sz=[e-a-.05,o.th||.35,q-p-.03];if(sz[2]<.02)return;const pos=along=='z'?[c,y-(o.th||.35)/2+vv*.12,m]:[m,y-(o.th||.35)/2+vv*.12,c];box(pos,along=='z'?sz:[sz[2],sz[1],sz[0]],'wood',col,{vary:.12,seg:1.5,only:o.under?undefined:['+y','+x','-x','+z','-z']})};
   if(n==1&&!hs.length)put(b0,b1);else for(let i=0;i<=n;i++){const t=b0+(b1-b0)*i/n,mid=b0+(b1-b0)*(i+.5)/n,free=i<n&&!inHole(...(along=='z'?[(a+e)/2,mid]:[mid,(a+e)/2]));if(free){if(s==null)s=t}else if(s!=null){put(s,t);s=null}}}}}
export function flags(x0,x1,z0,z1,y,cols,o={}){const hs=o.holes||[];let row=0;for(let z=z0;z<z1-.05;){const d=min(z1-z,r(1.7,2.4));let x=x0-(row++%2)*1.1;while(x<x1){const w=r(1.7,3.2),a=max(x0,x),b=min(x1,x+w);x+=w;if(b-a<.1)continue;const cx=(a+b)/2,cz=z+d/2;if(hs.some(h=>hypot(cx-h.x,cz-h.z)<h.r))continue;box([cx,y-.2+r(-.03,.03),cz],[b-a-.09,.4,d-.09],'stone',pick(cols),{vary:.1,seg:1.4,only:['+y','+x','-x','+z','-z']})}z+=d}}
// shelf bay full of wand boxes. origin = middle of the back foot, faces -z before turning by ry
const BOX=['#6e1f28','#7c2b35','#2f5b45','#3d6f5a','#27395c','#31486f','#9a7a4e','#b08c58','#5a3f2a','#cbb48a','#4a3450'];
export function bay(p,ry,w,h,o={}){const M=rot(0,ry,0),d=o.d||1.5,tm=o.color||'#4a3322';newObj(p[1]);const at=q=>{const v=ap(M,q);return[p[0]+v[0],p[1]+v[1],p[2]+v[2]]},b=(q,s,mt,c,oo={})=>box(at(q),s,mt,c,{M:oo.rz?mm(M,rot(0,0,oo.rz)):M,seg:2.6,...oo});
 for(const s of[-1,1])b([s*(w/2-.14),h/2,-d/2],[.28,h,d],'wood',tm);b([0,h/2,-.06],[w,h,.12],'plank',o.back||'#2f2119',{only:['-z','+z']});
 const step=o.step||1.42,y0=o.base??1.15;b([0,y0/2,-d/2-.05],[w,y0,d+.1],'wood',tm);for(let i=0;i<round(w/1.9);i++)b([-w/2+(i+.5)*w/round(w/1.9),y0/2,-d-.12],[w/round(w/1.9)-.3,y0-.35,.06],'wood',o.trim||tm,{vary:.14,seg:9});
 b([0,h+.12,-d/2-.12],[w+.3,.3,d+.5],'wood',tm);b([0,h+.36,-d/2-.2],[w+.6,.22,d+.75],'wood',o.trim||tm);
 for(let y=y0;y<h-.6;y+=step){b([0,y+.06,-d/2],[w-.5,.13,d-.06],'wood',tm);if(y+step>h)break;let x=-w/2+.4;while(x<w/2-.6){const f=o.fill??1,lay=R();const born=o.grow?(R()<.62?1:2+floor(R()*4.99)):0;const run=ctx.from,rl=o.grow?max(ctx.from,born):ctx.from;if(R()>f){x+=r(.5,1.6);continue}
   withCtx({from:rl,late:o.grow?.9:ctx.late},()=>{newObj(p[1]+y);if(lay<.62){const k=floor(r(2,6)),n=floor(r(2,min(6,(step-.25)/.2)));const l=r(.32,.42);for(let j=0;j<k&&x+l<w/2-.3;j++){const nn=max(1,n+(R()<.3?-1:0));const c=pick(BOX);for(let q=0;q<nn;q++){const cc=R()<.75?c:pick(BOX);b([x+l/2+r(-.02,.02),y+.22+q*.2,-d+.28+.6+r(-.12,.04)],[l-.03,.18,1.2],'paper',cc,{seg:9,vary:.12,only:['-z','+y','+x','-x'],keep:1});if(R()<.55)b([x+l/2,y+.22+q*.2,-d+.24+r(-.02,0)],[.14,.09,.02],'paper','#e6d6ae',{seg:9,only:['-z'],keep:1})}x+=l}}
   else if(lay<.86){const k=floor(r(3,8));for(let j=0;j<k&&x+.2<w/2-.3;j++){const t=r(.13,.24),hh=r(.75,1.15);b([x+t/2,y+.13+hh/2,-d+.75],[t-.015,hh,.9],'paper',pick(BOX),{seg:9,vary:.15,rz:R()<.12?8:0,only:['-z','+y','+x','-x'],keep:1});x+=t}}
   else{const pn=pick(['jar_samples','candle','bottle_a','hourglass','book_stack']);x+=1.0;if(o.props!==0&&R()<.5)prop(pn,at([x-.5,y+.13,-d+.7]),ry+r(-30,30),.62)}});x+=r(.05,.28)}}
 if(o.solid!==0){const cx=at([0,0,-d/2]),f=abs(cos(ry*D))>.7;block(cx[0]-(f?w/2:d/2),cx[0]+(f?w/2:d/2),cx[2]-(f?d/2:w/2),cx[2]+(f?d/2:w/2),p[1],p[1]+h,'shelves')}}
// balustrade between two points at height y
export function rail(a,b,o={}){const L=hypot(b[0]-a[0],b[2]-a[2]),n=max(1,round(L/.95)),tm=o.color||'#4a3020';beam([a[0],a[1]+3.2,a[2]],[b[0],b[1]+3.2,b[2]],.42,.26,'wood',tm,{seg:3});beam([a[0],a[1]+.25,a[2]],[b[0],b[1]+.25,b[2]],.3,.2,'wood',tm,{seg:3});for(let i=0;i<=n;i++){const t=i/n,p=[0,1,2].map(k=>a[k]+(b[k]-a[k])*t),big=i==0||i==n;if(big)turn(p,[[.3,0],[.3,.8],[.22,.95],[.22,3],[.34,3.15],[.34,3.5],[.1,3.6],[.27,3.95],[.02,4.2]],'wood',tm,{n:8});else turn([p[0],p[1]+.3,p[2]],[[.07,0],[.15,.7],[.06,1.1],[.11,1.9],[.07,2.85]],o.iron?'metal':'wood',o.iron||tm,{n:6})}
 if(o.solid!==0)block(min(a[0],b[0])-.2,max(a[0],b[0])+.2,min(a[2],b[2])-.2,max(a[2],b[2])+.2,a[1],a[1]+4,'rail')}
// spiral stair. ang in degrees, dir = +1/-1, turn = degrees swept; registers a walkable helix
export function spiral(c,y0,y1,rad,a0,sweep,o={}){const n=round((y1-y0)/.92),dy=(y1-y0)/n,da=sweep/n,tm=o.color||'#3f2a1d';const pt=(a,q,y)=>[c[0]+cos(a*D)*q,y,c[1]+sin(a*D)*q];turn([c[0],y0,c[1]],[[.55,0],[.55,.6],[.4,.8],[.4,y1-y0+(o.cap??3)],[.6,y1-y0+(o.cap??3)+.2],[.3,y1-y0+(o.cap??3)+.7],[.02,y1-y0+(o.cap??3)+1.2]],'wood',tm,{n:10});let ph=null,ps=null;
 for(let i=0;i<n;i++){const a=a0+da*(i+.5),y=y0+dy*(i+1),k=5,h=abs(da)/2+1.2;newObj(y);for(let q=0;q<k;q++){}const M=rot(0,-a,0);const wd=2*rad*sin(h*D);// wedge tread from three boxes that widen
   for(const[ra,rb]of[[.35,rad*.36],[rad*.36,rad*.68],[rad*.68,rad]]){const m=(ra+rb)/2;box(pt(a,m,y-.12),[rb-ra,.24,wd*rb/rad],'wood',tm,{M,seg:2,keep:1})}box(pt(a+da/2*-.9,rad*.55,y-.5),[rad*.8,.7,.1],'wood',o.riser||tm,{M:rot(0,-(a-da/2*.9),0),seg:2,keep:1});
   const open=o.cap===0?i==n-1:i==0;const e=pt(a,rad-.2,y);if(open){ph=null}else{turn(e,[[.07,0],[.13,.8],[.06,1.3],[.1,2.2],[.07,3.05]],o.iron?'metal':'wood',o.iron||tm,{n:6,keep:1});const hd=pt(a,rad-.2,y+3.1);if(ph)beam(ph,hd,.36,.24,'wood',tm,{seg:4,keep:1});ph=hd}const st=pt(a,rad,y-.45);if(ps)beam(ps,st,.2,.9,'wood',tm,{seg:4,keep:1});ps=st}
 stairs.push({x:c[0],z:c[1],r:rad,y0,y1,a0,sweep,from:ctx.from,to:ctx.to})}
export const NAMES={};
