// Ground textures, painted in code once and kept for the whole session. Each layer tiles.
import * as THREE from 'three';
import { fbm, noise, rng, PALETTE } from '../core/art.js';
let N = 512, cache = null, job = null;
const cells = (seed, n) => { const r = rng(seed); return Array.from({ length: n * n }, () => [r(), r(), r()]); };
function worley(pts, n, x, y) { let a = 9, b = 9, id = 0; const xi = Math.floor(x), yi = Math.floor(y); for (let j = -1; j < 2; j++) for (let i = -1; i < 2; i++) { const k = ((yi + j + n) % n) * n + ((xi + i + n) % n), p = pts[k], dx = xi + i + p[0] - x, dy = yi + j + p[1] - y, d = dx * dx + dy * dy; if (d < a) { b = a; a = d; id = p[2]; } else if (d < b) b = d; } return [Math.sqrt(a), Math.sqrt(b), id]; }
const st = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
// Returns [height 0..1, tone 0..1, hue shift 0..1]
const LAYERS = [
  () => { // 0 grass turf: thousands of short strokes
    const h = new Float32Array(N * N), t = new Float32Array(N * N), r = rng(5);
    for (let k = 0; k < 15000; k++) { let x = r() * N, y = r() * N; const a = r() * 6.28, l = 8 + r() * 20, c = r(), bend = (r() - 0.5) * 0.12, z = k / 15000; let q = a; for (let s = 0; s < l; s++) { x += Math.cos(q); y += Math.sin(q); q += bend; for (let w = 0; w < 2; w++) { const o = ((Math.floor(y) + N * 4) % N) * N + ((Math.floor(x) + w + N * 4) % N); h[o] = 0.25 + 0.6 * z * Math.sin((s / l) * 2.6 + 0.4); t[o] = 0.3 + 0.55 * c * (0.5 + 0.5 * s / l) + 0.15 * z; } } }
    return (i, o, u, v) => [h[o], t[o], fbm(u * 4, v * 4, { seed: 3, wrap: 4, octaves: 4 })];
  },
  () => { const p = cells(8, 22), q = cells(9, 9); return (i, o, u, v) => { // 1 earth with pebbles
    const a = worley(p, 22, u * 22, v * 22), b = worley(q, 9, u * 9 + 0.2 * noise(u * 24, v * 24, 1, 24), v * 9), n = fbm(u * 8, v * 8, { seed: 4, wrap: 8, octaves: 6 }), on = a[2] > 0.72 ? st(0.42, 0.2, a[0]) : 0, bg = b[2] > 0.75 ? st(0.36, 0.16, b[0]) : 0, s = Math.max(on * 0.7, bg);
    return [0.25 + n * 0.4 + s * 0.4, 0.2 + n * 0.45 + s * (0.25 + 0.2 * a[2]), s * 0.8]; }; },
  () => { const big = cells(12, 6), sm2 = cells(13, 15); return (i, o, u, v) => { // 2 rock: broken blocks, wider than tall, every face tilted its own way
    const wx = fbm(u * 4, v * 4, { seed: 7, wrap: 4, octaves: 5 }) - 0.5, wy = fbm(u * 4, v * 4, { seed: 17, wrap: 4, octaves: 5 }) - 0.5, face = (pts, n, sx, x, y) => { let a = 9, b = 9, k = 0, dx0 = 0, dy0 = 0; const xi = Math.floor(x), yi = Math.floor(y); for (let q = -1; q < 2; q++) for (let e = -2; e < 3; e++) { const c = ((yi + q + n) % n) * n + ((xi + e + n * 2) % n), P = pts[c], dx = xi + e + P[0] - x, dy = yi + q + P[1] - y, d = Math.abs(dx) * 0.62 * sx + Math.abs(dy) + 0.25 * Math.hypot(dx * sx, dy); if (d < a) { b = a; a = d; k = c; dx0 = dx; dy0 = dy; } else if (d < b) b = d; } const P = pts[k]; return [b - a, P[2], dx0 * (P[0] - 0.5) * 1.5 + dy0 * (P[1] - 0.35) * 1.1]; };
    const A = face(big, 6, 0.62, u * 6 + wx * 1.0, v * 6 + wy * 0.7), B = face(sm2, 15, 0.7, u * 15 + wx * 1.4, v * 15 + wy * 1.1), n = fbm(u * 20, v * 20, { seed: 6, wrap: 20, octaves: 5 }), jt = st(0, 0.09, A[0]), jb = st(0, 0.12, B[0]);
    const h = Math.min(1, Math.max(0, 0.42 + A[2] * 0.62 + (A[1] - 0.5) * 0.26 + B[2] * 0.2 * jt + (n - 0.5) * 0.2)) * (0.4 + 0.6 * jt) * (0.8 + 0.2 * jb); return [h, 0.2 + 0.34 * n + 0.24 * A[1] + 0.1 * B[1] + 0.12 * jt, fbm(u * 3, v * 3, { seed: 8, wrap: 3 })]; }; },
  () => { const p = cells(21, 26), c = cells(22, 7); return (i, o, u, v) => { // 3 moss cushions
    const wx = noise(u * 16, v * 16, 2, 16) * 0.5, a = worley(p, 26, u * 26 + wx, v * 26 + wx), b = worley(c, 7, u * 7 + wx, v * 7), n = fbm(u * 32, v * 32, { seed: 9, wrap: 32, octaves: 4 }), h = (1 - b[0]) * 0.5 + (1 - a[0]) * 0.3 + n * 0.25; return [h, 0.15 + h * 0.65 + n * 0.15, b[2]]; }; },
  () => { const p = cells(31, 6), c = cells(33, 20); return (i, o, u, v) => { // 4 old flagstones: every one a different size, chipped, joints full of moss. Slot 3 is the slab's own number
    const wx = fbm(u * 6, v * 6, { seed: 41, wrap: 6, octaves: 4 }) - 0.5, wy = fbm(u * 6, v * 6, { seed: 42, wrap: 6, octaves: 4 }) - 0.5, a = worley(p, 6, u * 6 + wx * 0.55, v * 6 + wy * 0.55), b = worley(c, 20, u * 20 + wx, v * 20 + wy), id = a[2], n = fbm(u * 16, v * 16, { seed: 43, wrap: 16, octaves: 5 }), gap = a[1] - a[0], g = st(0.03, 0.13 + n * 0.05, gap), chip = b[2] > 0.82 ? st(0.3, 0.1, b[0]) * st(0.4, 0.15, gap) : 0;
    return [(0.42 + 0.3 * id + n * 0.2) * g * (1 - chip * 0.45), 0.24 + id * 0.36 + n * 0.32 - chip * 0.12, 1 - g, id]; }; },
  () => (i, o, u, v) => { // 5 machine floor: hexagonal plates with an inner groove, worn at the rims
    const S = 6, X = u * S, Y = v * S * 2 / 1.7320508 * 0.8660254 * 1, r = 1.1547005, q = [X, Y * r]; let best = 9, id = 0; for (let b = -1; b < 2; b++) for (let a = -1; a < 2; a++) { const yy = Math.round(Y) + b, xx = Math.round(X - (((yy % 2) + 2) % 2) * 0.5) + a, cx = xx + (((yy % 2) + 2) % 2) * 0.5, dx = Math.abs(X - cx), dy = Math.abs(Y - yy) * 0.8660254, d = Math.max(dx, dx * 0.5 + dy * 0.8660254); if (d < best) { best = d; id = noise(((xx % S) + S) % S * 3.7, ((yy % 6) + 6) % 6 * 5.3, 9); } }
    const n = fbm(u * 24, v * 24, { seed: 47, wrap: 24, octaves: 4 }), g = st(0.5, 0.455, best), groove = st(0.022, 0.0, Math.abs(best - 0.33)) * (id > 0.45 ? 1 : 0); return [(0.55 + 0.22 * id + n * 0.12) * g - groove * 0.2, 0.28 + id * 0.36 + n * 0.28 - groove * 0.15, 1 - g, id]; },
];
// Paints every layer at size n, one row at a time, so it can be spread over many frames.
function* paint(n) {
  const D = LAYERS.length, k = n / 512, col = new Uint8Array(n * n * 4 * D), nor = new Uint8Array(n * n * 4 * D);
  for (let L = 0; L < D; L++) {
    N = n; const f = LAYERS[L](); yield; const hh = new Float32Array(n * n), base = L * n * n * 4;
    for (let j = 0; j < n; j++) { N = n; for (let i = 0; i < n; i++) { const o = j * n + i, r = f(i, o, i / n, j / n); hh[o] = r[0]; col[base + o * 4] = r[1] * 255; col[base + o * 4 + 1] = r[2] * 255; col[base + o * 4 + 2] = r[0] * 255; col[base + o * 4 + 3] = r[3] === undefined ? 255 : r[3] * 255; } yield; }
    const S = [2.2, 3.2, 5, 3, 5, 4][L] * k, g = (i, j) => hh[((j + n) % n) * n + ((i + n) % n)], A = Math.max(1, Math.round(6 * k));
    for (let j = 0; j < n; j++) { for (let i = 0; i < n; i++) { const o = base + (j * n + i) * 4, h = g(i, j), dx = (g(i + 1, j) - g(i - 1, j)) * S, dy = (g(i, j + 1) - g(i, j - 1)) * S; nor[o] = Math.min(255, Math.max(0, 128 - dx * 127)); nor[o + 1] = Math.min(255, Math.max(0, 128 - dy * 127)); const ao = Math.max(0, g(i + A, j) - h) + Math.max(0, g(i - A, j) - h) + Math.max(0, g(i, j + A) - h) + Math.max(0, g(i, j - A) - h); nor[o + 2] = 255 * Math.max(0.25, 1 - ao * 0.75); nor[o + 3] = 255; } yield; }
  }
  return { n, col, nor };
}
const run = (g) => { let r; do r = g.next(); while (!r.done); return r.value; };
function fill(t, d, n) { t.dispose(); t.image = { data: d, width: n, height: n, depth: LAYERS.length }; t.needsUpdate = true; }
// quick: a small set first, so the title appears sooner. refineTextures() then sharpens it a few milliseconds at a time.
export function groundTextures(quick = false) {
  if (cache) { if (!quick) finishTextures(); return cache; }
  const q = run(paint(quick ? 128 : 512)), make = (d) => { const t = new THREE.DataArrayTexture(d, q.n, q.n, LAYERS.length); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = 4; t.needsUpdate = true; return t; };
  cache = { col: make(q.col), nor: make(q.nor) }; if (quick) job = paint(512); return cache;
}
const swap = (v) => { fill(cache.col, v.col, v.n); fill(cache.nor, v.nor, v.n); job = null; };
export function refineTextures(ms = 4) { if (!job) return; const end = performance.now() + ms; do { const r = job.next(); if (r.done) return swap(r.value); } while (performance.now() < end); }
export function finishTextures() { if (job) swap(run(job)); }
// One small tiling noise texture for water, mist and wind.
let nz = null;
export function noiseTexture() {
  if (nz) return nz; const S = 256, d = new Uint8Array(S * S * 4), h = [0, 1].map((k) => { const a = new Float32Array(S * S); for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) a[j * S + i] = fbm(i / S * 8, j / S * 8, { seed: 60 + k, wrap: 8, octaves: 5 }); return a; });
  for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) { const o = j * S + i, g = (x, y) => h[0][((y + S) % S) * S + ((x + S) % S)]; d[o * 4] = 128 + (g(i + 1, j) - g(i - 1, j)) * 1500; d[o * 4 + 1] = 128 + (g(i, j + 1) - g(i, j - 1)) * 1500; d[o * 4 + 2] = Math.min(255, Math.max(0, (h[0][o] - 0.2) * 425)); d[o * 4 + 3] = Math.min(255, Math.max(0, (h[1][o] - 0.2) * 425)); }
  nz = new THREE.DataTexture(d, S, S); nz.wrapS = nz.wrapT = THREE.RepeatWrapping; nz.magFilter = THREE.LinearFilter; nz.minFilter = THREE.LinearMipmapLinearFilter; nz.generateMipmaps = true; nz.needsUpdate = true; return nz;
}
export const swatch = (c) => c.clone();
export { PALETTE };
