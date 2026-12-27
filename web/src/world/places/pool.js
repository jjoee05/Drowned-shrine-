// The Moon Pool. The view to remember: the cradle that once held the machine moon, broken open under the moon itself and doubled in black water.
import * as THREE from 'three';
import { PALETTE as P } from '../../core/art.js';
import { scatter } from '../scatter.js';
import { fireflies, mist, birds } from '../life.js';
export const look = () => ({ mossy: 0.3, hex: true, paved: 0, seams: 1, grass: 0, paveColor: P.stoneDark.clone().lerp(P.stone, 0.4), rings: [new THREE.Vector4(0, 0, 26, 1)], water: { calm: 0.45 } });
export function build(ctx) {
  const { F, K, L, root } = ctx, TAU = 6.283; ctx.gateScale = 1.5;
  for (let i = 0; i < 26; i++) { const a = i / 26 * TAU + K.R(-0.05, 0.05), d = 28.6 + K.R(0, 1.4), x = Math.cos(a) * d, z = Math.sin(a) * d; if (Math.abs(x) < 6 && z > 0) continue; if (Math.abs(x) < 7 && z < 0) continue; const c = K.r(); if (c < 0.5) K.stele(x, z, K.R(3, 5.6), Math.atan2(-x, -z)); else if (c < 0.75) K.column(x, z, 7, 0.7, K.r() < 0.5 ? 1 : 0, K.R(-0.05, 0.05)); else K.cluster(x, z, K.R(1, 2)); }
  for (const s of [-1, 1]) { K.lantern(s * 5.4, 29.6, 1.3, 0); for (let i = 0; i < 4; i++) K.stele(s * (5.6 + (i % 2) * 0.5), 37 + i * 7.5, 3.4 + (i % 2), -s * 1.35); K.lantern(s * 6.6, -27.4, 1.4, 0.9); K.column(s * 7.5, -29.6, 9, 0.8); }
  K.ring(0, -92, 38, { yaw: 0.1, tilt: -0.06, sink: 5, y: 0, a0: -0.25, a1: 2.5, w: 4.5, d: 5, solidAt: false }); K.ring(0, -92, 30, { yaw: -0.25, tilt: 0.1, sink: 5, y: 0, a0: 0.9, a1: 4.4, w: 2, d: 2.2, solidAt: false });
  for (let i = 0; i < 40; i++) { const a = K.r() * TAU, d = K.R(32, 52); if (Math.abs(Math.cos(a) * d) > 7) K.rock(Math.cos(a) * d, Math.sin(a) * d, K.R(0.6, 2.6)); }
  scatter(ctx, { species: [['dead', 5], ['pine', 3]], trees: 1.5, step: 6.5, ferns: 50, reeds: 0, clear: [{ x: 0, z: -70, r: 14 }], farCol: P.leaf.clone().multiplyScalar(0.7) });
  fireflies(ctx, 180, 0.8); mist(ctx, 40, 0.34, 0.5, 110);
}
