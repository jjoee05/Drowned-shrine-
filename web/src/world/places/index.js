// Dresses each level: shared work first (paths, gates, lamps, plants), then the place's own scenery.
import * as THREE from 'three';
import { PALETTE as P } from '../../core/art.js';
import { Batch } from '../kit.js';
import { ruins } from '../ruins.js';
import { seamMaterial, buildLamps, buildGateSkin, waking, secrets } from '../magic.js';
import { spray } from '../life.js';
import { keep } from '../shared.js';
import * as home from './home.js'; import * as marsh from './marsh.js'; import * as stair from './stair.js'; import * as hall from './hall.js'; import * as pool from './pool.js';
const PLACE = { lake: home, marsh, cliff: stair, hall, pool };
export function materials(game) { const own = { ceramic: () => new THREE.MeshStandardMaterial({ color: P.ceramic.clone().multiplyScalar(1.7), roughness: 0.42, metalness: 0, vertexColors: true }), seam: () => seamMaterial() }, c = {}; return (k) => (c[k] ||= own[k] ? keep(own[k]()) : game.render.material(k, { vertexColors: true })); }
export const dress = {
  look: (ctx) => PLACE[ctx.L.style].look(ctx),
  build(ctx) {
    const { game, F, L, root } = ctx, matFor = ctx.matFor = materials(game), B = ctx.B = new Batch(F, matFor), K = ctx.K = ruins(ctx, B);
    for (const k of F.links) { if (k.stair) K.stairs(k); if (k.boards) K.boards(k); }
    const order = progress(F, L); for (const a of F.areas) if (a.flat && L.kind === 'level') K.site(a);
    ctx.lampsAlong = (gap = 9) => { for (const k of F.links) { const len = (k.t1 - k.t0) * k.len, n = Math.max(1, Math.round(len / gap)); for (let i = 0; i <= n; i++) { const t = k.t0 + (k.t1 - k.t0) * (i + 0.3) / (n + 0.6), b = Math.sin(t * Math.PI) * k.bend, s = (i % 2 ? 1 : -1), side = s * (k.w + (k.stair ? 1.35 : 0.75)) + b, x = k.a.x + k.dx * k.len * t - k.dz * side, z = k.a.z + k.dz * k.len * t + k.dx * side; if (F.ground(x, z) < L.water + 0.05 || F.slopeAt(x, z) > 0.8 || k.w < 1.85) continue; const p = order(k.a.id) + (order(k.b.id) - order(k.a.id)) * t; K.lantern(x, z, K.R(0.92, 1.12), Math.min(0.97, Math.max(0.02, p))); } } };
    ctx.order = order; PLACE[L.style].build(ctx); const e = L.exit, g = K.gate(e.x, e.z - 1.6, 0, ctx.gateScale || 1); buildGateSkin(ctx, g); for (const s of L.secrets) K.stele(s.x + (s.x < 0 ? -1.4 : 1.4), s.z - 0.6, 1.7, s.x < 0 ? 0.9 : -0.9);
    K.end(); B.finish(root); buildLamps(K.lamps, F, root, L.kind === 'home' ? 1 : 0); spray(ctx); waking(ctx); secrets(ctx);
  },
};
// 0 at the start, 1 at the exit, by walking distance
function progress(F, L) { const d = {}, ids = F.areas.map((a) => a.id); for (const i of ids) d[i] = 1e9; const start = ids.reduce((b, i) => (Math.hypot(F.by[i].x - L.spawns[0].x, F.by[i].z - L.spawns[0].z) < Math.hypot(F.by[b].x - L.spawns[0].x, F.by[b].z - L.spawns[0].z) ? i : b)); d[start] = 0; for (let n = 0; n < ids.length; n++) for (const k of F.links) { d[k.b.id] = Math.min(d[k.b.id], d[k.a.id] + k.len); d[k.a.id] = Math.min(d[k.a.id], d[k.b.id] + k.len); } const m = d.end || d.gate || Math.max(...Object.values(d)) || 1; return (id) => Math.min(1, d[id] / m); }
