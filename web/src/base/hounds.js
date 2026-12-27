// Spirit hounds from the kennels. They are light, not flesh: raiders cannot hurt them. Two draw calls for the whole pack.
import * as THREE from 'three';
import { damp } from '../core/art.js';
import { bake } from './kit.js';
import { hound } from './models.js';
import { instanced } from './pools.js';
const MAX = 18, M = new THREE.Matrix4(), L = new THREE.Matrix4(), W = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(0, 0, 0, 'YXZ'), P = new THREE.Vector3(), S = new THREE.Vector3(), LEGS = [[0.1, 0.76, 0.36, 0], [-0.1, 0.76, 0.36, 2.6], [0.085, 0.78, -0.46, 3.4], [-0.085, 0.78, -0.46, 0.8]];
export function createHounds(game, base) {
  const pack = []; let body = null, leg = null; const fx = () => game.combat.fx;
  function ready() { if (body) return; const h = hound(); body = instanced(bake(h.body, { shade: 0 }), base.surfaces, MAX, base.root, false); leg = instanced(bake(h.leg, { shade: 0 }), base.surfaces, MAX * 4, base.root, false); }
  const hide = (h) => { body.hide(h.slot); for (let i = 0; i < 4; i++) leg.hide(h.slot * 4 + i); };
  function call(b, k) { ready(); const used = new Set(pack.map((h) => h.slot)); let slot = 0; while (used.has(slot)) slot++; if (slot >= MAX) return; const a = b.yaw + (k - 1) * 0.5; pack.push({ b, slot, k, x: b.at.x + Math.sin(a) * 1.8, z: b.at.z + Math.cos(a) * 1.8, y: b.at.y, yaw: a, foe: null, cd: 0.6, run: 0, step: 0, size: 0, leap: 0, think: 0 }); }
  function hunt(h, T) { let best = null, d = 1e9; for (const e of game.enemies.live) { if (!e.alive || Math.hypot(e.pos.x - h.b.at.x, e.pos.z - h.b.at.z) > T.range) continue; const q = Math.hypot(e.pos.x - h.x, e.pos.z - h.z) + Math.hypot(e.pos.x, e.pos.z) * 0.3 + pack.reduce((s, o) => s + (o !== h && o.foe === e ? 5 : 0), 0); if (q < d) { d = q; best = e; } } h.foe = best; }
  return {
    pack, drop(b) { for (let i = pack.length - 1; i >= 0; i--) if (pack[i].b === b) { hide(pack[i]); pack.splice(i, 1); } },
    update(dt, power) {
      for (const b of base.buildings.built) if (b.type === 'kennel' && b.ready && !b.ruined) { const want = base.buildings.tierOf(b).hounds; let have = 0; for (const h of pack) if (h.b === b) have++; if (have < want) call(b, have); }
      const skin = body && base.surfaces.get('ghost').uniforms; if (skin) skin.t.value = game.time;
      for (const h of pack) {
        const T = base.buildings.tierOf(h.b); h.size = damp(h.size, power > 0.5 ? 1 : 0, 4, dt); h.cd -= dt; h.think -= dt; if (h.think <= 0 || (h.foe && !h.foe.alive)) { h.think = 0.5; h.foe = null; if (base.raid.active) hunt(h, T); }
        const a = h.b.yaw + (h.k - (T.hounds - 1) / 2) * 0.55 + Math.sin(game.time * 0.2 + h.k) * 0.5, tx = h.foe ? h.foe.pos.x : h.b.at.x + Math.sin(a) * 2.6, tz = h.foe ? h.foe.pos.z : h.b.at.z + Math.cos(a) * 2.6, dx = tx - h.x, dz = tz - h.z, d = Math.hypot(dx, dz), stop = h.foe ? h.foe.radius + 1.1 : 0.4, go = d > stop && power > 0.5 ? (h.foe ? 9.5 : 2.2) : 0; h.run = damp(h.run, go, 7, dt);
        if (d > 0.3) { let q = Math.atan2(dx, dz) - h.yaw; q = Math.atan2(Math.sin(q), Math.cos(q)); h.yaw += q * (1 - Math.exp(-9 * dt)); } if (d > stop) { h.x += dx / d * Math.min(h.run * dt, d - stop); h.z += dz / d * Math.min(h.run * dt, d - stop); }
        if (h.foe && d < stop + 0.5 && h.cd <= 0) { h.cd = T.rate; h.leap = 1; P.set(h.foe.pos.x, h.foe.pos.y + h.foe.height * 0.5, h.foe.pos.z); fx().slash(P, h.yaw, { color: 'bonesinger', radius: 1.3, arc: 1.6, tilt: 0.7 }); fx().burst('spirit', P, { count: 0.5 }); game.entities.damage(h.foe, { amount: T.dmg * base.relics.mod('defence'), source: h.b.e, type: 'spirit', knock: 0, parryable: false }); }
        h.leap = Math.max(0, h.leap - dt * 2.6); h.step += dt * (h.run * 1.9 + 1.2); h.y = damp(h.y, game.world.heightAt(h.x, h.z), 14, dt); const gait = Math.min(1, h.run / 5), hop = Math.sin(h.leap * Math.PI) * 0.55 + Math.abs(Math.sin(h.step)) * 0.12 * gait + Math.sin(game.time * 2 + h.slot) * 0.015;
        E.set(-Math.sin(h.leap * Math.PI) * 0.35 + Math.sin(h.step) * 0.09 * gait, h.yaw, 0); M.compose(P.set(h.x, h.y + hop, h.z), Q.setFromEuler(E), S.setScalar(Math.max(0.001, h.size))); body.set(h.slot, M);
        for (let i = 0; i < 4; i++) { const q = LEGS[i]; E.set(Math.sin(h.step + q[3]) * (0.12 + 0.75 * gait), 0, 0); L.compose(P.set(q[0], q[1], q[2]), Q.setFromEuler(E), S.setScalar(1)); leg.set(h.slot * 4 + i, W.multiplyMatrices(M, L)); }
        if (h.run > 4 && (h.puff = (h.puff || 0) - dt) < 0) { h.puff = 0.09; fx().burst('aura', P.set(h.x, h.y + 0.7, h.z), { color: 'bonesinger' }); }
      }
    },
    unload() { body?.dispose(); leg?.dispose(); body = leg = null; pack.length = 0; },
  };
}
