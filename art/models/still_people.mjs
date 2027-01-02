// PEOPLE WHO WAIT: still bodies for the back of a map, seen from twenty steps (the road behind the bench at the cart). Owner: characters.
// still_ambrose, still_baker, still_lamplighter, still_tinker: real townspeople in a pose of the game's own, baked by tools/folk_still.py into art/scans/still_people.bin. Feet on y = 0, facing -Z, life size. Painted corners, no pictures.
import fs from 'fs';import path from 'path';import * as T from 'three';
const D=path.resolve(import.meta.dirname,'../scans')+'/still_people',IX=JSON.parse(fs.readFileSync(D+'.json')),B=fs.readFileSync(D+'.bin');
export default k=>Object.entries(IX).map(([name,q])=>{const m=k.model(name,{height:q.h,pack:'still'}).bone('Root',null,[0,0,0]);
 for(const g of['cloth','skin']){const[o,n]=q[g],P=new Float32Array(n*3),N=new Float32Array(n*3),C=new Float32Array(n*3);for(let i=0;i<n*3;i++){P[i]=B.readInt16LE(o+i*2)/4000;N[i]=B.readInt8(o+n*6+i)/127;C[i]=B.readUInt8(o+n*9+i)/255}
  const e=new T.BufferGeometry();e.setAttribute('position',new T.Float32BufferAttribute(P,3));e.setAttribute('normal',new T.Float32BufferAttribute(N,3));e.setAttribute('color',new T.Float32BufferAttribute(C,3));m.piece(g,'Root',e,{ao:false,mat:g=='cloth'?'Fabric':'SmoothPlastic'})}
 return m});
