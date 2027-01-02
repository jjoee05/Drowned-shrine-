// node tools/night_far.mjs <Map> <tv|phone> "x,y,z"   rewrites build/maps/<Map>.json as client/Missions/_far would show it from that eye (the old one is kept as .full); "off" puts it back. For pictures with and without. Owner: nights.
import fs from 'fs';
const[,,a,dev,eye]=process.argv,f=`build/maps/${a}.json`,full=f+'.full';
if(dev=='off'){if(fs.existsSync(full))fs.renameSync(full,f);process.exit()}
if(!fs.existsSync(full))fs.copyFileSync(f,full);
const j=JSON.parse(fs.readFileSync(full)),e=eye.split(',').map(Number),lim=dev=='phone'?.022:.014,z0=j.markers.find(m=>m.name=='Arrive1').cf[2];
const FINE=/__(litter|stones|wood|blades|growth)$/,lamps=new Set(j.lights.map(l=>l.p.map(Math.round).join()));
const Z=a=='Area_mountain'?(e[2]-z0>-95?z=>z<-288:e[2]-z0<-285?z=>z>-70:null):null;
const n=j.parts.length;j.parts=j.parts.filter(p=>{const d=Math.hypot(p.c[0]-e[0],p.c[1]-e[1],p.c[2]-e[2]),r=Math.hypot(...p.z)/2;if(p.m=='Neon'||p.m=='Glass'||lamps.has(p.c.slice(0,3).map(Math.round).join()))return true;
 if(p.e&&FINE.test(p.e)&&/^(floor_|cover_|town_|surf)/.test(p.e))return d-6<(dev=='phone'?26:58);return!(d>75&&r/d<lim)&&!(Z&&Z(p.c[2]-z0))});
fs.writeFileSync(f,JSON.stringify(j));console.log(a,dev,n,'->',j.parts.length);
