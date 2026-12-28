// A murder of crows. They pour out of the Bonesinger's cloak, wheel round a foe in a black funnel, and come through it one at a time.
import * as THREE from 'three';
import { makeGhost } from './ghost.js';
import { clamp, flat } from '../util.js';
const COLOR = 'bonesinger', A = new THREE.Vector3(), B = new THREE.Vector3(), C = new THREE.Vector3(), O = new THREE.Object3D(), N = 26, TRAILS = 7;
export function flock(S, p, yaw, target) {
  const { game, fx, status, strike, actors, blows } = S, ghosts = makeGhost(game, 'crow', COLOR, 1.25, N), from = S.hand(p, new THREE.Vector3()), eye = new THREE.Vector3(), birds = []; let e = target, age = 0, left = 7, dive = 0.55, turnIn = 0, ending = -1, landed = false;
  for (let i = 0; i < N; i++) { const a = yaw + (Math.random() - 0.5) * 2.6, up = 1 + Math.random() * 5, sp = 5 + Math.random() * 6; const b = { pos: from.clone().add(A.set((Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 0.8, (Math.random() - 0.5) * 0.5)), v: new THREE.Vector3(Math.sin(a) * sp, up, Math.cos(a) * sp), wait: i * 0.013, r: 1.5 + Math.random() * 1.5, h: Math.random(), w: (i % 2 ? 1 : -1) * 0 + 3.4 + Math.random() * 2.2, k: Math.random() * 6.283, mode: 0, roll: 0, size: 0.8 + Math.random() * 0.45, t: null }; if (i < TRAILS) b.t = fx.trail(b.pos, { color: i % 2 ? COLOR : 'ceramic', width: 0.12, life: 0.3, gain: i % 2 ? 0.8 : 0.5, solid: i % 2 ? 0 : 0.5 }); birds.push(b); }
  fx.shape('vortex', p.pos, { style: 'shadow', color: COLOR, radius: 0.9, height: 2.4, life: 0.55, spin: 9 }); fx.burst('feather', from, { count: 1.8 }); fx.flash(from, { color: COLOR, power: 14, range: 7, life: 0.35, up: 0 });
  const centre = () => (e ? eye.set(e.pos.x, e.pos.y, e.pos.z) : eye.set(p.pos.x, p.pos.y + 1.6, p.pos.z));
  actors.add({
    update(dt) {
      age += dt; left -= dt; if (!e?.alive) { e = S.bestFoe(p.pos, 22); landed = false; if (!e && age > 2.5) left = Math.min(left, 0.6); } centre(); const tall = e ? e.height : 1.5, wide = e ? e.radius : 0.4;
      if (e && !landed && birds.some((b) => flat(b.pos, eye) < wide + 2.6)) { landed = true; status.mark(e, 10 * p.mod('mark')); e.fx.by = p; strike(e, p, 14, 'spirit', { knock: 0, weight: 0.9, burst: 'feather' }); fx.shape('vortex', e.pos, { style: 'shadow', color: COLOR, radius: wide + 1.7, height: tall + 2.2, life: Math.max(0.8, left - 0.4), spin: 5, gain: 0.9, follow: e.pos }); fx.ring(e.pos, { kind: 'glyph', color: COLOR, radius: 1.9 + wide, life: 1.6 }); }
      if (landed && ending < 0 && (dive -= dt) <= 0 && left > 0.7) { dive = 0.24; const b = birds.find((q) => q.mode === 0 && q.pos.y > eye.y + tall * 0.4) || birds[Math.floor(Math.random() * N)]; b.mode = 1; b.roll = 0; }
      if (left < 0.55 && ending < 0 && e && landed) { ending = 0; for (const b of birds) b.mode = 2; } // then all of them, at once
      if (ending >= 0) { ending += dt; if (ending > 0.42 && e?.alive) { chest(e, A); strike(e, p, 34, 'spirit', { knock: 5, weight: 2.4, burst: 'feather', guard: 20 }); fx.burst('feather', A, { count: 4, scale: 1.5 }); fx.shape('crown', e.pos, { style: 'shadow', color: COLOR, radius: 2.4, height: 2.6, life: 0.8, from: 0.2 }); fx.shape('dome', e.pos, { color: COLOR, radius: 3.4, life: 0.45 }); fx.flash(e.pos, { color: COLOR, power: 34, range: 10, life: 0.35 }); blows.all(0.25, 120); left = 0; } }
      for (let i = 0; i < N; i++) {
        const b = birds[i]; if (age < b.wait) { O.scale.setScalar(0.001); O.position.copy(from); O.updateMatrix(); ghosts.mesh.setMatrixAt(i, O.matrix); continue; } let pull = 5, fast = 13;
        if (b.mode === 0) { const a = b.k + age * b.w, near = clamp(age * 1.4 - 0.35, 0, 1), r = (b.r + wide) * (1.6 - 0.6 * near); C.set(eye.x + Math.cos(a) * r, eye.y + 0.5 + b.h * (tall + 1.4) + Math.sin(age * 2.6 + b.k) * 0.3, eye.z + Math.sin(a) * r); if (near < 0.4) C.y += 1.6; }
        else { chest(e || { pos: eye, height: 1.6 }, C); if (b.mode === 1) { b.roll += dt; pull = 9; fast = 21; C.addScaledVector(B.copy(C).sub(b.pos).normalize(), 2); if (b.roll > 0.12 && e && b.pos.distanceTo(chest(e, B)) < wide + 0.75 && b.mode === 1) { b.mode = 3; b.roll = 0; strike(e, p, 7, 'spirit', { knock: 0, weight: 0.7, burst: 'spirit', guard: 3 }); fx.shape('crescent', b.pos, { color: COLOR, radius: 1.1, height: 1.0, life: 0.24, yaw: Math.atan2(b.v.x, b.v.z) + Math.PI / 2, roll: 1.2 + Math.random() }); fx.burst('feather', b.pos, { count: 0.35 }); } if (b.roll > 0.7) b.mode = 0; } else if (b.mode === 3) { b.roll += dt; C.copy(b.pos).add(b.v); C.y += 3; if (b.roll > 0.35) b.mode = 0; } else { pull = 11; fast = 24; } }
        A.copy(C).sub(b.pos); const d = A.length() || 1; A.multiplyScalar(Math.min(fast, d * 6 + 2) / d); A.x += Math.sin(age * 7 + b.k * 3) * 1.1; A.y += Math.cos(age * 6 + b.k * 5) * 0.9; b.v.lerp(A, 1 - Math.exp(-pull * dt)); b.pos.addScaledVector(b.v, dt); const floor = game.world.heightAt(b.pos.x, b.pos.z) + 0.25; if (b.pos.y < floor) b.pos.y = floor;
        const sp = b.v.length() || 1, face = Math.atan2(b.v.x, b.v.z), bank = clamp((A.x * b.v.z - A.z * b.v.x) / (sp * sp + 1), -1, 1); O.position.copy(b.pos); O.rotation.set(-Math.asin(clamp(b.v.y / sp, -1, 1)) * 0.8, face, -bank * 1.1 + (b.mode === 1 ? b.roll * 9 : 0), 'YXZ'); O.scale.setScalar(b.size * clamp((age - b.wait) * 5, 0.05, 1) * (left < 0.25 && ending < 0 ? Math.max(0.05, left * 4) : 1)); O.updateMatrix(); ghosts.mesh.setMatrixAt(i, O.matrix);
      }
      ghosts.mesh.instanceMatrix.needsUpdate = true; ghosts.stride(dt * 17); ghosts.fade(1); ghosts.tick(); if ((turnIn -= dt) <= 0) { turnIn = 0.14; fx.burst('feather', birds[Math.floor(Math.random() * N)].pos, { count: 0.08, scale: 0.8 }); } return left <= 0;
    },
    dispose() { for (const b of birds) { b.t?.stop(); } for (let i = 0; i < N; i += 3) fx.burst('feather', birds[i].pos, { count: 0.3 }); ghosts.dispose(); },
  });
}
const chest = (e, out) => out.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z);
