// Moods, the one sun, the sky's reflected light, and a shadow map that follows each view without crawling.
import * as THREE from 'three';
import { MOODS, PALETTE, ease, damp } from '../core/art.js';
import { G } from './atmosphere.js';
import { createSky } from './sky.js';
// What the shared MOODS table does not say: sky dressing, mist and colour grade. lift/gain tint shadows and highlights.
const EXTRA = {
  day: { fill: 1.15, clouds: 0.62, hills: 1, stars: 0, disc: 1, mist: 0.010, mistK: 0.24, shade: 0.42, shafts: 1, sat: 1.1, contrast: 1.05, lift: '#2f4a63', gain: '#fff1da', ground: '#41522f' },
  dusk: { fill: 1.7, clouds: 0.72, hills: 1, stars: 0.12, disc: 1, mist: 0.018, mistK: 0.2, shade: 0.25, shafts: 1.5, sat: 1.12, contrast: 1.06, lift: '#33416e', gain: '#ffe3c4', ground: '#3a3a30' },
  night: { fill: 4.2, clouds: 0.42, hills: 1, stars: 1, disc: 1, mist: 0.020, mistK: 0.24, shade: 0.25, shafts: 0.9, sat: 1.05, contrast: 1.08, lift: '#1b3f58', gain: '#e6f2ff', ground: '#14251f' },
  cave: { fill: 7, clouds: 0, hills: 0, stars: 0, disc: 0, mist: 0.022, mistK: 0.18, shade: 0, shafts: 1.8, sat: 1.05, contrast: 1.08, lift: '#17403f', gain: '#f4fff4', ground: '#10201f' },
  boss: { fill: 2.6, clouds: 0.5, hills: 1, stars: 0.6, disc: 1, mist: 0.022, mistK: 0.26, shade: 0.2, shafts: 1.2, sat: 1.06, contrast: 1.08, lift: '#24466b', gain: '#eef5ff', ground: '#1f2f33' },
};
const NIGHT = { night: 1, boss: 1, cave: 0, day: 0, dusk: 0 }, MOON = new THREE.Vector3();
const resolve = (name) => { const M = MOODS[name] ? name : 'day', o = {}; for (const [k, v] of Object.entries({ ...MOODS[M], ...EXTRA[M], night: NIGHT[M] })) o[k] = typeof v === 'string' ? new THREE.Color(v) : v; const el = o.sunHeight * Math.PI / 180, az = o.sunTurn * Math.PI / 180; o.dir = new THREE.Vector3(Math.cos(el) * Math.sin(az), Math.sin(el), -Math.cos(el) * Math.cos(az)); return o; };
export function createLighting(game, renderer) {
  const sky = createSky(), pmrem = new THREE.PMREMGenerator(renderer), envScene = new THREE.Scene(), envDome = new THREE.Mesh(sky.dome.geometry, sky.envMat); envDome.frustumCulled = false; envScene.add(envDome);
  const sun = new THREE.DirectionalLight(0xffffff, 3); sun.name = 'render-sun'; sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.radius = 1.6; sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.045;
  const R = 32, cam = sun.shadow.camera; Object.assign(cam, { left: -R, right: R, top: R, bottom: -R, near: 1, far: 190 }); cam.updateProjectionMatrix();
  const cur = resolve('day'), api = { sky, sun, cur, mood: 'day' }; let from = null, to = null, t = 1, sinceEnv = 0, env = null, now = 0;
  const copy = (a) => { const o = {}; for (const k in a) o[k] = a[k]?.clone ? a[k].clone() : a[k]; return o; };
  function apply() {
    const c = cur, sc = c.sun; sun.color.copy(sc); sun.intensity = c.sunPower; G.drSunDir.value.copy(c.dir); G.drSunCol.value.copy(sc).multiplyScalar(c.sunPower * 0.8); G.drSkyCol.value.copy(c.sky); G.drHorizon.value.copy(c.horizon); G.drFogCol.value.copy(c.fog); G.drNight.value = c.night;
    const f = G.drFog.value; f.x = c.fogDensity; f.y = c.mist; f.z = c.mistK; G.drCloud.value.x = c.clouds; G.drCloud.value.y = c.shade; const U = sky.uniforms; U.sClouds.value = c.clouds; U.sHills.value = c.hills; U.sStars.value = c.stars; U.sDisc.value = c.disc; U.sGround.value.copy(c.ground);
    game.scene.environmentIntensity = c.ambient * c.fill; // skies at night are dark, so their light is lifted until faces and enemies read from the sofa
     if (game.scene.fog) { game.scene.fog.color.copy(c.fog); game.scene.fog.density = c.fogDensity; }
  }
  function bakeEnv() { const old = env; env = pmrem.fromScene(envScene, 0, 1, 900); game.scene.environment = env.texture; old?.dispose(); sinceEnv = 0; }
  // seconds = 0 changes at once. Otherwise the light travels smoothly to the new mood.
  api.set = (name, seconds = 2) => { api.mood = MOODS[name] ? name : 'day'; to = resolve(name); if (seconds <= 0) { Object.assign(cur, copy(to)); to = null; t = 1; apply(); bakeEnv(); } else { from = copy(cur); t = 0; api.seconds = seconds; } };
  api.update = (dt) => {
    now += dt; G.drTime.value = now; const w = game.world?.wind, W = G.drWind.value; if (w) W.set(w.x, w.z, w.gust ?? 0.5); else { const a = Math.sin(now * 0.09) * 0.5 + 0.6; W.set(Math.cos(a), Math.sin(a), 0.45 + 0.35 * Math.sin(now * 0.7) * Math.sin(now * 0.23)); }
    G.drCloud.value.z += dt * W.x * 0.0011; G.drCloud.value.w += dt * W.y * 0.0011; G.drWaterY.value = game.world?.waterLevel ?? -999; G.drFog.value.w = Number.isFinite(game.world?.waterLevel) ? game.world.waterLevel : 0;
    const a = game.players?.[0], b = game.players?.[1]; if (a && b) { const near = Math.max(0, 1 - Math.max(0, a.pos.distanceTo(b.pos) - 4) / 5), P = G.drP0.value, Q = G.drP1.value, wake = damp(P.w, near, 1.2, dt); P.set(a.pos.x, a.pos.y + 0.6, a.pos.z, wake); Q.set(b.pos.x, b.pos.y + 0.6, b.pos.z, wake); }
    if (to) { t = Math.min(1, t + dt / api.seconds); const k = ease.inOut(t); for (const q in to) { const x = from[q], y = to[q]; if (y?.isColor) cur[q].lerpColors(x, y, k); else if (y?.isVector3) cur[q].copy(x).lerp(y, k).normalize(); else cur[q] = x + (y - x) * k; } cur.night = to.night > 0.5 === from.night > 0.5 ? to.night : k > 0.5 ? to.night : from.night; if (cur.dir.y < 0.05) cur.dir.setY(0.05).normalize(); apply(); sinceEnv += dt; if (t >= 1) { to = null; bakeEnv(); } else if (sinceEnv > 0.3) bakeEnv(); }
  };
  const F = new THREE.Vector3(), C = new THREE.Vector3(), X = new THREE.Vector3(), Y = new THREE.Vector3(), UP = new THREE.Vector3(0, 1, 0), grid = 2 * R / 2048;
  // Called for each view: centres the map ahead of that camera and snaps it to whole texels so edges stay still.
  api.aim = (camera) => {
    camera.getWorldDirection(F); F.y *= 0.3; F.normalize(); C.setFromMatrixPosition(camera.matrixWorld).addScaledVector(F, R * 0.66); const D = cur.dir; X.crossVectors(UP, D).normalize(); Y.crossVectors(D, X);
    const px = Math.round(C.dot(X) / grid) * grid, py = Math.round(C.dot(Y) / grid) * grid, pz = C.dot(D); C.set(0, 0, 0).addScaledVector(X, px).addScaledVector(Y, py).addScaledVector(D, pz);
    sun.target.position.copy(C); sun.position.copy(C).addScaledVector(D, 95); sun.updateMatrixWorld(); sun.target.updateMatrixWorld();
  };
  apply(); return api;
}
