// The smith's shelf, on the wall over the bellows: brass bars, two spare crucibles, a coil of wire, a jar of flux, singed gloves over the edge and a leather apron on a peg. Owner: forge.
// And high on the stones, higher than anyone could reach, a soot print of a hand with one finger too many. Nobody mentions it.
// Origin: the middle of the plank's back edge, on the wall. Front is -Z.
import * as L from './forge_lib.mjs';
const {C,T,V,J,ok,lat,limb,surf,rod,ball,put,twoSided,bake,diet,rng,lerp,ss,sin,cos,PI,max,min,abs,exp,hypot,TAU,n2,fbm,tone,n3,block,rivet,lump,IRON}=L;
export default k=>{const R=rng(77),m=k.model('forge_shelf',{height:3,pack:'forge'}).bone('Root',null,[0,0,0]);
 const wood=(g,f=30)=>tone(g,(x,y,z)=>lerp(.42,1,fbm(x*2.2,y*f+z*f,3))*lerp(.75,1,n3(x*3,y*9,z*9,2))),iron=(x,y,z)=>lerp(.55,1.05,n3(x*9,y*9,z*9,3));
 // a thick plank that has sagged under the brass, one end split, on two forged brackets
 const plank=block(2.3,.085,.46,[14,1,3],.014,{fn:(x,y,z)=>[x,y-.035*cos(x*1.25)+.007*n2(x*9,z*14),z+.012*n2(x*5,3)]});
 const rail=block(2.0,.16,.05,[8,1,1],.012,{fn:(x,y,z)=>[x,y+.006*n2(x*7,1),z]});
 m.piece('plank','Root',J(wood(put(plank,0,0,-.25)),wood(put(rail,0,-.75,-.03))),{color:'#6a4630',mat:'Wood',shape:'Block'});
 const br=[];for(const s of[-.82,.8]){br.push(limb([[s,-.05,-.43],[s,-.06,-.2],[s,-.07,-.03],[s,-.42,-.025]],()=>.02,14,6),limb([[s,-.07,-.4],[s,-.2,-.33],[s,-.33,-.18],[s,-.4,-.03]],t=>.015+.004*sin(t*9),12,6),rivet(s,-.36,-.04,.026,7),put(ball(.028,.028,.028,7,5),s,-.045,-.45))}
 for(const x of[-.5,.1,.62])br.push(limb([[x,-.75,-.05],[x,-.76,-.14],[x,-.72,-.19],[x,-.68,-.2]],t=>lerp(.018,.011,t),8,6));
 m.piece('iron','Root',tone(J(br),iron),{color:IRON,mat:'CorrodedMetal',shape:'Block'});
 // brass bars, stacked by someone tidy and then helped by someone who is not
 const bar=(x,y,z,r,s)=>put(block(.36,.075,.12,[2,1,1],.016,{fn:(a,b,c)=>[a*(1-.12*(b+.0375)/.075),b,c*(1-.22*(b+.0375)/.075)+.004*n2(a*20+s,b*30)]}),x,y,z,0,r,0);
 m.piece('bars','Root',tone(J(bar(-.72,.055,-.3,.06,1),bar(-.72,.055,-.15,-.04,2),bar(-.7,.13,-.23,.2,3),bar(-.33,.05,-.27,.7,4)),(x,y,z)=>lerp(.5,1.05,n3(x*14,y*20,z*14,3))),{color:C.old,mat:'Metal',shape:'Block',refl:.12});
 // two crucibles, one inside the other, glazed where the metal ran
 const pot=(r,h)=>lat([[.02,.0],[r*.72,.0],[r*.86,h*.3],[r,h*.85],[r*1.04,h],[r*.93,h],[r*.86,h*.8],[r*.6,h*.2],[0,h*.16]],18,.005);
 m.piece('pots','Root',tone(J(put(pot(.13,.24),.12,.012,-.25),put(pot(.115,.2),.125,.14,-.25,.1,1,.09)),(x,y,z)=>lerp(.35,1,n3(x*11,y*11,z*11,3))*lerp(.6,1,ss(.3,.12,y))),{color:'#a8795a',mat:'Concrete',shape:'Cylinder'});
 // copper wire, and a jar of flux with a rag tied over it
 const wire=[];for(let i=0;i<5;i++)wire.push(put(L.coil?limb(Array.from({length:17},(_,j)=>{const a=j/16*TAU,r=.12+.007*sin(i*2.1+a);return[cos(a)*r,.02+i*.02+.006*sin(a*2+i),sin(a)*r]}),()=>.0095,32,5):ball(.1,.1,.1),.5,-.005,-.24));
 m.piece('wire','Root',tone(J(wire),(x,y,z)=>lerp(.55,1.05,n3(x*20,y*30,z*20))),{color:'#b0673c',mat:'Metal',shape:'Cylinder',shadow:false});
 m.piece('jar','Root',tone(put(lat([[0,0],[.075,0],[.088,.03],[.09,.15],[.07,.185],[.066,.2],[0,.2]],16,.004),.86,.02,-.24),(x,y,z)=>lerp(.4,1,ss(.02,.19,y))*lerp(.8,1,n2(x*40,y*30))),{color:'#5d6f63',mat:'Slate',shape:'Cylinder',refl:.12});
 const rag=surf((u,v)=>{const a=u*TAU,r=v<.45?v/.45*.075:.075+.045*(v-.45)/.55*(1+.35*sin(a*5+1)),y=v<.45?.226-.012*(v/.45)**2:.214-.075*(v-.45)/.55-.012*sin(a*4);return[.86+cos(a)*r,y+.004*n2(cos(a)*9,v*9),-.24+sin(a)*r]},26,7,true);
 m.piece('rag','Root',twoSided(tone(ok(rag.toNonIndexed()),(x,y,z)=>lerp(.55,1,n3(x*24,y*24,z*24,2)))),{color:'#a99878',mat:'Fabric',shape:'Ball',shadow:false});
 // the apron: heavy hide on the middle peg, folds falling from one point, hem curled and burnt through in three places
 const holes=[[-.12,-1.62,.035],[.09,-1.5,.024],[.16,-1.78,.045]];
 const ap=surf((u,v)=>{const w=lerp(.05,.36,ss(0,.24,v))*lerp(1,1.16,v),s=u*2-1,f=ss(0,.35,v);const x=.1+s*w+.03*sin(v*5)*f,y=-.77-v*1.2-.05*s*s*f+.02*sin(s*7)*v;return[x,y,-.17+.02*v-.05*f*cos(s*8.2+v*1.4)*lerp(1,.7,v)-.03*(1-s*s)+.03*ss(.93,1,v)]},22,24).toNonIndexed();
 {const p=ap.attributes.position,keep=[];for(let i=0;i<p.count;i+=3){const x=(p.getX(i)+p.getX(i+1)+p.getX(i+2))/3,y=(p.getY(i)+p.getY(i+1)+p.getY(i+2))/3;if(!holes.some(([a,b,r])=>hypot(x-a,y-b)<r*(1+.3*n2(x*60,y*60))))for(let j=0;j<3;j++)keep.push(p.getX(i+j),p.getY(i+j),p.getZ(i+j))}
  const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(keep,3));g.deleteAttribute('normal');const w=ok(L.fix?L.fix(g):g);
  m.piece('apron','Root',twoSided(tone(w,(x,y,z)=>{const char=min(...holes.map(([a,b,r])=>ss(r*.9,r*2.6,hypot(x-a,y-b))));return char*lerp(.45,1.05,fbm(x*6,y*5,3))*lerp(1,.62,ss(-1.5,-1.95,y))*lerp(.7,1,ss(-.12,-.23,z))})),{color:'#7b4c2f',mat:'Leather',shape:'Block'})}
 // gloves, thrown down: cuffs on the plank, fingers hanging over the edge
 const glove=(x,sd,s)=>{const q=[limb([[x,.075,-.28],[x+.01*s,.08,-.4],[x+.02*s,.05,-.49],[x+.02*s,-.05,-.52]],t=>[.075,.066,.062,.058][min(3,Math.round(t*3))],10,9)];for(let i=0;i<4;i++){const o=(i-1.5)*.034;q.push(limb([[x+.02*s+o,-.04,-.52],[x+.02*s+o*1.15,-.12,-.525+.01*n2(i,sd)],[x+.02*s+o*1.3,-.2-.02*n2(i*3,sd),-.505]],t=>lerp(.021,.016,t),6,6))}q.push(limb([[x+.06*s,.05,-.44],[x+.12*s,.0,-.5],[x+.125*s,-.07,-.51]],t=>lerp(.024,.018,t),6,6));return q};
 m.piece('gloves','Root',tone(J(glove(-.02,1,1),glove(.31,5,-1)),(x,y,z)=>lerp(.5,1.05,n3(x*13,y*13,z*13,3))*lerp(.3,1,ss(-.22,-.08,y))),{color:'#94683f',mat:'Leather',shape:'Block'});
 // the print. Palm and six long fingers, laid on the stone in soot, dragged a little downward
 const px=-.42,py=1.0,blob=(cx,cy,rx,ry,a,s)=>{const N=16,P=[],pt=i=>{const t=i/N*TAU,r=1+.16*(n2(cos(t)*3+s,sin(t)*3)-.5),x=cos(t)*rx*r,y=sin(t)*ry*r;return[cx+x*cos(a)-y*sin(a),cy+x*sin(a)+y*cos(a),-.15]};for(let i=0;i<N;i++)P.push(cx,cy,-.15,...pt(i+1),...pt(i));const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.computeVertexNormals();return ok(g)};
 const hand=[blob(px,py,.12,.14,0,1),blob(px-.02,py-.19,.075,.13,.05,2)];[-.62,-.34,-.1,.13,.36].forEach((a,i)=>{const len=[.17,.25,.29,.27,.2][i],bx=px-sin(a)*.13,by=py+cos(a)*.13;hand.push(blob(bx-sin(a)*len*.42,by+cos(a)*len*.42,.026,len*.36,a,i+4),blob(bx-sin(a)*len*1.02,by+cos(a)*len*1.02,.024,len*.2,a,i+9))});hand.push(blob(px+.2,py-.02,.03,.1,-.95,20));
 m.piece('print','Root',L.merge(hand),{color:'#b7aa9a',mat:'Slate',shape:'Block',trans:.5,shadow:false,ao:false});
 // a candle stub in its own spill of wax
 m.piece('wax','Root',tone(J(put(lat([[.0,0],[.1,.004],[.085,.016],[.055,.022],[.05,.05],[.046,.12],[.043,.145],[.03,.139],[0,.136]],18,.006),-1.0,.015,-.27),limb([[-1.0-.047,.14,-.29],[-1.0-.056,.1,-.3],[-1.0-.055,.05,-.3]],t=>lerp(.006,.013,t),6,6)),(x,y,z)=>lerp(.7,1.1,ss(.02,.15,y))),{color:'#d9c49a',mat:'SmoothPlastic',shape:'Cylinder',shadow:false,ao:false});
 m.piece('flame','Root',put(lat([[0,0],[.011,.008],[.016,.024],[.011,.05],[.004,.074],[0,.085]],10,.001),-1.0,.166,-.27),{color:'#ffc56a',mat:'Neon',shape:'Ball',shadow:false,ao:false});
 return[L.facing(diet(bake(m,{floor:false,res:90,k:.5,reach:5}),{e:.011,cw:.09},{print:false,flame:false,apron:{e:.012,cw:.12}}),[-3.05,3.15,1.83,0],['print'])]};
