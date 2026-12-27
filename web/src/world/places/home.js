// The home shrine. The view to remember: a colossal broken ring standing in the lake behind the shrine, pouring water back into it.
import * as THREE from 'three';
import { PALETTE as P } from '../../core/art.js';
import { V, arc, sweep } from '../kit.js';
import { scatter } from '../scatter.js';
import { fireflies, petals, mist, birds, fish, waterfall } from '../life.js';
export const look = () => ({ mossy: 0.75, paved: 0.9, seams: 1, rings: [new THREE.Vector4(0, 0, 11.2, 1), new THREE.Vector4(0, 24, 4.6, 1), new THREE.Vector4(0, -29, 5, 1)], water: { calm: 0.9 } });
export function build(ctx) {
  const { F, K, L, B } = ctx, TAU = 6.283; ctx.gateScale = 1.05;
  // the great ring
  K.ring(6, -104, 34, { yaw: 0.16, tilt: -0.05, sink: 9, y: 0, a0: -0.55, a1: 2.35, w: 4.2, d: 4.6, solidAt: false }); K.ring(6, -104, 27, { yaw: 0.5, tilt: 0.12, sink: 7, y: 0, a0: 0.5, a1: 3.9, w: 1.7, d: 2, solidAt: false });
  { const a = 2.33, x = 6 + Math.cos(a) * 34 * Math.cos(0.16), y = -9 + Math.sin(a) * 34, z = -104 - Math.cos(a) * 34 * Math.sin(0.16), pts = []; for (let i = 0; i <= 16; i++) { const t = i / 16; pts.push(V(x - 1.6 * Math.sqrt(t) * 1.6, y + 1.4 - t * t * (y + 1.6), z + 1.5 * t)); } waterfall(ctx, pts, V(0.97, 0, 0.2), 4.6); }
  // dais: two low rings of kerb broken at the four ways in
  for (const [r, h, n] of [[11.6, 0.34, 34], [6.2, 0.2, 22]]) for (let i = 0; i < n; i++) { const a = i / n * TAU, x = Math.cos(a) * r, z = Math.sin(a) * r; if (Math.abs(x) < 2.6 || Math.abs(z) < 2.4 || K.r() < 0.1) continue; if (L.buildNodes.some((b) => Math.hypot(b.x - x, b.z - z) < 2)) continue; B.add('stone', K.block(TAU * r / n - 0.05, h + 0.4, 0.6), x, F.ground(x, z) + h / 2 - 0.14, z, -a + Math.PI / 2, 0, 0, { tint: K.R(0.86, 1.06), moss: 0.6 }); }
  // the Heart's shrine: five curved ribs grown from one plinth, holding up what is left of a machine ring
  for (const [rr, hh] of [[3.6, 0.16], [2.9, 0.32], [2.2, 0.48]]) for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; B.add('stone', arc(rr - 0.4, 0.8, hh * 2, a, a + TAU / 12 - 0.02, 3, 0.04), 0, F.ground(0, 0), 0, 0, Math.PI / 2, 0, { tint: K.R(0.9, 1.1), moss: 0.4 }); }
  for (let i = 0; i < 5; i++) { const a = Math.PI / 2 + Math.PI / 5 + i * TAU / 5, c = Math.cos(a), s = Math.sin(a), y = F.ground(0, 0), pts = [], N = 9, stop = i === 3 ? 6 : N; for (let k = 0; k <= stop; k++) { const t = k / N, r = 3.55 + Math.sin(t * 2.6) * 0.75 - t * t * 2.1; pts.push(V(c * r, y - 0.2 + t * 6.1, s * r)); } B.add('stone', sweep(pts, (t, q) => (0.44 - t * 0.2) * (1 + 0.1 * Math.cos(q * 4)), 10), 0, 0, 0, 0, 0, 0, { tint: K.R(0.92, 1.08) }); K.solid(c * 3.6, s * 3.6, 0.5); B.push(c * 3.6, y, s * 3.6, -a + Math.PI / 2); B.add('stone', K.block(1.25, 0.9, 1.25), 0, 0.3, 0); B.pop(); }
  K.ring(0, 0, 2.45, { y: F.ground(0, 0) + 5.75, sink: 0, tilt: Math.PI / 2, w: 0.36, d: 0.4, a0: 0.5, a1: 5.9, solidAt: false });
  // inner pillars mark the diagonals and carry light
  for (let i = 0; i < 4; i++) { const a = Math.PI / 4 + i * Math.PI / 2, x = Math.cos(a) * 15.2, z = Math.sin(a) * 15.2; K.column(x, z, 5.4, 0.5, i === 2 ? 1 : 0, K.R(-0.02, 0.02)); }
  for (const [x, z] of [[-7.2, 17.2], [6.4, 18.4], [-3.2, -14], [3.2, -14], [-14.5, -2.6], [14.8, -3.8], [-22, -8.4], [22, -7.4], [-8.4, 28], [8.8, 29.4], [-20, 17.4], [19.6, 13.4]]) if (L.buildNodes.every((b) => Math.hypot(b.x - x, b.z - z) > 2.2)) K.lantern(x, z, 1.12, 0);
  // old walls around the island, and arches over the west and east causeways
  K.wall(-17, 19.4, 7, 2.2, -0.75, 0.8); K.wall(20.5, 15.5, 6, 2, 0.95, 0.9); K.wall(-21.5, -15.2, 7, 2.6, 0.9, 0.7); K.wall(20.8, -16.4, 7, 2.6, -0.85, 0.8); K.fallen(12.5, 20.8, 4, 0.46, 1.9); K.ring(-24.6, 9.5, 3.4, { yaw: 1.1, tilt: 0.2, sink: 1.2 });
  for (const s of [-1, 1]) { K.column(s * 5.6, -23.6, 6, 0.55, 0, 0.01 * s); K.stele(s * 6, -31.6, 2.6, -s * 0.5); } K.cluster(-24.2, 1, 1.4); K.cluster(23.4, 12.4, 1.1); K.cluster(-9, 32.6, 1.3); K.cluster(9.4, 31.6, 0.9);
  for (let i = 0; i < 46; i++) { const a = K.r() * TAU, d = K.R(26.4, 40), x = Math.cos(a) * d, z = Math.sin(a) * d; const e = F.infoAt(x, z, 3); if (e > 0.9 && e < 9) K.rock(x, z, K.R(0.4, 1.7)); }
  ctx.lampsAlong(12);
  scatter(ctx, { species: [['gold', 4], ['willow', 2], ['oak', 2]], trees: 1.7, step: 7, ferns: 60, reeds: 110, lilies: 260, nearTo: 14, clear: [{ x: 0, z: 0, r: 17 }, { x: 0, z: 18, r: 7 }, ...L.raidPaths.flat().map((p) => ({ x: p.x, z: p.z, r: 5 })), { x: 0, z: -26, r: 7 }], farCol: P.gold.clone().lerp(P.leaf, 0.55) });
  fireflies(ctx, 200, 0.4); petals(ctx, 150, P.gold, P.gold.clone().lerp(P.danger, 0.15)); mist(ctx, 40, 0.4, 1, 170); birds(ctx, 26, 0, -40, 36); fish(ctx, [{ x: 40, z: 24, r: 5 }, { x: 28, z: 26, r: 4 }, { x: -40, z: 6, r: 6 }].filter((p) => F.ground(p.x, p.z) < -0.4));
}
