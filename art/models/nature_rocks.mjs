// Stone and ice (owner: wilds). slot rock (and moss) recolour per area. Origin on the ground.
import {rock,blob,topOf} from './_nature.mjs';
export default k=>{const{T,V,rng,merge,put,shade,flat,lerp,ss,sin,cos,PI,max,abs,surf,cyl,deform}=k;const out=[];
 const start=(n,h)=>{const m=k.model(n,{height:h,pack:'nature'});m.bone('Root',null,[0,0,0]);out.push(m);return m};
 const P=(n,h,seed,f,o={})=>{const R=rng(seed),m=start(n,h);m.piece('stone','Root',f(R),{color:'#7d8086',slot:'rock',mat:'Slate',shape:'Ball',...o});return[m,R]};
 P('rock_a',1.5,2,R=>rock(R,1.1,.72,.9,{d:1,cuts:7}));P('rock_b',1.2,5,R=>rock(R,1.4,.5,1,{d:1,cuts:8,strata:7}));P('rock_c',1.4,9,R=>merge(rock(R,.8,.6,.7,{d:1}),put(rock(R,.5,.36,.45,{d:1,cuts:6}),1,0,.4),put(rock(R,.34,.26,.3,{d:1,cuts:6}),-.6,0,.75)));
 {let B;const[m,R]=P('boulder',8,14,R=>B=merge(rock(R,4.4,3.9,3.8,{d:3,cuts:12,strata:6,rough:.12}),put(rock(R,2,1.5,1.7,{d:1}),3.6,-.2,1.8)));const g=[];for(const[x,z,a]of[[-.4,.2,1.5],[1.1,-.9,1.1],[-1.8,-.8,1],[3.6,1.8,.9]])g.push(put(blob(R,a,.42,a*.8,1,.35),x,topOf(B,x,z)-.05,z));m.piece('moss','Root',merge(g),{color:'#6f8a5c',slot:'moss',mat:'LeafyGrass',shadow:false})}
 // cliff chunks: tall, stratified, with broken shelves. a = pillar-like 10x16, b = slab-like overhang 16x8
 P('cliff_chunk_a',16,21,R=>merge(rock(R,5,8,4.4,{d:3,cuts:14,strata:9,rough:.16,keep:.55,sink:.12}),put(rock(R,3,4.6,2.8,{d:2,cuts:9,strata:7}),3.8,-.4,1.4),put(rock(R,2.6,3,2.4,{d:2,cuts:8,strata:6}),-3.8,-.3,-1.2)));
 P('cliff_chunk_b',8,26,R=>merge(rock(R,8.4,3.6,6,{d:3,cuts:14,strata:8,rough:.15,keep:.55,sink:.3}),put(rock(R,4,2.4,3.6,{d:2,cuts:9,strata:6}),-5,1.2,2)));
 // standing stone with a worn spiral
 {const[m]=P('standing_stone',11,33,R=>{const g=rock(R,1.9,5.6,1.15,{d:3,cuts:10,strata:0,rough:.12,keep:.7,sink:.1});return g});const sp=[];const pts=[];for(let i=0;i<=26;i++){const a=i*.62,r=.12+i*.034;pts.push([cos(a)*r,6.6+sin(a)*r,-1.12+.02*r])}sp.push(k.tube(pts,.055,44,4));m.piece('mark','Root',merge(sp),{color:'#9fd8e8',slot:'glow',mat:'Neon',shape:'Ball',trans:.25,shadow:false})}
 {const R=rng(41),m=start('crystal',5),a=[],b=[];const pr=(h,r)=>{const g=merge(put(cyl(r,r*.8,h*.72,6),0,h*.36,0),put(new T.ConeGeometry(r,h*.28,6),0,h*.86,0));return shade(flat(g),(x,y)=>lerp(.45,1,ss(0,h,y)))};for(let i=0;i<9;i++){const q=i*2.4,d=.22*i**.8,h=lerp(5,1.5,i/8)*R.r(.85,1.1);(i%3?a:b).push(put(pr(h,h*.13),cos(q)*d,-.3,sin(q)*d,sin(q)*.09*i,R()*3,-cos(q)*.09*i))}m.piece('crystals','Root',merge(a),{color:'#6fb7c9',slot:'glass',mat:'Glass',refl:.15,trans:.15,shape:'Ball'});m.piece('core','Root',merge(b),{color:'#a8ecf2',slot:'glow',mat:'Neon',trans:.35,shape:'Cylinder',shadow:false})}
 // icicles: hang from y=0 downwards along X, 7 wide
 {const R=rng(47),m=start('icicles',4),g=[];for(let i=0;i<11;i++){const l=R.r(1,3.8);g.push(put(new T.ConeGeometry(R.r(.14,.32),l,6),(i-5)*.62+R.r(-.2,.2),-l/2+.1,R.r(-.35,.35),PI))}m.piece('ice','Root',shade(merge(g),(x,y)=>lerp(1,.7,ss(0,-3.5,y))),{color:'#cfe6f5',slot:'ice',mat:'Ice',trans:.2,shape:'Block',shadow:false})}
 return out}
