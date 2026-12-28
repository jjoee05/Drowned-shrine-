// Art kit for mesh models. Studs, feet y=0, facing -Z, +X = the character's right.
// A model file:  export default function(k){ const m=k.model('customer',{height:5.6});
//   m.bone('Root',null,[0,0,0]); m.bone('Hips','Root',[0,2.8,0]); ...
//   m.piece('robe','Hips',geometry,{color:'#8a6c4e',slot:'robe',mat:'Fabric',shape:'Ball',group:'outfit:robe',refl,trans,shadow,tint,ao});
//   return m }
// a geometry with userData.skin='leaves' (art/models/_wild.mjs) wears the photo sheet assets/textures/wild_leaves_* in its own colours, by its own uv, and is left as it is.
// geometry is in MODEL space at the rest pose (not relative to the bone). slot = recolourable. group 'slot:option' = only shown when look.groups[slot]==option.
// mirror(geo) flips X. Vertex colours carry baked soft AO only (white..grey), never hue: hue comes from color.
import * as T from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {mergeGeometries,mergeVertices} from 'three/addons/utils/BufferGeometryUtils.js';
export {T,mergeGeometries};
export const {sin,cos,PI,abs,min,max,exp,floor,hypot,sqrt}=Math;
export const lerp=(a,b,t)=>a+(b-a)*t,cl=(x,a=0,b=1)=>min(b,max(a,x)),ss=(a,b,x)=>{x=cl((x-a)/(b-a));return x*x*(3-2*x)};
export const V=(x,y,z)=>new T.Vector3(x,y,z);
export function rng(seed=7){let s=seed>>>0;const R=()=>{s=(s*1664525+1013904223)>>>0;return s/4294967296};R.r=(a,b)=>a+(b-a)*R();R.pick=a=>a[floor(R()*a.length)];return R}
// piecewise smooth curve [[t,v],...]
export const curve=pts=>t=>{let i=0;while(i<pts.length-2&&t>pts[i+1][0])i++;const a=pts[i],b=pts[i+1];return lerp(a[1],b[1],ss(a[0],b[0],t))};
// parametric surface fn(u,v)->[x,y,z]; closed joins u=0 and u=1
export function surf(fn,nu,nv,closed){const p=[],u=[],ix=[];for(let j=0;j<=nv;j++)for(let i=0;i<=nu;i++){p.push(...fn(i/nu,j/nv));u.push(i/nu,j/nv)}
 for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=j*(nu+1)+i,b=a+1,c=a+nu+1,d=c+1;ix.push(a,b,c,b,d,c)}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setAttribute('uv',new T.Float32BufferAttribute(u,2));g.setIndex(ix);g.computeVertexNormals();
 if(closed){const n=g.attributes.normal;for(let j=0;j<=nv;j++){const a=j*(nu+1),b=a+nu,v=V(n.getX(a)+n.getX(b),n.getY(a)+n.getY(b),n.getZ(a)+n.getZ(b)).normalize();n.setXYZ(a,v.x,v.y,v.z);n.setXYZ(b,v.x,v.y,v.z)}}return g}
export const lathe=(pts,s=24)=>new T.LatheGeometry(pts.map(p=>new T.Vector2(p[0],p[1])),s);
export const rbox=(w,h,d,r=.05,seg=1)=>new RoundedBoxGeometry(w,h,d,seg,min(r,w*.45,h*.45,d*.45));
export const ball=(rx,ry,rz,ws=20,hs=14)=>{const g=new T.SphereGeometry(1,ws,hs);g.scale(rx,ry??rx,rz??rx);return g};
export const cyl=(r1,r2,h,s=16)=>new T.CylinderGeometry(r1,r2,h,s);
export const tube=(pts,r,seg=20,rs=8)=>new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(p=>p.isVector3?p:V(...p))),seg,r,rs);
// tube with varying radius rad(t), optional wobble(t,angle)->multiplier, closed ends by radius->0
export function limb(pts,rad,seg=24,rs=14,wob){const c=new T.CatmullRomCurve3(pts.map(p=>p.isVector3?p:V(...p))),fr=c.computeFrenetFrames(seg,false);return surf((a,t)=>{const k=Math.round(t*seg),p=c.getPointAt(k/seg),q=a*2*PI,r=max(1e-4,rad(t)*(wob?wob(t,q):1)),A=fr.normals[k],B=fr.binormals[k];return[p.x+(A.x*cos(q)+B.x*sin(q))*r,p.y+(A.y*cos(q)+B.y*sin(q))*r,p.z+(A.z*cos(q)+B.z*sin(q))*r]},rs,seg,true)}
export const put=(g,x=0,y=0,z=0,a=0,b=0,c=0,s=1)=>{const o=new T.Object3D();o.position.set(x,y,z);o.rotation.set(a,b,c);Array.isArray(s)?o.scale.set(...s):o.scale.setScalar(s);o.updateMatrix();return g.clone().applyMatrix4(o.matrix)};
const norm=g=>{g=g.index?g.toNonIndexed():g.clone();const keep=g.userData.skin;for(const n of Object.keys(g.attributes))if(!['position','normal','color'].includes(n)&&!(keep&&n=='uv'))g.deleteAttribute(n);if(!g.attributes.normal)g.computeVertexNormals();if(!g.attributes.color)g.setAttribute('color',new T.Float32BufferAttribute(new Float32Array(g.attributes.position.count*3).fill(1),3));return g};
export const merge=(...gs)=>mergeGeometries(gs.flat().map(norm));
export const mirror=g=>{g=norm(g);const p=g.attributes.position,n=g.attributes.normal,c=g.attributes.color;for(let i=0;i<p.count;i++){p.setX(i,-p.getX(i));n.setX(i,-n.getX(i))}for(const at of[p,n,c])for(let i=0;i<p.count;i+=3){const a=[at.getX(i+1),at.getY(i+1),at.getZ(i+1)];at.setXYZ(i+1,at.getX(i+2),at.getY(i+2),at.getZ(i+2));at.setXYZ(i+2,...a)}return g};
// move vertices: fn(x,y,z,i)->[x,y,z]; normals recomputed (smooth)
export const deform=(g,fn)=>{const p=g.attributes.position;for(let i=0;i<p.count;i++)p.setXYZ(i,...fn(p.getX(i),p.getY(i),p.getZ(i),i));let q=g;if(!g.index){q=g.clone();for(const n of Object.keys(q.attributes))if(n!='position')q.deleteAttribute(n);q=mergeVertices(q,1e-4)}q.computeVertexNormals();return q};
export const flat=g=>{g=norm(g);g.computeVertexNormals();return g}; // faceted look
// shade(x,y,z,nx,ny,nz)->0..1 multiplies vertex AO
export const shade=(g,fn)=>{g=norm(g);const p=g.attributes.position,n=g.attributes.normal,c=g.attributes.color;for(let i=0;i<p.count;i++){const s=cl(fn(p.getX(i),p.getY(i),p.getZ(i),n.getX(i),n.getY(i),n.getZ(i)));c.setXYZ(i,c.getX(i)*s,c.getY(i)*s,c.getZ(i)*s)}return g};
export const gauss=(x,y,z,cx,cy,cz,r)=>exp(-((x-cx)**2+(y-cy)**2+(z-cz)**2)/(r*r));
// tapered hair/feather strands. list of {pts:[[x,y,z]..], r, c?:shade 0..1}
export function strands(list,s1=6,s2=4){const P=[],N=[],C=[],I=[];let b=0;for(const{pts,r,c=1}of list){const cv=new T.CatmullRomCurve3(pts.map(p=>p.isVector3?p:V(...p))),f=cv.computeFrenetFrames(s1,false);for(let i=0;i<=s1;i++){const t=i/s1,p=cv.getPoint(t),R1=r*(t<.15?.7+2*t:1)*(1-t**2.2*.96);for(let k=0;k<s2;k++){const q=k/s2*2*PI,n=f.normals[i].clone().multiplyScalar(cos(q)).addScaledVector(f.binormals[i],sin(q));P.push(p.x+n.x*R1,p.y+n.y*R1,p.z+n.z*R1);N.push(n.x,n.y,n.z);const v=lerp(.6,1,t)*c;C.push(v,v,v)}}
 for(let i=0;i<s1;i++)for(let k=0;k<s2;k++){const a=b+i*s2+k,d=b+i*s2+(k+1)%s2;I.push(a,d,a+s2,d,d+s2,a+s2)}b+=(s1+1)*s2}
 const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(P,3));g.setAttribute('normal',new T.Float32BufferAttribute(N,3));g.setAttribute('color',new T.Float32BufferAttribute(C,3));g.setIndex(I);return g}
// extruded 2D shape: pts [[x,y]..] in XY, depth along Z, centred
export const extrude=(pts,d,bevel=.03)=>{const s=new T.Shape(pts.map(p=>new T.Vector2(...p)));const g=new T.ExtrudeGeometry(s,{depth:d,bevelEnabled:bevel>0,bevelSize:bevel,bevelThickness:bevel,bevelSegments:1,curveSegments:8});g.translate(0,0,-d/2);return g};
class Model{constructor(name,o){this.name=name;this.height=o.height||1;this.pack=o.pack||'props';this.bones=[];this.pieces=[]}
 bone(n,p,pos){if(p&&!this.bones.some(b=>b[0]==p))throw Error(this.name+': bone '+n+' parent '+p+' missing');this.bones.push([n,p,...pos]);return this}
 piece(id,bone,geo,o={}){if(!this.bones.some(b=>b[0]==bone))throw Error(this.name+': no bone '+bone);if(this.pieces.some(p=>p.id==id))throw Error(this.name+': duplicate piece '+id);if(/[^\w]/.test(id))throw Error('bad id '+id);
  let g=norm(geo);if(o.ao!==false&&!geo.userData.skin){/* gentle baked occlusion: undersides darker */g=shade(g,(x,y,z,nx,ny)=>lerp(1,.72,ss(.1,-1,ny)))}
  g.computeBoundingBox();const c=g.boundingBox.getCenter(V(0,0,0)),s=g.boundingBox.getSize(V(0,0,0));g.translate(-c.x,-c.y,-c.z);this.pieces.push({id,bone,geo:g,pos:c.toArray(),size:s.toArray().map(v=>max(v,.02)),shape:o.shape||'Ball',color:o.color||'#ffffff',slot:o.slot,mat:o.mat||'SmoothPlastic',group:o.group,refl:o.refl,trans:o.trans,shadow:o.shadow,tint:o.tint,skin:o.skin||geo.userData.skin,tris:g.attributes.position.count/3});return this}}
export const model=(n,o={})=>new Model(n,o);
