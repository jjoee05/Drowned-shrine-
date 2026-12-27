// PLACEHOLDER, owned by job 6. A walker and a big walker standing in for the boss.
import * as THREE from 'three';
const TYPES = { husk: { hp: 40, r: 0.5, speed: 3, dmg: 12, reach: 1.7, wind: 0.6, color: 0x7a4b9e, size: 1 }, 'boss-stag': { hp: 700, r: 1.6, speed: 4, dmg: 24, reach: 3.4, wind: 0.9, color: 0xdfe9ff, size: 2.8 } };
export function create(game) {
  const live = []; let encounters = [];
  function spawn(type, x, z, opts = {}) {
    const T = TYPES[type] || TYPES.husk, mat = new THREE.MeshStandardMaterial({ color: T.color, roughness: 0.6 }), mesh = new THREE.Mesh(new THREE.ConeGeometry(0.55 * T.size, 1.8 * T.size, 7), mat); mesh.castShadow = true; game.scene.add(mesh);
    const e = game.entities.add({ team: 'enemy', kind: type, isBoss: type.startsWith('boss'), hp: T.hp, maxHp: T.hp, radius: T.r, height: 1.8 * T.size, mesh, T, cd: 1, wind: 0, stagger: 0, path: opts.path || null, leg: 0 });
    e.pos.set(x, game.world.heightAt(x, z), z); e.onDeath = () => { game.scene.remove(mesh); mesh.geometry.dispose(); mat.dispose(); live.splice(live.indexOf(e), 1); game.entities.remove(e); game.save.data.essence += e.isBoss ? 200 : 5; game.save.data.scrap += e.isBoss ? 100 : 4; };
    e.onHit = (h) => { if (h.source && h.knock && !e.isBoss) { const d = e.pos.clone().sub(h.source.pos).setY(0).normalize(); e.pos.addScaledVector(d, h.knock * 0.15); } mat.emissive.setHex(0xffffff); setTimeout(() => mat.emissive.setHex(0), 70); };
    live.push(e); if (e.isBoss) game.events.emit('boss:start', { boss: e, name: 'Vael, the Moon-Drowned Stag' }); return e;
  }
  const wave = (enc) => { for (const g of enc.waves[enc.at]) for (let i = 0; i < g.n; i++) { const a = i / g.n * 6.28; const e = spawn(g.type, enc.x + Math.cos(a) * 5 * (g.n > 1), enc.z + Math.sin(a) * 5 * (g.n > 1)); enc.alive.push(e); } };
  function update(dt) {
    for (const enc of encounters) {
      if (enc.done) continue;
      if (!enc.on) { if (game.players.some((p) => Math.hypot(p.pos.x - enc.x, p.pos.z - enc.z) < enc.r)) { enc.on = true; wave(enc); } continue; }
      if (enc.alive.every((e) => !e.alive)) { enc.alive = []; if (++enc.at < enc.waves.length) wave(enc); else { enc.done = true; game.events.emit('encounter:clear', { id: enc.id }); } }
    }
    for (const e of [...live]) {
      const ps = game.players.filter((p) => !p.downed); let t = ps.sort((a, b) => a.pos.distanceTo(e.pos) - b.pos.distanceTo(e.pos))[0];
      if (e.path) { const b = game.entities.nearest(e.pos, 4, 'build'); if (b) t = b; else if (!t || t.pos.distanceTo(e.pos) > 5) t = { pos: new THREE.Vector3(e.path[e.leg].x, 0, e.path[e.leg].z), radius: 0, way: true }; }
      if (e.stagger > 0) { e.stagger -= dt; e.wind = 0; } else if (t) {
        const dx = t.pos.x - e.pos.x, dz = t.pos.z - e.pos.z, d = Math.hypot(dx, dz) || 1; e.cd -= dt;
        if (e.wind > 0) { e.wind -= dt; if (e.wind <= 0 && d < e.T.reach + t.radius + 0.4) game.entities.damage(t, { amount: e.T.dmg, source: e, type: 'physical', knock: 3, parryable: true }); }
        else if (t.way && d < 1.5) e.leg = Math.min(e.leg + 1, e.path.length - 1);
        else if (!t.way && d < e.T.reach + t.radius) { if (e.cd <= 0) { e.wind = e.T.wind; e.cd = 1.8; } } else { e.pos.x += dx / d * e.T.speed * dt; e.pos.z += dz / d * e.T.speed * dt; game.world.collide(e.pos, e.radius); }
        e.yaw = Math.atan2(dx, dz);
      }
      e.pos.y = game.world.heightAt(e.pos.x, e.pos.z); e.mesh.position.set(e.pos.x, e.pos.y + 0.9 * e.T.size, e.pos.z); e.mesh.scale.y = e.wind > 0 ? 1.25 : 1; e.mesh.rotation.z = e.stagger > 0 ? 0.5 : 0;
    }
  }
  return { TYPES, spawn, live, update, allClear: () => encounters.every((e) => e.done),
    load() { encounters = game.world.level.encounters.map((e) => ({ ...e, at: 0, alive: [], on: false, done: false })); },
    unload() { for (const e of [...live]) game.scene.remove(e.mesh); live.length = 0; encounters = []; } };
}
