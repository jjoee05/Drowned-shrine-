// A roof with holes throws real pools of sun. The roof itself is cut on a coarse grid, so its holes would cast blocky light: here each
// hole is found from the open edges of the mesh and given a rounded, broken rim that exists only for the shadow map (one draw, never on screen).
import * as THREE from 'three';
const SHADOW_ONLY = 29, N = 44;
export function roofLight(root) {
  const roof = root.getObjectByName('roof'), ix = roof?.geometry.index, pos = roof?.geometry.attributes.position; if (!ix || !pos) return null;
  const seen = new Map(), next = new Map(), W = pos.count, a = ix.array;
  for (let i = 0; i < a.length; i += 3) for (let k = 0; k < 3; k++) { const p = a[i + k], q = a[i + (k + 1) % 3], back = q * W + p; if (seen.has(back)) seen.delete(back); else seen.set(p * W + q, [p, q]); }
  for (const [p, q] of seen.values()) { if (!next.has(p)) next.set(p, []); next.get(p).push(q); }
  const P = [], I = [];
  while (next.size) {
    const loop = []; let p = next.keys().next().value; while (next.has(p)) { loop.push(p); const l = next.get(p), q = l.pop(); if (!l.length) next.delete(p); p = q; }
    let x = 0, y = 0, z = 0; for (const v of loop) { x += pos.getX(v); y += pos.getY(v); z += pos.getZ(v); } x /= loop.length; y /= loop.length; z /= loop.length;
    let lo = 1e9, hi = 0; for (const v of loop) { const d = Math.hypot(pos.getX(v) - x, pos.getZ(v) - z); lo = Math.min(lo, d); hi = Math.max(hi, d); } if (loop.length < 6 || hi > 13) continue;
    const o = P.length / 3; for (let k = 0; k < N; k++) { const t = k / N * 6.28318, r = Math.max(1, lo * 0.93) * (1 + 0.07 * Math.sin(t * 3 + x) + 0.05 * Math.sin(t * 7 + z) + 0.03 * Math.sin(t * 13)); for (const R of [r, hi + 1.2]) P.push(x + Math.cos(t) * R, y, z + Math.sin(t) * R); const i = o + k * 2, j = o + (k + 1) % N * 2; I.push(i, i + 1, j, j, i + 1, j + 1); }
  }
  roof.castShadow = true; if (!I.length) return null;
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setIndex(I); g.computeVertexNormals();
  const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ side: THREE.DoubleSide })); m.name = 'roof-rims'; m.castShadow = true; m.userData.keep = m.userData.moves = true; m.layers.set(SHADOW_ONLY); root.add(m);
  return () => { m.removeFromParent(); g.dispose(); m.material.dispose(); };
}
