// The flood: a hill of water rolls out from the caster and stays as a restless lagoon. It knows how deep it is at every point,
// so it is clear over the shallows, dark in the hollows and breaks into foam wherever it meets the ground or a body.
import * as THREE from 'three';
import { MAGIC, PALETTE } from '../../core/art.js';
const R = 17, RINGS = 46, SPOKES = 84, BODIES = 6;
export const FLOOD = { R, level: 0.62, speed: 13 };
const vertexShader = /* glsl */`
attribute float aGround; varying vec3 vW, vN; varying float vDepth, vCrest, vR; uniform float uTime, uK, uFront, uR, uWhirl; uniform vec3 uCenter;
// Height of the water above its resting level, with its slope. Each wave is sharpened at the top the way real ones are.
void wave(vec2 p, vec2 d, float k, float w, float a, inout float h, inout vec2 g) { float f = dot(p, d) * k + uTime * w, s = 0.5 + 0.5 * sin(f), e = s * s * s; h += a * (e * 1.6 - 0.5); g += d * k * a * 2.4 * s * s * cos(f); }
void main() {
  vec2 p = position.xz * (uR / 17.0); float r = length(p); vec2 o = p / max(r, 0.01), q = vec2(-o.y, o.x); float h = 0.0; vec2 g = vec2(0.0);
  wave(p, vec2(0.83, 0.55), 0.85, 1.5, 0.13, h, g); wave(p, vec2(-0.45, 0.89), 1.25, -1.9, 0.085, h, g); wave(p, vec2(0.2, -0.98), 2.1, 2.5, 0.045, h, g); wave(p, vec2(-0.94, -0.34), 3.1, -3.1, 0.026, h, g);
  float calm = smoothstep(0.6, 3.2, r); h *= mix(0.35, 1.0, calm); g *= mix(0.35, 1.0, calm);
  // The surge: one tall breaker running outward, steep in front and long behind.
  float x = r - uFront, surge = x > 0.0 ? exp(-x * x * 1.9) : exp(-x * x * 0.16), tall = 1.75 * smoothstep(0.3, 3.0, uFront) * (1.0 - smoothstep(9.0, 17.0, uFront)); h += surge * tall; g += o * (x > 0.0 ? -3.8 * x : -0.32 * x) * surge * tall;
  float shore = 1.0 - smoothstep(uR * 0.8, uR, r), wet = 1.0 - smoothstep(-0.2, 2.4, x); // the edge runs out thin instead of ending in a cliff
  if (uWhirl > 0.0) { // a whirlpool: a spinning bowl with a high rim, ridged by its own current
    float s = r / uR, turn = atan(p.y, p.x) * 3.0 + 5.0 * log(s + 0.08) + uTime * 11.0, rid = sin(turn), k = smoothstep(0.12, 0.5, s); h = h * 0.4 + rid * 0.1 * k; float up = 1.0 - smoothstep(0.7, 1.0, s); h += 0.62 * smoothstep(0.05, 0.72, s) - 0.5; g = g * 0.4 + o * (s < 0.72 ? 1.3 / uR : -2.6 / uR) + (q * 3.0 + o * 5.0) / max(r, 0.4) * cos(turn) * 0.1 * k; shore = 1.0 - smoothstep(0.76, 1.0, s); wet = 1.0; surge = smoothstep(0.55, 0.78, s) * up; tall = 0.7; }
  float y = mix(-0.35, FLOODLEVEL + h, min(shore, wet) * uK);
  vCrest = uWhirl > 0.0 ? 0.0 : clamp(h * 2.2 + surge * tall * 0.7, 0.0, 2.0); vN = normalize(vec3(-g.x * shore, 1.0, -g.y * shore)); vR = r / uR; vec3 w = vec3(p.x + uCenter.x, uCenter.y + y, p.y + uCenter.z); vDepth = w.y - aGround; vW = w; gl_Position = projectionMatrix * viewMatrix * vec4(w, 1.0);
}`.replace('FLOODLEVEL', FLOOD.level.toFixed(2));
const fragmentShader = /* glsl */`
varying vec3 vW, vN; varying float vDepth, vCrest, vR; uniform float uTime, uK, uWhirl, uLit; uniform vec3 uCenter, uDeep, uShallow, uGlow, uFoam, uSky, uHorizon, uSun, uSunDir, uBeast, uBody[${BODIES}];
float h2(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void main() {
  if (vDepth < 0.004) discard; vec3 V = cameraPosition - vW; float dist = length(V); V /= dist; float t = uTime; vec2 p = vW.xz;
  // Two ripple fields crossing each other, finer than the mesh. They flatten with distance so far water never sparkles into noise.
  vec2 a = p * 1.7 + vec2(t * 0.55, -t * 0.32), b = p * 3.9 + vec2(-t * 0.7, t * 0.5); float e = 0.16, a0 = ns(a), b0 = ns(b), fine = 1.0 / (1.0 + dist * 0.09);
  vec2 rip = vec2(ns(a + vec2(e, 0.0)) - a0, ns(a + vec2(0.0, e)) - a0) * 1.5 + vec2(ns(b + vec2(e, 0.0)) - b0, ns(b + vec2(0.0, e)) - b0) * 1.0;
  float ring = 0.0, hug = 0.0; for (int i = 0; i < ${BODIES}; i++) { vec2 d = p - uBody[i].xy; float l = length(d); if (l < 2.6) { float amt = uBody[i].z * smoothstep(2.6, 0.5, l); rip += d / max(l, 0.05) * sin(l * 9.0 - t * 8.0) * 0.22 * amt; hug = max(hug, smoothstep(0.95, 0.42, l + (a0 - 0.5) * 0.35) * uBody[i].z); ring += amt * smoothstep(0.86, 1.0, sin(l * 6.0 - t * 5.5)) * 0.35; } }
  vec3 N = normalize(vN + vec3(-rip.x, 0.0, -rip.y) * fine * 1.25); float nv = clamp(dot(N, V), 0.0, 1.0), fres = 0.03 + 0.97 * pow(1.0 - nv, 5.0);
  // Down through the water: light is lost along the slanted path, red first.
  float path = vDepth / max(0.32, V.y) , murk = 1.0 - exp(-path * 1.15); vec3 body = mix(uShallow * 1.15, uDeep * 1.25 + uShallow * 0.22, smoothstep(0.1, 1.0, murk)); float up = max(0.0, uSunDir.y);
  body *= 0.5 + 0.5 * up + 0.25 * N.y; body += uGlow * (pow(clamp(vCrest * 0.6, 0.0, 1.0), 2.0) * 0.75 + 0.1 + 0.2 * pow(1.0 - nv, 2.0)) * (0.6 + 0.4 * clamp(dot(-V.xz, uSunDir.xz), 0.0, 1.0)); // sun shining through the thin top of a wave
  float under = length((p - uBeast.xy) * vec2(1.0)); body *= 1.0 - 0.6 * uBeast.z * smoothstep(3.4, 0.6, under); // something large is down there
  vec3 rd = reflect(-V, N); rd.y = abs(rd.y); vec3 sky = mix(uHorizon, uSky, smoothstep(0.02, 0.55, rd.y)); float cloud = smoothstep(0.45, 0.8, ns(rd.xz / (rd.y + 0.25) * 1.3 + t * 0.02)); sky = mix(sky, uHorizon * 1.12, cloud * 0.6);
  float glint = pow(max(0.0, dot(rd, uSunDir)), 700.0) * 5.0 * uLit + pow(max(0.0, dot(rd, uSunDir)), 40.0) * 0.22; glint = min(glint, 1.6);
  // Foam is a net of bubbles that tears as it thins out.
  vec2 f = p * 2.3 + rip * 1.6 + vec2(t * 0.16, t * 0.11); float cell = ns(f) * 0.55 + ns(f * 2.1 + 7.0) * 0.45, grain = ns(p * 13.0 + t * 0.3), lap = 0.5 + 0.5 * sin(vDepth * 16.0 - t * 2.2 + a0 * 5.0);
  float spin = 0.0; if (uWhirl > 0.0) { vec2 c = p - uCenter.xz; float an = atan(c.y, c.x) + log(vR + 0.08) * 1.8 + t * 3.6; vec2 w = vec2(cos(an), sin(an)) * (vR * 5.0 + 1.2); f = w * 1.5; float st = ns(w * 2.4 + 3.0); spin = smoothstep(0.42, 0.78, st) * 0.72 * smoothstep(0.1, 0.45, vR) + smoothstep(0.6, 0.72, vR) * 0.16; }
  float want = spin + smoothstep(0.2, 1.0, vCrest) * 0.95 + smoothstep(0.62, 0.85, ns(p * 0.35 + vec2(t * 0.12, 0.0))) * 0.34 + smoothstep(0.3, 0.02, vDepth) * (0.55 + 0.45 * lap) + smoothstep(0.86, 0.97, vR) * 0.35 + hug * 0.9 + ring; float holes = smoothstep(0.35, 0.7, ns(p * 6.5 - t * 0.2)), foam = smoothstep(0.98, 1.3, cell * 0.8 + want * 0.8 + (grain - 0.5) * 0.3 - holes * 0.28 * (1.2 - min(1.2, want))) * min(1.0, want * 1.8);
  vec3 col = mix(body * uLit, sky, fres * 0.72) + uSun * glint * (1.0 - foam); col = mix(col, uFoam * (0.55 + 0.35 * up + 0.2 * N.y) * (0.82 + 0.3 * grain) * uLit, foam);
  float near = mix(0.45, 1.0, smoothstep(1.6, 5.0, dist)), al = max(murk * 0.93, fres); al = max(al, foam * 0.92) * smoothstep(0.004, 0.05, vDepth) * smoothstep(0.0, 0.25, uK) * near;
  gl_FragColor = vec4(col, clamp(al + glint * 0.2, 0.0, 1.0));
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;
const V3 = () => ({ value: new THREE.Vector3() }), C3 = (c) => ({ value: new THREE.Color().copy(c) });
export function floodMaterial() {
  return new THREE.ShaderMaterial({ vertexShader, fragmentShader, transparent: true, depthWrite: false, side: THREE.DoubleSide, uniforms: { uTime: { value: 0 }, uK: { value: 0 }, uFront: { value: 0 }, uR: { value: R }, uWhirl: { value: 0 }, uLit: { value: 1 }, uCenter: V3(), uDeep: C3(PALETTE.waterDeep), uShallow: C3(PALETTE.water), uGlow: C3(MAGIC.tidecaller.edge), uFoam: C3(PALETTE.foam), uSky: C3(PALETTE.water), uHorizon: C3(PALETTE.foam), uSun: C3(PALETTE.foam), uSunDir: V3(), uBeast: V3(), uBody: { value: Array.from({ length: BODIES }, () => new THREE.Vector3()) } } });
}
// One mesh for the whole game: its ground heights are read again each time it is cast.
function lagoon() {
  const n = RINGS * SPOKES + 1, pos = new Float32Array(n * 3), ground = new Float32Array(n), idx = [];
  for (let i = 0; i < RINGS; i++) for (let j = 0; j < SPOKES; j++) { const r = R * ((i + 1) / RINGS), a = ((j + (i & 1) * 0.5) / SPOKES) * Math.PI * 2, o = (1 + i * SPOKES + j) * 3; pos[o] = Math.cos(a) * r; pos[o + 2] = Math.sin(a) * r; }
  for (let j = 0; j < SPOKES; j++) idx.push(0, 1 + (j + 1) % SPOKES, 1 + j);
  for (let i = 0; i < RINGS - 1; i++) for (let j = 0; j < SPOKES; j++) { const a = 1 + i * SPOKES + j, b = 1 + i * SPOKES + (j + 1) % SPOKES, c = a + SPOKES, d = b + SPOKES; if (i & 1) idx.push(a, b, d, a, d, c); else idx.push(a, b, c, b, d, c); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('aGround', new THREE.BufferAttribute(ground, 1)); g.setIndex(idx); return g;
}
export function createFlood(game) {
  const free = [], made = [];
  return {
    // whirl: a small spinning pool instead of the rolling flood.
    start(c, { radius = R, whirl = false } = {}) {
      let geo = free.pop(); if (!geo) { geo = lagoon(); made.push(geo); } const pos = geo.attributes.position.array, gr = geo.attributes.aGround, h = game.world.heightAt; for (let i = 0; i < gr.count; i++) { const y = h(pos[i * 3] * radius / R + c.x, pos[i * 3 + 2] * radius / R + c.z); gr.array[i] = Number.isFinite(y) ? y : c.y - 3; } gr.needsUpdate = true;
      const mat = floodMaterial(), u = mat.uniforms, mesh = new THREE.Mesh(geo, mat), now = game.render?.moods?.now, sun = u.uSun.value, dir = u.uSunDir.value.set(0.4, 0.6, 0.3); mesh.frustumCulled = false; u.uR.value = radius; u.uWhirl.value = whirl ? 1 : 0; u.uCenter.value.copy(c); game.scene.add(mesh);
      const light = () => { if (!now) return; dir.copy(now.dir).normalize(); u.uLit.value = Math.min(1, 0.22 + now.sunPower * 0.24); sun.copy(now.sun).multiplyScalar(Math.min(2, now.sunPower * 0.5)); if (now.sky?.isColor) u.uSky.value.copy(now.sky).lerp(PALETTE.water, 0.45).lerp(PALETTE.foam, 0.2); if (now.horizon?.isColor) u.uHorizon.value.copy(now.horizon); }; light();
      return {
        u,
        // k: how full it is, 0 to 1. beast: where the leviathan swims, or null once it has left the water.
        update(k, age, beast) {
          u.uTime.value = game.time % 600; u.uK.value = k; u.uFront.value = whirl ? 99 : age * FLOOD.speed; light(); if (beast) u.uBeast.value.set(beast.x, beast.z, 1); else u.uBeast.value.z *= 0.9; let i = 0; const all = u.uBody.value;
          for (const q of game.players) { const m = Math.min(1, 0.45 + Math.hypot(q.vel.x, q.vel.z) * 0.12); all[i++].set(q.pos.x, q.pos.z, q.downed ? 0 : m); }
          for (const e of game.enemies.live) { if (i >= BODIES) break; if (e.alive && Math.hypot(e.pos.x - c.x, e.pos.z - c.z) < radius) all[i++].set(e.pos.x, e.pos.z, 0.8); } while (i < BODIES) all[i++].z = 0;
        },
        dispose() { game.scene.remove(mesh); mat.dispose(); free.push(geo); },
      };
    },
    unload() { for (const g of made.splice(0)) g.dispose(); free.length = 0; },
  };
}
