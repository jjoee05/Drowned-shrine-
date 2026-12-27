// The Stair Warden's second half. Its front seals like a gate and its back cracks open. Its eye rests on one player at a time, and it turns
// to keep them in front. So one of the pair holds its eye while the other takes its back. After a while the eye moves on, and they change places.
import * as THREE from 'three';
import { ease } from '../core/art.js';
import { flat, yawTo, wrap } from './mob.js';
const A = new THREE.Vector3(), B = new THREE.Vector3(), HOLD = 12, LOSES = 13, BACK = 1.9;
export function* seal(e, k) {
  const g = k.game; e.anim.to(e.def.poses.raise, 0.7, ease.out); g.events.emit('enemies:roar', { boss: e }); for (const p of g.players) if (flat(p.pos, e.pos) < 22) g.cameras.shake(p.index, 0.4);
  let t = 0, puff = 0; while (t < 1.1) { const dt = yield; t += dt; puff -= dt; if (puff <= 0) { puff = 0.12; e.anim.world('chest', A, (Math.random() - 0.5) * 1.2, 0.5, -0.8); k.fx.burst('ember', A, { count: 0.7 }); } }
  e.anim.world('chest', A, 0, 0.6, -1); k.fx.burst('ember', A, { scale: 2.6, count: 3 }); k.fx.burst('dust', e.pos, { scale: 2.6, count: 2 }); e.sealed = true; e.watch = 0; g.events.emit('enemies:sealed', { enemy: e }); g.events.emit('enemies:hint', { text: 'One holds its eye. The other takes its back' }); e.anim.to(null, 0.6); yield* k.wait(0.5);
}
const seen = (e, p) => !p.downed && p.alive && flat(p.pos, e.pos) < LOSES;
// Every frame: whose turn it is to be watched, and the thin line of its gaze.
export function gaze(e, k, dt) {
  if (!e.sealed) return 1; const [p, q] = k.game.players; e.watch -= dt; let w = e.prefer;
  if (!w || !seen(e, w) || (e.watch <= 0 && !e.act)) { const other = w === p ? q : p, next = seen(e, other) ? other : seen(e, w || p) ? w || p : flat(p.pos, e.pos) < flat(q.pos, e.pos) ? p : q; if (next !== w) { k.warn(e, next); k.game.events.emit('enemies:watched', { enemy: e, player: next }); } e.prefer = w = next; e.watch = HOLD; }
  e.tick = (e.tick || 0) - dt; if (e.tick <= 0) { e.tick = 0.08; e.anim.world('neck', A, 0, 0.35, 0.6); B.copy(w.pos).y += 1.2; k.fx.beam(A, B, { color: 'sun', width: 0.07, life: 0.14, jitter: 0, gain: 0.8 }); }
  e.anim.world('chest', A, 0, 0.6, -1.05); k.marks.dot(A, 1.7 + 0.15 * Math.sin(e.anim.time * 6), k.ember, 1.5); return 1;
}
// Struck from the front it rings like a gate; from behind it bleeds light.
export function strikes(e, h, k) {
  const s = h.source; if (!e.sealed || !s?.pos) return 1; if (Math.abs(wrap(yawTo(e.pos, s.pos) - e.yaw)) > BACK) return 1.4;
  if (h.type !== 'tick') { A.copy(s.pos).lerp(e.pos, 0.6); A.y += 1.4; k.fx.burst('spark', A, { count: 0.8 }); k.game.events.emit('enemies:block', { enemy: e }); } return 0.15;
}
export function open(e) { e.sealed = false; e.prefer = null; }
