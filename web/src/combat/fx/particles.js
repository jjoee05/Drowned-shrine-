// One pooled, GPU-moved particle system: 4,000 particles in a single draw call.
// The CPU only writes a particle once, when it is born. The shader works out where it is from its age.
import * as THREE from 'three';
import { tint } from '../colors.js';
export const SHAPE = { dot: 0, spark: 1, shard: 2, bubble: 3, smoke: 4, feather: 5, star: 6 };
const CAP = 4000, STRIDE = 20;

const vertexShader = /* glsl */`
attribute vec4 a; attribute vec4 b; attribute vec4 c; attribute vec4 d; attribute vec4 e;
uniform float uTime; varying vec2 vUv; varying vec4 vCol; varying float vT; varying float vShape; varying float vSeed; varying float vNear;
void main() {
  float age = uTime - a.w, t = age / b.w;
  if (b.w <= 0.0 || age < 0.0 || t >= 1.0) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); return; }
  float k = max(e.x, 0.001), reach = (1.0 - exp(-k * age)) / k;
  vec3 p = a.xyz + b.xyz * reach; p.y -= 0.5 * d.z * age * age;
  vec3 v = b.xyz * exp(-k * age); v.y -= d.z * age;
  if (abs(d.z) < 3.0) { float ph = a.x * 5.1 + a.z * 3.7 + e.z * 9.0; vec3 curl = vec3(sin(p.y * 2.3 + uTime * 2.1 + ph), sin(p.x * 1.9 + ph * 1.7) * 0.6, cos(p.y * 2.0 - uTime * 1.8 + ph)); p += curl * min(age, 1.2) * 0.2; v += curl * 0.35; } // light things ride the air
  float size = mix(d.x, d.y, t);
  if (p.y < e.w + size * 0.25) { p.y = e.w + size * 0.25; v *= 0.0; }
  vec4 mv = viewMatrix * vec4(p, 1.0);
  if (d.w < 0.5 || d.w > 5.5) size = min(size, max(0.12, -mv.z * 0.34)); // a flash never fills a player's screen, however close the camera
  vNear = smoothstep(0.6 + size * 0.4, 1.9 + size, -mv.z);
  vec2 q = position.xy; vec2 off;
  vec3 vv = (viewMatrix * vec4(v, 0.0)).xyz; float sp = length(vv.xy);
  if (e.y > 0.0 && sp > 0.05) { vec2 dir = vv.xy / sp; off = dir * q.y * size * (1.0 + e.y * sp) + vec2(dir.y, -dir.x) * q.x * size; }
  else { float r = e.z * (age + 1.7) ; off = mat2(cos(r), sin(r), -sin(r), cos(r)) * q * size; }
  mv.xy += off; gl_Position = projectionMatrix * mv;
  if (d.w > 3.5 && d.w < 4.5) { vec4 n = projectionMatrix * vec4(mv.xy, min(mv.z + size * 1.3, -0.2), 1.0); gl_Position.z = n.z / n.w * gl_Position.w; } // smoke is drawn a little nearer, so the ground never slices it
  vUv = q * 2.0; vCol = c; if (-mv.z < 0.5 + size * 0.4) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); } vT = t; vShape = d.w; vSeed = fract(a.w * 13.7 + e.z * 3.1 + b.x * 7.3);
}`;
const fragmentShader = /* glsl */`
uniform float uTime, uHdr; varying vec2 vUv; varying vec4 vCol; varying float vT; varying float vShape; varying float vSeed; varying float vNear;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.13 + 7.1) * 0.29 + noise(p * 4.41 + 3.7) * 0.16; }
void main() {
  float r = max(1e-4, length(vUv)), m = 0.0, hot = 0.0, shade = 1.0, fade = 1.0 - vT * vT;
  if (vShape < 0.5) { float g = max(0.0, 1.0 - r); m = g * g * 0.45 + exp(-r * r * 26.0) * 0.9; hot = exp(-r * r * 60.0) * (0.8 + 0.4 * sin(vT * 40.0 + vSeed * 50.0)); }
  else if (vShape < 1.5) { float hd = 0.5 + 0.5 * vUv.y, w = mix(0.08, 0.4, hd * hd), q = abs(vUv.x) / w; m = exp(-q * q * 2.6) * smoothstep(0.0, 0.75, hd) * smoothstep(1.0, 0.86, hd); hot = exp(-q * q * 11.0) * pow(hd, 3.0) * smoothstep(1.0, 0.88, hd) * 0.9; }
  else if (vShape < 2.5) { float tri = max(abs(vUv.x) * (1.2 + vSeed) + vUv.y * 0.5, -vUv.y), in01 = smoothstep(0.62, 0.585, tri), face = step(vUv.x * 0.8 + (vSeed - 0.5) * 0.5, vUv.y * 0.35), flash = pow(0.5 + 0.5 * sin(vT * 30.0 + vSeed * 40.0 + face * 1.7), 18.0); m = in01 * (0.22 + 0.3 * face + 0.75 * smoothstep(0.47, 0.6, tri)); hot = in01 * flash * (0.35 + face) + in01 * smoothstep(0.56, 0.61, tri) * 0.35; }
  else if (vShape < 3.5) { // a bead of water: dark above, bright where the light gathers below, one hard glint
    float e = smoothstep(1.0, 0.88, r), low = smoothstep(-0.2, -0.95, vUv.y + vUv.x * 0.2); m = e * (0.06 + 0.7 * low * smoothstep(0.35, 0.95, r) + 0.3 * smoothstep(0.7, 0.98, r)); hot = smoothstep(0.24, 0.08, length((vUv - vec2(-0.3, 0.42)) * vec2(1.0, 1.4))) * 1.1 + e * low * 0.25; }
  else if (vShape < 4.5) { // billowing: lit from the upper left, thin at the rim, eaten away as it ages
    vec2 q = vUv * 1.7 + vSeed * 31.0 + vec2(0.0, -vT * 0.9); float n = fbm(q), l = fbm(q + vec2(-0.22, 0.26)), dens = smoothstep(0.12 + vT * 0.34, 0.85, (1.0 - r) * (0.45 + n * 1.35)); shade = 0.55 + clamp((n - l) * 3.4, -0.35, 0.75) + 0.25 * smoothstep(-0.8, 0.8, vUv.y - vUv.x); m = dens * 0.62; fade = smoothstep(0.0, 0.12, vT) * (1.0 - vT * vT); }
  else if (vShape > 5.5) { float an = atan(vUv.y, vUv.x), n = 0.0; for (int i = 0; i < 3; i++) { float k = float(i); n += pow(abs(cos(an * (2.0 + k) + vSeed * (11.0 + k * 7.0))), 34.0 + k * 30.0) * (1.0 - k * 0.22); } m = clamp(n * smoothstep(1.0, 0.1, r) + pow(max(0.0, 1.0 - r * 2.6), 1.5), 0.0, 1.0); hot = pow(max(0.0, 1.0 - r * 2.2), 1.2) + n * smoothstep(0.6, 0.0, r) * 0.7; fade = 1.0 - vT; }
  else { float w = 0.32 * (1.0 - vUv.y * vUv.y); m = smoothstep(w, w * 0.6, abs(vUv.x + 0.18 * vUv.y * vUv.y)); m *= 0.75 + 0.25 * step(0.06, abs(vUv.x + 0.18 * vUv.y * vUv.y)); }
  float al = clamp(m * fade, 0.0, 1.0); if (al < 0.004) discard;
  gl_FragColor = vec4((vCol.rgb * shade * al + mix(vec3(1.0), vCol.rgb, 0.15) * hot * fade * step(0.05, vCol.a)) * mix(1.0, uHdr, step(0.05, vCol.a)), al * (1.0 - vCol.a)) * vNear;
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;

export function createParticles(game) {
  let whole = false; const data = new Float32Array(CAP * STRIDE), buf = new THREE.InstancedInterleavedBuffer(data, STRIDE, 1).setUsage(THREE.DynamicDrawUsage);
  const geo = new THREE.InstancedBufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute([-0.5, -0.5, 0, 0.5, -0.5, 0, 0.5, 0.5, 0, -0.5, 0.5, 0], 3)); geo.setIndex([0, 1, 2, 0, 2, 3]);
  'abcde'.split('').forEach((n, i) => geo.setAttribute(n, new THREE.InterleavedBufferAttribute(buf, 4, i * 4)));
  geo.instanceCount = CAP;
  const mat = new THREE.ShaderMaterial({ vertexShader, fragmentShader, uniforms: { uTime: { value: 0 }, uHdr: { value: 1 } }, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true });
  const mesh = new THREE.Mesh(geo, mat); mesh.frustumCulled = false; mesh.renderOrder = 20; mesh.name = 'fx-particles'; mesh.onBeforeRender = (r) => { whole = false; mat.uniforms.uHdr.value = r.getRenderTarget() ? 1.7 : 1; mat.uniformsNeedUpdate = true; };  game.scene.add(mesh);
  data.fill(-1e6); let head = 0, lastDeath = -1; const col = new THREE.Color();

  // Writes one particle. Colour is a hex number, add is 0 (solid) to 1 (glowing).
  function put(x, y, z, vx, vy, vz, o, life, s0, s1, hex) {
    const i = head * STRIDE; col.set(tint(hex)); const g = o.gain ?? 1;
    data[i] = x; data[i + 1] = y; data[i + 2] = z; data[i + 3] = game.time + (o.delay || 0);
    data[i + 4] = vx; data[i + 5] = vy; data[i + 6] = vz; data[i + 7] = life;
    data[i + 8] = col.r * g; data[i + 9] = col.g * g; data[i + 10] = col.b * g; data[i + 11] = o.add ?? 0.6;
    data[i + 12] = s0; data[i + 13] = s1; data[i + 14] = o.gravity || 0; data[i + 15] = SHAPE[o.shape] || 0;
    data[i + 16] = o.drag || 0; data[i + 17] = o.stretch || 0; data[i + 18] = (Math.random() - 0.5) * (o.spin || 0); data[i + 19] = o.floor ?? -1000;
    if (!whole) { buf.addUpdateRange(i, STRIDE); if (buf.updateRanges.length > 400) { buf.clearUpdateRanges(); whole = true; } } // too many pieces: send everything once instead
    buf.needsUpdate = true; head = (head + 1) % CAP; lastDeath = Math.max(lastDeath, data[i + 3] + life);
  }
  return { mesh, put, update() { mat.uniforms.uTime.value = game.time; mesh.visible = game.time < lastDeath; },
    clear() { data.fill(-1e6); buf.clearUpdateRanges(); whole = true; buf.needsUpdate = true; lastDeath = -1; },
    alive() { let n = 0; for (let i = 0; i < CAP; i++) { const age = game.time - data[i * STRIDE + 3]; if (age >= 0 && age < data[i * STRIDE + 7]) n++; } return n; } };
}
