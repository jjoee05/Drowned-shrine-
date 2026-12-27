// The Unwatched rules with no graphics. A restless statue walks towards the nearest player, but only while it is on nobody's screen.
// A vain one is the reverse: it walks only while both players watch it. A statue stops for a moment on an empty plinth; restless ones settle when seen there, vain ones when left alone.
import { rng } from '../rng.js';
import { GOOD } from './unwatched.good.js';
export const FOV = 0.47, SEAT = 0.85, SPEED = 2.7, WAIT = 1.5, TOUCH = 1.05, ROCK = 0.85, SIGHT = 34, CAMD = 3.5; export const view = { d: CAMD, fov: FOV };
export const camFrom = (p, yaw, d = view.d) => ({ x: p.x + Math.sin(yaw) * d, z: p.z + Math.cos(yaw) * d, fx: -Math.sin(yaw), fz: -Math.cos(yaw) });
const blocked = (ax, az, bx, bz, rocks) => { const dx = bx - ax, dz = bz - az, L = dx * dx + dz * dz; for (const r of rocks) { const t = ((r.x - ax) * dx + (r.z - az) * dz) / L; if (t < 0.03 || t > 0.97) continue; const x = ax + dx * t - r.x, z = az + dz * t - r.z; if (x * x + z * z < 0.4) return true; } return false; };
// pad widens the view a little so nothing is ever caught moving at the edge of the screen.
export function sees(c, s, rocks, pad = 0.05) { const dx = s.x - c.x, dz = s.z - c.z, d = Math.hypot(dx, dz) || 1e-3; if (d > SIGHT) return false; const f = (dx * c.fx + dz * c.fz) / d; if (d < 0.8) return true; if (f <= 0) return false; if (Math.acos(Math.min(1, f)) > view.fov + pad + 0.5 / d) return false; return !blocked(c.x, c.z, s.x, s.z, rocks); }
export const statue = (x, z, vain) => ({ x, z, hx: x, hz: z, vain, yaw: 0, seat: -1, wait: 0, moving: false, seen: [false, false], still: 0 });
// world: { statues, plinths, rocks }. Returns what happened: 'seat' | 'touch' | 'arrive' | null for each statue.
export function step(w, players, cams, dt, out = []) {
  out.length = 0; for (const s of w.statues) { if (s.seat >= 0) { s.moving = false; out.push(null); continue; }
    s.seen[0] = sees(cams[0], s, w.rocks); s.seen[1] = sees(cams[1], s, w.rocks); const free = s.vain ? s.seen[0] && s.seen[1] : !(s.seen[0] || s.seen[1]); let ev = null; s.moving = false;
    const pi = w.plinths.findIndex((p) => !p.by && p.vain === s.vain && Math.hypot(p.x - s.x, p.z - s.z) < SEAT);
    if (pi >= 0) { if (!free && (s.vain ? !(s.seen[0] || s.seen[1]) || s.wait > 0.3 : true) && s.wait > 0) { s.still += dt; if (s.still > 0.22) { s.seat = pi; w.plinths[pi].by = s; s.x = w.plinths[pi].x; s.z = w.plinths[pi].z; out.push('seat'); continue; } } else s.still = 0; if (free) { if (s.wait === 0) ev = 'arrive'; s.wait += dt; } } else { s.wait = 0; s.still = 0; }
    if (free && !(pi >= 0 && s.wait < WAIT)) { let t = null, bd = 1e9; for (const p of players) { if (p.out) continue; const d = Math.hypot(p.x - s.x, p.z - s.z); if (d < bd) { bd = d; t = p; } }
      if (t && Math.hypot(t.x, t.z) < 14.5) { if (bd < TOUCH) { s.x = s.hx; s.z = s.hz; s.wait = 0; out.push('touch'); continue; } let vx = (t.x - s.x) / bd, vz = (t.z - s.z) / bd; for (const r of w.rocks) { const dx = s.x - r.x, dz = s.z - r.z, d = Math.hypot(dx, dz) || 1e-3; if (d < ROCK + 0.75) { const k = (ROCK + 0.75 - d) * 3, side = Math.sign(vx * dz - vz * dx) || 1; vx += dx / d * k + dz / d * side * 0.6; vz += dz / d * k - dx / d * side * 0.6; } }
        for (const o of w.statues) if (o !== s) { const dx = s.x - o.x, dz = s.z - o.z, d = Math.hypot(dx, dz) || 1e-3; if (d < 1.4) { vx += dx / d * (1.4 - d) * 2; vz += dz / d * (1.4 - d) * 2; } }
        const v = Math.hypot(vx, vz) || 1; s.x += vx / v * SPEED * dt; s.z += vz / v * SPEED * dt; const R = Math.hypot(s.x, s.z); if (R > 12.6) { s.x *= 12.6 / R; s.z *= 12.6 / R; } s.yaw = Math.atan2(vx, vz); s.moving = true; } }
    out.push(ev); }
  return out;
}
const pick = (rnd, r0, r1) => { const a = rnd() * 6.2832, r = r0 + rnd() * (r1 - r0); return { x: Math.cos(a) * r, z: Math.sin(a) * r }; }, far = (p, list, d) => list.every((q) => Math.hypot(p.x - q.x, p.z - q.z) > d);
export const STAGES = [[0], [0, 0], [0, 0, 1]];
// Plinths fill up from stage to stage, so finished statues stay as witnesses.
export function attempt(rnd) {
  const rocks = [], plinths = [], homes = []; let ok = true; const put = (list, others, r0, r1, d, extra) => { for (let k = 0; k < 80; k++) { const p = pick(rnd, r0, r1); if (far(p, others.flat(), d)) { list.push({ ...p, ...extra }); return; } } ok = false; };
  for (let i = 0; i < 4; i++) put(rocks, [rocks], 4.2, 9.5, 5); STAGES.flat().forEach((v) => put(plinths, [plinths, rocks], 2, 7.6, 2.6, { vain: !!v, by: null })); STAGES.flat().forEach(() => put(homes, [homes, rocks, plinths], 8.5, 11.6, 2.5)); return ok ? { rocks, plinths, homes } : null;
}
// Finding a provable layout takes a moment, so the good ones were found ahead of time (prove.mjs bake). Each visit turns and mirrors one, which changes nothing about how it solves.
export function layout(rnd) {
  const L = attempt(rng(GOOD[Math.floor(rnd() * GOOD.length)])), m = rnd() < 0.5 ? -1 : 1, h = L.homes[0], a = Math.atan2(h.x, h.z) - Math.PI + (rnd() < 0.5 ? -1 : 1) * (0.3 + rnd() * 0.16), c = Math.cos(a), k = Math.sin(a), turn = (p) => ({ ...p, x: (p.x * c - p.z * k) * m, z: p.x * k + p.z * c });
  return { rocks: L.rocks.map(turn), plinths: L.plinths.map(turn), homes: L.homes.map(turn), base: L, turn };
}
// The bot's plan for a turned layout: worked out before turning, then turned with it.
export function planFor(L) {
  const yaw = (y) => { const d = L.turn({ x: Math.sin(y), z: Math.cos(y) }); return Math.atan2(d.x, d.z); }, plan = play(L.base); return plan && plan.map((m) => ({ statue: m.statue, a: L.turn(m.a), b: L.turn(m.b), ya: yaw(m.ya), yb: yaw(m.yb), look: yaw(m.look) }));
}
// A bot for two players: one lures from beyond the plinth, the other keeps the rest frozen. Returns where they stood, or null.
export function play(L) {
  const w = { rocks: L.rocks, statues: [], plinths: L.plinths.map((p) => ({ ...p, by: null })) }, plan = []; let n = 0;
  for (const st of STAGES) { const mine = st.map((v, i) => { const h = L.homes[n + i], s = statue(h.x, h.z, !!v); w.statues.push(s); return s; }); const open = w.plinths.slice(n, n + st.length); w.plinths.forEach((p, i) => (p.shut = i >= n + st.length)); const wv = { ...w, plinths: w.plinths.filter((p) => !p.shut) };
    for (const s of mine) { const target = open.filter((p) => !p.by && p.vain === s.vain).sort((a, b) => Math.hypot(a.x - s.x, a.z - s.z) - Math.hypot(b.x - s.x, b.z - s.z)); let done = false; for (const p of target) { const m = lure(wv, s, p); if (m) { plan.push({ statue: w.statues.indexOf(s), ...m }); done = true; break; } } if (!done) return null; }
    n += st.length; } return plan;
}
// The same plan from wherever everyone is now. Leaves the world untouched. Null if the bot sees no way at this moment.
export function planNow(w) { const real = w.statues.map((o) => ({ ...o, seen: [...o.seen] })), copy = { rocks: w.rocks, plinths: w.plinths.map((p) => ({ ...p, by: p.by ? 1 : null })), statues: real }; for (let i = 0; i < real.length; i++) { const s = real[i]; if (s.seat >= 0) continue; const o = copy.plinths.filter((p) => !p.by && p.vain === s.vain).sort((a, b) => Math.hypot(a.x - s.x, a.z - s.z) - Math.hypot(b.x - s.x, b.z - s.z)); for (const p of o) { const m = lure(copy, s, p); if (m) return { statue: i, ...m }; } } return null; }
const YAWS = Array.from({ length: 24 }, (_, i) => i / 24 * 6.2832);
function lure(w, s, p) {
  const others = w.statues.filter((o) => o !== s && o.seat < 0), dx = p.x - s.x, dz = p.z - s.z, L = Math.hypot(dx, dz); if (L < 1) return null; const ux = dx / L, uz = dz / L; const pts = []; for (let i = 0; i <= 8; i++) pts.push({ x: s.x + dx * i / 8, z: s.z + dz * i / 8 });
  for (const rock of w.rocks) { const t = Math.max(0, Math.min(L, (rock.x - s.x) * ux + (rock.z - s.z) * uz)); if (Math.hypot(s.x + ux * t - rock.x, s.z + uz * t - rock.z) < ROCK + 0.8) return null; }
  const ok = (q) => Math.hypot(q.x, q.z) < 13 && w.rocks.every((r) => Math.hypot(q.x - r.x, q.z - r.z) > 1.6) && w.statues.every((o) => Math.hypot(q.x - o.x, q.z - o.z) > 1.4);
  for (const D of [4.6, 5.4, 6.4, 3.6, 7.6]) { const a = { x: p.x + ux * D, z: p.z + uz * D }; if (!ok(a)) continue;
    const goodA = (c) => (s.vain ? pts.every((q) => sees(c, q, w.rocks, -0.1)) : pts.every((q) => !sees(c, q, w.rocks, 0.12))), ya = YAWS.filter((y) => goodA(camFrom(a, y))); if (!ya.length) continue;
    for (let i = 0; i < 40; i++) { const r = 4 + (i % 4) * 2.7, t = i * 2.399, b = { x: Math.cos(t) * r, z: Math.sin(t) * r }; if (!ok(b) || pts.some((q) => Math.hypot(q.x - b.x, q.z - b.z) < Math.hypot(q.x - a.x, q.z - a.z) + 0.8)) continue;
      for (const y of YAWS) { const cb = camFrom(b, y); if (!goodA(cb)) continue; for (const yy of ya) { const ca = camFrom(a, yy); if (others.every((o) => (o.vain ? !(sees(ca, o, w.rocks, 0.1) && sees(cb, o, w.rocks, 0.1)) : sees(cb, o, w.rocks, -0.1) || sees(ca, o, w.rocks, -0.1)))) { const r = simulate(w, s, a, b, yy, y); if (r) return { a, b, ya: yy, yb: y, look: r.look }; } } } } }
  return null;
}
function simulate(w, s, a, b, ya, yb) {
  const keep = w.statues.map((o) => ({ ...o, seen: [...o.seen] })), by = w.plinths.map((p) => p.by), out = []; let look = null;
  for (let t = 0; t < 14; t += 1 / 30) { const cam = [camFrom(a, look ?? ya), camFrom(b, s.vain && look != null ? look : yb)]; step(w, [a, b], cam, 1 / 30, out); if (out.includes('touch')) break; if (s.seat >= 0) return { look }; if (s.wait > 0.35 && look == null) look = s.vain ? Math.atan2(s.x - a.x, s.z - a.z) : Math.atan2(a.x - s.x, a.z - s.z); }
  w.statues.forEach((o, i) => Object.assign(o, keep[i])); w.plinths.forEach((p, i) => (p.by = by[i])); return null;
}
