// Lantern Marsh. The view to remember: one enormous old tree hung with hundreds of sleeping lanterns, which wake as you help the marsh.
import * as THREE from 'three';
import { PALETTE as P } from '../../core/art.js';
import { growTree, leafMaterial } from '../trees.js';
import { V } from '../kit.js';
import { scatter } from '../scatter.js';
import { fireflies, petals, mist, birds, fish } from '../life.js';
export const look = () => ({ mossy: 0.8, water: { clear: 1.5 } });
export function build(ctx) {
  const { F, K, L, B, root, colliders, game } = ctx, a = F.by.tree, tx = a.x + 3, tz = a.z - 11.5, ty = F.ground(tx, tz);
  // the Lantern Tree
  const T = growTree('hero', 4), leaf = leafMaterial(0.3), w = new THREE.Mesh(T.wood, game.render.material('bark', { vertexColors: true })), l = new THREE.Mesh(T.leaves, leaf.mat); l.customDepthMaterial = leaf.depth; for (const m of [w, l]) { m.position.set(tx, ty, tz); m.castShadow = m.receiveShadow = true; root.add(m); } colliders.push({ x: tx, z: tz, r: 3.4 });
  for (let i = 0; i < 9; i++) { const q = i / 9 * 6.283 + K.R(-0.2, 0.2), d = K.R(6, 9.5), pts = []; for (let s = 0; s <= 7; s++) { const t = s / 7, e = q + Math.sin(t * 5 + i) * 0.22, x = tx + Math.cos(e) * (1.6 + d * t), z = tz + Math.sin(e) * (1.6 + d * t); pts.push(V(x, F.ground(x, z) + (1 - t) * (1 - t) * 1.9 + Math.sin(t * 9 + i) * 0.12 - t * 0.4, z)); } K.root(pts, 0.62); }
  T.tips.forEach((p, i) => { if (i % 2 || p.y < 5) return; K.lamps.push({ x: tx + p.x, y: ty + p.y - K.R(1.5, 4.5), z: tz + p.z, s: K.R(0.13, 0.24), t: 0.05 + 0.9 * K.r(), high: true }); });
  // machines asleep in the water
  K.ring(-62, 6, 13, { yaw: 0.9, tilt: -0.22, sink: 6, y: -0.6 }); K.ring(44, -84, 9, { yaw: -0.6, tilt: 0.3, sink: 3.5, y: -0.5, a0: 0.3, a1: 4.4 }); K.ring(28, 78, 4.2, { yaw: -0.7, tilt: 0.16, sink: 1.6 }); K.ring(-4, 28, 3, { yaw: 0.4, tilt: -0.5, sink: 1.7, y: -0.2 });
  // the start: a ruined gatehouse that frames the tree
  const s = F.by.start; K.column(-7.2, 91.5, 5.2, 0.5); K.column(7.4, 91.2, 5.2, 0.5, 1); K.wall(-9.6, 98, 6, 2.4, Math.PI / 2 - 0.1, 0.8); K.wall(9.4, 99, 6, 2.1, Math.PI / 2 + 0.12, 0.9); K.fallen(9.3, 93.8, 3.6, 0.45, 0.5); K.lantern(-4.4, 91.2, 1.1, 0.02); K.lantern(4.6, 91.4, 1.1, 0.02);
  const M = F.by.meadow; K.wall(M.x + 14.4, M.z + 3, 7, 2.6, Math.PI / 2 + 0.2, 0.8); K.column(M.x - 12.5, M.z + 6.5, 4.4, 0.42, 1); K.column(M.x + 10.8, M.z - 9.4, 4.4, 0.42); K.cluster(M.x - 13.5, M.z - 2, 1.2);
  const R = F.by.reeds; K.cluster(R.x + 11.5, R.z + 7.5, 1.3); K.stele(R.x - 11.5, R.z + 8, 2.4, 0.8); K.wall(R.x + 14, R.z - 2, 5, 1.7, Math.PI / 2, 0.9);
  const H = F.by.hollow; K.column(H.x - 11, H.z - 8, 5, 0.45); K.column(H.x - 13, H.z + 3, 5, 0.45, 1); K.wall(H.x - 3, H.z - 14, 8, 2.6, 0.1, 0.7); K.fallen(H.x + 8.5, H.z + 9.5, 4.2, 0.45, 1.1); K.cluster(H.x - 9, H.z + 10, 1.1);
  const E = F.by.end; K.column(E.x - 6.8, E.z + 3.5, 5.2, 0.48); K.column(E.x + 6.9, E.z + 3, 5.2, 0.48); K.lantern(E.x - 4, E.z + 6.2, 1.15, 0.96); K.lantern(E.x + 4, E.z + 6.2, 1.15, 0.96);
  for (let i = 0; i < 46; i++) { const x = F.x0 + K.r() * F.nx, z = F.z0 + K.r() * F.nz, d = F.infoAt(x, z, 3); if (d > 0.9 && d < 18) (K.r() < 0.4 ? K.cluster : K.rock)(x, z, K.R(0.5, 1.7)); }
  ctx.lampsAlong(8);
  scatter(ctx, { species: [['willow', 5], ['oak', 3], ['gold', 2]], trees: 1.25, wetTrees: true, ferns: 130, reeds: 210, lilies: 420, clear: [{ x: tx, z: tz, r: 13 }, ...Array.from({ length: 22 }, (_, i) => ({ x: 0.5 + i * 0.45, z: 88 - i * 6, r: 5 + i * 0.28 }))], farCol: P.grass.clone().lerp(P.leaf, 0.5) });
  fireflies(ctx, 240, 0.45); petals(ctx, 130, P.gold, P.grass); mist(ctx, 44, 0.42, 0.9); birds(ctx, 24, a.x, a.z, 38);
  fish(ctx, [{ x: (R.x + a.x) / 2 + 6, z: (R.z + a.z) / 2, r: 5 }, { x: -7, z: 20, r: 5 }, { x: (a.x + F.by.shadow.x) / 2, z: (a.z + F.by.shadow.z) / 2 + 5, r: 5 }].filter((p) => F.ground(p.x, p.z) < L.water - 0.3));
}
