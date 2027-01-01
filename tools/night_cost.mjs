// node tools/night_cost.mjs [how many shapes to list]   how many triangles each night place asks the machine to draw, and which shapes cost most. Needs build/geo and build/maps. Owner: nights.
// near = within 120 studs of a marker (where people go); shade = of those, what is drawn a second time for the moon's shadow.
import fs from 'fs';
const G={},get=e=>{const [m,id]=e.split('__');if(!(m in G)){const f=`build/geo/${m}.json`;G[m]=fs.existsSync(f)?JSON.parse(fs.readFileSync(f)):null}return G[m]&&G[m].pieces.find(p=>p.id==id)};
const PRIM={WedgePart:8,Block:12,Ball:400,Upright:100,Cylinder:100},list=+process.argv[2]||6;
const named=process.argv.slice(3); // or any maps by name: node tools/night_cost.mjs 12 Street Shop6
for(const a of named.length?named:['oak','wood','bridge','church','cliffs','glade','mountain','ride']){
 const f=named.length?`build/maps/${a}.json`:`build/maps/Area_${a}.json`;if(!fs.existsSync(f))continue;const j=JSON.parse(fs.readFileSync(f)),M=Object.values(j.markers).flat().filter(m=>m.cf).map(m=>m.cf);
 let all=0,near=0,shade=0,n=0;const by={};
 for(const p of j.parts){const g=p.e&&get(p.e),t=g?(Array.isArray(g.tris)?g.tris.length/3:g.tris)||(g.p.length/9):PRIM[p.s]||12;all+=t;if(p.t>=1||!M.some(m=>Math.hypot(m[0]-p.c[0],m[2]-p.c[2])<120))continue;near+=t;n++;if(p.sh)shade+=t;const k=p.e||p.s,b=by[k]||(by[k]=[0,0,0]);b[0]+=t;b[1]++;b[2]+=p.sh?t:0}
 console.log(a.padEnd(9),`all ${(all/1e6).toFixed(2)}M  near ${(near/1e6).toFixed(2)}M in ${n} pieces  shade ${(shade/1e6).toFixed(2)}M  lights ${(j.lights||[]).length}, with shadows ${(j.lights||[]).filter(l=>l.sh).length}`);
 for(const [k,b] of Object.entries(by).sort((x,y)=>y[1][0]+y[1][2]-x[1][0]-x[1][2]).slice(0,list))console.log('   ',k.padEnd(34),String(b[1]).padStart(4),'x',String(Math.round(b[0]/b[1])).padStart(6),' =',(b[0]/1e3).toFixed(0)+'k','shade',(b[2]/1e3).toFixed(0)+'k')}
