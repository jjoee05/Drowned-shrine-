// Pictures of the hall's door from the built Street: node tools/hall_door_shot.mjs → build/maps/HallShut.json, HallOpen.json (then tools/render.mjs map HallOpen ...). Owner: front
import fs from 'fs';const j=JSON.parse(fs.readFileSync('build/maps/Street.json')),is=(p,k)=>(p.e||'').startsWith(k),out=(n,parts,lights)=>fs.writeFileSync(`build/maps/${n}.json`,JSON.stringify({...j,name:n,parts,lights}));
out('HallShut',j.parts.filter(p=>!is(p,'hall_porch')),j.lights.filter(l=>l.n!='HallLight'));
const turn=(p,m)=>{const a=m*104*Math.PI/180,c=Math.cos(a),s=Math.sin(a),h=[-99.55,2.12,-17+m*3.79],q=p.c,R=(x,z)=>[x*c+z*s,-x*s+z*c],o=[...q],[x,z]=R(q[0]-h[0],q[2]-h[2]);o[0]=h[0]+x;o[2]=h[2]+z;for(let k=0;k<3;k++){const[u,v]=R(q[3+k],q[9+k]);o[3+k]=u;o[9+k]=v}return{...p,c:o}};
out('HallOpen',j.parts.filter(p=>!is(p,'hall_chain')).map(p=>is(p,'hall_leaf_a')?turn(p,1):is(p,'hall_leaf_b')?turn(p,-1):is(p,'hall_arch__flame')?{...p,k:'ffcf86'}:p),j.lights);
