// Vael's body: a brass machine, a coat of moon-pale fur over it, and a broken moon held in the antlers. About 6 m at the shoulder.
// Two skinned meshes share one skeleton. The fur can burn away in patches to show the brass (skin.js, uGone).
import * as THREE from 'three';
import { PALETTE as P, rng } from '../../core/art.js';
import { rigger, instance, join, levels } from '../kit/rigger.js';
import { skin } from '../kit/skin.js';
import { animator } from '../kit/animator.js';
const brass = [0.42, 1, 0], seam = [0.4, 0, 0.36], bone = [0.6, 0, 0.14], fur = [0.95, 0, 0];
const LEGS = [['hl', -1, -2.05], ['hr', 1, -2.05], ['fl', -1, 1.5], ['fr', 1, 1.5]];
function skeleton(R) {
  R.bone('root', null, 0, 0, 0); R.bone('pelvis', 'root', 0, 5.2, -2.0); R.bone('spine', 'pelvis', 0, 5.3, -0.5); R.bone('chest', 'spine', 0, 5.3, 1.1); R.bone('neck1', 'chest', 0, 6.0, 2.1); R.bone('neck2', 'neck1', 0, 7.2, 3.0); R.bone('head', 'neck2', 0, 8.45, 3.6); R.bone('jaw', 'head', 0, 8.15, 3.95);
  R.bone('earl', 'head', -0.38, 8.75, 3.5); R.bone('earr', 'head', 0.38, 8.75, 3.5); R.bone('moon', 'head', 0, 11.2, 3.0); R.bone('ringa', 'moon', 0, 11.2, 3.0); R.bone('ringb', 'moon', 0, 11.2, 3.0); for (let i = 0; i < 3; i++) R.bone('tail' + i, i ? 'tail' + (i - 1) : 'pelvis', 0, 5.6 - i * 0.45, -3.0 - i * 0.28); R.bone('beard', 'neck2', 0, 6.7, 3.2); R.bone('beard2', 'beard', 0, 5.8, 3.35);
  for (const [n, s, z] of LEGS) { const h = n[0] === 'h', x = s * 0.72; R.bone(n + '1', h ? 'pelvis' : 'chest', x, h ? 4.9 : 4.6, z); R.bone(n + '2', n + '1', x, h ? 3.15 : 2.75, h ? z + 0.55 : z - 0.12); R.bone(n + '3', n + '2', x, h ? 1.5 : 1.15, h ? z - 0.5 : z + 0.02); }
}
const spinePts = (k) => [[0, 5.45, -3.05, 0.42 * k, 'pelvis', 0.5 * k], [0, 5.35, -2.35, 0.86 * k, 'pelvis', 0.98 * k], [0, 5.25, -1.3, 0.84 * k, 'pelvis', 0.94 * k], [0, 5.15, -0.2, 0.86 * k, 'spine', 1.02 * k], [0, 5.1, 0.9, 0.98 * k, 'chest', 1.28 * k], [0, 5.35, 1.8, 0.88 * k, 'chest', 1.22 * k], [0, 6.0, 2.45, 0.62 * k, 'neck1', 0.88 * k], [0, 7.0, 2.98, 0.45 * k, 'neck2', 0.6 * k], [0, 8.0, 3.38, 0.36 * k, 'neck2', 0.44 * k], [0, 8.5, 3.62, 0.34 * k, 'head', 0.36 * k]];
const legPts = (n, s, z, k) => { const h = n[0] === 'h', x = s * 0.72; return h ? [[x * 0.72, 5.2, z - 0.05, 0.5 * k, n + '1', 0.86 * k], [x * 1.08, 4.2, z + 0.22, 0.4 * k, n + '1', 0.62 * k], [x, 3.15, z + 0.55, 0.23 * k, n + '2', 0.28 * k], [x, 2.35, z + 0.0, 0.17 * k, n + '2', 0.21 * k], [x, 1.5, z - 0.5, 0.145 * k, n + '3', 0.19 * k], [x, 0.9, z - 0.36, 0.11 * k, n + '3', 0.12 * k], [x, 0.42, z - 0.24, 0.13 * k, n + '3', 0.14 * k]] : [[x * 0.8, 4.95, z, 0.4 * k, n + '1', 0.7 * k], [x * 1.05, 3.8, z - 0.08, 0.29 * k, n + '1', 0.42 * k], [x, 2.75, z - 0.12, 0.2 * k, n + '2', 0.24 * k], [x, 1.9, z - 0.04, 0.145 * k, n + '2', 0.17 * k], [x, 1.15, z + 0.02, 0.135 * k, n + '3', 0.15 * k], [x, 0.45, z + 0.12, 0.125 * k, n + '3', 0.13 * k]]; };

function machine(q) {
  const R = rigger(q), r = rng(31); skeleton(R);
  R.tube(spinePts(0.86), { sides: 16, sub: 3, col: P.brass, col2: P.brass, m: brass, ridge: 0.022, ridges: 14 });
  for (let i = 0; i < 9; i++) { const f = i / 8, z = -2.5 + f * 4.1, y = 5.32 - Math.sin(f * 3) * 0.12, w = 0.77 + Math.sin(f * 3.1) * 0.12; R.ring([0, y, z], w * 0.93, 0.05, z > 0.4 ? 'chest' : z > -1 ? 'spine' : 'pelvis', { ry: 0.09, n: 30, col: i % 2 ? P.ceramic : P.brass, m: i % 2 ? seam : brass }); }
  for (const [n, s, z] of LEGS) {
    const h = n[0] === 'h', x = s * 0.72, pts = legPts(n, s, z, 0.8); R.tube(pts, { sides: 12, sub: 4, col: P.brass, col2: P.ceramic, m: brass, up: [0, 0, 1], ridge: 0.03, ridges: 6 }); const fz = h ? z - 0.24 : z + 0.12;
    for (const s2 of [-1, 1]) R.tube([[x + s2 * 0.09, 0.42, fz, 0.13, n + '3'], [x + s2 * 0.12, 0.2, fz + 0.1, 0.155, n + '3', 0.2], [x + s2 * 0.12, 0.02, fz + 0.17, 0.17, n + '3', 0.26]], { sides: 9, col: P.ceramic, col2: P.stoneDark, m: [0.4, 0, 0.12], up: [0, 0, 1] });
    for (const [jx, jy, jz, q, bn] of [[x, h ? 3.15 : 2.75, h ? z + 0.55 : z - 0.12, 0.27, n + '2'], [x, h ? 1.5 : 1.15, h ? z - 0.5 : z + 0.02, 0.19, n + '3']]) { R.ring([jx, jy, jz], q, 0.05, bn, { rot: [0, Math.PI / 2, 0], n: 20, ry: 0.07, col: P.brass, m: brass }); R.ring([jx + s * 0.1, jy, jz], q * 0.55, 0.026, bn, { rot: [0, Math.PI / 2, 0], n: 14, m: [0.4, 0, 1] }); }
  }
  // Skull: long, fine and slightly wrong.
  R.tube([[0, 8.5, 3.45, 0.32, 'head', 0.34], [0, 8.6, 3.75, 0.34, 'head', 0.33], [0, 8.42, 4.2, 0.24, 'head', 0.25], [0, 8.15, 4.7, 0.165, 'head', 0.17], [0, 7.95, 5.1, 0.15, 'head', 0.135], [0, 7.88, 5.24, 0.08, 'head', 0.08]], { sides: 14, sub: 4, col: P.bone, col2: P.bone, m: bone }); R.tube([[0, 8.2, 3.9, 0.17, 'jaw', 0.11], [0, 7.98, 4.45, 0.12, 'jaw', 0.075], [0, 7.8, 4.98, 0.08, 'jaw', 0.05]], { sides: 9, col: P.bone, col2: P.stoneDark, m: bone });
  for (const s of [-1, 1]) {
    R.blob([s * 0.27, 8.6, 3.98], [0.05, 0.08, 0.115], 'head', { m: [0.3, 0, 1], nu: 12, nv: 8 }); R.ring([s * 0.275, 8.6, 3.98], 0.12, 0.028, 'head', { rot: [0, Math.PI / 2 - s * 0.25, 0], n: 18, col: P.ceramic, m: [0.5, 0, 0] }); R.spike([s * 0.26, 8.74, 3.9], [s * 0.36, 8.86, 4.3], 0.07, 'head', { col: P.bone, m: bone });
    // Antlers: one long beam curling out and up, with tines that would cradle a moon.
    const beam = (t) => [s * (0.24 + 2.75 * Math.sin(t * 2.15) * (1 - t * 0.22)), 8.85 + t * 4.3 - Math.sin(t * 3.1) * 0.35, 3.55 - 1.25 * Math.sin(t * 2.6) + t * 0.5]; const main = []; for (let i = 0; i <= 9; i++) { const t = i / 9; main.push([...beam(t), 0.185 * (1 - t) ** 0.8 + 0.025, 'head']); } R.tube(main, { sides: 9, sub: 3, col: P.bone, col2: P.bark, m: [0.6, 0, 0.24], noise: 0.18, ridge: 0.06 });
    for (const [t, dx, dy, dz, w] of [[0.08, 0.35, 0.25, 1.15, 0.1], [0.24, 0.7, 0.75, 0.75, 0.105], [0.42, 0.85, 0.95, 0.05, 0.1], [0.42, -0.62, 1.0, 0.35, 0.085], [0.6, 0.75, 1.0, -0.25, 0.09], [0.66, -0.75, 0.72, 0.2, 0.08], [0.82, 0.55, 0.85, 0.25, 0.07], [0.84, -0.5, 0.65, -0.3, 0.06]]) { const a = beam(t), b = [a[0] + s * dx, a[1] + dy, a[2] + dz]; R.spike(a, b, w, 'head', { sides: 8, sub: 4, col: P.bone, col2: P.bark, m: [0.6, 0, 0.22], bend: [s * dx * 0.16, -0.14, dz * 0.12], noise: 0.12 }); if (w > 0.085) R.spike([(a[0] + b[0] * 1.2) / 2.2, (a[1] + b[1] * 1.2) / 2.2 - 0.08, (a[2] + b[2] * 1.2) / 2.2], [b[0] - s * 0.35, b[1] + 0.12, b[2] + 0.35], w * 0.5, 'head', { col: P.bone, m: [0.6, 0, 0.2] }); }
    for (let i = 0; i < 5; i++) { const a = beam(0.2 + i * 0.13); R.sheet(3, 6, (u, v) => [a[0] + (u - 0.5) * 0.13 * (1 - v * 0.6) + Math.sin(v * 5 + i) * 0.05, a[1] - 0.05 - v * (0.6 + (i * 37 % 10) * 0.09), a[2] + Math.cos(v * 4 + i) * 0.04], { bone: 'head', col: P.moss, col2: P.leaf, m: fur, thick: 0.02 }); }
  }
  // The broken moon.
  const M = [0, 11.2, 3.0], cut = (p) => p.x * 0.5 + p.y * 0.33 + p.z * 0.8;
const pits = Array.from({ length: 16 }, () => { const a = r() * 6.283, y = r() * 1.8 - 0.9, k = Math.sqrt(1 - y * y); return [Math.sin(a) * k, y, Math.cos(a) * k, 0.12 + r() * r() * 0.3]; });
  R.blob(M, [0.94, 0.94, 0.94], 'moon', { nu: 52, nv: 34, col: P.bone, col2: P.ceramic, m: [0.85, 0, 0.16], noise: 0.05, warp: (p) => {
    let dent = 0; for (const [x, y, z, w] of pits) { const d = Math.hypot(p.x - x, p.y - y, p.z - z) / w; dent += d < 1 ? -(1 - d * d) * w * 0.32 : d < 1.35 ? (1.35 - d) * w * 0.14 : 0; } const q = cut(p) + Math.sin(p.x * 9 + p.y * 13) * 0.05 + Math.sin(p.z * 17) * 0.03; const sea = Math.sin(p.x * 3.1 + 1) * Math.sin(p.y * 2.7 + p.z * 2.2) * 0.35; p.multiplyScalar((1 + dent * 1.5) * (q > 0.34 ? 0.5 / Math.max(0.5, q + 0.12) : 1)); return Math.max(0, Math.min(1, 0.62 + dent * 7 + sea)); } });
  R.blob([M[0] + 0.12, M[1] + 0.08, M[2] + 0.2], [0.4, 0.4, 0.4], 'moon', { nu: 14, nv: 9, m: [0.4, 0, 1] }); for (let i = 0; i < 4; i++) R.ring(M, 0.9 - i * 0.03, 0.03, 'moon', { rot: [0.2, 0.55 + i * 0.34, 0.4], ry: 0.05, n: 18, from: -0.7, to: 1.1 + (i % 2) * 0.35, col: i % 2 ? P.ceramic : P.brass, m: i % 2 ? [0.4, 0, 0] : brass }); // ribs across the wound
  for (let i = 0; i < 5; i++) { const a = r() * 1.1, b = 0.85 + r() * 0.55; R.blob([M[0] + Math.cos(a) * b, M[1] + 0.35 + r() * 0.55, M[2] + 0.2 + r() * 0.5], [0.09 + r() * 0.11, 0.08 + r() * 0.08, 0.1], 'moon', { nu: 7, nv: 5, col: P.bone, col2: P.stone, m: [0.6, 0, 0.3], noise: 0.35, seed: i }); }
  R.ring(M, 1.3, 0.05, 'ringa', { ry: 0.11, n: 44, from: 0.3, to: 5.5, col: P.brass, m: brass }); R.ring(M, 1.44, 0.028, 'ringa', { n: 40, from: 0.9, to: 4.4, m: [0.4, 0, 1] }); for (let i = 0; i < 12; i++) { const a = 0.5 + i * 0.43; R.spike([Math.cos(a) * 1.3, M[1] + Math.sin(a) * 1.3, M[2]], [Math.cos(a) * 1.58, M[1] + Math.sin(a) * 1.58, M[2]], 0.055, 'ringa', { col: P.brass, m: brass, sub: 1 }); } R.ring(M, 1.14, 0.036, 'ringb', { rot: [1.25, 0, 0], ry: 0.075, n: 38, from: 0, to: 4.9, col: P.ceramic, m: seam });
  return R;
}
function coat(q) {
  const R = rigger(q), r = rng(5); skeleton(R); const c = { col: P.bone, col2: P.stone, m: fur };
  R.tube(spinePts(1), { sides: 18, sub: 3, ...c, noise: 0.05 }); for (const [n, s, z] of LEGS) R.tube(legPts(n, s, z, 1.02).slice(0, 5), { sides: 13, sub: 3, ...c, up: [0, 0, 1], noise: 0.06 });
  const smooth = R.count();
  let odd = 0; const tuft = (a, d, w, bn, o = {}) => R.spike(a, [a[0] + d[0], a[1] + d[1], a[2] + d[2]], w, bn, { ...c, sides: 4, sub: 2, bend: [d[0] * 0.22, Math.abs(d[1]) * 0.12, d[2] * 0.1], small: odd++ % 3 !== 0, ...o });
  // Mane, breast, spine, elbows and hocks: big clumps that give the outline its softness.
  const S = spinePts(1); for (let i = 0; i < 230; i++) { const f = 5 + r() * 3.5, k = Math.min(8, Math.floor(f)), t = f - k, a = S[k], b = S[k + 1] || a, an = r() * 6.283, rx = a[3] + (b[3] - a[3]) * t, ry = a[5] + (b[5] - a[5]) * t, x = Math.sin(an) * rx * 0.94, y = a[1] + (b[1] - a[1]) * t + Math.cos(an) * ry * 0.55, z = a[2] + (b[2] - a[2]) * t + Math.cos(an) * ry * -0.7, L = 0.7 + r() * 0.75; tuft([x, y, z], [x * 0.35 + Math.sin(an) * 0.12, -L * 0.9, -0.22 + (z > a[2] ? 0.35 : -0.2)], 0.09 + r() * 0.08, a[4]); }
  for (let i = 0; i < 26; i++) { const f = i / 25, z = 1.9 - f * 4.7, y = 6.38 - Math.sin(f * 3) * 0.24 - f * 0.1; tuft([(r() - 0.5) * 0.24, y, z], [(r() - 0.5) * 0.3, 0.34 - f * 0.16, -0.75], 0.17, z > 0.3 ? 'chest' : z > -1.1 ? 'spine' : 'pelvis', { col: P.stone, col2: P.bone }); }
  for (let i = 0; i < 22; i++) { const v = r(); tuft([(r() - 0.5) * 0.7, 7.0 - v * 1.9, 3.15 - v * 0.55 + r() * 0.2], [(r() - 0.5) * 0.3, -1.25 - r() * 0.5, 0.16], 0.17, v < 0.5 ? 'beard' : 'beard2'); }
  for (const [n, s, z] of LEGS) { const h = n[0] === 'h', x = s * 0.72; for (let i = 0; i < 9; i++) { const y = (h ? 3.6 : 3.7) - i * 0.17; tuft([x + (r() - 0.5) * 0.3, y, z - (h ? -0.02 : 0.28)], [(r() - 0.5) * 0.15, -0.6, -0.35], 0.12, y > (h ? 3.15 : 2.75) ? n + '1' : n + '2'); } for (let i = 0; i < 9; i++) { const a = i * 0.7, fz = h ? z - 0.36 : z + 0.1; tuft([x + Math.sin(a) * 0.09, 0.85, fz + Math.cos(a) * 0.09], [Math.sin(a) * 0.2, -0.55, Math.cos(a) * 0.2], 0.1, n + '3'); } }
  for (let i = 0; i < 34; i++) { const k = i % 3, a = r() * 6.283; tuft([Math.sin(a) * 0.14, 5.6 - k * 0.42, -3.0 - k * 0.24], [Math.sin(a) * 0.35, -0.95, -0.45 + Math.cos(a) * 0.2], 0.16, 'tail' + k); }
  for (const s of [-1, 1]) { const e = s < 0 ? 'earl' : 'earr'; R.sheet(5, 7, (u, v) => [s * (0.32 + v * 0.85), 8.72 + Math.sin(v * 2.6) * 0.16 + (u - 0.5) * 0.34 * Math.sin(0.35 + v * 2.5), 3.45 - v * 0.18 - Math.sin(u * 3.14) * 0.09], { bone: e, ...c, thick: 0.03 }); for (let i = 0; i < 5; i++) tuft([s * 0.2, 8.72, 3.42 + i * 0.05], [s * 0.35, 0.05, -0.4], 0.09, 'head'); }
  return { R, smooth };
}
// Copies the smooth part of the coat outward in layers. The shader cuts each layer into strands.
function shells(R, smooth, layers = 5, len = 0.2) {
  const g = R.geometry(), n = g.attributes.position.count, src = g.index.array, out = new THREE.BufferGeometry(), total = layers + 1, a = g.attributes; const grow = (arr, size, T) => { const o = new T(n * total * size); for (let i = 0; i < total; i++) o.set(arr, i * n * size); return o; };
  for (const [k, size, T] of [['normal', 3, Float32Array], ['color', 3, Float32Array], ['aMat', 3, Float32Array], ['aRest', 3, Float32Array], ['skinIndex', 4, Uint8Array], ['skinWeight', 4, Float32Array]]) out.setAttribute(k, new THREE.BufferAttribute(grow(a[k].array, size, T), size));
  const p = grow(a.position.array, 3, Float32Array), sh = new Float32Array(n * total), N = a.normal.array; for (let L = 1; L < total; L++) { const h = L / layers, d = h * len; for (let i = 0; i < n; i++) { const j = (L * n + i) * 3; p[j] += N[i * 3] * d; p[j + 1] += N[i * 3 + 1] * d - h * h * len * 0.75; p[j + 2] += N[i * 3 + 2] * d - h * h * len * 0.6; sh[L * n + i] = h; } }
  out.setAttribute('position', new THREE.BufferAttribute(p, 3)); out.setAttribute('aShell', new THREE.BufferAttribute(sh, 1)); const idx = [], m = smooth * 3; for (let L = 1; L < total; L++) for (let i = 0; i < m; i++) idx.push(src[i] + L * n); out.setIndex(idx); out.boundingSphere = g.boundingSphere.clone(); g.dispose(); return out;
}
let blue = null;
export function blueprint() {
  if (blue) return blue; const M = machine(0.66), C = coat(0.68), hair = shells(C.R, C.smooth, 4); hair.userData.noLod = true; blue = { machine: { geometry: join(M.geometry(), machine(0.28).geometry()), bones: M.bones, at: M.at, near: 30 }, coat: hair, thin: join(C.R.geometry(), coat(0.28).R.geometry()) }; return blue;
}
export function disposeBlueprint() { if (!blue) return; blue.machine.geometry.dispose(); blue.coat.dispose(); blue.thin.dispose(); blue = null; }
export function createBody(ghost = false, noReflect = null) {
  const B = blueprint(), o = ghost ? { glow: P.moon, core: P.foam, gain: 1.3, moss: 0, mud: 0, bump: 0.03, scale: 0.5, rim: P.moon, rimGain: 0.75, near: 8 } : { glow: P.moon, core: P.foam, gain: 2, moss: 0.45, mud: 0.9, bump: 0.05, scale: 0.55, rimGain: 0.2, near: 5.5 };
  const inner = skin(o), coatMat = skin({ ...o, fur: true, moss: ghost ? 0 : 0.5, bump: 0.04 }); const m = instance(B.machine, inner), outer = new THREE.SkinnedMesh(B.thin, coatMat); outer.bind(m.mesh.skeleton, m.mesh.bindMatrix); levels(outer, ghost ? 0 : 30); outer.userData.lead = m.mesh; if (ghost) m.mesh.userData.near = 0; outer.castShadow = false; outer.receiveShadow = !ghost; m.mesh.castShadow = !ghost; m.mesh.add(outer); const sphere = new THREE.Sphere(new THREE.Vector3(0, 6, 1), 12); if (!ghost) { const hair = new THREE.SkinnedMesh(B.coat, coatMat); hair.bind(m.mesh.skeleton, m.mesh.bindMatrix); hair.receiveShadow = true; hair.boundingSphere = sphere; noReflect?.(hair); m.mesh.add(hair); outer.userData.hair = hair; }
  outer.boundingSphere = m.mesh.boundingSphere = sphere;
  return { mesh: m.mesh, outer, inner, coatMat, anim: animator(m), dispose() { inner.dispose(); coatMat.dispose(); m.mesh.skeleton.dispose(); m.mesh.removeFromParent(); } };
}
