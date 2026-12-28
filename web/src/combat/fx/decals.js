// Flat effects: shockwaves, scorch marks, danger rings, glyph circles, puddles and weapon arcs. One draw call.
import * as THREE from 'three';
import { tint } from '../colors.js';
export const DECAL = { shock: 0, scorch: 1, warn: 2, slash: 3, glyph: 4, puddle: 5, thrust: 6, light: 7, sear: 8 };
const CAP = 160, S = 20;
const vertexShader = /* glsl */`
attribute vec4 a; attribute vec4 b; attribute vec4 c; attribute vec4 d; attribute vec4 e;
uniform float uTime; varying vec2 vUv; varying vec4 vCol; varying float vT, vKind, vSeed, vP, vDist;
void main() {
  float age = uTime - a.w, t = age / b.w; if (b.w <= 0.0 || age < 0.0 || t >= 1.0) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); return; }
  float k = c.w, r = k > 7.5 ? e.y : k < 0.5 ? mix(e.x, e.y, 1.0 - pow(1.0 - t, 3.0)) : mix(e.x, e.y, t);
  vec3 p = a.xyz + (b.xyz * position.x + c.xyz * position.y) * r * 2.0;
  gl_Position = projectionMatrix * viewMatrix * vec4(p, 1.0); vDist = distance(p, cameraPosition);
  if (k < 2.5 || (k > 3.5 && k < 5.5) || k > 6.5) gl_Position.z -= ((k < 0.5 || abs(k - 2.0) < 0.5 || abs(k - 4.0) < 0.5 || k > 6.5) ? (k > 6.5 && k < 7.5 ? 0.025 : 0.045) : 0.04) / max(gl_Position.w, 1.0); // rings, danger marks and light sit above long grass
  vUv = position.xy * 2.0; vCol = d; vT = t; vKind = k; vSeed = e.z; vP = e.w;
}`;
const fragmentShader = /* glsl */`
uniform float uTime, uHdr; varying vec2 vUv; varying vec4 vCol; varying float vT, vKind, vSeed, vP, vDist;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.13 + 7.1) * 0.29 + noise(p * 4.41 + 3.7) * 0.16; }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / max(dot(d, d), 1e-4), 0.0, 1.0)); }
float line(float d, float w, float px) { return smoothstep(w + px, w - px * 0.5, abs(d)); }
// One letter of the old script: three strokes between points of a small grid, different in every cell.
float rune(vec2 q, float id) { float d = 9.0; vec2 a = floor(vec2(hash(vec2(id, 1.0)), hash(vec2(id, 2.0))) * vec2(3.0, 3.99)); for (int i = 0; i < 3; i++) { float k = float(i) * 2.0 + 3.0; vec2 b = floor(vec2(hash(vec2(id, k)), hash(vec2(id, k + 1.0))) * vec2(3.0, 3.99)); d = min(d, seg(q, (a - vec2(1.0, 1.5)) * vec2(0.24, 0.2), (b - vec2(1.0, 1.5)) * vec2(0.24, 0.2))); a = b; } return d; }
void main() {
  float r = length(vUv), an = atan(vUv.x, vUv.y), m = 0.0, hot = 0.0, add = vCol.a; vec3 col = vCol.rgb;
  if (vKind < 0.5) { // a front of pressure: a crisp lip, then torn wisps dragging behind it
    float tw = fbm(vec2(an * 6.0 + vSeed * 20.0, vT * 3.0)), rr = r + (tw - 0.5) * 0.09 * (0.3 + vT), w = mix(0.5, 0.2, vT), tail = smoothstep(0.98 - w, 0.97, rr) * smoothstep(1.0, 0.965, rr), rays = noise(vec2(an * 34.0 + vSeed * 9.0, rr * 3.0 - vT * 4.0)), lip = smoothstep(0.045, 0.0, abs(rr - 0.955));
    m = (tail * tail * (0.25 + 0.95 * rays * rays) + lip * (0.45 + 0.6 * tw)) * (1.0 - vT) * smoothstep(1.0, 0.985, r); hot = lip * tw * (1.0 - vT) * 0.75; }
  else if (vKind > 7.5) { // where lightning went to ground: branching veins that burn white, cool, and leave charcoal
    vec2 w = vUv * 2.6 + vSeed * 40.0; w += (vec2(noise(w * 1.3), noise(w * 1.3 + 9.0)) - 0.5) * 1.5; float br = an * 2.2 + vSeed * 9.0, v1 = abs(fbm(vec2(br * 1.6, r * 2.0 + vSeed * 7.0) + (w - vUv * 2.6) * 0.25) - 0.5), v2 = abs(noise(w * 1.7) - 0.5), grow = smoothstep(vT * 26.0 + 0.12, vT * 26.0 - 0.12, r), fall = smoothstep(1.0, 0.15, r);
    float vein = (smoothstep(0.034 * fall + 0.004, 0.0, v1) + smoothstep(0.03 * fall, 0.0, v2) * 0.6 * smoothstep(0.9, 0.3, r)) * fall * grow, wide = (smoothstep(0.13 * fall, 0.0, v1) + smoothstep(0.1 * fall, 0.0, v2) * 0.5) * fall * grow, heat = pow(max(0.0, 1.0 - vT * 3.2), 1.6), ember = pow(noise(w * 3.0 + uTime * 0.6), 3.0) * max(0.0, 1.0 - vT * 1.5), char_ = clamp(wide * 0.42 + vein * 0.25 + smoothstep(0.3, 0.0, r) * 0.3, 0.0, 0.62) * (1.0 - smoothstep(0.65, 1.0, vT)); float nr = smoothstep(0.8, 2.6, vDist);
    vec3 cc = vec3(0.02, 0.02, 0.026) * char_ + (mix(vCol.rgb, vec3(1.0), 0.7) * vein * (heat * 1.6 + ember * 0.7) + vCol.rgb * wide * heat * 0.6) * uHdr; if (char_ + vein * heat < 0.004) discard; gl_FragColor = vec4(cc * nr, clamp(char_ + vein * heat * 0.4, 0.0, 1.0) * nr);
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
    return; }
  else if (vKind < 1.5) { float n = noise(vUv * 4.0 + vSeed * 20.0) * 0.6 + noise(vUv * 11.0) * 0.4, k = smoothstep(1.0, 0.25, r + n * 0.5); m = k * 0.7 * (1.0 - smoothstep(0.6, 1.0, vT)); float crack = smoothstep(0.07, 0.0, abs(n - 0.5)) * k * max(0.0, 1.0 - vT * 5.0); col = vec3(0.03, 0.03, 0.035); hot = 0.0; gl_FragColor = vec4(col * m + vCol.rgb * crack * 2.0, m); if (m + crack < 0.004) discard;
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
    return; }
  else if (vKind < 2.5) { float edge = smoothstep(0.93, 0.96, r) * smoothstep(1.0, 0.985, r), fill = step(r, vT) * (0.16 + 0.3 * smoothstep(vT - 0.12, vT, r)); m = max(edge, fill) * smoothstep(1.0, 0.98, r); hot = edge * 0.3; }
  else if (vKind < 3.5) { // a blade of light: a bright cutting edge that sweeps through, streaks peeling off behind it
    float arc = vP, sw = min(1.0, vT * 1.9); sw = sw * sw * (3.0 - 2.0 * sw); float head = mix(-arc, arc * 1.02, sw), back = head - an, along = clamp((an + arc) / (2.0 * arc), 0.0, 1.0), live = step(abs(an), arc) * smoothstep(0.0, 0.07, back);
    float age = clamp(back / (arc * 1.5), 0.0, 1.0) * 0.55 + smoothstep(0.45, 1.0, vT) * 0.75, shape = pow(max(0.0, sin(along * 3.14159)), 0.6), depth = 0.46 * shape + 0.01, in01 = clamp((1.0 - r) / depth, 0.0, 1.0);
    float streak = noise(vec2(r * 34.0 + vSeed * 50.0, an * 1.3)), fine = noise(vec2(r * 90.0, an * 2.2 + vSeed * 9.0)); float veil = pow(1.0 - in01, 1.8) * (0.25 + 0.95 * streak * streak + 0.35 * fine * streak), rimw = 0.016 + 0.02 * shape;
    float edge = smoothstep(1.0 - rimw * 3.0, 1.0 - rimw, r) * smoothstep(1.0, 1.0 - rimw * 0.6, r), tip = smoothstep(0.32, 0.0, back) * (1.0 - smoothstep(0.55, 0.75, vT));
    float burn = smoothstep(age - 0.25, age + 0.1, 0.35 + 0.65 * streak - age * 0.35); m = live * step(r, 1.0) * (veil * 0.85 + edge * (0.55 + 0.45 * shape)) * burn * (1.0 - vT * vT); hot = live * edge * (0.35 + 1.1 * tip) * burn * (1.0 - vT) + live * tip * veil * 0.55 * step(r, 1.0); }
  else if (vKind < 4.5) { // an engraved circle: hairlines, a turning band of script, a star of seven, and light moving through the cuts
    float px = fwidth(r) * 0.9 + 1e-4, draw = smoothstep(0.0, 0.05, vT * 7.0 - fract(an / 6.28318 + 0.5)), f = draw * smoothstep(1.0, 0.86, vT), spin = uTime * 0.16, L = 0.0;
    L += line(r - 0.972, 0.0065, px) + line(r - 0.945, 0.0022, px) * 0.7 + line(r - 0.745, 0.005, px) + line(r - 0.722, 0.0018, px) * 0.7 + line(r - 0.30, 0.0035, px) * 0.8 + line(r - 0.275, 0.0015, px) * 0.6;
    float tick = abs(fract((an + spin * 0.5) * 72.0 / 6.28318) - 0.5) / 72.0 * 6.28318 * r; L += line(tick, 0.0018, px) * step(0.9, r) * step(r, 0.945) * 0.8;
    float cell = (an + spin) * 24.0 / 6.28318, id = mod(floor(cell), 24.0) + floor(vSeed * 97.0) * 24.0; vec2 q = vec2((fract(cell) - 0.5) * 6.28318 * r / 24.0, r - 0.845) / 0.15; float lit = 0.55 + 0.9 * pow(noise(vec2(id * 3.7, uTime * 1.6)), 3.0); L += line(rune(q, id), 0.032, px / 0.15) * step(abs(q.y), 0.5) * lit;
    float star = 9.0; for (int k = 0; k < 7; k++) { float th = float(k) * 0.8976 - spin * 0.7; star = min(star, abs(dot(vUv, vec2(sin(th), cos(th))) - 0.1606)); } L += line(star, 0.0028, px) * smoothstep(0.725, 0.715, r) * smoothstep(0.295, 0.305, r) * 0.75;
    float cell2 = (an - spin * 1.7) * 7.0 / 6.28318, id2 = mod(floor(cell2), 7.0) + 300.0 + floor(vSeed * 50.0); vec2 q2 = vec2((fract(cell2) - 0.5) * 6.28318 * r / 7.0, r - 0.205) / 0.13; L += line(rune(q2, id2), 0.04, px / 0.13) * step(abs(q2.y), 0.5) * lit;
    float wave = 0.6 + 0.8 * fbm(vec2(an * 2.0 + uTime * 0.4, r * 5.0 - uTime * 0.9)), haze = (0.05 + 0.13 * pow(fbm(vUv * 3.0 + uTime * 0.15), 2.0)) * smoothstep(1.0, 0.7, r) + 0.16 * smoothstep(0.1, 0.0, abs(r - 0.96)); m = f * (L * wave + haze); hot = f * pow(min(1.0, L), 2.0) * wave * 0.45; }
  else if (vKind < 5.5) { // spilled water: a torn wet patch that darkens the ground, holds a little sky, and shivers only while it is fresh
    float n = noise(vUv * 2.3 + vSeed * 10.0) * 0.65 + noise(vUv * 6.1 + vSeed * 3.0) * 0.35, body = smoothstep(0.98, 0.66, r + (n - 0.5) * 0.75), lip = body * (1.0 - smoothstep(0.98, 0.5, r + (n - 0.5) * 0.75)); float shiver = (0.5 + 0.5 * sin(r * 17.0 - uTime * 6.0 + n * 9.0)) * smoothstep(0.35, 0.0, vT) * smoothstep(0.35, 0.7, noise(vUv * 4.0 + uTime * 0.6)), sky = smoothstep(0.52, 0.8, noise(vUv * 1.6 + vec2(uTime * 0.05, vSeed * 7.0)));
    col = mix(vCol.rgb * 0.35, vCol.rgb * 1.05, sky * 0.7); m = body * 0.62 * smoothstep(1.0, 0.55, vT) * smoothstep(0.0, 0.05, vT); hot = m * (sky * 0.06 + lip * 0.1 + shiver * 0.14); }
  else if (vKind > 6.5) { float g = max(0.0, 1.0 - r); m = g * g * (1.0 - vT) * (1.0 - vT) * 0.8; }
  else { float s = 1.0 - pow(1.0 - min(1.0, vT * 2.2), 3.0), y = (vUv.y + 1.0) * 0.5, w = 0.32 * (1.0 - y) * smoothstep(0.0, 0.25, y) + 0.03; m = smoothstep(w, w * 0.2, abs(vUv.x)) * step(y, s) * (1.0 - vT) * smoothstep(0.0, 0.3, y); hot = m * m * 0.9; }
  float al = clamp(m, 0.0, 1.0); if (al < 0.004) discard;
  float shade = vKind > 6.5 ? 0.0 : pow(al, 0.4) * 0.5; // a soft dark edge, so light effects still read on pale grass
  float near = smoothstep(0.6, 2.0, vDist); // never paint over a player's own view
  gl_FragColor = vec4((col * m + mix(vec3(1.0), col, 0.2) * hot) * uHdr, max(al * (1.0 - add), shade)) * near;
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;
export function createDecals(game) {
  const data = new Float32Array(CAP * S).fill(-1e6), buf = new THREE.InstancedInterleavedBuffer(data, S, 1).setUsage(THREE.DynamicDrawUsage), geo = new THREE.InstancedBufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute([-0.5, -0.5, 0, 0.5, -0.5, 0, 0.5, 0.5, 0, -0.5, 0.5, 0], 3)); geo.setIndex([0, 1, 2, 0, 2, 3]);
  'abcde'.split('').forEach((n, i) => geo.setAttribute(n, new THREE.InterleavedBufferAttribute(buf, 4, i * 4))); geo.instanceCount = CAP;
  const mat = new THREE.ShaderMaterial({ vertexShader, fragmentShader, uniforms: { uTime: { value: 0 }, uHdr: { value: 1 } }, side: THREE.DoubleSide, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true });
  const mesh = new THREE.Mesh(geo, mat); mesh.frustumCulled = false; mesh.renderOrder = 19; mesh.name = 'fx-decals'; mesh.onBeforeRender = (r) => { mat.uniforms.uHdr.value = r.getRenderTarget() ? 1.7 : 1; mat.uniformsNeedUpdate = true; };  game.scene.add(mesh);
  let head = 0, lastDeath = -1; const col = new THREE.Color(), X = new THREE.Vector3(), Z = new THREE.Vector3();
  // ax is the decal's right, az its forward. Both are unit vectors.
  function put(kind, x, y, z, ax, az, o) {
    const i = head * S, g = o.gain ?? 1; col.set(tint(o.color ?? 'parry'));
    data.set([x, y, z, game.time + (o.delay || 0), ax.x, ax.y, ax.z, o.life ?? 0.5, az.x, az.y, az.z, DECAL[kind] ?? 0, col.r * g, col.g * g, col.b * g, o.add ?? (kind === 'light' ? 0.96 : 0.45), o.from ?? 0.2, o.radius ?? 2, Math.random(), o.arc ?? 1.2], i);
    const slot = head; buf.needsUpdate = true; head = (head + 1) % CAP; lastDeath = Math.max(lastDeath, game.time + (o.delay || 0) + (o.life ?? 0.5)); return slot;
  }
  // Lies on the ground, tilted to match the slope under it.
  function ground(kind, pos, o) {
    const h = game.world.heightAt, r = Math.max(0.5, (o.radius ?? 2) * 0.7), yaw = o.yaw || 0, sx = Math.cos(yaw), sz = -Math.sin(yaw);
    X.set(sx * 2 * r, h(pos.x + sx * r, pos.z + sz * r) - h(pos.x - sx * r, pos.z - sz * r), sz * 2 * r).normalize();
    Z.set(-sz * 2 * r, h(pos.x - sz * r, pos.z + sx * r) - h(pos.x + sz * r, pos.z - sx * r), sx * 2 * r).normalize();
    return put(kind, pos.x, Math.max(h(pos.x, pos.z), o.y ?? -1e3) + (kind === 'warn' ? 0.13 : 0.08), pos.z, X, Z, o);
  }
  return { mesh, put, ground, move(slot, pos) { data[slot * S] = pos.x; data[slot * S + 1] = game.world.heightAt(pos.x, pos.z) + 0.07; data[slot * S + 2] = pos.z; buf.needsUpdate = true; },
    update() { mat.uniforms.uTime.value = game.time; mesh.visible = game.time < lastDeath; }, clear() { data.fill(-1e6); buf.needsUpdate = true; lastDeath = -1; } };
}
