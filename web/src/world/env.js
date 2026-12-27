// Reads job 1's light into our shader uniforms, and raises the mountains that close every view.
import * as THREE from 'three';
import { PALETTE as P, fbm } from '../core/art.js';
import { U, keep } from './shared.js';
import { ATM_GLSL } from '../render/atmosphere.js';
import { noiseTexture } from './textures.js';

export function createEnv(game) {
  const api = {};
  api.build = (root, L) => { if (L.style !== 'hall' && game.world?.farScenery !== false) root.add(mountains(L)); api.update(0); };
  api.update = () => {
    const m = game.render?.moods; if (!m) return; const n = m.now, dip = m.dip; U.uSunDir.value.copy(n.dir); U.uSunCol.value.copy(n.sun).multiplyScalar(n.sunPower * dip * 0.4); U.uSkyCol.value.copy(n.sky).multiplyScalar(0.6 + n.ambient * 0.5); U.uHorizon.value.copy(n.horizon); U.uFogCol.value.copy(n.fog); U.uFogDen.value = n.fogDensity; U.uNight.value = THREE.MathUtils.clamp(1.4 - n.sunPower * 0.62, 0, 1);
  };
  // Four ridgelines, each paler than the last. Mist pools in the gaps between them.
  function mountains(L) {
    const g = keep(new THREE.BufferGeometry()), pos = [], lay = [], idx = [], cx = 0, cz = (Object.values(L.areas).reduce((s, a) => s + a.z, 0)) / Object.keys(L.areas).length, base = L.water, N = 420;
    for (let k = 0; k < 4; k++) { const R = 230 + k * 105, top = 34 + k * 27; for (let ring = 0; ring < 3; ring++) for (let i = 0; i <= N; i++) {
      const a = i / N * Math.PI * 2, u = Math.cos(a) * 4.6 + k * 9, v = Math.sin(a) * 4.6 + k * 5; let r = fbm(u, v, { seed: L.seed + k, octaves: 7 }); const broad = fbm(u * 0.45, v * 0.45, { seed: L.seed + 20 + k, octaves: 2 }); r = 0.18 + 1.25 * Math.max(0, broad - 0.22) * (0.72 + 0.56 * r); const h = r * top * [0, 0.58, 1][ring] + (k < 2 && ring === 2 ? (0.35 + 0.65 * fbm(i * 0.9, k * 7, { seed: 77, octaves: 2 })) * (i % 2 ? 4.6 : 1.6) * (r < 0.62 ? 1 : 0.35) : 0);
      const rr = R - ring * -16 + (fbm(u * 3, v * 3, { seed: 4 + ring }) - 0.5) * 24; pos.push(cx + Math.cos(a) * rr, base - 6 + h * 1.25, cz + Math.sin(a) * rr); lay.push(k, h / top); if (ring < 2 && i < N) { const o = (k * 3 + ring) * (N + 1) + i; idx.push(o, o + 1, o + N + 1, o + 1, o + N + 2, o + N + 1); } } }
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('lay', new THREE.Float32BufferAttribute(lay, 2)); g.setIndex(idx); g.computeVertexNormals();
    const m = keep(new THREE.ShaderMaterial({ side: THREE.DoubleSide, fog: false, uniforms: { ...U, uLeaf: { value: P.leaf }, uStone: { value: P.stone }, tN: { value: noiseTexture() } }, vertexShader: 'attribute vec2 lay; varying vec2 vL; varying vec3 vN, vW; void main(){ vL = lay; vN = normal; vW = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
      fragmentShader: /* glsl */`varying vec2 vL; varying vec3 vN, vW; uniform vec3 uLeaf, uStone, uSunDir, uSunCol, uSkyCol; uniform sampler2D tN; uniform float uNight, uTime; ${ATM_GLSL}
void main(){ vec3 air = atmHaze(normalize(vW - cameraPosition)); vec3 n = normalize(vN); if (n.y < 0.0) n = -n; float t = texture2D(tN, vW.xz * 0.011 + vW.y * 0.01).b, t2 = texture2D(tN, vec2(atan(vW.x, vW.z) * 6.0, vW.y * 0.03)).a; n = normalize(n + vec3(t - 0.5, 0.0, t2 - 0.5) * 1.2);
 vec2 fp = vec2(atan(vW.x, vW.z) * 210.0, vW.y * 0.42); float trees = texture2D(tN, fp * vec2(0.09, 0.1)).b * 0.6 + texture2D(tN, fp * vec2(0.23, 0.19) + 0.4).a * 0.5; float stand = texture2D(tN, fp * vec2(0.011, 0.02) + 0.2).b; float steep = 1.0 - abs(normalize(vN).y); float wood = smoothstep(0.36, 0.52, stand + 0.12 - vL.y * 0.22 - steep * 0.12) * (1.0 - smoothstep(1.4, 2.6, vL.x));
 vec3 c = mix(uLeaf * 0.95, uStone * 0.75, smoothstep(0.35, 0.8, vL.y * 0.7 + steep * 0.35 + t2 * 0.35 - 0.12)) * (0.6 + 0.6 * t); c = mix(c, uLeaf * (0.18 + 0.75 * smoothstep(0.35, 0.75, trees)), wood * 0.92); n = normalize(n + vec3(0.0, (trees - 0.5) * 1.6 * wood, 0.0)); c *= uSunCol * max(dot(n, uSunDir), 0.0) * 0.9 + uSkyCol * 0.5;
 float d = 0.3 + vL.x * 0.19; float mist = smoothstep(0.42 + 0.1 * vL.x, 0.0, vL.y + (t2 - 0.5) * 0.12); vec3 far = mix(uSkyCol * (1.0 - 0.75 * uNight), air, 0.55 + 0.12 * vL.x); c = mix(c, far, d); c = mix(c, air, clamp(mist, 0.0, 1.0));
 gl_FragColor = vec4(c, 0.0);
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
}` }));
    const mesh = new THREE.Mesh(g, m); mesh.frustumCulled = false; mesh.matrixAutoUpdate = false; mesh.name = 'mountains'; return mesh;
  }
  return api;
}
