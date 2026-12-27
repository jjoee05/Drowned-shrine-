// The ground you see: culled 32 m tiles over the same grid heightAt() reads, blending turf, earth, rock, moss and paving.
import * as THREE from 'three';
import { PALETTE as P, GLOW } from '../core/art.js';
import { groundTextures } from './textures.js';
import { GRASS_A, GRASS_B } from './grass.js';
import { U, HEAL_GLSL, patch, keep } from './shared.js';

export function fieldTexture(F) { // r height, g path, b wetness, a grass
  const d = new Uint16Array(F.vx * F.vz * 4), h = THREE.DataUtils.toHalfFloat; for (let i = 0; i < F.vx * F.vz; i++) { d[i * 4] = h(F.H[i]); d[i * 4 + 1] = h(F.info[i * 4]); d[i * 4 + 2] = h(F.info[i * 4 + 1]); d[i * 4 + 3] = h(F.info[i * 4 + 2]); }
  const t = new THREE.DataTexture(d, F.vx, F.vz, THREE.RGBAFormat, THREE.HalfFloatType); t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; return keep(t);
}
export function fieldUniforms(F, tex) { return { tField: { value: tex }, uField: { value: new THREE.Vector4(F.x0, F.z0, F.vx, F.vz) }, uWater: { value: F.level ?? F.L.water } }; }

export function terrainMaterial(F, fu, look = {}) {
  const T = groundTextures(!F.sharp), m = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.95, metalness: 0 }), c = (x) => ({ value: x });
  const G = P.grass.clone().lerp(P.gold, F.L.grassTint * 0.15), un = { tCol: c(T.col), tNor: c(T.nor), ...fu, uSeed: c(F.L.seed), uGrassA: c(GRASS_A(G)), uGrassB: c(GRASS_B(G)), uEarth: c(P.earth), uRock: c(look.rock || P.stone), uRockD: c(P.stoneDark), uMoss: c(P.moss), uPave: c(look.paveColor || P.stone.clone().lerp(P.earth, 0.12)), uMossy: c(look.mossy ?? 1), uBare: c(look.grass === 0 ? 1 : 0), uPaved: c(look.paved ?? 0), tNorm: c(look.normals), uFlat: c(look.own ? 0 : 1), uWall: c(look.wall || 0), uSlabs: c(look.slabs ? 1 : 0), uBank: c(F.L.style === 'marsh' || F.L.style === 'lake' ? 1 : 0), uFlash: U.uFlash, uCer: c(P.ceramic), uBrass: c(P.brass), uPaveL: c(look.hex ? 5 : 4), uPaveS: c(look.hex ? 0.17 : 0.27), uSeamCol: c(P.safe.clone().multiplyScalar(GLOW.seam)), uSeams: c(look.seams || 0), uTime: U.uTime, uWake: U.uWake, uHeal: U.uHeal, uRings: c((look.rings || []).concat(Array(6).fill(new THREE.Vector4(0, 0, 0, 0))).slice(0, 6)) };
  return keep(patch(m, 'terrain14', (s) => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vWp; varying vec3 vWn;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvWp = (modelMatrix * vec4(position,1.0)).xyz; vWn = normal;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', /* glsl */`#include <common>
precision highp sampler2DArray; varying vec3 vWp; varying vec3 vWn; uniform sampler2DArray tCol, tNor; uniform sampler2D tField; uniform vec4 uField; uniform sampler2D tNorm; uniform float uFlat, uPaveL, uPaveS, uBare, uWater, uMossy, uPaved, uSeams, uTime, uWake, uSeed; uniform vec3 uGrassA, uGrassB, uEarth, uRock, uRockD, uMoss, uPave, uSeamCol; uniform vec4 uRings[6];
${HEAL_GLSL}
float gWet, gRough, gAo, gMetal = 0.0; vec3 gPl = vec3(0.0); float gPud = 0.0; uniform float uWall, uFlash, uBank, uSlabs; uniform vec3 uCer, uBrass; vec3 gN; vec3 gSeam;
vec4 lay(vec2 uv, float l){ return texture(tCol, vec3(uv, l)); }
vec3 nrm(vec2 uv, float l){ return texture(tNor, vec3(uv, l)).xyz; }`)
      .replace('#include <map_fragment>', /* glsl */`
vec2 p = vWp.xz; vec4 fd = texture2D(tField, (p - uField.xy + 0.5) / uField.zw); vec4 wt4 = texture2D(tNorm, (p - uField.xy + 0.5) / uField.zw); vec3 wt = wt4.xyz; float wtA = mix(1.0, wt4.a, uFlat); vec3 wn = normalize(mix(vWn, vec3(wt.x * 2.0 - 1.004, wt.y, wt.z * 2.0 - 1.004), uFlat));
vec2 r1 = mat2(0.8, -0.6, 0.6, 0.8) * p; float macro = lay(r1 * 0.021, 2.0).g, mid = lay(p * 0.083 + 0.3, 3.0).b;
float slope = 1.0 - wn.y; float far = smoothstep(18.0, 60.0, distance(cameraPosition, vWp));
// turf
vec4 g0 = lay(p * 0.5, 0.0), g1 = lay(r1 * 0.13, 0.0); float gt = mix(g0.r, g1.r, 0.35 + 0.4 * far);
vec3 turf = mix(uGrassA, uGrassB, clamp(gt * 0.9 + (macro - 0.5) * 1.3 + (g1.g - 0.5) * 0.5, 0.0, 1.0)) * (0.34 + 0.86 * gt);
{ float worn = smoothstep(0.5, 0.74, lay(p * 0.045 + 0.37, 3.0).b * 0.62 + mid * 0.42); vec4 lf = lay(p * 0.9 + 0.21, 1.0); float leafs = smoothstep(0.62, 0.8, lf.r) * smoothstep(0.42, 0.66, lay(p * 0.021 + 0.61, 3.0).b); turf = mix(turf, uEarth * (0.42 + 1.0 * gt), worn * 0.6 * (1.0 - uWall)); turf = mix(turf, mix(uEarth, uGrassB, 0.25) * vec3(1.9, 1.25, 0.6) * (0.5 + 0.9 * lf.b), leafs * 0.55 * (1.0 - uWall)); } // bare patches, and last year's leaves
vec3 nT = nrm(p * 0.5, 0.0);
// earth
vec4 e0 = lay(p * 0.42, 1.0); e0.g *= smoothstep(0.4, 0.68, lay(p * 0.037 + 0.7, 3.0).b * 0.6 + macro * 0.5); vec4 e1 = lay(r1 * 0.11, 1.0); vec3 earth = mix(uEarth * 0.6, uEarth * 1.55, mix(e0.r, e1.r, 0.35)); earth = mix(earth, uRock * (0.5 + 0.6 * e0.r), e0.g * 0.75); vec3 nE = nrm(p * 0.42, 1.0);
// rock, projected from the side so cliffs never stretch
vec3 aw = pow(abs(wn), vec3(5.0)); aw /= aw.x + aw.y + aw.z; vec2 ux = vWp.zy * 0.2, uz = vWp.xy * 0.2, uy = p * 0.2;
vec4 k0 = lay(ux, 2.0) * aw.x + lay(uz, 2.0) * aw.z + lay(uy, 2.0) * aw.y; vec4 k1 = lay(ux * 0.27 + 0.4, 2.0) * aw.x + lay(uz * 0.27, 2.0) * aw.z + lay(uy * 0.27, 2.0) * aw.y;
float bed = sin(vWp.y * (1.3 + macro) + k1.r * 9.0 + p.x * 0.12) * 0.5 + 0.5; float kt = k0.r * 0.55 + k1.r * 0.45; float crk = smoothstep(0.3, 0.12, k0.b) * 0.55 + smoothstep(0.34, 0.16, k1.b) * 0.45; vec3 rock = mix(uRockD * 0.85, uRock * 0.98, smoothstep(0.2, 0.9, kt)) * (1.0 - crk * 0.55) * (0.86 + 0.2 * bed * (0.4 + k1.b)) * (0.8 + 0.4 * lay(vWp.xz * 0.013 + vWp.y * 0.02, 3.0).b) * mix(vec3(1.0), vec3(1.12, 1.0, 0.86), k1.g); rock *= mix(vec3(1.08, 0.98, 0.86), vec3(0.86, 0.95, 1.05), smoothstep(0.35, 0.65, lay(vec2(p.x + p.y, vWp.y * 2.2) * 0.017, 3.0).b)); vec3 nKx = nrm(ux, 2.0), nKz = nrm(uz, 2.0), nKy = nrm(uy, 2.0);
// moss
vec4 m0 = lay(p * 0.55, 3.0); vec3 moss = mix(uMoss * 0.45, mix(uMoss, uGrassB, 0.35) * 1.15, m0.r) * (0.85 + 0.3 * macro); vec3 nM = nrm(p * 0.55, 3.0);
// weights, sharpened by each layer's own height
float wR = smoothstep(0.16 + uBank * 0.13, 0.34 + uBank * 0.16, slope + (k0.b - 0.5) * 0.16 + (macro - 0.5) * 0.1);
float bank = uBank * smoothstep(0.09, 0.26, slope + (k0.b - 0.5) * 0.12) * (1.0 - smoothstep(0.7, 2.6, vWp.y - uWater)); float path = clamp(fd.g, 0.0, 1.0), wet = clamp(fd.b, 0.0, 1.0); float wE = max(smoothstep(0.3, 0.62, path + (e0.b - 0.4) * 0.5 - (g0.b - 0.4) * 0.35), smoothstep(0.35, 0.8, wet + (mid - 0.5) * 0.5)); wE = max(wE, bank * 0.8);
float kn = wR * 1.25 * (1.0 - far * 0.5); float bare = (1.0 - smoothstep(0.08, 0.35, fd.a)); float wM = uMossy * bare * smoothstep(0.42, 0.6, mid * 0.6 + macro * 0.5 + (m0.b - 0.5) * 0.3) * (1.0 - wE * 0.8);
turf = mix(turf, earth * 0.8 + rock * 0.2, uBare); vec3 col = mix(turf, moss, clamp(wM, 0.0, 1.0)); vec3 nn = mix(mix(nT, nE, uBare), nM, wM); gRough = 0.95;
float road = (1.0 - uPaved) * (1.0 - uSlabs) * (1.0 - uWall); float rut = road * smoothstep(0.2, 0.0, abs(path - 0.62)) * smoothstep(0.35, 0.6, macro + (e1.r - 0.5) * 0.5); vec4 big = lay(r1 * 0.17 + 0.3, 1.0); earth = mix(earth, uRock * (0.35 + 0.75 * big.r), big.g * 0.6 * road); earth *= 1.0 - rut * 0.38; earth = mix(earth, moss * 0.75, road * smoothstep(0.55, 0.75, mid + (0.5 - abs(path - 0.45)) * 0.35) * 0.65); float pud = road * smoothstep(0.72, 0.9, path + rut * 0.25) * smoothstep(0.6, 0.72, lay(p * 0.045 + 0.1, 3.0).b + rut * 0.12 - e0.b * 0.12); gPud = pud;
col = mix(col, earth, wE); nn = mix(nn, nE, wE); nn = mix(nn, vec3(0.5, 0.5, 1.0), pud);
// paving on paths, and on ringed courts: xz centre, radius, kind
float pv = uPaved * smoothstep(0.45, 0.75, path); float ringLine = 0.0, court = 0.0;
for (int i = 0; i < 6; i++) { vec4 R = uRings[i]; if (R.z < 0.5) continue; vec2 q = p - R.xy; float rr = length(q); float in_ = 1.0 - smoothstep(R.z - 0.8, R.z + 0.3, rr + (mid - 0.5) * 2.2); court = max(court, in_ * R.w);
  float a = atan(q.y, q.x); float band = abs(fract(rr / 3.4) - 0.5) * 3.4; float w = fwidth(rr) + 0.012; float ln = 1.0 - smoothstep(0.02, 0.02 + w, abs(band - 1.62)); float seg = step(0.32, fract(a * 6.0 / 6.2832 * floor(1.0 + rr / 7.0) + floor(rr / 3.4) * 0.37)); ringLine = max(ringLine, ln * seg * in_ * step(3.0, rr)); }
float farS = distance(cameraPosition, vWp); if (uSlabs > 0.5) { pv = path * smoothstep(38.0, 50.0, farS); float bed = smoothstep(0.3, 0.6, path) * (1.0 - smoothstep(38.0, 50.0, farS)); vec3 bc = mix(earth * 0.62, moss * 0.85, smoothstep(0.42, 0.62, mid * 0.65 + macro * 0.4)); col = mix(col, bc, bed); nn = mix(nn, mix(nE, nM, 0.4), bed); }
pv = max(pv, uWall * 0.95 * smoothstep(0.24, 0.4, macro * 0.6 + mid * 0.45)); pv = max(pv, court * (0.75 + 0.25 * step(0.35, macro)) * (1.0 - uSlabs));
vec2 vp = p * uPaveS + (vec2(mid, macro) - 0.5) * 0.04; vec4 v0 = lay(vp, uPaveL); vec3 nV = mix(vec3(0.5, 0.5, 1.0), nrm(vp, uPaveL), 0.85); float joint = v0.g, sid = v0.a, old = uMossy * smoothstep(0.42, 0.7, mid * 0.6 + macro * 0.5);
vec3 pave = mix(uPave * 0.5, uPave * 1.15, v0.r + (macro - 0.5) * 0.45); vec3 jc = mix(earth * 0.8, mix(moss, turf, 0.35), clamp(uMossy * 1.1, 0.0, 1.0)); float sunk = step(sid, 0.13 + 0.34 * old) * uMossy; float over = smoothstep(0.5, 0.78, mid * 0.5 + macro * 0.45 + joint * 0.3 + sunk * 0.28); pave = mix(mix(pave, jc, joint * 0.8), jc, over * uMossy);
pv = smoothstep(0.25, 0.6, pv + (v0.b - 0.5) * 0.45 - sunk * (0.25 + old * 0.75)); col = mix(col, pave, pv); nn = mix(nn, nV, pv * (1.0 - over * 0.6)); gRough = mix(gRough, mix(0.82, 0.34 + 0.3 * v0.r, uWall), pv); if (uWall > 0.0) { float low = smoothstep(0.55, 0.66, lay(p * 0.031 + 0.15, 3.0).b * 0.8 + macro * 0.25); float sunkP = step(0.62, sid + low * 0.45); col = mix(col, mix(uCer * 2.2, uCer * 5.0, v0.r * v0.r + sid * 0.35) * (1.0 - joint * 0.75) * mix(1.0, 0.62, sunkP), pv * 0.8); gPud = pv * low * sunkP * smoothstep(0.62, 0.35, v0.b); nn = mix(nn, vec3(0.5, 0.5, 1.0), gPud); float creep = smoothstep(0.55, 0.8, mid * 0.6 + macro * 0.3 + (1.0 - wtA) * 1.1); col = mix(col, moss * 0.8, creep * 0.85); gRough = mix(gRough, 0.95, creep); float inlay = step(0.8, sid) * smoothstep(0.5, 0.62, v0.g + smoothstep(0.35, 0.5, joint)); col = mix(col, uBrass * 0.7, inlay * pv * 0.55); }
gSeam = uSeamCol * ringLine * max(pv, court * uSlabs) * uSeams * (0.35 + 0.65 * uWake) * (0.7 + 0.3 * sin(uTime * 0.8 + length(p) * 0.4));
col = mix(col, col * 0.35, ringLine * pv * uSeams * 0.5);
vec2 hl = healed(p); { vec2 vq = p * 0.55 + (vec2(mid, macro) - 0.5) * 1.6; float vn = abs(lay(vq * 0.12, 2.0).g - 0.5) * 2.0; float vein = smoothstep(0.075, 0.0, vn) * smoothstep(0.35, 0.6, mid); gSeam += uSeamCol * (hl.y * 0.55 + vein * hl.x * 0.55 * (0.7 + 0.3 * sin(uTime * 0.9 + p.x + p.y))); col = mix(col, col * vec3(0.86, 1.12, 0.92), hl.x * 0.7); }
rock = mix(rock, mix(earth * 0.9, moss * 1.1, smoothstep(0.35, 0.6, mid)) + rock * 0.22, uBank * 0.68 * (1.0 - smoothstep(2.6, 5.0, vWp.y - uWater)));
if (uWall > 0.0 && wR > 0.01) { // the machine's own walls: plates, brass trim, and bands of light that climb one level for each room woken
 vec2 wx = vec2(vWp.z, vWp.y), wz = vec2(vWp.x, vWp.y); float side = aw.x / max(aw.x + aw.z, 1e-3); vec4 pl = mix(lay(wz * 0.12, 5.0), lay(wx * 0.12, 5.0), side); vec3 pnx = nrm(wx * 0.12, 5.0) * 2.0 - 1.0, pnz = nrm(wz * 0.12, 5.0) * 2.0 - 1.0; float along = mix(vWp.x, vWp.z, step(0.5, side));
 float big2 = lay(vec2(along * 0.011 + 0.3, vWp.y * 0.016), 3.0).b; float gone = smoothstep(0.62, 0.67, big2 * 0.8 + (k1.r - 0.5) * 0.12 + (pl.r - 0.5) * 0.4 + 0.08 - pl.g * 0.1) * uWall; float lv = (vWp.y - 2.3) / 3.9, fl = floor(lv + 0.5), dy = abs(lv - fl) * 3.9, onb = step(-0.5, fl) * step(fl, 3.5), fw = fwidth(vWp.y) * 1.2; float trim = (1.0 - smoothstep(0.24, 0.24 + fw, dy)) * onb, slot = (1.0 - smoothstep(0.075, 0.075 + fw, dy)) * onb;
 vec3 plate = mix(uCer * 1.5, uCer * 3.6, pl.r) * (1.0 - pl.g * 0.7); plate = mix(plate, uBrass * (0.55 + 0.6 * k0.r), trim * (1.0 - slot)); plate = mix(plate, uCer * 0.5, slot); plate = mix(plate, moss * 0.8, smoothstep(0.6, 0.8, mid + (1.0 - smoothstep(0.0, 3.0, vWp.y)) * 0.25) * 0.7);
 float keep = 1.0 - gone; float awake = smoothstep(fl * 0.25 + 0.02, fl * 0.25 + 0.24, uWake); float dash = step(0.16, fract(along * 0.42 + fl * 0.37)) * (0.75 + 0.25 * sin(along * 0.5 - uTime * 1.6 + fl)); gSeam += uSeamCol * slot * dash * keep * wR * (0.07 + 1.25 * awake + uFlash);
 rock *= mix(1.0, 0.34 + 0.2 * k0.r, uWall); rock = mix(rock, plate, keep); // behind a lost plate it is damp and dark, not pale stone
 gRough = mix(gRough, mix(0.42, 0.95, gone), wR); gMetal = trim * (1.0 - slot) * keep * wR * step(0.35, k0.r); kn *= mix(1.0, 0.0, keep); gPl = (vec3(0.0, pnx.y, pnx.x) * side + vec3(pnz.x, pnz.y, 0.0) * (1.0 - side)) * keep * wR * 0.7; }
col = mix(col, rock, wR); // moss creeping over the top of rock
float cap = wR * max(max(smoothstep(0.52, 0.72, wn.y + (k0.b - 0.5) * 0.5), smoothstep(0.7, 0.5, wtA + (k1.b - 0.4) * 0.6) * 0.45), crk * smoothstep(0.35, 0.6, mid) * 0.75) * uMossy * (1.0 - uWall); col = mix(col, moss, cap * 0.85);
// wet shore: darker and shinier, then the bed fades to deep colour
float shore = 1.0 - smoothstep(0.0, 0.45, vWp.y - uWater + (e0.b - 0.5) * 0.25); gWet = max(shore, wet * wE * 0.45); gWet = max(gWet, max(gPud, smoothstep(0.55, 0.95, wet) * wR * (1.0 - uWall) * 0.9)); col *= mix(1.0, 0.5, gWet); col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(0.5, 0.42, 0.3), gPud * 0.9); gRough = mix(gRough, 0.3, gWet * 0.85); gRough = mix(gRough, 0.17, gPud);
col *= mix(0.86, 1.12, macro); gAo = mix(1.0, nn.z, 0.85) * mix(1.0, wtA, 0.8);
vec3 bn = vec3((nn.xy * 2.0 - 1.0), 0.0) * (1.0 - far * 0.6); vec3 pn = normalize(wn + vec3(bn.x, 0.0, bn.y) * 0.95 * (1.0 - wR)
  + gPl + kn * (vec3(0.0, nKx.y * 2.0 - 1.0, nKx.x * 2.0 - 1.0) * aw.x + vec3(nKz.x * 2.0 - 1.0, nKz.y * 2.0 - 1.0, 0.0) * aw.z + vec3(nKy.x * 2.0 - 1.0, 0.0, nKy.y * 2.0 - 1.0) * aw.y)); gN = pn;
diffuseColor.rgb = col * gAo;`)
      .replace('#include <roughnessmap_fragment>', 'float roughnessFactor = gRough;')
      .replace('#include <metalnessmap_fragment>', 'float metalnessFactor = gMetal;')
      .replace('#include <normal_fragment_maps>', 'normal = normalize((viewMatrix * vec4(gN, 0.0)).xyz);')
      .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\ntotalEmissiveRadiance += gSeam;');
  }, un));
}

// Right-triangle mesh over the whole field: big triangles where the ground is plain, small ones where it bends, and never a crack between them.
// tol(edge distance) is the height error allowed, in metres.
export function rtin(F, tol, cut = 1e9) {
  const n = Math.max(F.nx, F.nz) > 256 ? 512 : 256, w = n + 1, H = (x, z) => F.H[Math.min(F.vz - 1, z) * F.vx + Math.min(F.vx - 1, x)], err = new Float32Array(w * w), scale = new Float32Array(w * w);
  for (let z = 0; z < w; z++) for (let x = 0; x < w; x++) scale[z * w + x] = x < F.vx && z < F.vz ? 1 / tol(F.info[(z * F.vx + x) * 4 + 3]) : 0.5;
  const total = n * n * 2 - 2, parents = total - n * n;
  for (let i = total - 1; i >= 0; i--) { let id = i + 2, ax = 0, ay = 0, bx = 0, by = 0, cx = 0, cy = 0; if (id & 1) bx = by = cx = n; else ax = ay = cy = n; while ((id >>= 1) > 1) { const mx = (ax + bx) >> 1, my = (ay + by) >> 1; if (id & 1) { bx = ax; by = ay; ax = cx; ay = cy; } else { ax = bx; ay = by; bx = cx; by = cy; } cx = mx; cy = my; }
    const mx = (ax + bx) >> 1, my = (ay + by) >> 1, x3 = mx + my - ay, y3 = my + ax - mx, m = my * w + mx, e = Math.abs((H(ax, ay) + H(bx, by)) / 2 - H(mx, my)) * scale[m]; err[m] = Math.max(err[m], e); if (i < parents) err[m] = Math.max(err[m], err[((ay + cy) >> 1) * w + ((ax + cx) >> 1)], err[((by + cy) >> 1) * w + ((bx + cx) >> 1)]); void x3; void y3; }
  const tiles = new Map(), T = 192, emit = (ax, ay, bx, by, cx, cy) => { const im = Math.min(F.vx - 1, ax), jm = Math.min(F.vz - 1, ay); if (F.info[(jm * F.vx + im) * 4 + 3] > cut) return; if ((ax >= F.nx && bx >= F.nx && cx >= F.nx) || (ay >= F.nz && by >= F.nz && cy >= F.nz)) return; if (Math.max(H(ax, ay), H(bx, by), H(cx, cy)) < F.L.water - 2.4 && F.L.style !== 'hall') return; const k = (Math.floor((ax + bx + cx) / 3 / T) << 8) | Math.floor((ay + by + cy) / 3 / T); let t = tiles.get(k); if (!t) tiles.set(k, (t = [])); t.push(ax, ay, bx, by, cx, cy); };
  const walk = (ax, ay, bx, by, cx, cy) => { const mx = (ax + bx) >> 1, my = (ay + by) >> 1; if (Math.abs(ax - cx) + Math.abs(ay - cy) > 1 && err[my * w + mx] > 1) { walk(cx, cy, ax, ay, mx, my); walk(bx, by, cx, cy, mx, my); } else emit(ax, ay, bx, by, cx, cy); };
  walk(0, 0, n, n, n, 0); walk(n, n, 0, 0, 0, n); return { tiles, H };
}
let caster = null; const casterMat = () => (caster ||= new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false, side: THREE.DoubleSide, fog: false }));
export function buildTerrain(F, mat, root) {
  const mesh = (R, m, dy, name) => { for (const t of R.tiles.values()) { const at = new Map(), p = [], idx = []; for (let i = 0; i < t.length; i += 6) { const v = []; for (let k = 0; k < 3; k++) { const x = t[i + k * 2], z = t[i + k * 2 + 1], id = z * 1024 + x; let o = at.get(id); if (o === undefined) { o = p.length / 3; at.set(id, o); p.push(F.x0 + x, R.H(x, z) + dy, F.z0 + z); } v.push(o); } const [a, b, c] = v, up = (p[b * 3 + 2] - p[a * 3 + 2]) * (p[c * 3] - p[a * 3]) - (p[b * 3] - p[a * 3]) * (p[c * 3 + 2] - p[a * 3 + 2]); up > 0 ? idx.push(a, b, c) : idx.push(a, c, b); }
    const g = keep(new THREE.BufferGeometry()); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(new Float32Array(p.length).map((_, i) => (i % 3 === 1 ? 1 : 0)), 3)); g.setIndex(idx); g.computeBoundingSphere(); g.userData.noLod = true; const o = new THREE.Mesh(g, m); o.name = name; o.matrixAutoUpdate = false; root.add(o); if (name === 'caster') { o.castShadow = true; g.userData.noLod = true; g.setDrawRange(0, 0); o.onBeforeShadow = () => g.setDrawRange(0, Infinity); o.onAfterShadow = () => g.setDrawRange(0, 0); } else o.receiveShadow = true; } };
  mesh(rtin(F, (e) => (e < 1 ? 0.03 : e < 6 ? 0.06 + (e - 1) * 0.05 : Math.min(1.8, 0.31 + (e - 6) * 0.055)) * (e > 1.6 && F.L.style === 'cliff' ? 2.6 : 1)), mat, 0, 'terrain');
  if (F.L.style === 'cliff') mesh(rtin(F, (e) => (e < 22 ? 1.7 : 60), 30), casterMat(), -0.9, 'caster'); // cliffs cast through a coarse, sunken stand-in
}
// Smooth normals live in a texture, so shading stays fine however few triangles carry it
export function normalTexture(F) { const d = new Uint8Array(F.vx * F.vz * 4), q = (a, b) => F.H[Math.min(F.vz - 1, Math.max(0, b)) * F.vx + Math.min(F.vx - 1, Math.max(0, a))]; for (let j = 0; j < F.vz; j++) for (let i = 0; i < F.vx; i++) { const x = q(i - 1, j) - q(i + 1, j), z = q(i, j - 1) - q(i, j + 1), l = Math.hypot(x, 2, z), o = (j * F.vx + i) * 4; d[o] = 128 + x / l * 127; d[o + 1] = 2 / l * 255; d[o + 2] = 128 + z / l * 127; let hol = 0; for (const [a, b] of [[3, 0], [-3, 0], [0, 3], [0, -3], [6, 6], [-6, -6], [6, -6], [-6, 6]]) hol += Math.max(-1, Math.min(4, q(i + a, j + b) - q(i, j))); d[o + 3] = 255 * Math.min(1, Math.max(0.35, 1 - hol * 0.026)); } const t = new THREE.DataTexture(d, F.vx, F.vz); t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true; return keep(t); }
