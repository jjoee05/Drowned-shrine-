// The effects interface, shared with every other module as game.combat.fx. See README.md in this folder.
import * as THREE from 'three';
import { createParticles } from './particles.js';
import { createStrips } from './strips.js';
import { createDecals } from './decals.js';
import { createShapes, createFlashes } from './shapes.js';
import { createHorns } from './horns.js';
import { BURSTS } from './presets.js';

export function createFx(game) {
  const parts = createParticles(game), strips = createStrips(game), decals = createDecals(game), horns = createHorns(game), shapes = createShapes(game), flashes = createFlashes(game);
  const X = new THREE.Vector3(), Z = new THREE.Vector3(), P = new THREE.Vector3(), Q = new THREE.Vector3(), zero = new THREE.Vector3();
  const rnd = (a, b) => a + Math.random() * (b - a);

  function burst(kind, pos, o = zero) {
    const layers = BURSTS[kind] || BURSTS.spark, scale = o.scale || 1, count = o.count || 1, dir = o.dir || zero, floor = game.world?.heightAt ? game.world.heightAt(pos.x, pos.z) : 0;
    if (layers.light && (o.count ?? 1) >= 0.5) { const r = layers.light * Math.sqrt(scale * count); light(pos, { color: o.color ?? layers[0].color, radius: r, life: 0.45 * Math.max(0.35, api.pace()), gain: 0.27 }); }
    for (const L of layers) {
      const n = Math.max(1, Math.round(L.n * count)), big = L.shape === 'bubble' ? Math.min(0.9, scale) : L.shape === 'spark' ? Math.min(1.3, scale) : scale, /* water stays drops, however big the splash */ quick = L.speed[1] === 0 ? Math.max(0.28, api.pace()) : 1, /* a flash stays a flash in slow motion */ spread = (L.box || 0) * scale + (o.spread || 0);
      for (let i = 0; i < n; i++) {
        const a = Math.random() * 6.283, up = rnd(-1, 1), s = Math.sqrt(1 - up * up), sp = rnd(L.speed[0], L.speed[1]) * scale, f = L.push || 0, r = Math.sqrt(Math.random()) * spread, b = Math.random() * 6.283;
        parts.put(pos.x + Math.cos(b) * r, pos.y + rnd(-0.5, 0.5) * (L.tall || 0) * scale, pos.z + Math.sin(b) * r,
          Math.cos(a) * s * sp + dir.x * f, up * sp * (L.flat ?? 1) + (L.up || 0) * scale + dir.y * f, Math.sin(a) * s * sp + dir.z * f,
          L.floor ? { ...L, floor } : L, rnd(L.life[0], L.life[1]) * quick, L.size[0] * big * rnd(0.6, 1.3), L.size[1] * big, o.color && L.tint !== false ? o.color : L.color);
      }
    }
  }
  function beam(a, b, o = {}) {
    const s = strips.beam(a, b, o);
    if (o.branches) for (let i = 0; i < o.branches; i++) { const t = rnd(0.2, 0.8), len = a.distanceTo(b) * 0.25; P.lerpVectors(a, b, t); Q.set(P.x + rnd(-len, len), P.y + rnd(-len, len * 0.5), P.z + rnd(-len, len)); strips.beam(P, Q, { ...o, branches: 0, width: (o.width ?? 0.16) * 0.5, life: (o.life ?? 0.22) * 0.7, follow: null }); }
    return s;
  }
  // The wind-up: light drawn in toward the hands. who has pos and yaw, time is how long until it goes off.
  const swell = { add: 0.75, gain: 1.1 }, pullIn = { shape: 'spark', stretch: 0.3, add: 0.7, gain: 1.4 };
  function gather(who, color, n = 14, time = 0.2, core = 0.5) { const at = who.tip, x = at ? at.x : who.pos.x + Math.sin(who.yaw) * 0.5, y = at ? at.y : who.pos.y + 1.3, z = at ? at.z : who.pos.z + Math.cos(who.yaw) * 0.5; for (let i = 0; i < n; i++) { const a = Math.random() * 6.283, u = rnd(-0.6, 1), s = Math.sqrt(1 - u * u), r = rnd(0.9, 1.9), life = time * rnd(0.7, 1); parts.put(x + Math.cos(a) * s * r, y + u * r, z + Math.sin(a) * s * r, -Math.cos(a) * s * r / life, -u * r / life, -Math.sin(a) * s * r / life, pullIn, life, 0.035, 0.05, color); } if (core) { parts.put(x, y, z, 0, 0, 0, swell, time, 0.1, core * 1.6, color); parts.put(x, y, z, 0, 0, 0, swell, time, 0.03, core * 0.6, 'parry'); light(who.pos, { color, radius: 1 + core * 4, life: time * 1.6, gain: 0.5 }); } }
  // A pool of coloured light on the ground. Costs nothing extra and stands in for a real light.
  const light = (pos, o = {}) => { const r = Math.min(5.5, o.radius ?? 4); return decals.ground('light', pos, { life: 0.4, gain: 0.45, ...o, radius: r, from: r * 0.8 }); }; // bigger than this and a flat sheet starts cutting into the hills: use flash instead
  // Ground effects. kind: shock, scorch, warn, glyph or puddle.
  const ring = (pos, o = {}) => ((o.kind || 'shock') === 'shock' && (o.radius ?? 2) > 5.5 ? hoop(pos, o) : decals.ground(o.kind || 'shock', pos, o));
  // Anything wide follows the lie of the land as a thin ribbon. A flat disc that size would cut across the players' view.
  function hoop(pos, o = {}) {
    const x = pos.x, z = pos.z, r0 = o.from ?? 0.4, r1 = o.radius, n = 4, life = o.life ?? 0.6, h = game.world.heightAt; P.set(x, h(x, z), z);
    for (let i = 0; i < n; i++) strips.hoop(P, { color: o.color, life, gain: (o.gain ?? 1) * 0.9, width: o.width ?? 0.2, delay: o.delay || 0, a0: i / n * 6.2832, a1: (i + 1) / n * 6.2832, r0, r1, hold: o.hold });
  }
  // A weapon arc in the air. tilt is the roll of the blade: 0 is flat, positive drops to the right.
  function slash(pos, yaw, o = {}) {
    const c = Math.cos(yaw), s = Math.sin(yaw), t = o.tilt || 0, f = o.flip ? -1 : 1;
    X.set(c * Math.cos(t), Math.sin(t), -s * Math.cos(t)).multiplyScalar(f); Z.set(s, o.pitch || 0, c).normalize();
    decals.put(o.kind || 'slash', pos.x, pos.y, pos.z, X, Z, { life: 0.26, from: (o.radius || 2.4) * 0.92, ...o });
  }
  // A ring that opens facing forward, as if something punched through the air.
  function pierce(pos, yaw, o = {}) { X.set(Math.cos(yaw), 0, -Math.sin(yaw)); Z.set(0, 1, 0); decals.put('shock', pos.x + Math.sin(yaw), pos.y, pos.z + Math.cos(yaw), X, Z, { life: 0.28, from: 0.15, radius: 0.9, ...o }); }
  // A flat ring at any height, for stacked or rising circles.
  function halo(pos, o = {}) { if ((o.kind || 'glyph') === 'shock' && (o.radius ?? 1) > 4) return hoop(pos, o); X.set(1, 0, 0); Z.set(0, 0, 1); decals.put(o.kind || 'glyph', pos.x, pos.y, pos.z, X, Z, o); }
  // The Moon Cannon. muzzle: a ring of light and spray along the barrel. blast: a crown of water thrown up around a white heart.
  function muzzle(pos, vel, size = 1) { const yaw = Math.atan2(vel.x, vel.z); Q.copy(vel).normalize(); burst('parry', pos, { color: 'safe', scale: size * 1.1, count: 0.8, dir: Q }); burst('tide', pos, { scale: size * 1.2, count: 1.4, dir: Q }); for (let i = 0; i < 2; i++) { X.set(Math.cos(yaw), 0, -Math.sin(yaw)); Z.crossVectors(Q, X).normalize(); decals.put('shock', pos.x + Q.x * i * 0.8, pos.y + Q.y * i * 0.8, pos.z + Q.z * i * 0.8, X, Z, { color: i ? 'moon' : 'safe', from: 0.3, radius: (1.8 - i * 0.6) * size, life: 0.35 + i * 0.12, gain: 1.4 }); } light(pos, { color: 'safe', radius: 7 * size, life: 0.5 }); }
  function blast(pos, radius = 4, size = 1) {
    X.copy(pos).y -= 0.2; api.shape('crown', X, { style: 'water', color: 'tidecaller', radius: radius * 0.95, height: radius * 0.75, life: 0.95, from: 0.2 }); api.shape('column', X, { style: 'water', color: 'tidecaller', radius: radius * 0.22, height: radius * 1.9, life: 0.8, spin: 4 }); api.shape('dome', X, { color: 'safe', radius: radius * 1.35, life: 0.5, from: 0.12 }); flashes.put(pos, { color: 'safe', power: 70 * size, range: 9 + radius * 2, life: 0.5 });
    P.copy(pos).y += 0.5; const n = 9, a0 = Math.random() * 6; burst('parry', P, { color: 'safe', scale: 1.5 * size, count: 1.2 }); burst('tide', P, { scale: 1.9 * size, count: 3 }); burst('heavy', P, { color: 'moon', scale: 1.4 * size }); burst('dust', P, { scale: 2 * size, count: 1.6, spread: radius * 0.3 });
    hoop(pos, { color: 'safe', radius: radius * 1.5, life: 0.65, width: 0.26, gain: 1.4 }); ring(pos, { color: 'moon', radius: Math.min(5.4, radius), life: 0.4, gain: 1.3 }); ring(pos, { kind: 'scorch', color: 'safe', radius: radius * 0.7, life: 7 }); ring(pos, { kind: 'puddle', color: 'water', add: 0.15, radius: radius * 0.9, life: 6 }); light(pos, { color: 'safe', radius: radius * 2.4, life: 0.8, gain: 0.7 });
    for (let i = 0; i < n; i++) { const a = a0 + i / n * 6.283, r = radius * 0.32, h = (2.4 + Math.random() * 1.8) * size; P.set(pos.x + Math.cos(a) * r, pos.y, pos.z + Math.sin(a) * r); Q.set(pos.x + Math.cos(a) * radius * 0.85, pos.y + h, pos.z + Math.sin(a) * radius * 0.85); strips.beam(P, Q, { color: 'tidecaller', width: 0.3 * size, solid: 0.55, sag: 0.8, tusk: 1, grow: 0.13, life: 0.6, gain: 1 }); }
  }
  const api = { pace: () => 1, horn: horns.put, shape: (kind, pos, o = {}) => shapes.put(kind, pos, kind === 'dome' && !o.pitch ? { clear: 2, ...o, gain: (o.gain ?? 1) / (1 + (o.radius ?? 2) * 0.05) } : o) /* a standing dome is a skirt of light along the ground, never a bubble */, flash: flashes.put, hoop, muzzle, blast, burst, gather, light, pierce, halo, beam, ring, slash, trail: strips.trail, move: decals.move, particles: parts, kinds: () => Object.keys(BURSTS),
    update(dt) { parts.update(); strips.update(dt); decals.update(); horns.update(dt); shapes.update(dt); flashes.update(dt); }, clear() { parts.clear(); strips.clear(); decals.clear(); horns.clear(); shapes.clear(); flashes.clear(); } };
  return api;
}
