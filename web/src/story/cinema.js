// In-engine film. One wide picture is drawn as two halves of the same lens, so the split screen disappears, and at the end each half
// slides to its own player and the game carries on without a cut. Both players' buttons are asleep until then. A or Start skips.
import * as THREE from 'three';
import { ease } from '../core/art.js';
const A = new THREE.Vector3(), B = new THREE.Vector3(), PA = new THREE.Vector3(), PB = new THREE.Vector3(), Q = new THREE.Quaternion(), QB = new THREE.Quaternion(), M = new THREE.Matrix4(), UP = new THREE.Vector3(0, 1, 0), KEYS = ['jump', 'dodge', 'attack', 'heavy', 'interact', 'parry', 'spell1', 'spell2', 'ultimate', 'build', 'prev', 'next', 'pause', 'view'];
export function createCinema(game, show) {
  let now = null, t = 0, line = 0, wantSkip = false, cut = -1, dim = 1; const mute = [new Set(), new Set()];
  // Reads the buttons first, then hides them from the game. A button still held when the film ends stays hidden until it is let go.
  const read = game.input.update; game.input.update = () => { read(); for (let i = 0; i < 2; i++) { const p = game.input.players[i]; if (now) { if (t > 0.6 && (p.jump.pressed || p.pause.pressed)) wantSkip = true; for (const b of KEYS) if (p[b].down) mute[i].add(b); p.move.x = p.move.y = p.look.x = p.look.y = 0; } for (const b of KEYS) { if (!p[b].down) { mute[i].delete(b); if (now) p[b].released = false; } else if (now || mute[i].has(b)) p[b].down = p[b].pressed = p[b].released = false; } } };
  // Where the game's own camera will be for this player.
  function home(i, pos, look) { const r = game.cameras.rigs[i], p = game.players[i]; look.copy(p.pos); look.y += r.high; look.x += Math.cos(r.yaw) * r.side; look.z -= Math.sin(r.yaw) * r.side; pos.set(Math.sin(r.yaw) * Math.cos(r.pitch), Math.sin(r.pitch), Math.cos(r.yaw) * Math.cos(r.pitch)).multiplyScalar(r.dist).add(look); }
  function lift(v, gap = 0.7) { const W = game.world; v.y = Math.max(v.y, W.heightAt(v.x, v.z) + gap, W.waterLevel + 0.5); }
  const at = (keys, k, out) => { const n = keys.length - 1, f = Math.min(n - 1e-6, Math.max(0, k * n)), i = Math.floor(f), u = f - i, p0 = keys[Math.max(0, i - 1)], p1 = keys[i], p2 = keys[i + 1], p3 = keys[Math.min(n, i + 2)]; const c = (a, b, d, e) => 0.5 * (2 * b + (d - a) * u + (2 * a - 5 * b + 4 * d - e) * u * u + (3 * b - a - 3 * d + e) * u * u * u); return out.set(c(p0[0], p1[0], p2[0], p3[0]), c(p0[1], p1[1], p2[1], p3[1]), c(p0[2], p1[2], p2[2], p3[2])); };
  // shots: { from, to, eye: [[x,y,z]...], look: [[x,y,z]...], fov }. y is metres above the ground of the first player.
  function frame(cam, i) {
    const f = now; if (!f) return; let s = f.shots[0]; for (const q of f.shots) if (t >= q.from) s = q; const k = Math.min(1, Math.max(0, (t - s.from) / (s.to - s.from))), e = s.even ? k : k * k * (3 - 2 * k) * 0.6 + k * 0.4, base = f.y; at(s.eye, e, A); at(s.look, e, B); A.y += base; B.y += base; lift(A, s.gap); let fov = s.fov || 46;
    const land = Math.min(1, Math.max(0, (t - (f.len - f.land)) / f.land)), g = ease.inOut(land); M.lookAt(A, B, UP); Q.setFromRotationMatrix(M);
    if (land > 0) { home(i, PA, PB); const free = game.world.clear?.(PB, PA) ?? 1; if (free < 1) PA.sub(PB).multiplyScalar(free).add(PB); M.lookAt(PA, PB, UP); QB.setFromRotationMatrix(M); A.lerp(PA, g); A.y += Math.sin(Math.PI * g) * (f.arc || 0); lift(A, 0.5); Q.slerp(QB, g); fov += (game.cameras.rigs[i].fov - fov) * g; }
    cam.position.copy(A); cam.quaternion.copy(Q); cam.fov = fov; const o = (i ? 0.5 : -0.5) * (1 - g); cam.setViewOffset(1, 1, o, 0, 1, 1);
  }
  function stop(skipped) {
    if (!now) return; const f = now; now = null; game.cameras.rigs.forEach((r, i) => { r.override = null; r.camera.clearViewOffset(); if (skipped) { home(i, PA, PB); r.camera.position.copy(PA); r.camera.fov = r.fov; } r.eased = r.dist; r.reach = 1; }); show.film(false); if (!skipped) show.fade(0); else dim = 1; game.ui?.cinema?.(false); f.done?.(skipped); game.events.emit('story:cinematic', { id: f.id, on: false, skipped: !!skipped });
  }
  return {
    get on() { return !!now; }, get time() { return t; }, get id() { return now?.id || null; }, seek(v) { t = v; }, stop,
    play(f) { if (now) stop(true); t = 0; line = 0; cut = -1; wantSkip = false; dim = f.dark === false ? 0 : 1; now = { land: 2, y: game.players[0].pos.y, ...f }; for (const r of game.cameras.rigs) r.override = null; game.cameras.rigs.forEach((r, i) => { r.override = (cam) => frame(cam, i); }); game.ui?.cinema?.(true); show.hush(); show.film(true); show.fade(dim); game.events.emit('story:cinematic', { id: f.id, on: true, seconds: f.len }); },
    update(dt) {
      if (!now) { if (dim > 0) { dim = Math.max(0, dim - dt * 2.6); show.fade(dim); } return; }
      t += dt; const f = now; for (const p of game.players) { p.invuln = Math.max(p.invuln, 0.3); p.vel.x = p.vel.z = 0; } if (f.title && t > 0.9 && t - dt <= 0.9) show.place(...f.title); if (t > 1.2 && t - dt <= 1.2) show.skippable(); // the loading screen, with the same name on it, is gone by then if (wantSkip) { stop(true); return; }
      while (f.lines && line < f.lines.length && t >= f.lines[line].at) { const q = f.lines[line++]; show.caption(q.text, q.who, q.sec); } if (f.title && t > f.len - f.land * 0.75) show.unplace();
      let d = Math.max(0, 1 - t / 0.9) * (f.dark === false ? 0 : 1); for (const s of f.shots) if (s.from > 0 && !s.flow) d = Math.max(d, 1 - Math.abs(t - s.from) / 0.38); show.fade(ease.inOut(Math.max(0, Math.min(1, d)))); f.tick?.(t, dt); if (t >= f.len) stop(false);
    },
  };
}
