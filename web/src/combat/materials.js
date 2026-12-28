// Glass and ice: a lit surface with a bright rim and drifting inner glints. Works on skinned meshes too, so the Echo can wear it.
import * as THREE from 'three';
import { MOODS, rng } from '../core/art.js';
import { tint, PALETTE } from './colors.js';
export function crystal({ color = 'glasswright', part = 'core', rim = 'glasswright', opacity = 0.3, rimPower = 1, vertexColors = false, flat = true, roughness = 0.12, facets = false } = {}) {
  const mat = new THREE.MeshStandardMaterial({ color: tint(color, part), roughness, metalness: 0, transparent: true, opacity, side: THREE.DoubleSide, flatShading: flat, vertexColors: vertexColors || facets }), u = { uRim: { value: new THREE.Color().set(tint(rim)) }, uPow: { value: rimPower }, uTime: { value: 0 }, uSky: { value: new THREE.Color(MOODS.day.horizon) }, uLow: { value: facets ? tint(rim, 'dark') : PALETTE.water }, uEnv: { value: facets ? 0.6 : 0.3 } }; if (facets) mat.defines = { ...mat.defines, FACETS: 1 };
  mat.onBeforeCompile = (s) => { Object.assign(s.uniforms, u); s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vObj;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvObj = position;'); s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nuniform vec3 uRim, uSky, uLow; uniform float uPow, uTime, uEnv; varying vec3 vObj;\nvec2 cell2(vec2 p) { p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p) * 43758.5453); }\n// distance to the nearest straight break between plates of ice\nfloat crackle(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9.0, b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)), d = g + cell2(i + g) - f; float l = dot(d, d); if (l < a) { b = a; a = l; } else if (l < b) b = l; } return sqrt(b) - sqrt(a); }\nfloat hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }\nfloat noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }\nfloat fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.13 + 7.1) * 0.29 + noise(p * 4.41 + 3.7) * 0.16; }\n').replace('#include <opaque_fragment>', `
    { vec3 cv = normalize(vViewPosition); float cr = pow(1.0 - abs(dot(normal, cv)), 2.4), gl = dot(normal, vec3(0.5, 0.7, 0.3)) * 5.0 + dot(vViewPosition, vec3(0.5, 1.1, 0.2)) * 1.4 + uTime * 0.35;
      float st = pow(0.5 + 0.5 * sin(gl), 22.0) + 0.5 * pow(0.5 + 0.5 * sin(gl * 1.7 + 1.3), 34.0);
      vec3 rf = inverseTransformDirection(reflect(-cv, normal), viewMatrix); vec3 env = mix(uLow, uSky, smoothstep(-0.25, 0.5, rf.y + 0.12 * sin(rf.x * 7.0 + rf.z * 5.0)));
      float fr = 0.12 + 0.75 * cr; outgoingLight = mix(outgoingLight, env, fr * uEnv); diffuseColor.a *= mix(0.25, 1.0, smoothstep(1.6, 3.6, length(vViewPosition)));
      #ifndef FACETS
        #ifdef USE_COLOR
        { // ice: frost on its back, old cracks deep inside, light pooling where it is thin
          vec2 iq = vObj.xz * 0.9 + vObj.y * 0.7; float up = clamp(vObj.y / 1.8, 0.0, 1.3), fl = fbm(vec2(vObj.x * 3.4, (vObj.z + vObj.y) * 0.45)), ck = crackle(iq * 0.75 + (fbm(iq * 2.0) - 0.5) * 0.3), ck2 = crackle(iq * 2.1 + 11.0 + (fbm(iq * 3.0) - 0.5) * 0.25), frost = smoothstep(0.62, 1.0, up + (fbm(vec2(vObj.x * 4.0, (vObj.z + vObj.y) * 0.7)) - 0.5) * 1.1), glitter = pow(noise(vObj.xz * 60.0 + vObj.y * 40.0 + cv.xy * 9.0), 14.0);
          outgoingLight *= 0.35 + 1.05 * fl; outgoingLight = mix(mix(vec3(dot(outgoingLight, vec3(0.33))), outgoingLight, 0.72) * vec3(0.55, 0.72, 0.86), outgoingLight * 1.15, smoothstep(0.05, 0.75, up)); outgoingLight += mix(uRim, vec3(0.8, 0.95, 1.0), 0.6) * (smoothstep(0.03, 0.0, ck) * 0.3 + smoothstep(0.03, 0.0, ck2) * 0.1 * smoothstep(0.4, 0.7, fl) + smoothstep(0.22, 0.0, ck) * 0.07) + uRim * pow(clamp(1.0 - abs(dot(normal, cv)), 0.0, 1.0), 1.5) * 0.35; outgoingLight = mix(outgoingLight, vec3(0.80, 0.93, 0.95) * (0.55 + 0.5 * dot(normal, vec3(0.3, 0.85, 0.3))), frost * 0.8) + vec3(1.0) * glitter * 1.5; }
        #endif
      #endif
      #ifdef FACETS
        float ed = smoothstep(0.7, 1.0, vColor.r), crk = smoothstep(0.022, 0.0, abs(fbm(vObj.xy * 2.6 + vObj.z) - 0.5)) * (1.0 - ed), veil = fbm(vObj.xy * vec2(1.6, 5.0) + uTime * 0.06); vec3 split = 0.5 + 0.5 * cos(6.2832 * (cr * 1.6 + veil * 0.7 + vec3(0.0, 0.18, 0.4))); outgoingLight += mix(uRim, vec3(1.0), 0.5) * (ed * 0.95 + crk * 0.5) + uRim * (0.05 + 0.34 * veil * veil) + uRim * split * cr * 0.55; diffuseColor.a += crk * 0.3 + veil * 0.12; diffuseColor.a = max(diffuseColor.a, ed * 0.85 * smoothstep(0.0, 0.2, diffuseColor.a));
      #endif
      outgoingLight = outgoingLight * 0.9 + (uRim * cr * 1.1 + mix(uRim, vec3(1.0), 0.65) * st * 0.55) * uPow; diffuseColor.a = clamp(diffuseColor.a + diffuseColor.a * (cr * 1.6 + st * 0.9), 0.0, 0.96) * smoothstep(0.9, 2.7, length(vViewPosition)); }
    #include <opaque_fragment>`); };
  mat.forceSinglePass = true; // one pass, one shader, both warmed at load: two passes were built again on every cast
  mat.customProgramCacheKey = () => 'crystal' + facets; mat.crystal = u; return mat;
}

// One shard of broken pane: facets around an off-centre crack, and a bright cut edge that is thick enough to read from the sofa.
export function shard(w, h, seed = 1) {
  const r = rng(Math.floor(seed * 97) + 3), n = 7, cx = (r() - 0.5) * w * 0.7, cy = (r() - 0.5) * h * 0.7, v = [], c = [], P = [];
  for (let i = 0; i < n; i++) { const a = i / n * 6.283 + (r() - 0.5) * 0.5, k = 0.78 + r() * 0.3; P.push([Math.cos(a) * w * k, Math.sin(a) * h * k, (r() - 0.5) * 0.16]); }
  const inset = (p) => { const l = Math.hypot(p[0] - cx, p[1] - cy), k = 1 - 0.026 / l; return [cx + (p[0] - cx) * k, cy + (p[1] - cy) * k, p[2] + 0.02]; }, tri = (a, b, d, ca, cb, cd) => { v.push(...a, ...b, ...d); for (const q of [ca, cb, cd]) c.push(q, q, q); };
  for (let i = 0; i < n; i++) { const a = P[i], b = P[(i + 1) % n], ia = inset(a), ib = inset(b), t = 0.3 + r() * 0.3, mid = [cx, cy, 0.14]; tri(mid, ia, ib, t, t, t); tri(ia, a, b, 1, 1, 1); tri(ia, b, ib, 1, 1, 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.computeVertexNormals(); return g;
}
