// How the whole game looks. Owned by job 1. See docs/CONTRACTS.md for what must stay.
//   material(kind, opts)  glow(color, strength)  setMood(name, seconds = 2)  createWater({ size, level })  ripple(x, z, strength)
//   setMood('raid') brings the Drowned Hour, drain() ends it, tide(amount, seconds) sets it by hand
//   noReflect(object)  leave small things out of mirrors        quality.level, quality.auto, stats()
import * as THREE from 'three';
import { atm, installChunks } from './atmosphere.js';
import { noiseTexture } from './gpu.js';
import { createMoods } from './moods.js';
import { createSky } from './sky.js';
import { textures } from './textures.js';
import { createMaterials } from './materials.js';
import { createWaterSystem } from './water.js';
import { createPost } from './post.js';
import { createPreparer } from './prepare.js';
import { createQuality } from './quality.js';
import { createPair } from './pair.js';
import { createLod } from './lod.js';
import { createBatch } from './batch.js';
import { createJoin } from './join.js';
import { roofLight } from './roof.js';
import { createTide } from './tide.js';
import { createLights } from './lights.js';
import { createSun } from './sun.js';
import { dressPlaceholders } from './placeholder.js';

installChunks();
const NO_REFLECT = 1, MOOD_OF = { 'r1-l2': 'dusk', 'r1-l3': 'cave' };

export function create(game) {
  const renderer = new THREE.WebGLRenderer({ canvas: game.canvas, antialias: false, stencil: false, powerPreference: 'high-performance' });
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap; renderer.shadowMap.autoUpdate = false; renderer.toneMapping = THREE.NoToneMapping; renderer.autoClear = false; renderer.setClearColor(0x000000, 0); renderer.setPixelRatio(1);
  const gl = renderer.getContext(), dbg = gl.getExtension('WEBGL_debug_renderer_info'), soft = !new URLSearchParams(location.search).has('hq') && /swiftshader|llvmpipe|software/i.test(dbg ? gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) : '');
  let W = 0, H = 0; const resize = () => { W = innerWidth; H = innerHeight; renderer.setSize(W, H, false); }; addEventListener('resize', resize); resize();
  const noiseTex = noiseTexture(), moods = createMoods(), sky = createSky(renderer, moods, noiseTex, soft), quality = createQuality(game.test || soft), known = createMaterials(textures), { material, glow } = known;
  const pair = createPair(renderer, /[?&](single|safe)=1/.test(location.search)), lod = createLod(game), batch = createBatch(game, lod), water = createWaterSystem(game, renderer, noiseTex, sky, moods, lod, batch, pair), post = createPost(renderer, moods, soft), sun = createSun(game, moods), lights = createLights(game), fog = new THREE.Fog(0xffffff, 1, 1000);
  const join = createJoin(game, renderer, lod, pair, /[?&](safe|nojoin)=1/.test(location.search));
  const tide = createTide(game, moods, noiseTex, sky, water.rings);
  game.scene.add(sky.dome); const info = renderer.info, last = { calls: 0, triangles: 0, reflectCalls: 0, sceneCalls: 0 }; let adopted = null, dressing = null, rims = null, time = 0, seen = 0, resume = 0, preparing = false, grass = 0; let count = 0, wetTo = 0; const onePixel = new Uint8Array(4), eye = new THREE.Vector3(), eye2 = new THREE.Vector3(), eyes = [], cams = [], fast = {}; let stack = null;

  // The sun, fog and sky belong to this module. Lights that a level made for itself are switched off here unless light.userData.keep is true.
  // Distant mountain meshes stay out of the mirror, so the water can show the drowned city there instead.
  function adopt() {
    adopted = game.world.level; quality.settle(); grass = 0; tide.reset(); lod.forget(); batch.forget(); join.build(game.world.root); const L = adopted, a = L.spawns?.[0], e = L.moon || L.exit; if (a && e) moods.aimMoon(e.x - a.x, e.z - a.z, L.moon?.height); game.scene.background = null; game.scene.fog = fog; dressing?.dispose(); dressing = null;
    game.world.root.traverse((o) => { if (!o.userData.keep && (o.isDirectionalLight || o.isHemisphereLight || o.isAmbientLight)) { o.visible = false; o.castShadow = false; } else if (o.name === 'mountains') o.layers.set(NO_REFLECT); });
    rims?.(); rims = roofLight(game.world.root); dressing = dressPlaceholders(game, api);
  }
  const prepare = createPreparer(game, renderer, NO_REFLECT, pair);
  const api = {
    ownsLight: true, renderer, material, glow, quality, moods, sky, lod, batch, pair, prepare, soft, sun: sun.light,
    setMood(name, seconds = 2) { moods.set(name, seconds); if (name === 'raid') tide.set(1, 9); else if (tide.amount > 0) tide.set(0, 4); },
    // The Drowned Hour on its own: tide(0.4) for a fight, drain() when it is won. setMood('raid') raises it fully, any other mood drains it.
    tide(amount, seconds = 6) { tide.set(amount, seconds); }, drain(seconds = 4) { tide.set(0, seconds); }, get tideAmount() { return tide.amount; },
    get mood() { return moods.name; }, get smooth() { return post.taa.on; }, set smooth(v) { post.taa.on = !!v; post.taa.reset(); }, // blending over time, see taa.js
    get wet() { return wetTo; }, set wet(v) { wetTo = Math.max(0, Math.min(1, +v || 0)); }, // rain: every surface darkens and shines, easing over a few seconds
    createWater: water.createWater, ripple: water.ripple,
    noReflect(o) { o.traverse((c) => c.layers.set(NO_REFLECT)); return o; },
    async load(id) { const L = game.world.level; moods.flip = L.sunSide ?? (id === 'r1-l2' ? -1 : 1); moods.set(L.mood || MOOD_OF[id] || (L.kind === 'boss' ? 'boss' : 'day'), true); adopt(); preparing = true; try { await warm(); first(); } finally { preparing = false; } },
    get multi() { return pair.ok; }, set multi(v) { pair.wish?.(v); }, get multiview() { return pair.ok; }, // draw both views together; a change takes effect at the next place
    unload() { join.clear(); wetTo = atm[48] = 0; prepare.cancel(); rims?.(); rims = null; pair.settle?.(() => [...prepare.materials(), ...known.materials()]); batch.forget(); lod.forget(); dressing?.dispose(); dressing = null; adopted = null; },
    stats: () => ({ level: quality.level, scale: quality.now.scale, frameMs: +quality.ms.toFixed(2), ...last, textures: info.memory.textures, geometries: info.memory.geometries, programs: info.programs.length, late: prepare.late(), paired: pair.ok }),
    frame(views, dt) {
      if (!prepare.ready && !game.manual) { if (!preparing) { preparing = true; warm().finally(() => { preparing = false; }); } return; } // nothing is drawn with unfinished shaders
      // Without a graphics card (tests on a server) live frames would queue faster than they can be drawn, and everything after them would
      // time out. There, wait for each one and leave gaps. Frames asked for by hand (game.manual) are always drawn in full.
      if (soft && !game.manual) { const t = performance.now(); if (t < resume) return; draw(views, dt); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, onePixel); const e = performance.now(); resume = e + Math.min(4000, (e - t) * 3); return; }
      draw(views, dt);
    },
  };
  // The first picture of a place sends every shape and image to the graphics card. Do it now, behind the loading screen, for all of the
  // place and not only what the players face, so that neither arriving nor turning round makes the game stutter.
  function first() {
    const all = [], level = quality.level, auto = quality.auto; game.scene.traverse((o) => { if (o.frustumCulled && (o.isMesh || o.isPoints || o.isLine)) { o.frustumCulled = false; all.push(o); } });
    try { quality.auto = false; quality.level = 7; for (let i = 0; i < 2; i++) draw(game.cameras.views(), 0); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, onePixel); } finally { for (const o of all) o.frustumCulled = true; quality.level = level; quality.auto = auto; quality.settle(); count = 0; }
  }
  const spare = [glow()].map((m) => new THREE.Mesh(new THREE.BoxGeometry(), m)); // surfaces that first appear during play
  function warm() {
    if (adopted !== game.world.level) adopt(); if (game.scene.fog !== fog) game.scene.fog = fog; game.scene.background = null;
    moods.update(0); sky.update(0, time); game.scene.environment = sky.env; sun.light.color.copy(moods.now.sun); game.scene.updateMatrixWorld(); lights.gather(0); batch.ready();
    return prepare.start([sky.mirrorDome, ...spare]);
  }
  const two = [null, null], folk = (i) => { two[0] = game.players[i].pos; two[1] = game.players[1 - i].pos; return two; }; // this view's own player first
  function draw(views, dt) {
      const auto = info.autoReset; info.autoReset = false; if (auto) info.reset(); const c0 = info.render.calls, t0 = info.render.triangles, q = quality.now;
      quality.tick(performance.now()); if (grass !== q.grass) { grass = q.grass; game.world.setDetail?.(grass); } if (adopted !== game.world.level) adopt(); if (game.scene.fog !== fog) { game.scene.fog = fog; game.scene.background = null; }
      dt = Math.min(dt || 0, 0.1); const passed = Math.max(0, game.time - seen); seen = game.time; if (game.paused) dt = 0; else if (passed > dt * 1.5) dt = Math.min(passed, 10); time += dt; // game time can run ahead of drawing
      moods.update(dt); atm[3] = time; atm[48] += (wetTo - atm[48]) * (1 - Math.exp(-dt * (wetTo > atm[48] ? 0.5 : 0.12))); moods.rain(atm[48]); const w = game.world.wind; atm[32] = w?.x ?? 0.75; atm[33] = w?.z ?? 0.5; atm[34] = w?.gust ?? Math.max(0, Math.sin(time * 0.7)) * 0.5;
      for (let i = 0; i < 2; i++) { const p = game.players[i].pos; atm[40 + i * 4] = p.x; atm[41 + i * 4] = p.y; atm[42 + i * 4] = p.z; atm[43 + i * 4] = moods.now.rim; }
      renderer.setScissorTest(false); tide.update(dt); water.flood = tide.amount; water.update(dt); sky.update(dt, time); game.scene.environment = sky.env; game.scene.environmentIntensity = moods.now.ambient * moods.now.envBoost; last.reflectCalls = last.sceneCalls = 0;
      Object.assign(fast, q, { fxaa: true }); count++; post.taa.next(); lod.work(game.manual ? 1e4 : 2);
      sun.plan(views, pair.ok); game.scene.matrixWorldAutoUpdate = true; game.scene.updateMatrixWorld(); game.scene.matrixWorldAutoUpdate = false; prepare.tick++; lights.gather(moods.now.stars); // once, not again for every pass
      if (pair.ok) { // both views together
        const n = views.length, r0 = views[0].rect, rw = Math.round(r0.w * W), rh = Math.round(r0.h * H), sw = Math.max(8, Math.round(rw * q.scale)), sh = Math.max(8, Math.round(rh * q.scale)), px = 1.109 / sh; cams.length = 0;
        for (const v of views) { const c = v.camera; c.layers.enable(NO_REFLECT); c.aspect = rw / rh; c.updateProjectionMatrix(); c.updateMatrixWorld(); cams.push(c); } const who = views[0].player ?? 0, two = n > 1; lights.lend(game.players[who].pos, two ? game.players[views[1].player ?? 1].pos : null);
        sun.aim(0, renderer, lod, batch, q.shadowEvery, count); let c = info.render.calls; water.reflectPair(cams, Math.round(sw * q.refl), Math.round(sh * q.refl), q.every); last.reflectCalls = info.render.calls - c; water.bindPair(sun.light);
        if (!stack || stack.width !== sw || stack.height !== sh) { stack?.dispose(); stack = pair.stack(sw, sh, false); } c = info.render.calls; eye.setFromMatrixPosition(cams[0].matrixWorld); eye2.setFromMatrixPosition((cams[1] || cams[0]).matrixWorld); eyes[0] = eye; eyes[1] = two ? eye2 : null;
        for (let i = 0; i < n; i++) post.taa.shift(cams[i], i, sw, sh); atm[35] = game.story?.cinema?.on ? 0 : who + 1; pair.aim(cams); batch.use(0, cams[0], eye, px, q.slack, 0.0022, 0, two ? eye2 : null, pair.sees); lod.use(eyes, px, q.slack, 0, 0.0014); pair.render(game.scene, cams, stack); atm[35] = 0; lod.back(); batch.back(); last.sceneCalls = info.render.calls - c;
        for (let i = 0; i < n; i++) { const r = views[i].rect, main = post.begin(sw, sh, 0), rx = Math.round(r.x * W); stack.copy(i, main); post.finish(cams[i], sun.light, { x: rx, y: Math.round((1 - r.y - r.h) * H), w: Math.round((r.x + r.w) * W) - rx, h: rh }, fast, time, tide, i, folk(views[i].player ?? i)); post.taa.settle(cams[i]); }
      } else for (let i = 0; i < views.length; i++) {
        const v = views[i], cam = v.camera, r = v.rect, rx = Math.round(r.x * W), rw = Math.round((r.x + r.w) * W) - rx, ry = Math.round((1 - r.y - r.h) * H), rh = Math.round(r.h * H), sw = Math.max(8, Math.round(rw * q.scale)), sh = Math.max(8, Math.round(rh * q.scale));
        cam.layers.enable(NO_REFLECT); cam.aspect = rw / rh; cam.updateProjectionMatrix(); cam.updateMatrixWorld(); lights.lend(game.players[v.player ?? i].pos);
        sun.aim(i, renderer, lod, batch, q.shadowEvery, count); let c = info.render.calls; water.reflect(i, cam, Math.round(sw * q.refl), Math.round(sh * q.refl), q.every); last.reflectCalls += info.render.calls - c;
        water.bind(i, sun.light); const rt = post.begin(sw, sh, soft ? 0 : q.samples); if (soft || q.fxaa) post.taa.shift(cam, i, sw, sh); c = info.render.calls;
        eye.setFromMatrixPosition(cam.matrixWorld); atm[35] = game.story?.cinema?.on ? 0 : (v.player ?? i) + 1; batch.use(i, cam, eye, 1.109 / sh, q.slack, 0.0022, 0); lod.use(eye, 1.109 / sh, q.slack, 0, 0.0014); renderer.setRenderTarget(rt); renderer.clear(); renderer.render(game.scene, cam); atm[35] = 0; lod.back(); batch.back(); last.sceneCalls += info.render.calls - c;
        post.finish(cam, sun.light, { x: rx, y: ry, w: rw, h: rh }, soft ? { ...q, fxaa: true } : q, time, tide, i, folk(v.player ?? i)); post.taa.settle(cam);
      }
      last.calls = info.render.calls - c0; last.triangles = info.render.triangles - t0; info.autoReset = auto;
  }
  // Until job 7 calls these itself, raids bring the Drowned Hour and winning drains it.
  game.events.on('raid:start', () => api.setMood('raid', 4)); game.events.on('raid:won', () => { api.setMood('day', 5); }); game.events.on('raid:lost', () => api.drain(3));
  return api;
}
