// The sky as one object: draws the dome from saved pictures of air, clouds and moon (see dev/), and lights the world from it.
import * as THREE from 'three';
import { PALETTE, fbm, noise } from '../core/art.js';
import { atm } from './atmosphere.js';
import { triangle } from './gpu.js';
import { DOME, DOME_VERT } from './sky.glsl.js';
import { skyPictures as P } from './textures.js';

function hillTexture() { // r: height of each ridge line, g: its slope. Four rows, far to near.
  const W = 2048, d = new Uint8Array(W * 4 * 4), h = new Float32Array(W);
  for (let k = 0; k < 4; k++) {
    const cells = [7, 9, 12, 16][k];
    for (let x = 0; x < W; x++) { const u = x / W * cells; let ridge = 0, a = 0.55, f = 1, s = 0; for (let o = 0; o < 6; o++) { const n = noise(u * f, 3.5 + k * 7, 11 + o + k * 20, cells * f); ridge += a * (k < 2 ? 1 - Math.abs(n * 2 - 1) : n); s += a; a *= 0.48; f *= 2; } h[x] = Math.pow(ridge / s, k < 2 ? 2.1 : 1.5) * (0.55 + 0.75 * noise(x / W * 5, 2, 70 + k, 5)); }
    for (let x = 0; x < W; x++) { const i = (k * W + x) * 4; d[i] = Math.min(255, h[x] * 255); d[i + 1] = Math.max(0, Math.min(255, 128 + (h[(x + 3) % W] - h[(x + W - 3) % W]) * 1800)); d[i + 3] = 255; }
  }
  const t = new THREE.DataTexture(d, W, 4); t.wrapS = THREE.RepeatWrapping; t.minFilter = t.magFilter = THREE.LinearFilter; t.needsUpdate = true; return t;
}

export function createSky(renderer, moods, noiseTex, soft) {
  const m = moods.now, pick = { day: ['cloud-day', 'air-day'], dusk: ['cloud-dusk', 'air-dusk'], boss: ['cloud-boss', 'air-day'] }, of = (n) => pick[n] || ['cloud-night', 'air-day'];
  const u = { atm: { value: atm }, noiseTex: { value: noiseTex }, airA: { value: P['air-day'] }, airB: { value: P['air-day'] }, cloudA: { value: P['cloud-day'] }, cloudB: { value: P['cloud-day'] }, drift: { value: 0 }, hillTex: { value: hillTexture() }, cloudMix: { value: 0 },
    phys: { value: 0 }, stars: { value: 0 }, moonSize: { value: 0 }, moonLit: { value: 1 }, moonAir: { value: 0 }, moonTex: { value: P.moon }, moonWhole: { value: P['moon-whole'] }, moonBits: { value: P['moon-pieces'] }, hills: { value: 1 }, memory: { value: 0 }, dip: { value: 1 }, ambient: { value: 1 }, air: { value: 1 }, isEnv: { value: 0 }, reflected: { value: 0 }, time: { value: 0 }, sunPower: { value: 1 },
    discDir: { value: moods.disc }, skyCol: { value: m.sky }, horizonCol: { value: m.horizon }, sunCol: { value: m.sun }, bounceCol: { value: m.bounce }, glowTeal: { value: PALETTE.safe }, stoneCol: { value: PALETTE.stoneDark }, brassCol: { value: PALETTE.brass }, mossCol: { value: PALETTE.leaf } };
  const make = (uniforms, order) => { const mesh = new THREE.Mesh(triangle, new THREE.ShaderMaterial({ vertexShader: DOME_VERT, fragmentShader: DOME, uniforms, depthWrite: false, toneMapped: false })); mesh.frustumCulled = false; mesh.renderOrder = order; mesh.matrixAutoUpdate = false; return mesh; };
  const dome = make(u, 1e4); dome.name = 'sky';
  const envScene = new THREE.Scene(), envU = { ...u, isEnv: { value: 1 }, reflected: { value: 0 } }; envScene.add(make(envU, 0));
  const pmrem = new THREE.PMREMGenerator(renderer); let env = null, envAge = 0, lastVersion = -1, was = false;
  const bakeEnv = () => { const next = pmrem.fromScene(envScene, 0, 0.1, 10); env?.dispose(); env = next; };
  function sync() { u.phys.value = m.phys; u.stars.value = m.stars; u.moonSize.value = m.moon; u.moonLit.value = m.moonLit; u.moonAir.value = m.moonAir; u.hills.value = m.hills; u.memory.value = m.memory; u.dip.value = moods.dip; u.ambient.value = m.ambient; u.air.value = m.air; u.sunPower.value = m.sunPower; }
  return {
    dome, uniforms: u, get env() { return env?.texture; },
    update(dt, time) {
      sync(); u.time.value = time; const fresh = lastVersion < 0 || (moods.version !== lastVersion && !moods.changing); if (fresh) lastVersion = moods.version;
      const [ca, aa] = of(moods.from), [cb, ab] = of(moods.name); u.cloudA.value = P[ca]; u.cloudB.value = P[cb]; u.airA.value = P[aa]; u.airB.value = P[ab]; u.cloudMix.value = moods.progress;
      u.drift.value = (time * 0.0005) % 1; atm[39] = time * 0.06; // the whole sky turns slowly, and cloud shadows cross the ground
      envAge += dt; if (fresh || !env || (moods.changing && envAge > 0.2) || (was && !moods.changing)) { envAge = 0; bakeEnv(); }
      was = moods.changing;
    },
  };
}
