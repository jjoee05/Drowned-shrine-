// Spectral animals built in code: one mesh and one draw call each, with legs and wings moved in the shader.
import * as THREE from 'three';
import { tint, MAGIC } from '../colors.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
// Skins a tube through rings of [x, y, z, halfWidth, halfHeight]. bone = [pivotY, pivotZ, phase, amount]; amount below 0 means a wing.
function loft(rings, bone = [0, 0, 0, 0], sides = 10) {
  const v = [], idx = [], b = []; const n = rings.length;
  rings.forEach(([x, y, z, w, h], i) => {
    const p = rings[Math.max(0, i - 1)], q = rings[Math.min(n - 1, i + 1)], d = new THREE.Vector3(q[0] - p[0], q[1] - p[1], q[2] - p[2]).normalize();
    const r = new THREE.Vector3(1, 0, 0); if (Math.abs(d.x) > 0.9) r.set(0, 0, 1); const u = new THREE.Vector3().crossVectors(d, r).normalize(); r.crossVectors(u, d).normalize();
    for (let s = 0; s < sides; s++) { const a = s / sides * Math.PI * 2, c = Math.cos(a) * w, e = Math.sin(a) * h; v.push(x + r.x * c + u.x * e, y + r.y * c + u.y * e, z + r.z * c + u.z * e); b.push(...bone); }
  });
  for (let i = 0; i < n - 1; i++) for (let s = 0; s < sides; s++) { const a = i * sides + s, c = i * sides + (s + 1) % sides; idx.push(a, a + sides, c, c, a + sides, c + sides); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.setAttribute('bone', new THREE.Float32BufferAttribute(b, 4)); g.setIndex(idx); g.computeVertexNormals(); return g;
}
const cache = {};
const round = (r, y) => [0, y, 0, r, r];
const MAKE = {
  wolf() {
    const P = [loft([[0, .78, -.72, .03, .03], [0, .8, -.66, .15, .17], [0, .8, -.42, .17, .2], [0, .79, -.1, .15, .18], [0, .82, .2, .2, .26], [0, .9, .42, .19, .25], [0, 1.02, .6, .14, .18], [0, 1.12, .74, .13, .14], [0, 1.13, .86, .12, .12], [0, 1.08, .98, .07, .07], [0, 1.05, 1.13, .05, .05], [0, 1.04, 1.18, .01, .01]], undefined, 14),
      loft([[0, .84, -.66, .05, .05], [0, .8, -.85, .09, .09], [0, .7, -1.08, .11, .11], [0, .62, -1.28, .07, .07], [0, .6, -1.42, .005, .005]], [.84, -.66, 0, .15])];
    const lock = (x, y, z, dx, dy, dz, w) => P.push(loft([[x, y, z, w, w * .5], [x + dx * .5, y + dy * .5 + .02, z + dz * .5, w * .75, w * .4], [x + dx, y + dy, z + dz, .003, .003]], undefined, 5)), q = (i) => Math.sin(i * 7.3) * .5 + .5;
    for (let i = 0; i < 44; i++) { const t = (i % 11) / 10, r = i / 11 | 0, s = r % 2 ? 1 : -1, hi = r > 1; lock(s * (hi ? .05 : .13), .88 + (hi ? .2 : .02) + (1 - t) * .16, .66 - t * .5, s * (.05 + q(i) * .08), hi ? .1 + q(i + 3) * .08 : -.1 - q(i) * .1, -.22 - q(i + 1) * .16, .05); }
    for (let i = 0; i < 14; i++) lock((i % 2 ? .05 : -.05), .96 - i * .012, .12 - i * .06, (q(i) - .5) * .1, .07 + q(i) * .06, -.2, .036); for (let i = 0; i < 12; i++) { const t = i / 12, a = i * 2.4; lock(Math.cos(a) * .06, .76 - t * .18 + Math.sin(a) * .06, -.84 - t * .5, Math.cos(a) * .08, Math.sin(a) * .08 - .02, -.24, .045); }
    for (const x of [-1, 1]) { P.push(loft([[x * .058, 1.165, .93, .002, .002], [x * .06, 1.165, .945, .02, .012], [x * .055, 1.16, .965, .002, .002]], [0, 0, 9, 0], 6)); P.push(loft([[x * .03, 1.03, 1.1, .009, .009], [x * .03, .97, 1.11, .001, .001]], [0, 0, 8.4, 0], 4));
      P.push(loft([[x * .07, 1.2, .74, .05, .035], [x * .1, 1.31, .73, .035, .02], [x * .11, 1.42, .71, .003, .003]], undefined, 6));
      P.push(loft([[x * .13, .84, .32, .1, .13], [x * .14, .6, .3, .06, .08], [x * .14, .4, .34, .04, .045], [x * .14, .14, .3, .032, .035], [x * .14, .04, .35, .045, .06], [x * .14, 0, .38, .03, .05]], [.84, .32, x > 0 ? 0 : .7, .75], 8));
      P.push(loft([[x * .12, .84, -.46, .11, .17], [x * .14, .6, -.4, .08, .11], [x * .14, .42, -.55, .045, .05], [x * .14, .16, -.52, .034, .038], [x * .14, .04, -.46, .045, .06], [x * .14, 0, -.42, .03, .05]], [.84, -.46, x > 0 ? 3.1 : 3.8, .8], 8));
    }
    return P;
  },
  elk() {
    const P = [loft([[0, 1.5, -1.02, .04, .04], [0, 1.52, -.94, .2, .24], [0, 1.52, -.68, .27, .36], [0, 1.54, -.3, .22, .27], [0, 1.52, .05, .235, .31], [0, 1.52, .4, .28, .43], [0, 1.62, .82, .22, .33], [0, 1.95, 1.05, .16, .24], [0, 2.28, 1.2, .13, .17], [0, 2.42, 1.32, .13, .14], [0, 2.36, 1.52, .1, .1], [0, 2.26, 1.76, .065, .07], [0, 2.23, 1.84, .02, .02]], undefined, 16), loft([[0, 1.62, -.95, .07, .06], [0, 1.45, -1.12, .06, .05], [0, 1.3, -1.16, .005, .005]], undefined, 6)];
    const lock = (x, y, z, dx, dy, dz, w) => P.push(loft([[x, y, z, w, w * .55], [x + dx * .5, y + dy * .45 - .02, z + dz * .5, w * .8, w * .45], [x + dx, y + dy, z + dz, .004, .004]], undefined, 5));
    for (let i = 0; i < 26; i++) { const t = (i % 13) / 12, s = i < 13 ? -1 : 1, q = Math.sin(i * 7.3) * .5 + .5; lock(s * (.1 + .1 * (1 - t)), 1.5 + t * .72, .78 + t * .36, s * (.08 + q * .1), -.3 - q * .24, .02 - q * .12, .055 + .02 * q); } // a heavy mane down the throat
    for (let i = 0; i < 9; i++) { const t = i / 8, q = Math.sin(i * 5.1) * .5 + .5; lock(0, 1.95 + t * .4, .72 + t * .42, (q - .5) * .16, .02 + q * .08, -.3 - q * .12, .05); } // and along the crest
    for (let i = 0; i < 7; i++) lock((i % 2 ? .1 : -.1), 1.2, .5 - i * .17, (i % 2 ? .05 : -.05), -.2, -.12, .05);
    for (const x of [-1, 1]) { P.push(loft([[x * .1, 2.43, 1.44, .003, .003], [x * .105, 2.43, 1.47, .028, .022], [x * .1, 2.42, 1.51, .003, .003]], [0, 0, 9, 0], 6));
      const leg = (z, ph) => P.push(loft([[x * .2, 1.5, z, .15, .22], [x * .21, 1.1, z + .03, .1, .13], [x * .21, .78, z - .05, .055, .06], [x * .21, .3, z - .01, .038, .042], [x * .21, .08, z + .04, .055, .065], [x * .21, 0, z + .07, .05, .07]], [1.5, z, ph, .62], 8)); leg(.55, x > 0 ? 0 : .6); leg(-.75, x > 0 ? 3 : 3.6);
      P.push(loft([[x * .1, 2.5, 1.26, .05, .04], [x * .27, 2.52, 1.16, .06, .025], [x * .36, 2.48, 1.12, .004, .004]], undefined, 6));
      P.push(loft([[x * .07, 2.52, 1.3, .045, .045], [x * .2, 2.85, 1.12, .042, .042], [x * .5, 3.2, .88, .038, .038], [x * .72, 3.62, .82, .03, .03], [x * .74, 4.05, .98, .004, .004]], undefined, 6));
      for (const [a, b] of [[[.12, 2.66, 1.24], [.3, 2.82, 1.72]], [[.24, 2.92, 1.08], [.5, 3.05, 1.52]], [[.5, 3.2, .88], [.9, 3.42, 1.2]], [[.62, 3.42, .85], [1.05, 3.8, .74]], [[.7, 3.55, .82], [.52, 4.02, .62]]]) P.push(loft([[x * a[0], a[1], a[2], .032, .032], [x * (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - .06, (a[2] + b[2]) / 2, .026, .026], [x * b[0], b[1], b[2], .003, .003]], undefined, 5));
    }
    return P;
  },
  // What lives below: a long-bodied thing with sails for fins. bone amount 9 swims, side to side and up and down.
  leviathan() {
    const S = [0, 0, 0, 9], P = [loft([[0, -.1, 5.4, .1, .06], [0, 0, 5.2, .5, .3], [0, .1, 4.6, .8, .62], [0, .2, 3.6, .98, .9], [0, .25, 2.2, 1.0, 1.05], [0, .2, .4, .86, .95], [0, .12, -1.6, .64, .72], [0, .05, -3.6, .4, .46], [0, 0, -5.4, .2, .26], [0, 0, -6.6, .09, .12]], S, 18), loft([[0, -.42, 5.0, .36, .1], [0, -.62, 4.2, .56, .16], [0, -.6, 3.2, .5, .12]], S, 10)];
    for (const x of [-1, 1]) {
      P.push(loft([[x * .7, -.1, 3.2, .5, .1], [x * 1.7, -.35, 2.5, .44, .06], [x * 2.8, -.8, 1.4, .3, .04], [x * 3.6, -1.15, .3, .02, .01]], S, 7)); P.push(loft([[x * .1, 0, -6.2, .26, .05], [x * .9, .1, -7.1, .34, .04], [x * 1.9, .35, -8.1, .16, .03], [x * 2.4, .5, -8.7, .01, .01]], S, 6)); P.push(loft([[x * .3, -.1, -2.6, .22, .05], [x * 1.0, -.4, -3.3, .16, .03], [x * 1.5, -.6, -4.0, .01, .01]], S, 5));
      P.push(loft([[x * .66, .34, 4.5, .01, .01], [x * .74, .34, 4.62, .11, .09], [x * .66, .3, 4.78, .01, .01]], [0, 0, 9, 9], 7));
      for (let i = 0; i < 3; i++) P.push(loft([[x * (.5 + i * .1), .05, 5.0 - i * .3, .035, .035], [x * (1.0 + i * .35), -.5 - i * .1, 4.4 - i * .8, .03, .03], [x * (1.1 + i * .5), -1.0, 3.2 - i * 1.3, .004, .004]], S, 5)); // whiskers
    }
    for (let i = 0; i < 9; i++) { const t = i / 8, z = 2.9 - t * 7.4, h = (1.35 - Math.abs(t - .3) * 1.5) * .95 + .2, b = .2 + .95 * (1 - t * .85); P.push(loft([[0, b, z, .06, .36], [0, b + h * .55, z - .35, .035, .24], [0, b + h, z - .95, .004, .01]], S, 6)); } // the sail along its back
    return P;
  },
  // The old bell. It hangs mouth down, with bands, a crown and a clapper.
  bell() {
    const Y = [[.05, 2.9], [.42, 2.86], [.7, 2.68], [.82, 2.35], [.9, 1.85], [1.02, 1.2], [1.24, .6], [1.5, .2], [1.66, 0], [1.6, -.06], [1.44, .12], [1.16, .58], [.94, 1.2]], P = [loft(Y.map(([r, y]) => round(r, y)), undefined, 28)];
    for (const [r, y] of [[.97, 1.72], [1.05, 1.3], [1.44, .4]]) P.push(loft([round(r, y - .07), round(r + .07, y), round(r, y + .07)], undefined, 28)); P.push(loft([[0, 1.9, 0, .05, .05], [0, .5, 0, .06, .06], [0, .28, 0, .22, .22], [0, .05, 0, .24, .24], [0, -.14, 0, .1, .1]], undefined, 10));
    for (const a of [0, 1.05, 2.09]) P.push(loft([[Math.cos(a) * .4, 2.8, Math.sin(a) * .4, .09, .09], [Math.cos(a) * .3, 3.3, Math.sin(a) * .3, .08, .08], [0, 3.5, 0, .1, .1]], undefined, 6)); return P;
  },
  // Paper-lantern wings, four of them, on a furred little body.
  moth() {
    const P = [loft([[0, 0, -.2, .02, .02], [0, 0, -.1, .06, .055], [0, .01, .05, .05, .05], [0, .02, .13, .055, .05], [0, .02, .2, .01, .01]], [0, 0, 9, 0], 7)];
    for (const x of [-1, 1]) { const W = [.02, 0, 0, -1]; P.push(loft([[x * .03, .02, .06, .1, .004], [x * .2, .03, .13, .17, .004], [x * .4, .03, .2, .15, .003], [x * .54, .03, .27, .05, .002]], W, 5)); P.push(loft([[x * .03, .015, -.04, .08, .004], [x * .18, .02, -.14, .13, .004], [x * .3, .02, -.27, .08, .003], [x * .33, .02, -.42, .01, .002]], W, 5)); P.push(loft([[x * .02, .03, .18, .006, .006], [x * .08, .07, .3, .005, .005], [x * .15, .06, .38, .002, .002]], [0, 0, 9, 0], 3)); }
    return P;
  },
  // Feather by feather: a spread hand of primaries, a fan of a tail, and a beak like a blade.
  crow() {
    const P = [loft([[0, .01, -.24, .03, .025], [0, .01, -.12, .07, .06], [0, .015, .02, .085, .085], [0, .04, .14, .066, .075], [0, .075, .23, .05, .052], [0, .08, .29, .036, .036], [0, .066, .34, .017, .02], [0, .045, .43, .002, .003]], undefined, 9)], quill = (from, to, w, bone) => P.push(loft([[...from, w * .5, .006], [from[0] * .45 + to[0] * .55, from[1] * .45 + to[1] * .55 + .008, from[2] * .45 + to[2] * .55, w, .005], [...to, .004, .002]], bone, 3));
    for (let i = 0; i < 6; i++) { const a = (i - 2.5) * .16; quill([a * .06, .01, -.18], [Math.sin(a) * .32, -.005 * Math.abs(i - 2.5), -.18 - Math.cos(a) * .32], .028); }
    for (const x of [-1, 1]) { const W = [.05, 0, 0, -1]; P.push(loft([[x * .04, .05, .06, .05, .022], [x * .2, .075, .1, .045, .016], [x * .38, .07, .07, .03, .012], [x * .5, .06, .03, .012, .006]], W, 5));
      for (let i = 0; i < 6; i++) { const t = i / 5; quill([x * (.07 + t * .28), .058, .05 + .02 * Math.sin(t * 3)], [x * (.1 + t * .34), .04, -.2 - .03 * Math.sin(t * 3.1)], .036, W); } for (let i = 0; i < 7; i++) { const t = i / 6, a = -.25 + t * 1.25; quill([x * (.38 + t * .1), .06, .05 - t * .01], [x * (.44 + Math.sin(a) * .42 + t * .06), .05, .02 - Math.cos(a) * .36], .024, W); } }
    for (const x of [-1, 1]) P.push(loft([[x * .045, .092, .262, .001, .001], [x * .046, .092, .268, .009, .009], [x * .046, .092, .28, .001, .001]], [0, 0, 9, 0], 5)); return P;
  },
};
const vertexShader = /* glsl */`
attribute vec4 bone; uniform float uStride, uGrow, uTime; varying vec3 vN, vV, vP; varying float vY, vEye;
#include <common>
void main() {
  vec3 p = position, n = normal; vEye = bone.z > 8.0 ? (bone.z > 8.8 ? 1.0 : 0.6) : 0.0;
  #ifdef USE_INSTANCING
    float own = float(gl_InstanceID) * 1.93;
  #else
    float own = 0.0;
  #endif
  if (bone.w > 8.0) { float q = clamp((2.4 - p.z) * 0.13, 0.0, 1.3); p.x += sin(uStride + p.z * 0.5) * 0.85 * q; p.y += cos(uStride * 0.8 + p.z * 0.42) * 0.4 * q; }
  else if (bone.w > 0.0) { float f = clamp((bone.x - p.y) / max(bone.x, 0.2), 0.0, 1.0), an = sin(uStride + own + bone.z) * bone.w * smoothstep(0.0, 0.25, f), s = sin(an), c = cos(an); vec2 q = vec2(p.y - bone.x, p.z - bone.y); p.y = bone.x + q.x * c - q.y * s; p.z = bone.y + q.x * s + q.y * c; p.y += max(0.0, cos(uStride + own + bone.z)) * f * 0.12 * bone.w * bone.x; }
  else if (bone.w < 0.0) { // a wing folds at the wrist: the hand follows the arm a beat late, and tucks on the way up
    float beat = uStride + own, side = sign(p.x), arm = sin(beat) * 0.85, hand = sin(beat - 0.95) * 0.75 - 0.15; vec2 q = vec2(abs(p.x), p.y - bone.x); if (q.x > 0.36) { vec2 h = q - vec2(0.36, 0.0); q = vec2(0.36, 0.0) + vec2(h.x * cos(hand) - h.y * sin(hand), h.x * sin(hand) + h.y * cos(hand)); p.z -= max(0.0, cos(beat)) * h.x * 0.5; }
    p.x = side * (q.x * cos(arm) - q.y * sin(arm)); p.y = bone.x + q.x * sin(arm) + q.y * cos(arm); }
  p.y += bone.w > 8.0 ? 0.0 : abs(sin((uStride + own) * 0.5)) * 0.06;
  float loose = smoothstep(0.35, -1.1, p.z) * step(abs(bone.w - 9.0), 100.0) * (bone.w < 0.0 ? 0.0 : 1.0); p += n * (sin(p.z * 9.0 + uTime * 7.0 + p.y * 6.0) * 0.5 + 0.5) * 0.035 * loose; // the back of it never quite holds its shape
  vec4 lp = vec4(p * uGrow, 1.0);
  #ifdef USE_INSTANCING
    lp = instanceMatrix * lp; n = mat3(instanceMatrix) * n;
  #endif
  vec4 w = modelMatrix * lp; vY = position.y; vP = position; vN = normalize(mat3(modelMatrix) * n); vV = cameraPosition - w.xyz; gl_Position = projectionMatrix * viewMatrix * w;
}`;
// A body of night with light moving inside it. dark is how solid it is: beasts are nearly black, the bell and the sea-beast let more through.
const fragmentShader = /* glsl */`
uniform vec3 uColor, uDark; uniform float uTime, uAlpha, uNear, uSolid, uGlow, uTone; varying vec3 vN, vV, vP; varying float vY, vEye;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.13 + 7.1) * 0.29 + noise(p * 4.41 + 3.7) * 0.16; }
void main() {
  vec3 N = normalize(vN), V = normalize(vV); float fr = 1.0 - abs(dot(N, V)), rim = pow(fr, 2.2), near = smoothstep(uNear, uNear + 2.6, length(vV)), sky = 0.5 + 0.5 * N.y;
  float cur = fbm(vP.zy * vec2(1.7, 2.3) + vec2(uTime * 0.55, -uTime * 0.4) + vP.x * 1.3), coat = noise(vec2(vP.z * 6.0 + cur * 2.0, vP.y * 34.0 + vP.x * 31.0)), vein = smoothstep(0.016, 0.0, abs(fbm(vP.zy * 1.9 - uTime * 0.1 + vP.x) - 0.5)) + 0.22 * smoothstep(0.09, 0.0, abs(fbm(vP.zy * 1.9 - uTime * 0.1 + vP.x) - 0.5)), pulse = 0.55 + 0.45 * sin(vP.z * 3.0 + uTime * 3.4);
  float tail = smoothstep(-0.35, -1.5, vP.z / max(1.0, uSolid * 1.6)), gone = smoothstep(0.16 + tail * 0.35, 0.36 + tail * 0.35, cur + fr * 0.12 + uAlpha * 0.2 - 0.12), burn = gone * (1.0 - smoothstep(0.3 + tail * 0.35, 0.5 + tail * 0.35, cur + fr * 0.12 + uAlpha * 0.2 - 0.12));
  vec3 body = uDark * (0.1 + 0.34 * sky * (0.35 + 0.9 * coat)) * uTone + uColor * ((rim * (0.35 + 0.6 * coat) + vein * pulse * 0.5 * (1.0 - rim)) * uGlow + burn * 0.5) + mix(uColor, vec3(1.0), 0.55) * rim * rim * rim * 0.9 * uGlow; float al = mix(0.55 + rim * 0.35, 0.93, min(1.0, uSolid)) * gone;
  if (vEye > 0.0) { body = mix(uColor, vec3(1.0), 0.75) * 2.6 * vEye; al = 1.0; }
  if (near * uAlpha < 0.02) discard; // beside a lens it is gone, and leaves no hole behind
  gl_FragColor = vec4(body * al, al) * uAlpha * near;
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;
export function makeGhost(game, kind, color, scale = 1, herd = 0) {
  const geo = cache[kind] ||= mergeGeometries(MAKE[kind]()), solid = kind === 'bell' ? 0.1 : 1, dark = new THREE.Color().set(MAGIC[color]?.dark ?? tint(color)).multiplyScalar(kind === 'bell' ? 0.5 : 0.42);
  const mat = new THREE.ShaderMaterial({ vertexShader, fragmentShader, uniforms: { uStride: { value: 0 }, uGrow: { value: scale }, uColor: { value: new THREE.Color().set(tint(color)) }, uDark: { value: dark }, uGlow: { value: kind === 'crow' ? 0.3 : kind === 'moth' ? 1.15 : 1 }, uTone: { value: kind === 'moth' ? 2.2 : kind === 'bell' ? 3 : kind === 'crow' ? 0.4 : kind === 'leviathan' ? 1.5 : 0.55 }, uSolid: { value: kind === 'leviathan' ? 4 : solid }, uTime: { value: 0 }, uAlpha: { value: 0 }, uNear: { value: kind === 'crow' ? 2.7 : scale > 1.6 ? 3.4 : 1.1 } }, transparent: true, depthWrite: kind !== 'bell', side: kind === 'crow' || kind === 'moth' ? THREE.DoubleSide : THREE.FrontSide, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true });
  const mesh = herd ? new THREE.InstancedMesh(geo, mat, herd) : new THREE.Mesh(geo, mat); mesh.renderOrder = 15; mesh.frustumCulled = false; game.scene.add(mesh);
  return { mesh, dye(name) { mat.uniforms.uColor.value.set(tint(name)); mat.uniforms.uDark.value.set(MAGIC[name]?.dark ?? tint(name)).multiplyScalar(0.42); mat.uniforms.uGlow.value = 1.8; }, stride(v) { mat.uniforms.uStride.value += v; }, fade(a) { mat.uniforms.uAlpha.value = a; }, tick() { mat.uniforms.uTime.value = game.time; }, dispose() { game.scene.remove(mesh); mat.dispose(); if (herd) mesh.dispose(); } };
}
