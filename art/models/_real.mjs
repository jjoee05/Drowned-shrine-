// A modelled thing dressed in a photograph (owner: old PM chat; the leading _ keeps it out of the build). THE BAR: talk/07_THE_BAR.md.
//   photo(geo, 'beam', 5)            the geometry comes back wearing the photo sheet (Shared/MaterialSet.skins), 5 studs to one picture, laid on by where each face looks.
//   o.grain = 'x' | 'y' | 'z' | null  the way the wood runs. null (the default) = along x on faces that look up, down, front or back and along z on the ends: boards of a cart, a bench, a sign.
// The piece's own colour still tints the photograph, so make it a pale tint, not the old paint colour. Vertex colour is kept as grey: the dark in corners and under things.
import {T} from '../lib/kit.mjs';
export const photo=(geo,skin,tile=5,o={})=>{const g=geo.index?geo.toNonIndexed():geo.clone(),P=g.attributes.position;if(!g.attributes.normal)g.computeVertexNormals();const C=g.attributes.color,U=new Float32Array(P.count*2),a=new T.Vector3(),b=new T.Vector3(),c=new T.Vector3(),n=new T.Vector3(),sh=o.shift||0;
 let mean=0;if(C){for(let i=0;i<C.count;i++)mean+=(C.getX(i)*.3+C.getY(i)*.59+C.getZ(i)*.11);mean/=C.count||1}
 for(let i=0;i<P.count;i+=3){a.fromBufferAttribute(P,i);b.fromBufferAttribute(P,i+1);c.fromBufferAttribute(P,i+2);n.copy(b).sub(a).cross(c.clone().sub(a));const ax=Math.abs(n.x),ay=Math.abs(n.y),az=Math.abs(n.z),face=ax>ay&&ax>az?'x':ay>az?'y':'z',gr=o.grain&&o.grain!=face?o.grain:(face=='x'?'z':'x'),ac=['x','y','z'].find(k=>k!=face&&k!=gr)||(face=='x'?'y':'x');
  for(let j=0;j<3;j++){const p=[a,b,c][j];U[(i+j)*2]=p[ac]/tile+(face=='x'?.37:face=='y'?.71:0)+sh+p[face]*.13;U[(i+j)*2+1]=p[gr]/tile+sh*1.7}}
 g.setAttribute('uv',new T.Float32BufferAttribute(U,2));
 if(C)for(let i=0;i<C.count;i++){const k=Math.min(1.2,Math.max(.45,(C.getX(i)*.3+C.getY(i)*.59+C.getZ(i)*.11)/(mean||1)));C.setXYZ(i,k,k,k)}
 g.userData.skin=skin;return g};
