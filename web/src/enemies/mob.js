// The brain shared by ordinary enemies and raiders. A type supplies numbers, a model and its attacks; this handles targets, spacing, turns and reactions.
// Attacks are generator functions in game time: `const dt = yield` waits one frame, so pausing, slow motion and the check all behave.
import * as THREE from 'three';
import { ease, damp } from '../core/art.js'; import { step as body } from './kit/impact.js';
export const FLASH = 0.35, FLOCK = 2; // seconds of white star before a parryable hit, and most attackers on one player
const V = new THREE.Vector3(), way = { pos: new THREE.Vector3(), radius: 0, way: true, alive: true, height: 1 };
export const wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
export const flat = (a, b) => Math.hypot(a.x - b.x, a.z - b.z);
export const yawTo = (a, b) => Math.atan2(b.x - a.x, b.z - a.z);

export function createBrain(game, kit) {
  const { marks, fx } = kit;
  // Tells the interface about an attack the player cannot see.
  function warn(e, p) { if (p?.kind !== 'player') return; const a = wrap(yawTo(p.pos, e.pos) - game.cameras.rigs[p.index].yaw - Math.PI); if (Math.abs(a) > 0.62) game.events.emit('enemies:warn', { player: p, dir: a, source: e }); }
  function tell(e, bone, size = 1, target = e.target, x = 0, y = 0, z = 0) { e.anim.world(bone, V, x, y, z); marks.flash(V, size, (out) => e.alive && e.anim.world(bone, out, x, y, z)); warn(e, target); game.events.emit('enemies:tell', { enemy: e }); }
  // Everyone an attack can touch: standing players, plus buildings when the attacker is a raider.
  function sweep(e, o) {
    let landed = 0; const big = e.big || 1, x = o.x ?? e.pos.x, z = o.z ?? e.pos.z, yaw = o.yaw ?? e.yaw;
    for (const t of [...game.entities.list]) {
      if (!t.alive || t.team === 'enemy' || (t.team === 'build' && !e.path) || o.seen?.has(t)) continue;
      const dx = t.pos.x - x, dz = t.pos.z - z, d = Math.hypot(dx, dz); if (d > o.reach * (o.x == null ? big : 1) + t.radius + (t.team === 'build' ? e.radius + 0.3 : 0) || (o.inner && d < o.inner - t.radius) || (o.arc && d > t.radius + 0.6 && Math.abs(wrap(Math.atan2(dx, dz) - yaw)) > o.arc)) continue;
      const lift = t.pos.y - (o.y ?? game.world.heightAt(t.pos.x, t.pos.z)); if (lift > (o.tall ?? 2.6)) continue;
      const r = game.entities.damage(t, { amount: (o.dmg ?? e.def.dmg) * e.power, source: e, type: 'physical', knock: o.knock ?? 3, parryable: o.parry !== false }); o.seen?.add(t);
      if (r === 'parry') { e.parried = true; return 'parry'; } if (r !== 'miss') landed++;
    }
    return landed;
  }
  const face = (e, yaw, rate, dt) => { const d = wrap(yaw - e.yaw), m = rate * dt; e.yaw += Math.max(-m, Math.min(m, d)); };
  function push(e, dx, dz) { e.pos.x += dx; e.pos.z += dz; game.world.collide(e.pos, e.radius); }
  const go = (e, speed, dt) => push(e, Math.sin(e.yaw) * speed * dt, Math.cos(e.yaw) * speed * dt);

  function* wait(sec, each) { let t = 0; while (t < sec) { const dt = yield; t += dt; each?.(dt, t); } }
  // One readable strike: draw back, flash, hit, hold, recover. Returns 'parry', or how many it hit.
  function* strike(e, o) {
    const T = e.target, wind = o.wind; e.anim.to(o.back, wind * 0.75, o.backEase || ease.out); let t = 0, told = false; if ((e.big || 1) > 1 && o.parry !== false) { const g = e.big, sec = wind + (o.snap ?? 0.11), run = Math.min((o.lunge || 0) * g, T ? Math.max(0, flat(e.pos, T.pos) - e.radius - T.radius) : 9), y = T ? yawTo(e.pos, T.pos) : e.yaw; o = { ...o, turn: 3 }; marks.fan(e.pos.x + Math.sin(y) * run, e.pos.z + Math.cos(y) * run, o.reach * g + 0.5, y, o.arc ?? 1, sec); }
    while (t < wind) { const dt = yield; t += dt; if (T && t < wind - 0.12) face(e, yawTo(e.pos, T.pos), o.turn ?? 5, dt); if (!told && t >= wind + (o.snap ?? 0.11) - FLASH) { told = true; if (o.parry !== false) tell(e, o.bone, o.star ?? 0.9, T, ...(o.tip || [])); } }
    e.anim.to(o.hit, o.snap ?? 0.11, ease.out); let s = 0, res = 0, step = (o.lunge || 0) * (e.big || 1); if (T && step) step = Math.min(step, Math.max(0, flat(e.pos, T.pos) - e.radius - T.radius - 0.15)); const time = o.snap ?? 0.11;
    while (s < time) { const dt = yield; s += dt; go(e, step / time, Math.min(dt, time)); }
    res = sweep(e, o); o.onHit?.(res); if (res === 'parry') { e.anim.to(e.def.poses.reel, 0.12, ease.out); yield* wait(0.5); return res; }
    yield* wait(o.hold ?? 0.22); if (!o.chain) { e.anim.to(null, o.recover ?? 0.4); yield* wait(o.recover ?? 0.4); } return res;
  }

  function pick(e) {
    const own = e.roam?.pick(); if (own !== undefined) return own; if (e.prefer && !e.prefer.downed) return e.prefer;
    let best = null, d = 1e9; for (const p of game.players) { if (p.downed || !p.alive) continue; let q = flat(p.pos, e.pos); if (p === e.target) q -= 2.5; q += (kit.crowd(p) - (e.slot === p ? 1 : 0)) * 1.4; if (q < d) { d = q; best = p; } }
    if (!e.path) return best; const D = e.def, last = e.leg === e.path.length - 1;
    if (D.runs) { const s = game.base.shrine; if (last && s?.alive) return s; const n = e.path[e.leg]; way.pos.set(n.x, 0, n.z); if (flat(e.pos, way.pos) < 2.2) e.leg = Math.min(e.leg + 1, e.path.length - 1); return way; } // runners see only the Heart
    if (D.wrecks) { if (best && d < 3.6) return best; let w = null, m = D.far; for (const q of game.entities.list) if (q.team === 'build' && q.alive) { const l = flat(q.pos, e.pos) - (q.kind === 'wall' ? 4 : 0); if (l < m) { m = l; w = q; } } if (w) return w; }
    const b = game.entities.nearest(e.pos, 2.6 + e.radius, 'build'); if (b && !(best && d < 2.5)) return b; if (best && d < (e.def.aggro ?? 5)) return best;
    const n = e.path[e.leg]; if (e.leg === e.path.length - 1) { const s = game.base.shrine; if (s?.alive) return s; } way.pos.set(n.x, 0, n.z); if (flat(e.pos, way.pos) < 1.8) e.leg = Math.min(e.leg + 1, e.path.length - 1); return way;
  }
  // Which attack, by weight, among those that fit the distance. Kept apart from update, which runs for everyone every frame and must make no memory.
  const fits = (a, e, T, d) => (!a.big || e.big > 1.25) && d >= (a.min || 0) && d <= a.max * (e.big || 1) && (!a.when || a.when(e, kit)) && (a.free || e.slot === T), able = [];
  function begin(e, T, d) { const L = e.def.attacks; let s = 0; able.length = 0; for (const a of L) if (fits(a, e, T, d)) { able.push(a); s += a.weight || 1; } s *= Math.random(); for (const a of able) if ((s -= a.weight || 1) <= 0) { e.act = a.run(e, kit); return; } }
  function update(e, dt) {
    const D = e.def, A = e.anim, I = e.jolt; if (e.freeze > 0) { I.still = Math.max(I.still, e.freeze); e.freeze = 0; } if (e.roam && I.still > 0) I.still = 0; if (I.still > 0) { I.still -= dt; e.mesh.position.x = e.pos.x + Math.sin(I.still * 240) * 0.025; e.mat.userData.u.uHit.value = 1.5; return; } // both bodies stop on contact
    e.age += dt; A.begin(dt); e.hurt = Math.max(0, e.hurt - dt * 6); e.poise = Math.max(0, e.poise - dt * 9); e.cd -= dt; const x0 = e.pos.x, z0 = e.pos.z;
    if (e.kx || e.kz) { push(e, e.kx * dt, e.kz * dt); const k = Math.exp(-9 * dt); e.kx *= k; e.kz *= k; if (Math.abs(e.kx) + Math.abs(e.kz) < 0.05) e.kx = e.kz = 0; }
    let want = 0;
    if (e.age < e.rise) { A.off[1] -= (1 - ease.out(e.age / e.rise)) * e.height * 1.1; }
    else if (e.flung) { e.stagger = 0; }
    else if (e.stagger > 0) { if (!e.reeling) { e.reeling = true; e.act = null; e.slot = null; marks.cancel(e.markId); e.markId = null; D.stop?.(e, kit); A.to(D.poses.reel, 0.14, ease.back); } e.stagger -= dt; if (e.stagger <= 0) { e.reeling = false; A.to(null, 0.35); e.cd = Math.max(e.cd, 0.5); } }
    else if (e.act) { if (e.act.next(dt).done) { e.act = null; e.markId = null; const again = e.elite && !e.chained && Math.random() < 0.55; e.chained = again; if (!again) e.slot = null; e.cd = again ? 0.12 : D.rest * (e.roam ? 0.35 : e.elite ? 0.6 : 1) * (0.75 + Math.random() * 0.6); } }
    else {
      const T = (e.target = pick(e)); if (T) {
        const d = flat(T.pos, e.pos) - T.radius, yaw = yawTo(e.pos, T.pos); let near = T.way ? 0 : T.team === 'build' ? (D.far ? D.far - 2 : D.reach * 0.7 + e.radius) : D.space, turn = 0; e.dist = d;
        if (T.team === 'build') { if (d < (D.far ?? D.reach + e.radius) && e.cd <= 0) e.act = (D.siege || D.attacks[0].run)(e, kit); }
        else if (T.kind === 'player') {
          if (e.cd <= 0 && (e.slot === T || kit.crowd(T) < FLOCK)) { e.slot = T; near = 0.5; } // our turn: close in
          if (e.cd <= 0) begin(e, T, d);
          if (e.slot !== T) turn = e.side * (D.circle ?? 0.5);
        }
        if (!e.act) {
          const band = d - near; let mv = T.way || band > 0.4 ? 1 : band < -0.8 && !e.path ? -0.6 : 0; if (band < 3 && mv > 0 && e.slot !== T && !T.way) mv *= Math.max(0.35, band / 3);
          want = D.speed * mv * (e.pace ?? 1); const side = turn * D.speed, fx_ = Math.sin(yaw), fz = Math.cos(yaw); let mx = fx_ * want + fz * side, mz = fz * want - fx_ * side;
          for (const o of kit.live) if (o !== e) { const dx = e.pos.x - o.pos.x, dz = e.pos.z - o.pos.z, q = Math.hypot(dx, dz) || 0.01, r = (e.radius + o.radius) * 1.5; if (q < r) { mx += dx / q * (r - q) * 4; mz += dz / q * (r - q) * 4; } }
          e.vx = damp(e.vx, mx, 7, dt); e.vz = damp(e.vz, mz, 7, dt); push(e, e.vx * dt, e.vz * dt); if (turn && Math.random() < dt * 0.35) e.side = -e.side; face(e, yaw, D.turn ?? 6, dt);
        }
      }
    }
    if (e.act || e.reeling || e.flung) { e.vx = damp(e.vx, 0, 8, dt); e.vz = damp(e.vz, 0, 8, dt); }
    e.pos.y = damp(e.pos.y, game.world.heightAt(e.pos.x, e.pos.z), 22, dt);
    const c = Math.cos(e.yaw), s = Math.sin(e.yaw), moved = dt > 0 ? ((e.pos.x - x0) * s + (e.pos.z - z0) * c) / dt : 0, slid = dt > 0 ? Math.hypot(e.pos.x - x0, e.pos.z - z0) / dt : 0; const sp = A.speed(Math.min(14, slid) * (moved < -0.1 ? -1 : 1), dt); A.phase += sp * D.gait * dt; A.drag(e, dt); D.animate(e, A, e.flung ? 0 : Math.min(1, Math.abs(sp) / (D.speed * 0.8 + 0.01)), dt, kit); if (!body(e, dt, kit) && e.down2) { e.down2 = false; e.cd = Math.max(e.cd, 0.45); } A.end(dt);
    const g = e.mesh; g.position.copy(e.pos); g.rotation.y = e.yaw; const u = e.mat.userData.u; u.uHit.value = e.hurt * 1.6; u.uPulse.value = (e.fury ?? 1) * (0.8 + 0.2 * Math.sin(A.time * 2.3)); D.glow?.(e, kit, dt);
  }
  return { update, strike, wait, sweep, tell, warn, face, push, go };
}
