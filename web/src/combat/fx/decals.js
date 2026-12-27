// Flat effects: shockwaves, scorch marks, danger rings, glyph circles, puddles and weapon arcs. One draw call.
import * as THREE from 'three';
import { tint } from '../colors.js';
export const DECAL = { shock: 0, scorch: 1, warn: 2, slash: 3, glyph: 4, puddle: 5, thrust: 6, light: 7 };
const CAP = 160, S = 20;
const vertexShader = /* glsl */`
attribute vec4 a; attribute vec4 b; attribute vec4 c; attribute vec4 d; attribute vec4 e;
uniform float uTime; varying vec2 vUv; varying vec4 vCol; varying float vT, vKind, vSeed, vP;
void main() {
  float age = uTime - a.w, t = age / b.w; if (age < 0.0 || t >= 1.0) { gl_Position = vec4(2.0, 2.0, 2.0, 1.0); return; }
  float k = c.w, r = k < 0.5 ? mix(e.x, e.y, 1.0 - pow(1.0 - t, 3.0)) : mix(e.x, e.y, t);
  vec3 p = a.xyz + (b.xyz * position.x + c.xyz * position.y) * r * 2.0;
  gl_Position = projectionMatrix * viewMatrix * vec4(p, 1.0);
  if (k < 2.5 || (k > 3.5 && k < 5.5) || k > 6.5) gl_Position.z -= ((k < 0.5 || abs(k - 2.0) < 0.5 || abs(k - 4.0) < 0.5 || k > 6.5) ? 0.24 : 0.07) / max(gl_Position.w, 1.0); // rings, danger marks and light sit above long grass
  vUv = position.xy * 2.0; vCol = d; vT = t; vKind = k; vSeed = e.z; vP = e.w;
}`;
const fragmentShader = /* glsl */`
uniform float uTime, uHdr; varying vec2 vUv; varying vec4 vCol; varying float vT, vKind, vSeed, vP;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void main() {
  float r = length(vUv), an = atan(vUv.x, vUv.y), m = 0.0, hot = 0.0, add = vCol.a; vec3 col = vCol.rgb;
  if (vKind < 0.5) { float w = mix(0.34, 0.05, vT); m = smoothstep(1.0 - w, 1.0, r) * smoothstep(1.0, 0.97, r) * (1.0 - vT); m *= 0.7 + 0.6 * noise(vec2(an * 5.0, vSeed * 9.0)); hot = m * m * 0.6; }
  else if (vKind < 1.5) { float n = noise(vUv * 4.0 + vSeed * 20.0) * 0.6 + noise(vUv * 11.0) * 0.4, k = smoothstep(1.0, 0.25, r + n * 0.5); m = k * 0.7 * (1.0 - smoothstep(0.6, 1.0, vT)); float crack = smoothstep(0.07, 0.0, abs(n - 0.5)) * k * max(0.0, 1.0 - vT * 5.0); col = vec3(0.03, 0.03, 0.035); hot = 0.0; gl_FragColor = vec4(col * m + vCol.rgb * crack * 2.0, m); if (m + crack < 0.004) discard;
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
    return; }
  else if (vKind < 2.5) { float edge = smoothstep(0.93, 0.96, r) * smoothstep(1.0, 0.985, r), fill = step(r, vT) * (0.16 + 0.3 * smoothstep(vT - 0.12, vT, r)); m = max(edge, fill) * smoothstep(1.0, 0.98, r); hot = edge * 0.3; }
  else if (vKind < 3.5) { // a crescent that is thickest in the middle, sweeps on, then burns away from the tail
    float arc = vP, sw = 1.0 - pow(1.0 - min(1.0, vT * 2.6), 3.0), head = mix(-arc, arc * 1.04, sw), along = clamp((an + arc) / (2.0 * arc), 0.0, 1.0), in01 = step(abs(an), arc) * smoothstep(0.0, 0.1, head - an);
    float thick = 0.4 * pow(sin(along * 3.14159), 0.75) + 0.004, edge = smoothstep(1.0 - thick, 1.0 - thick * 0.25, r) * smoothstep(1.0, 0.975, r), n = noise(vec2(an * 3.0 + vSeed * 9.0, r * 22.0));
    float burn = smoothstep(vT * 1.7 - 0.95, vT * 1.7 - 0.55, along * 0.75 + n * 0.25); m = in01 * edge * burn * (1.0 - vT * vT) * (0.7 + 0.5 * n); hot = in01 * burn * smoothstep(1.0 - thick * 0.38, 0.985, r) * smoothstep(1.0, 0.98, r) * (1.0 - vT); }
  else if (vKind < 4.5) { float f = smoothstep(0.0, 0.12, vT) * smoothstep(1.0, 0.85, vT), q = an + uTime * 0.5; float r1 = smoothstep(0.03, 0.0, abs(r - 0.95)), r2 = smoothstep(0.02, 0.0, abs(r - 0.72)); float seg = step(0.35, fract(q * 12.0 / 6.28318)) * step(0.78, r) * step(r, 0.88), spoke = step(0.86, fract((an - uTime * 0.8) * 6.0 / 6.28318)) * step(0.45, r) * step(r, 0.72); m = f * (r1 + r2 + seg * 0.7 + spoke * 0.6 + 0.1 * step(r, 0.95)); }
  else if (vKind < 5.5) { float n = noise(vUv * 3.0 + vSeed * 10.0 + uTime * 0.25), k = smoothstep(1.0, 0.8, r + n * 0.35); float rip = pow(0.5 + 0.5 * sin(r * 26.0 - uTime * 5.0 + n * 6.0), 10.0); m = k * 0.6 * smoothstep(1.0, 0.8, vT) * smoothstep(0.0, 0.08, vT); hot = rip * m * 0.5; }
  else if (vKind > 6.5) { float g = max(0.0, 1.0 - r); m = g * g * (1.0 - vT) * (1.0 - vT) * 0.8; }
  else { float s = 1.0 - pow(1.0 - min(1.0, vT * 2.2), 3.0), y = (vUv.y + 1.0) * 0.5, w = 0.32 * (1.0 - y) * smoothstep(0.0, 0.25, y) + 0.03; m = smoothstep(w, w * 0.2, abs(vUv.x)) * step(y, s) * (1.0 - vT) * smoothstep(0.0, 0.3, y); hot = m * m * 0.9; }
  float al = clamp(m, 0.0, 1.0); if (al < 0.004) discard;
  float shade = vKind > 6.5 ? 0.0 : pow(al, 0.4) * 0.5; // a soft dark edge, so light effects still read on pale grass
  gl_FragColor = vec4((col * m + mix(vec3(1.0), col, 0.2) * hot) * uHdr, max(al * (1.0 - add), shade));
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
    return put(kind, pos.x, Math.max(h(pos.x, pos.z), o.y ?? -1e3) + 0.07, pos.z, X, Z, o);
  }
  return { mesh, put, ground, move(slot, pos) { data[slot * S] = pos.x; data[slot * S + 1] = game.world.heightAt(pos.x, pos.z) + 0.07; data[slot * S + 2] = pos.z; buf.needsUpdate = true; },
    update() { mat.uniforms.uTime.value = game.time; mesh.visible = game.time < lastDeath; }, clear() { data.fill(-1e6); buf.needsUpdate = true; lastDeath = -1; } };
}
