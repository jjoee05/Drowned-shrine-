// node tools/uishot/counter.mjs Shop2 '<look json>' [zones whole,face,hands,coat,feet] [size 1920x1080] [anim idle] : photographs a customer at the counter from the very cameras of src/client/UI/Regard.luau
// → build/shots/<Shop>c_<zone>.jpg, for use as --bg of tools/uishot/render.mjs
import fs from 'fs';import path from 'path';import {execFileSync} from 'child_process';
process.chdir(path.resolve(import.meta.dirname,'../..'));const[shop='Shop2',look='{}',zones='whole',size='1920x1080',anim='idle',attrs='{}']=process.argv.slice(2);
const L=JSON.parse(look),map=JSON.parse(fs.readFileSync(`build/maps/${shop}.json`)),geo=JSON.parse(fs.readFileSync('build/geo/customer.json')),V=fs.readFileSync('src/client/UI/Regard.luau','utf8');
const pose=JSON.parse(execFileSync('../bin/lune',['run','tools/pose','customer',anim,'1.2',attrs],{encoding:'utf8',maxBuffer:1e8}).trim().split('\n').pop())[0];
{const st=JSON.parse(fs.readFileSync('build/maps/Street.json')),c0=map.markers.find(m=>m.name=='Customer').cf;map.parts.push(...st.parts.filter(p=>Math.hypot(p.c[0]-c0[0],p.c[2]-c0[2])<70+Math.max(...p.z)/2));map.lights.push(...st.lights)}
const mul=(a,b)=>{const r=a.slice(3),q=b.slice(3),o=[];for(let i=0;i<3;i++)o.push(a[i]+r[i*3]*b[0]+r[i*3+1]*b[1]+r[i*3+2]*b[2]);for(let i=0;i<3;i++)for(let j=0;j<3;j++)o.push(r[i*3]*q[j]+r[i*3+1]*q[3+j]+r[i*3+2]*q[6+j]);return o};
const cf=map.markers.find(m=>m.name=='Customer').cf,bp={};geo.bones.forEach(b=>bp[b[0]]=b.slice(2));
for(const p of geo.pieces){if(p.group){const[a,b]=p.group.split(':');if((L.groups||{})[a]!=b)continue}const b=bp[p.bone],w=pose?.[p.bone]||[...b,1,0,0,0,1,0,0,0,1];
 const lo=[9e9,9e9,9e9],hi=[-9e9,-9e9,-9e9];p.p.forEach((v,i)=>{lo[i%3]=Math.min(lo[i%3],v);hi[i%3]=Math.max(hi[i%3],v)});
 map.parts.push({c:mul(mul(cf,w),[p.pos[0]-b[0],p.pos[1]-b[1],p.pos[2]-b[2],1,0,0,0,1,0,0,0,1]),k:((L.colors||{})[p.slot]||p.color).replace('#',''),m:p.mat,r:0,s:'Block',sh:true,t:p.trans||0,z:hi.map((v,i)=>v-lo[i]),e:'customer__'+p.id})}
fs.writeFileSync(`build/maps/${shop}c.json`,JSON.stringify(map));
for(const z of zones.split(',')){const m=new RegExp(`\\b${z} = \\{ eye = \\{ ([^}]+) \\}, at = \\{ ([^}]+) \\}, fov = ([\\d.]+)`).exec(V),w=s=>mul(cf,[...s.split(',').map(Number),1,0,0,0,1,0,0,0,1]).slice(0,3).map(v=>v.toFixed(3)).join();
 console.log(execFileSync('node',['tools/render.mjs','map',shop+'c','--shot',`${z}|${w(m[1])}|${w(m[2])}`,'--fov',m[3],'--light',shop<'Shop3'?'day':'inside','--size',size],{encoding:'utf8'}).trim())}
