// PLACEHOLDER, owned by job 5. Registry plus one puzzle: both players hold a plate at once.
import * as THREE from 'three';
const types = {
  // A puzzle type is (game, spec, root) => { solved, update(dt), hint } ; root is a Group already placed at the spec.
  plates(game, spec, root) {
    const spots = [-4, 4].map((x) => { const m = new THREE.Mesh(new THREE.CylinderGeometry(1.2, 1.3, 0.2, 24), new THREE.MeshStandardMaterial({ color: 0x334, emissive: 0x2288aa, emissiveIntensity: 0.4 })); m.position.set(x, 0.1, 0); root.add(m); return { m, x: spec.x + x, z: spec.z }; });
    const P = { solved: false, hint: 'Stand on both plates together', charge: 0, update(dt) {
      if (P.solved) return; const on = spots.map((s) => game.players.some((p) => !p.downed && Math.hypot(p.pos.x - s.x, p.pos.z - s.z) < 1.3)); spots.forEach((s, i) => (s.m.material.emissiveIntensity = on[i] ? 2.5 : 0.4));
      P.charge = on[0] && on[1] ? P.charge + dt : 0; if (P.charge > 1) P.solved = true; } }; return P;
  },
};
export function create(game) {
  let live = []; const root = new THREE.Group(); game.scene.add(root);
  return { types, get live() { return live; }, allSolved: () => live.every((p) => p.solved),
    load() { live = game.world.level.puzzles.map((spec) => { const g = new THREE.Group(); g.position.set(spec.x, game.world.heightAt(spec.x, spec.z), spec.z); g.rotation.y = spec.yaw || 0; root.add(g); const p = (types[spec.type] || types.plates)(game, spec, g); p.spec = spec; return p; }); },
    unload() { for (const p of live) p.dispose?.(); live = []; root.clear(); },
    update(dt) { for (const p of live) { const was = p.solved; p.update(dt); if (!was && p.solved) game.events.emit('puzzle:solved', { id: p.spec.id }); } } };
}
