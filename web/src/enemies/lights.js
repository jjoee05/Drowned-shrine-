// The Lantern Mother's second half. Her light goes out and takes the day with it. Three lights are left in the dusk: two hang still, one sways,
// because it is carried. Strike that one and she is caught in the open. Strike a still one and it bursts. Wait too long and she comes to you.
import * as THREE from 'three';
import { PALETTE as P, ease } from '../core/art.js';
import { flat, yawTo } from './mob.js';
const V = new THREE.Vector3(), LIGHT = { name: 'A light', essence: 0, scrap: 0, heavy: true, poses: {}, attacks: [], radius: 0.9, height: 2.4 }, SEEK = 9;
// Three places to stand: on open ground near the pair, clear of both players and of each other.
function places(e, k, near) {
  const W = k.game.world, out = [], y = near.pos.y, wl = W.waterLevel ?? -99;
  for (const gap of [5, 3.6, 2.8, 2]) for (let i = 0; i < 70 && out.length < 3; i++) {
    const a = Math.random() * 6.283, r = 4.5 + Math.random() * 6.5, x = near.pos.x + Math.sin(a) * r, z = near.pos.z + Math.cos(a) * r, h = W.heightAt(x, z); if (Math.abs(h - y) > 1.4 || h < wl - 0.25) continue; V.set(x, h, z); W.collide(V, 0.7); if (Math.hypot(V.x - x, V.z - z) > 0.05) continue;
    if (k.game.players.some((p) => Math.hypot(p.pos.x - x, p.pos.z - z) < 3) || out.some((q) => Math.hypot(q.x - x, q.z - z) < gap)) continue; out.push({ x, y: h, z });
  }
  return out.length === 3 ? out : null;
}
function burst(e, k, x, z) {
  k.fx.burst('ember', V.set(x, k.game.world.heightAt(x, z) + 1.6, z), { scale: 1.8, count: 2 }); k.marks.mark('disc', x, z, 2.8, 0.8); k.game.events.emit('enemies:lie', { enemy: e, x, z });
  k.after(0.8, () => { if (!e.alive) return; k.sweep(e, { x, z, reach: 2.8, parry: false, dmg: e.def.dmg, knock: 5 }); V.set(x, k.game.world.heightAt(x, z) + 0.6, z); k.fx.burst('ember', V, { scale: 2.6, count: 2 }); k.fx.ring(V, { color: 'danger', radius: 3.6, life: 0.4 }); for (const p of k.game.players) if (Math.hypot(p.pos.x - x, p.pos.z - z) < 8) k.game.cameras.shake(p.index, 0.35); });
}
export function* lightsOut(e, k) {
  const g = k.game, E = g.entities, near = g.players.filter((p) => !p.downed).sort((a, b) => flat(a.pos, e.pos) - flat(b.pos, e.pos))[0], at = near && places(e, k, near); if (!at) return;
  const u = e.mat.userData.u, day = g.render.mood, lights = []; let t = 0;
  // The tell: she reels, the lantern gutters, the light drains out of the sky. She cannot be hurt from here until she is found.
  e.hidden = true; e.invuln = 60; { const i = E.list.indexOf(e); if (i >= 0) E.list.splice(i, 1); }
  e.unveil = () => { e.unveil = null; e.hidden = false; e.invuln = 0; for (const l of lights) if (l.alive) E.remove(l); e.mesh.visible = true; u.uGone.value = 0; e.fury = 1; if (e.alive && !E.list.includes(e)) E.list.push(e); if (g.render.mood === 'dusk' && day !== 'dusk') g.render.setMood(day, 2.5); };
  e.anim.to(e.def.poses.reel, 0.25, ease.back); g.events.emit('enemies:roar', { boss: e }); g.events.emit('enemies:lightsout', { enemy: e }); g.render.setMood('dusk', 1.4); for (const p of g.players) if (flat(p.pos, e.pos) < 20) g.cameras.shake(p.index, 0.35);
  while (t < 0.9) { t += yield; e.fury = Math.max(0, 1 - t / 0.8) * (0.6 + 0.4 * Math.sin(t * 60)); } k.fx.burst('dust', e.pos, { scale: 2, count: 2 }); t = 0; while (t < 0.55) { t += yield; u.uGone.value = Math.min(1, t / 0.55); } e.mesh.visible = false; e.fury = 0;
  g.events.emit('enemies:hint', { text: 'Only the light that sways is carried. Listen' }); const real = Math.floor(Math.random() * 3); e.pos.set(at[real].x, at[real].y, at[real].z); e.kx = e.kz = e.vx = e.vz = 0;
  at.forEach((q, i) => { const l = E.add({ kind: 'light', name: 'A light', def: LIGHT, T: LIGHT, radius: 0.9, height: 2.4, hp: 1e6, maxHp: 1e6, stagger: 0, real: i === real, home: q, struck: false, onHit(h) { if (h.type !== 'tick' && h.source?.team === 'player') l.struck = true; } }); l.pos.set(q.x, q.y, q.z); lights.push(l); k.fx.ring(l.pos, { kind: 'glyph', color: 'sun', radius: 1.6, life: SEEK, gain: 0.8 }); });
  let found = false, step = 0; t = 0;
  while (t < SEEK && !found) {
    const dt = yield; t += dt; step -= dt; const up = ease.out(Math.min(1, t / 0.5));
    for (const l of lights) {
      if (!l.alive) continue; if (l.struck) { E.remove(l); if (l.real) { found = true; break; } burst(e, k, l.pos.x, l.pos.z); continue; }
      let x = l.home.x, y = l.home.y + 0.35 + 1.0 * up, z = l.home.z; if (l.real) { const s = Math.sin(t * 3.1) * 0.95, y0 = yawTo(near.pos, l.home); x += Math.cos(y0) * s; z -= Math.sin(y0) * s; y += Math.abs(Math.cos(t * 3.1)) * 0.3; if (step <= 0) { step = 1.01; k.fx.burst('dust', l.pos, { count: 0.5, scale: 0.8 }); } }
      V.set(x, y, z); k.marks.dot(V, 1.15 * up, P.danger, 1.5); k.marks.dot(V, 0.42 * up, P.sun, 2);
    }
  }
  const T = g.players.filter((p) => !p.downed).sort((a, b) => flat(a.pos, e.pos) - flat(b.pos, e.pos))[0]; if (T) { e.target = T; e.yaw = yawTo(e.pos, T.pos); } for (const l of lights) if (l.alive) { E.remove(l); k.fx.burst('ember', V.copy(l.pos).setY(l.pos.y + 1.9), { count: 0.6 }); }
  e.mesh.visible = true; e.anim.to(found ? e.def.poses.reel : e.def.poses.bow, 0.05); t = 0; while (t < 0.35) { t += yield; u.uGone.value = Math.max(0, 1 - t / 0.35); e.fury = t / 0.35; } e.unveil();
  if (found) { k.fx.ring(e.pos, { color: 'safe', radius: 5, life: 0.6 }); k.fx.burst('parry', V.copy(e.pos).setY(e.pos.y + 1.6), { scale: 1.6 }); g.events.emit('enemies:found', { enemy: e }); e.stagger = 3.6; e.poise = 0; e.firm = e.age + 9; return; } // caught: the best window in the fight
  if (T) yield* e.def.attacks.find((a) => a.big).run(e, k);
}
