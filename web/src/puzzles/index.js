// Puzzles (job 5). A type is (game, spec, root) => { solved, hint, update(dt), solve(run, put), floorAt?, dispose? }. See README.md.
import * as THREE from 'three';
import shadow from './types/shadow.js';
import plates from './types/plates.js';
const types = { plates, shadow };
export function create(game) {
  let live = []; const root = new THREE.Group(); root.name = 'puzzles'; game.scene.add(root);
  return {
    types, get live() { return live; }, allSolved: () => live.every((p) => p.solved),
    // World height of anything puzzles let you stand on here, or null.
    floorAt(x, z) { let best = null; for (const p of live) { if (!p.floorAt) continue; const s = p.spec, dx = x - s.x, dz = z - s.z; if (dx * dx + dz * dz > 225) continue; const c = Math.cos(s.yaw || 0), k = Math.sin(s.yaw || 0), h = p.floorAt(dx * c - dz * k, dx * k + dz * c); if (h != null) { const y = p.base + h; if (best == null || y > best) best = y; } } return best; },
    load() { live = game.world.level.puzzles.map((spec) => { const g = new THREE.Group(); g.position.set(spec.x, game.world.heightAt(spec.x, spec.z), spec.z); g.rotation.y = spec.yaw || 0; root.add(g); const p = (types[spec.type] || types.plates)(game, spec, g); p.spec = spec; p.base = g.position.y; p.group = g; return p; }); },
    unload() { for (const p of live) p.dispose?.(); live = []; root.clear(); },
    // Puzzles far from both players rest and are not drawn.
    update(dt) { for (const p of live) { const near = game.players.some((q) => Math.hypot(q.pos.x - p.spec.x, q.pos.z - p.spec.z) < 75); p.group.visible = near; if (!near) continue; const was = p.solved; p.update(dt); if (!was && p.solved) game.events.emit('puzzle:solved', { id: p.spec.id }); } },
  };
}
