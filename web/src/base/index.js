// PLACEHOLDER, owned by job 7. One tower type, one wall, a bell that starts a night raid on the shrine.
import * as THREE from 'three';
const BUILDINGS = { bolt: { name: 'Bolt tower', cost: 20, hp: 80, range: 12, dmg: 10, rate: 0.9 }, wall: { name: 'Root wall', cost: 10, hp: 180 } };
export function create(game) {
  const root = new THREE.Group(); game.scene.add(root); let built = [], shrine = null, bell = null, queue = [];
  const api = { BUILDINGS, raidActive: false, choice: ['bolt', 'bolt'], get shrine() { return shrine; }, get built() { return built; } };
  function place(node, type, free) {
    const B = BUILDINGS[type]; if (built.some((b) => b.node.id === node.id) || (!free && game.save.data.scrap < B.cost)) return false; if (!free) game.save.data.scrap -= B.cost;
    const mesh = new THREE.Mesh(type === 'wall' ? new THREE.BoxGeometry(3, 1.6, 0.8) : new THREE.CylinderGeometry(0.5, 0.9, 3, 8), new THREE.MeshStandardMaterial({ color: type === 'wall' ? 0x6b5a34 : 0x3b5f73 })), y = game.world.heightAt(node.x, node.z); mesh.position.set(node.x, y + 1, node.z); mesh.castShadow = true; root.add(mesh);
    const e = game.entities.add({ team: 'build', kind: type, hp: B.hp, maxHp: B.hp, radius: 1 }); e.pos.set(node.x, y, node.z); const b = { node, type, mesh, e, cd: 0 }; e.onDeath = () => { root.remove(mesh); built = built.filter((q) => q !== b); game.entities.remove(e); store(); }; built.push(b); if (!free) { store(); game.events.emit('build', { type, node }); } return true;
  }
  const store = () => { game.save.data.buildings = built.map((b) => ({ node: b.node.id, type: b.type })); game.save.write(); };
  api.place = place;
  api.startRaid = () => { if (api.raidActive) return; api.raidActive = true; const n = 4 + game.save.data.raidsWon * 3; queue = Array.from({ length: n }, (_, i) => ({ at: 1 + i * 1.4, path: game.world.level.raidPaths[i % game.world.level.raidPaths.length] })); game.render.setMood('night'); game.events.emit('raid:start', { size: n }); };
  api.load = () => {
    const L = game.world.level; if (L.kind !== 'home') return; const y = game.world.heightAt(0, 0);
    const m = new THREE.Mesh(new THREE.OctahedronGeometry(1.4), new THREE.MeshStandardMaterial({ color: 0x113, emissive: 0x44ddcc, emissiveIntensity: 1.2 })); m.position.set(L.shrine.x, y + 2, L.shrine.z); root.add(m);
    shrine = game.entities.add({ team: 'build', kind: 'shrine', hp: 300, maxHp: 300, radius: 1.5, onDeath: () => { api.raidActive = false; queue = []; game.events.emit('raid:lost', {}); game.flow.restartIn = 3; } }); shrine.pos.set(L.shrine.x, y, L.shrine.z);
    bell = new THREE.Mesh(new THREE.ConeGeometry(0.6, 1, 12), new THREE.MeshStandardMaterial({ color: 0xb58a3e, metalness: 0.8, roughness: 0.3 })); bell.position.set(L.bell.x, y + 1.6, L.bell.z); root.add(bell);
    for (const n of L.buildNodes) { const r = new THREE.Mesh(new THREE.RingGeometry(1, 1.2, 24).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0x66ffee })); r.position.set(n.x, game.world.heightAt(n.x, n.z) + 0.1, n.z); root.add(r); }
    for (const s of game.save.data.buildings) { const n = L.buildNodes.find((q) => q.id === s.node); if (n && BUILDINGS[s.type]) place(n, s.type, true); }
  };
  api.unload = () => { root.clear(); built = []; shrine = bell = null; queue = []; api.raidActive = false; };
  api.update = (dt) => {
    const L = game.world.level; if (L.kind !== 'home') return;
    for (const p of game.players) { const inp = game.input.players[p.index], names = Object.keys(BUILDINGS); if (inp.next.pressed) api.choice[p.index] = names[(names.indexOf(api.choice[p.index]) + 1) % names.length]; if (inp.build.pressed) { const n = L.buildNodes.find((q) => Math.hypot(q.x - p.pos.x, q.z - p.pos.z) < 2.5); if (n) place(n, api.choice[p.index]); } if (inp.interact.pressed && game.flow.raidDue() && Math.hypot(L.bell.x - p.pos.x, L.bell.z - p.pos.z) < 2.5) api.startRaid(); }
    if (!api.raidActive) return;
    for (const q of [...queue]) { q.at -= dt; if (q.at <= 0) { queue.splice(queue.indexOf(q), 1); game.enemies.spawn('husk', q.path[0].x, q.path[0].z, { path: q.path }); } }
    for (const b of built) { const B = BUILDINGS[b.type]; if (!B.dmg) continue; b.cd -= dt; const t = b.cd <= 0 && game.entities.nearest(b.e.pos, B.range, 'enemy'); if (t) { b.cd = B.rate; game.entities.damage(t, { amount: B.dmg, source: b.e, type: 'storm' }); } }
    if (!queue.length && !game.enemies.live.length) { api.raidActive = false; game.save.data.raidsWon++; game.save.data.scrap += 30; game.save.write(); game.render.setMood('day'); game.events.emit('raid:won', {}); }
  };
  return api;
}
