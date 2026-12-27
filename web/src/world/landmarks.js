// One place per level that you walk through, not past: the fallen arm of the moon machine, the gallery behind the falls, the turning gate of rings.
import * as THREE from 'three';
import { noise, fbm, damp } from '../core/art.js';
import { Batch, V, arc, sweep, box, tread } from './kit.js';
import { ruins } from './ruins.js';
import { waterfall } from './life.js';
import { U, keep } from './shared.js';
const TAU = Math.PI * 2;

// Lantern Marsh. A hollow arm of the machine that held the moon, fallen across the water. Its ribs still stand; the shell has mostly gone.
export function fallenArm(ctx, k) {
  const { B, F, K } = ctx, r = K.r, R = K.R, len = (k.t1 - k.t0) * k.len + 2.6, mid = (k.t0 + k.t1) / 2, cx = k.a.x + k.dx * k.len * mid, cz = k.a.z + k.dz * k.len * mid, yaw = Math.atan2(k.dx, k.dz), ya = k.a.y, yb = k.b.y, W = k.w + 0.5, at = (z) => ya + (yb - ya) * (z / len + 0.5) + 0.06;
  F.decks.push({ x: cx, z: cz, hx: W, hz: len / 2, yaw, y0: ya + 0.06, y1: yb + 0.06 }); B.push(cx, 0, cz, yaw);
  const n = Math.round(len / 1.5); for (let i = 0; i < n; i++) { const z = (i + 0.5) * len / n - len / 2, d = len / n - 0.05; for (const s of [-1, 1]) { const w = W * 0.98; B.add('ceramic', tread(w, 0.16, d, 0.035, true), s * w / 2, at(z) + 0.005 + R(-0.012, 0.012), z, R(-0.012, 0.012), 0, R(-0.01, 0.01), { tint: R(0.85, 1.35) }); } if (i % 2 === 0) B.add('brass', box(W * 2.06, 0.05, 0.1, 0.015), 0, at(z - d / 2) + 0.012, z - d / 2 - 0.02); }
  for (const s of [-1, 1]) { const l = K.line(len, 0.2); B.push(s * (W - 0.3), at(0) + 0.03, 0, -Math.PI / 2, 0, 0); B.add('seam', l.m, 0, 0, 0, 0, -Math.PI / 2, 0, { uv: l.uv }); B.pop(); }
  // keel and ribs: heavy rings of ceramic with a brass lip, some snapped, each leaning a little further than the last
  B.add('ceramic', sweep([V(0, at(-len / 2) - 1.95, -len / 2 - 3), V(0, at(0) - 1.8, 0), V(0, at(len / 2) - 1.95, len / 2 + 3)], (t, a) => 1.0 + 0.55 * Math.abs(Math.cos(a)), 12), 0, 0, 0, 0, 0, 0, { tint: 0.8 });
  const ribs = Math.round(len / 3.1), RR = W + 1.25; for (let i = 0; i <= ribs; i++) { const z = -len / 2 + i * len / ribs, whole = r() < 0.62, a0 = -0.35, a1 = whole ? Math.PI + 0.35 : r() < 0.5 ? Math.PI * R(0.35, 0.62) : Math.PI + 0.35, a2 = !whole && a1 > 3 ? Math.PI * R(0.42, 0.6) : a0, y = at(z) + 1.15, lean = Math.sin(i * 1.3) * 0.05, seg = Math.max(6, Math.round((a1 - a2) * 6)); B.push(0, y, z, 0, lean, 0);
    B.add('ceramic', arc(RR, 0.42, 0.5, a2, a1, seg, 0.07), 0, 0, 0, 0, 0, 0, { tint: 1.1 }); B.add('brass', arc(RR - 0.24, 0.07, 0.3, a2, a1, seg, 0.02)); if (i % 2 === 0) { const q = K.strip(RR, 0.14, a2, a1, seg); for (const f of [-1, 1]) { B.push(0, 0, f * 0.262, f < 0 ? Math.PI : 0); if (f > 0) B.add('seam', q.m, 0, 0, 0, 0, 0, 0, { uv: q.uv }); B.pop(); } } B.pop(); }
  // what is left of the shell: long curved plates between ribs, and roots that found the gaps
  for (let i = 0; i < ribs; i++) for (let q = 0; q < 7; q++) { if (r() < (q === 0 || q === 6 ? 0.45 : 0.68)) continue; const a = 0.12 + q * 0.42, z = -len / 2 + (i + 0.5) * len / ribs, y = at(z) + 1.15; B.push(0, y, z); B.add('ceramic', arc(RR + 0.14, 0.09, len / ribs - 0.35, a, a + 0.38, 3, 0.02), 0, 0, 0, 0, 0, 0, { tint: R(0.8, 1.3) }); B.pop(); }
  for (let i = 0; i < 9; i++) { const z = R(-0.45, 0.45) * len, s = r() < 0.5 ? -1 : 1, a = R(0.5, 1.4), pts = []; for (let j = 0; j <= 6; j++) { const t = j / 6; pts.push(V(s * Math.cos(a) * RR + Math.sin(t * 5 + i) * 0.18, at(z) + 1.15 + Math.sin(a) * RR - t * t * R(1.2, 2.2), z + Math.cos(t * 4 + i) * 0.25)); } B.add('bark', sweep(pts, (t) => 0.055 * (1 - t * 0.7), 5), 0, 0, 0, 0, 0, 0, { tint: 1.2 }); }
  B.pop(); // the joints at either end: great wheels, half drowned, that you step through
  for (const [e, s] of [[-1, 1], [1, -1]]) { const z = e * (len / 2 + 0.3), x = cx + Math.sin(yaw) * z, zz = cz + Math.cos(yaw) * z; K.ring(x, zz, 5.4, { yaw, tilt: 0.06 * s, sink: 0, y: at(z * 0.98) + 1.5, w: 0.95, d: 1.0, solidAt: false }); }
}

// The Sunken Stair. The road slips under an overhang and runs behind falling water.
export function gallery(ctx, k, t0, t1, side) {
  const { F, K, root, game } = ctx, N = 26, M = 13, p = [], c = [], idx = [], lip = [], L = (t1 - t0) * k.len, w = k.w; const seed = k.key.length * 3.1;
  for (let i = 0; i <= N; i++) { const u = i / N, t = t0 + (t1 - t0) * u, q = F.along(k, t), e = F.along(k, Math.min(1, t + 0.01)), dx = e.x - q.x, dz = e.z - q.z, l = Math.hypot(dx, dz) || 1, nx = -dz / l * side, nz = dx / l * side, y = F.ground(q.x, q.z), open = Math.sin(u * Math.PI) ** 0.35, em = Math.min(1, Math.min(u, 1 - u) / 0.24), grow = 0.3 + 0.7 * em * em * (3 - 2 * em); // the shelf swells out of the cliff and sinks back into it
    for (let j = 0; j <= M; j++) { const v = j / M, a = Math.PI * (1.04 - v * 0.74 * grow), rx = w + 2.5, ry = 5.4 + 0.7 * open, n = (fbm(u * L * 0.32 + seed, v * 5, { seed: 41, octaves: 4 }) - 0.5) * 2.3 + (noise(u * L * 1.3, v * 11, 9) - 0.5) * 0.5; let X = Math.cos(a) * (rx + n * 0.7) - 0.3, Y = Math.sin(a) * (ry + n * 0.7) - 0.6; if (v > 0.9) Y -= grow * (v - 0.9) * 4 * (0.5 + n * 0.4); p.push(q.x + nx * X, y + Y, q.z + nz * X); const ao = 0.36 + 0.6 * v ** 1.6 + n * 0.09, g = Math.max(0, n * 0.35 + (j < 2 ? 0.3 : 0)); c.push(ao * (0.78 - g * 0.4), ao * (0.94 - g * 0.15), ao * (1.05 - g * 0.55)); if (j === M) lip.push({ x: q.x + nx * X, y: y + Y, z: q.z + nz * X, nx, nz, g: y }); if (i < N && j < M) { const o = i * (M + 1) + j; idx.push(o, o + 1, o + M + 1, o + 1, o + M + 2, o + M + 1); } } }
  // outer skin of the same rock, so it reads as a real shelf from outside
  const o0 = p.length / 3; for (let i = 0; i <= N; i++) for (let j = 0; j <= M; j++) { const o = (i * (M + 1) + j) * 3, q = F.along(k, t0 + (t1 - t0) * i / N), y = F.ground(q.x, q.z), dx = p[o] - q.x, dz = p[o + 2] - q.z, v = j / M, eq = Math.min(1, Math.min(i, N - i) / 5), f = 1.04 + 0.2 * eq + 0.32 * eq * noise(i * 0.5, j * 0.6, 17) * (1 - Math.max(0, v - 0.8) * 4.2); p.push(q.x + dx * f, y + (p[o + 1] - y) * (v > 0.95 ? 1.02 : f) + 0.35 * (1 - v), q.z + dz * f); const ao = 0.75 + 0.25 * v; c.push(ao, ao, ao); if (i < N && j < M) { const a = o0 + i * (M + 1) + j; idx.push(a, a + M + 1, a + 1, a + 1, a + M + 1, a + M + 2); } } for (const i of [0, N]) for (let j = 0; j < M; j++) { const a = i * (M + 1) + j, b = o0 + a; i ? idx.push(a, a + 1, b, a + 1, b + 1, b) : idx.push(a, b, a + 1, a + 1, b, b + 1); } for (let i = 0; i < N; i++) { const a = i * (M + 1) + M, b = o0 + a, d = M + 1; idx.push(a, b, a + d, b, b + d, a + d); }
  const g = keep(new THREE.BufferGeometry()); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.setIndex(idx); g.computeVertexNormals(); g.computeBoundingSphere(); const m = new THREE.Mesh(g, game.render.material('stone', { vertexColors: true, moss: 0.1, side: THREE.DoubleSide })); m.castShadow = m.receiveShadow = true; m.name = 'gallery'; m.userData.reach = 170; root.add(m);
  // three sheets of different width, overlapping, falling past the open side
  for (const [a, b, out, wd] of [[0.14, 0.4, 0.7, 0.24], [0.36, 0.7, 1.15, 0.32], [0.64, 0.9, 0.75, 0.22]]) { const q = lip[Math.round((a + b) / 2 * N)], e = lip[Math.min(N, Math.round((a + b) / 2 * N) + 2)], sx = e.x - q.x, sz = e.z - q.z, sl = Math.hypot(sx, sz) || 1, pts = []; for (let i = 0; i <= 20; i++) { const t = i / 20, f = out + t * 1.5, y = q.y + 0.35 - t * t * 17 - t * 1.6, x = q.x + q.nx * f, z = q.z + q.nz * f, gy = F.ground(x, z) + 0.1; pts.push(V(x, Math.max(y, gy), z)); if (y < gy) break; } waterfall(ctx, pts, V(sx / sl, 0, sz / sl), wd * L, pts[pts.length - 1].y < q.g - 4); }
  ctx.api.behindWater ||= []; const c0 = F.along(k, (t0 + t1) / 2); ctx.api.behindWater.push({ x: c0.x, z: c0.z, r: L * 0.45 });
}

// Hall of the Quiet Machine. Three upright rings on the way down. They sleep until all four rooms are awake, then turn against each other as you pass.
export function ringGate(ctx, k) {
  const { F, L, root } = ctx, bodies = []; [0.52, 0.62, 0.72].forEach((t, i) => { const q = F.along(k, t), g = new THREE.Group(), R = 6.5 - i * 0.12; g.position.set(q.x, F.ground(q.x, q.z) + 3.4, q.z); g.rotation.y = Math.atan2(k.dx, k.dz); const spin = new THREE.Group(), b = new Batch({ ground: () => -99, heightAt: () => -99 }, ctx.matFor); b.cell = 1e6; const kk = ruins({ F: b.F, L, colliders: [] }, b); kk.ring(0, 0, R, { y: 0, sink: 0, w: 0.9, d: 1.15, solidAt: false }); for (let j = 0; j < 8; j++) { const a = j / 8 * TAU; b.push(Math.cos(a) * (R - 0.62), Math.sin(a) * (R - 0.62), 0, 0, 0, a); b.add('brass', box(0.5, 0.34, 0.5, 0.07)); b.pop(); } b.finish(spin); g.add(spin); g.traverse((o) => { o.userData.moves = true; }); root.add(g); bodies.push(spin); });
  let v = 0; ctx.live.push({ update(dt) { v = damp(v, U.uWake.value > 0.98 ? 0.5 : U.uWake.value * 0.05, 0.6, dt); bodies.forEach((b, i) => { b.rotation.z += v * dt * (i % 2 ? -1 : 1) * (1 + i * 0.3); }); } });
}

// The waterfall over a crag: two sheets that leave the lip apart and meet in the pool, with wet boulders at the foot.
export function crags(ctx) {
  const { F, K, L } = ctx; for (const c of L.crags || []) { const s = Math.sin(c.yaw), q = Math.cos(c.yaw);
    for (const [v, w] of [[-1.5, 2.3], [1.3, 3.1]]) { const pts = []; let last = 1e9; for (let i = 0; i <= 34; i++) { const u = -4.5 + i * 0.32, x = c.x + s * u + q * v * (1 - i * 0.012), z = c.z + q * u - s * v * (1 - i * 0.012), y = Math.min(last - 0.012, Math.max(L.water + 0.08, F.ground(x, z) + 0.24)); last = y; pts.push(V(x, y, z)); if (y <= L.water + 0.1) break; } waterfall(ctx, pts, V(q, 0, -s), w); }
    for (let i = 0; i < 15; i++) { const a = K.r() * 6.283, d = 4.4 + K.r() * 3, x = c.x + s * 6.4 + Math.cos(a) * d, z = c.z + q * 6.4 + Math.sin(a) * d; K.rock(x, z, 0.4 + K.r() * 0.9); }
  }
}
