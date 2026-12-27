// The standing mirror at home, where the two get dressed. Three draw calls, home only.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { PALETTE as C } from '../../core/art.js';
export const SPOT = { x: 13.3, z: 8.4, r: 3.7 };
export function createMirror(game) {
  const root = new THREE.Group(), shapes = []; root.name = 'mirror'; let glass;
  const keep = (g) => { shapes.push(g); return g; }, R = game.render, at = (g, x, y, z, rx = 0, ry = 0, rz = 0) => g.rotateX(rx).rotateY(ry).rotateZ(rz).translate(x, y, z), plain = (g) => (g.index ? g.toNonIndexed() : g);
  const merge = (list) => keep(mergeGeometries(list.map(plain))), oval = (r, y, tube, z) => { const g = new THREE.TorusGeometry(r, tube, 10, 56); g.scale(0.72, 1.18, 1); return g.translate(0, y, z); };
  const metal = [oval(0.86, 1.36, 0.062, 0), oval(0.77, 1.36, 0.022, 0.045), oval(0.98, 1.36, 0.02, -0.01)];
  for (let i = 0; i < 18; i++) { const a = i / 18 * Math.PI * 2; metal.push(at(new THREE.OctahedronGeometry(i % 3 ? 0.036 : 0.062), Math.sin(a) * 0.92 * 0.72, 1.36 + Math.cos(a) * 0.92 * 1.18, 0.012)); }
  metal.push(at(new THREE.TorusGeometry(0.19, 0.03, 8, 28, Math.PI * 1.35), 0, 2.62, 0, 0, 0, -Math.PI * 0.18 + Math.PI)); for (const s of [1, -1]) metal.push(at(new THREE.SphereGeometry(0.07, 12, 10), s * 0.78, 2.26, -0.02));
  const wood = []; for (const s of [1, -1]) { wood.push(new THREE.LatheGeometry([[0.001, 0], [0.09, 0], [0.095, 0.08], [0.06, 0.16], [0.05, 0.9], [0.07, 1.0], [0.05, 1.1], [0.044, 1.9], [0.066, 2.02], [0.04, 2.16], [0.001, 2.2]].map(([x, y]) => new THREE.Vector2(x, y)), 12).translate(s * 0.78, 0.05, -0.02)); for (const q of [1, -1]) wood.push(at(new THREE.CapsuleGeometry(0.055, 0.6, 4, 8), s * 0.78, 0.12, q * 0.26, Math.PI / 2 + q * 0.18)); }
  wood.push(at(new THREE.CapsuleGeometry(0.045, 1.5, 4, 8), 0, 0.24, -0.02, 0, 0, Math.PI / 2));
  const add = (geo, mat) => { const m = new THREE.Mesh(geo, mat); m.castShadow = m.receiveShadow = true; root.add(m); return m; };
  add(merge(metal), R.material('brass')); add(merge(wood), R.material('wood'));
  const pane = keep(new THREE.CircleGeometry(0.82, 48)); pane.scale(0.72, 1.18, 1); pane.translate(0, 1.36, 0.01);
  const mat = new THREE.MeshStandardMaterial({ color: C.moon, metalness: 1, roughness: 0.09, envMapIntensity: 1.5, emissive: C.safe, emissiveIntensity: 0.05 }); glass = add(pane, mat); glass.castShadow = false;
  return { root, near: (p) => game.flow?.state === 'home' && !game.base?.raidActive && !p.downed && Math.hypot(p.pos.x - SPOT.x, p.pos.z - SPOT.z) < SPOT.r,
    place() { const W = game.world, on = W.level?.kind === 'home'; root.visible = on; if (!on) { root.removeFromParent(); return; } root.position.set(SPOT.x, W.heightAt(SPOT.x, SPOT.z), SPOT.z); root.rotation.y = Math.atan2(-SPOT.x, -SPOT.z); game.scene.add(root); if (!W.colliders.some((c) => c.mirror)) W.colliders.push({ x: SPOT.x, z: SPOT.z, r: 0.75, mirror: true, low: true }); },
    update(busy) { const k = busy ? 0.34 : 0.05 + 0.03 * Math.sin(game.time * 1.4); mat.emissiveIntensity += (k - mat.emissiveIntensity) * 0.06; }, dispose() { shapes.forEach((g) => g.dispose()); mat.dispose(); } };
}
