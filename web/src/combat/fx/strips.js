// Lightning, beams, whips and weapon trails: every ribbon in the game is written into one buffer and drawn in one call.
import * as THREE from 'three';
import { tint } from '../colors.js';
const MIX = new THREE.Color(), MAX_PTS = 5200, V = 14, PER = 40;
const vertexShader = /* glsl */`
attribute vec4 tan4; attribute float side; attribute vec4 col; attribute vec2 run; varying vec4 vCol; varying float vS, vBlade; varying vec2 vRun;
void main() {
  vec3 dir = cross(tan4.xyz, cameraPosition - position); float l = length(dir);
  vBlade = step(tan4.w, -0.5); vec3 p = vBlade > 0.5 ? position + tan4.xyz * side : position + (l > 1e-5 ? dir / l : vec3(0.0)) * side * tan4.w; // a blade is given its own two edges
  float near = smoothstep(0.6, 2.0, distance(cameraPosition, position)); vCol = vec4(col.rgb * near, col.a); vS = side; vRun = run; gl_Position = projectionMatrix * viewMatrix * vec4(p, 1.0);
}`;
// Three looks. Light (solid 0): a hair-thin white-hot core that wanders, finer filaments beside it, a wide soft halo.
// Water (solid up to 0.8): a rope of moving current, clear in the middle, foam tearing off its edges. Bone (above 0.8): ridged, cracked, lit from one side.
const fragmentShader = /* glsl */`
uniform float uHdr, uTime; varying vec4 vCol; varying float vS, vBlade; varying vec2 vRun;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.13 + 7.1) * 0.29 + noise(p * 4.41 + 3.7) * 0.16; }
void main() {
  float i = min(1.0, max(max(vCol.r, vCol.g), vCol.b)); if (i < 0.003) discard;
  float x = min(1.0, abs(vS)), u = vRun.x, seed = vRun.y; vec4 c;
  if (vBlade > 0.5) { // what the steel leaves in the air: brightest where the point went, streaked along its path, gone at the hilt
    float tip = 0.5 + 0.5 * vS, streak = noise(vec2(vS * 3.5 + seed, u * 0.9)), fine = noise(vec2(vS * 11.0, u * 2.2 + seed)), edge = smoothstep(0.86, 0.99, tip), fade = pow(tip, 3.2) * (0.35 + 0.85 * streak * (0.5 + fine)); vec3 rich = vCol.rgb * vCol.rgb / max(0.2, i) * 1.2;
    vec3 light = rich * fade * 0.75 + mix(vCol.rgb, vec3(1.0), 0.6) * (edge * 0.9 + pow(fine, 5.0) * tip * 0.6) * i; c = vec4(light * uHdr, clamp(fade * 0.4 + edge * 0.5, 0.0, 0.9) * min(1.0, i * 1.4));
  } else if (vCol.a < 0.02) {
    float wander = (noise(vec2(u * 5.0 - uTime * 9.0, seed)) - 0.5) * 0.34, core = exp(-abs(vS + wander) * 24.0), hair = exp(-abs(vS + (noise(vec2(u * 2.6 + uTime * 6.0, seed + 9.0)) - 0.5) * 1.3) * 42.0) + exp(-abs(vS - (noise(vec2(u * 3.4 - uTime * 7.0, seed + 23.0)) - 0.5) * 1.5) * 50.0);
    float halo = pow(1.0 - x, 2.6), pulse = 0.72 + 0.5 * noise(vec2(u * 1.7 - uTime * 14.0, seed + 3.0)); vec3 rich = vCol.rgb * vCol.rgb / max(0.2, i) * 1.15; vec3 light = rich * halo * 0.62 * pulse + mix(vCol.rgb, vec3(1.0), 0.7) * core * i * 1.15 + mix(vCol.rgb, vec3(1.0), 0.35) * hair * i * 0.42 * (1.0 - x);
    c = vec4(light * uHdr, clamp(halo * 0.42 + core * 0.6, 0.0, 1.0) * min(1.0, i * 1.5));
  } else if (vCol.a < 0.85) {
    vec2 q = vec2(u * 1.5 - uTime * 5.5, vS * 1.4 + seed); float flow = fbm(q), fine = fbm(vec2(u * 4.6 - uTime * 9.0, vS * 5.0 + seed)), body = smoothstep(1.0, 0.62, x + (flow - 0.45) * 0.75);
    float bulge = sqrt(max(0.0, 1.0 - x * x)), lit = 0.3 + 0.7 * smoothstep(-0.95, 0.65, vS + (flow - 0.5) * 0.9), spec = pow(max(0.0, 1.0 - abs(vS - 0.42 + (flow - 0.5) * 0.7) * 2.4), 9.0) * smoothstep(0.35, 0.7, fine), foam = smoothstep(0.55, 0.78, fine + x * 0.32) * smoothstep(0.35, 0.9, x + fine * 0.3);
    vec3 deep = vCol.rgb * vec3(0.16, 0.3, 0.36), col = mix(deep, vCol.rgb * 0.95, lit * (0.35 + 0.75 * flow)) + vec3(0.8, 0.96, 0.93) * (foam * 0.55 + spec * 1.1) * i; c = vec4(col * body, body * mix(0.5, 0.86, max(1.0 - bulge, foam)) * min(1.0, i * 1.5));
  } else {
    float ridge = noise(vec2(vS * 11.0 + seed, u * 0.9)), grain = noise(vec2(vS * 34.0, u * 3.0 + seed)), crack = smoothstep(0.035, 0.0, abs(fbm(vec2(u * 2.2 + seed, vS * 2.4)) - 0.5)), body = smoothstep(1.0, 0.93, x);
    float lit = 0.16 + 0.95 * pow(max(0.0, 0.5 + 0.5 * (vS * 0.86 + (ridge - 0.5) * 0.5)), 1.4), back = pow(x, 5.0) * 0.35; vec3 col = vCol.rgb * (lit * (0.72 + 0.4 * ridge + 0.16 * grain) + back) * (1.0 - crack * 0.6) + vCol.rgb * pow(max(0.0, 1.0 - abs(vS - 0.5) * 3.2), 4.0) * 0.28; c = vec4(col * body, body * min(1.0, i * 1.7));
  }
  gl_FragColor = c;
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;
export function createStrips(game) {
  const data = new Float32Array(MAX_PTS * 2 * V), buf = new THREE.InterleavedBuffer(data, V).setUsage(THREE.DynamicDrawUsage), geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.InterleavedBufferAttribute(buf, 3, 0)); geo.setAttribute('tan4', new THREE.InterleavedBufferAttribute(buf, 4, 3));
  geo.setAttribute('side', new THREE.InterleavedBufferAttribute(buf, 1, 7)); geo.setAttribute('col', new THREE.InterleavedBufferAttribute(buf, 4, 8)); geo.setAttribute('run', new THREE.InterleavedBufferAttribute(buf, 2, 12));
  const idx = new Uint16Array((MAX_PTS - 1) * 6); for (let i = 0; i < MAX_PTS - 1; i++) idx.set([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2], i * 6);
  geo.setIndex(new THREE.BufferAttribute(idx, 1)); geo.setDrawRange(0, 0);
  const mat = new THREE.ShaderMaterial({ vertexShader, fragmentShader, uniforms: { uHdr: { value: 1 }, uTime: { value: 0 } }, side: THREE.DoubleSide, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true });
  const mesh = new THREE.Mesh(geo, mat); mesh.frustumCulled = false; mesh.renderOrder = 21; mesh.name = 'fx-strips'; mesh.onBeforeRender = (r) => { mat.uniforms.uHdr.value = r.getRenderTarget() ? 1.7 : 1; mat.uniformsNeedUpdate = true; };  game.scene.add(mesh);

  // Fixed pool. A strip is a list of points with a colour; what moves them depends on its kind.
  const pool = Array.from({ length: 96 }, () => ({ on: false, pts: new Float32Array(PER * 3), raw: new Float32Array(12), base: new Float32Array(PER * 3), rawB: new Float32Array(12), n: 0, a: new THREE.Vector3(), b: new THREE.Vector3(), color: new THREE.Color(), age: 0, life: 1, width: 0.1, solid: 0, jitter: 0, next: 0, kind: 'beam', obj: null, stopped: false, follow: null, gain: 1 }));
  const tmp = new THREE.Vector3(), dir = new THREE.Vector3(), u = new THREE.Vector3(), w = new THREE.Vector3();
  function take() { let s = pool.find((q) => !q.on); if (!s) { s = pool.reduce((m, q) => (q.kind !== 'trail' && q.age / q.life > m.age / m.life ? q : m), pool[0]); } s.on = true; s.age = 0; s.next = 0; s.obj = null; s.grip = null; s.about = null; s.follow = null; s.stopped = false; s.solid = 0; s.gain = 1; s.sag = 0; s.bend = 0; s.blade = false; s.grow = 0; s.tusk = 0; s.seed = Math.random() * 90; return s; }
  function jag(s) {
    dir.subVectors(s.b, s.a); const len = dir.length() || 0.001; dir.divideScalar(len);
    u.set(-dir.z, 0, dir.x); if (u.lengthSq() < 1e-4) u.set(1, 0, 0); u.normalize(); w.crossVectors(dir, u);
    let ox = 0, oy = 0, wx = 0, wy = 0; const n = s.n = s.jitter ? Math.min(PER, Math.max(9, Math.ceil(len * 4.2))) : s.sag || s.bend || s.follow ? PER : 2;
    for (let i = 0; i < n; i++) {
      const t = i / (n - 1), pin = Math.sin(t * Math.PI); wx = wx * 0.82 + (Math.random() - 0.5) * s.jitter * 0.62; wy = wy * 0.82 + (Math.random() - 0.5) * s.jitter * 0.62; ox = wx + (Math.random() - 0.5) * s.jitter * 0.34; oy = wy + (Math.random() - 0.5) * s.jitter * 0.34; // slow wander plus fine splinters
      tmp.copy(s.a).addScaledVector(dir, t * len).addScaledVector(u, ox * pin * 1.6).addScaledVector(w, oy * pin * 1.6).addScaledVector(u, pin * (s.bend || 0)); tmp.y += pin * (s.sag || 0);
      s.pts[i * 3] = tmp.x; s.pts[i * 3 + 1] = tmp.y; s.pts[i * 3 + 2] = tmp.z;
    }
  }
  function beam(a, b, o = {}) {
    const s = take(); s.kind = 'beam'; s.a.copy(a); s.b.copy(b); s.color.set(tint(o.color ?? 'stormbinder')); s.life = o.life ?? 0.22; s.jitter = o.jitter ?? 0; s.solid = o.solid ?? 0; s.width = (o.width ?? 0.16) * (s.solid ? 1 : 1.55); s.sag = o.sag || 0; s.bend = o.bend || 0; s.grow = o.grow || 0; s.tusk = o.tusk || 0; s.gain = o.gain ?? 1.6; s.follow = o.follow || null; jag(s);
    return s;
  }
  // Part of a circle that opens over the ground. With hold it stays at full size until the end.
  function hoop(c, o) { const s = take(); s.kind = 'hoop'; s.a.copy(c); s.color.set(tint(o.color ?? 'safe')); s.life = o.life; s.age = -o.delay; s.width = o.width * 1.7; s.gain = o.gain; s.jitter = 0; s.n = PER; s.a0 = o.a0; s.a1 = o.a1; s.r0 = o.r0; s.r1 = o.r1; s.hold = o.hold || 0; return s; }
  function drape(s) { const k = s.hold ? 1 - (1 - Math.min(1, s.age / s.hold)) ** 3 : 1 - (1 - s.age / s.life) ** 2.4, r = s.r0 + (s.r1 - s.r0) * k, h = game.world.heightAt, w = game.world.waterLevel ?? -99; for (let i = 0; i < PER; i++) { const a = s.a0 + (s.a1 - s.a0) * i / (PER - 1), x = s.a.x + Math.cos(a) * r, z = s.a.z + Math.sin(a) * r; s.pts[i * 3] = x; s.pts[i * 3 + 1] = Math.max(h(x, z), w) + 0.12; s.pts[i * 3 + 2] = z; } }
  function trail(obj, o = {}) { const s = take(); s.kind = 'trail'; s.obj = obj; s.n = 0; s.color.set(tint(o.color ?? 'stormbinder')); s.life = o.life ?? 0.25; s.width = (o.width ?? 0.2) * (o.solid ? 1 : 1.7); s.solid = o.solid ?? 0; s.gain = o.gain ?? 1.2; s.lift = o.lift || 0; s.grip = o.grip || null; s.blade = !!o.grip; s.about = o.about || null; return { color(from, to, k) { s.color.set(tint(from)).lerp(MIX.set(tint(to)), k); }, stop() { s.stopped = true; s.age = 0; s.obj = null; s.grip = null; } }; }
  // A trail keeps its last four true positions and curves through them, so a fast blade draws an arc, never corners.
  // A trail is a chain of knots with a curve through them: the last two spans are redrawn as the tip moves on, so a fast swing is an arc and never a row of corners.
  // A spin can turn a quarter circle in one frame. Around a body the path between two frames is an arc, so it is drawn as one.
  function arc(r, p, to, D, i1, i2, o) {
    const bx = r[i1] - o.x, bz = r[i1 + 2] - o.z, cx = r[i2] - o.x, cz = r[i2 + 2] - o.z, a = Math.atan2(bz, bx), ra = Math.hypot(bx, bz), rc = Math.hypot(cx, cz); let d = Math.atan2(cz, cx) - a; d = Math.atan2(Math.sin(d), Math.cos(d));
    for (let j = 0; j < D; j++) { const t = j / D, e = a + d * t, q = ra + (rc - ra) * t, i = (to + j) * 3; p[i] = o.x + Math.cos(e) * q; p[i + 1] = r[i1 + 1] + (r[i2 + 1] - r[i1 + 1]) * t; p[i + 2] = o.z + Math.sin(e) * q; }
  }
  function curve(r, p, to, D, i0, i1, i2, i3, lead, o) {
    if (o) { const bx = r[i1] - o.x, bz = r[i1 + 2] - o.z, cx = r[i2] - o.x, cz = r[i2 + 2] - o.z; if (Math.abs(bx * cz - bz * cx) > 0.3 * Math.hypot(bx, bz) * Math.hypot(cx, cz) && Math.hypot(bx, bz) > 0.35 && Math.hypot(cx, cz) > 0.35) { arc(r, p, to, D, i1, i2, o); return; } }
    for (let k = 0; k < 3; k++) { const b = r[i1 + k], c = r[i2 + k], d = r[i3 + k], a = lead ? p[k] : r[i0 + k]; for (let j = 0; j < D; j++) { const t = j / D; p[(to + j) * 3 + k] = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t); } }
  }
  function knot(s, r = s.raw, p = s.pts, at = tmp, last = true) {
    const D = s.blade ? 5 : 3, start = 2 + 2 * D; if (!s.n) { for (let i = 0; i < 4; i++) at.toArray(r, i * 3); for (let i = 0; i < start; i++) at.toArray(p, i * 3); if (last) s.n = start; return; }
    r.copyWithin(3, 0, 9); at.toArray(r, 0); p.copyWithin((1 + 2 * D) * 3, (1 + D) * 3, (PER - D) * 3); if (last) s.n = Math.min(PER, s.n + D); curve(r, p, 1 + D, D, 0, 3, 6, 9, false, s.about);
  }
  const low = new THREE.Vector3(); let at = 0; const M = new Float64Array(9), len = (x, y, z) => Math.sqrt(x * x + y * y + z * z); // numbers shared between functions live in M, so none is made anew each write: M[0..2] is the middle of a blade, M[3] the distance run, M[4..8] width, light and direction for vert
  function vert(s, i, mid) { const wd = M[4], k = M[5], tx = M[6], ty = M[7], tz = M[8];
    for (let e = -1; e <= 1; e += 2) { const o = at * V; data[o] = mid ? M[0] : s.pts[i * 3]; data[o + 1] = mid ? M[1] : s.pts[i * 3 + 1]; data[o + 2] = mid ? M[2] : s.pts[i * 3 + 2]; data[o + 3] = tx; data[o + 4] = ty; data[o + 5] = tz; data[o + 6] = wd; data[o + 7] = e; data[o + 8] = s.color.r * k; data[o + 9] = s.color.g * k; data[o + 10] = s.color.b * k; data[o + 11] = s.solid; data[o + 12] = M[3]; data[o + 13] = s.seed; at++; }
  }
  function update(dt) {
    at = 0; mat.uniforms.uTime.value = game.time % 600;
    for (const s of pool) {
      if (!s.on) continue; s.age += dt;
      if (s.kind === 'hoop') { if (s.age < 0) continue; if (s.age >= s.life) { s.on = false; continue; } drape(s); }
      else if (s.kind === 'beam') { if (s.age >= s.life) { s.on = false; continue; } if (s.follow) { s.follow(s); jag(s); } s.next -= dt; if (s.next <= 0 && s.jitter && !s.follow) { s.next = 0.045; jag(s); } }
      else {
        if (s.stopped && s.age >= s.life) { s.on = false; s.obj = null; continue; }
        s.next -= dt;
        if (s.obj) { s.obj.isVector3 ? tmp.copy(s.obj) : s.obj.getWorldPosition(tmp); tmp.y += s.lift; if ((s.next <= 0 || !s.n) && !(s.blade && s.n && len(tmp.x - s.raw[0], tmp.y - s.raw[1], tmp.z - s.raw[2]) < 0.12)) { /* a blade held still in a hit adds no knots: two in one place would make a corner */ s.next = s.blade ? 0.012 : s.life * 3 / (PER - 1); if (s.grip) { s.grip.getWorldPosition(low); low.lerp(tmp, 0.62); knot(s, s.rawB, s.base, low, false); } knot(s); } if (s.grip) { s.grip.getWorldPosition(low); low.lerp(tmp, 0.62); low.toArray(s.base, 0); } s.pts[0] = tmp.x; s.pts[1] = tmp.y; s.pts[2] = tmp.z; const D = s.blade ? 5 : 3; curve(s.raw, s.pts, 1, D, 0, 0, 3, 6, true, s.about); if (s.grip) curve(s.rawB, s.base, 1, D, 0, 0, 3, 6, true, s.about); }
      }
      let shown = s.n; if (s.grow && s.age < s.grow) { const g = 1 - (1 - s.age / s.grow) ** 2; shown = Math.max(2, Math.ceil(g * s.n)); }
      if (s.n < 2 || at + s.n * 2 + 4 > MAX_PTS * 2) continue;
      const fade = s.kind === 'hoop' ? (s.hold ? Math.min(1, (s.life - s.age) * 2) : 1 - s.age / s.life) : s.kind === 'beam' ? 1 - (s.age / s.life) ** 2 : s.stopped ? 1 - s.age / s.life : 1, flick = s.jitter ? 0.7 + Math.random() * 0.5 : 1;
      let whole = 0, gone = 0; if (s.blade) { for (let i = 1; i < shown; i++) whole += Math.sqrt((s.pts[i * 3] - s.pts[i * 3 - 3]) ** 2 + (s.pts[i * 3 + 1] - s.pts[i * 3 - 2]) ** 2 + (s.pts[i * 3 + 2] - s.pts[i * 3 - 1]) ** 2); if (whole < 0.05) continue; } // a blade tapers by distance travelled, so its tail is always a point
      M[3] = s.kind === 'trail' ? game.time * 4 : 0; for (let i = 0; i < shown; i++) {
        if (i) { const step = Math.sqrt((s.pts[i * 3] - s.pts[i * 3 - 3]) ** 2 + (s.pts[i * 3 + 1] - s.pts[i * 3 - 2]) ** 2 + (s.pts[i * 3 + 2] - s.pts[i * 3 - 1]) ** 2); M[3] += step; gone += step; } const p = Math.max(0, i - 1) * 3, q = Math.min(shown - 1, i + 1) * 3; let x = s.pts[q] - s.pts[p], y = s.pts[q + 1] - s.pts[p + 1], z = s.pts[q + 2] - s.pts[p + 2]; const l = Math.sqrt(x * x + y * y + z * z) || 1; x /= l; y /= l; z /= l;
        const t = s.blade ? Math.min(1, gone / whole) : i / (shown - 1), taper = s.kind === 'hoop' ? 1 : s.tusk ? (1 - t) ** 0.7 * (1 + 0.22 * Math.max(0, 1 - t * 7)) : s.kind === 'trail' ? (1 - t) * Math.min(1, 0.15 + i * 0.4) : Math.min(1, Math.min(t, 1 - t) * 6 + 0.25), k = fade * flick * s.gain * (s.kind === 'trail' ? 1 - t : 1);
        if (s.grip || s.blade) { const j = i * 3, slim = (1 - t ** 1.7) * Math.min(1, 0.35 + t * 5) / 2 /* a crescent: the full blade here, a point where the swing began */, hx = (s.pts[j] - s.base[j]) * slim, hy = (s.pts[j + 1] - s.base[j + 1]) * slim, hz = (s.pts[j + 2] - s.base[j + 2]) * slim; M[0] = s.pts[j] - hx; M[1] = s.pts[j + 1] - hy; M[2] = s.pts[j + 2] - hz; if (i === 0) { M[4] = -2; M[5] = 0; M[6] = 0; M[7] = 0; M[8] = 0; vert(s, i, true); } { M[4] = -1; M[5] = k; M[6] = hx; M[7] = hy; M[8] = hz; vert(s, i, true); } if (i === shown - 1) { M[4] = -2; M[5] = 0; M[6] = 0; M[7] = 0; M[8] = 0; vert(s, i, true); } continue; }
        if (i === 0) { M[4] = 0; M[5] = k; M[6] = x; M[7] = y; M[8] = z; vert(s, i); } { M[4] = s.width * taper * (0.5 + 0.5 * fade); M[5] = k; M[6] = x; M[7] = y; M[8] = z; vert(s, i); } if (i === shown - 1) { M[4] = 0; M[5] = k; M[6] = x; M[7] = y; M[8] = z; vert(s, i); }
      }
    }
    mesh.visible = at > 0; geo.setDrawRange(0, Math.max(0, at / 2 - 1) * 6);
    if (at) { buf.clearUpdateRanges(); buf.addUpdateRange(0, at * V); buf.needsUpdate = true; }
  }
  return { mesh, beam, hoop, trail, update, clear() { for (const s of pool) { s.on = false; s.obj = null; } mesh.visible = false; } };
}
