// LANTERN LANE GETS HEIGHT (Jamie, 28 Dec 15:47: "the street needs layers, textures, height"). Owner: bench. Placed by world/lib/lane_rise.luau. Studs, y = 0 is the ground, fronts look to -Z.
// lane_setts_a/_b (a 12.5 x 5.65 patch of real rounded road stones)   lane_home_a.._d (crooked houses for the hill behind, about 2,000 triangles)   lane_bridge (a row of rooms on beams across the lane, 31 long)
// lane_stacks (a whole small town piled up a rock, 150 high: the thing at the end of the street)   lane_balcony   lane_pipe   lane_ivy
import * as L from './bench_lib.mjs';
const {T,ok,merge,surf,limb,rng,lerp,ss,sin,cos,PI,max,min,abs,hypot,fbm,n2,tone,n3}=L;
const TM={color:'#4b3324',mat:'Wood',shape:'Block',ao:false},ST={mat:'Slate',shape:'Block',ao:false,shadow:false};
const m4=(x,y,z,ry=0,rz=0,rx=0)=>new T.Matrix4().makeRotationFromEuler(new T.Euler(rx,ry,rz,'YXZ')).setPosition(x,y,z);
const mul=(a,b)=>a.clone().multiply(b);
const box=(w,h,d,M,k=1)=>{const g=ok(new T.BoxGeometry(w,h,d).toNonIndexed().applyMatrix4(M));return k==1?g:tone(g,()=>k)};
export default k=>{const out=[];const mk=(n,h)=>k.model(n,{height:h,pack:'lane'}).bone('Root',null,[0,0,0]);
 const bag=()=>({pl:[],tm:[],rf:[],gl:[],lit:[],st:[],br:[]});
 // one timber-framed wall, w wide, h high, standing on M, looking to -Z
 function wall(o,M,w,h,R,{wins=2,plain=false,lit=.4,lite=0}={}){
  o.pl.push(box(w,h,.3,mul(M,m4(0,h/2,0)),lerp(.82,1.05,R())));const t=.42,z=-.28,B=(bw,bh,x,y,rz=0)=>o.tm.push(box(bw,bh,.4,mul(M,m4(x,y,z,0,rz)),lerp(.75,1.15,R())));
  B(w+.3,.55,0,.3);B(w+.3,.5,0,h-.2);for(const s of[-1,1])B(t*1.3,h,s*(w/2-.2),h/2);
  if(lite){if(plain){B(t,h,0,h/2);return}for(let i=0;i<wins;i++){const x=-w/2+w/wins*(i+.5);(R()<lit?o.lit:o.gl).push(box(1.7,h*.42,.2,mul(M,m4(x,h*.55,-.25))));B(2.2,.3,x,h*.3)}return}
  if(plain){B(t,h,0,h/2);B(w,t*.8,0,h*.52);B(t*.8,h*.62,w*.26,h*.28,.9);B(t*.8,h*.62,-w*.26,h*.28,-.9);return}
  const cell=w/wins;for(let i=0;i<wins;i++){const x=-w/2+cell*(i+.5),ww=min(2.7,cell*.55),wh=h*.44,y=h*.56;if(i)B(t,h,x-cell/2,h/2,(R()-.5)*.05);
   (R()<lit?o.lit:o.gl).push(box(ww,wh,.12,mul(M,m4(x,y,-.2))));for(const s of[-1,1]){B(.28,wh+.5,x+s*ww/2,y);B(ww+.7,.3,x,y+s*wh/2)}B(.12,wh,x,y);B(ww,.12,x,y+wh*.12);
   if(R()<.55)for(const s of[-1,1])o.tm.push(box(ww*.5,wh+.2,.14,mul(M,m4(x+s*(ww*.78),y,-.42,s*.25)),1.35)); // shutters
   const q=R();if(q<.4){B(t*.8,h*.36,x-cell*.33,h*.17,.55);B(t*.8,h*.36,x+cell*.33,h*.17,-.55)}else if(q<.7){B(t*.7,h*.36,x-cell*.18,h*.17,.7);B(t*.7,h*.36,x+cell*.18,h*.17,-.7)}}}
 // a gable roof: every course of tiles is its own slab, so the slope has steps and a sag. ridge along X, over a box w x d, height rh
 function roof(o,M,w,d,rh,R,{n=9,over=1.1,lite=0}={}){if(lite)n=4;const sag=.05*w*.12;for(const s of[-1,1]){const hy=hypot(d/2+over,rh),a=Math.atan2(rh,d/2+over);for(let i=0;i<n;i++){const v=(i+.5)/n,segs=lite?1:3;for(let j=0;j<segs;j++){const u=(j+.5)/segs-.5,x=u*(w+over*2),y=rh*v-sag*(1-4*u*u)*(.4+v)+.12,z=s*(d/2+over)*(1-v);
    o.rf.push(box((w+over*2)/segs+.04,.2,hy/n*1.28,mul(M,m4(x+(R()-.5)*.12,y,z,0,(R()-.5)*.03,s*(a-.07))),lerp(.62,1.12,R())))}}
   for(const e of[-1,1]){o.tm.push(box(.3,.6,hy+.3,mul(M,m4(e*(w/2+over*.9),rh/2-.15,s*(d/2+over)/2,0,0,s*a)),.8))}}
  o.rf.push(box(w+over*2,.4,.5,mul(M,m4(0,rh+.15-sag,0)),.7));for(const e of[-1,1]){const g=new T.BufferGeometry(),x=e*(w/2-.05);const P=e>0?[[x,0,-d/2],[x,rh*.96,0],[x,0,d/2]]:[[x,0,d/2],[x,rh*.96,0],[x,0,-d/2]];g.setAttribute('position',new T.Float32BufferAttribute(P.flat(),3));g.computeVertexNormals();o.pl.push(ok(g.applyMatrix4(M)));o.tm.push(box(.3,rh*.8,.4,mul(M,m4(x+e*.12,rh*.4,0)),.9));o.tm.push(box(.3,.4,d*.5,mul(M,m4(x+e*.12,rh*.42,0)),.9))}}
 function chimney(o,M,h,R,lite){if(lite){o.br.push(box(1.5,h,1.4,mul(M,m4(0,h/2,0)),.9));return}const y0=0;for(let i=0;i<6;i++)o.br.push(box(1.9-(i%2)*.06,h/6+.02,1.7-(i%2)*.06,mul(M,m4((R()-.5)*.06,y0+h/6*(i+.5),0,(R()-.5)*.05)),lerp(.7,1.1,R())));o.br.push(box(2.4,.4,2.2,mul(M,m4(0,h,0)),.75));for(const x of[-.5,.5])o.br.push(ok(new T.CylinderGeometry(.24,.32,1.3,7).toNonIndexed().applyMatrix4(mul(M,m4(x,h+.8,0,0,(R()-.5)*.15)))))}
 function home(o,M,w,d,floors,R,{fh=7.4,rh=0,lit=.4,stone=true,turn=0,lite=0}={}){let y=0,W=w,D=d;for(let f=0;f<floors;f++){const F=mul(M,m4((R()-.5)*.3,y,0,0,(R()-.5)*.014));
   if(f==0&&stone){for(let r=0;r<5;r++)for(let i=0;i<6;i++){const l=W/6;o.st.push(box(l-.12,fh/5-.1,.5,mul(F,m4(-W/2+l*(i+.5)+(r%2?.3:-.3)*(i&&i<5?1:0),fh/5*(r+.5),-D/2+(R()-.5)*.1)),lerp(.7,1.12,R())))}o.st.push(box(W-.2,fh,D-.3,mul(F,m4(0,fh/2,.1)),.62));o.gl.push(box(1.9,3,.2,mul(F,m4(W*.22,4,-D/2-.24))));o.tm.push(box(2.6,5.6,.3,mul(F,m4(-W*.2,2.8,-D/2-.25)),.9))}
   else{wall(o,mul(F,m4(0,0,-D/2)),W,fh,R,{wins:max(1,Math.round(W/5)),lit,lite});wall(o,mul(F,m4(W/2,0,0,-PI/2)),D,fh,R,{plain:R()<.5,wins:1,lit,lite});wall(o,mul(F,m4(-W/2,0,0,PI/2)),D,fh,R,{plain:R()<.5,wins:1,lit,lite})}
   y+=fh;if(f<floors-1){W+=.9;D+=.9;if(!lite)for(let i=0;i<4;i++)o.tm.push(box(.4,.5,1.4,mul(M,m4(-W/2+W*(i+.5)/4,y-.2,-D/2+.35)),.7))}}
  const H=rh||D*.95;turn?roof(o,mul(M,m4(0,y,0,PI/2)),D,W,H,R,{lite}):roof(o,mul(M,m4(0,y,0)),W,D,H,R,{lite});chimney(o,mul(M,m4((R()<.5?-1:1)*W*.28,y+H*.3,D*.12)),H*.95,R,lite);return y+H}
 function put(m,o,c={}){const P=(id,l,s)=>{if(!l.length)return;if(c.far)s={...s,shadow:false};let part=[],n=0,i=0;const flush=()=>{if(part.length)m.piece(id+(i++||''),'Root',ok(merge(...part)),s);part=[];n=0};for(const g of l){const t=g.attributes.position.count/3;if(n+t>7600)flush();part.push(g);n+=t}flush()};
  P('plaster',o.pl,{color:c.pl||'#cdb48c',mat:'Plaster',shape:'Block',ao:false});P('timber',o.tm,{...TM,color:c.tm||TM.color});P('roof',o.rf,{color:c.rf||'#6b4438',mat:'RoofShingles',shape:'Block',ao:false});P('stone',o.st,{color:c.st||'#8f8778',mat:'Limestone',shape:'Block',ao:false});P('brick',o.br,{color:'#7a4c3c',mat:'Brick',shape:'Block',ao:false});
  P('glass',o.gl,{color:'#2c3440',mat:'Glass',shape:'Block',ao:false,refl:.25,shadow:false});P('lit',o.lit,{color:'#f0b55e',mat:'Neon',shape:'Block',ao:false,shadow:false});return m}
 // ---- houses of the hill
 [['a',11,10,2,'#cdb48c','#6b4438',0],['b',9,11,3,'#b8a075','#4a4e57',1],['c',14,10,2,'#d8c6a0','#5a4038',0],['d',8,9,3,'#c2a27c','#6f4a36',1]].forEach(([n,w,d,f,pl,rf,turn],i)=>{const o=bag();home(o,m4(0,0,0),w,d,f,rng(31+i*7),{turn,rh:i==1?13:0});out.push(put(mk('lane_home_'+n,34),o,{pl,rf,far:1}))});
 // ---- rooms across the lane. origin = middle of the underside; length along X
 {const R=rng(77),o=bag(),Ln=31,D=9;for(const z of[-3.6,0,3.6])o.tm.push(box(Ln+1.4,.95,.8,m4(0,.45,z),.85));for(let i=0;i<16;i++)o.tm.push(box(1.7,.25,D+.6,m4(-Ln/2+Ln*(i+.5)/16,1.05,0,0,(R()-.5)*.02),lerp(.7,1.2,R())));
  for(const e of[-1,1])for(const z of[-3.6,3.6]){let q=null;for(let i=0;i<=8;i++){const a=i/8*PI/2,x=e*(Ln/2-sin(a)*8.2),y=-7.6+(1-cos(a))*7.8;if(q){const l=hypot(x-q[0],y-q[1]);o.tm.push(box(l+.2,.75,.7,m4((x+q[0])/2,(y+q[1])/2,z,0,Math.atan2(y-q[1],x-q[0])),.95))}q=[x,y]}o.tm.push(box(.8,8,.8,m4(e*(Ln/2-.1),-3.6,z),.8))}
  for(const s of[1,-1])wall(o,m4(0,1.2,s*-D/2,s>0?0:PI),Ln,7.4,R,{wins:7,lit:.75});o.pl.push(box(Ln,.3,D,m4(0,8.5,0),.5));roof(o,m4(0,8.6,0),Ln,D,8.6,R,{n:9});chimney(o,m4(8.5,11.5,1.6),8,R);
  for(const x of[-6,7])for(const s of[-1,1]){const M=m4(x,10.2,s*(D/2+.4),s>0?PI:0);o.pl.push(box(3.4,4.4,3,mul(M,m4(0,1.4,1.2))));o.lit.push(box(1.7,2.2,.2,mul(M,m4(0,1.6,-.35))));for(const t of[-1,1])o.tm.push(box(.35,4.2,.4,mul(M,m4(t*1.5,1.4,-.4)),.9));for(const t of[-1,1])o.rf.push(box(2.8,.25,5,mul(M,m4(t*1.05,4.2,1,0,-t*.85)),lerp(.7,1,R())))}
  for(const x of[-9,-1,9]){o.tm.push(box(.08,2.2,.08,m4(x,-1,0)));o.lit.push(box(.75,1,.75,m4(x,-2.5,0)));o.tm.push(box(1.05,.2,1.05,m4(x,-1.9,0),.5));o.tm.push(box(.95,.18,.95,m4(x,-3.05,0),.5))}
  out.push(put(mk('lane_bridge',26),o,{pl:'#c9a878',rf:'#5d3f35'}))}
 // ---- the Stacks: a town that ran out of ground and went up
 {const R=rng(5),o=bag(),H=104,rad=(y,q)=>lerp(44,17,ss(0,1,y/H))*(1+.16*(n2(q*1.6+3,y*.05)-.5)+.1*sin(q*3+y*.07))-3.2*((y/13)%1);
  const rock=ok(surf((u,v)=>{const q=u*PI*2,y=v*H,r=rad(y,q)+2.4*(fbm(cos(q)*3+5,sin(q)*3+y*.12,3)-.5);return[cos(q)*r,y,sin(q)*r]},44,34).toNonIndexed());
  let nn=0;const N=rock.attributes.normal,P=rock.attributes.position;for(let i=0;i<P.count;i++)nn+=N.getX(i)*P.getX(i)+N.getZ(i)*P.getZ(i);const rk=nn<0?L.flip(rock):rock;
  const m=mk('lane_stacks',150);m.piece('rock','Root',tone(rk,(x,y,z)=>lerp(.55,1.15,fbm(x*.09+z*.07,y*.16,4))*lerp(1,.8,(y/13)%1)),{color:'#5c5a58',mat:'Rock',shape:'Block',ao:false});
  o.st.push(ok(new T.CylinderGeometry(17,18,2,18).toNonIndexed().applyMatrix4(m4(0,H,0))));
  for(let i=0;i<26;i++){const t=i/26,y=8+t*(H-16),q=t*PI*2*3.35+.4,r=rad(y,q)-1.5,w=7+R()*3;home(o,mul(m4(cos(q)*r,y-1.5,sin(q)*r,-q-PI/2),m4(0,0,0)),w,7.5,1+(R()<.5?1:0)+(R()<.25?1:0),R,{fh:5.4,lite:1,lit:.6,stone:false,turn:R()<.5?1:0})}
  for(let i=0;i<9;i++){const q=i/9*PI*2,r=i%3?10.5:4;home(o,m4(cos(q)*r,H+.6,sin(q)*r,-q-PI/2),7,7,i%3?2:4,R,{fh:6,lite:1,lit:.6,stone:false,turn:i%2,rh:i%3?0:13})}
  for(let i=0;i<70;i++){const t=i/70,y=3+t*(H-12),q=t*PI*2*3.35,r=rad(y,q)+1.6;o.tm.push(box(3.6,.5,7.2,m4(cos(q)*r,y,sin(q)*r,-q-PI/2+PI/2,0,.07),lerp(.7,1.1,R())))}
  // the mill on top: four sails nobody has ever seen stop
  {const M=m4(0,H+34,-9);o.tm.push(box(2.4,2.4,5,M));for(let i=0;i<4;i++){const S=mul(M,m4(0,0,-2.6,0,.35+i*PI/2));o.tm.push(box(.7,20,.5,mul(S,m4(0,10,0))));for(let j=0;j<7;j++)o.tm.push(box(4.2,.3,.3,mul(S,m4(1.7,5+j*2.2,0))));o.pl.push(box(3.4,14,.12,mul(S,m4(2.1,11.6,-.1)),1.1))}}
  out.push(put(m,o,{pl:'#c4ad86',rf:'#5b4540',far:1}))}
 // ---- road stones
 for(const n of['a','b']){const R=rng(n=='a'?11:23),l=[],W=12.5,D=5.65,rows=7;for(let j=0;j<rows;j++){let x=-W/2;const z=-D/2+D*(j+.5)/rows;while(x<W/2-.25){const w=min(W/2-x,.82+R()*.55),d=D/rows,cx=x+w/2,h=.055+.05*R()-(R()<.05?.07:0),tx=(R()-.5)*.05,tz=(R()-.5)*.05,c=lerp(.62,1.18,R()),g=.05,P=[],a=w/2-g,b=d/2-g,ia=a*.68,ib=b*.66,Y=(px,pz,y)=>[cx+px,y+px*tx+pz*tz,z+pz];
    const o1=[[-a,-b],[a,-b],[a,b],[-a,b]].map(q=>Y(...q,-.03)),i1=[[-ia,-ib],[ia,-ib],[ia,ib],[-ia,ib]].map(q=>Y(...q,h)),t=Y(0,0,h+.028);for(let i=0;i<4;i++){const q=(i+1)%4;P.push(o1[i],i1[i],i1[q],o1[i],i1[q],o1[q],i1[i],t,i1[q])}
    const e=new T.BufferGeometry();e.setAttribute('position',new T.Float32BufferAttribute(P.flat(),3));const No=P.map(p=>{const v=[(p[0]-cx)/w*1.5,.8,(p[2]-z)/d*1.5],q=hypot(...v);return v.map(s=>s/q)}).flat();const f=ok(e);f.setAttribute('normal',new T.Float32BufferAttribute(No,3));l.push(tone(f,(px,py)=>c*lerp(.5,1,ss(-.03,.06,py))));x+=w}}
  mk1('lane_setts_'+n,l)}
 function mk1(n,l){const m=mk(n,.3);m.piece('stones','Root',merge(...l),{color:'#756c63',refl:.07,...ST});out.push(m)}
 // ---- balcony: origin at the wall, floor level, looks to -Z
 {const R=rng(9),o=bag(),lf=[],pots=[];for(let i=0;i<9;i++)o.tm.push(box(.82,.18,2.5,m4(-3.4+i*.85,0,-1.2,0,(R()-.5)*.03),lerp(.75,1.25,R())));for(const x of[-3.3,3.3]){o.tm.push(box(.4,.45,2.7,m4(x,-.3,-1.25)));o.tm.push(box(.34,3,.34,m4(x,-1.4,-1.1,0,0,.75),.9))}
  for(const x of[-3.6,0,3.6])o.tm.push(box(.36,3.3,.36,m4(x,1.6,-2.35),1.05));o.tm.push(box(7.7,.3,.45,m4(0,3.05,-2.35,0,.006),1.2));o.tm.push(box(7.4,.22,.28,m4(0,.5,-2.35)));for(let i=0;i<14;i++){if(abs(-3.25+i*.5)<.2)continue;o.tm.push(box(.13,2.5,.13,m4(-3.25+i*.5,1.75,-2.35,0,(R()-.5)*(R()<.2?.35:.04)),lerp(.8,1.2,R())))}for(const s of[-1,1]){o.tm.push(box(.24,.26,2.3,m4(s*3.6,3.05,-1.2)));for(let i=0;i<4;i++)o.tm.push(box(.13,2.5,.13,m4(s*3.6,1.75,-.4-i*.5)))}
  for(let i=0;i<4;i++){const x=-2.7+i*1.75;pots.push(ok(new T.CylinderGeometry(.42,.3,.7,8).toNonIndexed().applyMatrix4(m4(x,3.55,-2.35))));for(let j=0;j<26;j++){const a=R()*PI*2,r=.75*Math.sqrt(R()),y=3.95+R()*.8-(r>.5?R()*1.5:0);lf.push(leaf(x+cos(a)*r,y,-2.35+sin(a)*r*.8,.2+R()*.14,a,R))}}
  const m=mk('lane_balcony',5);put(m,o);m.piece('pots','Root',merge(...pots),{color:'#a05f42',mat:'Brick',shape:'Cylinder',ao:false});m.piece('leaves','Root',merge(...lf),{color:'#5f8a4a',mat:'LeafyGrass',shape:'Block',ao:false});
  m.piece('cloth','Root',L.twoSided(surf((u,v)=>[-1+u*2.2,3.24-v*2.5,-2.62-.14*sin(u*7)*v-.05*sin(v*5)],10,6)),{color:'#8a3f3a',mat:'Fabric',shape:'Block',ao:false});out.push(m)}
 function leaf(x,y,z,s,a,R){const e=new T.BufferGeometry(),t=.5+R()*.7;e.setAttribute('position',new T.Float32BufferAttribute([0,0,0,s*.6,s*.25,s*.7,0,-.08*s,s*1.6, 0,0,0,0,-.08*s,s*1.6,-s*.6,s*.25,s*.7, 0,0,0,0,-.08*s,s*1.6,s*.6,s*.25,s*.7, 0,0,0,-s*.6,s*.25,s*.7,0,-.08*s,s*1.6],3));e.applyMatrix4(new T.Matrix4().makeRotationFromEuler(new T.Euler(t,a,0,'YXZ')).setPosition(x,y,z));e.computeVertexNormals();return tone(ok(e),(()=>{const c=.6+R()*.65;return()=>c})())}
 // ---- rain pipe, 24 high, and ivy that climbs 11
 {const R=rng(3),m=mk('lane_pipe',24);const g=[ok(limb([[0,0,-.5],[0,.7,-.22],[.05,8,-.2],[-.03,16,-.2],[0,22.4,-.2]],()=>.24,24,8))];for(const y of[3,9,15,21])g.push(box(.8,.3,.5,m4(0,y,-.15)));g.push(box(1.3,1,.9,m4(0,23,-.3),.8));m.piece('pipe','Root',tone(merge(...g),(x,y,z)=>lerp(.5,1.2,n3(x*3,y*.7,z*3))),{color:'#4f5452',mat:'CorrodedMetal',shape:'Cylinder',ao:false});out.push(m)}
 {const R=rng(41),m=mk('lane_ivy',11),lf=[],st=[];for(let s=0;s<6;s++){let x=(R()-.5)*1.2,pts=[[x,0,-.1]];for(let y=1.1;y<11*(.55+R()*.45);y+=1.1){x+=(R()-.5)*1.1;pts.push([x,y,-.12])}st.push(ok(limb(pts,t=>.09*(1-t*.6),pts.length*2,5)));for(const[a,b]of pts)for(let j=0;j<9;j++)lf.push(leaf(a+(R()-.5)*1.5,b+(R()-.5)*1.3,-.18-R()*.25,.26+R()*.2,PI+(R()-.5)*2.4,R))}m.piece('stems','Root',merge(...st),{...TM,color:'#5a4632'});m.piece('leaves','Root',merge(...lf),{color:'#4f7a3e',mat:'LeafyGrass',shape:'Block',ao:false});out.push(m)}
 return out};
