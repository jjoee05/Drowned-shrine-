// Echoes: what happens between the fights, so no long walk is empty. Two or three plain words from one traveller to the other, or
// people of light on the road ahead who fade before you reach them. Each happens once, never near an enemy, a puzzle or another line.
import * as THREE from 'three';
import { MAGIC } from '../core/art.js';
import { ECHOES } from './data.js';
import { buildSight } from './figures.js';
const LINE = 3.1, WALK = 9, REST = 7; // seconds
export function createEchoes(game, { show, stones, save, free }) {
  const root = new THREE.Group(); root.name = 'echoes'; game.scene.add(root); const ghost = stones.ghost, u = ghost.uniforms; let list = [], now = null, calm = 0;
  const flat = (p, q) => Math.hypot(p.pos.x - q.x, p.pos.z - q.z), foe = (r) => { for (const e of game.enemies.live) if (e.alive) for (const p of game.players) if (flat(p, e.pos) < r) return true; return false; };
  function build(e, F, k) { // stand them on the road, facing the way it goes, every step on the ground
    const a = F.along(k, e.t), b = F.along(k, Math.min(1, e.t + 0.03)), yaw = Math.atan2(b.x - a.x, b.z - a.z), s = Math.sin(yaw), c = Math.cos(yaw), h = (x, z) => Math.max(game.world.heightAt(x, z), game.world.waterLevel - 0.05), g = buildSight(e.sight).scale(1.3, 1.3, 1.3), p = g.attributes.position, d = g.attributes.aDrift, y0 = h(a.x, a.z), at = (x, z) => h(a.x + x * c + z * s, a.z - x * s + z * c) - y0;
    for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getZ(i), y = at(x, z), dx = d.getX(i), dz = d.getZ(i); p.setY(i, p.getY(i) + y); if (dx || dz) d.setY(i, at(x + dx, z + dz) - y); } g.computeBoundingSphere(); g.boundingSphere.radius += 12;
    e.mesh = [ghost.depth, ghost.light].map((m, i) => { const o = new THREE.Mesh(g, m); o.name = 'fx-memory'; o.position.set(a.x, y0, a.z); o.rotation.y = yaw; o.renderOrder = 6 + i; o.visible = false; game.render.noReflect?.(o); root.add(o); return o; }); e.x = a.x + s * 2; e.z = a.z + c * 2;
  }
  function end() { if (now?.mesh) { for (const o of now.mesh) o.visible = false; u.uK.value = 0; } now = null; calm = 0; }
  return {
    get list() { return list; }, get playing() { return now?.id || null; }, stop() { if (now?.say) show.hush(); end(); },
    load(id) {
      this.unload(); const F = game.world.field; if (!F?.along || game.test) return; for (const d of ECHOES[id] || []) { if (save().seen[d.id] || (d.say && free())) continue; const [a, b] = d.link.split('-'); let k = F.links.find((l) => l.key === d.link), t = d.t; if (!k) { k = F.links.find((l) => l.key === `${b}-${a}`); t = 1 - t; } if (!k) { console.warn('story: no path', d.link); continue; } const e = { ...d, t }; if (d.sight) build(e, F, k); else Object.assign(e, F.along(k, t)); list.push(e); }
    },
    unload() { end(); for (const e of list) e.mesh?.[0].geometry.dispose(); root.clear(); list = []; },
    update(dt, busy) {
      const P = game.players; if (now) {
        const e = now; e.age += dt; if (foe(15) || busy || P.some((p) => p.downed)) { this.stop(); return; }
        if (e.say) { const k = Math.floor(e.age / LINE); if (k !== e.k && k < e.say.length) { e.k = k; const [i, text] = e.say[k], id = P[i].classId; show.tell({ who: id[0].toUpperCase() + id.slice(1), text, seconds: LINE - 0.1, color: '#' + MAGIC[id].edge.getHexString() }); } if (k >= e.say.length) end(); return; }
        const q = Math.min(1, e.age / WALK); let near = 99; for (const p of P) near = Math.min(near, flat(p, e)); if (near < 3 && e.age > 1.5) e.out = Math.max(e.out, WALK - 1.4 - e.age); const age = e.age + e.out; u.uT.value = game.time; u.uWalk.value = q; u.uG.value = game.world.level.mood === 'cave' ? 0.7 : game.world.level.mood === 'boss' ? 1 : 1.7; u.uK.value = Math.min(1, e.age / 1.4) * Math.min(1, Math.max(0, (WALK - age) / 1.4)); if (age >= WALK) end(); return;
      }
      if (!list.length || busy || stones.playing || stones.asking || show.busy || P.some((p) => p.downed)) { calm = Math.min(calm, REST - 2); return; }
      for (const e of list) {
        if (e.done) continue; const a = flat(P[0], e), b = flat(P[1], e), reach = e.sight ? 15 : 9; if (Math.min(a, b) > reach || Math.max(a, b) > reach + 20) continue; if (foe(26)) { calm = 0; return; } if (calm < REST) break;
        if (game.puzzles.live.some((q) => !q.solved && P.some((p) => flat(p, q.spec) < 13))) return; e.done = true; save().seen[e.id] = 1; now = e; e.age = 0; e.k = -1; e.out = 0; if (e.mesh) for (const o of e.mesh) o.visible = true; game.events.emit('story:echo', { id: e.id, kind: e.sight ? 'sight' : 'talk', x: e.x, z: e.z }); return;
      }
      calm += dt;
    },
  };
}
