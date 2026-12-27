// The three seals of phase two: broken towers at the water's edge with stepping stones up to a machine dial. Vael stares at one player; the other wakes the seals by holding Interact.
// Every seal that wakes draws the gaze to whoever woke it, and halfway through the second it jumps early. You keep trading places.
import * as THREE from 'three';
import { PALETTE as P, ease, GLOW } from '../../core/art.js';
import { blueprint, instance, choose } from '../kit/rigger.js';
import { skin } from '../kit/skin.js';
import { flat } from '../mob.js';
const HOLD = 4, REACH = 1.9, TOP = 2.4, DIAL = TOP + 1.75, DZ = -1.35, STEPS = [[0, 2.85, 0.5], [0.6, 2.8, 1.0], [1.2, 2.75, 1.5], [1.8, 2.7, 2.0]].map(([a, r, h]) => ({ x: Math.sin(a) * r, z: Math.cos(a) * r, h, r: 1.0 })), V = new THREE.Vector3(), B = new THREE.Vector3(); let blue = null;
function build(R) {
  const stone = [0.85, 0, 0], brass = [0.42, 1, 0], y = DIAL, z = DZ, up = [0, 0, 1], S = { col: P.stone, col2: P.stoneDark, m: stone, up }; R.bone('root', null, 0, 0, 0); R.bone('dial', 'root', 0, y, z); R.bone('dial2', 'root', 0, y, z);
  // The drum: three courses that have slipped against each other, with a brass band and glyph line between them.
  R.tube([[0, -1.6, 0, 2.3, 'root'], [0, 0.1, 0, 2.2, 'root'], [0, 0.5, 0, 2.12, 'root'], [0.04, 0.6, 0, 2.0, 'root'], [0.05, 1.35, 0.03, 1.94, 'root'], [0.05, 1.45, 0.03, 2.03, 'root'], [-0.03, 1.6, -0.02, 2.05, 'root'], [-0.03, TOP - 0.12, -0.02, 2.08, 'root'], [-0.03, TOP - 0.01, 0, 2.0, 'root'], [0, TOP, 0, 1.6, 'root']], { ...S, sides: 26, sub: 2, noise: 0.05, axis: [0, 1, 0] });
  R.ring([0, 1.0, 0], 1.99, 0.05, 'root', { rot: [Math.PI / 2, 0, 0], ry: 0.09, n: 40, col: P.brass, m: brass }); R.ring([0, 1.22, 0], 1.965, 0.022, 'root', { rot: [Math.PI / 2, 0, 0], n: 40, from: 0.5, to: 5.6, m: [0.4, 0, 1] });
  STEPS.forEach((q, i) => R.tube([[q.x, -1.6, q.z, 1.05, 'root'], [q.x, q.h * 0.4, q.z, 0.86, 'root'], [q.x + 0.03, q.h - 0.22, q.z, 0.92, 'root'], [q.x, q.h - 0.05, q.z, 1.02, 'root'], [q.x, q.h, q.z, 0.8, 'root']], { ...S, sides: 13, sub: 2, noise: 0.14, seed: i + 4, axis: [0, 1, 0] }));
  // Two stone horns holding the dial at the back of the platform.
  for (const s of [-1, 1]) R.tube([[s * 0.5, TOP - 0.1, z + 0.05, 0.3, 'root'], [s * 1.05, TOP + 0.6, z, 0.22, 'root'], [s * 1.22, y, z, 0.17, 'root'], [s * 1.02, y + 0.95, z, 0.13, 'root'], [s * 0.6, y + 1.45, z + 0.04, 0.04, 'root']], { ...S, sides: 9, sub: 4, noise: 0.12 });
  R.ring([0, y, z], 0.92, 0.06, 'dial', { ry: 0.09, n: 40, col: P.brass, m: brass }); R.ring([0, y, z], 0.78, 0.024, 'dial', { n: 36, from: 0.3, to: 5.8, m: [0.4, 0, 1] }); for (let i = 0; i < 12; i++) { const a = i * 0.5236; R.blob([Math.cos(a) * 0.92, y + Math.sin(a) * 0.92, z + 0.07], [0.05, 0.05, 0.05], 'dial', { nu: 6, nv: 4, m: brass, col: P.brass }); }
  R.ring([0, y, z], 0.54, 0.045, 'dial2', { ry: 0.07, n: 30, from: 0.6, to: 5.7, col: P.brass, m: brass }); R.ring([0, y, z], 0.32, 0.03, 'dial2', { n: 22, m: [0.4, 0, 1] }); for (let i = 0; i < 3; i++) { const a = i * 2.094; R.tube([[Math.cos(a) * 0.32, y + Math.sin(a) * 0.32, z, 0.03, 'dial2'], [Math.cos(a) * 0.78, y + Math.sin(a) * 0.78, z, 0.022, 'dial2']], { sides: 6, sub: 1, col: P.brass, m: brass, up: [0, 0, 1] }); } R.blob([0, y, z], [0.14, 0.14, 0.14], 'dial2', { m: [0.4, 0, 1], nu: 10, nv: 7 });
}
export function createSeals(b, k) {
  const list = []; let up = 0, target = 0, swapped = false, tick = 0, away = 0;
  const surface = (x, z) => Math.max(k.game.world.heightAt(x, z), k.game.world.waterLevel ?? -99);
  const local = (s, x, z) => { const a = s.mesh.rotation.y, c = Math.cos(a), n = Math.sin(a), dx = x - s.x, dz = z - s.z; L.x = dx * c - dz * n; L.z = dx * n + dz * c; return L; }, L = { x: 0, z: 0 };
  // The highest stone under a point, or null. Also used to keep players from walking through the sides.
  function block(s, x, z, pad = 0) { local(s, x, z); if (Math.hypot(L.x, L.z) < 2.0 + pad) return { h: TOP, x: 0, z: 0, r: 2.0 }; for (const q of STEPS) if (Math.hypot(L.x - q.x, L.z - q.z) < q.r + pad) return q; return null; }
  function solid(p) { // stand on tops, slide along sides. perch remembers the stone from last frame.
    const y = p.grounded && p.perch != null ? Math.max(p.pos.y, p.perch) : p.pos.y; p.perch = null;
    for (const s of list) { if (Math.hypot(p.pos.x - s.x, p.pos.z - s.z) > 6) continue; const q = block(s, p.pos.x, p.pos.z); if (q) { const top = s.mesh.position.y + q.h; if (y >= top - 0.65) { if (p.pos.y <= top + 0.02 && p.vel.y <= 0.01) { p.pos.y = top; p.vel.y = 0; p.grounded = true; p.perch = top; } continue; } }
      const w = block(s, p.pos.x, p.pos.z, p.radius); if (!w || y >= s.mesh.position.y + w.h - 0.65) continue; local(s, p.pos.x, p.pos.z); let dx = L.x - w.x, dz = L.z - w.z; const d = Math.hypot(dx, dz) || 1, m = (w.r + p.radius) / d; dx = w.x + dx * m; dz = w.z + dz * m; const a = s.mesh.rotation.y, c = Math.cos(a), n = Math.sin(a); p.pos.x = s.x + dx * c + dz * n; p.pos.z = s.z - dx * n + dz * c; }
  }
  const S = { done: false, lit: 0, list, floorAt(x, z) { for (const s of list) { if (Math.hypot(x - s.x, z - s.z) > 6) continue; const q = block(s, x, z); if (q) return s.mesh.position.y + q.h; } return null; },
    // Where to walk to climb a seal, in order, in world space. The bots use this.
    path(s) { const a = s.mesh.rotation.y, c = Math.cos(a), n = Math.sin(a); return [{ x: STEPS[0].x - 1.2, z: STEPS[0].z + 1.4, h: 0 }, ...STEPS, { x: 0, z: 0, h: TOP }].map((q) => ({ x: s.x + q.x * c + q.z * n, z: s.z - q.x * n + q.z * c, h: s.y + q.h })); },
    raise() { blue ||= Object.assign(blueprint(build, 0.8, 0.36), { near: 17 }); target = 1; for (let i = 0; i < 3; i++) { const a = b.yaw + Math.PI + 0.3 + i * 2.094, r = 19, mat = skin({ glow: P.safe, core: P.foam, gain: GLOW.magic, moss: 0.75, mud: 0.3, scale: 0.7, bump: 0.04 }), m = instance(blue, mat), s = { x: b.home.x + Math.sin(a) * r, z: b.home.z + Math.cos(a) * r, mat, mesh: m.mesh, bones: m.bones, lit: false, n: 0, spin: 0, glow: 0.04 }; s.y = surface(s.x, s.z); m.mesh.position.set(s.x, s.y - 6, s.z); m.mesh.userData.waterline = k.game.world.waterLevel ?? -1e3; m.mesh.rotation.y = Math.atan2(b.home.x - s.x, b.home.z - s.z); m.mesh.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 2.5, 0), 7); k.game.scene.add(m.mesh); list.push(s); k.fx.burst('tide', V.set(s.x, s.y + 0.2, s.z), { scale: 2, count: 2 }); } },
    sink() { target = 0; k.run(function* () { let t = 0; while (t < 2) { const dt = yield; t += dt; for (const s of list) s.mesh.position.y = s.y - ease.in(t / 2) * 6; } S.clear(); }); },
    update(dt) {
      up = Math.min(1, up + dt / 1.8); tick -= dt; const beat = tick <= 0; if (beat) tick = 0.07; const ps = k.game.players, live = ps.filter((p) => !p.downed && p.alive); for (const p of ps) solid(p);
      // The gaze lets go if its player falls or runs, and settles on the other.
      if (b.gaze && (b.gaze.downed || flat(b.gaze.pos, b.pos) > 19)) { away += dt; if (away > (b.gaze.downed ? 0.6 : 1.6)) { away = 0; const o = live.find((p) => p !== b.gaze); if (o) turn(o); } } else away = 0; if (!b.gaze) b.gaze = live[0] || null;
      if (b.gaze && !b.gaze.downed) { b.anim.world('moon', V); B.copy(b.gaze.pos); B.y += 1.2; for (let i = 1; i < 11; i++) { C.lerpVectors(V, B, (i + (k.game.time * 1.5) % 1) / 11); k.marks.dot(C, 0.28, P.moon, 0.8); } if (beat) k.fx.beam(V, B, { color: 'moon', width: 0.1, life: 0.1, jitter: 0 }); }
      for (const s of list) {
        s.mesh.position.y = s.y - (1 - ease.back(up)) * 6; let by = null; if (!s.lit) for (const p of live) if (Math.hypot(p.pos.x - s.x, p.pos.z - s.z) < REACH && p.pos.y > s.y + TOP - 0.5) { if (p === b.gaze) { if (beat && Math.random() < 0.3) k.fx.burst('storm', V.set(s.x, s.y + DIAL, s.z), { count: 0.2, color: 'moon' }); continue; } if (k.game.input.players[p.index].interact.down || p.auto) by = p; else if (!s.told) { s.told = true; k.say('Hold Interact to wake the seal', 3); } }
        if (by) { s.n += dt / HOLD; s.spin += dt * (2 + s.n * 9); if (by.state === 'idle') k.game.combat.setState(by, 'interact'); if (beat) k.fx.burst('heal', V.set(s.x, s.y + TOP + 1, s.z), { count: 0.2 });
          if (!swapped && list.filter((q) => q.lit).length === 1 && s.n > 0.5) { swapped = true; turn(by); k.say('It has seen you. Trade places', 3.5); s.n = 0.5; }
          if (s.n >= 1) { s.lit = true; if (list.some((q) => !q.lit)) turn(by); k.heal(s.x, s.z, 7); k.fx.burst('heal', V.set(s.x, s.y + DIAL, s.z), { count: 3, scale: 1.6 }); k.fx.ring(V.set(s.x, s.y, s.z), { color: 'safe', radius: 8, life: 0.9 }); b.anim.world('moon', B); V.y += DIAL; k.fx.beam(V, B, { color: 'safe', width: 0.6, life: 0.7 }); S.lit++; b.crack(150); b.hp = Math.max(b.maxHp * 0.5, b.hp - b.maxHp * 0.03); k.game.events.emit('enemies:seal', { lit: list.filter((q) => q.lit).length }); if (list.every((q) => q.lit)) { S.done = true; b.hp = Math.min(b.hp, b.maxHp * 0.5); b.fallFor = 8; k.say('The moon cracks. Strike', 3); } }
        } else if (!s.lit) s.n = Math.max(0, s.n - dt * 0.05);
        choose(s.mesh, [k.game.cameras.rigs[0].camera, k.game.cameras.rigs[1].camera]); s.spin += dt * (s.lit ? 0.8 : 0.1); s.glow += ((s.lit ? 1 : 0.05 + s.n * 0.7) - s.glow) * Math.min(1, dt * 5); s.mat.userData.u.uPulse.value = s.glow; s.bones[1].rotation.z = s.spin * 0.5; s.bones[2].rotation.z = -s.spin; const n = Math.floor(s.n * 12); for (let i = 0; i < 12; i++) if (i < n || s.lit) { const a = i * 0.5236; V.set(Math.cos(a) * 0.92, DIAL + Math.sin(a) * 0.92, DZ + 0.14).applyMatrix4(s.mesh.matrixWorld); k.marks.dot(V, 0.2, P.safe, 1.5); } if (!s.lit) k.marks.dot(V.set(0, DIAL, DZ).applyMatrix4(s.mesh.matrixWorld), 1.1 + Math.sin(k.game.time * 2) * 0.1, P.safe, 0.35);
      }
    },
    clear() { for (const s of list) { k.game.scene.remove(s.mesh); s.mat.dispose(); s.mesh.skeleton.dispose(); } list.length = 0; if (blue) { blue.geometry.dispose(); blue = null; } },
  };
  const C = new THREE.Vector3(); function turn(p) { b.gaze = p; k.game.events.emit('enemies:gaze', { player: p }); k.fx.ring(p.pos, { color: 'moon', radius: 3, life: 0.6 }); k.game.input.rumble(p.index, 0.5, 200); }
  return S;
}
