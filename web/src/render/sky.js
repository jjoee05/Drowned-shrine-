// The sky as one object: bakes scattering, clouds and hills, draws the dome, and lights the world from it.
import * as THREE from 'three';
import { PALETTE, fbm, noise } from '../core/art.js';
import { atm } from './atmosphere.js';
import { pass, target, triangle } from './gpu.js';
import { createMoon } from './moon.js';
import { SCATTER, CLOUDS, DOME, DOME_VERT } from './sky.glsl.js';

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
  const CW = soft ? 1024 : 2048, CH = soft ? 256 : 512, SLICES = 64, m = moods.now;
  const scatter = target(192, 96, { wrapS: THREE.RepeatWrapping }), clouds = [0, 1, 2].map(() => target(CW, CH, { wrapS: THREE.RepeatWrapping }));
  const scatterPass = pass(SCATTER, { sunDir: { value: m.dir }, haze: { value: 1 } });
  const cloudPass = pass(CLOUDS, { sunDir: { value: m.dir }, cover: { value: 0.5 }, drift: { value: 0 }, windDir: { value: new THREE.Vector2(0.8, 0.6) }, noiseTex: { value: noiseTex } });
  const u = { atm: { value: atm }, noiseTex: { value: noiseTex }, scatterTex: { value: scatter.texture }, cloudA: { value: clouds[0].texture }, cloudB: { value: clouds[1].texture }, hillTex: { value: hillTexture() }, cloudMix: { value: 0 },
    phys: { value: 0 }, stars: { value: 0 }, moonSize: { value: 0 }, moonLit: { value: 1 }, moonAir: { value: 0 }, moonTex: { value: null }, moonWhole: { value: null }, hills: { value: 1 }, memory: { value: 0 }, dip: { value: 1 }, ambient: { value: 1 }, air: { value: 1 }, isEnv: { value: 0 }, reflected: { value: 0 }, time: { value: 0 }, sunPower: { value: 1 },
    discDir: { value: moods.disc }, skyCol: { value: m.sky }, horizonCol: { value: m.horizon }, sunCol: { value: m.sun }, bounceCol: { value: m.bounce }, glowTeal: { value: PALETTE.safe }, stoneCol: { value: PALETTE.stoneDark }, brassCol: { value: PALETTE.brass }, mossCol: { value: PALETTE.leaf } };
  const make = (uniforms, order) => { const mesh = new THREE.Mesh(triangle, new THREE.ShaderMaterial({ vertexShader: DOME_VERT, fragmentShader: DOME, uniforms, depthWrite: false, toneMapped: false })); mesh.frustumCulled = false; mesh.renderOrder = order; mesh.matrixAutoUpdate = false; return mesh; };
  const dome = make(u, 1e4); dome.name = 'sky';
  const envScene = new THREE.Scene(), envU = { ...u, isEnv: { value: 1 }, reflected: { value: 0 } }; envScene.add(make(envU, 0));
  const moon = createMoon(renderer, noiseTex, soft); u.moonWhole.value = moon.whole;
  const pmrem = new THREE.PMREMGenerator(renderer); let env = null, envAge = 0, slice = 0, a = 0, b = 1, c = 2, drift = 0, lastVersion = -1, was = false;
  function slices(rt, from, to) { rt.scissorTest = true; rt.scissor.set(Math.floor(from * CW), 0, Math.ceil((to - from) * CW), CH); cloudPass.draw(renderer, rt); rt.scissorTest = false; }
  const cloudSetup = () => { cloudPass.u.cover.value = m.cloud; cloudPass.u.drift.value = drift; };
  const bakeEnv = () => { const next = pmrem.fromScene(envScene, 0, 0.1, 10); env?.dispose(); env = next; };
  function sync() { u.phys.value = m.phys; u.stars.value = m.stars; u.moonSize.value = m.moon; u.moonLit.value = m.moonLit; u.moonAir.value = m.moonAir; u.hills.value = m.hills; u.memory.value = m.memory; u.dip.value = moods.dip; u.ambient.value = m.ambient; u.air.value = m.air; u.sunPower.value = m.sunPower; }
  return {
    dome, uniforms: u,
    coverage(cover = m.cloud) { // share of the sky above 10 degrees that is hidden by cloud, for tuning
      cloudPass.u.cover.value = cover; cloudPass.u.drift.value = drift; cloudPass.draw(renderer, clouds[c]); const d = new Uint16Array(CW * CH * 4); renderer.readRenderTargetPixels(clouds[c], 0, 0, CW, CH, d); let s = 0, w = 0; for (let y = CH >> 2; y < CH; y++) { const e = (y / CH) ** 2 * 1.57, k = Math.cos(e) * (y / CH); if (e < 0.17) continue; for (let x = 0; x < CW; x += 7) { s += k * (THREE.DataUtils.fromHalfFloat(d[(y * CW + x) * 4 + 3]) > 0.35); w += k; } } return s / w; }, get env() { return env?.texture; },
    update(dt, time) {
      sync(); u.time.value = time; if (m.moon > 0) { moon.update(time); u.moonTex.value = moon.texture; } const fresh = lastVersion < 0 || (moods.version !== lastVersion && !moods.changing);
      if (fresh || moods.changing || was) { scatterPass.u.haze.value = 0.6 + m.mie; scatterPass.draw(renderer, scatter); }
      drift += dt * 0.0045; atm[39] = drift * 14;
      if (fresh) { cloudSetup(); if (m.hills > 0) { cloudPass.draw(renderer, clouds[a]); cloudPass.draw(renderer, clouds[b]); } slice = 0; u.cloudMix.value = 0; lastVersion = moods.version; }
      else if (m.hills > 0 && !soft) { // Rebuild one slice each frame, then fade from the last finished sky to the next
        if (slice === 0) cloudSetup(); slices(clouds[c], slice / SLICES, (slice + 1) / SLICES); u.cloudMix.value = ++slice / SLICES;
        if (slice === SLICES) { slice = 0; const t = a; a = b; b = c; c = t; u.cloudMix.value = 0; }
        u.cloudA.value = clouds[a].texture; u.cloudB.value = clouds[b].texture;
      }
      envAge += dt; if (fresh || !env || (moods.changing && envAge > 0.2) || (was && !moods.changing)) { envAge = 0; bakeEnv(); }
      was = moods.changing;
    },
  };
}
