// Vael's attacks as data. weight(c) reads the situation: c = { near, far, dNear, dFar, behind, reviving, phase, up }. 0 means never.
// Each run is a generator in game time. Durations are divided by b.haste, which rises in the last phase; the star always stays at 0.35 s.
import * as THREE from 'three';
import { PALETTE as P, ease } from '../../core/art.js';
import { POSES as K } from './poses.js';
import { flat, yawTo, wrap, FLASH } from '../mob.js';
const V = new THREE.Vector3(), B = new THREE.Vector3(), UP = new THREE.Vector3(0, 1, 0);
const ground = (k, x, z) => Math.max(k.game.world.heightAt(x, z), k.game.world.waterLevel ?? -99); // effects sit on the water, not on its bed
const boom = (k, x, z, force, r = 14) => { for (const p of k.game.players) { const d = Math.hypot(p.pos.x - x, p.pos.z - z); if (d < r) { k.game.cameras.shake(p.index, force * (1 - d / r * 0.7)); k.game.input.rumble(p.index, force * 0.7, 160); } } };

function* turnTo(b, k, at, rate, sec) { let t = 0; while (t < sec && Math.abs(wrap(yawTo(b.pos, at) - b.yaw)) > 0.1) { const dt = yield; t += dt; k.face(b, yawTo(b.pos, at), rate, dt); } }
// Antler sweep. Heavy, level, and the clearest thing to block in the game.
export function* sweep(b, k, T, left, o = {}) {
  const wind = Math.max(1.0, (o.wind ?? 1.0) / b.haste); b.anim.to(left ? K.windL : K.windR, wind * 0.6, ease.out); let t = 0, told = false, shown = false; k.warn(b, T);
  while (t < wind) {
    const dt = yield; t += dt; if (!shown) k.face(b, yawTo(b.pos, T.pos), 3, dt); if (!shown && t > wind + 0.13 - 0.8) { shown = true; k.marks.fan(b.pos.x + Math.sin(b.yaw) * 1.2, b.pos.z + Math.cos(b.yaw) * 1.2, 7, b.yaw, 1.25, 0.8); } // from here he no longer turns, so what the ground shows is true
    if (!told && t > wind + 0.13 - FLASH) { told = true; k.tell(b, 'head', 5, T, left ? 3.1 : -3.1, 2.6, 0.6); }
  }
  b.anim.to(left ? K.sweepL : K.sweepR, 0.17, ease.out); t = 0; while (t < 0.13) { const dt = yield; t += dt; k.go(b, 9, dt); }
  const r = k.sweep(b, { reach: 6.6, arc: 1.25, dmg: 22, knock: 7, tall: 3.4 }); arc(b, k, left); boom(k, b.pos.x, b.pos.z, 0.35); if (r === 'parry') {  b.anim.to(K.reel, 0.2, ease.out); yield* k.wait(1.1); return r; } yield* k.wait(o.chain ? 0.12 : 0.5); return r;
}
function arc(b, k, left) { V.set(b.pos.x + Math.sin(b.yaw) * 1.5, b.pos.y + 1.5, b.pos.z + Math.cos(b.yaw) * 1.5); k.fx.slash(V, b.yaw, { color: 'moon', radius: 7, life: 0.3, flip: !left, tilt: 0.05 }); V.x += Math.sin(b.yaw) * 4; V.z += Math.cos(b.yaw) * 4; V.y = b.pos.y + 0.2; k.fx.burst('tide', V, { count: 1.5, scale: 1.8 }); }

function* sweeps(b, k, c) { const L = Math.random() < 0.5; yield* turnTo(b, k, c.near.pos, 2.4, 0.7); const r = yield* sweep(b, k, c.near, L, { chain: b.phase > 1 || Math.random() < 0.4 }); if (r === 'parry') return; if (b.phase > 1 || Math.random() < 0.35) { if ((yield* sweep(b, k, c.near, !L, { wind: 0.74, chain: b.phase > 2 })) === 'parry') return; if (b.phase > 2) yield* sweep(b, k, c.near, L, { wind: 0.95 }); } b.anim.to(null, 0.6); yield* k.wait(0.45); }

// Mirrors and frozen waves are registered with job 4's projectiles. The same test answers for a charge or a beam.
const A0 = new THREE.Vector3(), PROBE = { team: 'enemy', amount: 0, pos: null, vel: new THREE.Vector3() }; function blocked(k, a, z) { PROBE.pos = z; PROBE.vel.subVectors(z, a); for (const q of k.game.combat.projectiles?.shields || []) { const r = q.block(a, z, PROBE); if (r) return r; } return null; }
function* crash(b, k) { b.gallop = 0; b.crack(420); V.set(b.pos.x + Math.sin(b.yaw) * 3, b.pos.y + 1.5, b.pos.z + Math.cos(b.yaw) * 3); k.fx.burst('glass', V, { color: 'foam', count: 4, scale: 2 }); k.fx.burst('tide', V, { count: 3, scale: 2.4 }); boom(k, V.x, V.z, 1, 30); k.game.events.emit('enemies:answered', { boss: b, how: 'wave' }); b.anim.to(K.reel, 0.2, ease.out); yield* k.wait(2.2); b.anim.to(null, 0.8); yield* k.wait(0.6); }
function* charge(b, k, c, times = b.phase > 2 ? 2 : 1) {
  for (let n = 0; n < times; n++) {
    const T = n ? c.near : c.far; yield* turnTo(b, k, T.pos, 2.8, 0.9); b.anim.to(K.paw, 0.4); k.warn(b, T); let t = 0; const w0 = 0.55 / b.haste; while (t < w0) { const dt = yield; t += dt; k.face(b, yawTo(b.pos, T.pos), 2.4, dt); }
    const s = Math.sin(b.yaw), z = Math.cos(b.yaw), len = lane(b, 32), w = 2.3, wait = Math.max(0.75, 0.85 / b.haste); const m = k.marks.mark('lane', b.pos.x, b.pos.z, len, wait, { yaw: b.yaw, w }); b.markId = m; t = 0; let paw = 0; while (t < wait) { const dt = yield; t += dt; paw -= dt; if (paw <= 0) { paw = 0.28; b.anim.world('fl3', V, 0, -1, 0); k.fx.burst('dust', V, { scale: 1.8 }); k.fx.burst('tide', V, {}); } }
    b.markId = null; b.anim.to(K.horns, 0.18); const seen = new Set(), v = 25 * b.haste; let gone = 0, puff = 0; b.gallop = 1; while (gone < len) { const dt = yield, step = Math.min(v * dt, len - gone); gone += step; A0.set(b.pos.x, b.pos.y + 1, b.pos.z); b.pos.x += s * step; b.pos.z += z * step; if (gone > 3 && blocked(k, A0, V.set(b.pos.x + s * 3, b.pos.y + 1, b.pos.z + z * 3)) === 'stop') { yield* crash(b, k); return; } puff -= dt; if (puff <= 0) { puff = 0.07; k.fx.burst('tide', b.pos, { scale: 1.9, count: 0.8, spread: 1.4 }); boom(k, b.pos.x, b.pos.z, 0.14, 12); } k.sweep(b, { x: b.pos.x + s * 2, z: b.pos.z + z * 2, reach: 2.3, seen, parry: false, dmg: 28, knock: 9 }); if (step <= 0) break; }
    b.gallop = 0; b.anim.to(K.stomp, 0.2); k.fx.burst('dust', b.pos, { scale: 2.6, count: 2 }); t = 0; while (t < 0.35) { const dt = yield; t += dt; const q = 7 * (1 - t / 0.35) * dt; b.pos.x += s * q; b.pos.z += z * q; k.keep(b); } b.anim.to(null, 0.4); yield* k.wait(n + 1 < times ? 0.1 : 0.55);
  }
}
const lane = (b, max) => { const s = Math.sin(b.yaw), c = Math.cos(b.yaw), ox = b.pos.x - b.home.x, oz = b.pos.z - b.home.z, d = ox * s + oz * c, R = b.arena - 2.5; return Math.max(6, Math.min(max, -d + Math.sqrt(Math.max(0, d * d - (ox * ox + oz * oz - R * R))))); };

// Hooves down: a disc to leave, then a wave along the water to jump.
function* stomp(b, k, c) {
  yield* turnTo(b, k, c.near.pos, 2.4, 0.6); const n = b.phase > 2 ? 3 : b.phase > 1 ? 2 : 1; k.warn(b, c.near);
  for (let i = 0; i < n; i++) {
    const wind = Math.max(1.12, (i ? 1.1 : 1.15) / b.haste); b.anim.to(K.rear, wind * 0.72, ease.out); let t = 0; while (t < wind * 0.35) { const dt = yield; t += dt; k.face(b, yawTo(b.pos, c.near.pos), 1.6, dt); }
    const x = b.pos.x + Math.sin(b.yaw) * 2.6, z = b.pos.z + Math.cos(b.yaw) * 2.6; b.markId = k.marks.mark('disc', x, z, 4, wind * 0.65); yield* k.wait(wind * 0.65 - 0.12); b.anim.to(K.stomp, 0.13, ease.in); yield* k.wait(0.12); b.markId = null;
    k.sweep(b, { x, z, reach: 4, parry: false, dmg: 24, knock: 8, tall: 1.5 }); V.set(x, ground(k, x, z) + 0.2, z); k.fx.burst('tide', V, { scale: 3, count: 2.4 }); k.fx.burst('dust', V, { scale: 3, count: 2 }); k.fx.ring(V, { color: 'moon', radius: 6, life: 0.5 }); boom(k, x, z, 0.8, 26); wave(b, k, x, z, 20, 1.5); yield* k.wait(0.28);
  }
  b.anim.to(null, 0.6); yield* k.wait(0.6);
}
function wave(b, k, x, z, r, sec) { const seen = new Set(), y = ground(k, x, z); let t = 0; k.marks.mark('wave', x, z, r, sec, { w: 0.9 }); k.run(function* () { while (t < sec) { t += yield; const e = r * t / sec; if (e > 3.5) k.sweep(b, { x, z, reach: e + 0.1, inner: e - 0.45, y, tall: 0.5, seen, parry: false, dmg: 13, knock: 4 }); } }); }

// The moon opens, and pieces of its light come down where you are about to be.
function* moonfall(b, k, c) {
  b.anim.to(K.call, 0.7, ease.out); b.lamp = 2.4; k.warn(b, c.near); k.warn(b, c.far); yield* k.wait(0.6); const n = 4 + b.phase * 2, up = c.up;
  for (let i = 0; i < n; i++) { const p = (c.reviving && i % 2) ? c.reviving : up[i % up.length], lead = i % 3 === 2 ? 0 : 0.55, a = Math.random() * 6.28, q = Math.random() * 1.3; fall(b, k, p.pos.x + p.vel.x * lead + Math.cos(a) * q, p.pos.z + p.vel.z * lead + Math.sin(a) * q, 2.5, (c.reviving ? 1.25 : 1.0) / Math.min(1.15, b.haste)); yield* k.wait(0.36 / b.haste); }
  yield* k.wait(0.5); b.lamp = 1; b.anim.to(null, 0.7); yield* k.wait(0.6);
}
function fall(b, k, x, z, r, sec) { const y = ground(k, x, z); k.marks.mark('disc', x, z, r, sec); k.after(sec, () => { if (!b.alive) return; k.sweep(b, { x, z, reach: r, parry: false, dmg: 17, knock: 4 }); V.set(x, y + 0.1, z); B.set(x + 1.5, y + 17, z - 2); k.fx.beam(B, V, { color: 'moon', width: 2.2, life: 0.32 }); k.fx.burst('storm', V, { color: 'moon', scale: 1.6 }); k.fx.ring(V, { color: 'moon', radius: r * 1.3, life: 0.4 }); k.fx.ring(V, { kind: 'scorch', color: 'moon', radius: r * 0.8, life: 1.6 }); k.marks.flash(V, 2.4, null, 0.16); boom(k, x, z, 0.3, 8); }); }

// Reflections of Vael climb out of the pool and run you down. Only the lanes are real.
function* reflections(b, k, c) {
  b.anim.to(K.drink, 0.8, ease.inOut); yield* k.wait(0.7); const n = b.phase > 2 ? 4 : 2 + (b.phase > 1); k.fx.ring(b.pos, { kind: 'puddle', color: 'waterDeep', radius: 6, life: 2 });
  for (let i = 0; i < n; i++) { const T = c.up[i % c.up.length], a = Math.random() * 6.283, R = b.arena - 2, x = b.home.x + Math.cos(a) * R, z = b.home.z + Math.sin(a) * R; k.warn({ pos: V.set(x, 0, z) }, T); k.ghost(x, z, Math.atan2(T.pos.x + T.vel.x * 0.4 - x, T.pos.z + T.vel.z * 0.4 - z), R * 2 - 3, 1.25 / Math.min(1.2, b.haste)); yield* k.wait(1.25 / b.haste); }
  b.anim.to(null, 0.8); yield* k.wait(0.7);
}
function* kick(b, k, c) {
  const T = c.behind, wind = 0.8; b.anim.to(K.kickback, wind * 0.7, ease.out); k.marks.fan(b.pos.x, b.pos.z, 6.6, b.yaw + Math.PI, 0.85, wind + 0.08); let t = 0, told = false; k.warn(b, T); while (t < wind) { t += yield; if (!told && t > wind + 0.08 - FLASH) { told = true; k.tell(b, 'hr3', 2.4, T, 0, -1, -0.3); } } b.anim.to(K.kick, 0.12, ease.out); yield* k.wait(0.08);
  const r = k.sweep(b, { reach: 6.2, arc: 0.85, yaw: b.yaw + Math.PI, dmg: 20, knock: 10 }); V.copy(b.pos); V.x -= Math.sin(b.yaw) * 4; V.z -= Math.cos(b.yaw) * 4; V.y += 1.2; k.fx.burst('tide', V, { scale: 2 }); if (r === 'parry') {  b.anim.to(K.reel, 0.25); yield* k.wait(1); return; } yield* k.wait(0.3); b.anim.to(null, 0.5); yield* k.wait(0.4);
}
// A leap onto whoever thought they were far enough away.
function* pounce(b, k, c) {
  const T = c.far; yield* turnTo(b, k, T.pos, 3, 0.7); b.anim.to(K.crouch, 0.5, ease.out); k.warn(b, T); yield* k.wait(0.6 / b.haste); const x0 = b.pos.x, z0 = b.pos.z; let tx = T.pos.x + T.vel.x * 0.5, tz = T.pos.z + T.vel.z * 0.5; const d = Math.hypot(tx - b.home.x, tz - b.home.z), R = b.arena - 4; if (d > R) { tx = b.home.x + (tx - b.home.x) * R / d; tz = b.home.z + (tz - b.home.z) * R / d; } const air = 1.05; b.markId = k.marks.mark('disc', tx, tz, 5, air); b.anim.to(K.leap, 0.25); k.fx.burst('tide', b.pos, { scale: 3, count: 2 });
  let t = 0, land = false; const y = Math.atan2(tx - x0, tz - z0); while (t < air) { const dt = yield; t += dt; const q = Math.min(1, t / air); b.pos.x = x0 + (tx - x0) * q; b.pos.z = z0 + (tz - z0) * q; b.hop = Math.sin(Math.PI * q ** 0.85) * 6.5; k.face(b, y, 4, dt); if (!land && q > 0.84) { land = true; b.anim.to(K.stomp, 0.16); } } b.hop = 0; b.markId = null;
  k.sweep(b, { x: tx, z: tz, reach: 5, parry: false, dmg: 28, knock: 9 }); V.set(tx, b.pos.y + 0.2, tz); k.fx.burst('tide', V, { scale: 3.4, count: 3 }); k.fx.burst('dust', V, { scale: 3, count: 2 }); boom(k, tx, tz, 1, 26); wave(b, k, tx, tz, 16, 1.25); yield* k.wait(0.5); b.anim.to(null, 0.6); yield* k.wait(0.5);
}
// Shards of moon, slow enough to send back.
function* shards(b, k, c) {
  b.lamp = 2; b.anim.to(K.call, 0.6); k.warn(b, c.far); yield* k.wait(0.75 / b.haste); b.anim.to(K.gaze, 0.3); const n = b.phase > 2 ? 8 : 5; for (let i = 0; i < n; i++) { const T = c.up[i % c.up.length]; b.anim.world('moon', V, 0, 0, 1.3); const y = yawTo(V, T.pos) + (i % 2 ? 0.5 : -0.5); B.set(Math.sin(y) * 7, 2.4, Math.cos(y) * 7); k.marks.flash(V, 1.6, null, 0.2); k.shoot({ pos: V, vel: B, source: b, amount: 10 * b.power, turn: 1.7, target: T, glow: 0.75, radius: 0.5, life: 6 }); yield* k.wait(0.24); } b.lamp = 1; b.anim.to(null, 0.6); yield* k.wait(0.6);
}
// The moon's beam drags across the water. Go through it with a dodge, or stay behind Vael.
function* beam(b, k, c) {
  const T = c.near, dir = wrap(yawTo(b.pos, T.pos) - b.yaw) > 0 ? 1 : -1; b.anim.to(K.gaze, 0.7); b.lamp = 2.6; k.warn(b, T); yield* turnTo(b, k, T.pos, 2.5, 0.5); const start = b.yaw - dir * 1.0, len = 24; let t = 0; while (t < 0.5) { const dt = yield; t += dt; k.face(b, start, 2.6, dt); }
  b.markId = k.marks.mark('cone', b.pos.x, b.pos.z, len, 0.8, { yaw: b.yaw + dir * 0.14, w: 0.16 }); yield* k.wait(0.8); b.markId = null; const sec = 2.3 / b.haste, a0 = b.yaw, tick = new Map(); let fxT = 0; t = 0;
  while (t < sec) { const dt = yield; t += dt; b.yaw = a0 + dir * 2.5 * ease.inOut(t / sec); const s = Math.sin(b.yaw), z = Math.cos(b.yaw); fxT -= dt; if (fxT <= 0) { fxT = 0.05; let hit = null; for (let i = 1; i <= 6 && !hit; i++) { A0.set(b.pos.x + s * len * (i - 1) / 6, 0, b.pos.z + z * len * (i - 1) / 6); A0.y = ground(k, A0.x, A0.z) + 1; V.set(b.pos.x + s * len * i / 6, 0, b.pos.z + z * len * i / 6); V.y = ground(k, V.x, V.z) + 1; hit = blocked(k, A0, V); } if (hit === 'reflect') { b.anim.world('moon', B); k.fx.beam(V, B, { color: 'safe', width: 1.4, life: 0.5 }); k.fx.burst('glass', B, { color: 'moon', count: 3, scale: 2 }); b.crack(420); k.game.events.emit('enemies:answered', { boss: b, how: 'mirror' }); b.lamp = 0.4; b.anim.to(K.reel, 0.2, ease.out); yield* k.wait(2); b.lamp = 1; b.anim.to(null, 0.8); return; } b.anim.world('moon', V, 0, 0, 1.2); B.set(b.pos.x + s * len, ground(k, b.pos.x + s * len, b.pos.z + z * len) + 0.3, b.pos.z + z * len); k.fx.beam(V, B, { color: 'moon', width: 0.55, life: 0.09 }); for (let i = 1; i <= 4; i++) { V.set(b.pos.x + s * len * i / 4, 0, b.pos.z + z * len * i / 4); V.y = ground(k, V.x, V.z) + 0.15; k.fx.burst('tide', V, { count: 0.4, scale: 1.2 }); } }
    b.anim.world('moon', V, 0, 0, 1.2); for (let i = 1; i <= 14; i++) { B.set(b.pos.x + s * len * i / 14, 0, b.pos.z + z * len * i / 14); B.y = ground(k, B.x, B.z) + 0.35; k.marks.dot(B, 0.85, P.moon, 1.5); }
    for (const p of c.up) { const dx = p.pos.x - b.pos.x, dz = p.pos.z - b.pos.z, f = dx * s + dz * z, side = Math.abs(dx * z - dz * s); if (f > 1 && f < len && side < 0.95 && !(tick.get(p) > t)) { const r = k.game.entities.damage(p, { amount: 14 * b.power, source: b, type: 'physical', knock: 3, parryable: false }); if (r !== 'miss') tick.set(p, t + 0.6); } } }
  b.lamp = 1; b.anim.to(null, 0.6); yield* k.wait(0.6);
}
// Vael splits in two and strikes both of you on the same beat. Block together and it falls.
export function* duet(b, k, c) {
  const [A, C] = c.near.index === 0 ? [c.near, c.far] : [c.far, c.near]; b.anim.to(K.call, 0.6, ease.out); b.lamp = 3; k.say('Both of you, block as one'); yield* k.wait(0.9); const T = c.near, O = T === A ? C : A;
  const g = k.twin(O); yield* turnTo(b, k, T.pos, 4, 0.6); const L = Math.random() < 0.5, wind = 1.25, rings = [T, O].map((p) => k.marks.under(p, 1.7, wind + 0.08)); b.anim.to(L ? K.windL : K.windR, 0.8, ease.out); g.anim.to(L ? K.windR : K.windL, 0.8, ease.out); let t = 0, told = false; const got = new Set(), keep = ({ target, hit }) => { if (hit.duet) got.add(target); }, o1 = k.game.events.on('block', keep), o2 = k.game.events.on('parry', keep), off = () => { o1(); o2(); };
  while (t < wind) { const dt = yield; t += dt; for (const f of rings) f(); for (const [e, p] of [[b, T], [g, O]]) { const y = yawTo(e.pos, p.pos), d = flat(e.pos, p.pos); if (t < wind - 0.1) { k.face(e, y, 4.5, dt); const q = Math.max(-1, Math.min(1, d - 5)) * 11 * dt; e.pos.x += Math.sin(y) * q; e.pos.z += Math.cos(y) * q; } } g.follow(); if (!told && t > wind + 0.08 - FLASH) { told = true; for (const e of [b, g]) { e.anim.world('head', V, (e === b) === L ? 3.1 : -3.1, 2.6, 0.6); k.marks.flash(V, 5); } for (const p of [T, O]) { V.copy(p.pos).y += 2.6; k.marks.flash(V, 0.9, (o) => { o.copy(p.pos).y += 2.6; }); } k.game.events.emit('enemies:tell', { enemy: b }); } }
  b.anim.to(L ? K.sweepL : K.sweepR, 0.15, ease.out); g.anim.to(L ? K.sweepR : K.sweepL, 0.15, ease.out); yield* k.wait(0.08); for (const p of [T, O]) if (!p.downed) k.game.entities.damage(p, { amount: 32 * b.power, source: b, type: 'physical', knock: 8, parryable: true, duet: true }); off(); arc(b, k, L); boom(k, b.pos.x, b.pos.z, 0.7, 30); g.end();
  b.lamp = 1; b.stagger = 0; if (got.size === 2) { k.say('Struck as one'); k.game.events.emit('enemies:duet', {}); k.slow(0.25, 0.6); V.lerpVectors(T.pos, O.pos, 0.5); V.y += 1; k.fx.ring(V, { color: 'safe', radius: 12, life: 0.8 }); k.fx.burst('parry', V, { scale: 2 }); b.fallFor = 7; return; } yield* k.wait(0.5); b.anim.to(null, 0.6); yield* k.wait(0.5);
}

export const ATTACKS = [
  { id: 'sweep', cd: 2, weight: (c) => (c.dNear < 9 ? 5 : 0), run: sweeps },
  { id: 'kick', cd: 5, weight: (c) => (c.behind ? 9 : 0), run: kick },
  { id: 'stomp', cd: 9, weight: (c) => (c.dNear < 8 ? 3 : 0), run: stomp },
  { id: 'charge', cd: 9, weight: (c) => (c.dFar > 9 ? 4 : 0.6), run: charge },
  { id: 'moonfall', cd: 16, weight: (c) => (c.reviving ? 8 : 2), run: moonfall },
  { id: 'reflections', cd: 24, weight: () => 2.4, run: reflections },
  { id: 'shards', cd: 14, weight: (c) => (c.dFar > 10 ? 3 : 1), run: shards },
  { id: 'pounce', cd: 13, phase: 2, weight: (c) => (c.dFar > 11 ? 5 : 0.4), run: pounce },
  { id: 'beam', cd: 20, phase: 2, weight: (c) => (c.dNear > 5 ? 2.6 : 1), run: beam },
  { id: 'duet', cd: 32, phase: 3, weight: (c) => (c.up.length === 2 && !c.reviving ? 7 : 0), run: duet },
];
export { boom, UP };
