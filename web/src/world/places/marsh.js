// Lantern Marsh. The view to remember: one enormous old tree hung with hundreds of sleeping lanterns, which wake as you help the marsh.
import * as THREE from 'three';
import { PALETTE as P } from '../../core/art.js';
import { growTree, leafMaterial } from '../trees.js';
import { V } from '../kit.js';
import { scatter } from '../scatter.js';
import { fireflies, petals, mist, birds, fish } from '../life.js';
export const look = () => ({ mossy: 0.8, water: { calm: 0.8 } });
export function build(ctx) {
  const { F, K, L, root, colliders, game } = ctx, a = F.by.tree, tx = a.x + 3, tz = a.z - 11.5, ty = F.ground(tx, tz);
  // the Lantern Tree
  const T = growTree('hero', 4), leaf = leafMaterial(0.3), w = new THREE.Mesh(T.wood, game.render.material('bark', { vertexColors: true })), l = new THREE.Mesh(T.leaves, leaf.mat); l.customDepthMaterial = leaf.depth; for (const m of [w, l]) { m.position.set(tx, ty, tz); m.castShadow = m.receiveShadow = true; root.add(m); } colliders.push({ x: tx, z: tz, r: 3.4 });
  for (let i = 0; i < 9; i++) { const q = i / 9 * 6.283 + K.R(-0.2, 0.2), d = K.R(6, 9.5), pts = []; for (let s = 0; s <= 7; s++) { const t = s / 7, e = q + Math.sin(t * 5 + i) * 0.22, x = tx + Math.cos(e) * (1.6 + d * t), z = tz + Math.sin(e) * (1.6 + d * t); pts.push(V(x, F.ground(x, z) + (1 - t) * (1 - t) * 1.9 + Math.sin(t * 9 + i) * 0.12 - t * 0.4, z)); } K.root(pts, 0.62); }
  T.tips.forEach((p, i) => { if (i % 3 || p.y < 5) return; K.lamps.push({ x: tx + p.x, y: ty + p.y - K.R(1.5, 4.5), z: tz + p.z, s: K.R(0.13, 0.24), t: 0.05 + 0.9 * K.r(), high: true }); });
  // machines asleep in the water, in pairs that lean towards each other
  K.ring(-98, 20, 13, { yaw: 0.9, tilt: -0.22, sink: 6, y: -0.6 }); K.ring(64, -98, 9, { yaw: -0.6, tilt: 0.3, sink: 3.5, y: -0.5, a0: 0.3, a1: 4.4 }); K.ring(48, 146, 4.6, { yaw: -0.7, tilt: 0.16, sink: 1.8 }); K.ring(53, 141, 4.6, { yaw: -0.4, tilt: -0.2, sink: 2.4 }); K.ring(-24, 40, 3, { yaw: 0.4, tilt: -0.5, sink: 1.7, y: -0.2 }); K.ring(-104, -96, 7, { yaw: 1.2, tilt: -0.3, sink: 2.8, y: -0.4, a0: -0.3, a1: 3.8 }); K.ring(-108, -108, 7, { yaw: 1.5, tilt: 0.2, sink: 3.6, y: -0.4, a0: -0.3, a1: 3.8 });
  // the start: a pair of ruined gateposts that frame the tree and the moon
  const by = F.by, S = by.start; for (const e of [-1, 1]) { K.column(e * 7.6, S.z - 5.4, 5.6, 0.52, 0, e * 0.02); K.wall(e * 10, S.z + 1.5, 6, 2.4, Math.PI / 2 - 0.1 * e, 0.8); } K.fallen(10, S.z - 1, 3.6, 0.45, 0.5);
  const deck = (a, list) => { for (const [q, d, k, ...o] of list) K[k](a.x + Math.cos(q) * (a.r + d), a.z + Math.sin(q) * (a.r + d), ...o); };
  deck(by.meadow, [[0.3, -0.8, 'wall', 7, 2.6, 1.77, 0.8], [2.7, -1, 'column', 4.6, 0.42, 1], [-0.7, -1.2, 'column', 4.6, 0.42], [-0.35, -1.2, 'column', 4.6, 0.42, 1], [3.3, -1, 'cluster', 1.2]]);
  deck(by.reeds, [[0.6, -1.4, 'cluster', 1.3], [2.5, -1.2, 'stele', 2.4, 0.8], [2.2, -1.2, 'stele', 2.4, 0.5], [0.05, -0.8, 'wall', 5, 1.7, 1.57, 0.9]]);
  deck(by.hollow, [[-2.5, -1.4, 'column', 5, 0.45], [-2.9, -1.4, 'column', 5, 0.45], [2.9, -1.4, 'column', 5, 0.45, 1], [-1.75, -0.8, 'wall', 8, 2.6, 0.1, 0.7], [0.84, -2, 'fallen', 4.2, 0.45, 1.1], [2.3, -1.4, 'cluster', 1.1]]);
  const E = by.end; for (const e of [-1, 1]) { K.column(E.x + e * 6.9, E.z + 3.2, 5.4, 0.48); K.lantern(E.x + e * 4.6, E.z + 6.2, 1.15, 0.96); }
  for (let i = 0; i < 80; i++) { const x = F.x0 + K.r() * F.nx, z = F.z0 + K.r() * F.nz, d = F.infoAt(x, z, 3); if (d > 0.9 && d < 18) (K.r() < 0.4 ? K.cluster : K.rock)(x, z, K.R(0.5, 1.7)); }
  ctx.lampsAlong(8);
  scatter(ctx, { species: [['willow', 5], ['oak', 2.4], ['birch', 2.4], ['maple', 1.2], ['gold', 1]], trees: 1.0, wetTrees: true, ferns: 200, reeds: 260, lilies: 620, clear: [{ x: tx, z: tz, r: 13 }, ...Array.from({ length: 22 }, (_, i) => ({ x: 0.5 + i * 0.6, z: 152 - i * 8.6, r: 4 + i * 0.4 }))], farCol: P.grass.clone().lerp(P.leaf, 0.5) });
  fireflies(ctx, 240, 0.45); petals(ctx, 130, P.gold, P.grass); mist(ctx, 44, 0.42, 0.9); birds(ctx, 24, a.x, a.z, 38);
  fish(ctx, [{ x: 20, z: 0, r: 5 }, { x: -24, z: 34, r: 5 }, { x: 34, z: 116, r: 4 }, { x: -96, z: -114, r: 4 }, { x: (a.x + F.by.shadow.x) / 2, z: (a.z + F.by.shadow.z) / 2 + 5, r: 5 }].filter((p) => F.ground(p.x, p.z) < L.water - 0.3));
}
