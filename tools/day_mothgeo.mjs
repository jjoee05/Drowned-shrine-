// node tools/day_mothgeo.mjs : build/geo/day_mothp.json, the moth cut up by colour, because the preview draws one colour a piece (the game draws the real vertex colours). For tools/day_mothfilm. Owner: day.
import fs from 'fs';import * as kit from '../art/lib/kit.mjs';import make from '../art/models/day_moth.mjs';
let r=make(kit);r=Array.isArray(r)?r[0]:r;const out=[];
for(const p of r.pieces){const g=p.geo,P=g.attributes.position.array,C=g.attributes.color.array,n=P.length/9,B=new Map(),base=parseInt((p.color||'#ffffff').slice(1),16),bc=[base>>16,base>>8&255,base&255].map(v=>v/255);
 for(let i=0;i<n;i++){const c=[0,1,2].map(k=>(C[i*9+k]+C[i*9+3+k]+C[i*9+6+k])/3*bc[k]),key=/^(fore|hind)/.test(p.id)?c.map(v=>Math.round(v*9)).join():'x';if(!B.has(key))B.set(key,{t:[],c:[0,0,0]});const b=B.get(key);b.t.push(i);c.forEach((v,k)=>b.c[k]+=v)}
 for(const b of B.values()){const q=[];for(const i of b.t)for(let k=0;k<9;k++)q.push(P[i*9+k]+(p.pos&&!g.userData.world?p.pos[k%3]*0:0));const lo=[1e9,1e9,1e9],hi=[-1e9,-1e9,-1e9];q.forEach((v,k)=>{lo[k%3]=Math.min(lo[k%3],v);hi[k%3]=Math.max(hi[k%3],v)});
  const mid=lo.map((v,k)=>(v+hi[k])/2),size=lo.map((v,k)=>Math.max(.002,hi[k]-v)),hex='#'+b.c.map(v=>Math.round(255*Math.min(1,v/b.t.length)).toString(16).padStart(2,'0')).join('');
  out.push({id:'q'+out.length,bone:p.bone,shape:'Block',pos:mid.map((v,k)=>v+(p.pos?.[k]||0)),size,color:hex,mat:p.mat,p:q.map((v,k)=>+(v-mid[k%3]).toFixed(4)),c:Array(q.length/3).fill(1)})}}
fs.writeFileSync('build/geo/day_mothp.json',JSON.stringify({name:'day_mothp',bones:r.bones,height:.3,pieces:out}));console.log(out.length,'pieces');
