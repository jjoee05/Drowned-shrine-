// node build.mjs <build/geo> <out dir>  : lays the shop out and writes raw arrays for bake.c and layout.json for the checks and the viewer
import fs from 'fs';import * as K from './lib.mjs';
K.setGeo(process.argv[2]);const out=process.argv[3];const {SH}=await import('./scene.mjs');fs.mkdirSync(out,{recursive:true});
const n=K.S.n;let v=Float32Array.from(K.S.v),i=Uint32Array.from(K.S.i);
fs.writeFileSync(out+'/v.f32',Buffer.from(v.buffer));fs.writeFileSync(out+'/i.u32',Buffer.from(i.buffer));
fs.writeFileSync(out+'/lights.txt',K.lights.map(l=>[...l.p,...l.c,l.pow,...(l.n||[0,0,0]),l.rad,l.from,l.to].join(' ')).join('\n')+'\n');
fs.writeFileSync(out+'/layout.json',JSON.stringify({shell:SH,marks:K.marks,blocks:K.blocks,floors:K.floors,stairs:K.stairs,flames:K.flames,props:K.objs}));
const per=[0,0,0,0,0,0];for(let t=0;t<i.length;t+=3)per[v[i[t]*16+12]-1]++;
console.log('verts',n,'tris',i.length/3,'by step',per.join(' '),'lights',K.lights.length,'missing',[...K.missing].join(' '));
