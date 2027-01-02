// node tools/night_view.mjs [how many shapes] [Map ...]   what the camera REALLY has to draw: from every marker, eight ways round, 70 degrees high on a wide screen, with what client/GroundDetail hides already left out (and client/Missions/_far; ALL=1: without that one).
// The worst view of each place, for a television (58 studs of ground detail) and a phone (26), and what it is made of. near/far = nearer or farther than 90 studs. Shade is not counted: see night_cost. Owner: nights.
import fs from 'fs';
const G={},get=e=>{const [m,id]=e.split('__');if(!(m in G)){const f=`build/geo/${m}.json`;G[m]=fs.existsSync(f)?JSON.parse(fs.readFileSync(f)):null}return G[m]&&G[m].pieces.find(p=>p.id==id)};
const PRIM={WedgePart:8,Block:12,Ball:400,Upright:100,Cylinder:100},N=+process.argv[2]||8,maps=process.argv.slice(3);
const FINE={litter:1,stones:1,wood:1,blades:1,growth:1};
const fine=e=>{if(!e)return false;const[m,id]=e.split('__');return FINE[id]&&/^(floor_|cover_|town_|surf)/.test(m)};
for(const a of maps.length?maps:['Area_road','Area_oak','Area_wood','Area_bridge','Area_church','Area_cliffs','Area_glade','Area_mountain']){
 const j=JSON.parse(fs.readFileSync(`build/maps/${a}.json`)),M=j.markers.map(m=>m.cf);
 const P=j.parts.filter(p=>p.t<1).map(p=>{const g=p.e&&get(p.e);return{e:p.e||p.s,t:g?(Array.isArray(g.tris)?g.tris.length/3:g.tris)||g.p.length/9:PRIM[p.s]||12,c:p.c,r:Math.hypot(...p.z)/2,f:fine(p.e),g:p.m=='Neon'||p.m=='Glass'}}),z0=(j.markers.find(m=>m.name=='Arrive1')||{cf:[0,0,0]}).cf[2];
 const th=Math.tan(35*Math.PI/180),tv=th*16/9,sv=Math.hypot(1,th),sh=Math.hypot(1,tv);
 const out={};
 for(const[dev,reach]of[['tv',58],['phone',26]]){let best=null,sum=0,cnt=0;const seen=[];
  for(const m of M){if(seen.some(q=>Math.hypot(q[0]-m[0],q[2]-m[2])<14))continue;seen.push(m);
   for(let k=0;k<8;k++){const y=k*Math.PI/4,f=[Math.sin(y),0,Math.cos(y)],r=[Math.cos(y),0,-Math.sin(y)];let t=0;const hit=[];
    for(const p of P){const d=[p.c[0]-m[0],p.c[1]-m[1]-5,p.c[2]-m[2]],L=Math.hypot(...d);if(p.f&&L-6>reach)continue;if(!process.env.ALL&&/^Area_/.test(a)&&!/road|hall/.test(a)&&!p.f&&!p.g&&(L>75&&p.r/L<(dev=='tv'?.014:.022)||a=='Area_mountain'&&(m[2]-z0>-95&&p.c[2]-z0<-288||m[2]-z0<-285&&p.c[2]-z0>-70)))continue;const z=d[0]*f[0]+d[2]*f[2],x=Math.abs(d[0]*r[0]+d[2]*r[2]),v=Math.abs(d[1]);if(z<-p.r||x-z*tv>p.r*sh||v-z*th>p.r*sv)continue;t+=p.t;hit.push([p,L])}
    sum+=t;cnt++;if(!best||t>best.t)best={t,hit,m,k}}}
  out[dev]={best,avg:sum/cnt}}
 const b=out.tv.best,far=b.hit.filter(h=>h[1]>90).reduce((s,h)=>s+h[0].t,0),by={};for(const[p,L]of b.hit){const q=by[p.e]||(by[p.e]=[0,0,0]);q[0]+=p.t;q[1]++;if(L>90)q[2]+=p.t}
 console.log(a.padEnd(14),`tv worst ${(b.t/1e6).toFixed(2)}M (far ${(far/1e6).toFixed(2)}M, ${b.hit.length} pieces) mean ${(out.tv.avg/1e6).toFixed(2)}M   phone worst ${(out.phone.best.t/1e6).toFixed(2)}M mean ${(out.phone.avg/1e6).toFixed(2)}M   at ${b.m.slice(0,3).map(Math.round)} turn ${b.k*45}`);
 for(const[k,q]of Object.entries(by).sort((x,y)=>y[1][0]-x[1][0]).slice(0,N))console.log('   ',k.padEnd(34),String(q[1]).padStart(4),(q[0]/1e3).toFixed(0).padStart(5)+'k','far',(q[2]/1e3).toFixed(0)+'k')}
