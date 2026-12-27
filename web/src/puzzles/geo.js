// Shapes shared by the puzzles: weathered, bevelled and merged, so a whole puzzle stays cheap to draw.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { noise } from '../core/art.js';
const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(), S = new THREE.Vector3(), V = new THREE.Vector3();
export const at = (geo, x = 0, y = 0, z = 0, ry = 0, rx = 0, rz = 0, s = 1) => geo.applyMatrix4(M.compose(V.set(x, y, z), Q.setFromEuler(E.set(rx, ry, rz)), S.setScalar(s)));
// Moves every point by smooth noise that depends only on where it is, so hard edges never split open.
export function weather(geo, amount = 0.05, size = 0.5, seed = 1) {
  const p = geo.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i) / size + 50, y = p.getY(i) / size + 50, z = p.getZ(i) / size + 50; p.setXYZ(i, p.getX(i) + (noise(x + y * 0.7, z, seed) - 0.5) * 2 * amount, p.getY(i) + (noise(x, y + z * 0.6, seed + 5) - 0.5) * amount, p.getZ(i) + (noise(y + x * 0.6, z - y, seed + 9) - 0.5) * 2 * amount); } geo.computeVertexNormals(); return geo;
}
export const lathe = (pts, seg = 28) => { const g = new THREE.LatheGeometry(pts.map(([r, y]) => new THREE.Vector2(r, y)), seg); return g; };
// A box whose edges are cut off by `b`, with enough faces to weather.
export function block(w, h, d, b = 0.05, seg = 3) {
  const g = new THREE.BoxGeometry(w, h, d, Math.max(2, Math.round(w * seg)), Math.max(2, Math.round(h * seg)), Math.max(2, Math.round(d * seg))), p = g.attributes.position; const hw = w / 2, hh = h / 2, hd = d / 2;
  for (let i = 0; i < p.count; i++) { V.fromBufferAttribute(p, i); const ex = Math.abs(V.x) > hw - 1e-4, ey = Math.abs(V.y) > hh - 1e-4, ez = Math.abs(V.z) > hd - 1e-4, n = ex + ey + ez; if (n > 1) { const k = b * (n - 1) * 0.6; if (ex) V.x -= Math.sign(V.x) * k; if (ey) V.y -= Math.sign(V.y) * k; if (ez) V.z -= Math.sign(V.z) * k; p.setXYZ(i, V.x, V.y, V.z); } } g.computeVertexNormals(); return g;
}
export const merge = (list) => { const g = mergeGeometries(list.map((q) => { const n = q.index ? q.toNonIndexed() : q; for (const k of Object.keys(n.attributes)) if (!['position', 'normal', 'uv'].includes(k)) n.deleteAttribute(k); return n; })); list.forEach((q) => q.dispose()); return g; };
// Rings of worn paving with gaps, laid just above the ground.
export function paving(r0, r1, rows, rnd, y = 0, keep = 0.9) {
  const out = []; for (let i = 0; i < rows; i++) { const a = r0 + (r1 - r0) * i / rows, b = r0 + (r1 - r0) * (i + 1) / rows - 0.07, n = Math.max(6, Math.round((a + b) * 1.7)), off = rnd() * 6; for (let k = 0; k < n; k++) { if (rnd() > keep) continue; const t0 = (k + 0.03) / n * 6.2832 + off, t1 = (k + 0.97) / n * 6.2832 + off, s = 3, v = [], id = []; const h = 0.1 + rnd() * 0.05, tilt = (rnd() - 0.5) * 0.03, bev = 0.035;
    for (let j = 0; j <= s; j++) { const t = t0 + (t1 - t0) * j / s, ti = t0 + bev / a + (t1 - t0 - 2 * bev / a) * j / s; const c = Math.cos(t), q = Math.sin(t), ci = Math.cos(ti), qi = Math.sin(ti), yy = h + tilt * (j - s / 2); v.push(c * a, -0.12, q * a, ci * (a + bev), yy, qi * (a + bev), ci * (b - bev), yy, qi * (b - bev), c * b, -0.12, q * b); }
    for (let j = 0; j < s; j++) for (let m = 0; m < 3; m++) { const o = j * 4 + m; id.push(o, o + 4, o + 1, o + 1, o + 4, o + 5); } const e = s * 4; id.push(0, 1, 2, 0, 2, 3, e, e + 2, e + 1, e, e + 3, e + 2);
    const g = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(v.length / 3 * 2), 2)); g.setIndex(id); const f = g.toNonIndexed(); f.computeVertexNormals(); at(f, 0, y, 0); out.push(f); } } return merge(out);
}
// Stone post with a flared foot and head. Top is at y = h.
export const post = (h, r = 0.55, cap = 0.95, seed = 1) => weather(lathe([[0, -0.6], [r * 1.5, -0.6], [r * 1.5, 0.16], [r * 1.38, 0.26], [r * 1.16, 0.32], [r * 1.05, 0.5], [r * 0.98, h * 0.3], [r * 0.9, h * 0.5], [r * 0.92, h * 0.7], [r * 1.02, h - 0.62], [r * 1.3, h - 0.46], [cap * 0.98, h - 0.36], [cap * 1.04, h - 0.3], [cap * 1.04, h - 0.08], [cap * 0.97, h], [cap * 0.5, h], [0, h]], 24), 0.035, 0.45, seed);
