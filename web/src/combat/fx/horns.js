// Horns of old bone that burst out of the ground: real curved, fluted shapes that take the sun and cast a shadow. One draw call for all of them.
import * as THREE from 'three';
import { noise } from '../../core/art.js';
import { PALETTE } from '../colors.js';
const CAP = 44, ROWS = 16, SIDES = 12;

function horn() {
  const v = [], c = [], idx = [], ivory = new THREE.Color(PALETTE.bone), root = new THREE.Color(PALETTE.stone).multiplyScalar(0.42), stain = new THREE.Color(PALETTE.brass).lerp(new THREE.Color(PALETTE.bark), 0.55), col = new THREE.Color(), up = new THREE.Vector3(), side = new THREE.Vector3(), out = new THREE.Vector3(), P = new THREE.Vector3();
  const spine = (t, o) => o.set(t * t * 0.95 - t * 0.62, t - t * t * 0.1, Math.sin(t * Math.PI) * 0.06);
  for (let i = 0; i <= ROWS; i++) {
    const t = i / ROWS; spine(t, P); spine(Math.min(1, t + 0.02), up).sub(spine(Math.max(0, t - 0.02), side)).normalize(); side.set(0, 0, 1).cross(up).normalize(); out.crossVectors(up, side);
    const growth = 0.5, r0 = 0.07 * (1 - t) ** 0.82 * (1 + 0.35 * Math.exp(-t * 9)) + 0.0015;
    for (let j = 0; j <= SIDES; j++) {
      const a = j / SIDES * Math.PI * 2, flute = 0.5 + 0.5 * Math.cos(a * 3 + t * 4), n = noise((j % SIDES) * 1.7 + 3, t * 9), r = r0 * (0.86 + 0.16 * flute + 0.07 * growth * (1 - t) + 0.06 * n);
      v.push(P.x + (side.x * Math.cos(a) + out.x * Math.sin(a)) * r, P.y + (side.y * Math.cos(a) + out.y * Math.sin(a)) * r, P.z + (side.z * Math.cos(a) + out.z * Math.sin(a)) * r);
      const worn = Math.min(1, t * 1.5 + n * 0.25); col.copy(root).lerp(stain, Math.min(1, worn * 2)).lerp(ivory, Math.min(1, Math.max(0, worn * 1.6 - 0.45))).multiplyScalar(0.6 + 0.28 * flute); c.push(col.r, col.g, col.b);
      if (i < ROWS && j < SIDES) { const q = i * (SIDES + 1) + j, w = SIDES + 1; idx.push(q, q + w, q + 1, q + 1, q + w, q + w + 1); }
    }
  }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.setIndex(idx); g.computeVertexNormals(); return g;
}

export function createHorns(game) {
  const mat = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.46, metalness: 0, side: THREE.DoubleSide }), mesh = new THREE.InstancedMesh(horn(), mat, CAP), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), R = new THREE.Quaternion(), P = new THREE.Vector3(), Z = new THREE.Vector3(), UP = new THREE.Vector3(0, 1, 0);
  // Growth rings, long fibres and hairline cracks, cut into the surface so the light catches them.
  mat.onBeforeCompile = (s) => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vHorn;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvHorn = position;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
      varying vec3 vHorn; float hh(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
      float hn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hh(i), hh(i + vec2(1, 0)), f.x), mix(hh(i + vec2(0, 1)), hh(i + vec2(1, 1)), f.x), f.y); }
      float cut(vec3 p) { float a = atan(p.z, p.x + 0.62 * p.y - 0.95 * p.y * p.y), w = hn(vec2(a * 1.5, p.y * 6.0)); float ring = abs(fract(p.y * 13.0 + w * 0.9) - 0.5) * 2.0; float crack = smoothstep(0.05, 0.0, abs(hn(vec2(a * 2.2 + 5.0, p.y * 3.2)) - 0.5)); return pow(ring, 0.5) * (1.0 - p.y) * 0.8 + hn(vec2(a * 9.0, p.y * 7.0)) * 0.45 - crack * 0.9; }`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
      float ct = cut(vHorn); { vec3 sx = dFdx(-vViewPosition), sy = dFdy(-vViewPosition), r1 = cross(sy, normal), r2 = cross(normal, sx); float dt = dot(sx, r1); normal = normalize(abs(dt) * normal - sign(dt) * 0.022 * (dFdx(ct) * r1 + dFdy(ct) * r2)); }
      diffuseColor.rgb *= 0.55 + 0.5 * clamp(ct, 0.0, 1.0);`);
  };
  mesh.name = 'fx-horns'; mesh.frustumCulled = false; mesh.castShadow = true; mesh.receiveShadow = true; mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage); mesh.count = 0; mesh.visible = false; game.scene.add(mesh);
  const pool = Array.from({ length: CAP }, () => ({ on: false, a: new THREE.Vector3(), dir: new THREE.Vector3(), len: 1, age: 0, life: 1, grow: 0.15, roll: 0, fat: 1 }));
  return {
    mesh,
    // From a in the ground to b in the air. roll turns which way it curves (it leans toward `to`, if given).
    put(a, b, o = {}) { const s = pool.find((q) => !q.on) || pool.reduce((m, q) => (q.age / q.life > m.age / m.life ? q : m)); s.on = true; s.a.copy(a); s.dir.subVectors(b, a); s.len = s.dir.length(); s.dir.divideScalar(s.len); s.age = -(o.delay || 0); s.life = o.life ?? 1.2; s.grow = o.grow ?? 0.14; s.fat = o.fat ?? 1; s.roll = o.to ? Math.atan2(-(o.to.z - a.z), o.to.x - a.x) : Math.random() * 6.283; },
    update(dt) {
      let n = 0;
      for (const s of pool) {
        if (!s.on) continue; s.age += dt; if (s.age < 0) continue; if (s.age >= s.life) { s.on = false; continue; }
        const g = Math.min(1, s.age / s.grow), rise = g < 1 ? 1 - (1 - g) ** 3 + Math.sin(g * Math.PI) * 0.12 : 1, sink = Math.max(0, (s.age - s.life + 0.35) / 0.35), up = rise - sink * sink * 1.1;
        Q.setFromUnitVectors(UP, s.dir).multiply(R.setFromAxisAngle(UP, s.roll)); P.copy(s.a).addScaledVector(s.dir, s.len * (up - 1) * 1.02); Z.set(s.len * s.fat, s.len, s.len * s.fat); mesh.setMatrixAt(n++, M.compose(P, Q, Z));
      }
      mesh.count = n; mesh.visible = n > 0; if (n) mesh.instanceMatrix.needsUpdate = true;
    },
    clear() { for (const s of pool) s.on = false; mesh.count = 0; mesh.visible = false; },
  };
}
