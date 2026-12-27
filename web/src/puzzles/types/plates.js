// Stand-in used until a type exists: both players hold a plate at once.
import * as THREE from 'three';
export default function plates(game, spec, root) {
  const own = [], spots = [-4, 4].map((x) => { const m = new THREE.Mesh(new THREE.CylinderGeometry(1.2, 1.3, 0.2, 24), new THREE.MeshStandardMaterial({ color: 0x334, emissive: 0x2288aa, emissiveIntensity: 0.4 })); m.position.set(x, 0.1, 0); root.add(m); own.push(m.geometry, m.material); return { m, w: root.localToWorld(new THREE.Vector3(x, 0, 0)) }; });
  const P = { solved: false, hint: 'Stand on both plates together', charge: 0, update(dt) { if (P.solved) return; const on = spots.map((s) => game.players.some((p) => !p.downed && Math.hypot(p.pos.x - s.w.x, p.pos.z - s.w.z) < 1.3)); spots.forEach((s, i) => (s.m.material.emissiveIntensity = on[i] ? 2.5 : 0.4)); P.charge = on[0] && on[1] ? P.charge + dt : 0; if (P.charge > 1) P.solved = true; }, dispose() { own.forEach((o) => o.dispose()); } }; root.updateWorldMatrix(true, false); spots.forEach((s, i) => s.w.set(i ? 4 : -4, 0, 0).applyMatrix4(root.matrixWorld)); return P;
}
