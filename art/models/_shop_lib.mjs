// helpers for the shop_*.mjs models
import * as k from '../lib/kit.mjs';
const {T,put,merge,shade,V,PI,sin,cos,lerp}=k;
export const PAL={walnut:'#80583a',dark:'#5e3c25',oak:'#ab8054',honey:'#dcb884',plaster:'#c9b183',velvet:'#7c1526',green:'#3d6f5a',blue:'#27395c',brass:'#d9a648',oldbrass:'#a27a3a',wax:'#f3e1b8',iron:'#37312e',bone:'#d8c8a2',carve:'#b98a55'};
export const bx=(w,h,d,x=0,y=0,z=0,a=0,b=0,c=0)=>put(new T.BoxGeometry(w,h,d),x,y,z,a,b,c);
export const rb=(w,h,d,x=0,y=0,z=0,a=0,b=0,c=0,r=.04)=>put(k.rbox(w,h,d,r),x,y,z,a,b,c);
export const L=(pts,s=16,x=0,y=0,z=0,a=0,b=0,c=0,sc=1)=>put(k.lathe(pts,s),x,y,z,a,b,c,sc);
export const cy=(r1,r2,h,s=14,x=0,y=0,z=0,a=0,b=0,c=0)=>put(k.cyl(r1,r2,h,s),x,y,z,a,b,c);
export const dim=(g,v)=>shade(g,()=>v);
export const spiral=(cx,cy0,z,r,turns,sx,sy,w=.03)=>{const p=[];for(let t=0;t<=16;t++){const a=t/16*PI*2*turns,q=r*(1-t/16*.85);p.push([cx+sx*cos(a)*q,cy0+sy*sin(a)*q,z])}return k.tube(p,w,18,4)};
// turned leg / baluster profile scaled to height h, thickness r
export const turned=(h,r,s=12)=>k.lathe([[r*.9,0],[r*.9,h*.06],[r*.55,h*.1],[r*.75,h*.14],[r*.6,h*.2],[r,h*.42],[r*.8,h*.6],[r*.5,h*.72],[r*.8,h*.76],[r*.55,h*.81],[r*.85,h*.87],[r*.85,h]],s);
export const flower=(x,y,z,s,petals=8)=>{const l=[];for(let i=0;i<petals;i++)l.push(put(put(k.ball(.055,.17,.05,6,5),0,.21,0),x,y,z,0,0,i*PI*2/petals,s));return merge(l)};
// carved panel motif: flower + four scrolls (faces -Z)
export const motif=(x,y,z,w,h)=>merge(flower(x,y,z,Math.min(w,h)*.8),[-1,1].flatMap(sx=>[-1,1].map(sy=>spiral(x+sx*w*.33,y+sy*h*.34,z,Math.min(w,h)*.13,1.35,sx,sy,.03))));
// beam between two points with a w*d section
export const beam=(a,b,w,d)=>{const A=V(...a),B=V(...b),o=new T.Object3D(),m=A.clone().add(B).multiplyScalar(.5);o.position.copy(m);o.quaternion.setFromUnitVectors(V(0,1,0),B.clone().sub(A).normalize());o.updateMatrix();return new T.BoxGeometry(w,A.distanceTo(B),d).applyMatrix4(o.matrix)};
export const rod=(a,b,r,s=6)=>{const A=V(...a),B=V(...b),o=new T.Object3D(),m=A.clone().add(B).multiplyScalar(.5);o.position.copy(m);o.quaternion.setFromUnitVectors(V(0,1,0),B.clone().sub(A).normalize());o.updateMatrix();return new T.CylinderGeometry(r,r,A.distanceTo(B),s,1,true).applyMatrix4(o.matrix)};
export const one=(kk,name,h,pieces)=>{const m=kk.model(name,{height:h,pack:'shop'}).bone('Root',null,[0,0,0]);for(const[id,g,o]of pieces)m.piece(id,'Root',Array.isArray(g)?merge(g):g,o);return m};
export const wood=(c=PAL.walnut,o={})=>({color:c,mat:'Wood',shape:'Block',...o});
export const metal=(c=PAL.brass,o={})=>({color:c,mat:'Metal',shape:'Block',...o});
