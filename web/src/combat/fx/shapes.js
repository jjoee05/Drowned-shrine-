// Big moving forms for the abilities: pillars, splashing crowns, shock domes, whirling funnels, blade crescents, whirlpools and storm ceilings.
// All of them are one grid bent in the shader, so any number of them is a single draw call.
import * as THREE from 'three';
import { tint, MAGIC } from '../colors.js';
export const SHAPES = { column: 0, crown: 1, dome: 2, vortex: 3, crescent: 4, pool: 5, storm: 6, orb: 7 }, STYLES = { light: 0, water: 1, shadow: 2, glass: 3 };
const CAP = 30, S = 24, AROUND = 56, ALONG = 14;
const vertexShader = /* glsl */`
attribute vec4 a, b, c, d, e, f; uniform float uTime;
varying vec2 vUv; varying vec3 vCol, vDark, vW; varying vec4 vInfo; varying float vSpin, vFlip, vSize, vClear;
float h1(float n) { return fract(sin(n) * 43758.5453); }
float n1(float x) { float i = floor(x), q = fract(x); q = q * q * (3.0 - 2.0 * q); return mix(h1(i), h1(i + 1.0), q); }
void main() {
  float t = clamp(a.w, 0.0, 1.0), k = b.w, u = uv.x * 6.2831853, v = uv.y, R = b.x, H = b.y, seed = d.w, age = b.z, out3 = 1.0 - pow(1.0 - t, 3.0); vec3 p; float s = sin(u), q = cos(u);
  float ragged = abs(fract(uv.x * 7.0 + seed) - 0.5) * 2.0, tall = n1(floor(fract(uv.x + 0.0001) * 19.0) + seed * 31.0);
  if (k < 0.5) { float r = R * (0.62 + 0.75 * exp(-v * 7.0) + 0.35 * pow(v, 3.0)) * (0.35 + 0.65 * min(1.0, t * 7.0)) * (1.0 - 0.75 * t * t); r *= 1.0 + 0.16 * sin(u * 3.0 + v * 9.0 - uTime * 16.0 + seed * 9.0); p = vec3(s * r, H * v * min(1.0, t * 9.0 + 0.1), q * r); }
  else if (k < 1.5) { float pk = 0.62 + 0.4 * (0.5 + 0.5 * sin(u * 5.0 + seed * 20.0 + sin(u * 3.0) * 1.4)) + 0.2 * sin(u * 13.0 + seed * 7.0) * v + 0.12 * sin(u * 23.0 + seed * 3.0) * v, rise = sin(3.14159 * pow(min(1.0, t * 1.02), 0.62)), r = R * mix(e.y, 1.0, out3) * (0.72 + 0.42 * pow(v, 1.7) * (0.6 + rise * 0.6)); p = vec3(s * r, H * v * pk * rise, q * r); }
  else if (k < 2.5) { float ph = v * 1.5708, r = R * mix(e.y, 1.0, out3); p = vec3(s * cos(ph) * r, sin(ph) * r * H, q * cos(ph) * r); }
  else if (k < 3.5) { float r = R * mix(c.w > 0.5 && c.w < 1.5 ? 0.16 : 0.5, 1.0, pow(v, 1.5)) * (1.0 + 0.13 * sin(v * 12.0 - uTime * 9.0 + u)) * min(1.0, t * 5.0 + 0.15), sway = v * 0.35 * R; p = vec3(s * r + sin(uTime * 3.1 + v * 3.0 + seed * 9.0) * sway * 0.5, H * v * min(1.0, t * 5.0), q * r + cos(uTime * 2.7 + v * 2.6) * sway * 0.5); }
  else if (k < 4.5) { float an = (uv.x - 0.5) * 2.0 * H, w = pow(max(0.0, cos((uv.x - 0.5) * 3.0)), 0.7), r = R * (1.0 - v * e.y * w); p = vec3(sin(an) * r, sin(v * 3.14159) * 0.05 * R, cos(an) * r); }
  else if (k < 5.5) { float grow = min(1.0, t * 4.0), r = R * v * (0.35 + 0.65 * grow), sp = 0.12 * sin(u * 3.0 + v * 11.0 - uTime * 7.0); p = vec3(s * r, 0.12 + H * grow * (1.0 - smoothstep(0.86, 1.0, t)) * (smoothstep(0.12, 0.8, v) * (1.0 - smoothstep(0.84, 1.0, v)) * (1.0 + sp * 2.0)), q * r); }
  else if (k > 6.5) { float ph = v * 3.14159, w = 1.0 + 0.045 * sin(u * 3.0 + uTime * 9.0 + v * 8.0) + 0.03 * sin(u * 5.0 - uTime * 7.0); p = vec3(s * sin(ph), -cos(ph), q * sin(ph)) * R * w; }
  else { float r = R * v; p = vec3(s * r, H * (0.25 - v * v * 0.55 + 0.05 * sin(u * 2.0 + uTime)), q * r); }
  float cy = cos(d.x), sy = sin(d.x), cp = cos(d.y), sp2 = sin(d.y), cr = cos(d.z), sr = sin(d.z);
  p = vec3(p.x * cr - p.y * sr, p.x * sr + p.y * cr, p.z); p = vec3(p.x, p.y * cp - p.z * sp2, p.y * sp2 + p.z * cp); p = vec3(p.x * cy + p.z * sy, p.y, -p.x * sy + p.z * cy);
  p += a.xyz; vW = p; vUv = uv; vCol = c.rgb; vDark = f.rgb; vInfo = vec4(t, k, c.w, seed); vSpin = e.x; vFlip = e.z; vClear = e.w; vSize = max(R, H * 0.4); gl_Position = projectionMatrix * viewMatrix * vec4(p, 1.0);
}`;
const fragmentShader = /* glsl */`
uniform float uTime, uHdr, uLit; uniform vec3 uSun; varying vec2 vUv; varying vec3 vCol, vDark, vW; varying vec4 vInfo; varying float vSpin, vFlip, vSize, vClear;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float n3(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void main() {
  float t = vInfo.x, k = vInfo.y, st = vInfo.z, seed = vInfo.w * 17.0, u = vUv.x * 6.2831853, v = vUv.y; vec3 dx = dFdx(vW), dy = dFdy(vW), view = cameraPosition - vW; float dist = length(view); view /= dist; vec3 n = normalize(cross(dx, dy)); if (dot(n, view) < 0.0) n = -n;
  float near = smoothstep(0.55, 2.3, dist) * mix(mix(0.12, 1.0, smoothstep(2.6, 5.4, dist)), 1.0, vClear > 1.5 ? 0.3 : vClear) /* thin beside the caster's own camera, whole where the enemy stands */, fr = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 2.0);
  // Everything streams: round the form, up it, or both, at its own speed.
  float tw = u + vSpin * uTime, coil = k > 2.5 && k < 3.5 ? v * 5.0 : k > 6.5 ? v * 3.0 : k > 4.5 ? -log(v + 0.06) * (k > 5.5 ? 2.2 : 2.6) : 0.0; float along = k < 0.5 ? v * 2.6 - uTime * 7.0 : k < 1.5 ? v * 3.0 - t * 5.0 : k < 2.5 ? v * 3.0 : k < 3.5 ? v * 4.0 - uTime * 3.0 : k < 4.5 ? v * 2.5 : k < 5.5 ? v * 5.0 + uTime * 1.6 : v * 3.0;
  float ang = tw + coil, rad = (k < 0.5 ? 1.3 : k > 3.5 && k < 4.5 ? 0.0 : 2.0) * (st > 0.5 && st < 1.5 ? clamp(vSize * 0.42, 1.0, 2.6) : 1.0); if (st > 0.5 && st < 1.5) along *= clamp(vSize * 0.3, 1.0, 2.0); vec3 q = k > 3.5 && k < 4.5 ? vec3(vUv.x * 5.0 - uTime * 4.0, v * 7.0, seed) : vec3(cos(ang) * rad + seed, sin(ang) * rad, along);
  float a = n3(q); q += vec3(a, 0.6 - a, a * 0.8) * 0.7; float b = n3(q * 2.3 + vec3(3.1, a * 1.5, 1.7)), c = n3(q * vec3(5.0, 5.0, 3.2) + b * 1.3), f = a * 0.5 + b * 0.32 + c * 0.18; if (k > 5.5 && k < 6.5) f = 0.5 + (f - 0.5) * 2.3; // a storm has a torn hem
 
  float ridge = pow(1.0 - abs(2.0 * b - 1.0), 7.0), gone = t * t, shape = 1.0;
  if (k < 0.5) shape = (1.0 - v * v) * 1.15 - gone * 1.1; else if (k < 1.5) shape = 1.12 - v * v * 0.75 - gone * 0.95; else if (k < 2.5) shape = 0.75 - gone * 1.0 + fr * 0.3; else if (k < 3.5) shape = 1.05 - abs(v - 0.45) * 0.9 - max(0.0, t - 0.72) * 3.6; else if (k < 4.5) { float w = vFlip > 0.5 ? 1.0 - vUv.x : vUv.x, head = t * 3.4; shape = 1.15 - v * 0.85 - max(0.0, t - 0.2) * 1.5 - (1.0 - w) * max(0.0, t - 0.12) * 1.6 - pow(abs(vUv.x - 0.5) * 2.0, 4.0) * 0.7 - smoothstep(head, head + 0.12, w) * 3.0; } // it is swung, not stamped: the edge travels, and the tail burns off behind it else if (k > 6.5) shape = min(1.0, t * 10.0) * 1.05 - max(0.0, t - 0.9) * 9.0; else if (k < 5.5) shape = 1.1 - smoothstep(0.75, 1.0, v) * 0.9 - max(0.0, t - 0.8) * 5.0; else shape = min(1.0, t * 8.0) * 1.15 - smoothstep(0.3, 0.98, v) * 1.25 - max(0.0, t - 0.86) * 8.0;
  if (k > 2.5 && k < 3.5 && (st < 0.5 || st > 1.5)) shape = 1.0 - pow(abs(v - 0.42) * 1.9, 2.0) - max(0.0, t - 0.7) * 3.2 - (1.0 - smoothstep(0.05, 0.6, abs(dot(n, view)))) * 0.75;
  if (st > 1.5 && st < 2.5 && k < 1.5) shape -= (1.0 - smoothstep(0.05, 0.55, abs(dot(n, view)))) * 0.4;
  float body = smoothstep(0.36, 0.62, f + shape - 0.62), lip = body * (1.0 - smoothstep(0.62, 0.86, f + shape - 0.62)), fibre = 0.0, froth = 0.0; bool thrown = st > 0.5 && st < 1.5 && (k < 1.5 || (k > 2.5 && k < 3.5));
  if (thrown) { // water in the air: a sheet drawn out into long threads, the threads into beads, and gaps you can see through
    float whirl = k > 2.5 ? ang : u + vSpin * uTime * 0.25; vec2 o = vec2(cos(whirl), sin(whirl)); float w = clamp(vSize * 0.9, 1.4, 4.5); fibre = n3(vec3(o * w * 2.2 + seed, v * 1.5 - uTime * 1.6)); froth = n3(vec3(o * w * 7.0 + seed, v * 6.0 - uTime * 4.2)); float bead = n3(vec3(o * w * 9.0, v * vSize * 5.0 - uTime * 3.0)), torn = k > 2.5 ? 0.12 + v * 0.34 + max(0.0, t - 0.6) * 1.6 : v * (k < 0.5 ? 0.42 : 0.62) + gone * 0.75;
    body = smoothstep(0.0, 0.12, fibre * 0.62 + froth * 0.38 - 0.16 - torn * 0.72 + (bead - 0.5) * v * 0.7); lip = body * (1.0 - smoothstep(0.1, 0.3, fibre * 0.62 + froth * 0.38 - 0.16 - torn * 0.72)); }
  if (k > 5.5 && k < 6.5) { // a sky of cloud: thick in the middle, torn to nothing at its rim, slate below, silver where the sun gets in, lit from inside by its own lightning
    float an2 = u + uTime * 0.05 * vSpin + 1.1 / (v + 0.35); vec2 pd = vec2(cos(an2), sin(an2)) * v * vSize * 0.21; vec3 cp = vec3(pd, uTime * 0.09 + seed); float warp = n3(cp * 0.9); cp.xy += (warp - 0.5) * 1.3; float d1 = n3(cp) * 0.5 + n3(cp * 2.2) * 0.27 + n3(cp * 4.6) * 0.15 + n3(cp * 9.4) * 0.08, d2 = n3(cp + uSun * 0.3) * 0.6 + n3((cp + uSun * 0.16) * 2.2) * 0.4;
    float dens = smoothstep(0.3, 0.62, d1 + 0.42 - v * v * 0.95) * min(1.0, t * 22.0) * (1.0 - smoothstep(0.9, 1.0, t)); if (dens < 0.004) discard; float lit2 = clamp(0.42 + (d1 - d2) * 2.6, 0.0, 1.0), beat = floor(uTime * 6.0), live = step(0.62, h3(vec3(beat, seed, 1.0))) * (1.0 - fract(uTime * 6.0)); vec2 hot = (vec2(h3(vec3(beat, 2.0, seed)), h3(vec3(beat, 5.0, seed))) - 0.5) * vSize * 0.26; float inner = live * exp(-dot(pd - hot, pd - hot) * 1.4) * (0.35 + d1);
    vec3 slate = mix(vDark, vec3(dot(vDark, vec3(0.33))), 0.6); vec3 cc = mix(slate * 0.22, mix(vCol, vec3(1.0), 0.45) * 0.42, lit2 * 0.75 + (1.0 - dens) * 0.35) + mix(vCol, vec3(1.0), 0.45) * inner * 2.2 * uHdr; float ca = dens * 0.95; gl_FragColor = vec4(cc * ca, ca) * near;
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
    return; }
  if (body < 0.004) discard;
 vec3 col; float al;
  if (st < 0.5) { // light: a white-hot seam inside colour, burning at its torn edges
    float soft = pow(clamp(dot(n, view), 0.0, 1.0), 1.4); float glow = (0.1 + 0.6 * f * f) * soft, seam = ridge * soft * (0.35 + 0.9 * c); if (k < 0.5) seam += pow(soft, 9.0) * (0.35 + 0.5 * a) * (1.0 - t); if (k > 1.5 && k < 2.5) { glow = fr * fr * fr * 1.0 + fr * fr * f * 0.35; seam = ridge * fr * fr * 0.7; } if (k > 3.5 && k < 4.5) { float ed = smoothstep(0.16, 0.0, v); glow = 0.2 + 0.5 * f * (1.0 - v) + ed * 0.8; seam = ed * 0.95 + ridge * 0.35 * (1.0 - v); }
    vec3 rich = vCol * vCol * 1.35; col = rich * (glow + lip * 0.55) + mix(vCol, vec3(1.0), 0.1 + 0.6 * smoothstep(0.7, 1.15, seam)) * seam * (1.0 - t * 0.6); col *= body * uHdr * 0.8; al = body * clamp(glow * 0.35 + seam * 0.4, 0.0, 0.7);
  } else if (st < 1.5) { // water: deep and clear below, torn to foam above, wet light on every fold
    vec3 nn = normalize(n + vec3(a - 0.5, b - 0.5, c - 0.5) * 1.3); float sun = max(0.0, dot(nn, uSun)), spec = pow(max(0.0, dot(reflect(-uSun, nn), view)), 34.0), fine = n3(vW * 9.0 + vec3(b, uTime * 1.6, seed)), web = pow(1.0 - abs(2.0 * c - 1.0), 5.0) * (0.35 + 0.9 * fine), crest = clamp((k < 1.5 ? smoothstep(0.35, 0.95, v) * 0.55 : k < 3.5 ? smoothstep(0.7, 1.0, v) * 0.4 : smoothstep(0.74, 0.9, v) * 0.34) + lip * 0.35, 0.0, 1.0), foam = clamp(web * (0.5 + crest) + smoothstep(0.62, 0.95, b * 0.45 + fine * 0.5 + crest * 0.42), 0.0, 1.0), vein = ridge * 0.5; foam *= mix(0.1, 1.0, smoothstep(2.9, 5.2, dist)); // lace, not patches, and none right beside the camera
    col = mix(vDark * 0.6, vCol * 0.8, clamp(0.12 + sun * 0.5 + fr * 0.55 + (f - 0.5) * 0.7, 0.0, 1.0)) + vCol * vein * 0.45; col = mix(col, mix(vCol, vec3(1.0), 0.8) * (1.25 + 0.7 * sun), foam * 0.8) + vec3(1.0) * spec * 1.4; al = body * clamp(0.52 + fr * 0.32 + foam * 0.4, 0.0, 0.95) * (k < 1.5 ? 1.0 - smoothstep(0.45, 1.0, v + fine * 0.35 - 0.15) * 0.75 : 1.0); col *= al;
    if (thrown) { float white = clamp(smoothstep(0.42, 0.78, froth * 0.75 + v * 0.3 + (fibre - 0.5) * 0.4) * 0.75 + lip * 0.7, 0.0, 1.0) * mix(0.25, 1.0, smoothstep(2.9, 5.0, dist)); vec3 thin = mix(vDark, vCol * 0.62, 0.35 + 0.4 * fibre + 0.25 * sun); col = mix(thin, mix(vCol, vec3(1.0), 0.8) * (0.92 + 0.6 * sun), white) + vec3(1.0) * spec * 0.9 + mix(vCol, vec3(1.0), 0.6) * fr * 0.22; al = body * clamp(0.26 + 0.3 * fr + white * 0.62, 0.0, 0.94) * (1.0 - smoothstep(0.7, 1.0, t)); col *= al; }
    col *= uLit; // water has no light of its own: at night it is dark
  } else if (st < 2.5) { // shadow: something dark and thick, with light travelling inside it
    float lit = 0.5 + 0.5 * dot(n, uSun), flash = pow(n3(vec3(cos(ang), sin(ang), v * 2.0 + uTime * 6.0 + seed)), 5.0) * 2.6; col = vDark * (0.03 + 0.2 * f * lit) + vCol * (ridge * ridge * 0.3 + lip * 0.22 + flash * (0.25 + ridge)); al = body * (0.55 + 0.4 * f) * (k > 5.5 ? 0.94 : 0.82); col *= al; col += vCol * ridge * flash * body * 0.5 * uHdr;
  } else { // glass: thin, with colour splitting along its curve
    vec3 split = 0.5 + 0.5 * cos(6.2832 * (fr * 1.4 + f * 0.8 + vec3(0.0, 0.2, 0.42))); float cut = smoothstep(0.013, 0.0, abs(b - 0.5)) * (0.25 + fr) + smoothstep(0.02, 0.0, abs(c - 0.5)) * fr * 0.5; col = (vCol * (0.05 + fr * 0.7) + split * fr * 0.35 + vec3(1.0) * cut * 0.5) * body * uHdr; al = body * (0.08 + fr * 0.4 + cut * 0.4);
  }
  near *= vClear > 1.5 ? 0.9 * smoothstep(0.42, 0.0, v) * smoothstep(0.42, 0.0, v) : mix(1.0, 0.16 + 0.95 * smoothstep(0.45, 0.02, v), vClear); // clear in the middle, bright at the rim: a ward you can fight through
  gl_FragColor = vec4(col * near, al * near);
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;

export function createShapes(game) {
  const data = new Float32Array(CAP * S), buf = new THREE.InstancedInterleavedBuffer(data, S, 1).setUsage(THREE.DynamicDrawUsage), geo = new THREE.InstancedBufferGeometry(), grid = new THREE.PlaneGeometry(1, 1, AROUND, ALONG);
  geo.setIndex(grid.index); geo.setAttribute('position', grid.attributes.position); geo.setAttribute('uv', grid.attributes.uv); 'abcdef'.split('').forEach((n, i) => geo.setAttribute(n, new THREE.InterleavedBufferAttribute(buf, 4, i * 4))); geo.instanceCount = 0;
  const mat = new THREE.ShaderMaterial({ vertexShader, fragmentShader, uniforms: { uTime: { value: 0 }, uHdr: { value: 1 }, uLit: { value: 1 }, uSun: { value: new THREE.Vector3(0.4, 0.75, 0.5).normalize() } }, side: THREE.DoubleSide, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true });
  const mesh = new THREE.Mesh(geo, mat); mesh.name = 'fx-shapes'; mesh.frustumCulled = false; mesh.renderOrder = 18; mesh.visible = false; mesh.onBeforeRender = (r) => { mat.uniforms.uHdr.value = r.getRenderTarget() ? 1.7 : 1; mat.uniformsNeedUpdate = true; }; game.scene.add(mesh);
  const pool = Array.from({ length: CAP }, () => ({ on: false, age: 0, life: 1, pos: new THREE.Vector3(), col: new THREE.Color(), dark: new THREE.Color(), kind: 0, style: 0, radius: 1, height: 1, yaw: 0, pitch: 0, roll: 0, seed: 0, spin: 0, from: 0.1, gain: 1, follow: null, id: 0 })); let ids = 0;
  return {
    mesh,
    // put('crown', pos, { style, color, radius, height, life, delay, from, spin, yaw, pitch, roll, gain, follow })
    // from: how open it starts (crown, dome) or how thick it is (crescent). height is the arc in radians for a crescent. Returns a handle with end().
    put(kind, pos, o = {}) {
      const s = pool.find((q) => !q.on) || pool.reduce((m, q) => (q.age / q.life > m.age / m.life ? q : m)), id = ++ids, name = o.color ?? 'stormbinder'; s.on = true; s.id = id; s.age = -(o.delay || 0); s.life = o.life ?? 0.6; s.pos.copy(pos); s.kind = SHAPES[kind] ?? 0; s.style = STYLES[o.style] ?? 0; s.radius = o.radius ?? 2; s.height = o.height ?? (kind === 'dome' ? 1 : 2); s.yaw = o.yaw || 0; s.pitch = o.pitch || 0; s.roll = o.roll || 0; s.seed = Math.random(); s.spin = o.spin ?? 1.5; s.from = o.from ?? (kind === 'crescent' ? 0.42 : 0.12); s.flip = o.flip ? 1 : 0; s.clear = o.clear || 0; s.gain = o.gain ?? 1; s.follow = o.follow || null;
      s.col.set(tint(name)); s.dark.set(MAGIC[name]?.dark ?? tint(name === 'stone' ? 'stone' : 'waterDeep')); return { pos: s.pos, size(r) { if (s.id === id) s.radius = r; }, pin(k, yaw) { if (s.id === id && s.on) { s.age = k * s.life; s.yaw = yaw; } }, /* pin: hold it at one moment of its life */ live: () => s.on && s.id === id, end(sec = 0.3) { if (s.on && s.id === id && s.age < s.life * 0.8) { const left = sec / 0.2; s.life = left; s.age = left * 0.8; } } };
    },
    update(dt) {
      let n = 0; mat.uniforms.uTime.value = game.time % 900; const power = game.render?.moods?.now?.sunPower; if (power !== undefined) mat.uniforms.uLit.value = Math.min(1, 0.22 + power * 0.24); const sun = game.render?.sun; if (sun?.position && sun.target) mat.uniforms.uSun.value.subVectors(sun.position, sun.target.position).normalize();
      for (const s of pool) { if (!s.on) continue; s.age += dt; if (s.age < 0) continue; if (s.age >= s.life) { s.on = false; s.follow = null; continue; } if (s.follow) s.pos.copy(s.follow); const i = n++ * S;
        data[i] = s.pos.x; data[i + 1] = s.pos.y; data[i + 2] = s.pos.z; data[i + 3] = s.age / s.life; data[i + 4] = s.radius; data[i + 5] = s.height; data[i + 6] = s.age; data[i + 7] = s.kind; data[i + 8] = s.col.r * s.gain; data[i + 9] = s.col.g * s.gain; data[i + 10] = s.col.b * s.gain; data[i + 11] = s.style; data[i + 12] = s.yaw; data[i + 13] = s.pitch; data[i + 14] = s.roll; data[i + 15] = s.seed; data[i + 16] = s.spin; data[i + 17] = s.from; data[i + 18] = s.flip; data[i + 19] = s.clear; data[i + 20] = s.dark.r; data[i + 21] = s.dark.g; data[i + 22] = s.dark.b; }
      geo.instanceCount = n; mesh.visible = n > 0; if (n) { buf.clearUpdateRanges(); buf.addUpdateRange(0, n * S); buf.needsUpdate = true; }
    },
    clear() { for (const s of pool) { s.on = false; s.follow = null; } mesh.visible = false; geo.instanceCount = 0; },
  };
}

// Real light on the world for an instant. The renderer lends its lights to whichever of these matter most.
export function createFlashes(game) {
  const pool = [0, 1, 2].map(() => { const l = new THREE.PointLight(0xffffff, 0, 10, 1.6); l.visible = false; game.scene.add(l); return { l, age: 1, life: 1, power: 0, flick: 0 }; });
  return {
    put(pos, o = {}) { const s = pool.reduce((m, q) => (q.age / q.life > m.age / m.life ? q : m)); s.l.position.copy(pos); s.l.position.y += o.up ?? 1.2; s.l.color.set(tint(o.color ?? 'stormbinder')); s.l.distance = o.range ?? 11; s.life = o.life ?? 0.35; s.power = (o.power ?? 40) * 0.42; s.flick = o.flick || 0; s.age = 0; s.l.visible = true; },
    update(dt) { for (const s of pool) { if (!s.l.visible) continue; s.age += dt; if (s.age >= s.life) { s.l.visible = false; s.l.intensity = 0; } else { const k = 1 - s.age / s.life; s.l.intensity = s.power * k * k * (s.flick ? 0.5 + Math.random() * s.flick : 1); } } },
    clear() { for (const s of pool) { s.l.visible = false; s.l.intensity = 0; s.age = s.life; } },
  };
}
