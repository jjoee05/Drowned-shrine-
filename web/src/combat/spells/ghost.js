// Spectral animals built in code: one mesh and one draw call each, with legs and wings moved in the shader.
import * as THREE from 'three';
import { tint } from '../colors.js';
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
const MAKE = {
  wolf() {
    const P = [loft([[0, .78, -.72, .03, .03], [0, .8, -.66, .15, .17], [0, .8, -.42, .17, .2], [0, .79, -.1, .15, .18], [0, .82, .2, .2, .26], [0, .9, .42, .19, .25], [0, 1.02, .6, .14, .18], [0, 1.12, .74, .13, .14], [0, 1.13, .86, .12, .12], [0, 1.08, .98, .07, .07], [0, 1.05, 1.13, .05, .05], [0, 1.04, 1.18, .01, .01]], undefined, 14),
      loft([[0, .84, -.66, .05, .05], [0, .8, -.85, .09, .09], [0, .7, -1.08, .11, .11], [0, .62, -1.28, .07, .07], [0, .6, -1.42, .005, .005]], [.84, -.66, 0, .15])];
    for (const x of [-1, 1]) {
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
    for (const x of [-1, 1]) {
      const leg = (z, ph) => P.push(loft([[x * .2, 1.5, z, .15, .22], [x * .21, 1.1, z + .03, .1, .13], [x * .21, .78, z - .05, .055, .06], [x * .21, .3, z - .01, .038, .042], [x * .21, .08, z + .04, .055, .065], [x * .21, 0, z + .07, .05, .07]], [1.5, z, ph, .62], 8)); leg(.55, x > 0 ? 0 : .6); leg(-.75, x > 0 ? 3 : 3.6);
      P.push(loft([[x * .1, 2.5, 1.26, .05, .04], [x * .27, 2.52, 1.16, .06, .025], [x * .36, 2.48, 1.12, .004, .004]], undefined, 6));
      P.push(loft([[x * .07, 2.52, 1.3, .045, .045], [x * .2, 2.85, 1.12, .042, .042], [x * .5, 3.2, .88, .038, .038], [x * .72, 3.62, .82, .03, .03], [x * .74, 4.05, .98, .004, .004]], undefined, 6));
      for (const [a, b] of [[[.12, 2.66, 1.24], [.3, 2.82, 1.72]], [[.24, 2.92, 1.08], [.5, 3.05, 1.52]], [[.5, 3.2, .88], [.9, 3.42, 1.2]], [[.62, 3.42, .85], [1.05, 3.8, .74]], [[.7, 3.55, .82], [.52, 4.02, .62]]]) P.push(loft([[x * a[0], a[1], a[2], .032, .032], [x * (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - .06, (a[2] + b[2]) / 2, .026, .026], [x * b[0], b[1], b[2], .003, .003]], undefined, 5));
    }
    return P;
  },
  crow() {
    const P = [loft([[0, 0, -.42, .1, .012], [0, 0, -.2, .05, .03], [0, 0, 0, .09, .09], [0, .03, .16, .07, .08], [0, .07, .26, .055, .055], [0, .05, .36, .02, .02], [0, .03, .43, .002, .002]])];
    for (const x of [-1, 1]) P.push(loft([[x * .05, .03, .04, .15, .02], [x * .3, .06, .06, .16, .016], [x * .55, .04, -.03, .13, .012], [x * .82, 0, -.2, .02, .004]], [.03, 0, 0, -1], 6)); return P;
  },
};
const vertexShader = /* glsl */`
attribute vec4 bone; uniform float uStride, uGrow; varying vec3 vN, vV; varying float vY; 
#include <common>
void main() {
  vec3 p = position, n = normal;
  if (bone.w > 0.0) { float f = clamp((bone.x - p.y) / max(bone.x, 0.2), 0.0, 1.0), an = sin(uStride + bone.z) * bone.w * smoothstep(0.0, 0.25, f), s = sin(an), c = cos(an); vec2 q = vec2(p.y - bone.x, p.z - bone.y); p.y = bone.x + q.x * c - q.y * s; p.z = bone.y + q.x * s + q.y * c; p.y += max(0.0, cos(uStride + bone.z)) * f * 0.12 * bone.w * bone.x; }
  else if (bone.w < 0.0) { float an = sin(uStride) * 0.9 * sign(p.x), s = sin(an), c = cos(an); vec2 q = vec2(p.x, p.y - bone.x); p.x = q.x * c - q.y * s; p.y = bone.x + q.x * s + q.y * c; }
  p.y += abs(sin(uStride * 0.5)) * 0.06 * step(0.5, bone.x + 1.0);
  vec4 w = modelMatrix * vec4(p * uGrow, 1.0); vY = position.y; vN = normalize(mat3(modelMatrix) * n); vV = cameraPosition - w.xyz; gl_Position = projectionMatrix * viewMatrix * w;
}`;
const fragmentShader = /* glsl */`
uniform vec3 uColor; uniform float uTime, uAlpha, uNear; varying vec3 vN, vV; varying float vY;
void main() {
  float rim = pow(1.0 - abs(dot(normalize(vN), normalize(vV))), 1.8), flow = pow(0.5 + 0.5 * sin(vY * 13.0 - uTime * 4.0 + vN.x * 5.0 + sin(vY * 31.0) * 0.8), 2.0), low = smoothstep(-0.1, 0.5, vY + uTime * 0.0);
  float near = smoothstep(uNear, uNear + 4.5, length(vV)); float i = (0.3 + rim * 1.9 + flow * 0.42) * uAlpha * near; gl_FragColor = vec4(uColor * i + vec3(rim * rim * 0.4 * uAlpha * near), near * (0.6 + rim * 0.3) * uAlpha * mix(0.6, 1.0, low));
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}`;
export function makeGhost(game, kind, color, scale = 1) {
  const geo = cache[kind] ||= mergeGeometries(MAKE[kind]());
  const mat = new THREE.ShaderMaterial({ vertexShader, fragmentShader, uniforms: { uStride: { value: 0 }, uGrow: { value: scale }, uColor: { value: new THREE.Color().set(tint(color)) }, uTime: { value: 0 }, uAlpha: { value: 0 }, uNear: { value: scale > 1.6 ? 4 : 1.2 } }, transparent: true, side: THREE.DoubleSide, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true });
  const mesh = new THREE.Mesh(geo, mat); mesh.renderOrder = 15; mesh.frustumCulled = false; game.scene.add(mesh);
  return { mesh, stride(v) { mat.uniforms.uStride.value += v; }, fade(a) { mat.uniforms.uAlpha.value = a; }, tick() { mat.uniforms.uTime.value = game.time; }, dispose() { game.scene.remove(mesh); mat.dispose(); } };
}
