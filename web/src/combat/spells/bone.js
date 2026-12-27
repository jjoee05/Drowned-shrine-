// Bonesinger: calls things that do the fighting, and shoots from behind them.
import * as THREE from 'three';
import { makeGhost } from './ghost.js';
import { clamp, flat, turn, yawTo } from '../util.js';
const COLOR = 'bonesinger', P = new THREE.Vector3();
export const bone = (S) => {
  const { game, fx, status, strike, actors, projectiles } = S;
  return {
    spell1: { name: 'Wolf', cost: 34, at: 0.24, end: 0.5, range: 16, cast(p, yaw, target, size = 1) {
      if (size === 1 && S.combo.split(p, yaw)) for (const a of [-0.8, 0.8]) this.cast(p, yaw + a, S.aim(p, yaw + a, 16, 0.8) || target, 0.75);
      const g = makeGhost(game, 'wolf', COLOR, 1.15 * size), pos = S.ahead(p, yaw, 1.4); let e = target, face = yaw, left = 9 * p.mod('wolf'), age = 0, cd = 0, leap = 0, dust = 0; const eye = new THREE.Vector3(); fx.burst('spirit', P.copy(pos).setY(pos.y + 0.7), { count: 1.6 }); fx.ring(pos, { kind: 'glyph', color: COLOR, radius: 1.6, life: 0.9 }); const tr = fx.trail(eye, { color: COLOR, width: 0.22, life: 0.3, gain: 0.8 });
      const thing = S.things.add({ kind: 'wolf', owner: p, pos, charged: 0 });
      actors.add({ update(dt) { left -= dt; age += dt; cd -= dt; thing.charged = Math.max(0, thing.charged - dt); leap = Math.max(0, leap - dt); if (!e?.alive) e = S.bestFoe(pos, 18);
        const goal = e ? e.pos : p.pos, d = flat(pos, goal), stop = e ? e.radius + 0.9 : 3; face = turn(face, yawTo(pos, goal), 9 * dt); let sp = d > stop ? Math.min(11, 4 + d * 2) : 0; if (leap > 0.15) sp = 12; pos.x += Math.sin(face) * sp * dt; pos.z += Math.cos(face) * sp * dt; game.world.collide(pos, 0.4); pos.y = game.world.heightAt(pos.x, pos.z);
        if (e && d < stop + 0.5 && cd <= 0) { cd = 0.75; leap = 0.3; strike(e, p, 15 * size * p.mod('beast'), 'spirit', { guard: 8 * size, knock: 1.5, weight: 1, burst: 'spirit' }); if (thing.charged > 0) S.combo.shock(thing.by, e); P.set(e.pos.x, e.pos.y + 1, e.pos.z); fx.slash(P, face, { color: COLOR, radius: 1.3, arc: 1, tilt: 1.1, life: 0.22 }); fx.slash(P, face, { color: COLOR, radius: 1.3, arc: 1, tilt: 0.7, life: 0.22, delay: 0.05 }); }
        g.stride((3 + sp * 1.35) * dt); g.mesh.position.copy(pos); g.mesh.position.y += Math.sin(leap / 0.3 * Math.PI) * 0.7; g.mesh.rotation.set(leap > 0 ? -0.25 : 0, face, 0); g.fade(clamp(Math.min(age * 4, left * 2), 0, 1)); g.tick(); eye.set(pos.x + Math.sin(face) * 0.9, g.mesh.position.y + 1.2, pos.z + Math.cos(face) * 0.9); if ((dust -= dt) <= 0) { dust = 0.07; fx.burst('aura', P.copy(g.mesh.position).setY(g.mesh.position.y + 0.5), { color: COLOR }); if (thing.charged > 0) fx.burst('storm', P, { count: 0.25, scale: 0.6 }); }
        return left <= 0; }, dispose() { S.things.delete(thing); fx.burst('spirit', P.copy(pos).setY(pos.y + 0.8), { count: 1.4 }); tr.stop(); g.dispose(); } });
    } },
    spell2: { name: 'Crow', cost: 20, at: 0.2, end: 0.42, range: 26, cast(p, yaw, target) {
      const g = makeGhost(game, 'crow', COLOR, 1.5), pos = S.hand(p, new THREE.Vector3()), v = new THREE.Vector3(Math.sin(yaw) * 9, 7, Math.cos(yaw) * 9); let e = target, left = 11, age = 0, hit = false; const tr = fx.trail(pos, { color: COLOR, width: 0.18, life: 0.4 }); fx.burst('feather', pos);
      actors.add({ update(dt) { left -= dt; age += dt; if (!hit && !e?.alive) e = S.bestFoe(pos, 20); if (hit && !e?.alive) return true;
        if (e) { if (hit) P.set(e.pos.x + Math.cos(age * 2.4) * (e.radius + 0.9), e.pos.y + e.height + 1 + Math.sin(age * 3) * 0.2, e.pos.z + Math.sin(age * 2.4) * (e.radius + 0.9)); else P.set(e.pos.x, e.pos.y + e.height * 0.8, e.pos.z); } else P.set(p.pos.x, p.pos.y + 4, p.pos.z);
        P.sub(pos); const d = P.length(); if (e && !hit && d < e.radius + 0.6) { hit = true; left = 10; status.mark(e, 10 * p.mod('mark')); e.fx.by = p; strike(e, p, 8, 'spirit', { knock: 0, weight: 0.8, burst: 'feather' }); fx.burst('feather', pos, { count: 1.8 }); fx.ring(e.pos, { kind: 'glyph', color: COLOR, radius: 1.8 + e.radius, life: 1.2 }); }
        P.setLength(hit ? Math.min(9, d * 6) : 19); v.lerp(P, 1 - Math.exp(-7 * dt)); pos.addScaledVector(v, dt); g.stride((hit ? 13 : 24) * dt); g.mesh.position.copy(pos); g.mesh.rotation.set(-Math.atan2(v.y, Math.hypot(v.x, v.z)) * 0.7, Math.atan2(v.x, v.z), 0); g.fade(clamp(Math.min(age * 6, left * 2), 0, 1)); g.tick(); return left <= 0 || (!e && age > 4); }, dispose() { tr.stop(); fx.burst('feather', pos); g.dispose(); } });
    } },
    ultimate: { name: 'Requiem', at: 0.5, end: 1, range: 24, cast(p, yaw, target) {
      const goal = target ? target.pos.clone() : S.ahead(p, yaw, 14), pos = S.ahead(p, yaw, -7), mate = game.players[1 - p.index], off = ((mate.pos.x - p.pos.x) * Math.cos(yaw) - (mate.pos.z - p.pos.z) * Math.sin(yaw)) > 0 ? -5 : 5; /* behind the caster, on the side away from their partner */ pos.x += Math.cos(yaw) * off; pos.z -= Math.sin(yaw) * off; pos.y = game.world.heightAt(pos.x, pos.z); const face = yawTo(pos, goal), g = makeGhost(game, 'elk', COLOR, 1.9); let far = 0, runs = 0, dir = face, dust = 0, age = 0, wait = 0.35; const seen = new Set(), antler = new THREE.Vector3(), tr = fx.trail(antler, { color: COLOR, width: 0.28, life: 0.45, gain: 0.8 }); fx.ring(pos, { kind: 'glyph', color: COLOR, radius: 4.5, life: 1.2 }); fx.burst('spirit', P.copy(pos).setY(pos.y + 2), { count: 4, scale: 2 });
      actors.add({ update(dt) { age += dt; wait -= dt; const sp = wait > 0 ? 0 : 23; far += sp * dt; pos.x += Math.sin(dir) * sp * dt; pos.z += Math.cos(dir) * sp * dt; pos.y = game.world.heightAt(pos.x, pos.z); g.stride((2 + sp * 0.55) * dt); g.mesh.position.copy(pos); g.mesh.rotation.set(wait > 0 ? -0.12 : Math.sin(age * 12) * 0.05, dir, 0); g.fade(clamp(Math.min(age * 3, (30 - far) * 0.3), 0, 1)); g.tick(); antler.set(pos.x, pos.y + 5.4, pos.z);
        if (sp && (dust -= dt) <= 0) { dust = 0.09; fx.burst('dust', pos, { count: 1.4, scale: 1.6, spread: 1 }); fx.burst('spirit', P.copy(pos).setY(pos.y + 1.5), { count: 0.5, scale: 1.6 }); fx.ring(pos, { color: COLOR, radius: 2.4, life: 0.35 }); game.players.forEach((q) => { if (flat(q.pos, pos) < 14) game.cameras.shake(q.index, 0.12); }); }
        if (sp) for (const e of game.entities.near(pos, 3.2, 'enemy')) if (!seen.has(e)) { seen.add(e); strike(e, p, 78, 'spirit', { knock: 8, weight: 3, burst: 'spirit', from: pos }); e.stagger = Math.max(e.stagger || 0, e.isBoss ? 0.6 : 1.8); }
        if (far > 30) { if (++runs > 1) return true; far = 0; dir += Math.PI; wait = 0.3; age = 0; seen.clear(); const t = S.bestFoe(pos, 34); if (t) dir = yawTo(pos, t.pos); } return false; }, dispose() { tr.stop(); g.dispose(); } });
    } },
    // The bow, on holding heavy. charge runs 0..1.
    arrow(p, yaw, charge) {
      const from = S.hand(p, new THREE.Vector3()), foe = S.aim(p, yaw, 32, 0.22), vel = new THREE.Vector3(Math.sin(yaw), 0, Math.cos(yaw)); if (foe) { vel.set(foe.pos.x, foe.pos.y + foe.height * 0.6, foe.pos.z).sub(from).normalize(); } else vel.y = 0.03; vel.multiplyScalar(24 + charge * 20);
      const marked = S.markedFoe(p.pos, 34); projectiles.fire({ pos: from, vel, team: 'player', source: p, amount: (17 + 41 * charge) * p.mod('arrow'), guard: 6 + 20 * charge, weight: 1 + charge * 1.2, type: 'spirit', color: COLOR, burst: 'spirit', knock: 2 + charge * 4, target: marked, turn: marked ? 9 : 0, pierce: charge > 0.95, width: 0.1 + charge * 0.1, tail: 0.22, gravity: 1.5 * (1 - charge), viaStrike: true }); fx.burst('spirit', from, { count: 0.5 }); game.input.rumble(p.index, 0.2 + charge * 0.4, 90); game.cameras.shake(p.index, 0.1 + charge * 0.2);
    },
  };
};
