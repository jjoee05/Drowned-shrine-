// A wave coming down a drowned church. Owner: nights. night_surge_a/b: ten studs of breaking wave along X, running towards -Z: a long back, a hollow face, a lip that is already falling, torn foam on it. Both ends are alike, 12.4 apart: laid side by side they are one wave. Moved by client/Missions/church.
import {noise} from './_nature.mjs';
const max2=(...a)=>Math.max(...a);
export default k=>{const{T,V,rng,merge,shade,lerp,ss,sin,cos,PI,surf}=k,ni=g=>g.index?g.toNonIndexed():g,out=[];
 for(const[n,seed]of[['a',3],['b',9]]){const R=rng(seed),m=k.model('night_surge_'+n,{height:3.6,pack:'night'});m.bone('Root',null,[0,0,0]);
  // the section, from far behind over the top to the foot of the face: [z, y]
  const S=[[6.5,-.6],[4.6,.25],[3,1.15],[1.7,2.2],[.6,3.05],[-.5,3.4],[-1.3,3.2],[-1.7,2.7],[-1.45,2.35],[-.7,2.1],[-.35,1.4],[-.55,.6],[-1.2,-.1],[-2.3,-.6]].map(([z,y])=>V(0,y,z)),C=new T.CatmullRomCurve3(S);
  const at=(u,v)=>{const p=C.getPoint(v),x=(u-.5)*12.4,e=ss(0,.2,u)*ss(1,.8,u) /* both ends are the same section, so that lengths meet */,w=e*noise(x*.35,v*2,seed),h=.9+e*.26*noise(x*.22,seed,3);return[x+.25*e*noise(x*.6,v*5,seed),lerp(-.6,p.y,h)+.14*w*h,p.z*(.8+.2*h)+e*1.1*noise(x*.2,seed,8)+.25*w]};
  const g=surf(at,34,30);const face=(x,y,z)=>lerp(.42,1.15,ss(-.4,3.3,y))*(.85+.25*noise(x*1.1,y*2.2,seed));
  const a=ni(g),b=a.clone(),p=b.attributes.position;for(let j=0;j<p.count;j+=3){const s=[p.getX(j),p.getY(j),p.getZ(j)];p.setXYZ(j,p.getX(j+1),p.getY(j+1),p.getZ(j+1));p.setXYZ(j+1,...s)}b.computeVertexNormals();
  m.piece('water','Root',shade(merge([a,b]),face),{color:'#17464e',slot:'water',mat:'Glass',trans:.12,refl:.12,shadow:false,ao:false,shape:'Block'});
  // foam: torn along the lip, dragged down the face and streaked up the back
  const f=[],up=surf((u,v)=>{const q=at(u,v),t=.05+.05*noise(q[0]*3,q[2]*3,seed);const d=v<.36?[0,1,.2]:v<.5?[0,.6,-.8]:[0,.1,-1];return[q[0]+d[0]*t,q[1]+d[1]*t,q[2]+d[2]*t]},74,54),n0=ni(up),P=n0.attributes.position,keep=[];
  // lace: thick on the lip, in strings down the hollow, thinning up the back
  const dens=c=>{const lip=Math.exp(-(((c.z+.7)/.9)**2))*ss(1.6,2.9,c.y),back=c.z>0?ss(6,.4,c.z)*.42:0,fall=c.z<-.2&&c.y<2.4?.34*ss(-.5,.8,c.y)+.22:0,web=Math.abs(noise(c.x*1.5+seed,c.z*1.1,c.y*.9))*1.6+.55*Math.abs(noise(c.x*4,c.z*3.2,c.y*3));return max2(lip*1.25,back,fall)*.62-web};
  for(let i=0;i<P.count;i+=3){const t=[0,1,2].map(e=>V(P.getX(i+e),P.getY(i+e),P.getZ(i+e))),d=t.map(dens),o=[];for(let e=0;e<3;e++){const g2=(e+1)%3;if(d[e]>=0)o.push(t[e]);if(d[e]*d[g2]<0)o.push(t[e].clone().lerp(t[g2],d[e]/(d[e]-d[g2])))}for(let e=2;e<o.length;e++)for(const q of[o[0],o[e-1],o[e]])keep.push(q.x,q.y,q.z)} // cut where the foam ends, not along the mesh
  const lace=new T.BufferGeometry();lace.setAttribute('position',new T.Float32BufferAttribute(keep,3));lace.setAttribute('uv',new T.Float32BufferAttribute(new Float32Array(keep.length/3*2),2));lace.computeVertexNormals();f.push(lace);
  const back=lace.clone(),bp=back.attributes.position;for(let j2=0;j2<bp.count;j2+=3){const s2=[bp.getX(j2),bp.getY(j2),bp.getZ(j2)];bp.setXYZ(j2,bp.getX(j2+1),bp.getY(j2+1),bp.getZ(j2+1));bp.setXYZ(j2+1,...s2)}back.computeVertexNormals();f.push(back);
  for(let i=0;i<120;i++){const u=R.r(.1,.9),q=at(u,R.r(.38,.5)),s2=R.r(.02,.07);const c=new T.TetrahedronGeometry(s2,0);c.rotateX(R()*6);c.rotateY(R()*6);c.translate(q[0]+R.r(-.2,.2),q[1]+Math.abs(R.r(0,.7))*R(),q[2]-R.r(0,.9));f.push(ni(c))} // what the lip throws off
  m.piece('foam','Root',shade(merge(f),(x,y,z)=>.72+.35*noise(x*4,y*4,z*4)),{color:'#b9cfcb',slot:'foam',mat:'Fabric',shadow:false,ao:false,shape:'Block'});out.push(m)}
 return out}
