// Grass that is always around the camera: one draw call per view. Each clump wraps into a square ahead of the viewer and reads its height and density from the field texture.
import * as THREE from 'three';
import { PALETTE as P, rng } from '../core/art.js';
import { U, WIND_GLSL, HEAL_GLSL, patch, keep } from './shared.js';

function clump(blades, segs, spread, seed) { // tapered curved blades; x = side, t = 0 root..1 tip
  const r = rng(seed), pos = [], nor = [], idx = [], bl = [];
  for (let b = 0; b < blades; b++) { const a = r() * 6.283, d = Math.sqrt(r()) * spread, ox = Math.cos(a) * d, oz = Math.sin(a) * d, f = r() * 6.283, h = 0.55 + r() * 0.65, w = 0.013 + r() * 0.011, lean = 0.12 + r() * 0.42, fx = Math.cos(f), fz = Math.sin(f), o = pos.length / 3, tone = r();
    for (let s = 0; s <= segs; s++) { const t = s / segs, ww = w * (1 - t * t * 0.95), y = h * t * (1 - lean * 0.3 * t), out = lean * h * t * t; for (const k of s === segs ? [0] : [-1, 1]) { pos.push(ox + fx * out - fz * ww * k, y, oz + fz * out + fx * ww * k); nor.push(-fz * k * 0.5 + fx * 0.35, 0.85, fx * k * 0.5 + fz * 0.35); bl.push(t, tone); } if (s < segs) { const q = o + s * 2; if (s === segs - 1) idx.push(q, q + 1, q + 2); else idx.push(q, q + 1, q + 2, q + 1, q + 3, q + 2); } } }
  const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('blade', new THREE.Float32BufferAttribute(bl, 2)); g.setIndex(idx); return g;
}
function flowers() { // three stalks with open cups of five petals; blade.y above 1 marks a petal
  const r = rng(8), pos = [], nor = [], bl = [], idx = []; for (let b = 0; b < 3; b++) { const a = b * 2.1 + r(), ox = Math.cos(a) * 0.17, oz = Math.sin(a) * 0.17, h = 0.26 + r() * 0.22, lx = (r() - 0.5) * 0.14, lz = (r() - 0.5) * 0.14; let o = pos.length / 3; for (const [t, w] of [[0, 0.012], [1, 0.008]]) for (const k of [-1, 1]) { pos.push(ox + lx * t + w * k, h * t, oz + lz * t); nor.push(0, 1, 0.2); bl.push(t * 0.55, 0.4); } idx.push(o, o + 1, o + 2, o + 1, o + 3, o + 2);
    for (let k = 0; k < 5; k++) { const q = k * 1.257 + r(), c = Math.cos(q), s = Math.sin(q); o = pos.length / 3; for (const [d, w, y, v] of [[0.008, 0.01, 0, 1.15], [0.1, 0.036, 0.03, 1.7]]) for (const e of [-1, 1]) { pos.push(ox + lx + c * d - s * w * e, h + y, oz + lz + s * d + c * w * e); nor.push(c * -0.3, 0.95, s * -0.3); bl.push(0.6, v); } idx.push(o, o + 1, o + 2, o + 1, o + 3, o + 2); } }
  const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('blade', new THREE.Float32BufferAttribute(bl, 2)); g.setIndex(idx); return g;
}
export function buildGrass(F, fu, root, dens = 1) {
  const G = P.grass.clone().lerp(P.gold, F.L.grassTint * 0.22);
  const layer = (R, n, geo, near, far, tall, bloom = false) => {
    const r = rng(R), off = new Float32Array(n * 4), side = Math.ceil(Math.sqrt(n)); for (let i = 0; i < n; i++) { off[i * 4] = ((i % side) + r()) / side; off[i * 4 + 1] = (Math.floor(i / side) + r()) / side; off[i * 4 + 2] = r(); off[i * 4 + 3] = r(); }
    geo.setAttribute('off', new THREE.InstancedBufferAttribute(off, 4)); geo.instanceCount = n; keep(geo);
    const m = keep(new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.85, side: THREE.DoubleSide }));
    patch(m, 'grass' + R + bloom, (s) => {
      s.vertexShader = s.vertexShader.replace('#include <common>', `#include <common>
attribute vec4 off; attribute vec2 blade; varying vec2 vB; varying vec3 vTint; uniform sampler2D tField; uniform vec4 uField; uniform vec3 uP0, uP1; uniform vec3 uGA, uGB, uGC, uFlA, uFlB; uniform float uWaterG; ${WIND_GLSL} ${HEAL_GLSL}
vec3 gRoot; float gS;
void place(){ vec3 f = -vec3(viewMatrix[0][2], 0.0, viewMatrix[2][2]); f = normalize(f + 1e-4); vec2 c = cameraPosition.xz + f.xz * ${(R * 0.42).toFixed(2)}; vec2 g = (off.xy - fract(c / ${R.toFixed(1)})); g = (g - floor(g + 0.5)) * ${R.toFixed(1)} + c;
 vec2 uv = (g - uField.xy + 0.5) / uField.zw; vec4 fd = texture2D(tField, uv); float d = distance(g, cameraPosition.xz); float in_ = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
 float patchy = sin(g.x * 0.31 + sin(g.y * 0.23) * 2.0) * sin(g.y * 0.27 + sin(g.x * 0.19) * 2.0); float k = smoothstep(off.z * 0.85, off.z * 0.85 + 0.18, fd.a) * in_; k *= ${near > 0 ? `smoothstep(${near.toFixed(1)}, ${(near + 6).toFixed(1)}, d) *` : ''} (1.0 - smoothstep(${(far * 0.66).toFixed(1)}, ${far.toFixed(1)}, d + off.w * ${(far * 0.2).toFixed(1)}));
 gS = k * (0.62 + 0.5 * off.w + 0.42 * patchy * fd.a) * ${tall.toFixed(2)}; gS *= smoothstep(1.2, 4.6, d); gRoot = vec3(g.x, fd.r - 0.04, g.y); ${bloom ? 'float hh = healed(g).x * in_ * step(uWaterG + 0.12, fd.r); gS = hh * (0.55 + 0.6 * off.w) * step(off.z, 0.6 + 0.4 * patchy) * (1.0 - smoothstep(18.0, 27.0, d)); gS *= mix(0.6, 1.0, smoothstep(0.0, 0.3, fd.a));' : 'gS *= 1.0 + 0.12 * healed(g).x;'} }`)
        .replace('#include <beginnormal_vertex>', 'place(); float ca = cos(off.w * 40.0), sa = sin(off.w * 40.0); mat3 rt = mat3(ca, 0.0, sa, 0.0, 1.0, 0.0, -sa, 0.0, ca); vec3 objectNormal = rt * normal;')
        .replace('#include <begin_vertex>', `vec3 lp = rt * position * vec3(1.0 + gS * 0.35, 1.0, 1.0 + gS * 0.35); lp *= gS; float t = blade.x; vec3 wd = windAt(gRoot, 0.34 * t * t * gS); lp += wd;
 for (int i = 0; i < 2; i++) { vec3 pp = i == 0 ? uP0 : uP1; vec2 dv = gRoot.xz + lp.xz - pp.xz; float dd = length(dv) + 1e-3; float ps = (1.0 - smoothstep(0.25, 1.15, dd)) * (1.0 - smoothstep(0.5, 1.6, abs(pp.y - gRoot.y))); lp.xz += dv / dd * ps * 0.55 * t; lp.y *= 1.0 - ps * 0.62 * t; }
 vec3 transformed = gS < 0.05 ? vec3(0.0, -1e4, 0.0) : gRoot + lp; vB = blade; float br = texture2D(tField, (gRoot.xz * 0.37 - uField.xy) / uField.zw).b; float pt = sin(gRoot.x * 0.11 + sin(gRoot.z * 0.07) * 3.0) * 0.5 + 0.5;
 vTint = mix(uGA, uGB, clamp(blade.y * 0.5 + pt * 0.55, 0.0, 1.0)); vTint = mix(vTint, uGC, smoothstep(0.6, 1.0, t) * (0.25 + 0.55 * off.z)) * (0.42 + 0.8 * t); vTint *= 1.0 + 0.25 * wd.x * 3.0 * t; ${bloom ? 'if (blade.y > 1.0) vTint = mix(uFlA, uFlB, step(0.5, off.z * 3.0 - floor(off.z * 3.0))) * (0.75 + 0.4 * blade.y - 0.4) * (blade.y > 1.9 ? 0.8 : 1.0);' : ''}`);
      s.vertexShader = s.vertexShader.replace('uniform vec3 uGA', 'uniform vec3 uGA').replace('#include <shadowmap_vertex>', '#include <shadowmap_vertex>');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec2 vB; varying vec3 vTint; uniform vec3 uSunDir, uSunCol;').replace('#include <map_fragment>', 'diffuseColor.rgb = vTint;')
        .replace('#include <normal_fragment_begin>', 'vec3 normal = normalize(vNormal); vec3 nonPerturbedNormal = normal;')
        .replace('#include <lights_fragment_end>', `#include <lights_fragment_end>
 #if NUM_DIR_LIGHTS > 0
 float bk = pow(max(dot(-geometryViewDir, directionalLights[0].direction), 0.0), 3.0); reflectedLight.directDiffuse += vTint * directionalLights[0].color * (0.05 + bk * 0.4) * vB.x;
 #endif`);
    }, { ...U, ...fu, uWaterG: { value: F.L.water }, uFlA: { value: P.foam }, uFlB: { value: P.safe.clone().lerp(P.foam, 0.45) }, uGA: { value: P.leaf.clone().lerp(G, 0.3) }, uGB: { value: G }, uGC: { value: P.gold.clone().lerp(P.grass, 0.35 * (1 - F.L.grassTint)) } });
    const mesh = new THREE.Mesh(geo, m); mesh.frustumCulled = false; mesh.receiveShadow = true; mesh.name = 'grass'; F.noReflect(mesh); root.add(mesh); if (bloom) mesh.name = 'flowers'; return mesh;
  };
  if (dens > 0) layer(26, Math.round(1050 * dens), clump(9, 2, 0.46, 3), 0, 17, 1.0);
  if (dens > 0) layer(76, Math.round(1800 * dens), clump(5, 1, 0.8, 4), 11, 50, 1.15);
  layer(46, 1100, flowers(), 0, 30, 1, true).visible = false;
}
