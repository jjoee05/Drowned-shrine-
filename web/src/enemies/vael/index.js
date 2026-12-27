// Vael, the Moon-Drowned Stag. Entrance, three phases, reflections and death. Numbers that set the difficulty are in TUNE.
import * as THREE from 'three';
import { direction, jolt, springs, take } from '../kit/impact.js';
import { PALETTE as P, ease, damp } from '../../core/art.js';
import { createBody, disposeBlueprint } from './model.js';
import { POSES as K } from './poses.js';
import { ATTACKS, boom } from './attacks.js';
import { createSeals } from './seals.js';
import { read, choose } from '../boss.js';
import { fourLegs } from '../kit/animator.js';
import { flat, yawTo, wrap } from '../mob.js';
export const TUNE = {
  hp: 7500, dmg: 1.45, guard: 1700, armour: 0.5, press: 60, // standing it shrugs off half, and more the longer it is pressed above `press` damage a second. Knocked down it takes `exposed`. So the fall is the window, for every pair alike
  moonAt: 0.66, machineAt: 0.5, stormAt: 0.2, // phase thresholds, as a share of health
  shield: 0.05, perSeal: 0.08, tires: 75, drink: 0.1, // phase two: damage let through, added per lit seal, and after `tires` seconds the moon burns out and heals Vael
  exposed: 1.2, fall: 4.5, haste: [1, 1, 1.08, 1.28], rest: [0, 1.5, 1.3, 0.75], arena: 24, camera: 6.8, gentle: 0.7,
};
const memory = { met: false, losses: 0 }; export { memory }; // lasts until the game closes: later tries skip the long entrance
const HOOF = ['hl3', 'hr3', 'fl3', 'fr3'], V = new THREE.Vector3(), B = new THREE.Vector3(), C = new THREE.Vector3();
const surface = (k, x, z) => Math.max(k.game.world.heightAt(x, z), k.game.world.waterLevel ?? -99);
const say = (k) => (t, s = 3) => k.game.ui?.say?.(t, s);

function look(b, k, fn, sec) { // Shared cutscene camera. Always given back.
  const r = k.game.cameras.rigs; let t = 0; for (const q of r) q.override = (cam, dt) => { if (q === r[0]) t += dt; fn(cam, t, q === r[1] ? 1 : -1); }; b.watch = true; k.game.ui.cinema?.(true); return () => { k.game.ui.cinema?.(false); for (const q of r) q.override = null; b.watch = false; };
}
function* quickEntrance(b, k) { // A second try starts almost at once.
  b.locked = true; b.lamp = 1; b.anim.to(K.call, 0.6, ease.out); const y = surface(k, b.pos.x, b.pos.z); let t = 0, roar = false; while (t < 1.9) { const dt = yield; t += dt; b.hop = -13 * (1 - ease.out(Math.min(1, t / 0.9))); if (Math.random() < dt * 12) k.fx.burst('tide', V.set(b.pos.x, y, b.pos.z), { count: 1.4, scale: 2.2, spread: 2.4 }); if (!roar && t > 0.8) { roar = true; k.game.events.emit('boss:start', { boss: b, name: VAEL.name }); k.game.events.emit('enemies:roar', { boss: b }); boom(k, b.pos.x, b.pos.z, 0.8, 40); } } b.hop = 0; b.entered = true; b.locked = false; b.anim.to(null, 0.5);
}
// Still water. The moon goes dark. Something enormous circles beneath, only its antlers cutting the surface. Silence. Then it stands up.
function* entrance(b, k) {
  const { x, z } = b.home, yaw0 = b.yaw, y = surface(k, x, z), M = k.game.render, start = yaw0 + 2.7; b.locked = true; b.hop = -13.8; b.lamp = 0.15; b.anim.to(K.tall, 0.01); let t = 0, wake = 0, step = 0, lookX = x, lookZ = z;
  const free = look(b, k, (cam, s, side) => {
    const q = ease.inOut(Math.max(0, Math.min(1, (s - 6.2) / 3.6))), a = yaw0 + side * (0.2 - q * 0.05) + 0.35 * (1 - q), d = 10.5 + q * 8.5; cam.position.set(x + Math.sin(a) * d, y + 0.9 + q * 3, z + Math.cos(a) * d); cam.position.y = Math.max(cam.position.y, k.game.world.heightAt(cam.position.x, cam.position.z) + 0.6);
    cam.lookAt(lookX, y + 0.7 + q * 6.6, lookZ);
  }); b.free = free;
  const skip = () => t > 1.2 && k.game.input.players.some((p) => p.jump.pressed);
  while (t < 12.2 && !skip()) {
    const dt = yield; t += dt; wake -= dt;
    if (step === 0 && t > 0.25) { step = 1; M.setMood('night', 1.8); k.game.events.emit('enemies:beneath', { boss: b }); }
    if (t < 5.6) { // it circles in from the edge, slower and closer
      const q = Math.min(1, t / 5.4), e = 1 - (1 - q) ** 1.7, a = start + e * 5.4, r = 19 * (1 - e) + 0.4, px = b.pos.x, pz = b.pos.z; b.pos.x = x + Math.sin(a) * r; b.pos.z = z + Math.cos(a) * r; if (t > 0.05 && dt > 0) k.face(b, Math.atan2(b.pos.x - px, b.pos.z - pz), 5, dt); b.hop = -13.8 + 3.1 * ease.out(Math.min(1, t / 1.6)) - 3.6 * Math.max(0, (t - 4.5) / 1.1); b.lamp = 1.4;
      if (wake <= 0) { wake = 0.09; M.ripple?.(b.pos.x, b.pos.z, 1.5); V.set(b.pos.x, y + 0.1, b.pos.z); k.fx.burst('tide', V, { count: 0.5, scale: 1.1, spread: 1.4 }); for (const p of k.game.players) { const d = flat(p.pos, b.pos); if (d < 12) k.game.cameras.shake(p.index, 0.12 * (1 - d / 12)); } }
    } else { b.pos.x = damp(b.pos.x, x, 6, dt); b.pos.z = damp(b.pos.z, z, 6, dt); k.face(b, yaw0, 3, dt); if (t < 6.6) b.hop = -14.6; }
    lookX = damp(lookX, t < 5.6 ? b.pos.x : x, 2.6, dt); lookZ = damp(lookZ, t < 5.6 ? b.pos.z : z, 2.6, dt);
    if (step === 1 && t > 6.6) { step = 2; M.setMood('boss', 3); b.anim.to(K.drink, 0.01); boom(k, x, z, 0.7, 40); }
    if (t > 6.6) { b.hop = -14.6 * (1 - ease.inOut(Math.min(1, (t - 6.6) / 3))); if (t < 9.4 && wake <= 0) { wake = 0.14; M.ripple?.(x + Math.sin(t * 5) * 2.5, z + Math.cos(t * 5) * 2.5, 1.5); V.set(x, y, z); k.fx.burst('tide', V, { count: 1.6, scale: 2.3, spread: 2.6 }); } b.lamp = 0.15 + Math.max(0, Math.min(1, (t - 8.4) / 1)); }
    if (step === 2 && t > 9.2) { step = 3; b.anim.to(K.call, 1, ease.inOut); }
    if (step === 3 && t > 10.2) { step = 4; k.game.events.emit('boss:start', { boss: b, name: VAEL.name }); k.game.events.emit('enemies:roar', { boss: b }); boom(k, x, z, 1, 40); k.fx.ring(b.pos, { color: 'moon', radius: 22, life: 1.4, gain: 0.7 }); for (let i = 0; i < 6; i++) { V.set(x + Math.sin(i * 1.05) * 5, y + 0.3, z + Math.cos(i * 1.05) * 5); k.fx.burst('tide', V, { scale: 2.4, count: 1.6 }); } }
    if (step === 4 && t > 11.4) { step = 5; b.anim.to(null, 0.9); }
  }
  if (step < 2) M.setMood('boss', 1); if (step < 4) k.game.events.emit('boss:start', { boss: b, name: VAEL.name }); b.pos.x = x; b.pos.z = z; b.yaw = yaw0; b.hop = 0; b.lamp = 1; b.anim.to(null, 0.6); free(); b.free = null; b.entered = memory.met = true; b.locked = false; yield* k.wait(0.5);
}
function* toMoon(b, k) {
  b.locked = true; b.anim.to(K.call, 0.8, ease.out); b.lamp = 3.5; k.game.events.emit('enemies:phase', { boss: b, phase: 2 }); boom(k, b.pos.x, b.pos.z, 0.8, 40); k.fx.ring(b.pos, { color: 'moon', radius: 24, life: 1.2 }); say(k)('One of you hold its gaze. The other, wake the three seals', 6); k.game.render.setMood('night', 3); k.game.render.tide?.(0.22, 4); yield* k.wait(1.6); b.phase = 2; b.arena = TUNE.arena - 7; k.heal(b.home.x, b.home.z, 9); b.seals.raise(); const c = read(b, k.game); b.gaze = c?.near || null; b.lamp = 1.6; b.anim.to(null, 0.8); yield* k.wait(0.8); b.locked = false;
}
function* toMachine(b, k) {
  b.locked = true; b.dismiss(); if (!b.seals.done) { b.hp = Math.min(b.maxHp, b.hp + b.maxHp * TUNE.drink); k.say('The moon burns out. Vael drinks it back', 4); } else k.heal(b.home.x, b.home.z, 16); b.seals.sink(); b.gaze = null; k.game.render.setMood('raid', 3); b.phase = 3; b.arena = TUNE.arena; b.haste = TUNE.haste[3]; k.game.events.emit('enemies:phase', { boss: b, phase: 3 }); b.anim.to(K.reel, 0.4, ease.out); boom(k, b.pos.x, b.pos.z, 1, 40); let t = 0, tick = 0; const g = b.body.coatMat.userData.u; g.uEdge.value = 1.6; const i = b.body.inner.userData.u; g.uGlow.value.copy(P.danger); g.uGlowCore.value.copy(P.sun); b.anim.to(K.rear, 1.1, ease.inOut);
  while (t < 2.8) { const dt = yield; t += dt; tick -= dt; const q = Math.min(1, t / 2.4); b.burn = 0.4 * q; i.uGlow.value.lerpColors(P.moon, P.danger, q); i.uGlowCore.value.lerpColors(P.foam, P.sun, q); b.lamp = 1.5 + Math.random() * 1.2 * (1 - q); if (tick <= 0) { tick = 0.1; V.set(b.pos.x + (Math.random() - 0.5) * 2, b.pos.y + 4 + Math.random() * 3, b.pos.z + (Math.random() - 0.5) * 4); k.fx.burst('ember', V, { scale: 1.8, count: 0.8 }); } if (t > 1.5 && !b.slammed) { b.slammed = true; b.anim.to(K.stomp, 0.2, ease.in); boom(k, b.pos.x, b.pos.z, 1, 40); k.fx.ring(b.pos, { color: 'danger', radius: 18, life: 0.8 }); } }
  b.lamp = 1.2; b.anim.to(null, 0.6); yield* k.wait(0.4); b.locked = false;
}
// The second wind. The moon burns white and strikes everything, except one small circle of healed light. Reach it together, again and again, and Vael burns itself out.
function* eclipse(b, k) {
  b.locked = true; b.stormed = true; b.anim.to(K.call, 0.9, ease.out); b.lamp = 4; k.game.events.emit('enemies:eclipse', { boss: b, on: true }); k.game.render.setMood('raid', 1); say(k)('Stand together in the light', 4); boom(k, b.pos.x, b.pos.z, 1, 40); k.fx.ring(b.pos, { color: 'moon', radius: 24, life: 1.2 }); yield* k.wait(1.6);
  let kept = 0, px = b.pos.x, pz = b.pos.z; for (let i = 0; i < 5; i++) {
    const sec = 4.6 - i * 0.4, r = 3.4 - i * 0.2; let x = 0, z = 0; for (let n = 0; n < 12; n++) { const a = Math.random() * 6.283, d = 7 + Math.random() * 9; x = b.home.x + Math.sin(a) * d; z = b.home.z + Math.cos(a) * d; if (Math.hypot(x - px, z - pz) > 8 && Math.hypot(x - px, z - pz) < 17 && Math.hypot(x - b.pos.x, z - b.pos.z) > 6) break; } px = x; pz = z;
    b.safe = { x, z, r }; const y = surface(k, x, z); C.set(x, y, z); k.fx.ring(C, { kind: 'glyph', color: 'safe', radius: r, from: r * 0.7, life: sec, y, gain: 1.6 }); k.fx.light(C, { color: 'safe', radius: r * 2.2, life: sec, gain: 0.7 }); k.game.render.ripple?.(x, z, 1.4); k.game.events.emit('enemies:light', { x, z, r, seconds: sec }); let t = 0, tick = 0;
    while (t < sec) { const dt = yield; t += dt; tick -= dt; b.lamp = 3 + 3 * (t / sec); for (let q = 0; q < 6; q++) { const a = k.game.time * 0.8 + q * 1.047; V.set(x + Math.sin(a) * r, y + 0.4 + (q % 3) * 0.5, z + Math.cos(a) * r); k.marks.dot(V, 0.4, P.safe, 1.6); } V.set(x, y + 3.2, z); k.marks.dot(V, 1.5, P.safe, 0.6); if (tick <= 0) { tick = 0.16; const a = Math.random() * 6.283, d = Math.random() * 21; V.set(b.home.x + Math.sin(a) * d, 0, b.home.z + Math.cos(a) * d); V.y = surface(k, V.x, V.z); if (Math.hypot(V.x - x, V.z - z) > r + 1) k.fx.burst('storm', V, { color: 'moon', count: 0.35 }); k.fx.burst('heal', C, { count: 0.12, spread: r }); } }
    let inside = 0; for (const p of k.game.players) { if (p.downed) continue; if (Math.hypot(p.pos.x - x, p.pos.z - z) < r + 0.25) { inside++; continue; } k.game.entities.damage(p, { amount: 34 * b.power, source: b, type: 'storm', knock: 3, parryable: false }); }
    for (let q = 0; q < 7; q++) { const a = q * 0.9 + i, d = 6 + (q % 3) * 6; V.set(b.home.x + Math.sin(a) * d, 0, b.home.z + Math.cos(a) * d); V.y = surface(k, V.x, V.z); if (Math.hypot(V.x - x, V.z - z) < r + 1.5) continue; B.set(V.x + 1, V.y + 18, V.z); k.fx.beam(B, V, { color: 'moon', width: 1.6, life: 0.3 }); } boom(k, b.home.x, b.home.z, 0.6, 60); if (inside === 2) { kept++; k.fx.ring(C, { color: 'safe', radius: r + 3, life: 0.6 }); k.game.events.emit('enemies:sheltered', { count: kept }); } yield* k.wait(0.45);
  }
  b.safe = null; b.lamp = 0.3; k.game.render.setMood('raid', 2); k.game.events.emit('enemies:eclipse', { boss: b, on: false }); b.locked = false; b.fallFor = 4 + kept; yield* k.wait(0.1); // every circle kept together is a second more with it on its knees
}
function* fallen(b, k, sec) {
  b.down = true; b.lamp = 0.4; b.anim.to(K.reel, 0.35, ease.out); yield* k.wait(0.35); b.anim.to(K.down, 0.55, ease.in); yield* k.wait(0.5); boom(k, b.pos.x, b.pos.z, 0.7, 26); k.fx.burst('tide', b.pos, { scale: 3, count: 2.5, spread: 2 }); k.fx.burst('dust', b.pos, { scale: 3, count: 2, spread: 2 }); k.game.events.emit('enemies:fallen', { boss: b, seconds: sec }); yield* k.wait(sec); b.down = false; b.lamp = 1; b.anim.to(null, 1.1, ease.inOut); yield* k.wait(1.0);
}
// Between attacks it walks: closing, circling, always facing someone. This is when you get your turn.
function* stalk(b, k, c) {
  let t = 0; const sec = TUNE.rest[b.phase] * (0.8 + Math.random() * 0.5), side = Math.random() < 0.5 ? -1 : 1, T = c.near; while (t < sec) { const dt = yield; t += dt; const d = flat(T.pos, b.pos), y = yawTo(b.pos, T.pos), v = d > 13 ? 6 : d > 6.5 ? 3 : d < 4 ? -1.8 : 0; k.face(b, y, d > 5 ? 1.7 : 1.1, dt); b.vf = damp(b.vf, v, 3, dt); b.vs = damp(b.vs, d < 12 ? side * 1.5 : 0, 3, dt); b.pos.x += (Math.sin(b.yaw) * b.vf + Math.cos(b.yaw) * b.vs) * dt; b.pos.z += (Math.cos(b.yaw) * b.vf - Math.sin(b.yaw) * b.vs) * dt; } b.vf = b.vs = 0;
}
function next(b, k) {
  if (!b.entered) return (memory.met ? quickEntrance : entrance)(b, k); const f = b.hp / b.maxHp; if (b.phase === 1 && f <= TUNE.moonAt) return toMoon(b, k); if (b.phase === 2 && (b.seals.done || b.tired > TUNE.tires)) return toMachine(b, k);
  if (b.phase === 3 && !b.stormed && f <= TUNE.stormAt) return eclipse(b, k);
  const c = read(b, k.game); if (!c) return k.wait(0.3); if (b.phase === 2 && b.gaze) { c.near = c.far = b.gaze; c.dNear = c.dFar = flat(b.gaze.pos, b.pos); c.up = [b.gaze]; c.behind = null; }
  if ((b.beat = !b.beat)) return stalk(b, k, c); const a = choose(b, ATTACKS, c, k.game.time); if (!a) return stalk(b, k, c); k.game.events.emit('enemies:attack', { enemy: b, id: a.id }); return a.run(b, k, c);
}
function animate(b, k, dt) {
  const A = b.anim, x = (b.pos.x - b.lx) / (dt || 1), z = (b.pos.z - b.lz) / (dt || 1), sp = A.speed(Math.min(26, Math.hypot(x, z)), dt); b.lx = b.pos.x; b.lz = b.pos.z; A.begin(dt); const run = Math.max(0, Math.min(1, (sp - 7) / 8)), w = Math.min(1, sp / 2.2), back = x * Math.sin(b.yaw) + z * Math.cos(b.yaw) < -0.2 ? -1 : 1; A.phase += sp * dt * (0.8 - run * 0.32) * back; A.drag(b, dt);
  fourLegs(A, w, run, { stride: 0.4 + run * 0.42, bob: 0.09 + run * 0.35 }); const br = Math.sin(A.time * 1.1), s = A.sway; A.off[1] += b.hop + br * 0.03; A.set('chest', br * 0.012); const T = b.gaze || b.eye, dy = T ? Math.max(-1.3, Math.min(1.3, wrap(yawTo(b.pos, T.pos) - b.yaw))) : 0, d = T ? flat(T.pos, b.pos) : 20; b.turnHead = damp(b.turnHead, dy, 3.2, dt); const low = Math.max(0, 1 - d / 16);
  A.set('neck1', 0.02 + low * 0.35 + br * 0.02 + run * 0.35, b.turnHead * 0.3); A.set('neck2', low * 0.3 + run * 0.2, b.turnHead * 0.35, b.turnHead * -0.08); A.set('head', 0.12 + low * 0.25 + Math.sin(A.phase * 2) * 0.03 * w - run * 0.2, b.turnHead * 0.3, Math.sin(A.time * 0.5) * 0.05); A.set('jaw', 0.05 + br * 0.03);
  A.set('earl', 0, Math.sin(A.time * 2.3) > 0.9 ? 0.5 : 0.1, 0.12 + s.x * 0.1); A.set('earr', 0, Math.sin(A.time * 1.9 + 1) > 0.9 ? -0.5 : -0.1, -0.12 - s.x * 0.1); A.set('beard', s.x * 0.3 + br * 0.03, 0, s.z * 0.2); A.set('beard2', s.x * 0.4 + Math.sin(A.time * 1.4) * 0.05, 0, s.z * 0.25); for (let i = 0; i < 3; i++) A.set('tail' + i, s.x * 0.2 - run * 0.25, 0, Math.sin(A.time * 1.6 - i * 0.7) * 0.12 + s.z * 0.15);
  A.set('moon', -0.1, Math.sin(A.time * 0.22) * 0.5); // the wound stays towards the players
  { const j = b.jolt; springs(j, dt); A.add('chest', j.x * 0.1, j.y * 0.08, j.z * 0.1); A.add('neck1', j.x * 0.5, j.y * 0.6, j.z * 0.45); A.add('neck2', j.x * 0.4 - j.vx * 0.012, j.y * 0.5, j.z * 0.4); A.add('head', -j.vx * 0.022, -j.vy * 0.02, -j.vz * 0.02); A.add('moon', j.vx * 0.02, 0, j.vz * 0.02); } // a blow runs up his neck
  A.set('ringa', Math.sin(A.time * 0.4) * 0.15, 0, A.time * 0.35 * b.haste); A.set('ringb', 0, A.time * -0.6 * b.haste, 0.3); A.end(dt);
  // Each hoof that lands rings the water, so the mirror breaks and settles under it.
  const wl = k.game.world.waterLevel ?? -99; if (b.hop > -1 && b.pos.y < wl) for (let n = 0; n < 4; n++) { A.world(HOOF[n], V, 0, -1.1, 0); const wet = V.y < wl + 0.15; if (wet && !b.wet[n]) { k.game.render.ripple?.(V.x, V.z, 0.7 + run * 0.6); V.y = wl; if (sp > 1) k.fx.burst('tide', V, { count: 0.5 + run, scale: 1 + run }); } b.wet[n] = wet; }
  b.mesh.position.copy(b.pos); b.mesh.rotation.y = b.yaw; const i = b.body.inner.userData.u, c = b.body.coatMat.userData.u; b.shine = damp(b.shine, b.lamp, 5, dt); i.uPulse.value = 0.3 + b.shine * 0.4; i.uHit.value = c.uHit.value = b.hurt * 0.5; c.uGone.value = Math.max(b.burn, b.gone); i.uGone.value = b.gone;
  if (b.hop > -9 && b.gone < 0.5 && !b.empty) { A.world('moon', V); k.marks.dot(V, Math.min(5.2, 3.2 + b.shine * 0.6), P.moon, 0.16 + Math.min(3, b.shine) * 0.2, 0.4); }
}
function wide(k, on) { const C = k.game.cameras; for (const r of C.rigs) { const v = C.VIEWS?.[r.view]; if (!v) return; r.dist = on ? Math.max(v.dist, TUNE.camera) : v.dist; r.high = on ? v.high + 1.15 : v.high; } }
function update(b, dt, k) {
  if (!b.watch) wide(k, true); b.before = b.hp;
  b.stagger = 0; b.rate *= Math.exp(-dt / 6); b.hurt = Math.max(0, b.hurt - dt * 7); if (b.phase === 2 && !b.locked) { b.tired += dt; b.call(dt); } if (b.locked) b.invuln = Math.max(b.invuln, 0.1);
  if (b.watch) for (const p of k.game.players) p.invuln = Math.max(p.invuln, 0.2);
  if (b.fallFor && !b.locked && !b.down) { const s = b.fallFor; b.fallFor = 0; b.hop = b.gallop = 0; k.marks.cancel(b.markId); b.markId = null; b.act = fallen(b, k, s); }
  if (!b.act) { b.act = next(b, k); const c = read(b, k.game); b.eye = c?.near || b.eye; } if (b.act.next(dt).done) b.act = null;
  k.keep(b); b.pos.y = damp(b.pos.y, k.game.world.heightAt(b.pos.x, b.pos.z), 8, dt); if (b.phase === 2) b.seals.update(dt); animate(b, k, dt);
}
// Water-born copies. They share Vael's model but are half dissolved and pale.
function createGhosts(b, k) {
  const pool = [], used = [];
  function take(x, z, yaw) { const g = pool.pop() || Object.assign(createBody(true), { pos: new THREE.Vector3(), yaw: 0, height: 5, alive: true }); g.pos.set(x, k.game.world.heightAt(x, z), z); g.yaw = yaw; g.hop = -11; g.fade = 0.34; for (const m of [g.inner, g.coatMat]) { m.color.copy(P.moon); m.roughness = 0.5; } g.anim.to(null, 0.001); g.mesh.visible = true; k.game.render.noReflect?.(g.mesh); k.game.scene.add(g.mesh); used.push(g); g.follow = () => {}; return g; }
  function pose(g, dt, sp) { const A = g.anim, r = sp > 6 ? 1 : 0; A.begin(dt); A.phase += sp * dt * 0.48; if (sp > 0) fourLegs(A, 1, r, { stride: 0.8, bob: 0.4 }); A.set('neck1', 0.3); A.off[1] += g.hop; A.end(dt); g.mesh.position.copy(g.pos); g.mesh.rotation.y = g.yaw; for (const m of [g.inner, g.coatMat]) m.userData.u.uGone.value = g.fade; A.world('moon', V); if (g.hop > -8) k.marks.dot(V, 2.6, P.moon, 0.3 * (1 - g.fade), 0.4); }
  function drop(g) { g.mesh.visible = false; k.game.scene.remove(g.mesh); const i = used.indexOf(g); if (i >= 0) { used.splice(i, 1); pool.push(g); } }
  k.ghost = (x, z, yaw, len, wait) => k.run(function* () {
    const g = take(x, z, yaw), m = k.marks.mark('lane', x, z, len, wait, { yaw, w: 1.7, thin: true }); g.anim.to(K.horns, 0.3); let t = 0; while (t < wait) { const dt = yield; t += dt; g.hop = -11 * (1 - ease.out(Math.min(1, t / (wait * 0.8)))); if (Math.random() < dt * 9) k.fx.burst('tide', g.pos, { scale: 1.8, spread: 1.5 }); pose(g, dt, 0); if (!b.alive) { k.marks.cancel(m); drop(g); return; } }
    const seen = new Set(), v = 30; let d = 0, puff = 0; while (d < len) { const dt = yield; d += v * dt; g.pos.x += Math.sin(yaw) * v * dt; g.pos.z += Math.cos(yaw) * v * dt; g.pos.y = k.game.world.heightAt(g.pos.x, g.pos.z); if (d > len * 0.8) g.fade = 0.34 + (d / len - 0.8) * 4; puff -= dt; if (puff <= 0) { puff = 0.08; k.fx.burst('tide', g.pos, { scale: 1.7, count: 0.7, spread: 1.2 }); } if (b.alive) k.sweep(b, { x: g.pos.x + Math.sin(yaw) * 2, z: g.pos.z + Math.cos(yaw) * 2, reach: 1.7, seen, parry: false, dmg: 18, knock: 7 }); pose(g, dt, v); } drop(g);
  });
  // The second Vael of the duet attack, beside the other player.
  k.twin = (p) => { const a = b.yaw + Math.PI * 0.75, g = take(p.pos.x + Math.sin(a) * 9, p.pos.z + Math.cos(a) * 9, 0); g.yaw = yawTo(g.pos, p.pos); g.over = false; k.run(function* () { while (!g.over) { const dt = yield; g.hop = Math.min(0, g.hop + dt * 11); pose(g, dt, 0); if (b.down || !b.alive) break; } let t = 0; while (t < 0.6) { const dt = yield; t += dt; g.fade = 0.34 + t * 1.2; pose(g, dt, 0); } drop(g); }); g.end = () => { g.over = true; }; return g; };
  return { clear() { for (const g of [...used, ...pool]) g.dispose(); used.length = pool.length = 0; } };
}
function* farewell(b, k) { // Not killed: freed. The moon leaves the antlers, the ember heals to teal, he stands whole, bows to you both and walks into the dawn.
  const M = k.game.render, u = b.body.inner.userData.u, c = b.body.coatMat.userData.u, ember = P.danger.clone(), y0 = b.pos.y, E = k.game.world.level.exit || { x: b.home.x, z: b.home.z - 30 }, mid = { pos: new THREE.Vector3() }, from = b.yaw + 0.5; let t = 0, tick = 0, step = 0, away = 0;
  const seat = new THREE.Vector3(), head = new THREE.Vector3(); mid.pos.lerpVectors(k.game.players[0].pos, k.game.players[1].pos, 0.5); if (flat(mid.pos, b.pos) < 6) { mid.pos.x = b.pos.x + Math.sin(b.yaw) * 9; mid.pos.z = b.pos.z + Math.cos(b.yaw) * 9; } b.eye = mid; b.gaze = null; b.phase = 1; b.haste = 1; const back = yawTo(b.pos, mid.pos);
  const free = look(b, k, (cam, s, side) => {
    const q = ease.inOut(Math.max(0, Math.min(1, (s - 4.6) / 2.4))), a = from + (wrap(back - from)) * q + side * 0.14, d = 16 - q * 2.5; seat.set(b.home2.x + Math.sin(a) * d, 0, b.home2.z + Math.cos(a) * d); seat.y = Math.max(y0 + 3 - q * 1.2, k.game.world.heightAt(seat.x, seat.z) + 0.7); cam.position.copy(seat);
    head.set(b.home2.x + (b.pos.x - b.home2.x) * 0.8, y0 + 4 + q * 1.4 + Math.max(0, Math.min(1, (s - 3) / 2)) * (1 - q) * 4, b.home2.z + (b.pos.z - b.home2.z) * 0.8); cam.lookAt(head);
  }); b.free = free; k.fx.ring(b.pos, { color: 'moon', radius: 24, life: 2 }); boom(k, b.pos.x, b.pos.z, 1, 40); b.anim.to(K.reel, 0.7, ease.out); b.lamp = 2.4;
  while (t < 15.2 && !(t > 3 && k.game.input.players.some((p) => p.jump.pressed))) {
    const dt = yield; t += dt; tick -= dt; b.hurt = 0;
    if (step === 0 && t > 1.1) { step = 1; b.anim.to(K.down, 1.1, ease.inOut); }
    if (step === 1 && t > 3) { step = 2; M.setMood('dusk', 8); }
    if (step === 2 && t > 5.2) { step = 3; k.heal(b.pos.x, b.pos.z, 40); k.fx.ring(b.pos, { color: 'safe', radius: 24, life: 2.6 }); k.fx.burst('heal', V.copy(b.pos), { count: 5, scale: 2.4, spread: 2.5 }); b.anim.to(null, 1.9, ease.inOut); k.game.events.emit('enemies:risen', { boss: b }); }
    if (step === 3 && t > 8) { step = 4; b.anim.to(K.bow, 1.1, ease.inOut); say(k)('Vael is free', 4); }
    if (step === 4 && t > 10.2) { step = 5; b.anim.to(null, 1.2, ease.inOut); b.eye = null; k.game.events.emit('enemies:freed', { boss: b }); }
    const healed = Math.max(0, Math.min(1, (t - 3.4) / 2.6)); b.burn = Math.min(b.burn, 0.4 * (1 - healed)); u.uGlow.value.lerpColors(ember, P.safe, healed); u.uGlowCore.value.lerpColors(P.sun, P.foam, healed); c.uGlow.value.copy(P.safe); c.uEdge.value = 3; c.uRim.value.copy(P.safe).multiplyScalar(0.25 * healed); b.lamp = t < 3 ? 2.4 : 1.1;
    if (step === 3) k.face(b, back, 0.9, dt);
    if (step === 5) { away = damp(away, 3.4, 1.4, dt); k.face(b, yawTo(b.pos, E), 1.1, dt); b.pos.x += Math.sin(b.yaw) * away * dt; b.pos.z += Math.cos(b.yaw) * away * dt; b.gone = Math.max(0, (t - 12.4) / 2.6); }
    b.lift = Math.max(0, t - 3.2) ** 2 * 0.6;
    if (tick <= 0) { tick = 0.1; V.set(b.pos.x + (Math.random() - 0.5) * 3, b.pos.y + 1 + Math.random() * 4, b.pos.z + (Math.random() - 0.5) * 5); if (t < 3) k.fx.burst('ember', V, { count: 0.5, scale: 1.3 }); else if (t < 6.5 || b.gone > 0) k.fx.burst('heal', V, { count: 0.4 + b.gone, scale: 1.4 }); }
    b.empty = b.lift > 0.4; animate(b, k, dt); const m = b.anim.moonBone; if (b.lift > 0) { m.position.y += b.lift; if (b.lift > 26) m.scale.setScalar(0.001); else { m.updateWorldMatrix(true, false); C.setFromMatrixPosition(m.matrixWorld); k.marks.dot(C, 3.6 + b.lift * 0.12, P.safe, 0.8, 0.4); } }
  }
  if (step < 5) { k.game.events.emit('enemies:freed', { boss: b }); k.heal(b.pos.x, b.pos.z, 40); M.setMood('dusk', 2); } free(); b.free = null; k.game.scene.remove(b.mesh); b.ghosts.clear(); b.seals.clear(); b.body.dispose();
}
let ready = null; // built while the level loads, used by the first spawn
export const VAEL = {
  prepare(game) { ready ||= createBody(false, game.render.noReflect); return ready.mesh; },
  boss: true, name: 'Vael, the Moon-Drowned Stag', hp: TUNE.hp, essence: 200, scrap: 100, update,
  spawn(game, k, x, z, opts, { register }) {
    const body = ready || createBody(false, game.render.noReflect), hp = TUNE.hp * (opts.power ?? 1);
    const b = game.entities.add({ team: 'enemy', kind: 'boss-stag', isBoss: true, hp, maxHp: hp, radius: 2.2, height: 5.5, def: VAEL, T: VAEL, power: (opts.power ?? 1) * TUNE.dmg * (game.save.data.gentle ? TUNE.gentle : 1) * Math.max(0.7, 1 - 0.1 * Math.max(0, memory.losses - 1)), mesh: body.mesh, body, anim: body.anim, stagger: 0, phase: 1, haste: 1, lamp: 1, shine: 1, hop: -13, gallop: 0, burn: 0, gone: 0, lift: 0, hurt: 0, fallFor: 0, rate: 0, tired: 0, callIn: 4, adds: [], vf: 0, vs: 0, turnHead: 0, wet: [], ready: {}, arena: TUNE.arena, home: { x, z }, act: null, path: null, slot: null, name: VAEL.name, reward: { essence: VAEL.essence, scrap: VAEL.scrap } });
    ready = null; b.pos.set(x, game.world.heightAt(x, z), z); b.lx = x; b.lz = z; const c = read(b, game); b.yaw = c ? yawTo(b.pos, c.near.pos) : 0; b.invuln = 0.5; b.anim.moonBone = body.mesh.skeleton.bones.find((q) => q.name === 'moon'); b.mesh.position.copy(b.pos).y -= 20; b.mesh.userData.waterline = game.world.waterLevel ?? -1e3; game.scene.add(b.mesh); const leave = register(b);
    k.say = say(k); k.heal = (hx, hz, r) => game.world.heal?.(hx, hz, r); k.slow = k.links.slow; k.keep = (e) => { const dx = e.pos.x - b.home.x, dz = e.pos.z - b.home.z, d = Math.hypot(dx, dz), R = b.arena - 2; if (d > R) { e.pos.x = b.home.x + dx / d * R; e.pos.z = b.home.z + dz / d * R; } };
    b.ghosts = createGhosts(b, k); b.seals = createSeals(b, k);
    // Wears down the shared guard (job 4). When it breaks, Vael falls and everyone gets a window.
    const own = game.combat.status?.of?.(b); if (own) { own.guardMax = own.guard = TUNE.guard; own.calm = own.open = own.mark = 0; }
    b.crack = (n) => { const f = b.fx; if (f?.guardMax && !(f.open > 0)) f.guard = Math.max(1, f.guard - n); };
    b.jolt = jolt();
    b.onHit = (h) => {
      if (h.type !== 'tick' && h.source?.pos) { direction(b, h); take(b, h, 0.5); b.jolt.still = 0; }
      // The shared code has already taken the full amount and stopped at zero, so work from the health before the blow.
      b.hurt = 1; const was = b.before ?? b.maxHp; if (b.down) b.hp = was - h.amount * TUNE.exposed; else { b.rate += h.amount / 6; const hide = Math.min(1, TUNE.press / Math.max(1, b.rate)) ** 0.6; b.hp = was - h.amount * (b.phase === 2 ? TUNE.shield + TUNE.perSeal * b.seals.lit : TUNE.armour) * hide; }
      // While the moon is wide open, anything thrown from range bites deeper: the Bonesinger's moment.
      const s = h.source?.player || h.source; if (b.lamp > 1.9 && !b.down && s?.kind === 'player' && flat(s.pos, b.pos) > 7) { b.crack(55); b.anim.world('moon', V); k.fx.burst('glass', V, { color: 'moon', count: 0.7 }); }
      const floor = b.phase === 1 ? TUNE.moonAt : b.phase === 2 ? TUNE.machineAt : b.stormed ? 0 : TUNE.stormAt; b.hp = Math.max(floor ? b.maxHp * floor - 1 : 0, b.hp); b.before = b.hp;
    };
    const offs = [game.events.on('combat:open', ({ target }) => { if (target === b && !b.locked && !b.down) b.fallFor = TUNE.fall; }), game.events.on('spell:combo', () => { if (b.alive && !b.locked && !b.down) { b.crack(45); b.hurt = 1.6; k.fx.ring(b.pos, { color: 'gold', radius: 5, life: 0.4 }); } }), game.events.on('wipe', () => { if (b.alive) { memory.losses++; if (memory.losses >= 5) game.events.emit('enemies:struggle', { losses: memory.losses }); } })];
    b.off = () => { for (const f of offs) f(); offs.length = 0; };
    // The drowned come to the gaze: small things to pull together, and trouble for whoever is climbing.
    b.call = (dt) => { b.adds = b.adds.filter((e) => e.alive); b.callIn -= dt; if (b.callIn > 0 || b.adds.length >= 2) return; b.callIn = 16; const a = Math.random() * 6.283; for (let i = 0; i < 2; i++) { const e = game.enemies.spawn('husk', b.home.x + Math.sin(a + i * 0.5) * 16, b.home.z + Math.cos(a + i * 0.5) * 16, { power: 0.6 }); e.reward = { essence: 0, scrap: 0 }; e.def = Object.assign(Object.create(e.def), e.reward); b.adds.push(e); } };
    b.dismiss = () => { for (const e of b.adds) if (e.alive) { e.invuln = 0; game.entities.damage(e, { amount: 1e6, source: null, type: 'tide', parryable: false }); } b.adds = []; };
    b.onDeath = () => { memory.losses = 0; b.off(); wide(k, false); b.dismiss(); b.home2 = { x: b.pos.x, z: b.pos.z }; leave(); k.marks.cancel(b.markId); game.entities.remove(b); b.act = null; b.gaze = null; b.dying = true; k.slow(0.2, 1.2); k.run(() => farewell(b, k)); };
    b.dispose = () => { b.off(); wide(k, false); game.render.tide?.(0); b.free?.(); b.ghosts.clear(); b.seals.clear(); b.body.dispose(); };
    k.boss = b; return b;
  },
  memory, cleanup() { ready?.dispose(); ready = null; disposeBlueprint(); },
};
