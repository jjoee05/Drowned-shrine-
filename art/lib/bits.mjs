// Real materials for small things. Owner: surfaces chat (29 Dec). bit(geometry, 'brass') lays one 256-pixel cell of assets/textures/surf_bits_* (tools/scans/surfsheets.py) over a finished geometry:
// every loose part gets its own piece of the photograph, grain along its longest side, at true size where it fits, and folded back and forth where it is long. Call it LAST (merge() forgets it).
import * as T from 'three';
export const CELLS=['iron','rust','brass','brown','leather','paper','glaze','wool','felt','straw','enamel','wax','cork','fur','tin','glass'];
export const OWN=new Set(['iron','rust','brass','brown','paper','straw']); // these bring their own colour: the piece stays white. The rest are grey and take the piece's colour
export function loose(P){const N=P.count,id=new Int32Array(N),key=new Map(),par=[];const f=a=>{while(par[a]!=a)a=par[a]=par[par[a]];return a};
 for(let i=0;i<N;i++){const q=Math.round(P.getX(i)*400)+','+Math.round(P.getY(i)*400)+','+Math.round(P.getZ(i)*400);let a=key.get(q);if(a==null){a=par.length;key.set(q,a);par.push(a)}id[i]=a}
 for(let i=0;i<N;i+=3){const a=f(id[i]);par[f(id[i+1])]=a;par[f(id[i+2])]=f(a)}
 const box={};let n=0;for(let i=0;i<N;i++){const r=f(id[i]);id[i]=r;const b=box[r]??={lo:[1e9,1e9,1e9],hi:[-1e9,-1e9,-1e9],n:n++},p=[P.getX(i),P.getY(i),P.getZ(i)];for(let j=0;j<3;j++){b.lo[j]=Math.min(b.lo[j],p[j]);b.hi[j]=Math.max(b.hi[j],p[j])}}return{id,box}}
const fr=x=>x-Math.floor(x),cl=(x,a,b)=>Math.min(b,Math.max(a,x));
export function bit(geo,cell,{S=1.8,dark=.62,vary=.2,ao=true}={}){const ci=CELLS.indexOf(cell);if(ci<0)throw Error('bits: no cell '+cell);const g=geo.index?geo.toNonIndexed():geo.clone(),P=g.attributes.position,N=P.count;if(!g.attributes.normal)g.computeVertexNormals();
 const{id,box}=loose(P),M=g.attributes.normal,had=g.attributes.color,U=new Float32Array(N*2),C=new Float32Array(N*3),cx=(ci%4)/4,cy=Math.floor(ci/4)/4;
 for(const b of Object.values(box)){const s=b.hi.map((v,j)=>v-b.lo[j]);b.s=s;b.g=s.indexOf(Math.max(...s));b.c=b.lo.map((v,j)=>(v+b.hi[j])/2);b.tone=1-vary*fr(b.n*.618+.3);b.o=[fr(b.n*.7549+.2),fr(b.n*.5698+.4)]}
 const m=.035;for(let i=0;i<N;i+=3){const b=box[id[i]],p=[0,1,2].map(j=>[P.getX(i+j),P.getY(i+j),P.getZ(i+j)]),e=[0,1].map(j=>p[j+1].map((v,q)=>v-p[0][q])),n=[Math.abs(e[0][1]*e[1][2]-e[0][2]*e[1][1]),Math.abs(e[0][2]*e[1][0]-e[0][0]*e[1][2]),Math.abs(e[0][0]*e[1][1]-e[0][1]*e[1][0])],face=n.indexOf(Math.max(...n)),gr=face==b.g?(face+1)%3:b.g,ac=3-face-gr;
  for(const[k,a]of[[0,ac],[1,gr]]){const x=b.s[a],q=j=>p[j][a]-b.c[a];if(x<=S*2.2){const s=(1-2*m)/Math.max(S,x),r=(1-2*m-x*s)/2;for(let j=0;j<3;j++)U[(i+j)*2+k]=.5+q(j)*s+(b.o[k]*2-1)*r}
   else{const s=(1-2*m)/S,mid=(q(0)+q(1)+q(2))/3*s+b.o[k]*7+50,t=mid%2,dn=t>1,c0=dn?2-t:t;for(let j=0;j<3;j++){const d=(q(j)*s+b.o[k]*7+50-mid)*(dn?-1:1);U[(i+j)*2+k]=cl(m+c0*(1-2*m)+d,m,1-m)}}}
  for(let j=0;j<3;j++){const h=i+j;U[h*2]=cx+cl(U[h*2],m,1-m)/4;U[h*2+1]=cy+cl(U[h*2+1],m,1-m)/4;const ny=M.getY(h),t=cl((ny+1)/1.1,0,1);let v=(had?had.getX(h):1)*b.tone*(ao?dark+(1-dark)*t*t*(3-2*t):1);C[h*3]=C[h*3+1]=C[h*3+2]=cl(v,0,1)}}
 g.setAttribute('uv',new T.Float32BufferAttribute(U,2));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.userData.skin='bits';return g}
