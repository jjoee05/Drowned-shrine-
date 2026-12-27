// Trees grown branch by branch, with cards of drawn leaves. Each cell of the map uses one variant per species, instanced.
import * as THREE from 'three';
import { PALETTE as P, rng } from '../core/art.js';
import { sweep, V } from './kit.js';
import { U, WIND_GLSL, patch, keep } from './shared.js';
const TAU = Math.PI * 2; let atlas = null;
// 4 cells: broad leaf spray, willow strand, fern frond, pine spray. White-ish, tinted by vertex colour.
function leafAtlas() {
  if (atlas) return atlas; const S = 512, c = document.createElement('canvas'); c.width = c.height = S; const g = c.getContext('2d'), r = rng(77);
  const leaf = (x, y, a, l, w, v) => { g.save(); g.translate(x, y); g.rotate(a); const q = g.createLinearGradient(0, -w, 0, w); q.addColorStop(0, `rgb(${v},${v},${v * 0.92})`); q.addColorStop(0.5, `rgb(${v * 0.72},${v * 0.75},${v * 0.66})`); q.addColorStop(1, `rgb(${v * 0.9},${v * 0.92},${v * 0.8})`); g.fillStyle = q; g.beginPath(); g.moveTo(0, 0); g.quadraticCurveTo(l * 0.4, -w, l, 0); g.quadraticCurveTo(l * 0.4, w, 0, 0); g.fill(); g.restore(); };
  const twig = (pts, w) => { g.strokeStyle = 'rgb(96,82,66)'; g.lineWidth = w; g.lineCap = 'round'; g.beginPath(); g.moveTo(...pts[0]); for (const p of pts.slice(1)) g.lineTo(...p); g.stroke(); };
  g.save(); g.beginPath(); g.rect(2, 2, 252, 252); g.clip(); for (let k = 0; k < 9; k++) { const a = -Math.PI / 2 + (k - 4) * 0.36, l = 88 + r() * 34, pts = []; for (let i = 0; i <= 6; i++) pts.push([128 + Math.cos(a + i * 0.03) * l * i / 6, 214 + Math.sin(a + i * 0.03) * l * 1.5 * i / 6]); twig(pts, 2.5); for (let i = 1; i <= 6; i++) for (const s of [-1, 1]) leaf(...pts[i], a + s * (0.6 + r() * 0.5), 27 + r() * 14, 8 + r() * 4, 165 + r() * 90); leaf(...pts[6], a, 32, 10, 235); } g.restore();
  for (let k = 0; k < 13; k++) { const x = 268 + k * 18.4 + r() * 7, L = (0.58 + 0.42 * r()) * (1 - Math.abs(k - 6) * 0.045), n = Math.round(23 * L), pts = [], ph = r() * 6; for (let i = 0; i <= n; i++) pts.push([x + Math.sin(i * 0.33 + ph) * 5 + (x - 382) * -0.0035 * i, 3 + i * 10.6]); twig(pts, 1.6); for (let i = 0; i < n; i++) { const t = i / n, m = 1 - t * 0.42; for (const s of [-1, 1]) if (r() < 0.93 - t * 0.25) leaf(...pts[i], Math.PI / 2 + s * (0.42 + r() * 0.4), (22 + r() * 10) * m, (4.8 + r() * 1.8) * m, (135 + r() * 80) * (0.82 + 0.3 * t)); } leaf(...pts[n], Math.PI / 2, 15, 2.6, 225); }
  { const pts = []; for (let i = 0; i <= 20; i++) pts.push([128, 506 - i * 12]); twig(pts, 4); for (let i = 1; i < 20; i++) { const l = 100 * Math.sin(Math.PI * (0.12 + 0.86 * (1 - i / 20) ** 0.8)); for (const s of [-1, 1]) { const a = -Math.PI / 2 + s * 1.12; for (let j = 0; j < 7; j++) leaf(128 + Math.cos(a) * l * j / 7, pts[i][1] + Math.sin(a) * l * j / 7, a + (j % 2 ? 0.55 : -0.55), l * 0.2 + 5, 4, 150 + r() * 80); leaf(128, pts[i][1], a, l, 4.5, 190); } } }
  g.save(); g.beginPath(); g.rect(258, 258, 252, 252); g.clip(); for (let k = 0; k < 8; k++) { const a = -Math.PI / 2 + (k - 3.5) * 0.4; const pts = []; for (let i = 0; i <= 12; i++) pts.push([384 + Math.cos(a) * i * 10, 480 + Math.sin(a) * i * 17]); twig(pts, 3); for (let i = 1; i <= 12; i++) for (let j = -5; j <= 5; j++) leaf(pts[i][0] + r() * 6 - 3, pts[i][1] + r() * 8 - 4, a + j * 0.25 + r() * 0.1, 24 + r() * 10, 2, 150 + r() * 100); } g.restore();
  g.fillStyle = 'rgb(225,225,215)'; g.fillRect(2, 226, 28, 28); // solid patch for stems
  // bleed colour under transparent pixels so mipmaps do not darken
  const d = g.getImageData(0, 0, S, S), q = d.data; for (let i = 0; i < q.length; i += 4) if (q[i + 3] < 8) { q[i] = q[i + 1] = 190; q[i + 2] = 170; } atlas = new THREE.DataTexture(new Uint8Array(q.buffer), S, S); atlas.colorSpace = THREE.SRGBColorSpace; atlas.flipY = false; atlas.magFilter = THREE.LinearFilter; atlas.minFilter = THREE.LinearMipmapLinearFilter; atlas.generateMipmaps = true; atlas.anisotropy = 4; atlas.needsUpdate = true; return atlas;
}
const CELL = { broad: [0, 0], strand: [0.5, 0], fern: [0, 0.5], pine: [0.5, 0.5] };

export function leafMaterial(sway = 0.16) {
  const mk = (m) => patch(m, 'leaf3' + sway, (s) => { s.vertexShader = s.vertexShader.replace('#include <common>', `#include <common>\nattribute float sway; varying float vNear; ${WIND_GLSL}`).replace('#include <project_vertex>', `#include <project_vertex>
 { vec4 wq = vec4(transformed, 1.0);
 #ifdef USE_INSTANCING
 wq = instanceMatrix * wq;
 #endif
 vec3 w = windAt((modelMatrix * wq).xyz, sway * ${sway.toFixed(3)}); mvPosition.xyz += (viewMatrix * vec4(w, 0.0)).xyz; gl_Position = projectionMatrix * mvPosition; vNear = length(mvPosition.xyz); }`); s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying float vNear;'); if (s.fragmentShader.includes('#include <lights_fragment_end>')) s.fragmentShader = s.fragmentShader.replace('#include <alphatest_fragment>', '{ vec2 lt = fwidth(vMapUv) * 512.0; diffuseColor.a *= 1.0 + max(0.0, log2(max(lt.x, lt.y))) * 0.36; }\n#include <alphatest_fragment>\n{ float dn = fract(52.9829189 * fract(dot(floor(gl_FragCoord.xy), vec2(0.06711056, 0.00583715)))); if (smoothstep(1.6, 5.2, vNear) < dn) discard; }'); // leaves right in front of the lens dissolve
    if (s.fragmentShader.includes('#include <lights_fragment_end>')) s.fragmentShader = s.fragmentShader.replace('#include <normal_fragment_begin>', 'vec3 normal = normalize(vNormal); vec3 nonPerturbedNormal = normal;').replace('#include <lights_fragment_end>', `#include <lights_fragment_end>
 #if NUM_DIR_LIGHTS > 0
 float bk = pow(max(dot(-geometryViewDir, directionalLights[0].direction), 0.0), 2.0); reflectedLight.directDiffuse += diffuseColor.rgb * vec3(1.05, 1.0, 0.6) * directionalLights[0].color * (0.05 + bk * 0.3);
 #endif`); }, { uTime: U.uTime, uWind: U.uWind });
  const map = leafAtlas(); return { mat: keep(mk(new THREE.MeshStandardMaterial({ map, alphaTest: 0.42, side: THREE.DoubleSide, vertexColors: true, roughness: 0.8 }))), depth: keep(mk(new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, map, alphaTest: 0.42, side: THREE.DoubleSide }))) };
}
class Leaves {
  constructor() { this.p = []; this.n = []; this.u = []; this.c = []; this.s = []; this.i = []; }
  // card from a point along dir (length l, width w), normals bent away from the crown centre
  card(kind, at, dir, side, l, w0, col, crown, sw0, sw1, bend = 0, taper = 0) {
    const [u0, v0] = CELL[kind], o = this.p.length / 3, segs = bend ? 3 : 1, d = dir.clone(), q = at.clone(); for (let k = 0; k <= segs; k++) { const t = k / segs, sh = (kind === 'strand' ? 0.5 + 0.62 * t : 0.62 + 0.5 * t), w = w0 * (1 - taper * t); for (const s of [-1, 1]) { const x = q.clone().addScaledVector(side, s * w / 2); this.p.push(x.x, x.y, x.z); const n = x.clone().sub(crown).normalize(); n.y += 0.35; n.normalize(); this.n.push(n.x, n.y, n.z); const v = kind === 'strand' ? t : 1 - t; this.u.push(u0 + 0.004 + (s + 1) / 2 * 0.492, v0 + 0.004 + v * 0.492); this.c.push(col.r * sh, col.g * sh, col.b * sh); this.s.push(sw0 + (sw1 - sw0) * t); } d.y -= bend / segs; d.normalize(); q.addScaledVector(d, l / segs); if (k < segs) { const e = o + k * 2; this.i.push(e, e + 1, e + 2, e + 1, e + 3, e + 2); } }
  }
  // bare wood drawn with the leaf material, so a distant tree is one draw call
  stem(m, c) { const o = this.p.length / 3; for (let i = 0; i < m.p.length; i++) { this.p.push(m.p[i]); this.n.push(m.n[i]); } for (let i = 0; i < m.p.length / 3; i++) { this.u.push(0.031, 0.469); this.c.push(c.r * 1.3, c.g * 1.3, c.b * 1.3); this.s.push(0); } for (const i of m.i) this.i.push(i + o); }
  geo() { const g = keep(new THREE.BufferGeometry()); g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(this.n, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(this.u, 2)); g.setAttribute('color', new THREE.Float32BufferAttribute(this.c, 3)); g.setAttribute('sway', new THREE.Float32BufferAttribute(this.s, 1)); g.setIndex(this.i); return g; }
}
export const toGeo = (parts, tint = 1) => { const p = [], n = [], u = [], c = [], i = []; for (const m of parts) { const b = p.length / 3; p.push(...m.p); n.push(...m.n); for (let k = 0; k < m.p.length; k += 3) { u.push(Math.atan2(m.n[k + 2], m.n[k]) * 0.5, m.p[k + 1]); const a = tint * (0.55 + 0.45 * Math.min(1, m.p[k + 1] / 1.5 + 0.2)); c.push(a, a, a); } for (const q of m.i) i.push(q + b); } const g = keep(new THREE.BufferGeometry()); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(n, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(u, 2)); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.setIndex(i); return g; };

const G = (a, b, t) => a.clone().lerp(b, t);
export const SPECIES = {
  poplar: { h: 13.5, rad: 0.3, kids: [16, 0], len: [0.17, 0], up: 1.5, leaf: 'broad', card: 1.7, per: 4, cols: [P.gold, G(P.gold, P.grass, 0.45), G(P.grass, P.gold, 0.3)], gnarl: 0.05 },
  maple: { h: 6.6, rad: 0.5, kids: [8, 4], len: [0.82, 0.42], up: 0.16, leaf: 'broad', card: 2.3, per: 5, cols: [G(P.gold, P.danger, 0.28), G(P.gold, P.danger, 0.12), P.gold], gnarl: 0.3 },
  birch: { h: 11, rad: 0.2, kids: [9, 2], len: [0.3, 0.6], up: 0.75, leaf: 'broad', card: 1.45, per: 4, cols: [G(P.grass, P.gold, 0.25), P.grass, G(P.leaf, P.grass, 0.7)], gnarl: 0.13 },
  oak: { h: 9, rad: 0.42, kids: [6, 4], len: [0.55, 0.5], up: 0.35, leaf: 'broad', card: 2.1, per: 5, cols: [G(P.leaf, P.grass, 0.4), P.grass, G(P.grass, P.gold, 0.35)], gnarl: 0.24 },
  gold: { h: 10, rad: 0.4, kids: [6, 4], len: [0.5, 0.5], up: 0.42, leaf: 'broad', card: 2.0, per: 5, cols: [P.gold, G(P.gold, P.grass, 0.35), G(P.gold, P.danger, 0.12)], gnarl: 0.2 },
  willow: { h: 9.5, rad: 0.5, kids: [7, 3], len: [0.62, 0.42], up: 0.25, leaf: 'strand', card: 3.8, per: 6, cols: [G(P.grass, P.gold, 0.25), P.grass, G(P.leaf, P.grass, 0.5)], gnarl: 0.3 },
  pine: { h: 13, rad: 0.36, kids: [15, 0], len: [0.34, 0], up: -0.06, leaf: 'pine', card: 1.75, per: 6, cols: [P.leaf, G(P.leaf, P.grass, 0.3), G(P.leaf, P.moss, 0.6)], gnarl: 0.07 },
  dead: { h: 8, rad: 0.34, kids: [6, 4], len: [0.55, 0.5], up: 0.3, leaf: null, per: 0, gnarl: 0.42 },
  hero: { h: 27, rad: 2.3, kids: [11, 5, 2], len: [0.72, 0.5, 0.45], up: 0.3, leaf: 'strand', card: 6.8, per: 5, cols: [G(P.gold, P.grass, 0.45), G(P.grass, P.gold, 0.3), P.grass], gnarl: 0.32, sides: 16 },
};
export function growTree(kind, seed) {
  const S = SPECIES[kind], stub = [], far = new Leaves(), r = rng(seed * 131 + 7), R = (a, b) => a + (b - a) * r(), wood = [], lv = new Leaves(), tips = [], crown = V(0, S.h * (S.leaf === 'strand' ? 0.8 : 0.66), 0);
  function limb(at, dir, len, rad, depth) {
    const n = depth === 0 ? (kind === 'hero' ? 12 : 6) : depth === 1 ? (kind === 'hero' ? 5 : 3) : 2, pts = [at.clone()], d = dir.clone(), q = at.clone(); for (let i = 1; i <= n; i++) { d.x += R(-S.gnarl, S.gnarl); d.z += R(-S.gnarl, S.gnarl); d.y += depth ? S.up * 0.22 : 0.12; d.normalize(); q.addScaledVector(d, len / n); pts.push(q.clone()); }
    const flare = depth === 0; wood.push(sweep(pts, (t, a) => rad * (1 - t * (flare ? 0.72 : 0.85)) * (flare ? 1 + Math.exp(-t * 14) * (0.75 + 0.4 * Math.sin(a * 5 + seed)) : 1), flare ? S.sides || 8 : depth === 1 ? (kind === 'hero' ? 7 : 4) : 3, false)); if (depth < 2) stub.push(sweep(depth ? [pts[0], pts[n]] : [pts[0], pts[n >> 1], pts[n]], (t) => rad * (1 - t * 0.75), depth ? 3 : 5, false));
    const kids = S.kids[depth] || 0; if (kids) { const a0 = r() * TAU; for (let i = 0; i < kids; i++) { const t = kind === 'pine' ? 0.2 + 0.78 * i / kids : R(depth ? 0.35 : 0.42, 0.97), f = t * n, k = Math.min(n - 1, f | 0), p = pts[k].clone().lerp(pts[k + 1], f - k), a = a0 + i * 2.4 + R(-0.3, 0.3), nd = V(Math.cos(a), depth ? R(0, 0.5) : S.up + R(-0.1, 0.35), Math.sin(a)).normalize(); if (depth) nd.lerp(d, 0.45).normalize(); limb(p, nd, len * S.len[depth] * R(0.75, 1.15) * (kind === 'pine' ? 1.15 - t * 0.95 : 1), Math.max(0.025, rad * (1 - t * 0.7) * 0.46), depth + 1); } }
    if (S.leaf && (depth >= S.kids.length - (S.kids[S.kids.length - 1] ? 0 : 1) || (depth && !kids))) { for (let i = 0; i < S.per; i++) { const f = R(0.3, 1) * n, k = Math.min(n - 1, f | 0), p = pts[k].clone().lerp(pts[k + 1], f - k), col = S.cols[(r() * S.cols.length) | 0].clone().multiplyScalar(R(1.1, 1.6)), a = r() * TAU; if (S.leaf === 'strand') { const s = V(Math.cos(a), 0, Math.sin(a)), l = S.card * R(0.6, 1.15); { const od = V(d.x * 0.8 + Math.cos(a) * 0.5, 0.25, d.z * 0.8 + Math.sin(a) * 0.5).normalize(); lv.card('strand', p, od, V(-od.z, 0, od.x).normalize().multiplyScalar(1), l * 1.15, l * 0.5, col, crown, 0.15, 2.4, 3.6, 0.3); } if (i % 5 === 0) far.card('strand', p, V(0, -1, 0), s, l, l * 1.0, col, crown, 0.25, 2.4); if (kind === 'hero' && i < 2) tips.push(p.clone().setY(p.y - R(0.4, 2.4))); } else { const dd = V(Math.cos(a), R(-0.1, 0.8), Math.sin(a)).lerp(d, 0.35).normalize(), s = V(R(-1, 1), R(-1, 1), R(-1, 1)).cross(dd).normalize(), l = S.card * R(0.75, 1.2); lv.card(S.leaf, p.addScaledVector(dd, -l * 0.25), dd, s, l, l, col, crown, 0.3, 1); if (i % 5 === 0) far.card(S.leaf, p.clone().addScaledVector(dd, -l * 0.3), dd, s, l * 2, l * 2, col, crown, 0.3, 1); } } }
  }
  limb(V(0, -0.35, 0), V(R(-0.12, 0.12), 1, R(-0.12, 0.12)).normalize(), S.h, S.rad, 0); for (const m of stub) far.stem(m, P.bark); return { wood: toGeo(wood), far: far.geo(), leaves: S.leaf ? lv.geo() : null, tips, rad: S.rad };
}
// Low plants made of the same cards
export function plant(kind, seed) {
  const r = rng(seed + 3), R = (a, b) => a + (b - a) * r(), lv = new Leaves(), o = V(0, -0.6, 0);
  if (kind === 'fern') for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + R(-0.2, 0.2), d = V(Math.cos(a), R(0.9, 1.5), Math.sin(a)).normalize(); lv.card('fern', V(0, -0.05, 0), d, V(-Math.sin(a), 0, Math.cos(a)), R(0.8, 1.2), R(0.4, 0.55), G(P.leaf, P.grass, r()).multiplyScalar(1.45), o, 0, 0.7, 1.9); }
  if (kind === 'reed') for (let i = 0; i < 11; i++) { const a = r() * TAU, d = V(Math.cos(a) * 0.18, 1, Math.sin(a) * 0.18).normalize(), h = R(1.2, 2.3), x = R(-0.45, 0.45), z = R(-0.45, 0.45), s = V(Math.sin(a), 0, -Math.cos(a)), b = lv.p.length / 3, c = G(P.grass, P.gold, r() * 0.7), head = i % 4 === 0; for (const [t, w] of [[0, 0.016], [0.55, 0.014], [1, head ? 0.012 : 0.002]]) for (const k of [-1, 1]) { const q = V(x, -0.5, z).addScaledVector(d, h * t).addScaledVector(s, w * k); q.x += Math.cos(a) * t * t * 0.3; lv.p.push(q.x, q.y, q.z); lv.n.push(Math.cos(a) * 0.4, 0.8, Math.sin(a) * 0.4); lv.u.push(0.031, 0.469); const m = 0.5 + 0.7 * t; lv.c.push(c.r * m, c.g * m, c.b * m); lv.s.push(t * 1.2); } lv.i.push(b, b + 1, b + 2, b + 1, b + 3, b + 2, b + 2, b + 3, b + 4, b + 3, b + 5, b + 4);
    if (head) { const t = V(x, -0.5, z).addScaledVector(d, h * 0.86); t.x += Math.cos(a) * 0.23; const m = sweep([t, t.clone().addScaledVector(d, 0.05), t.clone().addScaledVector(d, 0.33)], (q) => [0.012, 0.044, 0.03][Math.round(q * 2)], 4, false), e = lv.p.length / 3; lv.p.push(...m.p); lv.n.push(...m.n); for (let k = 0; k < m.p.length / 3; k++) { lv.u.push(0.031, 0.469); lv.c.push(P.bark.r * 1.5, P.bark.g * 1.4, P.bark.b * 1.3); lv.s.push(1.1); } for (const k of m.i) lv.i.push(k + e); } }
  return lv.geo();
}
export { Leaves, leafAtlas };
