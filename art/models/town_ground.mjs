// THE TOWN'S GROUND: Lantern Lane underfoot, to THE BAR (talk/07_THE_BAR.md). Jamie, 28 Dec 20:18: "work on the ground of when you move to the town... EVERYTHING needs to be as realistic as this if not more". Owner: old PM chat.
// The road is photographed setts (Poly Haven cobblestone_floor_04, CC0) and every stone stands up in the mesh by the scan's own height map (art/scans/relief_setts.bin). Wet lies in the joints (the roughness sheet).
//   town_setts_0|1|2 (+ _far)    a slab of road 12.5 x 5.65, the same size and place as bench's old slabs (world/lib/lane_road.luau), one model for each of the three rows: the road has a crown and two wheel tracks across its width
//   town_pool_<row>_a|b|c          the same slab sinking into a pool with bench's three outlines; where the stones go under the water (y -0.07) the mesh stops, so client/LaneMirror shows through
//   town_gutter                  12.5 of dished channel       town_kerb_a..d   worn kerb stones 2.8 to 4.4 long (top y 0.115)       town_flag_a..e   flagstones 3.6 to 7.4 long, 3.1 deep (colour slot `stone`)
import fs from 'fs';import path from 'path';
import {T,V,sin,cos,PI,abs,min,max,exp,floor,hypot,sqrt,lerp,cl,ss} from '../lib/kit.mjs';
import * as BL from './bench_lib.mjs';import {Bag as Wild} from './_wild.mjs';
const REL=fs.readFileSync(path.resolve(import.meta.dirname,'../scans/relief_setts.bin')),RW=512;
const H=(u,v)=>{u=(u-floor(u))*RW;v=(v-floor(v))*RW;const i=floor(u),j=floor(v),f=u-i,g=v-j,q=(x,y)=>REL[(y&511)*RW+(x&511)]/255;return lerp(lerp(q(i,j),q(i+1,j),f),lerp(q(i,j+1),q(i+1,j+1),f),g)};
const h3=(x,y,z)=>{const s=sin(x*127.1+y*311.7+z*74.7)*43758.5453;return s-floor(s)};
const vn=(x,y,z)=>{const xi=floor(x),yi=floor(y),zi=floor(z),f=t=>t*t*(3-2*t),u=f(x-xi),v=f(y-yi),w=f(z-zi);let r=0;for(let i=0;i<8;i++){const a=i&1,b=i>>1&1,c=i>>2&1;r+=h3(xi+a,yi+b,zi+c)*(a?u:1-u)*(b?v:1-v)*(c?w:1-w)}return r*2-1};
const fbm=(x,y,z)=>vn(x,y,z)*.6+vn(x*2.1+7,y*2.1,z*2.1)*.28+vn(x*4.3,y*4.3+3,z*4.3)*.12;
class Bag{constructor(skin){this.skin=skin;this.P=[];this.N=[];this.U=[];this.C=[]}
 tri(a,b,c){for(const[p,n,u,w,k]of[a,b,c]){this.P.push(p.x,p.y,p.z);this.N.push(n.x,n.y,n.z);this.U.push(u,w);const g=cl(k,0,1.25);this.C.push(g,g,g)}}
 grid(f,nu,nv,o={}){const e=o.e||1e-3,pt=(u,v)=>V(...f(u,v)),rows=[];let last=V(0,1,0);
  for(let i=0;i<=nu;i++){const row=[];for(let j=0;j<=nv;j++){const u=i/nu,v=j/nv,p=pt(u,v),du=pt(u+e,v).sub(pt(u-e,v)),dv=pt(u,v+e).sub(pt(u,v-e));let n=du.cross(dv);if(n.lengthSq()<1e-18){/* the hub of a round end: every spoke meets there and nothing says which way it looks. Ask a little further out (front, 2 Jan: a black star on every sawn log) */const q=u<.5?min(1,u+.06):u-.06;n=pt(min(1,q+e),v).sub(pt(q-e,v)).cross(pt(q,v+e*5).sub(pt(q,v-e*5)));if(n.lengthSq()<1e-18)n=last.clone();else n.normalize()}else n.normalize();if(o.up&&n.y<0)n.negate();if(o.flip)n.negate();last=n;const[s,t]=o.uv?o.uv(u,v,p):[u,v];row.push([p,n,s,t,typeof o.c=='function'?o.c(u,v,p,n):o.c??1])}rows.push(row)}
  for(let i=0;i<nu;i++)for(let j=0;j<nv;j++){const a=rows[i][j],b=rows[i+1][j],c=rows[i+1][j+1],d=rows[i][j+1];for(const[x,y,z]of[[a,b,c],[a,c,d]]){if(o.keep&&!o.keep(x[0],y[0],z[0]))continue;const fn=y[0].clone().sub(x[0]).cross(z[0].clone().sub(x[0]));if(fn.lengthSq()<1e-16)continue;if(fn.dot(x[1].clone().add(y[1]).add(z[1]))<0)this.tri(x,z,y);else this.tri(x,y,z)}}return this}
 geo(){const g=new T.BufferGeometry();for(const[k,a,n]of[['position',this.P,3],['normal',this.N,3],['color',this.C,3],['uv',this.U,2]])g.setAttribute(k,new T.Float32BufferAttribute(a,n));if(this.skin)g.userData.skin=this.skin;return g}}
export default k=>{const out=[];
 const mk=(name,h,pieces)=>{const m=k.model(name,{height:h,pack:'town'});m.bone('Root',null,[0,0,0]);for(const[id,B,o]of pieces)m.piece(id,'Root',B.geo(),{shape:'Block',mat:'Slate',shadow:false,...o});out.push(m)};
 const W=12.5,D=5.65,TZ=11.3,LEVEL=-.07,LO=-.035,AMP=.1;
 const uvOf=(x,z,half)=>[(x+W/2)/W,(z+D/2)/TZ+half*.5];
 const POOL={a:[3,.74,.7],b:[8,.6,.76],c:[15,.8,.55]}; // bench's three outlines (art/models/lane_rise.mjs)
 const sinkOf=(x,z,shape)=>{if(!shape)return 0;const[sd,sx,sz]=POOL[shape],q=Math.atan2(z/(D/2*sz),x/(W/2*sx)),c=cos(q),s=sin(q),w=1+.34*(BL.fbm(c*1.3+sd,s*1.3+sd*.7,3)-.5)*2+.1*sin(q*3+sd)+.05*sin(q*7+sd*2),d=hypot(x/(W/2*sx*min(1.16,w)),z/(D/2*sz*min(1.2,w)));
  return -.24*ss(1.1,.45,d)*ss(1,.9,max(abs(x)/(W/2),abs(z)/(D/2)))};
 // the lie of the road across its width (zz = studs from the middle of the lane): a crown, falling to the gutters, and two tracks worn by three hundred years of wheels
 const lie=zz=>.045-.06*(zz/8.475)**2-.035*(exp(-((abs(zz)-2.7)**2)/.5)); // never below the pools' water (-0.07), or their glass would show at the road's edge
 const slab=(row,shape,nu,nv)=>{const half=row==1?1:0,zc=(row-1)*D,B=new Bag('setts');B.grid((u,v)=>{const x=(u-.5)*W,z=(v-.5)*D,[a,b]=uvOf(x,z,half);return[x,LO+AMP*H(a,b)+lie(z+zc)+sinkOf(x,z,shape),z]},nu,nv,{e:.004,up:true,uv:(u,v,p)=>uvOf(p.x,p.z,half),
   c:(u,v,p)=>{const[a,b]=uvOf(p.x,p.z,half),h=H(a,b),s=sinkOf(p.x,p.z,shape);return lerp(.5,1.04,ss(.08,.7,h))*lerp(1,.55,ss(0,-.1,s))*(.94+.08*fbm(p.x*.35+half*9,p.z*.35,1))*(1-.16*exp(-((abs(p.z+zc)-2.7)**2)/.5))*lerp(1,.82,ss(6,8.4,abs(p.z+zc)))},keep:shape?(a,b,c)=>max(a.y,b.y,c.y)>LEVEL-.045:null});return B};
 for(const row of[0,1,2]){mk('town_setts_'+row,.2,[['road',slab(row,null,96,44),{}]]);mk('town_setts_'+row+'_far',.2,[['road',slab(row,null,32,15),{}]]);for(const sh of'abc')mk('town_pool_'+row+'_'+sh,.3,[['road',slab(row,sh,96,44),{}]])}
 // the gutter: the same setts laid lengthways in a dish, always wet
 for(const[n,GW]of[['town_gutter',1.16],['town_gutter_wide',1.6]]){const B=new Bag('setts');B.grid((u,v)=>{const x=(u-.5)*W,z=(v-.5)*GW;return[x,-.02-.13*(1-(2*z/GW)**2)+.055*H(u+.31,z/TZ+.37),z]},96,8,{e:.004,up:true,uv:(u,v,p)=>[u+.31,p.z/TZ+.37],c:(u,v,p)=>lerp(.34,.62,H(u+.31,p.z/TZ+.37))*lerp(.8,1,abs(v-.5)*2)});mk(n,.2,[['road',B,{}]])}
 // kerb stones: sawn once, rounded since by three hundred years of cart wheels
 for(const[i,len]of[2.8,3.4,4.0,4.4].entries()){const B=new Bag('lichen'),sd=i*7.3+1,sp=(c,e)=>Math.sign(c)*abs(c)**e;
  const pf=(u,a,k=1)=>{const x=(u-.5)*len,end=ss(0,.05,min(u,1-u)),w=.43*(.9+.1*end)*k,chip=.05*max(0,fbm(x*1.7+sd,a*2,sd)-.35)*sin(a),wear=.022*sin(PI*u)*(.6+.4*vn(x,sd,2));
   return[x,.115-.47*(1-max(0,sin(a))**.3)*k-(1-k)*.25-wear*max(0,sin(a))-chip-.03*(1-end)+.01*fbm(x*4,a*4,sd),-sp(cos(a),.3)*w*(1-.05*chip*20*0)]};
  B.grid((u,v)=>pf(u,v*PI),34,12,{e:.003,uv:(u,v)=>[(u-.5)*len/4+sd*.13,v*1.3/4+sd*.29],c:(u,v,p,n)=>lerp(.5,1,ss(-.32,.05,p.y))*(.88+.14*fbm(p.x*2,v*5,sd))});
  for(const e of[0,1])B.grid((u,v)=>{const p=pf(e,v*PI),q=pf(e,PI/2);return[p[0]+(e?1:-1)*.03*sin(PI*u),lerp(p[1],-.2,1-u),lerp(p[2],0,1-u)]},3,12,{e:.003,uv:(u,v)=>[u*.1+sd,v*.3],c:.6});
  mk('town_kerb_'+'abcd'[i],.6,[['stone',B,{color:'#d8d4ca',slot:'stone'}]])}
 // flagstones: each its own stone, dished where feet fall, arrises gone, lying a little out of true
 for(const[i,len]of[3.6,4.6,5.6,6.6,7.4].entries()){const B=new Bag('flagstone'),sd=i*5.1+2,Dp=3.1,m=.05,tx=(h3(sd,1,2)-.5)*.012,tz=(h3(sd,3,4)-.5)*.02;
  B.grid((u,v)=>{const mu=1/22,mv=1/14,uu=cl((u-mu)/(1-2*mu)),vv=cl((v-mv)/(1-2*mv)),out=(u<mu*.5||u>1-mu*.5||v<mv*.5||v>1-mv*.5)?1:0,rag=.035*fbm(uu*len*1.3+sd,vv*Dp*1.3,sd),x=(uu-.5)*(len-rag*2*abs(uu-.5)*2),z=(vv-.5)*(Dp-rag*2*abs(vv-.5)*2),e=min(uu,1-uu)*len<min(vv,1-vv)*Dp?min(uu,1-uu)*len:min(vv,1-vv)*Dp;
    const crack=i==2?.025*exp(-((z-(x*.35+.3*sin(x*1.7)))**2)/.0012):0;
    return[x,-.05*(1-ss(0,.14,e))**2-.02*(1-(2*x/len)**2)*(1-(2*z/Dp)**2)*(.5+h3(sd,5,6))+x*tx+z*tz+.007*fbm(x*3,z*3,sd)-crack-.3*out,z]},22,14,{e:.004,up:true,uv:(u,v,p)=>[p.x/5+sd*.37,p.z/5+sd*.61],
   c:(u,v,p)=>{const e=min((.5-abs(u-.5))*len,(.5-abs(v-.5))*Dp);return lerp(.55,1,ss(0,.2,e))*(.9+.12*fbm(p.x*.8+sd,p.z*.8,2))*(p.y<-.12?.5:1)}});
  mk('town_flag_'+'abcde'[i],.3,[['stone',B,{color:'#cfc8ba',slot:'stone'}]])}
 // what grows and gathers where nobody treads: moss and grass along a joint, wet leaves blown into the gutter. Strips 6 long along X, to lay against a kerb or a wall foot
 for(const[n,sd,o]of[['town_joint_a',5,{moss:16,tufts:5,leaves:10}],['town_joint_b',11,{moss:9,tufts:9,leaves:22}],['town_drift_a',17,{moss:0,tufts:1,leaves:95}],['town_drift_b',23,{moss:3,tufts:0,leaves:70}]]){let q=sd*7919;const R=()=>{q=(q*16807)%2147483647;return q/2147483647};R.r=(a,b)=>a+(b-a)*R();R.pick=a=>a[floor(R()*a.length)];
  const L=new Wild(R,'leaves'),drift=n.includes('drift'),wide=drift?.5:.16;
  for(let i=0;i<o.moss;i++){const x=R.r(-3,3),z=R.r(-wide,wide)*.6,s=R.r(.1,.24);L.cushion(V(x,-.02,z),s*R.r(1.2,2.6),s*.8,s*.45,{c:R.r(.6,.95),nu:9,nv:3})}
  for(let i=0;i<o.tufts;i++)L.tuft(V(R.r(-3,3),-.02,R.r(-wide,wide)*.5),{n:floor(R.r(5,11)),h:R.r(.25,.6),r:.07,lean:.7,cells:['blade_a','blade_dry','blade_c','blade_dead'],c:R.r(.6,.9),w:.035,seg:2});
  for(let i=0;i<o.leaves;i++){const cl2=sin(R()*PI)**2,x=drift?(R()<.75?R.r(-1,1)*2.2*R()+R.r(-1.2,1.2):R.r(-3,3)):R.r(-3,3),z=R.r(-wide,wide)*(drift?1:1.6);L.leaf(R.pick(['tan','russet','dark','brown','brown','dark','ochre','rust']),V(x,.012+R()*.05*(drift?1.6:1),z),R()*6.28,V(R.r(-.25,.25),1,R.r(-.25,.25)).normalize(),R.r(.1,.2),{curl:R.r(.05,.3),fold:R.r(.1,.4),lobes:R()<.4?(R(),2):0,st:3,c:R.r(.4,.72)})}
  const m=k.model(n,{height:.5,pack:'town'});m.bone('Root',null,[0,0,0]);m.piece('growth','Root',L.geo(),{mat:'LeafyGrass',shape:'Block',shadow:false});out.push(m)}
 // the drain: a cast grate in a stone frame, the bars worn bright along their tops
 { const I=new Bag('iron'),S=new Bag('lichen'),box=(B,x,y,z,w,h,d,c,sd=0)=>{const g=new T.BoxGeometry(w,h,d,2,1,2).toNonIndexed();g.computeVertexNormals();const P=g.attributes.position,N=g.attributes.normal,pt=[];for(let i=0;i<P.count;i++){const p=V(P.getX(i)+x,P.getY(i)+y,P.getZ(i)+z),nn=V(N.getX(i),N.getY(i),N.getZ(i));pt.push([p,nn,(abs(nn.y)>.5?p.x:p.x+p.y)/2+sd,(abs(nn.y)>.5?p.z:p.z+p.y)/2+sd*.7,c*(nn.y>.5?1:.55)])}for(let i=0;i<pt.length;i+=3)B.tri(pt[i],pt[i+1],pt[i+2])};
  for(let i=0;i<8;i++)box(I,-.98+i*.28,-.02,0,.13,.14,.86,.8+.3*h3(i,1,1),i);for(const z of[-.47,.47])box(I,0,-.02,z,2.2,.15,.1,.9,9);for(const x of[-1.1,1.1])box(I,x,-.02,0,.1,.15,1.04,.9,5);
  for(const[x,z,w,d]of[[0,-.68,2.9,.3],[0,.68,2.9,.3],[-1.3,0,.3,1.06],[1.3,0,.3,1.06]])box(S,x,-.03,z,w,.2,d,.95,x+z);
  box(S,0,-.5,0,2.2,.1,.9,.12,3); // the dark below
  mk('town_drain',.3,[['grate',I,{mat:'CorrodedMetal',color:'#b9b4ad'}],['frame',S,{color:'#cfcabd'}]])}
 return out};
