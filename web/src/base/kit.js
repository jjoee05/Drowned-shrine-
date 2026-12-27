// Shapes for the shrine and its buildings. Everything is a loft (a bevelled outline pulled along a curve) or a worn rock, so nothing has a hard edge.
// A model is a list of pieces { kind, geo, at }. bake() joins pieces that share a surface, so a whole building is a few draw calls.
import * as THREE from 'three';
import { rng, noise, PALETTE, MAGIC, GLOW } from '../core/art.js';
const T = new THREE.Vector3(), N = new THREE.Vector3(), B = new THREE.Vector3(), Q = new THREE.Quaternion(), A = new THREE.Vector3(), C = new THREE.Vector3();
export const TAU = Math.PI * 2;
const LITE = { sides: 0.72, seg: 0.48, ring: 0.52 }; // how finely curves are cut. Everything is drawn at least four times, so this is the main dial for cost.
export const circle = (n, r = 1, rz = r) => Array.from({ length: n }, (_, i) => [Math.cos(i / n * TAU) * r, Math.sin(i / n * TAU) * rz]);
export const thin = (w, d) => [[0, -d / 2], [w / 2, 0], [0, d / 2], [-w / 2, 0]]; // for seams and wires: four sides are plenty
export const slab = (w, d, b = 0.05) => { const x = w / 2, y = d / 2; return [[x, -y + b], [x, y - b], [x - b, y], [-x + b, y], [-x, y - b], [-x, -y + b], [-x + b, -y], [x - b, -y]]; };

// stops: [{ p: [x,y,z], s: scale or [su,sv], tw: twist }]. up is the direction the outline's second axis starts from.
export function loft(stops, section, { cap = true, closed = false, up = [0, 0, 1] } = {}) {
  const m = stops.length, n = section.length, pos = [], idx = []; N.set(...up);
  for (let i = 0; i < m; i++) {
    const a = stops[closed ? (i - 1 + m) % m : Math.max(0, i - 1)].p, b = stops[closed ? (i + 1) % m : Math.min(m - 1, i + 1)].p, s = stops[i], su = s.s?.[0] ?? s.s ?? 1, sv = s.s?.[1] ?? s.s ?? 1;
    A.copy(T); T.set(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalize(); if (i && A.dot(T) < 0.99999) { Q.setFromUnitVectors(A, T); N.applyQuaternion(Q); }
    N.addScaledVector(T, -N.dot(T)); if (N.lengthSq() < 1e-6) { N.set(1, 0, 0).addScaledVector(T, -T.x); } N.normalize(); B.crossVectors(N, T).normalize(); const c = Math.cos(s.tw || 0), q = Math.sin(s.tw || 0);
    for (const [u0, v0] of section) { const u = (u0 * c - v0 * q) * su, v = (u0 * q + v0 * c) * sv; pos.push(s.p[0] + B.x * u + N.x * v, s.p[1] + B.y * u + N.y * v, s.p[2] + B.z * u + N.z * v); }
  }
  for (let i = 0; i < (closed ? m : m - 1); i++) for (let j = 0; j < n; j++) { const a = i * n + j, b = i * n + (j + 1) % n, c = ((i + 1) % m) * n + j, d = ((i + 1) % m) * n + (j + 1) % n; idx.push(a, b, c, b, d, c); }
  if (cap && !closed) for (const [e, f] of [[0, 1], [m - 1, 0]]) { const k = pos.length / 3; pos.push(...stops[e].p); for (let j = 0; j < n; j++) { const a = e * n + j, b = e * n + (j + 1) % n; f ? idx.push(k, b, a) : idx.push(k, a, b); } }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); fixWinding(g); g.computeVertexNormals(); return g;
}
// Lofts can come out inside out depending on their direction: measure the volume and flip if it is negative.
function fixWinding(g) { const p = g.attributes.position.array, i = g.index.array; let v = 0; for (let k = 0; k < i.length; k += 3) { const a = i[k] * 3, b = i[k + 1] * 3, c = i[k + 2] * 3; v += p[a] * (p[b + 1] * p[c + 2] - p[b + 2] * p[c + 1]) + p[a + 1] * (p[b + 2] * p[c] - p[b] * p[c + 2]) + p[a + 2] * (p[b] * p[c + 1] - p[b + 1] * p[c]); } if (v < 0) for (let k = 0; k < i.length; k += 3) { const t = i[k]; i[k] = i[k + 1]; i[k + 1] = t; } }
// Wear: pushes every point a little by noise read at its own position, so joined faces stay joined.
export function wear(g, amount = 0.03, freq = 2.3, seed = 1) { const p = g.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i); p.setXYZ(i, x + (noise(y * freq + 5, z * freq + 9, seed) - 0.5) * 2 * amount, y + (noise(x * freq + 3, z * freq + 7, seed + 1) - 0.5) * amount, z + (noise(x * freq + 11, y * freq + 2, seed + 2) - 0.5) * 2 * amount); } g.computeVertexNormals(); return g; }
// An upright bevelled block. taper is the size of the top against the bottom.
export function block(w, h, d, { bevel = 0.05, taper = 1, lean = [0, 0], seed = 1, worn = 0.025, tw = 0 } = {}) {
  const k = (y) => 1 + (taper - 1) * y, at = (y, i) => { const s = k(y); return { p: [lean[0] * y, y * h, lean[1] * y], s: [s * (1 - i * 2 * bevel / w), s * (1 - i * 2 * bevel / d)], tw: tw * y }; }, e = bevel / h;
  return wear(loft(tw || h > 2 ? [at(0, 1), at(e, 0), at(0.5, 0), at(1 - e, 0), at(1, 1)] : [at(0, 1), at(e, 0), at(1 - e, 0), at(1, 1)], slab(w, d, Math.min(bevel, w * 0.2, d * 0.2))), worn, 1.7, seed);
}
// A tapering curve: roots, horns, crooks, ribs. radius is a number or a function of 0..1.
export function sweep(points, radius, { sides = 7, seg = 14, flat = 1, worn = 0, seed = 1, section, tw = 0 } = {}) {
  if (!section) sides = Math.max(4, Math.round(sides * LITE.sides)); seg = Math.max(2, Math.round(seg * LITE.seg));
  const c = new THREE.CatmullRomCurve3(points.map((p) => new THREE.Vector3(...p))), r = typeof radius === 'function' ? radius : () => radius;
  const g = loft(Array.from({ length: seg + 1 }, (_, i) => { const t = i / seg, q = c.getPoint(t), k = r(t); return { p: [q.x, q.y, q.z], s: [k, k * flat], tw: tw * t }; }), section || circle(sides)); return worn ? wear(g, worn, 3, seed) : g;
}
export const taper = (a, b, p = 1) => (t) => a + (b - a) * t ** p;
// Part of a ring standing upright, like a broken gate. from and len in turns, 0 at the right, going up.
export function arc(R, w, d, { from = 0, len = 1, seg = 40, bevel = 0.06, worn = 0.03, seed = 1, ends = 1 } = {}) {
  const full = len >= 0.999, n = Math.max(3, Math.ceil(seg * LITE.ring * len)), at = (i) => { const a = (from + len * i / n) * TAU, e = full ? 1 : Math.min(1, 0.55 * ends + Math.min(i, n - i) * 0.3 + (1 - ends)); return { p: [Math.cos(a) * R, Math.sin(a) * R, 0], s: [1, e < 1 ? 0.8 + 0.2 * e : 1] }; };
  return wear(loft(Array.from({ length: full ? n : n + 1 }, (_, i) => at(i)), w < 0.13 ? circle(w < 0.05 ? 3 : 4, w * 0.62, w * 0.62) : slab(d, w, bevel), { closed: full, up: [Math.cos(from * TAU), Math.sin(from * TAU), 0] }), worn, 1.6, seed);
}
export const spun = (profile, sides = 18, worn = 0.02, seed = 1) => wear(loft(profile.map(([r, y]) => ({ p: [0, y, 0], s: Math.max(0.001, r) })), circle(Math.max(5, Math.round(sides * 0.62))), { cap: true }), worn, 2, seed); // a turned shape. Only for profiles that always rise.
// A turned shape that may fold back on itself, for bowls and bells.
export function turned(profile, sides = 20) { const g = new THREE.LatheGeometry(profile.map(([r, y]) => new THREE.Vector2(Math.max(0.001, r), y)), Math.max(6, Math.round(sides * 0.6))), o = weld(g); fixWinding(o); o.computeVertexNormals(); return o; }
export function weld(g) { const p = g.attributes.position, map = new Map(), pos = [], to = []; for (let i = 0; i < p.count; i++) { const k = p.getX(i).toFixed(4) + p.getY(i).toFixed(4) + p.getZ(i).toFixed(4); if (!map.has(k)) { map.set(k, pos.length / 3); pos.push(p.getX(i), p.getY(i), p.getZ(i)); } to.push(map.get(k)); } const src = g.index ? [...g.index.array] : [...Array(p.count).keys()], idx = []; for (let i = 0; i < src.length; i += 3) { const a = to[src[i]], b = to[src[i + 1]], c = to[src[i + 2]]; if (a !== b && b !== c && a !== c) idx.push(a, b, c); } const o = new THREE.BufferGeometry(); o.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); o.setIndex(idx); o.computeVertexNormals(); return o; }
export function rock(r = 1, seed = 1, squash = 0.7, detail = 1) { detail = r < 0.44 ? 0 : 1; const g = weld(new THREE.IcosahedronGeometry(r, detail)), p = g.attributes.position; for (let i = 0; i < p.count; i++) { C.fromBufferAttribute(p, i).normalize(); const k = 0.72 + noise(C.x * 1.7 + 9, C.y * 1.7 + C.z * 2.1 + 9, seed) * 0.55; p.setXYZ(i, C.x * r * k, C.y * r * k * squash, C.z * r * k); } g.computeVertexNormals(); return g; }
// A cut crystal, pointed at both ends, with flat faces.
export function gem(h, r, seed = 1, waist = 0.4, sides = 6) { const k = rng(seed), ring = (y, s) => Array.from({ length: sides }, (_, i) => { const a = (i + k() * 0.35) / sides * TAU; return [Math.cos(a) * r * s, y, Math.sin(a) * r * s]; }), a = ring(h * (waist - 0.08), 1), b = ring(h * (waist + 0.16), 0.86), v = [], tri = (p, q, s) => v.push(...p, ...q, ...s); for (let i = 0; i < sides; i++) { const j = (i + 1) % sides; tri([0, 0, 0], a[i], a[j]); tri(a[i], b[i], a[j]); tri(a[j], b[i], b[j]); tri(b[i], [0, h, 0], b[j]); } const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.computeVertexNormals(); return g; }
// Leaves: folded blades around a point. Not a ball of anything.
export function leaves(n, spread, size, seed = 1, droop = 0.3) {
  const k = rng(seed), v = []; for (let i = 0; i < n; i++) { const a = k() * TAU, e = k() * 1.5 - 0.35, d = spread * Math.cbrt(k()), x = Math.cos(a) * Math.cos(e) * d, y = Math.sin(e) * d, z = Math.sin(a) * Math.cos(e) * d, l = size * (0.7 + k() * 0.6), w = l * 0.3, yaw = a + (k() - 0.5) * 1.4, up = 0.5 - droop + (k() - 0.5) * 0.8, dx = Math.cos(yaw) * Math.cos(up), dy = Math.sin(up), dz = Math.sin(yaw) * Math.cos(up), sx = -Math.sin(yaw) * w, sz = Math.cos(yaw) * w;
    const base = [x, y, z], tip = [x + dx * l, y + dy * l - l * 0.18, z + dz * l], mid = [x + dx * l * 0.45, y + dy * l * 0.45, z + dz * l * 0.45], L = [mid[0] + sx, mid[1] + w * 0.45, mid[2] + sz], R = [mid[0] - sx, mid[1] + w * 0.45, mid[2] - sz]; v.push(...base, ...L, ...tip, ...base, ...tip, ...R); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.computeVertexNormals(); return g;
}
export const move = (g, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, s = 1) => { const m = new THREE.Matrix4().compose(new THREE.Vector3(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ')), Array.isArray(s) ? new THREE.Vector3(...s) : new THREE.Vector3(s, s, s)); return g.applyMatrix4(m); };

// Names a model may use, and the seven real surfaces they become. A number or colour tints that surface. Glows carry their own colour and strength.
const lit = (c, k) => [c.r * k, c.g * k, c.b * k];
const REAL = {
  pale: ['stone', 1.14], dark: ['stone', 0.62], carved: ['stone', 1], ceramic: ['stone', [0.36, 0.42, 0.47]], earth: ['stone', [0.5, 0.36, 0.24]], slab: ['stone', 0.95], slabDark: ['stone', 0.74], wood: ['bark', 1.5], blossom: ['bone', 1.05], golden: ['leaf', [2.6, 1.5, 0.5]], glass: ['ice', 1.1], pool: ['ice', 0.7],
  seam: ['glow', lit(PALETTE.safe, GLOW.seam)], heart: ['glow', lit(PALETTE.safe, GLOW.magic)], warm: ['glow', lit(PALETTE.sun, GLOW.seam)], storm: ['glow', lit(MAGIC.stormbinder.edge, GLOW.magic)], spirit: ['glow', lit(MAGIC.bonesinger.edge, GLOW.seam)], omen: ['glow', lit(PALETTE.danger, GLOW.magic)],
};
// Joins pieces by surface: { stone: geometry, brass: geometry, ... }. Colour carries soft shade: darker near the ground and under things.
export function bake(pieces, { shade = 0.6, only = null } = {}) {
  const by = {}, out = {}; for (const p of pieces) { const [k, tint] = REAL[p.kind] || [p.kind, 1]; p.geo.userData.tint = tint; (by[k] ||= []).push(p.geo); }
  for (const kind in by) {
    let nv = 0, ni = 0; for (const g of by[kind]) { nv += g.attributes.position.count; ni += g.index ? g.index.count : g.attributes.position.count; } const P = new Float32Array(nv * 3), R = new Float32Array(nv * 3), K = new Float32Array(nv * 3).fill(1), I = nv > 65535 ? new Uint32Array(ni) : new Uint16Array(ni); let v = 0, k = 0;
    for (const g of by[kind]) { const p = g.attributes.position, n = p.count, tint = g.userData.tint; P.set(p.array.subarray(0, n * 3), v * 3); R.set(g.attributes.normal.array.subarray(0, n * 3), v * 3); for (let i = 0; i < n; i++) { const y = p.getY(i), a = 1 - shade * Math.exp(-Math.max(0, y) * 2.6) * 0.75 - (g.attributes.normal.getY(i) < -0.3 ? 0.18 : 0); const q = (v + i) * 3; if (kind === 'glow') { K[q] = tint[0]; K[q + 1] = tint[1]; K[q + 2] = tint[2]; } else for (let j = 0; j < 3; j++) K[q + j] = a * (tint[j] ?? tint); } if (g.index) for (let i = 0; i < g.index.count; i++) I[k++] = g.index.array[i] + v; else for (let i = 0; i < n; i++) I[k++] = i + v; v += n; g.dispose(); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.BufferAttribute(R, 3)); g.setAttribute('color', new THREE.BufferAttribute(K, 3)); g.setIndex(new THREE.BufferAttribute(I, 1)); g.computeBoundingSphere(); out[kind] = g;
  }
  return out;
}
export const triangles = (baked) => Object.values(baked).reduce((s, g) => s + g.index.count / 3, 0);
