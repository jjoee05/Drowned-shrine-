// The world: five places built from one height field, one kit of ruins and one wind. Owned by job 2.
import * as THREE from 'three';
import { ease } from '../core/art.js';
import { levels } from './levels.js';
import { createField } from './field.js';
import { fieldTexture, fieldUniforms, normalTexture, terrainMaterial, buildTerrain } from './terrain.js';
import { buildGrass } from './grass.js';
import { buildPaving } from './paving.js';
import { refineTextures } from './textures.js';
import { createEnv } from './env.js';
import { U, clearBin, keep } from './shared.js';
import { dress } from './places/index.js';

export function create(game) {
  const root = new THREE.Group(); root.name = 'world'; game.scene.add(root);
  const env = createEnv(game), wind = { x: 0.8, z: 0.6, gust: 0.4 }, api = { level: levels.home, levels, colliders: [], waterLevel: 0, root, wind, uniforms: U };
  let F = null, live = []; const grid = new Map(), CELL = 8, key = (i, j) => i * 4096 + j;
  api.heightAt = (x, z) => (F ? F.heightAt(x, z) : 0);
  api.groundInfo = (x, z) => ({ path: F.infoAt(x, z, 0), wet: F.infoAt(x, z, 1), grass: F.infoAt(x, z, 2), edge: F.infoAt(x, z, 3), depth: Math.max(0, api.waterLevel - F.heightAt(x, z)) });
  // Baked contact shade: free at every quality level
  function contact(F, tex, list) { const d = tex.image.data; for (const c of list) { const R = (c.r || Math.max(c.hx, c.hz)) + 1.5, k0 = c.r || 0.5; for (let j = Math.floor(c.z - R - F.z0); j <= c.z + R - F.z0; j++) for (let i = Math.floor(c.x - R - F.x0); i <= c.x + R - F.x0; i++) { if (i < 0 || j < 0 || i >= F.vx || j >= F.vz) continue; let e; const dx = F.x0 + i - c.x, dz = F.z0 + j - c.z; if (c.r) e = Math.hypot(dx, dz) - k0; else { const s = Math.sin(c.yaw || 0), q = Math.cos(c.yaw || 0); e = Math.hypot(Math.max(0, Math.abs(dx * q - dz * s) - c.hx), Math.max(0, Math.abs(dx * s + dz * q) - c.hz)); } const o = (j * F.vx + i) * 4 + 3; d[o] = Math.min(d[o], 255 * Math.min(1, 0.5 + 0.5 * Math.max(0, e) / 1.3)); } } tex.needsUpdate = true; }
  // How much grass to draw, 0.25..1. For the quality scaler: cheap to call at any time, no rebuild.
  api.detail = 1; api.setDetail = (v) => { api.detail = Math.min(1, Math.max(0.25, v)); for (const m of root.children) if (m.name === 'grass') m.geometry.instanceCount = Math.round(m.userData.full * api.detail); };
  // For cameras: how far along from -> to the view stays clear of ground and walls, 0..1. Cheap: 14 height lookups.
  api.clear = (from, to, gap = 0.45) => { for (let i = 1; i <= 14; i++) { const t = i / 14, y = from.y + (to.y - from.y) * t; if (api.heightAt(from.x + (to.x - from.x) * t, from.z + (to.z - from.z) * t) + gap > y) return Math.max(0.12, (i - 1) / 14); } return 1; };
  // Colliders are looked up by cell, so a level can have hundreds. Anything pushed onto colliders[] later by another module is found too.
  let seen = 0, seenHome = false; const loose = [];
  function index() { for (; seen < api.colliders.length; seen++) { const c = api.colliders[seen], e = (c.r || Math.hypot(c.hx, c.hz)) + 2.2; if (e > 14) { loose.push(c); continue; } for (let i = Math.floor((c.x - e) / CELL); i <= Math.floor((c.x + e) / CELL); i++) for (let j = Math.floor((c.z - e) / CELL); j <= Math.floor((c.z + e) / CELL); j++) { const k = key(i + 2048, j + 2048); if (!grid.has(k)) grid.set(k, []); grid.get(k).push(c); } } }
  function push(c, pos, r) {
    if (c.off || (c.top !== undefined && pos.y > c.top)) return; const dx = pos.x - c.x, dz = pos.z - c.z;
    if (c.r) { const d = Math.hypot(dx, dz), m = c.r + r; if (d < m) { if (d < 1e-4) pos.x += m; else { pos.x = c.x + dx / d * m; pos.z = c.z + dz / d * m; } } return; }
    const s = Math.sin(c.yaw || 0), k = Math.cos(c.yaw || 0), lx = dx * k - dz * s, lz = dx * s + dz * k, ox = c.hx + r - Math.abs(lx), oz = c.hz + r - Math.abs(lz);
    if (ox > 0 && oz > 0) { const px = ox < oz ? Math.sign(lx || 1) * ox : 0, pz = ox < oz ? 0 : Math.sign(lz || 1) * oz; pos.x += px * k + pz * s; pos.z += -px * s + pz * k; }
  }
  api.collide = (pos, r) => {
    if (!F) return; if (seen > api.colliders.length) { grid.clear(); loose.length = 0; seen = 0; } if (seen < api.colliders.length) index();
    const a = grid.get(key(Math.floor(pos.x / CELL) + 2048, Math.floor(pos.z / CELL) + 2048)); if (a) for (const c of a) push(c, pos, r); for (const c of loose) push(c, pos, r);
    F.confine(pos, 0.5 - r * 0.5);
  };
  // Floors players build: call world.clearGrass([{ x, z, hx, hz, yaw }]) with every floor there is now. Grass leaves those boxes and comes back wherever a floor has gone.
  let ground = null; const mown = new Map();
  api.clearGrass = (list = []) => {
    if (!ground || (!list.length && !mown.size)) return; const d = ground.image.data; for (const [o, v] of mown) d[o] = v; mown.clear();
    for (const c of list) { const s = Math.sin(c.yaw || 0), q = Math.cos(c.yaw || 0), R = Math.hypot(c.hx, c.hz) + 1, G = 0.55; // G: blades read this 1 m grid smoothly, so clear a little past the edge
      for (let j = Math.max(0, Math.floor(c.z - R - F.z0)); j <= Math.min(F.vz - 1, c.z + R - F.z0); j++) for (let i = Math.max(0, Math.floor(c.x - R - F.x0)); i <= Math.min(F.vx - 1, c.x + R - F.x0); i++) {
        const dx = F.x0 + i - c.x, dz = F.z0 + j - c.z; if (Math.abs(dx * q - dz * s) > c.hx + G || Math.abs(dx * s + dz * q) > c.hz + G) continue; const o = (j * F.vx + i) * 4 + 3; if (!mown.has(o)) mown.set(o, d[o]); d[o] = 0; } }
    ground.needsUpdate = true;
  };
  // Healed light: call world.heal(x, z, radius) where the players succeed. Teal spreads outward through the ground and flowers open behind it.
  const spots = []; let spot = 0;
  api.heal = (x, z, radius = 14) => { const near = spots.find((s) => Math.hypot(s.x - x, s.z - z) < 4); if (near) { near.r = Math.max(near.r, radius); near.t = Math.min(near.t, 0.5); return; } const fl = root.getObjectByName('flowers'); if (fl) fl.visible = true; spots[spot % 10] = { x, z, r: radius, t: 0, i: spot % 10 }; spot++; U.uFlash.value = Math.max(U.uFlash.value, 0.6); game.events.emit('world:heal', { x, z, radius }); };
  const grow = (dt) => { for (const s of spots) { s.t = Math.min(1, s.t + dt / (2 + s.r * 0.12)); U.uHeal.value[s.i].set(s.x, s.z, s.r * ease.out(s.t) + 0.01, s.t >= 1 ? 1 : 0.01 + s.t * s.t * 0.98); } };
  game.events.on('encounter:clear', ({ id }) => { const e = api.level.encounters.find((q) => q.id === id); if (e) api.heal(e.x, e.z, api.level.kind === 'boss' ? 40 : 10); if (api.level.kind === 'boss') game.render.setMood?.('day', 9); }); // dawn, once the god is free
  // Things too small to read from here are not drawn. Checked a few at a time, against both players.
  const far = []; let at = 0;
  function cull(all) { const n = all ? far.length : Math.min(far.length, 40), a = game.players[0].pos, b = game.players[1].pos; for (let i = 0; i < n; i++) { const m = far[at = (at + 1) % far.length], c = m.userData.mid, d = Math.min(Math.hypot(c.x - a.x, c.z - a.z), Math.hypot(c.x - b.x, c.z - b.z)) - c.w; m.visible = d < m.userData.reach + (m.visible ? 6 : 0) && (m.userData.from === undefined || d >= m.userData.from + (m.visible ? 0 : 6)); } }
  api.load = (id) => {
    api.unload(); const L = api.level = levels[id]; F = api.field = createField(L); F.sharp = game.test || seenHome; seenHome = true; F.noReflect = (o) => game.render?.noReflect?.(o) || o; const freed = L.kind === 'home' ? game.save.data.bossesDone.length : 0, water = L.water - Math.min(1.2, freed * 0.55); api.waterLevel = water; U.uWake.value = 0; spots.length = 0; spot = 0; for (const h of U.uHeal.value) h.set(0, 0, 0, 0);
    game.render?.setMood?.(L.mood, 0); env.build(root, L);
    F.level = water; ground = fieldTexture(F); mown.clear(); const ctx = { game, api, root, F, L: water === L.water ? L : { ...L, water }, U, fu: fieldUniforms(F, ground), colliders: api.colliders, live, env };
    const look = dress.look(ctx); look.normals = ctx.normals = normalTexture(F); buildTerrain(F, terrainMaterial(F, ctx.fu, look), root); dress.build(ctx); contact(F, look.normals, api.colliders); if (L.style === 'lake' || L.style === 'cliff') buildPaving(ctx);
    buildGrass(F, ctx.fu, root, look.grass ?? 1); api.setDetail(api.detail); api.water = game.render.createWater({ size: 1400, level: water, x: F.x0 + F.nx / 2, z: F.z0 + F.nz / 2, bedSize: Math.max(F.nx, F.nz), bed: (x, z) => (x < F.x0 || z < F.z0 || x > F.x0 + F.nx || z > F.z0 + F.nz ? L.water - 5 : F.ground(x, z)), ...look.water }); keep(api.water.geometry); keep(api.water.material); root.add(api.water);
    // The mirror pass only draws what reads in a reflection
    const mirror = look.mirror || /^(terrain|mountains|ruin-stone|trunks|leaves|trees|)$/; root.traverse((o) => { if (o.isMesh && o !== api.water && !mirror.test(o.name)) F.noReflect(o); if (o.name === 'caster') o.layers.set(29); }); // 29: only the shadow camera sees it
    far.length = 0; root.traverse((o) => { if (!o.userData.reach) return; if (!o.isInstancedMesh && !o.geometry.boundingSphere) o.geometry.computeBoundingSphere(); const s = (o.isInstancedMesh ? o.boundingSphere : o.geometry.boundingSphere).clone(); o.updateWorldMatrix(true, false); s.applyMatrix4(o.matrixWorld); o.userData.mid = new THREE.Vector4(s.center.x, s.center.y, s.center.z, s.radius); far.push(o); });
    root.traverse((o) => { if (o.matrixAutoUpdate && !o.userData.moves) { o.updateMatrix(); if (o.isMesh) o.matrixAutoUpdate = false; } });
  };
  api.unload = () => { ground = null; mown.clear(); for (const l of live) l.dispose?.(); live.length = 0; root.traverse((o) => { if (o.isInstancedMesh) o.dispose(); }); root.clear(); clearBin(); far.length = 0; api.colliders.length = 0; grid.clear(); loose.length = 0; seen = 0; };
  api.update = (dt) => {
    const t = game.time; U.uTime.value = t; const a = 0.64 + Math.sin(t * 0.05) * 0.5, g = 0.5 + 0.3 * Math.sin(t * 0.31) + 0.2 * Math.sin(t * 0.83 + 1); wind.x = Math.cos(a); wind.z = Math.sin(a); wind.gust = g; U.uWind.value.set(wind.x, wind.z, g, 0);
    U.uP0.value.copy(game.players[0].pos); U.uP1.value.copy(game.players[1].pos); env.update(); grow(dt); cull(); refineTextures(4); for (const l of live) l.update?.(dt, t);
  };
  return api;
}
