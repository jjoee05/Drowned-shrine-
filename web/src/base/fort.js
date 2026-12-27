// Where the walls and the courtyard stand. The wall follows the shore, opens at every road, and rises one stage for each night survived.
import * as THREE from 'three';
import { ease, rng } from '../core/art.js';
import { bake } from './kit.js';
import * as Y from './yard.js';
const R = 24.9, TAU = Math.PI * 2, UP = new THREE.Vector3(0, 1, 0), M = new THREE.Matrix4(), M2 = new THREE.Matrix4(), Q = new THREE.Quaternion(), V = new THREE.Vector3(), S = new THREE.Vector3(1, 1, 1), turn = (a) => Math.atan2(Math.sin(a), Math.cos(a));
export function createFort(game, base) {
  let parts = [], solid = [], spots = [], rising = null, smoke = [], tick = 0; const D = () => game.save.data, level = () => Math.min(3, D().raidsWon | 0), h = (x, z) => game.world.heightAt(x, z);
  const free = (h0) => { for (const k in h0) h0[k].dispose(); };
  function put(pieces, x, z, yaw, dy = 0, owner = 0, y = h(x, z)) { const b = bake(pieces, { whole: true }); const at = base.batch.add(b, M.compose(V.set(x, y + dy, z), Q.setFromAxisAngle(UP, yaw), S), owner); free(b); return at; }
  const wallAt = (a) => ({ x: Math.sin(a) * R, z: Math.cos(a) * R });
  const near = (x, z, a, b) => { const dx = b.x - a.x, dz = b.z - a.z, t = Math.max(0, Math.min(1, ((x - a.x) * dx + (z - a.z) * dz) / (dx * dx + dz * dz || 1))); return Math.hypot(a.x + dx * t - x, a.z + dz * t - z); };
  // How open the ground must stay here: roads, raid routes, building rings.
  function blocked(L, x, z, margin) { const G = game.world.groundInfo?.(x, z); if (G && G.path > 0.45) return true; for (const n of L.buildNodes) if (Math.hypot(n.x - x, n.z - z) < 2.1 + margin) return true; for (const p of base.raid.roads()) for (let i = 1; i < p.length; i++) if (near(x, z, p[i - 1], p[i]) < 2.2 + margin) return true; return false; }
  const gates = []; // { a: angle, lo, hi } half-widths in radians either side
  function plan(L) {
    gates.length = 0; const n = 480, open = []; for (let i = 0; i < n; i++) { const p = wallAt(i / n * TAU); open.push(blocked(L, p.x, p.z, 0.6) || Math.hypot(p.x - L.exit.x, p.z - L.exit.z) < 7.6); }
    // Runs of open wall become gates; slivers of wall between two gates are left out.
    const runs = []; let s = open.indexOf(false); if (s < 0) return []; let from = null; for (let k = 0; k <= n; k++) { const i = (s + k) % n, o = k < n && !open[i]; if (o && from === null) from = s + k; if (!o && from !== null) { const to = s + k; if ((to - from) / n * TAU * R > 2.4) runs.push([from / n * TAU, to / n * TAU]); from = null; } } return runs;
  }
  function stretches(L, lv, make) { const runs = plan(L); let seed = 1; const out = []; runs.forEach(([a, b], r) => { const n = Math.max(1, Math.round((b - a) * R / 3.1)), w = (b - a) * R / n; for (let i = 0; i < n; i++) { const m = a + (b - a) * (i + 0.5) / n; out.push({ kind: 'wall', a: m, w: w + 0.05, seed: seed++ }); if (i) out.push({ kind: 'pier', a: a + (b - a) * i / n, seed: seed++ }); } out.push({ kind: 'end', a, side: -1, seed: seed++, r }, { kind: 'end', a: b, side: 1, seed: seed++, r }); }); return out; }
  const COLOUR = ['bannerA', 'bannerB'];
  function shape(q, lv) { if (q.kind === 'wall') return Y.stretch(lv, q.w, q.seed, q.seed % 3 === 0 ? COLOUR[q.seed % 2] : null); if (q.kind === 'pier') return Y.pier(lv, q.seed); return q.tower ? Y.tower(lv, q.seed, COLOUR[q.seed % 2]) : Y.pier(Math.min(3, lv + 1), q.seed); }
  let sections = [];
  function raise(lv, owned, some = sections) { return some.map((q) => { const p = wallAt(q.a), o = owned || q.tower ? base.batch.owner() : 0, y = Math.max(h(p.x, p.z), h(p.x * 0.97, p.z * 0.97) - 0.25); if (owned) base.batch.hide(o); return { q, o, y, p, h: place(q, lv, p, o, y) }; }); }
  // The next stage is shaped piece by piece during the raid, so dawn has nothing left to compute.
  const ready = new Map(); let nextUp = 0;
  function place(q, lv, p, o, y) { const b = ready.get(q) || bake(shape(q, lv), { whole: !!q.tower }), at = base.batch.add(b, M.compose(V.set(p.x, y - 0.04, p.z), Q.setFromAxisAngle(UP, q.a), S), o); free(b); ready.delete(q); return at; }
  // Finds level, open ground for something r metres across, as near as possible to where it is wanted.
  function site(L, x0, z0, r) { for (let i = 0; i < 260; i++) { const a = i * 2.4, d = Math.sqrt(i) * 0.62, x = x0 + Math.cos(a) * d, z = z0 + Math.sin(a) * d; if (Math.hypot(x, z) + r > R - 1.1 || Math.hypot(x, z) < 8.5 + r) continue; let ok = !blocked(L, x, z, r + 0.5) && Math.hypot(x - L.bell.x, z - L.bell.z) > r + 3.4 && !L.spawns.some((q) => Math.hypot(q.x - x, q.z - z) < r + 3.5) && !spots.some((q) => Math.hypot(q.x - x, q.z - z) < q.r + r + 0.9); const y = h(x, z); for (let k = 0; ok && k < 8; k++) { const u = x + Math.cos(k * 0.785) * r, w = z + Math.sin(k * 0.785) * r, G = game.world.groundInfo?.(u, w); if (Math.abs(h(u, w) - y) > 0.42 || (G && G.path > 0.6)) ok = false; } if (ok) for (const c of game.world.colliders) if (!c.off && Math.hypot(c.x - x, c.z - z) < r + (c.r || Math.max(c.hx, c.hz) * 0.8) + 0.25) { ok = false; break; } if (ok) return { x, z, r }; } return null; }
  const block = (x, z, hx, hz, yaw, top) => { const c = { x, z, hx, hz, yaw, top: h(x, z) + top }; game.world.colliders.push(c); solid.push(c); }, round = (x, z, r, top) => { const c = { x, z, r, top: h(x, z) + top }; game.world.colliders.push(c); solid.push(c); };
  function stand(L, want, r, make, hold, face) { const s = site(L, want[0], want[1], r); if (!s) return null; spots.push(s); const yaw = s.yaw = face ?? Math.atan2(-s.x, -s.z); put(make, s.x, s.z, yaw, -0.03); hold?.(s, yaw); return { ...s, yaw }; }
  return {
    get level() { return level(); }, floors: () => spots.slice(0, 2).map((s, i) => ({ x: s.x, z: s.z, hx: i ? 2 : 3.2, hz: i ? 1.6 : 2.9, yaw: s.yaw || 0 })), spots, get sites() { return spots.length; },
    // Anything placed later (the straw knight, flowers) can ask whether a spot is taken.
    taken: (x, z, r = 1) => spots.some((q) => Math.hypot(q.x - x, q.z - z) < q.r + r) || Math.abs(Math.hypot(x, z) - R) < 1.2,
    load(L) {
      parts = []; spots.length = 0; solid = []; rising = null; smoke = []; if (!game.world.groundInfo) return; const lv = level(); sections = stretches(L, lv);
      // A tower guards each side of the three raid gates; smaller openings get a plain pier.
      const roads = base.raid.roads().slice(0, 3).map((p) => { let best = 0, d = 1e9; for (let i = 1; i < p.length; i++) for (let k = 0; k < 20; k++) { const x = p[i - 1].x + (p[i].x - p[i - 1].x) * k / 20, z = p[i - 1].z + (p[i].z - p[i - 1].z) * k / 20, e = Math.abs(Math.hypot(x, z) - R); if (e < d) { d = e; best = Math.atan2(x, z); } } return best; });
      for (const a of roads) for (const side of [-1, 1]) { let best = null, d = 0.72; for (const q of sections) if (q.kind === 'end' && q.side === side) { const e = turn(q.a - a) * (side < 0 ? 1 : -1); if (e > 0 && e < d) { d = e; best = q; } } if (best) best.tower = true; }
      parts = raise(lv, false); for (const s of parts) { const { q, p } = s; if (q.kind === 'wall') block(p.x, p.z, q.w / 2, 0.7, q.a, 2.6); else if (q.tower) round(p.x, p.z, 1.55, 5); else if (q.kind === 'end') round(p.x, p.z, 0.62, 3); }
      { const e = roads[1], p = { x: Math.sin(e) * (R + 0.6), z: Math.cos(e) * (R + 0.6) }; put(Y.arch(2.55), p.x, p.z, e, 0); for (const s of [-1, 1]) round(p.x + Math.cos(e) * 2.55 * s, p.z - Math.sin(e) * 2.55 * s, 0.5, 4); }
      const [A, B] = COLOUR; const hall = stand(L, [-12.5, -17], 3.7, Y.hall(), (s, yaw) => block(s.x, s.z, 3.35, 2.4, yaw, 4.5)); if (hall) smoke.push({ x: hall.x - Math.cos(hall.yaw) * 2.3 - Math.sin(hall.yaw) * 2.35, y: h(hall.x, hall.z) + 4.7, z: hall.z + Math.sin(hall.yaw) * 2.3 - Math.cos(hall.yaw) * 2.35, kind: 'dust', t: 0 });
      const forge = stand(L, [13, -17], 2.6, Y.forge(), (s, yaw) => { const c = Math.cos(yaw), n = Math.sin(yaw); block(s.x - c * 1.05 - n * 0.9, s.z + n * 1.05 - c * 0.9, 0.75, 0.6, yaw, 3); round(s.x + c * 0.5 + n * 0.35, s.z - n * 0.5 + c * 0.35, 0.42, 1); for (const t of [-1, 1]) round(s.x + c * 2 * t + n * 1.5, s.z - n * 2 * t + c * 1.5, 0.2, 3); }); if (forge) smoke.push({ x: forge.x - Math.cos(forge.yaw) * 1.05 - Math.sin(forge.yaw) * 0.7, y: h(forge.x, forge.z) + 1.0, z: forge.z + Math.sin(forge.yaw) * 1.05 - Math.cos(forge.yaw) * 0.7, kind: 'sun', t: 0.4 });
      const fire = stand(L, [-15.5, 10.5], 2.1, Y.hearth(), (s) => round(s.x, s.z, 0.75, 1.2)); if (fire) { smoke.push({ x: fire.x, y: h(fire.x, fire.z) + 0.4, z: fire.z, kind: 'sun', t: 0.2 }); for (const [i, k] of [[0, A], [1, B]]) { const a = Math.atan2(fire.x, fire.z) + (i ? 0.95 : -0.95); stand(L, [fire.x + Math.sin(a) * 4.6, fire.z + Math.cos(a) * 4.6], 1.6, Y.tent(k, i + 1), (s, yaw) => block(s.x, s.z, 0.95, 1.2, yaw, 1.7), a + Math.PI); } }
      stand(L, [16, 3.5], 1.25, Y.well(), (s) => round(s.x, s.z, 1.12, 2.2)); for (const [i, w] of [[0, [-18, -4]], [1, [17.5, -14.5]], [2, [13, 17.5]], [3, [-7, -19]]].entries()) { const q = w[1]; stand(L, q, 1.15, Y.stores(i), (s) => round(s.x, s.z, 1.0, 1.5)); } for (const w of [[16, 11], [-10, 20]]) stand(L, w, 0.95, Y.rack(), (s, yaw) => block(s.x, s.z, 0.85, 0.25, yaw, 1.4)); for (const w of [[-17, -14], [18, -11]]) stand(L, w, 0.85, Y.woodpile(), (s, yaw) => block(s.x, s.z, 0.75, 0.5, yaw, 1));
      for (const [i, w] of [[-3.9, 11.9], [3.9, 11.9], [-11.9, -4.4], [11.9, -5.4]].entries()) stand(L, w, 0.35, Y.standard(COLOUR[i % 2], 3.7, i + 1), (s) => round(s.x, s.z, 0.16, 3));
    },
    unload() { for (const b of ready.values()) free(b); ready.clear(); nextUp = 0; parts = []; sections = []; solid = []; spots.length = 0; rising = null; smoke = []; },
    // At dawn the next stage of wall climbs out of the ground behind the wave of light, stretch by stretch.
    grow() { if (!sections.length || rising || level() <= 0 || (D().raidsWon | 0) > 3) return; rising = { t: 0, next: [], old: parts, queue: sections.slice() }; },
    update(dt) {
      for (const s of smoke) if ((s.t -= dt) < 0) { V.set(s.x, s.y, s.z); let close = false; for (const p of game.players) if (p.pos.distanceTo(V) < 26) close = true; s.t = s.kind === 'dust' ? 0.55 : 0.16; if (!close) { s.t = 1; continue; } if (s.kind === 'dust') game.combat.fx.burst('dust', V, { count: 0.22, scale: 0.8 }); else game.combat.fx.burst('aura', V, { color: 'sun', count: 1, scale: 1.2, spread: 0.12 }); }
      if (base.raid.active && sections.length && (D().raidsWon | 0) < 3 && ready.size < sections.length && (tick -= dt) < 0) { tick = 0.3; const q = sections[nextUp++ % sections.length]; if (!ready.has(q)) { const b = bake(shape(q, level() + 1), { whole: !!q.tower }); base.batch.warm(b); ready.set(q, b); } }
      if (!rising) return; if (rising.queue.length) { rising.next.push(...raise(level(), true, rising.queue.splice(0, 3))); for (const s of rising.next) s.k = 0; return; } rising.t += dt; let busy = false; for (const s of rising.next) { const from = 1.2 + Math.abs(turn(s.q.a)) * 1.25, k = Math.min(1, Math.max(0, (rising.t - from) / 0.9)); if (k < 1) busy = true; if (k <= 0 || s.k >= 1) continue; if (!s.k) { V.set(s.p.x, s.y + 0.3, s.p.z); game.combat.fx.burst('dust', V, { count: 1.2, scale: 1.3, spread: 1.2 }); game.events.emit('base:knock', { pos: { x: s.p.x, y: s.y, z: s.p.z }, step: rising.next.indexOf(s), of: rising.next.length }); } s.k = k; const e = Math.max(0.02, ease.back(k)); if (s.q.tower) { const was = rising.old.find((w) => w.q === s.q); if (was?.o) base.batch.hide(was.o); M.makeTranslation(0, (e - 1) * 0.42, 0); } else { M.makeScale(1, e, 1); M.setPosition(0, s.y * (1 - e), 0); } base.batch.set(s.o, M); }
      if (!busy) { base.batch.removeAll(rising.old.map((s) => s.h)); for (const s of rising.old) if (s.o) base.batch.free(s.o); parts = rising.next; rising = null; game.events.emit('base:walls', { level: level() }); }
    },
  };
}
