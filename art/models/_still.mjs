// Helpers for the maker's board (still_*.mjs, wandfine_*.mjs). Not a model file. Owner: away team (shop look).
// Everything here makes detail out of GEOMETRY and vertex shade, because Roblox material textures blur when the camera is this close.
import * as P from './_props.mjs';
export * from './_props.mjs';
const {T,V,sin,cos,PI,abs,min,max,floor,hypot,lerp,cl,ss,surf}=P;
export const TAU=2*PI;
const h2=(x,y)=>{let h=Math.imul(x|0,374761393)^Math.imul(y|0,668265263);h=Math.imul(h^(h>>>13),1274126177);return((h^(h>>>16))>>>0)/4294967296};
export const n2=(x,y)=>{const i=floor(x),j=floor(y),f=x-i,g=y-j,u=f*f*(3-2*f),v=g*g*(3-2*g);return lerp(lerp(h2(i,j),h2(i+1,j),u),lerp(h2(i,j+1),h2(i+1,j+1),u),v)};
export const fbm=(x,y,o=3)=>{let s=0,a=.5,t=0;for(let k=0;k<o;k++){s+=a*n2(x,y);t+=a;x=x*2.03+11.7;y=y*2.03+5.3;a*=.5}return s/t};
// r(y) from profile control points [[r,y]...] (y rising). Smooth through beads; put two points close together for a crisp groove.
export function profile(pts){const c=P.sprof(pts,10);return y=>{if(y<=c[0][1])return c[0][0];for(let i=1;i<c.length;i++)if(y<=c[i][1]){const a=c[i-1],b=c[i],k=(y-a[1])/max(1e-6,b[1]-a[1]);return lerp(a[0],b[0],k)}return c[c.length-1][0]}}
// ring positions: denser where the profile bends (so beads stay round and the long taper stays cheap)
export function rings(r,y0,y1,n){const N=600,w=[0];for(let i=1;i<=N;i++){const y=lerp(y0,y1,i/N),d=y1-y0,e=d/N,k=abs(r(y+e)-2*r(y)+r(y-e))/(e*e),s=abs(r(y+e)-r(y-e))/(2*e);w.push(w[i-1]+1+min(60,k*.5)+min(8,s*3))}
 const out=[];for(let j=0;j<=n;j++){const t=j/n*w[N];let i=1;while(i<N&&w[i]<t)i++;const k=(t-w[i-1])/max(1e-9,w[i]-w[i-1]);out.push(lerp(y0,y1,(i-1+k)/N))}out[0]=y0;out[n]=y1;return out}
// figure of a board cut from a log: 0 = pale early wood, 1 = dark late-wood line. p in studs; ax = where the pith runs.
export const figure=(x,y,z,o={})=>{const f=o.f||34,dx=x-(o.px??.5)-(o.lean??.04)*y,dz=z-(o.pz??.12),d=hypot(dx,dz)*f+(o.wob??1.1)*fbm(y*(o.run??1.3)+7,x*3+z*3+(o.seed||0))+.35*sin(y*2.1+(o.seed||0));const s=.5+.5*sin(d*TAU);return ss(.45,.96,s)};
// turned piece along +Y with radius r(y); warp(y,q)->radius multiplier; returns geometry and keeps (y,q) so that shade can read them back
export function turn(r,ys,seg,warp){const n=ys.length-1;const g=surf((a,t)=>{const j=Math.round(t*n),y=ys[j],q=a*TAU,R=max(1e-4,r(y)*(warp?warp(y,q):1));return[cos(q)*R,y,sin(q)*R]},seg,n,true);return g}
// caps for an open turned piece (fans), so no hole shows at pommel or tip
export const cap=(r,y,seg,up)=>{const g=new T.CircleGeometry(r,seg);g.rotateX(up?-PI/2:PI/2);g.translate(0,y,0);return g};
// bend a wand that lies along Y: small bow and a kink, so that it is hand-made and not a ruler
export const bow=(g,fx,fz)=>P.deform(g,(x,y,z)=>[x+fx(y),y,z+fz(y)]);
// multiply vertex shade by fn(x,y,z,nx,ny,nz), keeping winding flags
export const tone=(g,fn)=>P.shade(g,fn);
