// Draws every building of the same kind and tier together. Each piece of a model is one InstancedMesh, however many copies stand.
import * as THREE from 'three';
import { bake } from './kit.js';
import { model } from './models.js';
export const CAP = 16;
const O = new THREE.Matrix4(), L = new THREE.Matrix4(), W = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(0, 0, 0, 'YXZ'), P = new THREE.Vector3(), S = new THREE.Vector3(1, 1, 1);
const ZERO = new THREE.Matrix4().makeScale(0, 0, 0), SHADOW = new Set(['stone', 'bark', 'brass', 'bone', 'leaf', 'ceramic']);
export function instanced(baked, surfaces, cap, parent, shadow = true) {
  const list = Object.keys(baked).map((k) => { const m = new THREE.InstancedMesh(baked[k], surfaces.get(k), cap); m.name = 'base-' + k; m.castShadow = shadow && SHADOW.has(k); m.receiveShadow = !surfaces.isGlow(k); m.frustumCulled = false; for (let i = 0; i < cap; i++) m.setMatrixAt(i, ZERO); m.count = 0; parent.add(m); return m; });
  return { list, set(i, mat) { for (const m of list) { m.setMatrixAt(i, mat); m.instanceMatrix.needsUpdate = true; if (i >= m.count) m.count = i + 1; } }, hide(i) { this.set(i, ZERO); }, dispose() { for (const m of list) { parent.remove(m); m.geometry.dispose(); m.dispose(); } } };
}
// How moving parts move. b carries: t (seconds), fire (1 just after it acts, fading), open, aim (yaw in the building's own space), power.
const ANIM = {
  float: (b) => { P.y += Math.sin(b.t * 1.3) * 0.07 + b.fire * 0.12; E.y = b.t * 0.5; S.setScalar(1 + b.fire * 0.35); }, gyre: (b) => { P.y += Math.sin(b.t * 1.3 + 0.6) * 0.05; E.set(0.42 + Math.sin(b.t * 0.6) * 0.16, b.t * 0.7 + b.spun, Math.sin(b.t * 0.45) * 0.2); }, spin: (b) => { P.y += Math.sin(b.t * 1.1) * 0.05; E.y = b.t * 0.6 + b.spun; S.setScalar(1 + b.fire * 0.2); },
  watch: (b) => { E.y = b.aimNow; P.y += Math.sin(b.t) * 0.03; }, swing: (b) => { E.set(Math.sin(b.t * 1.4 + b.seed) * 0.05 + Math.sin(b.t * 5.2) * b.fire * 0.55, 0, Math.sin(b.t * 1.1 + b.seed * 2) * 0.04); }, petal: (b) => { E.x = b.open * 1.25; }, well: (b) => { P.y += -0.22 + b.open * 0.4; S.setScalar(0.5 + b.open * 0.9); }, still: () => {},
};
export function createPools(surfaces, root) {
  const made = new Map();
  const pool = (type, tier) => { const key = type + tier; if (made.has(key)) return made.get(key); const m = model(type, tier), p = { still: instanced(bake(m.still), surfaces, CAP, root), parts: m.parts.map((q) => ({ at: q.at, yaw: q.yaw || 0, anim: ANIM[q.anim] || ANIM.still, draw: instanced(bake(q.pieces, { shade: 0 }), surfaces, CAP, root, q.anim === 'swing' && type === 'bell') })), used: Array(CAP).fill(false) }; made.set(key, p); return p; };
  return {
    take(type, tier) { const p = pool(type, tier), i = p.used.indexOf(false); p.used[i] = true; return { p, i }; },
    give(h) { h.p.used[h.i] = false; h.p.still.hide(h.i); for (const q of h.p.parts) q.draw.hide(h.i); },
    still(h, matrix) { h.p.still.set(h.i, matrix); },
    parts(h, matrix, b) { for (const q of h.p.parts) { P.set(q.at[0], q.at[1], q.at[2]); E.set(0, 0, 0); S.setScalar(1); q.anim(b); L.compose(P, Q.setFromEuler(E), S); if (q.yaw) { L.compose(P.set(q.at[0], q.at[1], q.at[2]), Q.setFromEuler(new THREE.Euler(0, q.yaw, 0)), S.setScalar(1)); E.set(b.open * 1.25, 0, 0); O.makeRotationFromEuler(E); L.multiply(O); } W.multiplyMatrices(matrix, L); q.draw.set(h.i, W); } },
    dispose() { for (const p of made.values()) { p.still.dispose(); for (const q of p.parts) q.draw.dispose(); } made.clear(); }, count: () => [...made.values()].reduce((s, p) => s + p.still.list.length + p.parts.reduce((a, q) => a + q.draw.list.length, 0), 0),
  };
}
