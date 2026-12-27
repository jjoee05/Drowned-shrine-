// The three seals of phase two. Vael stares at one player; the other wakes the seals by holding Interact.
// Halfway through the second seal the gaze jumps to the one doing the work, so you have to trade places.
import * as THREE from 'three';
import { PALETTE as P, ease, GLOW } from '../../core/art.js';
import { rigger, instance } from '../kit/rigger.js';
import { skin } from '../kit/skin.js';
import { flat } from '../mob.js';
const HOLD = 3, REACH = 2.8, V = new THREE.Vector3(), B = new THREE.Vector3(); let blue = null;
function build() {
  const R = rigger(), stone = [0.85, 0, 0], brass = [0.42, 1, 0]; R.bone('root', null, 0, 0, 0); R.bone('dial', 'root', 0, 2.35, 0); R.bone('dial2', 'root', 0, 2.35, 0);
  R.tube([[0, -0.6, 0, 1.25, 'root'], [0, 0.12, 0, 1.18, 'root'], [0, 0.2, 0, 1.05, 'root'], [0, 0.24, 0, 0.85, 'root'], [0, 0.42, 0, 0.8, 'root'], [0, 0.48, 0, 0.6, 'root']], { sides: 18, sub: 2, col: P.stone, col2: P.stoneDark, m: stone, noise: 0.06, up: [0, 0, 1] }); R.tube([[0, 0.4, 0, 0.42, 'root'], [0.03, 1.0, 0, 0.3, 'root'], [0, 1.35, 0, 0.38, 'root', 0.3]], { sides: 10, sub: 3, col: P.stone, col2: P.stoneDark, m: stone, noise: 0.1, up: [0, 0, 1] });
  for (const s of [-1, 1]) { R.tube([[s * 0.15, 1.2, 0, 0.18, 'root'], [s * 0.85, 1.5, 0, 0.15, 'root'], [s * 1.18, 2.3, 0, 0.12, 'root'], [s * 0.95, 3.1, 0, 0.09, 'root'], [s * 0.55, 3.45, 0.02, 0.03, 'root']], { sides: 9, sub: 4, col: P.stone, col2: P.stoneDark, m: stone, noise: 0.12, up: [0, 0, 1] }); }
  R.ring([0, 2.35, 0], 0.86, 0.06, 'dial', { ry: 0.09, n: 40, col: P.brass, m: brass }); R.ring([0, 2.35, 0], 0.72, 0.022, 'dial', { n: 36, from: 0.3, to: 5.8, m: [0.4, 0, 1] }); for (let i = 0; i < 12; i++) { const a = i * 0.5236; R.blob([Math.cos(a) * 0.86, 2.35 + Math.sin(a) * 0.86, 0.07], [0.045, 0.045, 0.045], 'dial', { nu: 6, nv: 4, m: brass, col: P.brass }); }
  R.ring([0, 2.35, 0], 0.5, 0.045, 'dial2', { ry: 0.07, n: 30, from: 0.6, to: 5.7, col: P.brass, m: brass }); R.ring([0, 2.35, 0], 0.3, 0.03, 'dial2', { n: 22, m: [0.4, 0, 1] }); for (let i = 0; i < 3; i++) { const a = i * 2.094; R.tube([[Math.cos(a) * 0.3, 2.35 + Math.sin(a) * 0.3, 0, 0.03, 'dial2'], [Math.cos(a) * 0.72, 2.35 + Math.sin(a) * 0.72, 0, 0.022, 'dial2']], { sides: 6, sub: 1, col: P.brass, m: brass, up: [0, 0, 1] }); } R.blob([0, 2.35, 0], [0.13, 0.13, 0.13], 'dial2', { m: [0.4, 0, 1], nu: 10, nv: 7 });
  return { geometry: R.geometry(), bones: R.bones, at: R.at };
}
export function createSeals(b, k) {
  const list = []; let up = 0, target = 0, swapped = false, tick = 0, away = 0;
  const S = { done: false, list,
    raise() { blue ||= build(); target = 1; for (let i = 0; i < 3; i++) { const a = b.yaw + Math.PI + 0.3 + i * 2.094, r = b.arena * 0.66, mat = skin({ glow: P.safe, core: P.foam, gain: GLOW.magic, moss: 0.75, mud: 0.3, scale: 0.7, bump: 0.04 }), m = instance(blue, mat), s = { x: b.home.x + Math.sin(a) * r, z: b.home.z + Math.cos(a) * r, mat, mesh: m.mesh, bones: m.bones, lit: false, n: 0, spin: 0, glow: 0.04 }; s.y = k.game.world.heightAt(s.x, s.z); m.mesh.position.set(s.x, s.y - 5, s.z); m.mesh.rotation.y = Math.atan2(b.home.x - s.x, b.home.z - s.z); m.mesh.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 2, 0), 5); k.game.scene.add(m.mesh); list.push(s); k.fx.burst('tide', V.set(s.x, s.y + 0.2, s.z), { scale: 2, count: 2 }); } },
    sink() { target = 0; k.run(function* () { let t = 0; while (t < 2) { const dt = yield; t += dt; for (const s of list) s.mesh.position.y = s.y - ease.in(t / 2) * 5; } S.clear(); }); },
    update(dt) {
      up = Math.min(1, up + dt / 1.8); tick -= dt; const beat = tick <= 0; if (beat) tick = 0.07; const ps = k.game.players, live = ps.filter((p) => !p.downed && p.alive);
      // The gaze lets go if its player falls or runs, and settles on the other.
      if (b.gaze && (b.gaze.downed || flat(b.gaze.pos, b.pos) > 19)) { away += dt; if (away > (b.gaze.downed ? 0.6 : 1.6)) { away = 0; const o = live.find((p) => p !== b.gaze); if (o) turn(o); } } else away = 0; if (!b.gaze) b.gaze = live[0] || null;
      if (b.gaze && !b.gaze.downed) { b.anim.world('moon', V); B.copy(b.gaze.pos); B.y += 1.2; for (let i = 1; i < 11; i++) { C.lerpVectors(V, B, (i + (k.game.time * 1.5) % 1) / 11); k.marks.dot(C, 0.28, P.moon, 0.8); } if (beat) k.fx.beam(V, B, { color: 'moon', width: 0.1, life: 0.1, jitter: 0 }); }
      for (const s of list) {
        s.mesh.position.y = s.y - (1 - ease.back(up)) * 5; let by = null; if (!s.lit) for (const p of live) if (Math.hypot(p.pos.x - s.x, p.pos.z - s.z) < REACH) { if (p === b.gaze) { if (beat && Math.random() < 0.3) k.fx.burst('storm', V.set(s.x, s.y + 2.3, s.z), { count: 0.2, color: 'moon' }); continue; } if (k.game.input.players[p.index].interact.down || p.auto) by = p; else if (!s.told) { s.told = true; k.say('Hold Interact to wake the seal', 3); } }
        if (by) { s.n += dt / HOLD; s.spin += dt * (2 + s.n * 9); if (by.state === 'idle') k.game.combat.setState(by, 'interact'); if (beat) k.fx.burst('heal', V.set(s.x, s.y + 1.4, s.z), { count: 0.2 });
          if (!swapped && list.filter((q) => q.lit).length === 1 && s.n > 0.5) { swapped = true; turn(by); k.say('It has seen you. Trade places', 3.5); s.n = 0.5; }
          if (s.n >= 1) { s.lit = true; k.heal(s.x, s.z, 7); k.fx.burst('heal', V.set(s.x, s.y + 2.3, s.z), { count: 3, scale: 1.6 }); k.fx.ring(V.set(s.x, s.y, s.z), { color: 'safe', radius: 8, life: 0.9 }); b.anim.world('moon', B); V.y += 2.3; k.fx.beam(V, B, { color: 'safe', width: 0.6, life: 0.7 }); b.poise += 20; b.hp = Math.max(b.maxHp * 0.5, b.hp - b.maxHp * 0.02); k.game.events.emit('enemies:seal', { lit: list.filter((q) => q.lit).length }); if (list.every((q) => q.lit)) { S.done = true; b.hp = Math.min(b.hp, b.maxHp * 0.5); b.fallFor = 8; k.say('The moon cracks. Strike', 3); } }
        } else if (!s.lit) s.n = Math.max(0, s.n - dt * 0.08);
        s.spin += dt * (s.lit ? 0.8 : 0.1); s.glow += ((s.lit ? 1 : 0.05 + s.n * 0.7) - s.glow) * Math.min(1, dt * 5); s.mat.userData.u.uPulse.value = s.glow; s.bones[1].rotation.z = s.spin * 0.5; s.bones[2].rotation.z = -s.spin; const n = Math.floor(s.n * 12); for (let i = 0; i < 12; i++) if (i < n || s.lit) { const a = i * 0.5236; V.set(Math.cos(a) * 0.86, 2.35 + Math.sin(a) * 0.86, 0.12).applyMatrix4(s.mesh.matrixWorld); k.marks.dot(V, 0.2, P.safe, 1.5); } if (!s.lit) k.marks.dot(V.set(s.x, s.mesh.position.y + 2.35, s.z), 1.1 + Math.sin(k.game.time * 2) * 0.1, P.safe, 0.35);
      }
    },
    clear() { for (const s of list) { k.game.scene.remove(s.mesh); s.mat.dispose(); s.mesh.skeleton.dispose(); } list.length = 0; if (blue) { blue.geometry.dispose(); blue = null; } },
  };
  const C = new THREE.Vector3(); function turn(p) { b.gaze = p; k.game.events.emit('enemies:gaze', { player: p }); k.fx.ring(p.pos, { color: 'moon', radius: 3, life: 0.6 }); k.game.input.rumble(p.index, 0.5, 200); }
  return S;
}
