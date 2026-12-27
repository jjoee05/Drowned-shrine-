// Leaded glass that builds itself out of the air, and breaks: a rose window for the Mirror, a vault for the Kaleidoscope.
// Every cell is its own piece with its own path, moved in the shader. One draw call each.
import * as THREE from 'three';
import { MAGIC, PALETTE, rng } from '../../core/art.js';
const cache = {};
function pack(cells, seed) { // cells: lists of corner points. Each becomes a fan with a bright cut edge.
  const p = [], mid = [], rnd = [], edge = [], r = rng(seed);
  for (const c of cells) { const m = c.reduce((a, q) => a.map((v, i) => v + q[i] / c.length), [0, 0, 0]), R = [r(), r(), r(), r()], put = (q, e) => { p.push(...q); mid.push(...m); rnd.push(...R); edge.push(e); }; for (let i = 0; i < c.length; i++) { put(m, 0); put(c[i], 1); put(c[(i + 1) % c.length], 1); } }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setAttribute('mid', new THREE.Float32BufferAttribute(mid, 3)); g.setAttribute('rnd', new THREE.Float32BufferAttribute(rnd, 4)); g.setAttribute('edge', new THREE.Float32BufferAttribute(edge, 1)); g.computeVertexNormals(); return g;
}
const MAKE = {
  rose() {
    const cells = [], R = 1.72, bow = (x, y) => [x, y, -0.12 * (x * x + y * y)], at = (r, a) => bow(Math.sin(a) * r * R, Math.cos(a) * r * R), T = Math.PI * 2, gap = (r, a0, a1, r1) => { const g = 0.012 / Math.max(0.12, r); return [a0 + g, a1 - g, r + 0.008, r1 - 0.008]; };
    cells.push(Array.from({ length: 9 }, (_, i) => at(0.13, i / 9 * T)));
    for (let i = 0; i < 9; i++) { const a = i / 9 * T, w = T / 18; cells.push([at(0.15, a - w * 0.9), at(0.32, a - w * 0.86), at(0.42, a), at(0.32, a + w * 0.86), at(0.15, a + w * 0.9)]); cells.push([at(0.18, a + w), at(0.33, a + w * 1.12), at(0.44, a + w * 1.9), at(0.5, a + w), at(0.44, a + w * 0.1), at(0.33, a + w * 0.88)]); }
    for (let i = 0; i < 18; i++) { const a = i / 18 * T, w = T / 36, big = i % 2; cells.push([at(0.52, a - w * 0.92), at(big ? 0.72 : 0.68, a - w * 0.94), at(big ? 0.82 : 0.72, a), at(big ? 0.72 : 0.68, a + w * 0.94), at(0.52, a + w * 0.92), at(big ? 0.49 : 0.47, a)]); }
    for (let i = 0; i < 27; i++) { const [a0, a1, r0, r1] = gap(0.84, i / 27 * T, (i + 1) / 27 * T, i % 3 ? 0.98 : 1.09); cells.push([at(r0, a0), at(i % 3 ? r1 : 0.97, a0), at(r1, (a0 + a1) / 2), at(i % 3 ? r1 : 0.97, a1), at(r0, a1)]); }
    return pack(cells, 11);
  },
  // Closes round one body: small cells, tall and narrow once it is scaled.
  cocoon() {
    const g = new THREE.IcosahedronGeometry(1, 2), P = g.attributes.position, cells = []; for (let i = 0; i < P.count; i += 3) { const t = [0, 1, 2].map((k) => [P.getX(i + k), P.getY(i + k), P.getZ(i + k)]), m = [0, 1, 2].map((k) => (t[0][k] + t[1][k] + t[2][k]) / 3), out = 1 + ((i * 7) % 5) * 0.02; cells.push(t.map((q) => q.map((v, k) => (m[k] + (v - m[k]) * 0.9) * out))); } g.dispose(); return pack(cells, 8);
  },
  vault() {
    const g = new THREE.IcosahedronGeometry(1, 3), P = g.attributes.position, cells = []; for (let i = 0; i < P.count; i += 3) { const t = [0, 1, 2].map((k) => [P.getX(i + k), P.getY(i + k), P.getZ(i + k)]), m = [0, 1, 2].map((k) => (t[0][k] + t[1][k] + t[2][k]) / 3); if (m[1] < 0.03) continue; cells.push(t.map((q) => q.map((v, k) => m[k] + (v - m[k]) * 0.93))); } g.dispose(); return pack(cells, 5);
  },
};
const NOISE = 'float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); } float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }';
const vertexShader = /* glsl */`
attribute vec3 mid; attribute vec4 rnd; attribute float edge; uniform float uTime, uBuild, uBreak, uFall, uSize, uCount, uSpread; uniform vec4 uHit; uniform vec3 uGoal[6], uDir;
varying vec3 vN, vV, vL; varying vec4 vR; varying float vE, vHot, vSide;
vec3 spin(vec3 v, vec3 ax, float a) { float s = sin(a), c = cos(a); return v * c + cross(ax, v) * s + ax * dot(ax, v) * (1.0 - c); }
void main() {
  float k = clamp(uBuild * 1.7 - rnd.x * 0.7, 0.0, 1.0), in1 = 1.0 - pow(1.0 - k, 3.0), over = in1 + sin(k * 3.14159) * 0.16; vec3 ax = normalize(rnd.xyz - 0.5 + 0.001), out1 = normalize(mid + vec3(0.0001)); vec3 v = position - mid, n = normal;
  float turn = (1.0 - in1) * (4.0 + rnd.y * 5.0) + uBreak * (5.0 + rnd.z * 12.0) + uFall * (3.0 + rnd.y * 9.0) + sin(uTime * (0.7 + rnd.y) + rnd.x * 40.0) * 0.045; v = spin(v, ax, turn); n = spin(n, ax, turn);
  float wave = uHit.w * exp(-pow(length(mid - uHit.xyz) * 1.6 - (1.0 - uHit.w) * 5.0, 2.0) * 1.6); vHot = wave + (1.0 - in1) * 0.8 + uFall * 1.2;
  vec3 m = mid * mix(1.0, over, 0.6) + (out1 * 0.5 + vec3((rnd.xy - 0.5) * 1.6, uDir.z > 0.5 ? 0.3 + rnd.z * 1.3 : (rnd.z - 0.5) * 1.6)) * uSpread * (1.0 - in1) + uDir * wave * 0.22; m += (out1 * (0.6 + rnd.w) + uDir * (0.8 + rnd.y * 1.6) + (rnd.zxy - 0.5) * 1.3) * uBreak * uSpread * 1.25; m.y -= uBreak * uBreak * 1.9 * uSpread;
  vec3 p = (m + v * mix(0.15, 1.0, in1) * (1.0 - uBreak * uBreak)) * uSize; vec4 w = modelMatrix * vec4(p, 1.0);
  if (uFall > 0.0 && uCount > 0.0) { vec3 g = uGoal[int(mod(floor(rnd.w * 97.0), uCount))]; float f = clamp(uFall * 1.35 - rnd.x * 0.35, 0.0, 1.0); f = f * f * f; vec3 c = (modelMatrix * vec4(m * uSize, 1.0)).xyz; w.xyz = mix(w.xyz, g + (w.xyz - c) * 0.55, f); }
  vN = normalize(mat3(modelMatrix) * n); vV = cameraPosition - w.xyz; vSide = dot(normalize(vV), normalize(mat3(modelMatrix) * uDir)); vL = mid; vR = rnd; vE = edge; gl_Position = projectionMatrix * viewMatrix * w;
}`;
const fragmentShader = /* glsl */`
uniform vec3 uA, uB, uC, uSky, uLow, uSun; uniform float uTime, uAlpha, uHdr, uFlash; varying vec3 vN, vV, vL; varying vec4 vR; varying float vE, vHot, vSide;
${NOISE}
void main() {
  float dist = length(vV), near = smoothstep(0.8, 2.6, dist); vec3 V = vV / dist, N = normalize(vN); if (dot(N, V) < 0.0) N = -N; N = normalize(N + (vec3(ns(vL.xy * 9.0 + vR.x * 9.0), ns(vL.yx * 9.0 + 4.0), ns(vL.zy * 8.0)) - 0.5) * 0.22);
  float fr = pow(1.0 - max(0.0, dot(N, V)), 3.0), w = fwidth(vE), cut = smoothstep(0.90 - w, 0.93, vE), lead = smoothstep(0.985 - w * 1.5, 1.0, vE); vec3 r = reflect(-V, N);
  vec3 tone = vR.y < 0.45 ? uA : vR.y < 0.78 ? uB : uC, env = mix(uLow, uSky, smoothstep(-0.2, 0.5, r.y + (ns(r.xz * 3.0 + vR.x * 5.0) - 0.5) * 0.4)); float glint = pow(max(0.0, dot(r, uSun)), 60.0) + 0.6 * pow(0.5 + 0.5 * sin(dot(r, vec3(5.0, 9.0, 4.0)) + uTime * 0.7 + vR.z * 6.0), 26.0);
  vec3 split = 0.5 + 0.5 * cos(6.2832 * (dot(N, V) * 1.3 + vR.x * 0.6 + vec3(0.0, 0.16, 0.36))); float streak = 0.7 + 0.5 * ns(vL.xy * vec2(3.0, 22.0) + vR.xy * 30.0);
  float hot = vHot + uFlash; vec3 deep = pow(tone, vec3(1.7)); vec3 col = mix(deep, tone, 0.5) * (0.34 + 0.5 * streak) + env * (0.03 + fr * 0.45) + split * tone * (0.14 + fr * 0.5) + vec3(1.0) * glint * 0.75 + mix(tone, vec3(1.0), 0.6) * (cut * 0.42 * uHdr + hot * 1.1 * uHdr * (0.35 + cut)); col = mix(col, uLow * 0.2, lead * 0.35);
  float seen = mix(0.36, 1.0, smoothstep(-0.25, 0.3, vSide)); /* from the caster's side you look through it, not at it */ float a = clamp((0.28 + 0.24 * streak * vR.z) * seen + fr * 0.4 * seen + cut * 0.4 + glint * 0.5 + hot * 0.4, 0.0, 0.96) * uAlpha * near; gl_FragColor = vec4(col * a, a);
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;
export function paneMaterial() {
  const G = MAGIC.glasswright; return new THREE.ShaderMaterial({ vertexShader, fragmentShader, side: THREE.DoubleSide, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true,
    uniforms: { uTime: { value: 0 }, uBuild: { value: 0 }, uBreak: { value: 0 }, uFall: { value: 0 }, uSize: { value: 1 }, uCount: { value: 0 }, uSpread: { value: 1.6 }, uAlpha: { value: 1 }, uHdr: { value: 1 }, uFlash: { value: 0 }, uHit: { value: new THREE.Vector4() }, uDir: { value: new THREE.Vector3(0, 0, 1) }, uGoal: { value: Array.from({ length: 6 }, () => new THREE.Vector3()) },
      uA: { value: G.edge }, uB: { value: new THREE.Color().copy(G.edge).lerp(MAGIC.stormbinder.edge, 0.8) }, uC: { value: new THREE.Color().copy(G.edge).lerp(PALETTE.sun ?? PALETTE.gold, 0.7) }, uSky: { value: PALETTE.foam }, uLow: { value: G.dark }, uSun: { value: new THREE.Vector3(0.4, 0.75, 0.5).normalize() } } });
}
export function makePanes(game, kind, size, spread = 1.6) {
  const mat = paneMaterial(), mesh = new THREE.Mesh(cache[kind] ||= MAKE[kind](), mat), u = mat.uniforms; u.uSize.value = size; u.uSpread.value = spread; mesh.frustumCulled = false; mesh.renderOrder = 16; mesh.onBeforeRender = (r) => { u.uHdr.value = r.getRenderTarget() ? 1.6 : 1; mat.uniformsNeedUpdate = true; }; game.scene.add(mesh);
  return { mesh, u, tick() { u.uTime.value = game.time % 900; }, dispose() { game.scene.remove(mesh); mat.dispose(); } };
}
