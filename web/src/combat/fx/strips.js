// Lightning, beams, whips and weapon trails: every ribbon in the game is written into one buffer and drawn in one call.
import * as THREE from 'three';
import { tint } from '../colors.js';
const MIX = new THREE.Color(), MAX_PTS = 3000, V = 12, PER = 26;
const vertexShader = /* glsl */`
attribute vec4 tan4; attribute float side; attribute vec4 col; varying vec4 vCol; varying float vS;
void main() {
  vec3 dir = cross(tan4.xyz, cameraPosition - position); float l = length(dir);
  vec3 p = position + (l > 1e-5 ? dir / l : vec3(0.0)) * side * tan4.w;
  float near = smoothstep(2.5, 7.0, distance(cameraPosition, position)); vCol = vec4(col.rgb * near, col.a); vS = side; gl_Position = projectionMatrix * viewMatrix * vec4(p, 1.0);
}`;
const fragmentShader = /* glsl */`
uniform float uHdr; varying vec4 vCol; varying float vS;
void main() {
  float x = abs(vS), glow = pow(1.0 - x, 1.6), core = smoothstep(0.24, 0.06, x), body = smoothstep(1.0, 0.75, x);
  float i = min(1.0, max(max(vCol.r, vCol.g), vCol.b)); if (i < 0.003) discard;
  vec3 light = vCol.rgb * glow + vec3(core) * i * 0.85;
  vec3 solid = vCol.rgb * body * (0.55 + 0.45 * smoothstep(-0.9, 0.7, vS)) + vec3(smoothstep(0.12, 0.0, abs(vS - 0.45))) * i * 0.6;
  gl_FragColor = vec4(mix(light * uHdr, solid, vCol.a), mix(max(glow * 0.7, body * 0.3), body * 0.85, vCol.a) * min(1.0, i * 1.5));
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;
export function createStrips(game) {
  const data = new Float32Array(MAX_PTS * 2 * V), buf = new THREE.InterleavedBuffer(data, V).setUsage(THREE.DynamicDrawUsage), geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.InterleavedBufferAttribute(buf, 3, 0)); geo.setAttribute('tan4', new THREE.InterleavedBufferAttribute(buf, 4, 3));
  geo.setAttribute('side', new THREE.InterleavedBufferAttribute(buf, 1, 7)); geo.setAttribute('col', new THREE.InterleavedBufferAttribute(buf, 4, 8));
  const idx = new Uint16Array((MAX_PTS - 1) * 6); for (let i = 0; i < MAX_PTS - 1; i++) idx.set([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2], i * 6);
  geo.setIndex(new THREE.BufferAttribute(idx, 1)); geo.setDrawRange(0, 0);
  const mat = new THREE.ShaderMaterial({ vertexShader, fragmentShader, uniforms: { uHdr: { value: 1 } }, side: THREE.DoubleSide, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true });
  const mesh = new THREE.Mesh(geo, mat); mesh.frustumCulled = false; mesh.renderOrder = 21; mesh.name = 'fx-strips'; mesh.onBeforeRender = (r) => { mat.uniforms.uHdr.value = r.getRenderTarget() ? 1.7 : 1; mat.uniformsNeedUpdate = true; };  game.scene.add(mesh);

  // Fixed pool. A strip is a list of points with a colour; what moves them depends on its kind.
  const pool = Array.from({ length: 96 }, () => ({ on: false, pts: new Float32Array(PER * 3), n: 0, a: new THREE.Vector3(), b: new THREE.Vector3(), color: new THREE.Color(), age: 0, life: 1, width: 0.1, solid: 0, jitter: 0, next: 0, kind: 'beam', obj: null, stopped: false, follow: null, gain: 1 }));
  const tmp = new THREE.Vector3(), dir = new THREE.Vector3(), u = new THREE.Vector3(), w = new THREE.Vector3();
  function take() { let s = pool.find((q) => !q.on); if (!s) { s = pool.reduce((m, q) => (q.kind !== 'trail' && q.age / q.life > m.age / m.life ? q : m), pool[0]); } s.on = true; s.age = 0; s.next = 0; s.obj = null; s.follow = null; s.stopped = false; s.solid = 0; s.gain = 1; s.sag = 0; s.bend = 0; s.grow = 0; s.tusk = 0; return s; }
  function jag(s) {
    dir.subVectors(s.b, s.a); const len = dir.length() || 0.001; dir.divideScalar(len);
    u.set(-dir.z, 0, dir.x); if (u.lengthSq() < 1e-4) u.set(1, 0, 0); u.normalize(); w.crossVectors(dir, u);
    let ox = 0, oy = 0; const n = s.n = s.jitter ? Math.min(PER, Math.max(6, Math.ceil(len * 2.2))) : s.sag || s.bend || s.follow ? PER : 2;
    for (let i = 0; i < n; i++) {
      const t = i / (n - 1), pin = Math.sin(t * Math.PI); ox = ox * 0.55 + (Math.random() - 0.5) * s.jitter; oy = oy * 0.55 + (Math.random() - 0.5) * s.jitter;
      tmp.copy(s.a).addScaledVector(dir, t * len).addScaledVector(u, ox * pin * 1.6).addScaledVector(w, oy * pin * 1.6).addScaledVector(u, pin * (s.bend || 0)); tmp.y += pin * (s.sag || 0);
      s.pts[i * 3] = tmp.x; s.pts[i * 3 + 1] = tmp.y; s.pts[i * 3 + 2] = tmp.z;
    }
  }
  function beam(a, b, o = {}) {
    const s = take(); s.kind = 'beam'; s.a.copy(a); s.b.copy(b); s.color.set(tint(o.color ?? 'stormbinder')); s.life = o.life ?? 0.22; s.width = o.width ?? 0.16; s.jitter = o.jitter ?? 0; s.solid = o.solid ?? 0; s.sag = o.sag || 0; s.bend = o.bend || 0; s.grow = o.grow || 0; s.tusk = o.tusk || 0; s.gain = o.gain ?? 1.6; s.follow = o.follow || null; jag(s);
    return s;
  }
  // Part of a circle that opens over the ground. With hold it stays at full size until the end.
  function hoop(c, o) { const s = take(); s.kind = 'hoop'; s.a.copy(c); s.color.set(tint(o.color ?? 'safe')); s.life = o.life; s.age = -o.delay; s.width = o.width; s.gain = o.gain; s.jitter = 0; s.n = PER; s.a0 = o.a0; s.a1 = o.a1; s.r0 = o.r0; s.r1 = o.r1; s.hold = o.hold || 0; return s; }
  function drape(s) { const k = s.hold ? 1 - (1 - Math.min(1, s.age / s.hold)) ** 3 : 1 - (1 - s.age / s.life) ** 2.4, r = s.r0 + (s.r1 - s.r0) * k, h = game.world.heightAt, w = game.world.waterLevel ?? -99; for (let i = 0; i < PER; i++) { const a = s.a0 + (s.a1 - s.a0) * i / (PER - 1), x = s.a.x + Math.cos(a) * r, z = s.a.z + Math.sin(a) * r; s.pts[i * 3] = x; s.pts[i * 3 + 1] = Math.max(h(x, z), w) + 0.12; s.pts[i * 3 + 2] = z; } }
  function trail(obj, o = {}) { const s = take(); s.kind = 'trail'; s.obj = obj; s.n = 0; s.color.set(tint(o.color ?? 'stormbinder')); s.life = o.life ?? 0.25; s.width = o.width ?? 0.2; s.solid = o.solid ?? 0; s.gain = o.gain ?? 1.2; s.lift = o.lift || 0; return { color(from, to, k) { s.color.set(tint(from)).lerp(MIX.set(tint(to)), k); }, stop() { s.stopped = true; s.age = 0; s.obj = null; } }; }
  let at = 0;
  function vert(s, i, wd, k, tx, ty, tz) {
    for (let e = -1; e <= 1; e += 2) { const o = at * V; data[o] = s.pts[i * 3]; data[o + 1] = s.pts[i * 3 + 1]; data[o + 2] = s.pts[i * 3 + 2]; data[o + 3] = tx; data[o + 4] = ty; data[o + 5] = tz; data[o + 6] = wd; data[o + 7] = e; data[o + 8] = s.color.r * k; data[o + 9] = s.color.g * k; data[o + 10] = s.color.b * k; data[o + 11] = s.solid; at++; }
  }
  function update(dt) {
    at = 0;
    for (const s of pool) {
      if (!s.on) continue; s.age += dt;
      if (s.kind === 'hoop') { if (s.age < 0) continue; if (s.age >= s.life) { s.on = false; continue; } drape(s); }
      else if (s.kind === 'beam') { if (s.age >= s.life) { s.on = false; continue; } if (s.follow) { s.follow(s); jag(s); } s.next -= dt; if (s.next <= 0 && s.jitter && !s.follow) { s.next = 0.045; jag(s); } }
      else {
        if (s.stopped && s.age >= s.life) { s.on = false; s.obj = null; continue; }
        s.next -= dt;
        if (s.obj) { s.obj.isVector3 ? tmp.copy(s.obj) : s.obj.getWorldPosition(tmp); tmp.y += s.lift; if (s.next <= 0 || !s.n) { s.next = s.life / (PER - 1); s.pts.copyWithin(3, 0, (PER - 1) * 3); s.n = Math.min(PER, s.n + 1); } s.pts[0] = tmp.x; s.pts[1] = tmp.y; s.pts[2] = tmp.z; }
      }
      let shown = s.n; if (s.grow && s.age < s.grow) { const g = 1 - (1 - s.age / s.grow) ** 2; shown = Math.max(2, Math.ceil(g * s.n)); }
      if (s.n < 2 || at + s.n * 2 + 4 > MAX_PTS * 2) continue;
      const fade = s.kind === 'hoop' ? (s.hold ? Math.min(1, (s.life - s.age) * 2) : 1 - s.age / s.life) : s.kind === 'beam' ? 1 - (s.age / s.life) ** 2 : s.stopped ? 1 - s.age / s.life : 1, flick = s.jitter ? 0.7 + Math.random() * 0.5 : 1;
      for (let i = 0; i < shown; i++) {
        const p = Math.max(0, i - 1) * 3, q = Math.min(shown - 1, i + 1) * 3; let x = s.pts[q] - s.pts[p], y = s.pts[q + 1] - s.pts[p + 1], z = s.pts[q + 2] - s.pts[p + 2]; const l = Math.hypot(x, y, z) || 1; x /= l; y /= l; z /= l;
        const t = i / (shown - 1), taper = s.kind === 'hoop' ? 1 : s.tusk ? (1 - t) ** 0.7 * (1 + 0.22 * Math.max(0, 1 - t * 7)) : s.kind === 'trail' ? (1 - t) * Math.min(1, 0.15 + i * 0.4) : Math.min(1, Math.min(t, 1 - t) * 6 + 0.25), k = fade * flick * s.gain * (s.kind === 'trail' ? 1 - t : 1);
        if (i === 0) vert(s, i, 0, k, x, y, z); vert(s, i, s.width * taper * (0.5 + 0.5 * fade), k, x, y, z); if (i === shown - 1) vert(s, i, 0, k, x, y, z);
      }
    }
    mesh.visible = at > 0; geo.setDrawRange(0, Math.max(0, at / 2 - 1) * 6);
    if (at) { buf.clearUpdateRanges(); buf.addUpdateRange(0, at * V); buf.needsUpdate = true; }
  }
  return { mesh, beam, hoop, trail, update, clear() { for (const s of pool) { s.on = false; s.obj = null; } mesh.visible = false; } };
}
