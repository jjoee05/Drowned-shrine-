// node tools/bench_outline.mjs   build/geo/wand_*.json → src/shared/WandOutline.luau     Owner: bench. Run again (after node art/build.mjs) when a wand model is added or changes.
// The side view of every wand model as two lines, handle (x=0) to tip (x=1), in studs of a wand 3.2 long: what a maker would chalk on the blank.
import fs from 'fs';const N=48,out=[];
for(const f of fs.readdirSync('build/geo').filter(f=>/^wand_[a-z]{1,2}(_fine)?\.json$/.test(f)).sort()){const m=JSON.parse(fs.readFileSync('build/geo/'+f)),tri=[];
 for(const p of m.pieces)for(let i=0;i<p.p.length;i+=3)tri.push([p.p[i]+p.pos[0],p.p[i+1]+p.pos[1],p.p[i+2]+p.pos[2]]);
 const lo=[0,1,2].map(a=>Math.min(...tri.map(v=>v[a]))),hi=[0,1,2].map(a=>Math.max(...tri.map(v=>v[a])));const L=hi.map((h,a)=>h-lo[a]),l=L.indexOf(Math.max(...L)),o=[0,1,2].filter(a=>a!=l),s=L[o[0]]>=L[o[1]]?o[0]:o[1];
 const T=Array(N+1).fill(-9),B=Array(N+1).fill(9);
 for(let i=0;i<tri.length;i+=3)for(const[a,b]of[[0,1],[1,2],[2,0]]){const A=tri[i+a],C=tri[i+b],u0=(A[l]-lo[l])/L[l]*N,u1=(C[l]-lo[l])/L[l]*N;for(let k=Math.max(0,Math.floor(Math.min(u0,u1)));k<=Math.min(N,Math.ceil(Math.max(u0,u1)));k++){const t=Math.abs(u1-u0)<1e-6?0:Math.min(1,Math.max(0,(k-u0)/(u1-u0))),v=A[s]+(C[s]-A[s])*t;T[k]=Math.max(T[k],v);B[k]=Math.min(B[k],v)}}
 const th=(a,b)=>{let q=0;for(let k=a;k<b;k++)q+=T[k]-B[k];return q/(b-a)};out.push({n:f.slice(0,-5),T,B,k:3.2/L[l],ax:'xyz'[l],head:th(2,16),tail:th(33,47)})}
const flipped=out.filter(q=>q.head<q.tail).length>out.length/2;console.log(out.map(q=>`${q.n}:${q.ax}:${q.head.toFixed(2)}/${q.tail.toFixed(2)}`).join(' '),'flip',flipped);
const r=(q,a)=>(flipped?[...a].reverse():a).map(v=>+(v*q.k).toFixed(3)).join(', ');
fs.writeFileSync('src/shared/WandOutline.luau',`--!strict
-- Made by tools/bench_outline.mjs from the wand models: do not edit. Owner: bench. [model] = { top = ${N+1} heights from handle to tip, bottom = the same }, in studs of a wand 3.2 long.
return {
${out.map(q=>`	${q.n} = { top = { ${r(q,q.T)} }, bottom = { ${r(q,q.B)} } },`).join('\n')}
} :: { [string]: { top: { number }, bottom: { number } } }
`);
