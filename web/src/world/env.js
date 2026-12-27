// Sky, sun and mountains. Job 1 owns light: when game.render.ownsLight is true only the mountains here stay.
import * as THREE from 'three';
import { MOODS, PALETTE as P, fbm, rng } from '../core/art.js';
import { U, keep, FOG_GLSL } from './shared.js';
import { noiseTexture } from './textures.js';

export function createEnv(game) {
  const c = new THREE.Color(), cur = {}, api = { sun: null, hemi: null, dome: null };
  const col = (h) => new THREE.Color(h);
  const read = (n) => { const m = MOODS[n] || MOODS.day; return { sun: col(m.sun), sky: col(m.sky), horizon: col(m.horizon), fog: col(m.fog), sunPower: m.sunPower, ambient: m.ambient, fogDensity: m.fogDensity, h: m.sunHeight, t: m.sunTurn, exposure: m.exposure }; };
  let to = null;
  function dir(o, out) { const h = o.h * Math.PI / 180, t = o.t * Math.PI / 180; return out.set(Math.sin(t) * Math.cos(h), Math.sin(h), Math.cos(t) * Math.cos(h)); }
  api.set = (name, now) => { to = read(name); api.mood = name; if (now || cur.sun === undefined) Object.assign(cur, read(name)); };
  api.build = (root, L) => {
    if (!game.render?.ownsLight) {
      const sun = api.sun = new THREE.DirectionalLight(0xffffff, 3); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.05; Object.assign(sun.shadow.camera, { left: -34, right: 34, top: 34, bottom: -34, near: 1, far: 190 }); root.add(sun, sun.target);
      api.hemi = new THREE.HemisphereLight(0xffffff, 0xffffff, 1); root.add(api.hemi); game.scene.fog = new THREE.FogExp2(0xffffff, 0.0075); game.scene.background = null;
      const m = keep(new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { ...U, uSky: { value: new THREE.Color() }, tN: { value: noiseTexture() } },
        vertexShader: 'varying vec3 vD; void main(){ vD = position; vec4 p = projectionMatrix * mat4(mat3(modelViewMatrix)) * vec4(position, 1.0); gl_Position = p.xyww; }',
        fragmentShader: /* glsl */`varying vec3 vD; uniform vec3 uSky, uHorizon, uFogCol, uSunDir, uSunCol; uniform float uTime, uNight; uniform sampler2D tN;
void main(){ vec3 d = normalize(vD); float h = max(d.y, 0.0), s = max(dot(d, uSunDir), 0.0); vec3 c = mix(uHorizon, uSky, pow(smoothstep(0.0, 0.62, h), 0.62)); c = mix(uFogCol, c, smoothstep(-0.02, 0.13, d.y));
 c += uSunCol * (pow(s, 5.0) * 0.16 + pow(s, 60.0) * 0.3 + smoothstep(0.9993, 0.9997, s) * 8.0) * (1.0 - uNight * 0.6);
 vec2 q = d.xz / (h + 0.16); float n = texture2D(tN, q * 0.055 + uTime * 0.0011).b * 0.62 + texture2D(tN, q * 0.17 - uTime * 0.0014).a * 0.27 + texture2D(tN, q * 0.51).b * 0.13; float k = smoothstep(0.5, 0.78, n) * smoothstep(0.02, 0.2, h); float lit = smoothstep(0.9, 0.5, n);
 { vec3 g3 = d * 190.0; vec3 id = floor(g3); float hs = fract(sin(dot(id, vec3(12.99, 78.23, 37.72))) * 43758.5); float sd = length(fract(g3) - 0.5); c += vec3(0.8, 0.9, 1.0) * step(0.9965, hs) * smoothstep(0.42, 0.05, sd) * (0.5 + 0.5 * sin(uTime * 1.3 + hs * 900.0)) * uNight * smoothstep(0.03, 0.3, h) * (1.0 - k) * 1.3; } vec3 cl = mix(uSky * 0.6 + uHorizon * 0.25, uHorizon * 0.9 + uSunCol * 0.28 * (0.6 + s), lit); c = mix(c, cl, k * mix(0.82, 0.4, uNight));
 float st = texture2D(tN, q * 1.7).b * texture2D(tN, q * 2.3 + 0.3).a; c += vec3(0.8, 0.9, 1.0) * 0.0 * st * (1.0 - k) * smoothstep(0.1, 0.4, h);
 gl_FragColor = vec4(c, 1.0); #include <tonemapping_fragment>
 #include <colorspace_fragment>
}`.replace('; #include', ';\n#include') }));
      api.dome = new THREE.Mesh(keep(new THREE.SphereGeometry(1, 32, 24)), m); api.dome.frustumCulled = false; api.dome.renderOrder = -10; root.add(api.dome); api.skyU = m.uniforms.uSky;
    }
    if (L.style !== 'hall') root.add(mountains(L));
    api.update(0);
  };
  api.update = (dt) => {
    if (to) { const k = dt ? 1 - Math.exp(-dt * 1.6) : 0; for (const n of ['sun', 'sky', 'horizon', 'fog']) cur[n].lerp(to[n], k); for (const n of ['sunPower', 'ambient', 'fogDensity', 'h', 't', 'exposure']) cur[n] += (to[n] - cur[n]) * k; }
    dir(cur, U.uSunDir.value); U.uSunCol.value.copy(cur.sun).multiplyScalar(cur.sunPower * 0.4); U.uSkyCol.value.copy(cur.sky); U.uHorizon.value.copy(cur.horizon); U.uFogCol.value.copy(cur.fog); U.uFogDen.value = cur.fogDensity;
    U.uNight.value = THREE.MathUtils.clamp(1.4 - cur.sunPower * 0.62, 0, 1);
    if (!api.sun) return;
    api.sun.color.copy(cur.sun); api.sun.intensity = cur.sunPower; api.hemi.color.copy(cur.sky).lerp(cur.horizon, 0.45); api.hemi.groundColor.copy(P.moss).lerp(cur.fog, 0.3).multiplyScalar(0.55); api.hemi.intensity = cur.ambient * (api.mood === 'cave' ? 3 : 1.7); api.skyU.value.copy(cur.sky);
    if (game.scene.fog) { game.scene.fog.color.copy(cur.fog); game.scene.fog.density = cur.fogDensity * 0.85; } if (game.render?.renderer) game.render.renderer.toneMappingExposure = cur.exposure;
    // one stable shadow box around both players, moved in whole texels
    const a = game.players[0].pos, b = game.players[1].pos, t = api.sun.target.position, far = Math.hypot(a.x - b.x, a.z - b.z), ext = Math.min(60, 30 + far * 0.5), sc = api.sun.shadow.camera; if (Math.abs(sc.right - ext) > 4) { sc.left = sc.bottom = -ext; sc.right = sc.top = ext; sc.updateProjectionMatrix(); }
    const q = ext / 256; t.set(Math.round((a.x + b.x) / 2 / q) * q, Math.round((a.y + b.y) / 2), Math.round((a.z + b.z) / 2 / q) * q); api.sun.position.copy(U.uSunDir.value).multiplyScalar(90).add(t);
  };
  // Four ridgelines, each paler than the last. Mist pools in the gaps between them.
  function mountains(L) {
    const g = keep(new THREE.BufferGeometry()), pos = [], lay = [], idx = [], cx = 0, cz = (Object.values(L.areas).reduce((s, a) => s + a.z, 0)) / Object.keys(L.areas).length, base = L.water, N = 420;
    for (let k = 0; k < 4; k++) { const R = 230 + k * 105, top = 34 + k * 27; for (let ring = 0; ring < 3; ring++) for (let i = 0; i <= N; i++) {
      const a = i / N * Math.PI * 2, u = Math.cos(a) * 4.6 + k * 9, v = Math.sin(a) * 4.6 + k * 5; let r = fbm(u, v, { seed: L.seed + k, octaves: 7 }); r = 1 - Math.abs(r * 2 - 1) * 1.7; const h = Math.max(0.12, r) * top * [0, 0.55, 1][ring];
      const rr = R - ring * -16 + (fbm(u * 3, v * 3, { seed: 4 + ring }) - 0.5) * 24; pos.push(cx + Math.cos(a) * rr, base - 6 + h * 1.25, cz + Math.sin(a) * rr); lay.push(k, h / top); if (ring < 2 && i < N) { const o = (k * 3 + ring) * (N + 1) + i; idx.push(o, o + 1, o + N + 1, o + 1, o + N + 2, o + N + 1); } } }
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('lay', new THREE.Float32BufferAttribute(lay, 2)); g.setIndex(idx); g.computeVertexNormals();
    const m = keep(new THREE.ShaderMaterial({ side: THREE.DoubleSide, fog: false, uniforms: { ...U, uLeaf: { value: P.leaf }, uStone: { value: P.stone }, tN: { value: noiseTexture() } }, vertexShader: 'attribute vec2 lay; varying vec2 vL; varying vec3 vN, vW; void main(){ vL = lay; vN = normal; vW = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
      fragmentShader: /* glsl */`varying vec2 vL; varying vec3 vN, vW; uniform vec3 uLeaf, uStone, uSunDir, uSunCol, uSkyCol, uHorizon, uFogCol; uniform sampler2D tN; uniform float uNight, uTime;
void main(){ vec3 n = normalize(vN); if (n.y < 0.0) n = -n; float t = texture2D(tN, vW.xz * 0.011 + vW.y * 0.01).b, t2 = texture2D(tN, vec2(atan(vW.x, vW.z) * 6.0, vW.y * 0.03)).a; n = normalize(n + vec3(t - 0.5, 0.0, t2 - 0.5) * 1.2);
 vec3 c = mix(uLeaf * 0.8, uStone * 0.7, smoothstep(0.45, 0.8, vL.y + t2 * 0.3 - 0.1)) * (0.6 + 0.6 * t); c *= uSunCol * max(dot(n, uSunDir), 0.0) * 0.9 + uSkyCol * 0.5;
 float d = 0.42 + vL.x * 0.155; float mist = smoothstep(0.42 + 0.1 * vL.x, 0.0, vL.y + (t2 - 0.5) * 0.12); vec3 far = mix(uSkyCol, uHorizon, 0.45 + 0.1 * vL.x); c = mix(c, far, d); c = mix(c, uFogCol, clamp(mist, 0.0, 1.0));
 gl_FragColor = vec4(c, 1.0);
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
}` }));
    const mesh = new THREE.Mesh(g, m); mesh.frustumCulled = false; mesh.matrixAutoUpdate = false; mesh.name = 'mountains'; return mesh;
  }
  return api;
}
