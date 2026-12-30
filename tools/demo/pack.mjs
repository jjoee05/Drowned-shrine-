// node tools/demo/pack.mjs <outdir>: the game's own maps (build/maps, build/geo) → small binary files for tools/demo/index.html, the graphics demo. Owner: people chat.
// Shapes far from where one can stand get fewer triangles (meshoptimizer); equal shapes are drawn once and repeated; the rest is joined by surface in 40-stud squares.
import fs from 'fs';import {createRequire} from 'module';const rq=createRequire('/tmp/npm/');const {MeshoptSimplifier:MS}=rq('meshoptimizer');const sharp=rq('sharp');await MS.ready;
const OUT=process.argv[2];fs.mkdirSync(OUT+'/t',{recursive:true});
const SRC=fs.readFileSync('src/shared/MaterialSet.luau','utf8'),SET={};for(const m of SRC.matchAll(/(\w+) = \{ set = "(\w+)", studs = ([\d.]+)/g))SET[m[1]]={set:m[2],studs:+m[3]};
const has=s=>fs.existsSync(`assets/textures/${s}_c.jpg`);
const cache={},geoFile=n=>cache[n]??=(()=>{const f=`build/geo/${n}.json`;return fs.existsSync(f)?JSON.parse(fs.readFileSync(f)):{pieces:[]}})();
const G={};const geo=(e,q)=>{const k=e+'|'+(q||'');if(k in G)return G[k];const i=e.lastIndexOf('__');let a=e.split('__')[0],p=geoFile(a).pieces.find(p=>a+'__'+p.id==e);if(!p||!p.p.length)return G[k]=null;return G[k]=weld(p.p,p.n,p.c,p.u,q)};
const H=new DataView(new ArrayBuffer(4));
function weld(P,N,C,U,q){const n=P.length/3,mp=new Map(),idx=new Uint32Array(n),v=[];const st=8;for(let i=0;i<n;i++){let u,w;if(U){u=U[i*2];w=U[i*2+1]}else{const a=[Math.abs(N[i*3]),Math.abs(N[i*3+1]),Math.abs(N[i*3+2])],k=a.indexOf(Math.max(...a)),e=[0,1,2].filter(j=>j!=k);u=P[i*3+e[0]]/8;w=P[i*3+e[1]]/8}
 const key=[Math.round(P[i*3]*2000),Math.round(P[i*3+1]*2000),Math.round(P[i*3+2]*2000),Math.round(N[i*3]*24),Math.round(N[i*3+1]*24),Math.round(N[i*3+2]*24),Math.round(u*1500),Math.round(w*1500),Math.round(C[i]*24)].join();let j=mp.get(key);if(j===undefined){j=v.length;mp.set(key,j);v.push([P[i*3],P[i*3+1],P[i*3+2],N[i*3],N[i*3+1],N[i*3+2],u,w,C[i]])}idx[i]=j}
 const pos=new Float32Array(v.length*3);v.forEach((x,i)=>pos.set([x[0],x[1],x[2]],i*3));let lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];for(const x of v)for(let k=0;k<3;k++){lo[k]=Math.min(lo[k],x[k]);hi[k]=Math.max(hi[k],x[k])}return{v,idx,pos,size:hi.map((h,k)=>h-lo[k]),tris:n/3,lods:{1:idx}}}
const lod=(g,l)=>g.lods[l]??=(()=>{const t=Math.max(12,Math.floor(g.idx.length*l/3)*3);let[r]=MS.simplify(g.idx,g.pos,3,t,.06);if(r.length>t*2.2)try{const[s]=MS.simplifySloppy(g.idx,g.pos,3,t,.12);if(s.length>8)r=s}catch{}return r})();
const L=[1,.5,.25,.12,.06,.03];
// simple solids
const cyl=(ax)=>{const P=[],N=[],n=18;for(let i=0;i<n;i++){const a=i/n*2*Math.PI,b=(i+1)/n*2*Math.PI,A=[Math.cos(a)/2,Math.sin(a)/2],B=[Math.cos(b)/2,Math.sin(b)/2];const s=(x,y,nx,h)=>{P.push(x[0],y,x[1]);N.push(...nx)};const na=[A[0]*2,0,A[1]*2],nb=[B[0]*2,0,B[1]*2];s(A,-.5,na);s(A,.5,na);s(B,.5,nb);s(A,-.5,na);s(B,.5,nb);s(B,-.5,nb);s([0,0],.5,[0,1,0]);s(B,.5,[0,1,0]);s(A,.5,[0,1,0]);s([0,0],-.5,[0,-1,0]);s(A,-.5,[0,-1,0]);s(B,-.5,[0,-1,0])}if(ax)for(const a of[P,N])for(let i=0;i<a.length;i+=3){const x=a[i],y=a[i+1];a[i]=-y;a[i+1]=x}return{P,N}};
const poly=(v,f)=>{const P=[],N=[];for(const[a,b,c]of f){const A=v[a],B=v[b],C=v[c],u=B.map((x,i)=>x-A[i]),w=C.map((x,i)=>x-A[i]);let n=[u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0]];const l=Math.hypot(...n)||1;n=n.map(x=>x/l);const m=[0,1,2].map(i=>(A[i]+B[i]+C[i])/3);let q=[A,B,C];if(n[0]*m[0]+n[1]*m[1]+n[2]*m[2]<0){n=n.map(x=>-x);q=[A,C,B]}for(const p of q){P.push(...p);N.push(...n)}}return{P,N}};
const box=(()=>{const v=[];for(const x of[-.5,.5])for(const y of[-.5,.5])for(const z of[-.5,.5])v.push([x,y,z]);return poly(v,[[0,1,3],[0,3,2],[4,6,7],[4,7,5],[0,4,5],[0,5,1],[2,3,7],[2,7,6],[0,2,6],[0,6,4],[1,5,7],[1,7,3]])})();
const ball=(()=>{const P=[],N=[],a=14,b=9,p=(i,j)=>{const t=i/a*2*Math.PI,f=j/b*Math.PI;return[Math.sin(f)*Math.cos(t),Math.cos(f),Math.sin(f)*Math.sin(t)]};for(let i=0;i<a;i++)for(let j=0;j<b;j++)for(const q of[p(i,j),p(i+1,j),p(i+1,j+1),p(i,j),p(i+1,j+1),p(i,j+1)]){P.push(...q.map(x=>x/2));N.push(...q)}return{P,N}})();
const B={Block:box,Ball:ball,Cylinder:cyl(1),Upright:cyl(0),WedgePart:poly([[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5],[.5,.5,.5],[-.5,.5,.5]],[[0,1,2],[0,2,3],[3,2,4],[3,4,5],[0,5,4],[0,4,1],[0,3,5],[1,4,2]]),CornerWedgePart:poly([[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5],[.5,.5,-.5]],[[0,1,2],[0,2,3],[0,3,4],[3,2,4],[2,1,4],[1,0,4]])};
const lin=h=>[0,2,4].map(i=>{const c=parseInt(h.slice(i,i+2),16)/255;return c<=.04045?c/12.92:((c+.055)/1.055)**2.4});
const TILE=new Set();const matKey=p=>{if(p.q){TILE.add(SET[p.q]?.set||'wild_'+p.q);return'S:'+(SET[p.q]?.set||'wild_'+p.q)}if(p.m=='Neon')return'N:'+(p.t>0?p.t.toFixed(1):0);if(p.m=='Glass'&&(p.e?p.e.includes('Puddle'):Math.abs(p.c[1]+.07)<.03&&p.z[1]<.08))return'W:0';if(p.m=='Glass')return'G:'+p.t.toFixed(1);const s=SET[p.m];if(s&&has(s.set)){TILE.add(s.set);return'T:'+s.set+':'+(/Metal|Foil|Diamond/.test(p.m)?1:0)+':'+(p.t>0?p.t.toFixed(1):0)}return'P:'+(/Metal|Foil|Diamond/.test(p.m)?1:0)+':'+(p.t>0?p.t.toFixed(1):0)};
const dseg=(p,path)=>{let m=1e9;for(let i=0;i<path.length;i++){const a=path[i],b=path[i+1]||a,d=[0,1,2].map(k=>b[k]-a[k]),l=d[0]**2+d[1]**2+d[2]**2,t=l?Math.max(0,Math.min(1,((p[0]-a[0])*d[0]+(p[1]-a[1])*d[1]+(p[2]-a[2])*d[2])/l)):0;m=Math.min(m,Math.hypot(...[0,1,2].map(k=>p[k]-a[k]-d[k]*t)))}return m};
function load(name,off){const m=JSON.parse(fs.readFileSync(`build/maps/${name}.json`));m.parts=m.parts.filter(p=>!p.u);const o=v=>v.map((x,i)=>i<3?x-off[i]:x);return{parts:m.parts.map(p=>({...p,c:o(p.c)})),lights:m.lights.map(l=>({...l,p:o(l.p)})),marks:Object.fromEntries(m.markers.map(k=>[k.name,o(k.cf).slice(0,3).map(x=>+x.toFixed(2))]))}}
const key=p=>[p.e,p.s,p.q,p.m,p.k,p.t,...p.c.map(x=>x.toFixed(2)),...p.z.map(x=>x.toFixed(2))].join();
const isWater=p=>p.m=='Glass'&&Math.abs(p.c[1]+.07)<.03&&p.z[1]<.08,isBed=p=>p.m=='Slate'&&Math.abs(p.c[1]+.32)<.03&&p.z[1]<.07;
function emit(file,set,path,budget,known){ // known: shapes written by files loaded before this one
 const items=[];const water=[],texts=[];let box=[1e9,-1e9];
 for(const p of set.parts){if(p.x)texts.push({x:p.x,c:p.c,z:p.z});const r=Math.hypot(...p.z)/2,d=Math.max(1.5,dseg(p.c,path)-r*.7);
  
  const g=p.e&&geo(p.e,p.q);if(p.e&&!g&&!p.s)continue;items.push({p,g,r,d})}
 let K=1e3,lo=1,hi=1e7;const pick=(i,K)=>{const want=K*(i.r/i.d)**1.5*Math.min(1,i.g.tris/400);let l=1;for(const x of L)if(i.g.tris*x>=want)l=x;return l},sum=K=>{let s=0;for(const i of items)s+=i.g?i.g.tris*pick(i,K):12;return s};
 for(let n=0;n<40;n++){K=Math.sqrt(lo*hi);if(sum(K)>budget)hi=K;else lo=K}
 const by=new Map();const single={};let tris=0,drop=0;
 for(const i of items){const{p,g}=i;if(i.r/i.d<.0035){drop++;continue}const mk=matKey(p);const small=i.r<1.4||i.d>90;
  if(g){const l=pick(i,K);const k=[p.e,p.q||'',l,mk,p.sh?1:0,small?1:0].join('|');(by.get(k)||by.set(k,[]).get(k)).push(i);i.l=l}else{(single[mk+'|'+(p.sh?1:0)+'|0']??=[]).push({i})}}
 const bufs=[];let at=0;const put=t=>{const b=Buffer.from(t.buffer,t.byteOffset,t.byteLength),pad=(4-b.length%4)%4;const o=at;bufs.push(b);if(pad)bufs.push(Buffer.alloc(pad));at+=b.length+pad;return o};
 const J={geos:{},inst:[],merged:[],water,texts,lights:set.lights.map(l=>({p:l.p.map(x=>+x.toFixed(2)),k:l.k,b:l.b,r:l.r,s:l.kind=='PointLight'?0:1,d:l.d,a:l.a,sh:l.sh?1:0})),marks:set.marks};
 const write=(V,I)=>{ // V rows [x,y,z,nx,ny,nz,u,v,r,g,b]
  const n=V.length;let lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];for(const v of V)for(let k=0;k<3;k++){if(v[k]<lo[k])lo[k]=v[k];if(v[k]>hi[k])hi[k]=v[k]}const c=lo.map((x,k)=>(x+hi[k])/2),s=Math.max(...hi.map((x,k)=>x-lo[k]),.001)/2;
  const p=new Int16Array(n*4),nn=new Int8Array(n*4),u=new Float32Array(n*2),cc=new Uint8Array(n*4);V.forEach((v,i)=>{for(let k=0;k<3;k++){p[i*4+k]=Math.round((v[k]-c[k])/s*32767);nn[i*4+k]=Math.round(Math.max(-1,Math.min(1,v[3+k]))*127);cc[i*4+k]=Math.round(Math.max(0,Math.min(1,v[8+k]))*255)}cc[i*4+3]=255;u[i*2]=v[6];u[i*2+1]=v[7]});
  tris+=0;return{n,i:I.length,c:c.map(x=>+x.toFixed(4)),s:+s.toFixed(5),p:put(p),nn:put(nn),u:put(u),cc:put(cc),ix:put(n<65536?Uint16Array.from(I):Uint32Array.from(I)),w:n<65536?0:1}};
 const compact=(g,I)=>{const m=new Map(),V=[],R=[];for(const i of I){let j=m.get(i);if(j===undefined){j=V.length;m.set(i,j);V.push(g.v[i])}R.push(j)}return{V,R}};
 const us=p=>{if(p.q)return[1,0];const s=SET[p.m];return[s?8/s.studs:1,p.m=='WoodPlanks'?1:0]};
 for(const[k,l]of by){const[e,q,lv,mk,sh,sm]=k.split('|');const g=l[0].g;const I=lod(g,+lv);tris+=I.length/3*l.length;
  if(l.length==1&&I.length<60000){(single[mk+'|'+sh+'|'+sm]??=[]).push({i:l[0],I});continue}
  const gk=e+'|'+q+'|'+lv+'|'+(q?'':mk);if(!known.has(gk)&&!J.geos[gk]){const{V,R}=compact(g,I);const[a,rot]=us(l[0].p);J.geos[gk]=write(V.map(v=>[v[0],v[1],v[2],v[3],v[4],v[5],(rot?v[7]:v[6])*a,(rot?v[6]:v[7])*a,v[8],v[8],v[8]]),R)}
  const M=new Float32Array(l.length*16),C=new Uint8Array(l.length*4);l.forEach(({p},j)=>{const c=p.c,s=p.z.map((z,k)=>z/Math.max(g.size[k],.001));M.set([c[3]*s[0],c[6]*s[0],c[9]*s[0],0,c[4]*s[1],c[7]*s[1],c[10]*s[1],0,c[5]*s[2],c[8]*s[2],c[11]*s[2],0,c[0],c[1],c[2],1],j*16);C.set(lin(p.k).map(x=>Math.round(x*255)),j*4)});
  J.inst.push({g:gk,m:mk,sh:+sh,sm:+sm,n:l.length,M:put(M),C:put(C)})}
 for(const k in single){const[mk,sh,sm]=k.split('|');const cells={};for(const o of single[k]){const p=o.i.p,c=[Math.floor(p.c[0]/40),Math.floor(p.c[2]/40)].join();(cells[c]??=[]).push(o)}
  for(const c in cells){const V=[],R=[];for(const{i,I}of cells[c]){const p=i.p,m=p.c,col=lin(p.k),[a,rot]=us(p);const add=(P,N,u,w,ao)=>{const x=[m[3]*P[0]+m[4]*P[1]+m[5]*P[2]+m[0],m[6]*P[0]+m[7]*P[1]+m[8]*P[2]+m[1],m[9]*P[0]+m[10]*P[1]+m[11]*P[2]+m[2]],n=[m[3]*N[0]+m[4]*N[1]+m[5]*N[2],m[6]*N[0]+m[7]*N[1]+m[8]*N[2],m[9]*N[0]+m[10]*N[1]+m[11]*N[2]];V.push([...x,...n,(rot?w:u)*a,(rot?u:w)*a,col[0]*ao,col[1]*ao,col[2]*ao])};
    const b=V.length;if(i.g){const s=p.z.map((z,k)=>z/Math.max(i.g.size[k],.001)),{V:vv,R:rr}=compact(i.g,I);for(const v of vv){let n=[v[3]/s[0],v[4]/s[1],v[5]/s[2]];const l=Math.hypot(...n)||1;add([v[0]*s[0],v[1]*s[1],v[2]*s[2]],n.map(x=>x/l),v[6],v[7],v[8])}for(const r of rr)R.push(b+r)}
    else{const q=B[p.s]||box;const st=p.q?(SET[p.q]?.studs||8):8;tris+=q.P.length/9;for(let j=0;j<q.P.length;j+=3){const P=[q.P[j]*p.z[0],q.P[j+1]*p.z[1],q.P[j+2]*p.z[2]];let N=[q.N[j]/Math.max(p.z[0],.01),q.N[j+1]/Math.max(p.z[1],.01),q.N[j+2]/Math.max(p.z[2],.01)];const l=Math.hypot(...N)||1;N=N.map(x=>x/l);const a=N.map(Math.abs),k=a.indexOf(Math.max(...a)),e=[0,1,2].filter(x=>x!=k);if(p.z[e[0]]<p.z[e[1]])e.reverse();add(P,N,P[e[0]]/st+(p.q?p.c[0]*.21:0),P[e[1]]/st+(p.q?p.c[2]*.16:0),1);R.push(V.length-1)}}}
   J.merged.push({m:mk,sh:+sh,sm:+sm,...write(V,R)})}}
 fs.writeFileSync(`${OUT}/${file}.bin`,Buffer.concat(bufs));fs.writeFileSync(`${OUT}/${file}.json`,JSON.stringify(J));for(const k in J.geos)known.add(k);
 console.log(file,'items',items.length,'dropped',drop,'tris',Math.round(tris),'draws',J.inst.length+J.merged.length,'MB',(at/1e6).toFixed(1),'json',(JSON.stringify(J).length/1e6).toFixed(2),'water',water.length)}
const only=process.argv[3];
if(!only||only=='forest'){const R=[['Area_road',[20000,0,4000]],['Area_road2',[22500,0,4000]],['Area_road3',[25000,0,4000]]].map(a=>load(...a)),ks=R.map(r=>new Set(r.parts.map(key))),com=p=>ks.every(s=>s.has(key(p)));const lk=l=>[...l.p.map(x=>x.toFixed(1)),l.k].join(),ls=R.map(r=>new Set(r.lights.map(lk)));
 const path=[[-12,6,-8],[2,5,2],[16,6,-4]];const kn=new Set();emit('forest',{parts:R[0].parts.filter(com),lights:R[0].lights.filter(l=>ls.every(s=>s.has(lk(l)))),marks:R[0].marks},path,620000,kn);
 R.forEach((r,i)=>emit('cart'+(i+1),{parts:r.parts.filter(p=>!com(p)),lights:r.lights.filter(l=>!ls.every(s=>s.has(lk(l)))),marks:r.marks},path,260000,new Set(kn)))}
if(!only||only=='town'){const kn=new Set();emit('town',load('Street',[0,0,0]),[[-70,5,-19],[70,5,-19]],560000,kn);
 for(const n of[2,3,4,5,6])emit('shop'+n,load('Shop'+n,[0,0,0]),n==2?[[-12,5,-20],[10,5,-20]]:[[-12,5,-20],[-8,5,4],[1,5,9],[-6,5,30]],n==2?260000:330000,new Set(kn))}
fs.writeFileSync(OUT+'/tiles'+(only||'')+'.json',JSON.stringify([...TILE]));let kb=0;
for(const s of TILE)for(const[k,sz,q]of[['c',1024,82],['n',1024,78],['r',512,60]]){const f=`${OUT}/t/${s}_${k}.webp`;if(!fs.existsSync(f)&&fs.existsSync(`assets/textures/${s}_${k}.jpg`))await sharp(`assets/textures/${s}_${k}.jpg`).resize(sz,sz,{withoutEnlargement:true}).webp({quality:q}).toFile(f);if(fs.existsSync(f))kb+=fs.statSync(f).size}
console.log('surfaces',TILE.size,(kb/1e6).toFixed(1),'MB');
