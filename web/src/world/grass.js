// Meadows that reach the horizon. Four rings around whichever camera is drawing: single blades at your feet, drawn tufts near,
// wide clumps in the middle, and a soft fringe far away. All of them take their colour from the same formula as the ground, so nothing pops.
import * as THREE from 'three';
import { PALETTE as P, rng } from '../core/art.js';
import { U, WIND_GLSL, HEAL_GLSL, patch, keep } from './shared.js';
import { groundTextures } from './textures.js';
let atlas = null;
// 4 columns: short turf, meadow grass, tall seed heads, flowers. Grey is tinted in the shader; colour stays as drawn.
function tuftAtlas() {
  if (atlas) return atlas; const W = 1024, H = 256, c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d'), r = rng(91), css = (k, m = 1) => { const q = k.clone().multiplyScalar(m).convertLinearToSRGB(); return `rgb(${Math.min(255, q.r * 255) | 0},${Math.min(255, q.g * 255) | 0},${Math.min(255, q.b * 255) | 0})`; };
  const blade = (x, y0, h, lean, w, v) => { const gr = g.createLinearGradient(0, y0, 0, y0 - h); gr.addColorStop(0, `rgb(${v * 0.42},${v * 0.42},${v * 0.42})`); gr.addColorStop(0.55, `rgb(${v * 0.8},${v * 0.8},${v * 0.8})`); gr.addColorStop(1, `rgb(${v},${v},${v})`); g.fillStyle = gr; g.beginPath(); g.moveTo(x - w, y0); g.quadraticCurveTo(x - w * 0.8 + lean * 0.25, y0 - h * 0.6, x + lean, y0 - h); g.quadraticCurveTo(x + w * 0.9 + lean * 0.3, y0 - h * 0.55, x + w, y0); g.fill(); return [x + lean, y0 - h]; };
  const field = (k, n, h0, h1, w) => { g.save(); g.beginPath(); g.rect(k * 256 + 3, 0, 250, H); g.clip(); const tips = []; for (let i = 0; i < n; i++) { const t = r(), x = k * 256 + 22 + r() * 212, edge = 1 - Math.abs((x - k * 256) / 128 - 1) ** 2.2 * 0.55; tips.push(blade(x, H + 2, (h0 + (h1 - h0) * r()) * edge, (r() - 0.5) * 70, w * (0.7 + r() * 0.7), 130 + (i / n) * 120)); } return tips; };
  field(0, 58, 70, 150, 3.4); g.restore(); field(1, 50, 120, 238, 3.3); g.restore();
  for (const [x, y] of field(2, 34, 150, 226, 3).slice(-13)) { g.strokeStyle = g.fillStyle = css(P.gold.clone().lerp(P.grass, 0.35), 0.95); for (let i = 0; i < 9; i++) { g.beginPath(); g.ellipse(x + (i % 2 ? 3 : -3), Math.max(6, y - 8) + i * 4.4, 4.2, 2.2, i % 2 ? 0.6 : -0.6, 0, 6.3); g.fill(); } } g.restore();
  const heads = field(3, 30, 90, 196, 3).slice(-12), cols = [P.foam, P.foam, P.gold, P.cloth.clone().lerp(P.moon, 0.55), P.foam.clone().lerp(P.danger, 0.16)]; heads.forEach(([x, y], i) => { const k = cols[i % cols.length], R = 8 + r() * 5; g.fillStyle = css(k, 0.92); for (let p = 0; p < 6; p++) { const a = p * 1.047 + i; g.beginPath(); g.ellipse(x + Math.cos(a) * R * 0.6, Math.max(14, y) + Math.sin(a) * R * 0.45, R * 0.52, R * 0.32, a, 0, 6.3); g.fill(); } g.fillStyle = css(P.gold, 1); g.beginPath(); g.ellipse(x, Math.max(14, y), R * 0.3, R * 0.24, 0, 0, 6.3); g.fill(); }); g.restore();
  const d = g.getImageData(0, 0, W, H).data; for (let i = 0; i < d.length; i += 4) if (d[i + 3] < 10) d[i] = d[i + 1] = d[i + 2] = 120; atlas = new THREE.DataTexture(new Uint8Array(d.buffer), W, H); atlas.colorSpace = THREE.SRGBColorSpace; atlas.magFilter = THREE.LinearFilter; atlas.minFilter = THREE.LinearMipmapLinearFilter; atlas.generateMipmaps = true; atlas.anisotropy = 4; atlas.needsUpdate = true; return atlas;
}
const geom = (pos, nor, bl, idx) => { const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('blade', new THREE.Float32BufferAttribute(bl, 3)); g.setIndex(idx); return g; };
// cards crossing at uneven angles, each leaning a little; blade = (height 0..1, u, 0)
function cards(n, w, segs, spread, seed) { const r = rng(seed), pos = [], nor = [], bl = [], idx = []; for (let k = 0; k < n; k++) { const a = k * Math.PI / n + (r() - 0.5) * 0.5, c = Math.cos(a), s = Math.sin(a), ox = (r() - 0.5) * spread, oz = (r() - 0.5) * spread, lean = (r() - 0.5) * 0.4, h = 0.85 + r() * 0.3; for (let j = 0; j <= segs; j++) { const t = j / segs, o = pos.length / 3; for (const e of [-1, 1]) { pos.push(ox + c * e * w / 2 - s * lean * t * t, h * t, oz + s * e * w / 2 + c * lean * t * t); nor.push(c * e * 0.35, 0.9, s * e * 0.35); bl.push(t, (e + 1) / 2, 0); } if (j < segs) idx.push(o, o + 1, o + 2, o + 1, o + 3, o + 2); } } return geom(pos, nor, bl, idx); }
function blades(n, spread, seed) { const r = rng(seed), pos = [], nor = [], bl = [], idx = []; for (let b = 0; b < n; b++) { const a = r() * 6.283, d = Math.sqrt(r()) * spread, ox = Math.cos(a) * d, oz = Math.sin(a) * d, f = r() * 6.283, h = 0.7 + r() * 0.6, w = 0.008 + r() * 0.006, lean = 0.2 + r() * 0.5, fx = Math.cos(f), fz = Math.sin(f), o = pos.length / 3; for (let s = 0; s <= 2; s++) { const t = s / 2, ww = w * (1 - t * t * 0.95), y = h * t * (1 - lean * 0.3 * t), out = lean * h * t * t; for (const k of s === 2 ? [0] : [-1, 1]) { pos.push(ox + fx * out - fz * ww * k, y, oz + fz * out + fx * ww * k); nor.push(-fz * k * 0.4, 0.9, fx * k * 0.4); bl.push(t, 0.5, 1); } } idx.push(o, o + 1, o + 2, o + 1, o + 3, o + 2, o + 2, o + 3, o + 4); } return geom(pos, nor, bl, idx); }

export function buildGrass(F, fu, root, dens = 1) {
  const T = groundTextures(true), map = tuftAtlas(), G = P.grass.clone().lerp(P.gold, F.L.grassTint * 0.15);
  // R: side of the wrapping square. near..far: where the ring lives. o.kind: 0 tufts, 1 blades, 2 flowers opened by healing
  const layer = (R, n, geo, near, far, o = {}) => {
    const r = rng(R), off = new Float32Array(n * 4), side = Math.ceil(Math.sqrt(n)); for (let i = 0; i < n; i++) { off[i * 4] = ((i % side) + r()) / side; off[i * 4 + 1] = (Math.floor(i / side) + r()) / side; off[i * 4 + 2] = r(); off[i * 4 + 3] = r(); }
    for (let i = n - 1; i > 0; i--) { const j = Math.floor(r() * (i + 1)); for (let k = 0; k < 4; k++) { const t = off[i * 4 + k]; off[i * 4 + k] = off[j * 4 + k]; off[j * 4 + k] = t; } } // shuffled, so drawing fewer thins it evenly
    geo.setAttribute('off', new THREE.InstancedBufferAttribute(off, 4)); geo.instanceCount = n; keep(geo); geo.userData.noLod = true; const m = keep(new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.9, side: THREE.DoubleSide })), f1 = (v) => v.toFixed(2);
    patch(m, 'meadow' + R + (o.heal ? 'h' : '') + (o.solid ? 's' : ''), (s) => {
      s.vertexShader = s.vertexShader.replace('#include <common>', `#include <common>
precision highp sampler2DArray; attribute vec4 off; attribute vec3 blade; varying vec3 vB; varying vec3 vTint; varying float vKind; uniform sampler2DArray tCol; uniform sampler2D tField; uniform vec4 uField; uniform vec3 uP0, uP1, uGrassA, uGrassB; uniform float uWaterG; ${WIND_GLSL} ${HEAL_GLSL}
vec3 gRoot; float gS; float gK;
void place(){ vec3 f = -vec3(viewMatrix[0][2], 0.0, viewMatrix[2][2]); f = normalize(f + 1e-4); vec2 c = cameraPosition.xz + f.xz * ${f1(R * 0.4)}; vec2 g = (off.xy - fract(c / ${f1(R)})); g = (g - floor(g + 0.5)) * ${f1(R)} + c;
 vec2 uv = (g - uField.xy + 0.5) / uField.zw; vec4 fd = textureLod(tField, uv, 0.0); float d = distance(g, cameraPosition.xz); float in_ = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
 vec2 r1 = mat2(0.8, -0.6, 0.6, 0.8) * g; float macro = textureLod(tCol, vec3(r1 * 0.021, 2.0), 2.0).g, tall = textureLod(tCol, vec3(g * 0.031 + 0.2, 3.0), 2.0).b, drift = textureLod(tCol, vec3(r1 * 0.047 + 0.6, 3.0), 1.0).b;
 float k = step(off.z * 0.8 + 0.12, fd.a) * in_ * smoothstep(${f1(near * 0.55)}, ${f1(Math.max(near, 0.5))}, d + (off.w - 0.5) * ${f1(near * 0.3)}) * (1.0 - smoothstep(${f1(far * 0.72)}, ${f1(far)}, d + (off.w - 0.5) * ${f1(far * 0.25)}));
 float hi = smoothstep(0.46, 0.74, tall * 0.7 + macro * 0.35), lo = 1.0 - smoothstep(0.25, 0.42, tall); float edge = smoothstep(0.1, 0.75, fd.a); // three heights: lawn, meadow, tall seed heads
 gK = off.w < smoothstep(0.52, 0.7, drift) * 0.62 ? 3.0 : hi > 0.7 && off.z > 0.62 ? 2.0 : lo > 0.5 || edge < 0.5 ? 0.0 : 1.0; float ht = mix(mix(0.36, 0.62, 1.0 - lo), 1.02, hi) * mix(0.55, 1.0, edge) * (0.8 + 0.4 * off.w); if (gK > 2.5) ht = max(ht, 0.5) * 1.05;
 ${o.heal ? 'float hh = healed(g).x * in_ * step(uWaterG + 0.12, fd.r); k = hh * step(off.z, 0.6 + 0.4 * drift) * (1.0 - smoothstep(18.0, 27.0, d)); gK = 3.0; ht = 0.42 + 0.2 * off.w;' : ''}
 k *= smoothstep(0.9, 2.6, d); gS = k * ht * ${f1(o.tall || 1)}; gRoot = vec3(g.x, fd.r - 0.05, g.y);
 vTint = mix(uGrassA, uGrassB, clamp(0.42 + (macro - 0.5) * 1.3 + (off.z - 0.5) * 0.3, 0.0, 1.0)) * mix(0.86, 1.12, macro) * mix(vec3(1.0), vec3(1.14, 1.04, 0.72), hi * 0.6); }`)
        .replace('#include <beginnormal_vertex>', 'place(); float ca = cos(off.w * 40.0), sa = sin(off.w * 40.0); mat3 rt = mat3(ca, 0.0, sa, 0.0, 1.0, 0.0, -sa, 0.0, ca); vec3 objectNormal = rt * normal;')
        .replace('#include <begin_vertex>', `vec3 lp = rt * position * vec3(${o.wide || '1.0'}, 1.0, ${o.wide || '1.0'}); lp.y *= gS; lp.xz *= smoothstep(0.0, 0.25, gS); float t = blade.x; lp += windAt(gRoot, 0.3 * t * t * gS);
 ${near > 14 ? '' : `for (int i = 0; i < 2; i++) { vec3 pp = i == 0 ? uP0 : uP1; vec2 dv = gRoot.xz + lp.xz - pp.xz; float dd = length(dv) + 1e-3; float ps = (1.0 - smoothstep(0.2, 1.05, dd)) * (1.0 - smoothstep(0.5, 1.6, abs(pp.y - gRoot.y))); lp.xz += dv / dd * ps * 0.5 * t; lp.y *= 1.0 - ps * 0.7 * t; }`}
 vec3 transformed = gS < 0.04 ? vec3(0.0, -1e4, 0.0) : gRoot + lp; vB = blade; vKind = gK;`);
      s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vB; varying vec3 vTint; varying float vKind; uniform sampler2D tTuft;').replace('#include <map_fragment>', o.solid ? 'diffuseColor.rgb = vTint * mix(0.45, 1.5, vB.x);' : `vec2 tu = vec2((clamp(vB.y, 0.012, 0.988) + floor(vKind + 0.5)) * 0.25, 1.0 - vB.x); vec4 tx = texture2D(tTuft, tu); vec2 px = fwidth(tu) * vec2(1024.0, 256.0); float mip = max(0.0, log2(max(px.x, px.y))); if (tx.a * (1.0 + mip * 0.32) < 0.45) discard; float sat = max(max(tx.r, tx.g), tx.b) - min(min(tx.r, tx.g), tx.b); diffuseColor.rgb = mix(vTint * tx.g * 2.6 * mix(0.6, 1.1, vB.x), tx.rgb * 0.85, smoothstep(0.06, 0.16, sat));`)
        .replace('#include <normal_fragment_begin>', 'vec3 normal = normalize(vNormal); vec3 nonPerturbedNormal = normal;').replace('#include <lights_fragment_end>', `#include <lights_fragment_end>
 #if NUM_DIR_LIGHTS > 0
 float bk = pow(max(dot(-geometryViewDir, directionalLights[0].direction), 0.0), 3.0); reflectedLight.directDiffuse += diffuseColor.rgb * directionalLights[0].color * (0.04 + bk * 0.32) * vB.x;
 #endif`);
    }, { ...U, ...fu, tCol: { get value() { return T.col; } }, tTuft: { value: map }, uWaterG: { value: F.L.water }, uGrassA: { value: P.leaf.clone().lerp(G, 0.45) }, uGrassB: { value: G } });
    const mesh = new THREE.Mesh(geo, m); mesh.frustumCulled = false; mesh.receiveShadow = true; mesh.name = o.heal ? 'flowers' : 'grass'; mesh.userData.full = n; F.noReflect(mesh); root.add(mesh); return mesh;
  };
  if (dens > 0) {
    layer(12, Math.round(650 * dens), blades(6, 0.3, 3), 0, 8, { solid: true, tall: 1.05 });
    layer(26, Math.round(2100 * dens), cards(3, 0.74, 1, 0.3, 4), 0, 17);
    layer(76, Math.round(2900 * dens), cards(2, 1.5, 1, 0.6, 5), 12, 52, { tall: 1.08 });
    layer(210, Math.round(3000 * dens), cards(1, 4.2, 1, 0.8, 6), 44, 150, { tall: 1.15 });
  }
  layer(46, 500, cards(2, 0.8, 1, 0.3, 7), 0, 30, { heal: true }).visible = false;
}
