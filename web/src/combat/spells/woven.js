// Woven spells. Land the third hit of a combo and your next spell within a moment comes out as something stranger.
// Same button, same cost. Each one changes what the fight is about, not just how much it hurts.
import * as THREE from 'three';
import { clone as cloneBody } from 'three/addons/utils/SkeletonUtils.js';
import { crystal } from '../materials.js';
import { makeGhost } from './ghost.js';
import { clamp, flat, turn, yawTo } from '../util.js';
const A = new THREE.Vector3(), B = new THREE.Vector3();
export function createWoven(S) {
  const { game, fx, time, status, strike, actors, projectiles, arts } = S, chest = (e, out) => out.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z);
  const pull = (e, to, step, stop = 1.2) => { const d = flat(e.pos, to); if (d > stop) status.shove(e, (to.x - e.pos.x) / d * Math.min(step, d - stop), (to.z - e.pos.z) / d * Math.min(step, d - stop)); };

  const stormbinder = {
    // Up to five foes strung on one web of lightning. Hurt one and the rest feel half of it.
    spell1: { name: "Cat's Cradle", cost: 32, at: 0.24, end: 0.5, range: 13, cast(p, yaw, target) {
      const c = target ? target.pos : S.ahead(p, yaw, 7), web = game.entities.near(c, 8, 'enemy').slice(0, 5); if (!web.length) return; let left = 5, tick = 0, busy = false; const hp = web.map((e) => e.hp);
      S.hand(p, A); chest(web[0], B); fx.beam(A, B, { color: 'stormbinder', width: 0.3, jitter: 0.5, branches: 3, life: 0.35, gain: 2 }); for (const e of web) { fx.ring(e.pos, { kind: 'glyph', color: 'stormbinder', radius: 1.2 + e.radius, life: 1 }); strike(e, p, 14, 'storm', { knock: 0, weight: 1, guard: 12 }); } web.forEach((e, i) => (hp[i] = e.hp));
      actors.add({ update(dt) { left -= dt; const n = web.length; let any = 0;
        for (let i = 0; i < n; i++) { const e = web[i]; if (!e.alive) { hp[i] = 0; continue; } any++; status.slow(e, 0.45, 0.2); const lost = hp[i] - e.hp; if (lost > 0.5 && !busy) { busy = true; for (let k = 0; k < n; k++) if (k !== i && web[k].alive) { strike(web[k], p, lost * 0.5, 'storm', { knock: 0, weight: 0.9, noGuard: true }); } busy = false; for (let k = 0; k < n; k++) hp[k] = web[k].hp; } else hp[i] = e.hp; }
        if ((tick -= dt) <= 0) { tick = 0.09; for (let i = 0; i < n; i++) for (let k = i + 1; k < n; k++) if (web[i].alive && web[k].alive && (k === i + 1 || Math.random() < 0.35)) { chest(web[i], A); chest(web[k], B); fx.beam(A, B, { color: 'stormbinder', width: 0.1, jitter: 0.28, life: 0.13, gain: 1.3 }); } }
        return left <= 0 || !any; } });
    } },
    // The rod becomes a magnet: everything slides toward it, then it lets go of all of that at once.
    spell2: { name: 'Lodestone', cost: 30, at: 0.2, end: 0.46, range: 12, single: true, cast(p, yaw, target) {
      const at = target ? target.pos.clone() : S.ahead(p, yaw, 8), hub = at.clone().setY(at.y + 2.6); let left = 2.6, tick = 0, spin = 0; fx.ring(at, { kind: 'glyph', color: 'stormbinder', radius: 3, life: 2.7 }); fx.burst('storm', hub, { count: 1.5 }); const orbit = [0, 1, 2].map(() => { const v = hub.clone(); return { v, t: fx.trail(v, { color: 'stormbinder', width: 0.13, life: 0.3 }) }; });
      actors.add({ update(dt) { left -= dt; spin += dt * (4 + (2.6 - left) * 5); const r = 0.6 + left * 0.35; orbit.forEach((o, i) => { const a = spin + i * 2.094; o.v.set(hub.x + Math.cos(a) * r, hub.y + Math.sin(a * 1.3 + i) * 0.5, hub.z + Math.sin(a) * r); });
        for (const e of game.entities.near(at, 11, 'enemy')) { pull(e, at, (3 + (2.6 - left) * 2.2) * dt, 1.3); if (Math.random() < dt * 4) { chest(e, B); fx.beam(hub, B, { color: 'stormbinder', width: 0.09, jitter: 0.35, life: 0.18 }); } }
        for (const q of projectiles.live) if (q.team === 'enemy' && q.pos.distanceTo(hub) < 9) { q.target = { alive: true, pos: at, height: 4.7 }; q.turn = 8; if (q.pos.distanceTo(hub) < 1.2) q.life = 0; }
        if ((tick -= dt) <= 0) { tick = 0.16; fx.burst('aura', hub, { color: 'stormbinder', count: 3 }); } if (left > 0) return false;
        for (let i = 0; i < 6; i++) { const a = i * 1.047; B.set(at.x + Math.cos(a) * 5, at.y + 0.3, at.z + Math.sin(a) * 5); fx.beam(hub, B, { color: 'stormbinder', width: 0.24, jitter: 0.6, branches: 2, life: 0.35, gain: 2 }); } fx.burst('storm', hub, { count: 3 }); fx.ring(at, { color: 'stormbinder', radius: 6, life: 0.5, gain: 1.6 }); fx.ring(at, { kind: 'scorch', color: 'stormbinder', radius: 3, life: 6 }); game.players.forEach((q) => game.cameras.shake(q.index, 0.35)); for (const e of game.entities.near(at, 5, 'enemy')) { strike(e, p, 38, 'storm', { knock: 8, weight: 2.4 }); arts.guard(e, 26); } return true; }, dispose() { orbit.forEach((o) => o.t.stop()); } });
    } },
  };

  const bonesinger = {
    // A crowd of lantern moths. They eat enemy shots, and every one that feeds comes home and heals you both.
    spell1: { name: 'Lantern Moths', cost: 32, at: 0.24, end: 0.5, single: true, cast(p) {
      const N = 9, moths = []; for (let i = 0; i < N; i++) { const pos = S.hand(p, new THREE.Vector3()); moths.push({ pos, v: new THREE.Vector3((Math.random() - 0.5) * 6, 3 + Math.random() * 3, (Math.random() - 0.5) * 6), t: fx.trail(pos, { color: i % 3 ? 'bonesinger' : 'sun', width: 0.1, life: 0.28, gain: 1.4 }), k: i * 1.9, full: 0, cd: 0.4 + i * 0.1 }); } let left = 9, age = 0; fx.burst('spirit', S.hand(p, A), { count: 2 });
      actors.add({ update(dt) { left -= dt; age += dt; for (const m of moths) { m.cd -= dt; let foe = null; const shot = m.full ? null : projectiles.live.find((q) => q.team === 'enemy' && q.pos.distanceTo(p.pos) < 12);
          if (shot) { A.copy(shot.pos); if (m.pos.distanceTo(shot.pos) < 0.9) { shot.life = 0; fx.burst('spirit', shot.pos, { count: 0.7 }); m.full = 4; } } else if (m.full) { A.copy(p.pos).y += 1.2; if (m.pos.distanceTo(A) < 0.9) { const fed = m.full; m.full = 0; m.cd = 1.2; for (const q of game.players) if (!q.downed) { q.hp = Math.min(q.maxHp, q.hp + fed); fx.burst('heal', B.copy(q.pos).setY(q.pos.y + 0.6), { count: 0.2 }); } } }
          else if (m.cd <= 0 && (foe = S.bestFoe(p.pos, 11))) { chest(foe, A); if (m.pos.distanceTo(A) < foe.radius + 0.6) { strike(foe, p, 6, 'spirit', { knock: 0, weight: 0.5, burst: 'spirit' }); m.full = 0.8; } } else { const a = age * 1.7 + m.k; A.set(p.pos.x + Math.cos(a) * 1.9, p.pos.y + 1.5 + Math.sin(age * 2.3 + m.k) * 0.6, p.pos.z + Math.sin(a) * 1.9); }
          A.sub(m.pos); const d = A.length() || 1; A.multiplyScalar(Math.min(13, d * 5 + 2) / d); A.x += Math.sin(age * 9 + m.k) * 2.4; A.y += Math.cos(age * 11 + m.k * 2) * 2.2; m.v.lerp(A, 1 - Math.exp(-6 * dt)); m.pos.addScaledVector(m.v, dt); }
        return left <= 0; }, dispose() { for (const m of moths) { fx.burst('aura', m.pos, { color: 'bonesinger', count: 4 }); m.t.stop(); } } });
    } },
    // The crow tears off a foe's shadow, and the shadow fights for you.
    spell2: { name: 'Stolen Shadow', cost: 34, at: 0.24, end: 0.5, range: 15, single: true, cast(p, yaw, target) {
      const e = target || S.bestFoe(p.pos, 15); if (!e) return; const src = e.mesh || e.group; let body; if (src?.clone && !e.isBoss) { try { body = cloneBody(src); } catch { body = null; } } const mat = crystal({ part: 'dark', color: 'bonesinger', rim: 'bonesinger', opacity: 0.85, flat: false, roughness: 0.9, rimPower: 1.3 }); const wolf = body ? null : makeGhost(game, 'wolf', 'bonesinger', 1.5); if (body) { body.traverse((o) => { if (o.isMesh) { o.material = mat; o.castShadow = false; } }); game.scene.add(body); }
      const bones = [], own = []; if (body) { src.traverse((o) => o.isBone && own.push(o)); body.traverse((o) => o.isBone && bones.push(o)); }
      const lift = src ? src.position.y - e.pos.y : 0, pos = e.pos.clone(); let left = 8, face = e.yaw, cd = 0.4, foe = null, puff = 0, jab = 0; chest(e, B); fx.burst('feather', B, { count: 2 }); S.hand(p, A); fx.beam(B, A, { color: 'bonesinger', width: 0.2, bend: 1.4, life: 0.5, solid: 0.5 }); strike(e, p, 14, 'spirit', { knock: 2, weight: 1.2, burst: 'spirit' }); status.slow(e, 0.5, 4); const rim = new THREE.Vector3(), tr = fx.trail(rim, { color: 'bonesinger', width: 0.24, life: 0.35 });
      actors.add({ update(dt) { left -= dt; cd -= dt; jab = Math.max(0, jab - dt * 4); if (!foe?.alive) foe = S.bestFoe(pos, 18); if (foe) { const d = flat(pos, foe.pos), stop = foe.radius + 1.1; face = turn(face, yawTo(pos, foe.pos), 8 * dt); if (d > stop) { const st = Math.min(7.5 * dt, d - stop); pos.x += Math.sin(face) * st; pos.z += Math.cos(face) * st; game.world.collide(pos, 0.4); } else if (cd <= 0) { cd = 1; jab = 1; chest(foe, B); fx.slash(B, face, { color: 'bonesinger', radius: 1.9, arc: 1.4, tilt: 0.5 }); strike(foe, p, 17, 'spirit', { knock: 4, weight: 1.4, burst: 'spirit' }); arts.guard(foe, 9); } } pos.y = game.world.heightAt(pos.x, pos.z);
          if (e.alive) for (let i = 0; i < bones.length; i++) { bones[i].quaternion.copy(own[i].quaternion); bones[i].position.copy(own[i].position); }
          const g = body || wolf.mesh; g.position.set(pos.x + Math.sin(face) * jab * 0.6, pos.y + (body ? lift : 0), pos.z + Math.cos(face) * jab * 0.6); g.rotation.set(jab * 0.25, face, 0); mat.opacity = 0.82 * clamp(left * 2, 0, 1); if (wolf) { wolf.fade(clamp(left * 2, 0, 1)); wolf.stride(9 * dt); wolf.tick(); } rim.set(pos.x, pos.y + e.height * 0.9, pos.z); if ((puff -= dt) <= 0) { puff = 0.07; fx.burst('aura', A.set(pos.x, pos.y + 0.6, pos.z), { color: 'bonesinger', count: 1, spread: 0.3 }); } return left <= 0; },
        dispose() { tr.stop(); chest({ pos, height: 1.8 }, A); fx.burst('feather', A, { count: 1.4 }); if (body) { game.scene.remove(body); body.traverse((o) => o.skeleton?.dispose()); } wolf?.dispose(); mat.dispose(); } });
    } },
  };

  const glasswright = {
    // Walk into the mirror and out of the air behind them. The pane you left explodes.
    spell1: { name: 'Through the Pane', cost: 28, at: 0.16, end: 0.42, range: 16, single: true, cast(p, yaw, target) {
      const from = p.pos.clone(), e = target, back = e ? yawTo(p.pos, e.pos) : yaw, to = e ? new THREE.Vector3(e.pos.x + Math.sin(back) * (e.radius + 1.3), 0, e.pos.z + Math.cos(back) * (e.radius + 1.3)) : S.ahead(p, yaw, 8); game.world.collide(to, p.radius); to.y = game.world.heightAt(to.x, to.z); p.pos.copy(to); p.vel.set(0, 0, 0); p.grounded = true; p.yaw = e ? back + Math.PI : yaw; p.invuln = Math.max(p.invuln, 0.35); p.riposte = 1.4;
      A.copy(from).y += 1.1; fx.burst('glass', A, { count: 1.6 }); fx.pierce(A, yaw, { color: 'glasswright', radius: 1.6, life: 0.4 }); B.copy(to).y += 1.1; fx.burst('glass', B, { count: 1.4 }); fx.pierce(B, back, { color: 'glasswright', radius: 1.8, life: 0.45 }); fx.beam(A, B, { color: 'glasswright', width: 0.2, life: 0.35, gain: 1.4 });
      if (e) { fx.slash(chest(e, new THREE.Vector3()), p.yaw, { color: 'glasswright', radius: 2.4, arc: 1.6, tilt: 0.7 }); strike(e, p, 24, 'glass', { knock: 2, weight: 1.6, burst: 'glass', guard: 18 }); }
      time.after(0.45, () => { A.copy(from).y += 1.1; fx.burst('glass', A, { count: 4, scale: 1.5 }); fx.ring(from, { color: 'glasswright', radius: 4.5, life: 0.45, gain: 1.5 }); for (const q of game.entities.near(from, 4, 'enemy')) { strike(q, p, 30, 'glass', { knock: 7, weight: 1.8, burst: 'glass' }); arts.guard(q, 16); } });
    } },
    // Seal a foe inside a moment. Everything you both do to it waits in the glass, then arrives together.
    spell2: { name: "Yesterday's Wound", cost: 36, at: 0.2, end: 0.48, range: 14, single: true, cast(p, yaw, target) {
      const e = target || S.bestFoe(p.pos, 14); if (!e) return; const mat = crystal({ opacity: 0.3, facets: true, part: 'edge' }), geo = new THREE.IcosahedronGeometry(1, 1).toNonIndexed(), c = new Float32Array(geo.attributes.position.count * 3), n = c.length / 9; for (let i = 0; i < n; i++) for (let k = 0; k < 9; k++) c[i * 9 + k] = i % 5 === 0 ? 0.95 : 0.3 + (i * 7 % 5) * 0.08; geo.setAttribute('color', new THREE.BufferAttribute(c, 3));
      const m = new THREE.Mesh(geo, mat), sy = e.height * 0.72, sx = e.radius + 0.75; game.scene.add(m); const at = e.pos.clone(); let left = e.isBoss ? 2.2 : 3.2, age = 0, stored = 0, last = e.hp, marks = 0; chest(e, A); fx.burst('glass', A, { count: 1.2 }); fx.ring(at, { kind: 'glyph', color: 'glasswright', radius: sx + 1, life: left });
      actors.add({ update(dt) { left -= dt; age += dt; if (!e.alive) return true; if (!e.isBoss) { e.stagger = Math.max(e.stagger || 0, 0.2); status.shove(e, at.x - e.pos.x, at.z - e.pos.z); } const lost = last - e.hp; if (lost > 0) { stored += lost; marks++; chest(e, A); A.x += (Math.random() - 0.5) * sx; A.y += (Math.random() - 0.5) * sy; fx.burst('glass', A, { count: 0.35 }); fx.slash(A, Math.random() * 6, { color: 'glasswright', radius: 1.2, arc: 0.9, tilt: Math.random() * 3, life: 2.2, gain: 0.8 }); } last = e.hp;
          const k = clamp(age * 6, 0, 1), sh = left < 0.5 ? Math.sin(age * 70) * 0.04 : 0; m.position.set(e.pos.x + sh, e.pos.y + e.height * 0.5, e.pos.z); m.scale.set(sx * k, sy * k, sx * k); m.rotation.y = 0.4; mat.crystal.uPow.value = 0.8 + Math.min(2.4, stored / 45); mat.crystal.uTime.value = game.time; if (left > 0) return false;
          chest(e, A); time.slow(0.25, 0.22); fx.burst('glass', A, { count: 3 + Math.min(5, stored / 25), scale: 1.6 }); fx.burst('heavy', A, { color: 'glasswright' }); fx.ring(e.pos, { color: 'glasswright', radius: 5, life: 0.5, gain: 1.6 }); game.players.forEach((q) => game.cameras.shake(q.index, 0.45)); strike(e, p, 12 + stored * 0.75, 'glass', { knock: 7, weight: 2.8, burst: 'glass' }); arts.guard(e, 20 + stored * 0.3); return true; }, dispose() { game.scene.remove(m); geo.dispose(); mat.dispose(); } });
    } },
  };

  const tidecaller = {
    // A rolling pearl of seawater that swallows whoever it meets and carries them along.
    spell1: { name: 'Rolling Pearl', cost: 34, at: 0.26, end: 0.52, range: 18, cast(p, yaw, target) {
      const mat = crystal({ color: 'water', part: 'edge', rim: 'tidecaller', opacity: 0.42, flat: false, roughness: 0.05, rimPower: 0.9 }), geo = new THREE.IcosahedronGeometry(1, 4), m = new THREE.Mesh(geo, mat), pos = S.ahead(p, yaw, 1.8), caught = new Set(); game.scene.add(m); let dir = target ? yawTo(p.pos, target.pos) : yaw, left = 2.6, r = 0.7, age = 0, tick = 0; fx.burst('tide', A.copy(pos).setY(pos.y + 0.8), { count: 1.4 });
      actors.add({ update(dt) { left -= dt; age += dt; r = Math.min(2 + caught.size * 0.18, r + dt * 1.9); if (caught.size === 0) { const f = S.aim({ pos }, dir, 14, 0.8); if (f) dir = turn(dir, yawTo(pos, f.pos), 1.8 * dt); } const sp = 8.5; pos.x += Math.sin(dir) * sp * dt; pos.z += Math.cos(dir) * sp * dt; const px = pos.x, pz = pos.z; game.world.collide(pos, r * 0.7); if (Math.hypot(pos.x - px, pos.z - pz) > 0.05) left = 0; pos.y = game.world.heightAt(pos.x, pos.z);
          for (const e of game.entities.near(pos, r, 'enemy')) { if (caught.has(e)) continue; caught.add(e); status.soak(e, 7); strike(e, p, 12, 'tide', { knock: 0, weight: 1.2, burst: 'tide' }); if (e.isBoss) left = 0; } for (const e of caught) if (e.alive && !e.isBoss) { e.stagger = Math.max(e.stagger || 0, 0.25); status.shove(e, (pos.x - e.pos.x) * Math.min(1, dt * 12), (pos.z - e.pos.z) * Math.min(1, dt * 12)); }
          for (const q of projectiles.live) if (q.team === 'enemy' && q.pos.distanceTo(m.position) < r + 0.2) q.life = 0; const w = 1 + Math.sin(age * 13) * 0.05; m.position.set(pos.x, pos.y + r * 0.92, pos.z); m.scale.set(r * w, r * (2 - w), r * w); m.rotation.set(age * sp / r, dir, 0, 'YXZ'); mat.crystal.uTime.value = game.time * 3; if ((tick -= dt) <= 0) { tick = 0.05; fx.burst('tide', A.copy(pos).setY(pos.y + 0.2), { count: 0.2, spread: r * 0.6 }); if (Math.random() < 0.3) fx.ring(pos, { kind: 'puddle', color: 'water', add: 0.15, radius: r * 0.9, life: 3 }); } if (left > 0) return false;
          fx.burst('tide', A.copy(m.position), { count: 5, scale: 1.7 }); fx.ring(pos, { color: 'tidecaller', radius: r + 4, life: 0.5, gain: 1.6 }); for (const e of game.entities.near(pos, r + 2, 'enemy')) { status.soak(e, 7); strike(e, p, 26 + caught.size * 6, 'tide', { knock: 9, weight: 2.2, burst: 'tide' }); arts.guard(e, 20); } return true; }, dispose() { game.scene.remove(m); geo.dispose(); mat.dispose(); } });
    } },
    // Rain that fell a hundred years ago. It mends the two of you and drowns everything else on its feet.
    spell2: { name: 'Borrowed Rain', cost: 38, at: 0.28, end: 0.6, single: true, cast(p) {
      const at = p.pos.clone(), R = 8; let left = 8, drop = 0, tick = 0, puff = 0; fx.ring(at, { kind: 'glyph', color: 'safe', radius: R, life: 8, gain: 0.7 }); fx.ring(at, { kind: 'puddle', color: 'water', add: 0.15, radius: R * 0.8, life: 9 });
      actors.add({ update(dt) { left -= dt; for (drop += dt * 110; drop > 1; drop--) { const a = Math.random() * 6.283, r = Math.sqrt(Math.random()) * R, x = at.x + Math.cos(a) * r, z = at.z + Math.sin(a) * r; fx.particles.put(x, at.y + 6 + Math.random(), z, 0.6, -13, 0.3, RAIN, 0.5, 0.1, 0.085, 'moon'); if (Math.random() < 0.16) { A.set(x, 0, z); fx.ring(A, { color: 'tidecaller', from: 0.05, radius: 0.45, life: 0.5, gain: 0.7, delay: 0.45 }); } }
          if ((puff -= dt) <= 0) { puff = 0.2; A.copy(at).y += 6.8; fx.burst('cloud', A, { spread: R * 0.5, count: 0.7 }); }
          if ((tick -= dt) <= 0) { tick = 0.5; for (const q of game.players) if (flat(q.pos, at) < R) { if (q.downed) q.reviving = Math.min(0.98, q.reviving + 0.12); else { q.hp = Math.min(q.maxHp, q.hp + 1.15); q.stamina = Math.min(q.maxStamina, q.stamina + 6); fx.burst('heal', A.copy(q.pos).setY(q.pos.y + 0.5), { count: 0.16 }); } } for (const e of game.entities.near(at, R, 'enemy')) { status.soak(e, 5); status.slow(e, 0.7, 0.7); arts.guard(e, 3); } } return left <= 0; } });
    } },
  };
  return { stormbinder, bonesinger, glasswright, tidecaller };
}
const RAIN = { shape: 'spark', stretch: 0.4, add: 0.7, gain: 1.8 };
