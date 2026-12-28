// Staging for the big moments: a camera that moves in, and a cue for the sound at every beat.
import * as THREE from 'three';
import { ease } from '../core/art.js';
const eye = new THREE.Vector3(), look = new THREE.Vector3(), aim = new THREE.Vector3();
export function createStage(S) {
  const { game } = S, on = [null, null];
  // Moves one player's own camera for a moment. Never takes over from a cutscene, and always hands back smoothly.
  // o: { sec, turn: [from, to] round the player, dist: [a, b], up: [a, b], look: [a, b] height looked at, fov: [a, b], at: a point to share the frame with }
  function shot(p, o) {
    if (game.save.data.settings?.stillCamera) return; const r = game.cameras.rigs[p.index]; if (r.override && r.override !== on[p.index]?.fn) return; const base = r.camera.fov = r.fov ?? 58; let t = 0; const keep = r.yaw, mix = (q, k) => q[0] + (q[1] - q[0]) * k;
    const fn = (cam, dt) => {
      const real = dt / Math.max(0.05, game.timeScale); t += real; const u = Math.min(1, t / o.sec), k = ease.inOut(u), a = keep + mix(o.turn || [0, 0], k), d = mix(o.dist, k);
      look.set(p.pos.x, p.pos.y + mix(o.look || [1.4, 1.4], k), p.pos.z); if (o.at) { aim.copy(o.at).sub(p.pos).multiplyScalar(0.42); look.x += aim.x; look.z += aim.z; }
      eye.set(look.x + Math.sin(a) * d, p.pos.y + mix(o.up, k), look.z + Math.cos(a) * d); eye.y = Math.max(eye.y, game.world.heightAt(eye.x, eye.z) + 0.85, (game.world.waterLevel ?? -99) + 0.35);
      cam.position.lerp(eye, 1 - Math.exp(-11 * real)); r.shake = Math.max(0, r.shake - real * 2); const q = r.shake * r.shake * 0.3; cam.position.x += (Math.random() - 0.5) * q; cam.position.y += (Math.random() - 0.5) * q; cam.lookAt(look); cam.fov = base + ((o.fov ? mix(o.fov, k) : base) - base) * Math.min(1, t * 6) * Math.min(1, (o.sec - t) * 5 + 0.05);
      if (t >= o.sec || p.downed) end(p.index);
    };
    end(p.index); on[p.index] = { fn }; r.override = fn;
  }
  function end(i) { const r = game.cameras.rigs[i]; if (on[i] && r.override === on[i].fn) r.override = null; if (on[i]) r.camera.fov = r.fov ?? 58; on[i] = null; }
  // The camera takes a little of every blow: pushed along the swing, then drawn back. Only the picture moves, never the aim.
  const push = [0, 1].map(() => ({ x: new THREE.Vector3(), v: new THREE.Vector3() })), base = game.cameras.update;
  game.cameras.update = (dt) => { base(dt); const real = Math.min(0.05, dt / Math.max(0.05, game.timeScale)); push.forEach((s, i) => { if (s.x.lengthSq() + s.v.lengthSq() < 1e-7) return; for (let k = 0; k < 2; k++) { s.v.addScaledVector(s.x, -520 * real / 2).multiplyScalar(Math.exp(-26 * real / 2)); s.x.addScaledVector(s.v, real / 2); } game.cameras.rigs[i].camera.position.add(s.x); }); };
  return {
    nudge(i, dir, power) { push[i].v.addScaledVector(dir, power); },
    shot, cue(name, pos, p) { game.events.emit('combat:cue', { name, pos: pos ? { x: pos.x, y: pos.y, z: pos.z } : null, player: p || null }); },
    ultimate(p) { shot(p, SHOTS[p.classId]); }, finisher(p, e) { const s = e.pos.x > p.pos.x ? 1 : -1; shot(p, { sec: 1.15, turn: [0.75 * s, 0.35 * s], dist: [4.6, 5.4], up: [1.0, 1.9], look: [1.3, 1.5], fov: [44, 54], at: e.pos.clone() }); },
    clear() { end(0); end(1); },
  };
}
const SHOTS = {
  stormbinder: { sec: 1.9, turn: [0.15, 0], dist: [4.4, 8.6], up: [1.0, 1.7], look: [2.6, 3.6], fov: [62, 72] }, // low, looking up at the wound
  bonesinger: { sec: 1.7, turn: [0.5, 0.1], dist: [5.5, 9.5], up: [0.9, 2.4], look: [1.8, 2.2], fov: [52, 66] },
  glasswright: { sec: 1.5, turn: [-1.0, 0], dist: [3.6, 9.5], up: [1.4, 3.6], look: [1.3, 1.8], fov: [46, 64] },
  tidecaller: { sec: 1.6, turn: [0.6, 0], dist: [4.0, 10.5], up: [0.7, 4.4], look: [1.5, 1.4], fov: [50, 66] },
};
