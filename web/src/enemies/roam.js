// One great creature per level that you can leave alone. Follow it unseen, wait for it to turn, or let it sleep.
// It does not count towards opening the gate. Beaten once, it stays beaten until the level is finished.
import { PALETTE as P } from '../core/art.js';
import { flat, yawTo, wrap } from './mob.js';
import { lightsOut } from './lights.js';
import { split, bond, unite } from './echo.js';
import { seal, gaze, strikes, open } from './warden.js';
// They keep to the side paths that lead to hidden places, so nobody has to meet one, and slipping past earns something.
// way: a path it walks up and down, pausing at each end. sleep: it lies still until struck, or until someone lingers close. leash: how far it will chase. turn: what changes at half health, and again every `again` seconds.
export const ROAM = {
  'r1-l1': { type: 'lanternfox', name: 'The Lantern Mother', line: 'She has not seen you', scale: 2.2, hp: 5600, way: [[30, -49], [36, -52], [44, -56], [53, -58], [63, -59], [72, -59], [79, -58]], leash: 30, turn: lightsOut, again: 24 },
  'r1-l2': { type: 'siege', name: 'The Stair Warden', line: 'Let it sleep', scale: 1.05, hp: 6000, soft: 0.75, way: [[43.4, 71.4]], sleep: true, yaw: 0.6, leash: 30, turn: seal, again: Infinity, hold: gaze, strikes },
  'r1-l3': { type: 'brasshound', name: 'The Hall Hound', line: 'Wait until it turns', scale: 2, hp: 5400, way: [[68, 21], [72, 16], [76, 10], [81, 5], [88, 0]], leash: 30, turn: split, again: Infinity, hold: bond },
};
const SEE = 12, HEAR = 4.2, NOTICE = 1.3, FORGET = 4, PAUSE = 2.6, CAP = 120, ARMOUR = 0.5, PRESS = 60;
export function createRoam(game, kit, spawn) {
  let e = null, S = null; const eye = { x: 0, y: 0, z: 0, set(x, y, z) { this.x = x; this.y = y; this.z = z; return this; } };
  function wake() { const R = e.roam; if (R.awake) return; R.awake = true; R.lost = 0; R.seen = 0; e.pace = 1; e.cd = 1.1; if (S.sleep) e.anim.to(null, 1.3); game.ui.banner?.(S.name, '', 3); game.events.emit('enemies:roused', { enemy: e, name: S.name }); game.events.emit('enemies:roar', { boss: e }); for (const p of game.players) if (flat(p.pos, e.pos) < 24) game.cameras.shake(p.index, 0.4); kit.fx.ring(e.pos, { color: 'danger', radius: 9, life: 0.7 }); }
  // They wear Vael's kind of armour: half of a blow, less the harder they are pressed, and never more than CAP at once, or one finishing blow
  // would take two fifths of them. Staggered, or caught in the open, they feel all of it.
  function tough(e, h) { const R = e.roam, a = Math.min(h.amount, CAP); if (e.stagger > 0) return a; R.rate += a / 6; return a * ARMOUR * Math.min(1, PRESS / Math.max(1, R.rate)) ** 0.6; }
  function calm() { const R = e.roam; R.awake = false; if (R.echo) unite(e); if (e.sealed) open(e); let b = 1e9; S.way.forEach(([x, z], n) => { const d = Math.hypot(e.pos.x - x, e.pos.z - z); if (d < b) { b = d; R.i = n; } }); R.seen = 0; e.pace = 0.42; e.act = null; e.slot = null; kit.marks.cancel(e.markId); e.markId = null; e.hp = Math.min(e.maxHp, e.hp + e.maxHp * 0.35); e.before = e.hp; if (e.hp > e.maxHp * 0.5) R.turned = false; if (S.sleep) e.anim.to(e.def.poses.fall, 1.6); }
  // What it walks towards when it is not fighting. Undefined hands the choice back to the ordinary brain.
  function pick() {
    const R = e.roam, W = S.way; if (R.awake) return undefined; const [x, z] = W[R.i]; if (Math.hypot(e.pos.x - x, e.pos.z - z) > (S.sleep ? 1.6 : 1.4)) { R.way.pos.set(x, 0, z); return R.way; }
    if (S.sleep) return null; if (R.i + R.d < 0 || R.i + R.d >= W.length) { R.d = -R.d; R.rest = PAUSE; } if (R.rest > 0) return null; R.i += R.d; R.way.pos.set(W[R.i][0], 0, W[R.i][1]); return R.way;
  }
  // How far it has strayed from the nearest part of its path.
  const stray = () => { let d = 1e9; for (const [x, z] of S.way) d = Math.min(d, Math.hypot(e.pos.x - x, e.pos.z - z)); return d; };
  // Nobody is hunted while they work at a machine that is still asleep. Striking the creature wakes it all the same.
  function busy(p) { const L = game.world.level?.puzzles; if (L) for (const q of L) { const x = q.x - p.pos.x, z = q.z - p.pos.z; if (x * x + z * z < 289 && !done(q.id)) return true; } return false; }
  function done(id) { const L = game.puzzles?.live; if (L) for (const q of L) if ((q.spec?.id ?? q.id) === id) return !!q.solved; return false; }
  function update(dt) {
    if (!e?.alive) return; const R = e.roam; if (R.rest > 0) R.rest -= dt; let near = null, d = 1e9; for (const p of game.players) if (!p.downed && (R.awake || !busy(p)) && flat(p.pos, e.pos) < d) { d = flat(p.pos, e.pos); near = p; }
    R.rate *= Math.exp(-dt / 6); if (!R.awake || !S.hold) R.hp = e.hp; if (R.turning && e.act === R.turning) { e.stagger = 0; e.flung = null; } else if (R.turning) { R.turning = null; e.unveil?.(); } // nothing may break off the change: a freeze spell once left her hidden for good
    if (e.hidden) return; if (R.awake && S.turn) { if (!R.turned ? e.hp <= e.maxHp * 0.5 : (R.wait -= dt) <= 0 && !e.act && !(e.stagger > 0)) { R.turned = true; R.wait = S.again; kit.marks.cancel(e.markId); e.markId = null; e.stagger = 0; e.reeling = false; e.flung = null; e.def.stop?.(e, kit); e.invuln = Math.max(e.invuln, 2.2); e.act = R.turning = S.turn(e, kit, spawn); return; } }
    if (S.hold) { R.through = S.hold(e, kit, dt); R.hp = e.hp; }
    if (R.awake) { const gone = !near || stray() > S.leash || d > 22; R.lost = gone ? R.lost + dt : 0; if (R.lost > FORGET) calm(); return; }
    if (near && d < 26 && !R.told) { R.told = true; game.events.emit('enemies:hint', { text: S.line }); }
    const front = near ? Math.abs(wrap(yawTo(e.pos, near.pos) - e.yaw)) : 9, sees = near && (S.sleep ? d < HEAR : (d < SEE && front < 0.95) || d < HEAR); R.seen = Math.max(0, R.seen + (sees ? dt / (S.sleep ? 2.6 : 1) * (d < HEAR ? 1.4 : 1) : -dt * 0.7));
    e.fury = 0.7 + Math.min(1, R.seen / NOTICE) * 2.6; if (R.seen > 0.12) kit.marks.dot(eye.set(e.pos.x, e.pos.y + e.height + 0.5, e.pos.z), 0.25 + 0.55 * R.seen / NOTICE, P.danger, 1.6); if (R.seen > NOTICE) wake();
  }
  return {
    update, over() { if (e?.roam.echo) unite(e); }, get creature() { return e; },
    load(id, beaten) {
      e = null; S = ROAM[id]; if (!S || beaten) return; const m = S.way.length >> 1, [x, z] = S.way[m]; e = spawn(S.type, x, z, { elite: true, scale: S.scale, name: S.name, quiet: true }); e.hp = e.maxHp = e.before = S.hp; e.power *= S.soft ?? 1; e.roam = { rate: 0, hp: S.hp, through: 1, i: m, d: 1, rest: 0, awake: false, seen: 0, lost: 0, told: false, pick, way: { pos: e.pos.clone(), radius: 0, way: true, alive: true, height: 1 } }; e.pace = 0.42; const n = S.way[m + 1]; e.yaw = S.yaw ?? Math.atan2(n[0] - x, n[1] - z); if (S.sleep) e.anim.to(e.def.poses.fall, 0.01);
      const hit = e.onHit; e.onHit = (h) => { const R = e.roam; e.hp = Math.max(0, R.hp - tough(e, h) * (!R.turned || !S.hold ? 1 : S.strikes ? S.strikes(e, h, kit) : R.through)); if (S.turn && !R.turned) e.hp = Math.max(e.hp, e.maxHp * 0.5 - 1); hit(h); if (S.turn && !R.turned) e.hp = Math.max(e.hp, e.maxHp * 0.5 - 1); R.hp = e.before = e.hp; if (e.alive && h.source?.team === 'player') wake(); };
    },
    clear() { e?.unveil?.(); e = null; },
  };
}
