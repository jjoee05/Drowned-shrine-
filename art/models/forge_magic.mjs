// What melts, and what comes out. Owner: forge. Driven by src/shared/ForgeShow.luau through src/shared/ForgeRig.luau.
// Models: forge_dish (a shallow clay melting dish on a twist of iron, origin at its foot), forge_bit_1..4 (the brass odds and ends that go in it: "a handful of ferrules, one is a thimble"),
//   forge_pool (the melt: disc of radius 1, height 1, scaled as it spreads), forge_blob (a ball of liquid brass, radius 1). Authored at wand scale.
import * as L from './forge_lib.mjs';
const {C,T,V,J,ok,sh,lat,lathe,limb,surf,tor,ball,put,bake,diet,rng,lerp,ss,cl,sin,cos,PI,max,min,abs,exp,hypot,floor,TAU,n2,fbm,tone,n3,lump,IRON}=L;
const S={pack:'forge'};
export default k=>{const out=[];const R=rng(55);
 {const m=k.model('forge_dish',{height:.25,...S}).bone('Root',null,[0,0,0]);const lip=(x,y,z)=>{const a=Math.atan2(z,x),s=exp(-(((a+2.2)/.3)**2))*ss(.08,.17,y);return[x*(1+.16*s),y-.012*s,z*(1+.16*s)]};
  m.piece('clay','Root',tone(J(L.move(lat([[0,.035],[.1,.03],[.17,.055],[.215,.115],[.225,.165],[.215,.178],[.2,.17],[.185,.12],[.14,.085],[0,.075]],30,.006),(x,y,z)=>lip(x*(1+.03*n2(x*9,z*9)),y,z*(1+.03*n2(z*9,x*9))))),(x,y,z)=>lerp(.35,1,n3(x*12,y*9,z*12,3))*lerp(1,.45,ss(.12,.178,y)*ss(.4,.6,fbm(x*9,z*9,2)))),{color:'#a8795a',mat:'Concrete',shape:'Cylinder',ao:false});
  m.piece('ring','Root',tone(J(put(tor(.178,.014,26,6),0,.05,0,PI/2,0,0),[0,1,2].map(i=>{const a=i/3*TAU+.4;return limb([[cos(a)*.18,.05,sin(a)*.18],[cos(a)*.215,.03,sin(a)*.215],[cos(a)*.235,.0,sin(a)*.235]],t=>.014,6,6)}),limb([[.18,.05,0],[.3,.06,.01],[.44,.09,.02],[.5,.085,.02]],()=>.013,8,6)),(x,y,z)=>lerp(.6,1,n3(x*20,y*20,z*20))),{color:IRON,mat:'CorrodedMetal',shape:'Cylinder',shadow:false});out.push(diet(m,{e:.004,cw:.09}))}
 // 1 a wide ferrule, 2 a narrow one, dented, 3 the thimble, 4 a button with two holes
 const dent=(g,a,s)=>L.move(g,(x,y,z)=>{const q=exp(-(((Math.atan2(z,x)-a)/.5)**2))*s;return[x*(1-q),y,z*(1-q)]});
 const bits=[J(put(lat([[.05,0],[.066,.004],[.068,.03],[.06,.036],[.06,.075],[.067,.08],[.066,.1],[.05,.104],[.045,.1],[.045,.004]],20,.004),0,-.05,0)),
  J(dent(put(lat([[.034,0],[.046,.004],[.043,.06],[.049,.066],[.049,.082],[.036,.086],[.032,.08],[.032,.004]],18,.004),0,-.043,0),.8,.25)),
  J(put(lat([[.052,0],[.056,.006],[.053,.014],[.047,.06],[.04,.092],[.024,.106],[0,.108]],20,.003),0,-.05,0),[...Array(26)].map((_,i)=>{const a=i*2.4,y=.028+.0024*i,r=lerp(.05,.041,ss(.014,.092,y));return put(ball(.0042,.0042,.0042,4,3),cos(a)*r,y-.05,sin(a)*r)})),
  J(put(lat([[.0,0],[.05,.002],[.056,.01],[.05,.018],[.042,.012],[0,.013]],22,.003),0,-.009,0),[-1,1].map(s=>put(ball(.008,.004,.008,7,3),s*.014,.004,0)))];
 bits.forEach((g,i)=>{const m=k.model('forge_bit_'+(i+1),{height:.12,...S}).bone('Root',null,[0,0,0]);m.piece('brass','Root',tone(g,(x,y,z)=>lerp(.55,1.05,n3(x*30+i,y*30,z*30))),{color:'#c7943f',mat:'Metal',shape:'Cylinder',refl:.12,shadow:false});out.push(diet(m,{e:.0016,cw:.02}))});
 {// pool: skin (what has cooled, floating in islands) and the melt under it
  const m=k.model('forge_pool',{height:1,...S}).bone('Root',null,[0,0,0]);const N=30,edge=q=>.9+.1*sin(q*3+.6)*.6+.05*sin(q*5+2);
  const g=ok(surf((u,v)=>{const q=u*TAU,r=v*edge(q),h=1-ss(.72,1,v)**2;return[cos(q)*r,h*(.86+.14*n2(cos(q)*r*4+3,sin(q)*r*4)),sin(q)*r]},N,7,true).toNonIndexed());const [melt,skin]=L.split(L.fix(g),2,(x,y,z)=>fbm(x*2.6+7,z*2.6+2,3)>.6?1:0);
  m.piece('melt','Root',melt,{color:'#ffb24a',mat:'Neon',shape:'Cylinder',shadow:false,ao:false});m.piece('skin','Root',skin,{color:'#d9681a',mat:'Neon',shape:'Cylinder',shadow:false,ao:false});out.push(m)}
 {// blob: liquid held together by nothing but showing off. A cooling skin torn open over the bright melt: the skin is darkest underneath, drifts in rafts, and lets the light out between them
  const m=k.model('forge_blob',{height:2,...S}).bone('Root',null,[0,0,0]);const g=ball(1,1,1,34,22).toNonIndexed(),pp=g.attributes.position;for(let i=0;i<pp.count;i++){const x=pp.getX(i),y=pp.getY(i),z=pp.getZ(i),q=1+.05*sin(x*3+1)*cos(y*2.6)+.04*sin(z*4+x*2);pp.setXYZ(i,x*q,y*q,z*q)}g.computeVertexNormals();
  const f=(x,y,z)=>{const n=n3(x*1.7+4,y*2.3+1,z*1.7+8),raft=1-ss(.0,.13,abs(n-.5));return .34+.27*(y*.75-z*.3+.2*x)+.34*raft+.13*(n3(x*5,y*5,z*5)-.5)};
  L.bands(ok(g),[.2,.32,.44,.56,.7,.84],f).forEach((q,i)=>q&&m.piece('s'+i,'Root',q,{color:['#7e1f06','#a83208','#cf4b0c','#ea6a14','#fb9128','#ffbb55','#ffe6ae'][i],mat:'Neon',shape:'Ball',shadow:false,ao:false}));m.piece('heart','Root',lump(1,9,3,{flat:1,smooth:true,shape:()=>.93}),{color:'#f58420',mat:'Neon',shape:'Ball',shadow:false,ao:false});out.push(m)}
 return out};
