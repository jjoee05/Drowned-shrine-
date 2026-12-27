// Lighter versions of any geometry, made with meshoptimizer (MIT, in web/vendor/meshopt). Use it in load(), never during play.
//   await lodReady;
//   const far = lighter(geometry, 0.3);                 keeps about 30% of the triangles
//   const far = lighter(geometry, 0.3, { error: 0.02 }) error: how far the shape may drift, as a share of its size
//   shadow and mirror copies: lighter(geometry, 0.15, { error: 0.05, sloppy: true })
// It shares the original's vertex data and only makes a shorter index, so it costs little memory and skinning still works.
// Dispose the original and the lighter one together.
import * as THREE from 'three';
import { MeshoptSimplifier as S } from '../../vendor/meshopt/meshopt_simplifier.js';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
export const lodReady = S.ready;
export function lighter(geometry, ratio, { error = 0.02, lockBorder = false, sloppy = false } = {}) {
  const src = geometry.index ? geometry : mergeVertices(geometry), pos = src.attributes.position;
  let p = pos.array; if (!(p instanceof Float32Array) || pos.isInterleavedBufferAttribute || pos.itemSize !== 3) { p = new Float32Array(pos.count * 3); for (let i = 0; i < pos.count; i++) { p[i * 3] = pos.getX(i); p[i * 3 + 1] = pos.getY(i); p[i * 3 + 2] = pos.getZ(i); } }
  const index = src.index.array instanceof Uint32Array ? src.index.array : new Uint32Array(src.index.array), want = Math.max(3, Math.floor(index.length * ratio / 3) * 3), n = src.attributes.normal;
  let out;
  if (sloppy) out = S.simplifySloppy(index, p, 3, null, want, error)[0];
  else if (n && !n.isInterleavedBufferAttribute && n.array instanceof Float32Array) out = S.simplifyWithAttributes(index, p, 3, n.array, 3, [0.4, 0.4, 0.4], null, want, error, lockBorder ? ['LockBorder'] : [])[0];
  else out = S.simplify(index, p, 3, want, error, lockBorder ? ['LockBorder'] : [])[0];
  const g = new THREE.BufferGeometry(); for (const k in src.attributes) g.setAttribute(k, src.attributes[k]);
  g.setIndex(new THREE.BufferAttribute(pos.count < 65536 ? new Uint16Array(out) : new Uint32Array(out), 1)); g.boundingBox = src.boundingBox; g.boundingSphere = src.boundingSphere; return g;
}
