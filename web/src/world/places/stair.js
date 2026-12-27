// The Sunken Stair. The view to remember: the whole climb seen from its foot, with water falling past every terrace to a lit gate at the top.
import { PALETTE as P } from '../../core/art.js';
import { V } from '../kit.js';
import { scatter } from '../scatter.js';
import { fireflies, petals, mist, birds, waterfall } from '../life.js';
export const look = () => ({ mirror: /^(mountains)$/, slabs: true, mossy: 1, paved: 1, rock: P.stone, water: { calm: 1.2 } });
export function build(ctx) {
  const { F, K, L } = ctx, TAU = 6.283; ctx.gateScale = 1.35;
  // falls: look around each terrace for a wall of rock above it or a drop below it, and drape water over the real ground
  for (const a of F.areas) {
    if (a.id[0] === 's' && a.r < 6) continue; const hits = []; for (let i = 0; i < 28; i++) { const q = i / 28 * TAU, c = Math.cos(q), s = Math.sin(q); if (F.links.some((k) => (k.a === a || k.b === a) && F.onLink(k, a.x + c * (a.r + 4), a.z + s * (a.r + 4)).side < k.w + 5)) continue; const near = F.ground(a.x + c * (a.r + 0.6), a.z + s * (a.r + 0.6)), out = F.ground(a.x + c * (a.r + 13), a.z + s * (a.r + 13)); if (F.infoAt(a.x + c * (a.r + 9), a.z + s * (a.r + 9), 3) < 6) continue; hits.push({ c, s, q, dy: out - near }); }
    hits.sort((p, q) => Math.abs(q.dy) - Math.abs(p.dy)); const used = []; for (const h of hits) { if (used.length > 2 || Math.abs(h.dy) < 6.5) break; if (used.some((u) => Math.cos(u.q - h.q) > 0.4)) continue; used.push(h); const up = h.dy > 0, pts = [], n = 30; let last = null; for (let i = 0; i <= n; i++) { const d = up ? 19 - i / n * 17.4 : 0.2 + i / n * 11, x = a.x + h.c * (a.r + d), z = a.z + h.s * (a.r + d); let y = F.ground(x, z) + 0.28; if (last !== null) y = Math.min(y, last); last = y; if (y < L.water) { pts.push(V(x, L.water + 0.1, z)); break; } pts.push(V(x + h.c * -0.25, y, z + h.s * -0.25)); } waterfall(ctx, pts, V(-h.s, 0, h.c), K.R(3, 5)); const f = pts[pts.length - 1]; if (up) for (let i = -2; i <= 2; i++) K.rock(f.x - h.s * i * 1.1, f.z + h.c * i * 1.1, K.R(0.5, 0.95), true); }
  }
  // terraces
  const deco = (a, list) => { for (const [q, k, ...o] of list) { const x = a.x + Math.cos(q) * (a.r - 1.6), z = a.z + Math.sin(q) * (a.r - 1.6); if (F.links.some((l) => F.onLink(l, x, z).side < l.w + 1.6)) continue; K[k](x, z, ...o); } };
  for (const id of ['court', 'falls', 'ledge', 'crown']) deco(F.by[id], [[0.4, 'column', 5.5, 0.5], [1.2, 'column', 5.5, 0.5, 1], [2.1, 'stele', 2.6, 1], [2.9, 'column', 5.5, 0.5], [3.7, 'cluster', 1.2], [4.6, 'column', 5.5, 0.5, 1], [5.5, 'column', 5.5, 0.5], [0.85, 'lantern', 1.1, ctx.order(id)], [3.3, 'lantern', 1.1, ctx.order(id)]]);
  const S = F.by.start; for (const e of [-1, 1]) K.column(e * 6.7, S.z - 6.6, 6, 0.55); K.wall(-9.2, S.z + 4, 6, 2.6, 1.4, 0.8); K.wall(9.2, S.z + 4, 6, 2.2, 1.74, 0.8);
  K.ring(-20, 112, 8, { yaw: 0.7, tilt: -0.2, sink: 3.2, y: -1 }); K.ring(38, -88, 11, { yaw: -0.5, tilt: 0.15, sink: 2, y: 15, a0: 0.2, a1: 4.8, solidAt: false }); K.ring(-78, 18, 11, { yaw: 0.9, tilt: 0.1, sink: 4, y: 3, a0: -0.4, a1: 3.4, solidAt: false });
  const E = F.by.end; for (const s of [-1, 1]) { K.column(E.x + s * 6.3, E.z + 4.5, 7, 0.6); K.lantern(E.x + s * 4.4, E.z + 6.4, 1.2, 0.96); }
  for (let i = 0; i < 110; i++) { const x = F.x0 + K.r() * F.nx, z = F.z0 + K.r() * F.nz, d = F.infoAt(x, z, 3); if (d > 0.8 && d < 16 && F.slopeAt(x, z) < 1.4) (K.r() < 0.35 ? K.cluster : K.rock)(x, z, K.R(0.5, 2)); }
  ctx.lampsAlong(8);
  scatter(ctx, { species: [['pine', 4], ['birch', 2], ['gold', 1.2], ['maple', 1], ['oak', 1]], trees: 1.35, step: 6.5, nearTo: 7, ferns: 260, reeds: 20, maxSlope: 1.0, farCol: P.leaf });
  fireflies(ctx, 120, 0.35); petals(ctx, 120, P.grass, P.gold); mist(ctx, 40, 0.45, 2.5, 150); birds(ctx, 30, 0, -20, 48);
}
