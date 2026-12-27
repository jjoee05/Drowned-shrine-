// The ground you see: culled 32 m tiles over the same grid heightAt() reads, blending turf, earth, rock, moss and paving.
import * as THREE from 'three';
import { PALETTE as P, GLOW } from '../core/art.js';
import { groundTextures } from './textures.js';
import { U, HEAL_GLSL, patch, keep } from './shared.js';
const TILE = 48;

export function fieldTexture(F) { // r height, g path, b wetness, a grass
  const d = new Uint16Array(F.vx * F.vz * 4), h = THREE.DataUtils.toHalfFloat; for (let i = 0; i < F.vx * F.vz; i++) { d[i * 4] = h(F.H[i]); d[i * 4 + 1] = h(F.info[i * 4]); d[i * 4 + 2] = h(F.info[i * 4 + 1]); d[i * 4 + 3] = h(F.info[i * 4 + 2]); }
  const t = new THREE.DataTexture(d, F.vx, F.vz, THREE.RGBAFormat, THREE.HalfFloatType); t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; return keep(t);
}
export function fieldUniforms(F, tex) { return { tField: { value: tex }, uField: { value: new THREE.Vector4(F.x0, F.z0, F.vx, F.vz) }, uWater: { value: F.L.water } }; }

export function terrainMaterial(F, fu, look = {}) {
  const T = groundTextures(), m = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.95, metalness: 0 }), c = (x) => ({ value: x });
  const G = P.grass.clone().lerp(P.gold, F.L.grassTint * 0.15), un = { tCol: c(T.col), tNor: c(T.nor), ...fu, uSeed: c(F.L.seed), uGrassA: c(P.leaf.clone().lerp(G, 0.45)), uGrassB: c(G), uEarth: c(P.earth), uRock: c(look.rock || P.stone), uRockD: c(P.stoneDark), uMoss: c(P.moss), uPave: c(look.paveColor || P.stone.clone().lerp(P.earth, 0.12)), uMossy: c(look.mossy ?? 1), uBare: c(look.grass === 0 ? 1 : 0), uPaved: c(look.paved ?? 0), uPaveL: c(look.hex ? 5 : 4), uPaveS: c(look.hex ? 0.17 : 0.27), uSeamCol: c(P.safe.clone().multiplyScalar(GLOW.seam)), uSeams: c(look.seams || 0), uTime: U.uTime, uWake: U.uWake, uHeal: U.uHeal, uRings: c((look.rings || []).concat(Array(6).fill(new THREE.Vector4(0, 0, 0, 0))).slice(0, 6)) };
  return keep(patch(m, 'terrain3', (s) => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vWp; varying vec3 vWn;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvWp = (modelMatrix * vec4(position,1.0)).xyz; vWn = normal;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', /* glsl */`#include <common>
precision highp sampler2DArray; varying vec3 vWp; varying vec3 vWn; uniform sampler2DArray tCol, tNor; uniform sampler2D tField; uniform vec4 uField; uniform float uPaveL, uPaveS, uBare, uWater, uMossy, uPaved, uSeams, uTime, uWake, uSeed; uniform vec3 uGrassA, uGrassB, uEarth, uRock, uRockD, uMoss, uPave, uSeamCol; uniform vec4 uRings[6];
${HEAL_GLSL}
float gWet, gRough, gAo; vec3 gN; vec3 gSeam;
vec4 lay(vec2 uv, float l){ return texture(tCol, vec3(uv, l)); }
vec3 nrm(vec2 uv, float l){ return texture(tNor, vec3(uv, l)).xyz; }`)
      .replace('#include <map_fragment>', /* glsl */`
vec2 p = vWp.xz; vec4 fd = texture2D(tField, (p - uField.xy + 0.5) / uField.zw); vec3 wn = normalize(vWn);
vec2 r1 = mat2(0.8, -0.6, 0.6, 0.8) * p; float macro = lay(r1 * 0.021, 2.0).g, mid = lay(p * 0.083 + 0.3, 3.0).b;
float slope = 1.0 - wn.y; float far = smoothstep(18.0, 60.0, distance(cameraPosition, vWp));
// turf
vec4 g0 = lay(p * 0.5, 0.0), g1 = lay(r1 * 0.13, 0.0); float gt = mix(g0.r, g1.r, 0.35 + 0.4 * far);
vec3 turf = mix(uGrassA, uGrassB, clamp(gt * 0.9 + (macro - 0.5) * 1.3 + (g1.g - 0.5) * 0.5, 0.0, 1.0)) * (0.42 + 0.75 * gt);
vec3 nT = nrm(p * 0.5, 0.0);
// earth
vec4 e0 = lay(p * 0.42, 1.0); e0.g *= smoothstep(0.4, 0.68, lay(p * 0.037 + 0.7, 3.0).b * 0.6 + macro * 0.5); vec4 e1 = lay(r1 * 0.11, 1.0); vec3 earth = mix(uEarth * 0.6, uEarth * 1.55, mix(e0.r, e1.r, 0.35)); earth = mix(earth, uRock * (0.5 + 0.6 * e0.r), e0.g * 0.75); vec3 nE = nrm(p * 0.42, 1.0);
// rock, projected from the side so cliffs never stretch
vec3 aw = pow(abs(wn), vec3(5.0)); aw /= aw.x + aw.y + aw.z; vec2 ux = vWp.zy * 0.22, uz = vWp.xy * 0.22, uy = p * 0.22;
vec4 k0 = lay(ux, 2.0) * aw.x + lay(uz, 2.0) * aw.z + lay(uy, 2.0) * aw.y; vec4 k1 = lay(ux * 0.27 + 0.4, 2.0) * aw.x + lay(uz * 0.27, 2.0) * aw.z + lay(uy * 0.27, 2.0) * aw.y;
float bed = sin(vWp.y * 2.4 + k1.r * 7.0 + p.x * 0.12) * 0.5 + 0.5; float kt = k0.r * 0.55 + k1.r * 0.45; vec3 rock = mix(uRockD, uRock * 1.12, smoothstep(0.15, 0.85, kt)) * (0.72 + 0.4 * bed) * mix(vec3(1.0), vec3(1.12, 1.0, 0.86), k1.g); vec3 nKx = nrm(ux, 2.0), nKz = nrm(uz, 2.0), nKy = nrm(uy, 2.0);
// moss
vec4 m0 = lay(p * 0.55, 3.0); vec3 moss = mix(uMoss * 0.45, mix(uMoss, uGrassB, 0.35) * 1.15, m0.r) * (0.85 + 0.3 * macro); vec3 nM = nrm(p * 0.55, 3.0);
// weights, sharpened by each layer's own height
float wR = smoothstep(0.16, 0.34, slope + (k0.b - 0.5) * 0.16 + (macro - 0.5) * 0.1);
float path = clamp(fd.g, 0.0, 1.0), wet = clamp(fd.b, 0.0, 1.0); float wE = max(smoothstep(0.3, 0.62, path + (e0.b - 0.4) * 0.5 - (g0.b - 0.4) * 0.35), smoothstep(0.35, 0.8, wet + (mid - 0.5) * 0.5));
float bare = (1.0 - smoothstep(0.08, 0.35, fd.a)); float wM = uMossy * bare * smoothstep(0.42, 0.6, mid * 0.6 + macro * 0.5 + (m0.b - 0.5) * 0.3) * (1.0 - wE * 0.8);
turf = mix(turf, earth * 0.8 + rock * 0.2, uBare); vec3 col = mix(turf, moss, clamp(wM, 0.0, 1.0)); vec3 nn = mix(mix(nT, nE, uBare), nM, wM); gRough = 0.95;
col = mix(col, earth, wE); nn = mix(nn, nE, wE);
// paving on paths, and on ringed courts: xz centre, radius, kind
float pv = uPaved * smoothstep(0.45, 0.75, path); float ringLine = 0.0, court = 0.0;
for (int i = 0; i < 6; i++) { vec4 R = uRings[i]; if (R.z < 0.5) continue; vec2 q = p - R.xy; float rr = length(q); float in_ = 1.0 - smoothstep(R.z - 0.8, R.z + 0.3, rr + (mid - 0.5) * 2.2); court = max(court, in_ * R.w);
  float a = atan(q.y, q.x); float band = abs(fract(rr / 3.4) - 0.5) * 3.4; float w = fwidth(rr) + 0.012; float ln = 1.0 - smoothstep(0.02, 0.02 + w, abs(band - 1.62)); float seg = step(0.32, fract(a * 6.0 / 6.2832 * floor(1.0 + rr / 7.0) + floor(rr / 3.4) * 0.37)); ringLine = max(ringLine, ln * seg * in_ * step(3.0, rr)); }
pv = max(pv, court * (0.75 + 0.25 * step(0.35, macro)));
vec2 vp = p * uPaveS + (vec2(mid, macro) - 0.5) * 0.04; vec4 v0 = lay(vp, uPaveL); vec3 nV = mix(vec3(0.5, 0.5, 1.0), nrm(vp, uPaveL), 0.85); float joint = v0.g, sid = v0.a, old = uMossy * smoothstep(0.42, 0.7, mid * 0.6 + macro * 0.5);
vec3 pave = mix(uPave * 0.5, uPave * 1.15, v0.r + (macro - 0.5) * 0.45); vec3 jc = mix(earth * 0.8, mix(moss, turf, 0.35), clamp(uMossy * 1.1, 0.0, 1.0)); float sunk = step(sid, 0.13 + 0.34 * old) * uMossy; float over = smoothstep(0.5, 0.78, mid * 0.5 + macro * 0.45 + joint * 0.3 + sunk * 0.28); pave = mix(mix(pave, jc, joint * 0.8), jc, over * uMossy);
pv = smoothstep(0.25, 0.6, pv + (v0.b - 0.5) * 0.45 - sunk * (0.25 + old * 0.75)); col = mix(col, pave, pv); nn = mix(nn, nV, pv * (1.0 - over * 0.6)); gRough = mix(gRough, 0.82, pv);
gSeam = uSeamCol * ringLine * pv * uSeams * (0.35 + 0.65 * uWake) * (0.7 + 0.3 * sin(uTime * 0.8 + length(p) * 0.4));
col = mix(col, col * 0.35, ringLine * pv * uSeams * 0.5);
vec2 hl = healed(p); { vec2 vq = p * 0.55 + (vec2(mid, macro) - 0.5) * 1.6; float vn = abs(lay(vq * 0.12, 2.0).g - 0.5) * 2.0; float vein = smoothstep(0.075, 0.0, vn) * smoothstep(0.35, 0.6, mid); gSeam += uSeamCol * (hl.y * 0.55 + vein * hl.x * 0.55 * (0.7 + 0.3 * sin(uTime * 0.9 + p.x + p.y))); col = mix(col, col * vec3(0.86, 1.12, 0.92), hl.x * 0.7); }
col = mix(col, rock, wR); // moss creeping over the top of rock
float cap = wR * smoothstep(0.55, 0.78, wn.y + (k0.b - 0.5) * 0.5) * uMossy; col = mix(col, moss, cap * 0.85);
// wet shore: darker and shinier, then the bed fades to deep colour
float shore = 1.0 - smoothstep(0.0, 0.45, vWp.y - uWater + (e0.b - 0.5) * 0.25); gWet = max(shore, wet * wE * 0.45); col *= mix(1.0, 0.52, gWet); gRough = mix(gRough, 0.3, gWet * 0.85);
col *= mix(0.86, 1.12, macro); gAo = mix(1.0, nn.z, 0.85);
vec3 bn = vec3((nn.xy * 2.0 - 1.0), 0.0) * (1.0 - far * 0.6); float kn = wR * 0.8 * (1.0 - far * 0.5); vec3 pn = normalize(wn + vec3(bn.x, 0.0, bn.y) * 0.95 * (1.0 - wR)
  + kn * (vec3(0.0, nKx.y * 2.0 - 1.0, nKx.x * 2.0 - 1.0) * aw.x + vec3(nKz.x * 2.0 - 1.0, nKz.y * 2.0 - 1.0, 0.0) * aw.z + vec3(nKy.x * 2.0 - 1.0, 0.0, nKy.y * 2.0 - 1.0) * aw.y)); gN = pn;
diffuseColor.rgb = col * gAo;`)
      .replace('#include <roughnessmap_fragment>', 'float roughnessFactor = gRough;')
      .replace('#include <normal_fragment_maps>', 'normal = normalize((viewMatrix * vec4(gN, 0.0)).xyz);')
      .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\ntotalEmissiveRadiance += gSeam;');
  }, un));
}

let caster = null; const casterMat = () => (caster ||= new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false, side: THREE.DoubleSide, fog: false }));
export function buildTerrain(F, mat, root) {
  const g0 = new THREE.Group(), nor = (i, j, out) => { const q = (a, b) => F.H[Math.min(F.vz - 1, Math.max(0, b)) * F.vx + Math.min(F.vx - 1, Math.max(0, a))]; out.set(q(i - 1, j) - q(i + 1, j), 2, q(i, j - 1) - q(i, j + 1)).normalize(); }, n = new THREE.Vector3();
  const index = (res) => { const w = TILE / res + 1, a = []; for (let j = 0; j < w - 1; j++) for (let i = 0; i < w - 1; i++) { const o = j * w + i; a.push(o, o + w, o + 1, o + 1, o + w, o + w + 1); } return new THREE.BufferAttribute(new Uint16Array(a), 1); };
  const I = { 1: index(1), 2: index(2), 4: index(4) };
  // Full detail only where the ground really bends: flat 4 m and 2 m blocks collapse to two triangles. Error stays under 1.2 cm where players walk.
  const h0 = (a, b) => F.H[b * F.vx + a];
  function flat(a, b, s) { const e = F.info[((b + s / 2) * F.vx + a + s / 2) * 4 + 3], tol = e < 1.5 ? 0.012 : Math.min(0.09, 0.02 + e * 0.004), p = h0(a, b), q = h0(a + s, b), r = h0(a, b + s), t = h0(a + s, b + s); for (let j = 0; j <= s; j++) for (let i = 0; i <= s; i++) { const u = i / s, v = j / s, y = u + v <= 1 ? p + (q - p) * u + (r - p) * v : t + (r - t) * (1 - u) + (q - t) * (1 - v); if (Math.abs(y - h0(a + i, b + j)) > tol) return false; } return true; }
  function adapt(tx, tz) { const w = TILE + 1, out = [], quad = (i, j, s) => { const o = j * w + i; out.push(o, o + s * w, o + s, o + s, o + s * w, o + s * w + s); }, cut = (i, j, s) => { if (s === 1 || flat(tx + i, tz + j, s)) quad(i, j, s); else for (const [a, b] of [[0, 0], [s / 2, 0], [0, s / 2], [s / 2, s / 2]]) cut(i + a, j + b, s / 2); }; for (let j = 0; j < TILE; j += 4) for (let i = 0; i < TILE; i += 4) cut(i, j, 4); return new THREE.BufferAttribute(new Uint16Array(out), 1); }
  for (let tz = 0; tz < F.nz; tz += TILE) for (let tx = 0; tx < F.nx; tx += TILE) {
    let near = 1e9, low = 1e9; for (let j = 0; j <= TILE; j += 4) for (let i = 0; i <= TILE; i += 4) { const o = (tz + j) * F.vx + tx + i; near = Math.min(near, F.info[o * 4 + 3]); low = Math.max(low === 1e9 ? -1e9 : low, F.H[o]); }
    if (low < F.L.water - 1.6) continue; // drowned out of sight
    const res = near > 12 ? 4 : 1, w = TILE / res + 1, pos = new Float32Array(w * w * 3), nn = new Float32Array(w * w * 3);
    for (let j = 0; j < w; j++) for (let i = 0; i < w; i++) { const a = tx + i * res, b = tz + j * res, o = (j * w + i) * 3, ex = res > 1 ? (i === 0 ? -1 : i === w - 1 ? 1 : 0) : 0, ez = res > 1 ? (j === 0 ? -1 : j === w - 1 ? 1 : 0) : 0; const h = F.H[b * F.vx + a] - (ex || ez ? 0.35 : 0); pos[o] = F.x0 + a + ex; pos[o + 1] = h; pos[o + 2] = F.z0 + b + ez; nor(a, b, n); nn[o] = n.x; nn[o + 1] = n.y; nn[o + 2] = n.z; }
    const g = keep(new THREE.BufferGeometry()); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.BufferAttribute(nn, 3)); g.setIndex(res === 1 ? adapt(tx, tz) : I[res]); g.computeBoundingSphere();
    const m = new THREE.Mesh(g, mat); m.receiveShadow = true; m.matrixAutoUpdate = false; g0.add(m);
    if (F.L.style === 'cliff' && near < 14) { // cliffs cast through a coarse stand-in, sunk a little so it never shades itself
      const c = TILE / 4 + 1, sp = new Float32Array(c * c * 3); for (let j = 0; j < c; j++) for (let i = 0; i < c; i++) { const a = tx + i * 4, b = tz + j * 4, o = (j * c + i) * 3; let h = 1e9; for (let q = -2; q <= 2; q += 2) for (let e = -2; e <= 2; e += 2) h = Math.min(h, F.H[Math.min(F.vz - 1, Math.max(0, b + q)) * F.vx + Math.min(F.vx - 1, Math.max(0, a + e))]); sp[o] = F.x0 + a; sp[o + 1] = h - 0.5; sp[o + 2] = F.z0 + b; }
      const sg = keep(new THREE.BufferGeometry()); sg.setAttribute('position', new THREE.BufferAttribute(sp, 3)); sg.setIndex(I[4]); const sm = new THREE.Mesh(sg, casterMat()); sm.castShadow = true; sm.matrixAutoUpdate = false; sm.name = 'caster'; g0.add(sm);
    }
  }
  root.add(g0); return g0;
}
