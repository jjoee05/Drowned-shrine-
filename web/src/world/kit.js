// Building blocks. Every piece is a small { p, n, i } mesh with bevelled edges, baked into a few big meshes by Batch.
import * as THREE from 'three';
import { noise, fbm, PALETTE as P } from '../core/art.js';
import { keep } from './shared.js';
const V = (x, y, z) => new THREE.Vector3(x, y, z);

// Chamfered box. The chamfers borrow the big faces' normals, so 44 triangles shade like a worn, rounded block. `jit` knocks corners about.
export function box(w, h, d, b = 0.04, jit = 0, r = Math.random) {
  const p = [], n = [], idx = [], X = w / 2, Y = h / 2, Z = d / 2, vid = {}; b = Math.min(b, X * 0.6, Y * 0.6, Z * 0.6);
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) for (const sz of [-1, 1]) { const jx = (r() - 0.5) * jit, jy = (r() - 0.5) * jit, jz = (r() - 0.5) * jit; [[0, b, b], [b, 0, b], [b, b, 0]].forEach((o, a) => { vid[[sx, sy, sz, a]] = p.length / 3; p.push(sx * (X - o[0]) + jx, sy * (Y - o[1]) + jy, sz * (Z - o[2]) + jz); n.push(a === 0 ? sx : 0, a === 1 ? sy : 0, a === 2 ? sz : 0); }); }
  const tri = (a, c, e) => { const A = V(p[a * 3], p[a * 3 + 1], p[a * 3 + 2]), C = V(p[c * 3], p[c * 3 + 1], p[c * 3 + 2]), E = V(p[e * 3], p[e * 3 + 1], p[e * 3 + 2]), m = C.clone().sub(A).cross(E.clone().sub(A)), q = A.clone().add(C).add(E); m.dot(q) >= 0 ? idx.push(a, c, e) : idx.push(a, e, c); }, quad = (a, c, e, f) => { tri(a, c, e); tri(a, e, f); };
  const k = (s, a) => vid[[...s, a]];
  for (let a = 0; a < 3; a++) { const u = (a + 1) % 3, v = (a + 2) % 3; for (const s of [-1, 1]) { const c = (i, j) => { const q = [0, 0, 0]; q[a] = s; q[u] = i; q[v] = j; return q; }; quad(k(c(-1, -1), a), k(c(1, -1), a), k(c(1, 1), a), k(c(-1, 1), a)); }
    for (const s of [-1, 1]) for (const t of [-1, 1]) { const c = (l) => { const q = [0, 0, 0]; q[u] = s; q[v] = t; q[a] = l; return q; }; quad(k(c(-1), u), k(c(1), u), k(c(1), v), k(c(-1), v)); } }
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) for (const sz of [-1, 1]) tri(vid[[sx, sy, sz, 0]], vid[[sx, sy, sz, 1]], vid[[sx, sy, sz, 2]]);
  return { p, n, i: idx };
}
// A step or a plank: only the faces anyone can see. Front, worn front edge, top, back edge, two ends.
export function tread(w, h, d, b = 0.03, back = false) {
  const X = w / 2, Z = d / 2, p = [], n = [], idx = [], rows = [[0, -h, -Z, 0, -1], [0, -b, -Z, 0, -1], [0, 0, -Z + b, 1, 0], [0, 0, Z - (back ? b : 0), 1, 0]]; if (back) rows.push([0, -b, Z, 0, 1], [0, -h, Z, 0, 1]);
  for (const [, y, z, ny, nz] of rows) for (const s of [-1, 1]) { p.push(s * X, y, z); n.push(0, ny, nz); } for (let i = 0; i < rows.length - 1; i++) { const o = i * 2; idx.push(o, o + 2, o + 1, o + 1, o + 2, o + 3); }
  if (back) for (const s of [-1, 1]) { const o = p.length / 3; for (const [y, z] of [[0, -Z], [0, Z], [-h, Z], [-h, -Z]]) { p.push(s * X, y, z); n.push(s, 0, 0); } s > 0 ? idx.push(o, o + 1, o + 2, o, o + 2, o + 3) : idx.push(o, o + 2, o + 1, o, o + 3, o + 2); }
  return { p, n, i: idx };
}
// Tube along points. rad(t, angle) sets the thickness, so roots flare and branches taper.
export function sweep(pts, rad, sides = 8, cap = true) {
  const p = [], n = [], idx = [], T = V(0, 0, 0), N = V(1, 0, 0), B = V(0, 0, 0), L = pts.length; let up = V(0.13, 0.2, 1).normalize();
  for (let s = 0; s < L; s++) { T.copy(pts[Math.min(L - 1, s + 1)]).sub(pts[Math.max(0, s - 1)]).normalize(); if (s === 0 && Math.abs(T.dot(up)) > 0.9) up = V(1, 0.1, 0); N.crossVectors(up, T).normalize(); B.crossVectors(T, N); up.copy(B); // carried frame, no twisting
    for (let k = 0; k <= sides; k++) { const a = k / sides * Math.PI * 2, r = rad(s / (L - 1), a), c = Math.cos(a), q = Math.sin(a); p.push(pts[s].x + (N.x * c + B.x * q) * r, pts[s].y + (N.y * c + B.y * q) * r, pts[s].z + (N.z * c + B.z * q) * r); n.push(N.x * c + B.x * q, N.y * c + B.y * q, N.z * c + B.z * q); if (s < L - 1 && k < sides) { const o = s * (sides + 1) + k; idx.push(o, o + 1, o + sides + 1, o + 1, o + sides + 2, o + sides + 1); } } }
  if (cap) for (const s of [0, L - 1]) { const o = p.length / 3, d = s ? 1 : -1; T.copy(pts[s ? L - 1 : 1]).sub(pts[s ? L - 2 : 0]).normalize().multiplyScalar(d); const src = s * (sides + 1); for (let k = 0; k <= sides; k++) { p.push(p[(src + k) * 3], p[(src + k) * 3 + 1], p[(src + k) * 3 + 2]); n.push(T.x, T.y, T.z); } for (let k = 1; k < sides - 1; k++) d > 0 ? idx.push(o, o + k, o + k + 1) : idx.push(o, o + k + 1, o + k); }
  return { p, n, i: idx };
}
// Arc of a ring in the XY plane with a chamfered w (radial) by h (depth) section.
export function arc(R, w, h, a0, a1, segs = 24, b = 0.05) {
  const X = w / 2, Z = h / 2, p = [], n = [], idx = [], S = [[X, -Z + b, 1, 0], [X, Z - b, 1, 0], [X - b, Z, 0, 1], [-X + b, Z, 0, 1], [-X, Z - b, -1, 0], [-X, -Z + b, -1, 0], [-X + b, -Z, 0, -1], [X - b, -Z, 0, -1]];
  for (let s = 0; s <= segs; s++) { const a = a0 + (a1 - a0) * s / segs, c = Math.cos(a), q = Math.sin(a); for (const [x, z, nx, nz] of S) { p.push((R + x) * c, (R + x) * q, z); n.push(nx * c, nx * q, nz); } if (s < segs) for (let k = 0; k < 8; k++) { const o = s * 8, l = (k + 1) % 8; idx.push(o + k, o + 8 + k, o + 8 + l, o + k, o + 8 + l, o + l); } }
  if (Math.abs(a1 - a0) < 6.28) for (const e of [0, segs]) { const a = e ? a1 : a0, o = p.length / 3, d = e ? 1 : -1; for (let k = 0; k < 8; k++) { p.push(p[(e * 8 + k) * 3], p[(e * 8 + k) * 3 + 1], p[(e * 8 + k) * 3 + 2]); n.push(-Math.sin(a) * d, Math.cos(a) * d, 0); } for (let k = 1; k < 7; k++) d > 0 ? idx.push(o, o + k + 1, o + k) : idx.push(o, o + k, o + k + 1); }
  return { p, n, i: a1 > a0 ? idx : idx.reverse() };
}
// Turned shape: profile is [[radius, y], ...]. Repeat a point for a hard edge.
export function lathe(prof, sides = 20, flute = 0) {
  const p = [], n = [], idx = [], L = prof.length;
  for (let s = 0; s < L; s++) { const a = prof[Math.max(0, s - 1)], b = prof[Math.min(L - 1, s + 1)], ty = b[1] - a[1], tr = b[0] - a[0], l = Math.hypot(ty, tr) || 1; for (let k = 0; k <= sides; k++) { const q = k / sides * Math.PI * 2, f = flute ? 1 - flute * (k % 2) : 1; p.push(Math.cos(q) * prof[s][0] * f, prof[s][1], Math.sin(q) * prof[s][0] * f); n.push(Math.cos(q) * ty / l, -tr / l, Math.sin(q) * ty / l); if (s < L - 1 && k < sides) { const o = s * (sides + 1) + k; idx.push(o, o + sides + 1, o + 1, o + 1, o + sides + 1, o + sides + 2); } } }
  return { p, n, i: idx };
}
// Weathered boulder: a sphere cut by random planes, then roughened.
const ico = {};
export function rock(r, seed, detail = 2, cuts = 9) {
  const g = (ico[detail] ||= (() => { const q = new THREE.IcosahedronGeometry(1, detail), m = new Map(), P0 = q.attributes.position, pts = [], id = []; for (let i = 0; i < P0.count; i++) { const k = [P0.getX(i), P0.getY(i), P0.getZ(i)].map((v) => v.toFixed(3)).join(); if (!m.has(k)) { m.set(k, pts.length); pts.push(V(P0.getX(i), P0.getY(i), P0.getZ(i)).normalize()); } id.push(m.get(k)); } return { pts, id }; })());
  const planes = Array.from({ length: cuts }, () => ({ d: V(r() - 0.5, (r() - 0.5) * 1.2, r() - 0.5).normalize(), k: 0.56 + r() * 0.3 })), o = r() * 99, pts = g.pts.map((q) => { let s = 1; for (const c of planes) { const t = q.dot(c.d); if (t > 0) s = Math.min(s, c.k / t); } s *= 0.94 + 0.14 * noise(q.x * 3 + o, q.y * 3 + q.z * 2, 3); return q.clone().multiplyScalar(s * seed); }), nn = pts.map(() => V(0, 0, 0)), a = V(0, 0, 0), b = V(0, 0, 0);
  for (let i = 0; i < g.id.length; i += 3) { const [x, y, z] = [g.id[i], g.id[i + 1], g.id[i + 2]]; a.subVectors(pts[y], pts[x]).cross(b.subVectors(pts[z], pts[x])); nn[x].add(a); nn[y].add(a); nn[z].add(a); }
  return { p: pts.flatMap((v) => [v.x, v.y, v.z]), n: nn.flatMap((v) => { v.normalize(); return [v.x, v.y, v.z]; }), i: [...g.id] };
}

const STONE = P.stone, MR = new THREE.Color(P.moss.r / STONE.r, P.moss.g / STONE.g, P.moss.b / STONE.b);
export class Batch {
  constructor(F, matFor) { this.F = F; this.matFor = matFor; this.g = new Map(); this.stack = [new THREE.Matrix4()]; this.moss = 0.75; this.cell = 44; }
  push(x, y, z, ry = 0, rx = 0, rz = 0, s = 1) { this.stack.push(this.top().clone().multiply(new THREE.Matrix4().compose(V(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ')), V(s, s, s)))); return this; }
  pop() { this.stack.pop(); return this; }
  top() { return this.stack[this.stack.length - 1]; }
  // o: { tint, moss, flat } tint multiplies the material colour
  add(kind, m, x = 0, y = 0, z = 0, ry = 0, rx = 0, rz = 0, o = {}) {
    const M = this.top().clone().multiply(new THREE.Matrix4().compose(V(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ')), V(1, 1, 1))), e = M.elements, C = this.cell, k = this.land ? kind + '|land|' + this.land : kind + '|' + Math.floor(e[12] / C) + '|' + Math.floor(e[14] / C);
    if (!this.g.has(k)) this.g.set(k, { kind, land: !!this.land, p: [], n: [], c: [], u: [], i: [] }); const q = this.g.get(k), base = q.p.length / 3, v = V(0, 0, 0), w = V(0, 0, 0), N3 = new THREE.Matrix3().setFromMatrix4(M), t = o.tint ?? 1, moss = kind === 'stone' || kind === 'step' || kind === 'bone' ? (o.moss ?? this.moss) * (kind === 'step' ? 0.12 : 0.35) : 0, F = this.F, ao0 = o.ao ?? 1;
    for (let i = 0; i < m.p.length; i += 3) {
      v.set(m.p[i], m.p[i + 1], m.p[i + 2]).applyMatrix4(M); w.set(m.n[i], m.n[i + 1], m.n[i + 2]).applyMatrix3(N3).normalize(); q.p.push(v.x, v.y, v.z); q.n.push(w.x, w.y, w.z);
      const h = v.y - F.ground(v.x, v.z), g = Math.min(1, Math.max(0, h / 1.3)), ao = (0.52 + 0.48 * Math.sqrt(g)) * (0.86 + 0.14 * w.y) * ao0, no = noise(v.x * 0.9 + v.y * 0.7, v.z * 0.9 - v.y * 0.5, 5), tone = t * ao * (0.82 + 0.36 * noise(v.x * 0.35 + 9, v.z * 0.35 + v.y * 0.4, 8));
      let ms = moss * Math.min(1, Math.max(0, (w.y * 0.75 + (1 - g) * 0.7 + no * 1.1 - 1.0) * 2.4)); q.c.push(tone * (1 + (MR.r - 1) * ms), tone * (1 + (MR.g - 1) * ms), tone * (1 + (MR.b - 1) * ms));
      const ax = Math.abs(w.x), ay = Math.abs(w.y), az = Math.abs(w.z); if (o.uv) q.u.push(o.uv[i / 3 * 2], o.uv[i / 3 * 2 + 1]); else if (ay > ax && ay > az) q.u.push(v.x, v.z); else if (ax > az) q.u.push(v.z, v.y); else q.u.push(v.x, v.y);
    }
    for (const i of m.i) q.i.push(i + base); return this;
  }
  finish(root) {
    for (const q of this.g.values()) { const g = keep(new THREE.BufferGeometry()); g.setAttribute('position', new THREE.Float32BufferAttribute(q.p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(q.n, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(q.c, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(q.u, 2)); g.setIndex(q.i); g.userData.noLod = q.kind === 'step' || q.kind === 'plank'; const m = new THREE.Mesh(g, this.matFor(q.kind)); m.castShadow = q.kind !== 'seam' && q.kind !== 'step' && !(q.kind === 'brass' && this.cell > 90 && this.cell < 100); m.receiveShadow = true; m.name = 'ruin-' + q.kind; g.computeBoundingSphere(); if (!q.land) m.userData.reach = { stone: 135, step: 140, seam: 70, wood: 80, plank: 100, brass: 75, ceramic: 100, bark: 80 }[q.kind] || 90; root.add(m); }
    this.g.clear();
  }
}
export { V };
