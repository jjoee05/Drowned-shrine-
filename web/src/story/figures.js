// People made of light, and the few things they hold. Built once while a place loads. One geometry per memory, one shared material.
import * as THREE from 'three';
import { PALETTE as P, rng } from '../core/art.js';
const V = (x, y, z) => new THREE.Vector3(x, y, z), TAU = Math.PI * 2, UP = V(0, 1, 0);

// Collects triangles. kind: 0 body, 1 bright thing, 2 drifting mote. seed: when it appears. drift: where it walks to while the memory plays.
export function builder() {
  const pos = [], nor = [], fx = [], dr = [], idx = []; let M = new THREE.Matrix4(), N = new THREE.Matrix3(), kind = 0, seed = 0, D = [0, 0, 0]; const a = V(0, 0, 0), b = V(0, 0, 0);
  const api = {
    at(x, y, z, yaw = 0, s = 1) { M = new THREE.Matrix4().compose(V(x, y, z), new THREE.Quaternion().setFromAxisAngle(UP, yaw), V(s, s, s)); N.getNormalMatrix(M); return api; },
    as(k, s = seed, d = D) { kind = k; seed = s; D = d; return api; },
    add(g, m) { if (m) g.applyMatrix4(m); if (!g.attributes.normal) g.computeVertexNormals(); const p = g.attributes.position, n = g.attributes.normal, o = pos.length / 3; for (let i = 0; i < p.count; i++) { a.fromBufferAttribute(p, i).applyMatrix4(M); b.fromBufferAttribute(n, i).applyMatrix3(N).normalize(); pos.push(a.x, a.y, a.z); nor.push(b.x, b.y, b.z); fx.push(kind, seed); dr.push(...D); } if (g.index) for (let i = 0; i < g.index.count; i++) idx.push(o + g.index.getX(i)); else for (let i = 0; i < p.count; i++) idx.push(o + i); g.dispose(); return api; },
    // A limb or a trunk through points [x, y, z, radius, radius sideways]
    tube(pts, sides = 9, sub = 4) { const c = new THREE.CatmullRomCurve3(pts.map((p) => V(p[0], p[1], p[2])), false, 'centripetal'), n = (pts.length - 1) * sub, g = new THREE.BufferGeometry(), p = [], id = [], x = V(0, 0, 0), y = V(0, 0, 0); for (let i = 0; i <= n; i++) { const t = i / n, f = t * (pts.length - 1), k = Math.min(pts.length - 2, Math.floor(f)), u = f - k, w = u * u * (3 - 2 * u), r = pts[k][3] + (pts[k + 1][3] - pts[k][3]) * w, o = c.getPoint(t), d = c.getTangent(t); if (!i) x.crossVectors(Math.abs(d.y) > 0.9 ? V(0, 0, 1) : UP, d); else x.addScaledVector(d, -x.dot(d)); x.normalize(); y.crossVectors(d, x); for (let j = 0; j < sides; j++) { const q = j / sides * TAU, s = Math.sin(q) * r, e = Math.cos(q) * r; p.push(o.x + x.x * e + y.x * s, o.y + x.y * e + y.y * s, o.z + x.z * e + y.z * s); } } for (let i = 0; i < n; i++) for (let j = 0; j < sides; j++) { const q = i * sides + j, e = i * sides + (j + 1) % sides; id.push(q, e, q + sides, e, e + sides, q + sides); } for (const [r, f] of [[0, 1], [n, 0]]) { const c0 = p.length / 3, o = c.getPoint(r / n); p.push(o.x, o.y, o.z); for (let j = 0; j < sides; j++) { const q = r * sides + j, e = r * sides + (j + 1) % sides; f ? id.push(c0, e, q) : id.push(c0, q, e); } } g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setIndex(id); g.computeVertexNormals(); return api.add(g); },
    ball(x, y, z, rx, ry = rx, rz = rx, n = 12) { return api.add(new THREE.SphereGeometry(1, n, Math.max(6, n - 3)), new THREE.Matrix4().compose(V(x, y, z), new THREE.Quaternion(), V(rx, ry, rz))); },
    ring(x, y, z, r, t = 0.02, rx = 0, ry = 0, arc = TAU, n = 36) { return api.add(new THREE.TorusGeometry(r, t, 6, n, arc), new THREE.Matrix4().compose(V(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, 0, 'YXZ')), V(1, 1, 1))); },
    block(x, y, z, w, h, d, ry = 0) { return api.add(new THREE.BoxGeometry(w, h, d), new THREE.Matrix4().compose(V(x, y, z), new THREE.Quaternion().setFromAxisAngle(UP, ry), V(1, 1, 1))); },
    // Small sparks that rise out of the ground around the scene
    motes(n, r, s = 7) { const k = rng(s); api.at(0, 0, 0).as(2); for (let i = 0; i < n; i++) { seed = k(); const q = k() * TAU, e = Math.sqrt(k()) * r; api.add(new THREE.OctahedronGeometry(0.012 + k() * 0.02), new THREE.Matrix4().makeTranslation(Math.cos(q) * e, k() * 0.5, Math.sin(q) * e)); } return api; },
    done() { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('aFx', new THREE.Float32BufferAttribute(fx, 2)); g.setAttribute('aDrift', new THREE.Float32BufferAttribute(dr, 3)); g.setIndex(idx); g.computeBoundingSphere(); g.boundingSphere.radius += 3; g.userData.noLod = true; return g; },
  };
  return api;
}
// arms: where each hand is, in the person's own space (x right-hand side is +, z forward). robe: hem width. bow: how far the head hangs.
const ARMS = {
  rest: [[-0.27, 0.86, 0.1], [0.27, 0.86, 0.1]], cup: [[-0.09, 1.12, 0.36], [0.09, 1.12, 0.36]], offer: [[-0.12, 1.2, 0.5], [0.12, 1.2, 0.5]], left: [[-0.55, 0.92, 0.12], [0.27, 0.86, 0.1]], right: [[-0.27, 0.86, 0.1], [0.55, 0.92, 0.12]],
  point: [[-0.27, 0.86, 0.1], [0.42, 1.42, 0.66]], call: [[-0.1, 1.44, 0.24], [0.3, 0.9, 0.05]], up: [[-0.3, 1.86, 0.28], [0.3, 1.86, 0.28]], pull: [[-0.12, 1.28, 0.56], [0.14, 1.02, 0.54]], write: [[-0.27, 0.86, 0.1], [0.2, 1.34, 0.5]], face: [[-0.08, 1.46, 0.2], [0.08, 1.46, 0.2]],
};
export function person(B, { x = 0, z = 0, yaw = 0, h = 1.72, pose = 'rest', seed = 0, drift = [0, 0, 0], bow = 0, kneel = false, sit = false, hood = true, y = 0 }) {
  const s = h / 1.72, low = kneel ? 0.5 : sit ? 0.42 : 0, A = ARMS[pose]; B.as(0, seed, drift).at(x, y - low * s, z, yaw, s);
  // One long robe with folds that open towards the ground, belted, over sloping shoulders.
  const g = new THREE.CylinderGeometry(1, 1, 1, 30, 18, true), p = g.attributes.position, prof = [[0, 0.33], [0.12, 0.29], [0.4, 0.215], [0.62, 0.172], [0.7, 0.178], [0.84, 0.205], [0.93, 0.19], [0.975, 0.1], [1, 0.06]];
  for (let i = 0; i < p.count; i++) { const t = p.getY(i) + 0.5, q = Math.atan2(p.getX(i), p.getZ(i)); let k = 0; while (k < prof.length - 2 && t > prof[k + 1][0]) k++; const u = (t - prof[k][0]) / (prof[k + 1][0] - prof[k][0]); let r = prof[k][1] + (prof[k + 1][1] - prof[k][1]) * (u * u * (3 - 2 * u)); const f = Math.max(0, 1 - t / 0.62); r *= 1 + f * (0.12 * Math.sin(q * 7 + seed * 9) + 0.07 * Math.sin(q * 11 + 1)); const wide = 1 + 0.32 * Math.max(0, Math.min(1, (t - 0.6) / 0.25)), lean = (t > 0.6 ? (t - 0.6) * bow * 0.5 : 0); let py = t * 1.46, pz = Math.cos(q) * r * 0.86 + lean; if (low && t < 0.5) { const d = (0.5 - t) / 0.5; pz += d * (sit ? 0.42 : -0.24) * (Math.cos(q) > 0 ? 1 : 0.55); py += d * low * 1.0; } p.setXYZ(i, Math.sin(q) * r * wide, py, pz); }
  g.deleteAttribute('uv'); g.computeVertexNormals(); B.add(g);
  const hz = bow * 0.2 + 0.03, hy = 1.56 - bow * 0.07; B.tube([[0, 1.38, bow * 0.15, 0.062], [0, 1.5, hz * 0.8, 0.055]], 8, 2); B.ball(0, hy + 0.03, hz + 0.015, 0.093, 0.122, 0.106, 14);
  if (hood) B.tube([[0, hy + 0.155, hz - 0.03, 0.05], [0, hy + 0.1, hz - 0.075, 0.118], [0, hy - 0.04, hz - 0.09, 0.13], [0, 1.34, bow * 0.12 - 0.08, 0.17], [0, 1.22, bow * 0.08 - 0.09, 0.12]], 12, 3); else B.ball(0, hy + 0.085, hz - 0.07, 0.085, 0.07, 0.085, 10);
  A.forEach((w, i) => { const e = i ? 1 : -1, sh = [e * 0.2, 1.33, bow * 0.14], el = [e * Math.max(0.27, Math.abs(w[0]) * 0.72), (sh[1] + w[1]) / 2 - 0.09, (sh[2] + w[2]) / 2 - 0.05]; B.tube([[...sh, 0.075], [...el, 0.068], [w[0], w[1], w[2], 0.05 + (w[1] < 1 ? 0.03 : 0.012)]], 8, 4).ball(w[0], w[1] - 0.012, w[2] + 0.035, 0.034, 0.042, 0.05, 7); });
  return B;
}
export function lantern(B, x, y, z, seed = 0, drift) { B.at(0, 0, 0).as(1, seed, drift); B.ball(x, y, z, 0.05, 0.075, 0.05, 8).ring(x, y + 0.1, z, 0.045, 0.008, Math.PI / 2).ring(x, y - 0.09, z, 0.055, 0.01, Math.PI / 2).ring(x, y + 0.15, z, 0.035, 0.006); return B; }
// Vael as he was before the moon: a stag of ordinary size. faces +z.
export function stag(B, { x = 0, z = 0, yaw = 0, s = 1, seed = 0, drift = [0, 0, 0], bow = 0, lamps = 0, y = 0 }) {
  B.at(x, y, z, yaw, s).as(0, seed, drift); const hy = 1.98 - bow * 0.72, hz = 1.02 + bow * 0.22;
  B.tube([[0, 1.25, -0.9, 0.06], [0, 1.23, -0.74, 0.19], [0, 1.17, -0.42, 0.235], [0, 1.12, 0, 0.225], [0, 1.1, 0.36, 0.255], [0, 1.2, 0.62, 0.225], [0, 1.2 + (hy - 1.2) * 0.42, 0.84 + bow * 0.12, 0.135], [0, 1.2 + (hy - 1.2) * 0.76, 0.86 + bow * 0.2, 0.098], [0, hy - 0.01, hz - 0.12, 0.088]], 16, 5);
  B.tube([[0, hy + 0.0, hz - 0.17, 0.07], [0, hy + 0.05, hz - 0.05, 0.1], [0, hy + 0.0, hz + 0.1, 0.082], [0, hy - 0.08, hz + 0.27, 0.053], [0, hy - 0.145, hz + 0.41, 0.045], [0, hy - 0.16, hz + 0.46, 0.022]], 12, 4); B.tube([[0, 1.3, -0.86, 0.06], [0, 1.18, -0.99, 0.06], [0, 1.04, -1.0, 0.012]], 7, 3); B.tube([[0, 1.32, 0.8, 0.09], [0, 1.1, 0.83, 0.07], [0, 0.93, 0.76, 0.008]], 8, 3);
  B.as(1, seed); for (const e of [-1, 1]) B.ball(e * 0.082, hy + 0.04, hz + 0.04, 0.014, 0.018, 0.02, 7); B.as(0, seed);
  for (const e of [-1, 1]) {
    B.tube([[e * 0.1, 1.12, 0.46, 0.12], [e * 0.14, 0.82, 0.44, 0.078], [e * 0.14, 0.5, 0.45, 0.045], [e * 0.14, 0.1, 0.43 + (e > 0 ? 0.06 : -0.02), 0.032], [e * 0.14, 0, 0.47 + (e > 0 ? 0.06 : -0.02), 0.045]], 8, 3);
    B.tube([[e * 0.1, 1.18, -0.58, 0.17], [e * 0.14, 0.86, -0.52, 0.115], [e * 0.14, 0.56, -0.74, 0.052], [e * 0.14, 0.1, -0.66 + e * 0.05, 0.034], [e * 0.14, 0, -0.62 + e * 0.05, 0.046]], 8, 3);
    B.tube([[e * 0.09, hy + 0.08, hz - 0.08, 0.035], [e * 0.2, hy + 0.12, hz - 0.12, 0.045], [e * 0.29, hy + 0.1, hz - 0.14, 0.006]], 6, 2);
    const a = [[e * 0.05, hy + 0.1, hz - 0.03, 0.028], [e * 0.2, hy + 0.34, hz - 0.2, 0.026], [e * 0.46, hy + 0.62, hz - 0.2, 0.022], [e * 0.5, hy + 0.98, hz + 0.02, 0.008]]; B.tube(a, 7, 5); for (const [t, l] of [[0.24, 0.26], [0.45, 0.34], [0.66, 0.3], [0.84, 0.2]]) { const c = new THREE.CatmullRomCurve3(a.map((q) => V(q[0], q[1], q[2]))).getPoint(t); B.tube([[c.x, c.y, c.z, 0.018], [c.x + e * 0.02, c.y + l * 0.5, c.z + l * 0.5, 0.014], [c.x - e * 0.03, c.y + l, c.z + l * 0.55, 0.004]], 6, 3); }
  }
  if (lamps) { B.as(1, seed); for (let i = 0; i < lamps; i++) { const e = i % 2 ? 1 : -1, k = Math.floor(i / 2); B.ball(e * (0.3 + k * 0.1), hy + 0.24 + k * 0.17, hz - 0.12 + k * 0.05, 0.04, 0.06, 0.04, 8); } }
  return B;
}
// The scenes, all about 3 m wide and facing +z, where the player stands.
const pt = (r, a) => [Math.sin(a) * r, Math.cos(a) * r];
export const SCENES = {
  arrival(B) { person(B, { x: -0.42, z: -0.7, pose: 'right', drift: [0, 0, 0.7] }); person(B, { x: 0.48, z: -0.7, pose: 'left', seed: 0.12, h: 1.66, drift: [0, 0, 0.7] }); B.at(0, 0, 0).as(1, 0.5, [0, 0, 0.7]).ball(0.04, 0.95, -0.55, 0.085, 0.085, 0.085, 10); },
  arrival2(B) { person(B, { x: -0.5, z: -1.2, pose: 'right', yaw: Math.PI, drift: [0, 0, -0.9] }); person(B, { x: 0.45, z: -1.2, pose: 'left', yaw: Math.PI, seed: 0.12, h: 1.66, drift: [0, 0, -0.9] }); },
  table(B) { person(B, { x: -0.85, z: -0.4, yaw: Math.PI / 2, pose: 'cup' }); person(B, { x: 0.85, z: -0.4, yaw: -Math.PI / 2, pose: 'cup', seed: 0.15 }); B.at(0, 0, 0).as(1, 0.4); for (const e of [-1, 1]) B.add(new THREE.CylinderGeometry(0.05, 0.035, 0.09, 10), new THREE.Matrix4().makeTranslation(e * 0.36, 1.12, -0.4)); B.as(0, 0.3).block(0, 0.9, -0.4, 0.8, 0.05, 0.55).block(0, 0.45, -0.4, 0.12, 0.9, 0.12); },
  names(B) { for (let i = 0; i < 4; i++) { const [x, z] = pt(1.5, -1.05 + i * 0.7); person(B, { x, z: z * -0.8 - 0.1, yaw: Math.sin(i * 2) * 0.3, pose: ['rest', 'offer', 'rest', 'offer'][i], bow: 0.5, seed: i * 0.13, h: 1.6 + (i % 2) * 0.12, y: -0.14, drift: [-x * 0.15, 0, 0.45] }); } },
  scratch(B) { B.at(0, 0, 0).as(0, 0.05).block(0, 0.95, -1.05, 1.7, 1.9, 0.14); person(B, { x: -0.42, z: -0.45, yaw: Math.PI, pose: 'write' }); person(B, { x: 0.5, z: -0.38, yaw: Math.PI - 0.5, pose: 'face', bow: 0.5, seed: 0.15, h: 1.66 }); B.at(0, 0, 0).as(1, 0.55); for (const [x, y] of [[-0.4, 1.35], [0.32, 1.35]]) for (let i = 0; i < 4; i++) B.block(x + (i - 1.5) * 0.1, y, -0.965, 0.022, 0.16 + (i % 2) * 0.05, 0.012); },
  lanterns(B) { stag(B, { x: 0, z: -1.0, yaw: Math.PI / 2, lamps: 6, drift: [0.6, 0, 0] }); person(B, { x: 1.35, z: -0.35, yaw: -1.2, h: 1.12, pose: 'up', seed: 0.2, hood: false, drift: [0.45, 0, 0] }); person(B, { x: -1.05, z: -0.1, yaw: 1.4, h: 1.0, pose: 'offer', seed: 0.3, hood: false, drift: [0.8, 0, 0] }); lantern(B, -0.75, 0.68, -0.05, 0.4, [0.8, 0, 0]); },
  supper(B) { B.at(0, 0, 0).as(0, 0.02).block(-0.62, 1.05, -1.0, 0.1, 2.1, 0.14).block(0.62, 1.05, -1.0, 0.1, 2.1, 0.14).block(0, 2.12, -1.0, 1.42, 0.12, 0.16); person(B, { x: 0, z: -0.82, pose: 'call', seed: 0.1 }); person(B, { x: 1.5, z: 0.15, yaw: -2.2, h: 1.08, seed: 0.45, hood: false, drift: [-0.25, 0, -0.2] }); },
  lastwalk(B) { stag(B, { x: -0.2, z: -0.8, yaw: Math.PI / 2 - 0.2, bow: 1 }); B.at(0, 0, 0).as(1, 0.3).ball(1.2, 0.34, -0.65, 0.2, 0.17, 0.18, 9).ring(1.2, 0.36, -0.65, 0.36, 0.014, 0.9, 0.3, 4.2).ring(1.2, 0.36, -0.65, 0.47, 0.01, 1.3, -0.5, 3.2); },
  builders(B) { person(B, { x: -0.95, z: -0.4, yaw: 0.7 + Math.PI, pose: 'up' }); person(B, { x: 0.95, z: -0.4, yaw: -0.7 + Math.PI, pose: 'up', seed: 0.1 }); person(B, { x: 0, z: -1.5, pose: 'up', seed: 0.2 }); B.at(0, 0, 0).as(1, 0.4).ring(0, 2.35, -0.85, 0.52, 0.022, 0, 0, 5.6).ring(0, 2.35, -0.85, 0.4, 0.012, 0.5, 0.4).ring(0, 2.35, -0.85, 0.62, 0.012, 1.25, 0.2, 4.6).ball(0, 2.35, -0.85, 0.15, 0.15, 0.15, 12); },
  sleepers(B) { for (const e of [-1, 1]) person(B, { x: e * 0.62, z: -0.55, yaw: e * -0.25, pose: 'rest', bow: 1, seed: e > 0 ? 0.12 : 0, h: e > 0 ? 1.3 : 1.7 }); B.at(0, 0, 0); for (let i = 0; i < 9; i++) { const e = i % 2 ? 1 : -1, k = i / 9; B.as(1, 0.25 + k * 0.5, [0, 0.9, 0]).ball(e * (0.62 - k * 0.5), 1.7 + k * 0.8, -0.55 - k * 0.2, 0.03 - k * 0.012, 0.03 - k * 0.012, 0.03 - k * 0.012, 7); } },
  father(B) { B.at(0, 0, 0).as(0, 0.05).block(0.3, 0.9, -0.95, 1.0, 1.8, 0.18, -0.06); person(B, { x: 0.2, z: -0.35, yaw: Math.PI, pose: 'write', bow: 0.3 }); person(B, { x: -0.95, z: -0.3, yaw: 1.9, h: 1.14, pose: 'left', seed: 0.25, hood: false, bow: 0.3 }); B.at(0, 0, 0).as(1, 0.5); for (let i = 0; i < 5; i++) B.block(0.1 + i * 0.1, 1.36, -0.835, 0.02, 0.1 + (i % 3) * 0.04, 0.012); },
  watch(B) { person(B, { x: -1.0, z: -0.5, yaw: Math.PI / 2, pose: 'pull' }); person(B, { x: 1.0, z: -0.5, yaw: -Math.PI / 2, pose: 'pull', seed: 0.12, h: 1.66 }); B.at(0, 0, 0).as(1, 0.3).ring(0, 1.15, -0.5, 0.42, 0.024, 0, 0).ring(0, 1.15, -0.5, 0.14, 0.018); for (let i = 0; i < 6; i++) { const [x, y] = pt(0.28, i * TAU / 6); B.ball(x, 1.15 + y, -0.5, 0.02, 0.02, 0.02, 6); } B.as(0, 0.2).block(0, 0.42, -0.5, 0.16, 0.84, 0.16); },
  list(B) { person(B, { x: -0.55, z: -0.5, yaw: 0.35, pose: 'cup', bow: 0.8 }); person(B, { x: 0.5, z: -0.6, yaw: -0.45, pose: 'face', bow: 0.6, seed: 0.12, h: 1.66 }); B.at(0, 0, 0).as(1, 0.35).tube([[-0.42, 1.14, -0.16, 0.05], [-0.4, 0.7, -0.05, 0.045], [-0.2, 0.12, 0.1, 0.045], [0.3, 0.03, 0.35, 0.045], [0.9, 0.03, 0.2, 0.045], [1.5, 0.03, 0.45, 0.02]], 4, 6); },
  lever(B) { B.at(0, 0, 0).as(0, 0.05).block(0, 0.3, -0.75, 0.5, 0.6, 0.4); person(B, { x: -0.62, z: -0.72, yaw: Math.PI / 2, pose: 'pull' }); person(B, { x: 0.62, z: -0.72, yaw: -Math.PI / 2, pose: 'pull', seed: 0.12, h: 1.66 }); B.at(0, 0, 0).as(1, 0.3).tube([[0, 0.55, -0.75, 0.035], [0, 1.0, -0.72, 0.03], [0, 1.42, -0.66, 0.03]], 8, 2).ball(0, 1.46, -0.65, 0.06); },
  gods(B) { stag(B, { x: 0, z: -1.1, s: 1.15 }); B.at(0, 0, 0); for (let i = 0; i < 9; i++) { const [x, y] = pt(1.75, -1.35 + i * 0.3375); B.as(1, 0.2 + i * 0.06).ball(x, 1.35 + y * 0.95, -1.5, 0.05, 0.05, 0.05, 8).ring(x, 1.35 + y * 0.95, -1.5, 0.11, 0.008, 0, 0, 4.4); } },
  point(B) { person(B, { x: -0.5, z: -0.6, yaw: -0.5, pose: 'point' }); person(B, { x: 0.55, z: -0.55, yaw: -0.8, pose: 'point', seed: 0.12, h: 1.66 }); B.at(0, 0, 0).as(1, 0.4); for (let i = 0; i < 6; i++) { const q = i / 6 * TAU; B.tube([[0, 0.28, 0.35, 0.02], [Math.sin(q) * 0.16, 0.4, 0.35 + Math.cos(q) * 0.16, 0.04], [Math.sin(q) * 0.1, 0.66, 0.35 + Math.cos(q) * 0.1, 0.006]], 6, 3); } },
};
// Seen from a distance beside the road, no words. They walk along +z, the way the players are going.
const SIGHTS = {
  runner(B) { const d = [0, 0, 11]; person(B, { h: 1.12, pose: 'offer', hood: false, drift: d }); lantern(B, 0, 0.78, 0.36, 0, d); person(B, { x: -0.7, z: -1.6, h: 0.98, pose: 'point', hood: false, seed: 0.2, drift: d }); },
  leaving(B) { [[0, 7, 1.74, 'cup'], [0.75, 5.7, 1.62, 'cup'], [-0.35, 4.6, 1.1, 'right'], [0.1, 4.5, 1.64, 'left'], [-0.6, 2.9, 1.7, 'cup']].forEach(([x, z, h, pose], i) => { const d = [0, 0, -5]; person(B, { x, z, h, pose, yaw: Math.PI, bow: 0.55, seed: i * 0.12, drift: d, hood: h > 1.2 }); if (pose === 'cup') B.at(0, 0, 0).as(0, i * 0.12, d).ball(x, 1.16 * h / 1.72, z - 0.42, 0.24, 0.18, 0.2, 9); }); },
  stagwalk(B) { stag(B, { yaw: Math.PI / 2, x: -2, z: 2, lamps: 4, drift: [6, 0, 1.5], s: 1.1 }); },
  climbers(B) { const d = [0, 0, 5]; for (const [x, z, k] of [[-0.95, 0, 0], [0.95, 0, 0.1], [-0.95, -1.5, 0.2], [0.95, -1.5, 0.3]]) person(B, { x, z, pose: 'up', seed: k, drift: d, h: 1.68 + k * 0.2 }); B.at(0, 0, 0).as(1, 0.15, d).ring(0, 2.0, -0.6, 1.05, 0.045, Math.PI / 2).ring(0, 2.02, -0.6, 0.78, 0.02, Math.PI / 2); },
  pairwalk(B) { const d = [0, 0, 9]; person(B, { x: -0.42, pose: 'right', drift: d }); person(B, { x: 0.42, pose: 'left', seed: 0.1, h: 1.64, drift: d }); },
  father(B) { const d = [0, 0, 7]; person(B, { x: -0.3, pose: 'right', drift: d }); person(B, { x: 0.42, h: 1.06, pose: 'left', hood: false, seed: 0.1, drift: d }); },
  children(B) { for (let i = 0; i < 6; i++) { const e = i % 2 ? 1 : -1, z = (i >> 1) * 3.4; person(B, { x: e * 2.5, z, yaw: -e * Math.PI / 2, h: 1 + (i % 3) * 0.12, pose: 'offer', hood: false, seed: i * 0.13 }); lantern(B, e * 2.1, 0.74, z, i * 0.13, [0, 0, 0]); } },
};
export function buildScene(name) { const B = builder(); (SCENES[name] || SCENES.arrival)(B); return B.motes(34, 2).done(); }
export function buildSight(name) { const B = builder(); SIGHTS[name](B); return B.motes(24, 3).done(); }

// Light that remembers a shape. The first pass only marks depth, so arms do not show through bodies.
export function ghostMaterials() {
  const uniforms = { uT: { value: 0 }, uK: { value: 0 }, uWalk: { value: 0 }, uG: { value: 1 }, uA: { value: P.safe }, uB: { value: P.moon }, uC: { value: P.foam } };
  const vertexShader = `attribute vec2 aFx; attribute vec3 aDrift; uniform float uT, uK, uWalk; varying vec3 vN, vW; varying float vKind, vShow, vY;
    void main(){ vec3 p = position + aDrift * uWalk; vKind = aFx.x; float s = aFx.y; vY = position.y; vShow = clamp(uK * 1.7 - s * 0.7, 0.0, 1.0);
      if (aFx.x > 1.5) { float t = fract(uT * 0.11 + s * 7.0); p.y += t * 2.6; p.x += sin(uT * 0.7 + s * 40.0) * 0.12; vShow = uK * sin(t * 3.14159); }
      else { float h = max(position.y - 0.1, 0.0); p.x += sin(uT * 1.1 + s * 9.0 + position.y * 2.0) * 0.008 * h; p.z += cos(uT * 0.9 + s * 7.0 + position.y * 1.7) * 0.008 * h; p += normal * (1.0 - vShow) * 0.05; }
      vec4 w = modelMatrix * vec4(p, 1.0); vW = w.xyz; vN = normalize(mat3(modelMatrix) * normal); gl_Position = projectionMatrix * viewMatrix * w; }`;
  const cut = `float h(vec3 p){ return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.5453); } float n3(vec3 p){ vec3 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }`;
  const depth = new THREE.ShaderMaterial({ name: 'fx-memory-depth', uniforms, colorWrite: false, depthWrite: true, side: THREE.DoubleSide, forceSinglePass: true, vertexShader, fragmentShader: `varying vec3 vN, vW; varying float vKind, vShow, vY; ${cut} void main(){ if (vKind > 0.5 || vShow < 0.02) discard; if (n3(vW * 7.0) > vShow * 1.2) discard; gl_FragColor = vec4(0.0); }` });
  const light = new THREE.ShaderMaterial({ name: 'fx-memory', uniforms, transparent: true, depthWrite: false, depthFunc: THREE.LessEqualDepth, side: THREE.DoubleSide, forceSinglePass: true, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, polygonOffset: true, polygonOffsetFactor: -1, polygonOffsetUnits: -1, vertexShader,
    fragmentShader: `varying vec3 vN, vW; varying float vKind, vShow, vY; uniform vec3 uA, uB, uC; uniform float uT, uG; ${cut}
      void main(){ if (vShow < 0.01) discard; vec3 V = normalize(cameraPosition - vW), N = normalize(vN); float f = 1.0 - abs(dot(N, V));
        if (vKind > 1.5) { if (distance(cameraPosition, vW) < 1.6) discard; gl_FragColor = vec4(uA * 2.2 * uG * vShow, 0.0); return; }
        if (vKind > 0.5) { gl_FragColor = vec4(mix(uC, uA, f) * 2.4 * uG * vShow, 0.35 * vShow); return; }
        float n = n3(vW * 7.0), edge = smoothstep(vShow * 1.2, vShow * 1.2 - 0.16, n); if (edge < 0.01) discard; float rim = pow(f, 2.2), shade = 0.5 + 0.5 * N.y * 0.6 + 0.2 * N.x;
        float seam = smoothstep(0.93, 1.0, sin(vY * 42.0 - uT * 2.2)) * 0.22, foot = smoothstep(0.0, 0.55, vY + 0.05);
        vec3 c = mix(uA * 0.3, uB * 0.62, shade) * 0.95 + uA * rim * 1.5 + uC * pow(f, 6.0) * 0.9 + uA * seam; c += uA * 1.8 * (1.0 - smoothstep(0.0, 0.3, vShow * 1.2 - n)) * step(vShow, 0.98);
        float a = (0.66 + rim * 0.25) * edge * (0.25 + 0.75 * foot); gl_FragColor = vec4(c * uG * edge * (0.25 + 0.75 * foot), a); }` });
  return { uniforms, depth, light };
}
