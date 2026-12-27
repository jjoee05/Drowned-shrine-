// Shapes for each building and tier. What stands still is copied into the batch; moving parts are one InstancedMesh each, however many copies stand.
import * as THREE from 'three';
import { bake } from './kit.js';
import { model } from './models.js';
const O = new THREE.Matrix4(), L = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(0, 0, 0, 'YXZ'), P = new THREE.Vector3(), S = new THREE.Vector3(1, 1, 1);
const UP = new THREE.Vector3(0, 1, 0), ZERO = new THREE.Matrix4().makeScale(0, 0, 0);
export function instanced(baked, surfaces, cap, parent) {
  const list = Object.keys(baked).map((k) => { const m = new THREE.InstancedMesh(baked[k], surfaces.get(k), cap); m.name = 'base-' + k; m.castShadow = false; m.receiveShadow = !surfaces.isGlow(k); m.frustumCulled = false; for (let i = 0; i < cap; i++) m.setMatrixAt(i, ZERO); m.count = 0; parent.add(m); return m; });
  return { list, set(i, mat) { for (const m of list) { m.setMatrixAt(i, mat); m.instanceMatrix.needsUpdate = true; if (i >= m.count) m.count = i + 1; } }, hide(i) { this.set(i, ZERO); for (const m of list) while (m.count && m.instanceMatrix.array[(m.count - 1) * 16] === 0 && m.instanceMatrix.array[(m.count - 1) * 16 + 5] === 0 && m.instanceMatrix.array[(m.count - 1) * 16 + 2] === 0) m.count--; }, dispose() { for (const m of list) { parent.remove(m); m.geometry.dispose(); m.dispose(); } } };
}
// How moving parts move. b carries: t (seconds), fire (1 just after it acts, fading), open, aim (yaw in the building's own space), power.
const ANIM = {
  float: (b) => { P.y += Math.sin(b.t * 1.3) * 0.07 + b.fire * 0.12; E.y = b.t * 0.5; S.setScalar(1 + b.fire * 0.35); }, gyre: (b) => { P.y += Math.sin(b.t * 1.3 + 0.6) * 0.05; E.set(0.42 + Math.sin(b.t * 0.6) * 0.16, b.t * 0.7 + b.spun, Math.sin(b.t * 0.45) * 0.2); }, spin: (b) => { P.y += Math.sin(b.t * 1.1) * 0.05; E.y = b.t * 0.6 + b.spun; S.setScalar(1 + b.fire * 0.2); },
  watch: (b) => { E.y = b.aimNow; P.y += Math.sin(b.t) * 0.03; }, swing: (b) => { E.set(Math.sin(b.t * 1.4 + b.seed) * 0.05 + Math.sin(b.t * 5.2) * b.fire * 0.55, 0, Math.sin(b.t * 1.1 + b.seed * 2) * 0.04); }, petal: (b) => { E.x = b.open * 1.25; }, well: (b) => { P.y += -0.22 + b.open * 0.4; S.setScalar(0.5 + b.open * 0.9); }, still: () => {}, gate: (b) => { P.y -= b.open * 2.15; },
  turn: (b) => { E.y = b.aimNow; }, barrel: (b) => { E.set(-b.pitch, b.aimNow, 0); const k = b.kick * 0.55, c = Math.cos(b.pitch); P.x -= Math.sin(b.aimNow) * c * k; P.z -= Math.cos(b.aimNow) * c * k; P.y -= Math.sin(b.pitch) * k; },
};
// The shape of each building and tier, made once and copied into the batch for every building that stands.
export function createShapes() {
  const made = new Map(), get = (type, tier, form) => { const key = type + tier + (tier === 3 && form === 'b' ? 'b' : ''); if (!made.has(key)) { const m = model(type, tier, form); made.set(key, { still: bake(m.still), parts: m.parts.map((q) => ({ at: q.at, yaw: q.yaw || 0, anim: ANIM[q.anim] || ANIM.still, baked: bake(q.pieces, { shade: 0 }) })) }); } return made.get(key); };
  return { get,
    // Where a moving part is now. b carries the timers that ANIM reads.
    pose(q, b, base, out) { P.set(q.at[0], q.at[1], q.at[2]); E.set(0, 0, 0); S.setScalar(1); if (q.yaw) { L.compose(P, Q.setFromAxisAngle(UP, q.yaw), S); E.set(b.open * 1.25, 0, 0); O.makeRotationFromEuler(E); L.multiply(O); } else { q.anim(b); L.compose(P, Q.setFromEuler(E), S); } return out.multiplyMatrices(base, L); },
    dispose() { for (const m of made.values()) { for (const k in m.still) m.still[k].dispose(); for (const q of m.parts) for (const k in q.baked) q.baked[k].dispose(); } made.clear(); } };
}
