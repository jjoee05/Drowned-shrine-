// Graphics engine (job 1). create() returns game.render. See materials.js for surfaces and water.js for createWater.
import * as THREE from 'three';
import { PALETTE, GLOW } from '../core/art.js';
import { patchThree, G } from './atmosphere.js';
import { createPass, createTextures } from './textures.js';
import { createMaterials } from './materials.js';
import { createLighting } from './lighting.js';

const SCENE_MOOD = { 'r1-l3': 'cave', 'r1-boss': 'boss' };
export function create(game) {
  patchThree();
  const renderer = new THREE.WebGLRenderer({ canvas: game.canvas, antialias: true, powerPreference: 'high-performance' });
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap; renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.setPixelRatio(1);
  const pass = createPass(renderer), tex = createTextures(renderer, pass); G.drNoise.value = tex.noise; G.drGlyphs.value = tex.glyphs;
  const mats = createMaterials(tex); game.scene.fog = new THREE.FogExp2(0xffffff, 0.0075); const light = createLighting(game, renderer);
  game.scene.add(light.sky.dome, light.sun, light.sun.target); light.set('day', 0);
  let W = 0, H = 0, seen = null, clock = 0; const resize = () => { W = innerWidth; H = innerHeight; renderer.setSize(W, H, false); }; addEventListener('resize', resize); resize();
  // This module owns sun, sky and fog. Any left over in a level are switched off, unless marked userData.keep.
  function adopt() { const s = game.scene; if (!s.fog?.isFogExp2) { s.fog = new THREE.FogExp2(light.cur.fog.getHex(), light.cur.fogDensity); } s.background = null; game.world?.root?.traverse((o) => { if ((o.isDirectionalLight || o.isHemisphereLight || o.isAmbientLight) && !o.userData.keep) o.visible = false; }); }
  const api = {
    renderer, material: mats.material, kinds: mats.kinds, get mood() { return light.mood; }, light, shared: G,
    glow(color = PALETTE.safe, strength = GLOW.magic) { return new THREE.MeshStandardMaterial({ color: 0x000000, emissive: color, emissiveIntensity: strength, roughness: 0.4 }); },
    setMood(name, seconds = 2) { light.set(name, seconds); },
    load(id) { adopt(); light.set(game.world?.level?.mood || SCENE_MOOD[id] || 'day', 0); },
    frame(views, dt = 1 / 60) {
      if (game.world?.level !== seen || game.scene.background) { seen = game.world?.level; adopt(); }
      const gt = game.time || 0, lag = Math.max(Math.min(dt, 0.1), Math.min(6, gt - clock)); clock = gt; light.update(lag); renderer.setScissorTest(true);
      for (const v of views) {
        const x = v.rect.x * W, w = v.rect.w * W, h = v.rect.h * H, y = H - v.rect.y * H - h;
        renderer.setViewport(x, y, w, h); renderer.setScissor(x, y, w, h); v.camera.aspect = w / h; v.camera.updateProjectionMatrix(); v.camera.updateMatrixWorld(); light.aim(v.camera); renderer.toneMappingExposure = light.cur.exposure; renderer.render(game.scene, v.camera);
      }
    },
  };
  return api;
}
