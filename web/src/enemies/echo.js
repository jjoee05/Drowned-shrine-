// The Hall Hound's second half. It tears itself in two: the hound and its echo, one life between them. Side by side they shrug off almost
// everything, and each hunts a different player. So the pair has to part, and draw them apart.
import * as THREE from 'three';
import { PALETTE as P, ease } from '../core/art.js';
import { flat } from './mob.js';
const A = new THREE.Vector3(), B = new THREE.Vector3(), APART = 7, SKIN = 0.2;
export function* split(e, k, spawn) {
  const g = k.game, R = e.roam; if (R.echo?.alive) return; e.anim.to(e.def.poses.reel, 0.3, ease.back); g.events.emit('enemies:roar', { boss: e }); for (const p of g.players) if (flat(p.pos, e.pos) < 20) g.cameras.shake(p.index, 0.35);
  let t = 0; while (t < 0.9) { t += yield; e.fury = 1 + t * 3 * (0.6 + 0.4 * Math.sin(t * 50)); } e.fury = 1;
  const side = e.yaw + Math.PI / 2; A.set(e.pos.x + Math.sin(side) * 1.6, e.pos.y, e.pos.z + Math.cos(side) * 1.6); g.world.collide(A, e.radius); const o = (R.echo = spawn('brasshound', A.x, A.z, { elite: true, scale: e.mesh.scale.y, name: e.name, quiet: true }));
  o.big = e.big; o.yaw = e.yaw; o.echo = true; o.elite = false; o.power = e.power * 0.6; o.hp = o.maxHp = o.before = 1e6; o.cd = 1.4; const u = o.mat.userData.u; u.uRim.value.copy(P.moon).multiplyScalar(1.1); u.uGone.value = 0.9; // pale, so the two are told apart
  // A blow on the echo lands on the hound. The echo itself can never be finished.
  o.onHit = (h) => { o.hp = o.maxHp; o.hurt = 1; if (e.alive) g.entities.damage(e, h); };
  k.fx.burst('ember', A.setY(A.y + 1.2), { scale: 2.4, count: 2 }); k.fx.ring(e.pos, { color: 'danger', radius: 6, life: 0.6 }); g.events.emit('enemies:split', { enemy: e, echo: o }); g.events.emit('enemies:hint', { text: 'Side by side nothing hurts them. Draw them apart' });
  t = 0; while (t < 0.5) { t += yield; u.uGone.value = Math.max(0, 0.9 - t * 1.9); } u.uGone.value = 0; e.anim.to(null, 0.4); yield* k.wait(0.3);
}
// Every frame while both live. Returns how much of a blow gets through.
export function bond(e, k, dt) {
  const R = e.roam, o = R.echo, [p, q] = k.game.players; if (!o?.alive) { e.prefer = null; return 1; }
  const both = !p.downed && !q.downed, near = both && flat(e.pos, o.pos) < APART; if (both && !e.prefer) { const swap = flat(p.pos, e.pos) + flat(q.pos, o.pos) > flat(q.pos, e.pos) + flat(p.pos, o.pos); e.prefer = swap ? q : p; o.prefer = swap ? p : q; } if (!both) e.prefer = o.prefer = null;
  if (near) { R.tick = (R.tick || 0) - dt; if (R.tick <= 0) { R.tick = 0.07; A.copy(e.pos).y += e.height * 0.55; B.copy(o.pos).y += o.height * 0.55; k.fx.beam(A, B, { color: 'danger', width: 0.34, life: 0.12, jitter: 0.12 }); } }
  if (R.near && !near) { k.fx.ring(e.pos, { color: 'safe', radius: 3.4, life: 0.5 }); k.fx.ring(o.pos, { color: 'safe', radius: 3.4, life: 0.5 }); k.game.events.emit('enemies:apart', { enemy: e }); } R.near = near; return near ? SKIN : 1;
}
export function unite(e) { const o = e.roam.echo; e.roam.echo = null; e.prefer = null; if (o?.alive) { o.onDeath({ weight: 1, source: null }); o.gone = 0.8; } }
