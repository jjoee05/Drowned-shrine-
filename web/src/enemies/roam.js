// One great creature per level that you can leave alone. Each is avoided differently: walk behind it, let it sleep, or time its rounds.
// It does not count towards opening the gate. Beaten once, it stays beaten until the level is finished.
import { PALETTE as P } from '../core/art.js';
import { flat, yawTo, wrap } from './mob.js';
// round: a circle it walks. sleep: it lies still until struck, or until someone stands close for too long. leash: how far from its place it will chase.
export const ROAM = {
  'r1-l1': { type: 'lanternfox', name: 'The Lantern Mother', line: 'She has not seen you', scale: 2.1, x: 12, z: -36, round: 14, leash: 24 },
  'r1-l2': { type: 'siege', name: 'The Stair Warden', line: 'Let it sleep', scale: 1.05, x: 1, z: -56.5, sleep: true, yaw: 2.6, leash: 17 },
  'r1-l3': { type: 'brasshound', name: 'The Hall Hound', line: 'It walks the same circle', scale: 2, x: 0, z: 0, round: 19, leash: 27 },
};
const SEE = 12, HEAR = 4.2, NOTICE = 1.3, FORGET = 4;
export function createRoam(game, kit, spawn) {
  let e = null, S = null; const eye = { x: 0, y: 0, z: 0, set(x, y, z) { this.x = x; this.y = y; this.z = z; return this; } };
  function wake() { const R = e.roam; if (R.awake) return; R.awake = true; R.lost = 0; R.seen = 0; e.pace = 1; e.cd = 1.1; if (S.sleep) e.anim.to(null, 1.3); game.ui.banner?.(S.name, '', 3); game.events.emit('enemies:roused', { enemy: e, name: S.name }); game.events.emit('enemies:roar', { boss: e }); for (const p of game.players) if (flat(p.pos, e.pos) < 24) game.cameras.shake(p.index, 0.4); kit.fx.ring(e.pos, { color: 'danger', radius: 9, life: 0.7 }); }
  function calm() { const R = e.roam; R.awake = false; R.seen = 0; e.pace = 0.42; e.act = null; e.slot = null; kit.marks.cancel(e.markId); e.markId = null; e.hp = Math.min(e.maxHp, e.hp + e.maxHp * 0.35); e.before = e.hp; if (S.sleep) e.anim.to(e.def.poses.fall, 1.6); }
  // What it walks towards when it is not fighting. Undefined hands the choice back to the ordinary brain.
  function pick() {
    const R = e.roam; if (R.awake) return undefined; if (S.sleep) { if (flat(e.pos, S) > 1.6) { R.way.pos.set(S.x, 0, S.z); return R.way; } return null; }
    const a = Math.atan2(e.pos.x - S.x, e.pos.z - S.z) + 0.34; R.way.pos.set(S.x + Math.sin(a) * S.round, 0, S.z + Math.cos(a) * S.round); return R.way;
  }
  function update(dt) {
    if (!e?.alive) return; const R = e.roam; let near = null, d = 1e9; for (const p of game.players) if (!p.downed && flat(p.pos, e.pos) < d) { d = flat(p.pos, e.pos); near = p; }
    if (R.awake) { const gone = !near || flat(e.pos, S) > S.leash || d > 22; R.lost = gone ? R.lost + dt : 0; if (R.lost > FORGET) calm(); return; }
    if (near && d < 26 && !R.told) { R.told = true; game.events.emit('enemies:hint', { text: S.line }); }
    const front = near ? Math.abs(wrap(yawTo(e.pos, near.pos) - e.yaw)) : 9, sees = near && (S.sleep ? d < HEAR : (d < SEE && front < 0.95) || d < HEAR); R.seen = Math.max(0, R.seen + (sees ? dt / (S.sleep ? 2.6 : 1) * (d < HEAR ? 1.4 : 1) : -dt * 0.7));
    e.fury = 0.7 + Math.min(1, R.seen / NOTICE) * 2.6; if (R.seen > 0.12) kit.marks.dot(eye.set(e.pos.x, e.pos.y + e.height + 0.5, e.pos.z), 0.25 + 0.55 * R.seen / NOTICE, P.danger, 1.6); if (R.seen > NOTICE) wake();
  }
  return {
    update, get creature() { return e; },
    load(id, beaten) {
      e = null; S = ROAM[id]; if (!S || beaten) return; const a = 2.2, x = S.round ? S.x + Math.sin(a) * S.round : S.x, z = S.round ? S.z + Math.cos(a) * S.round : S.z; e = spawn(S.type, x, z, { elite: true, scale: S.scale, name: S.name, quiet: true }); e.roam = { awake: false, seen: 0, lost: 0, told: false, pick, way: { pos: e.pos.clone(), radius: 0, way: true, alive: true, height: 1 } }; e.pace = 0.42; e.yaw = S.yaw ?? a + Math.PI / 2; if (S.sleep) e.anim.to(e.def.poses.fall, 0.01);
      const hit = e.onHit; e.onHit = (h) => { hit(h); if (e.alive && h.source?.team === 'player') wake(); };
    },
    clear() { e = null; },
  };
}
