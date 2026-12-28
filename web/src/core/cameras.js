// One follow camera per player, plus the split-screen rectangles (0..1, origin top left).
import * as THREE from 'three';
// Click the right stick to change view. side: metres to the right of the player, high: where the camera looks.
export const VIEWS = [
  { name: 'Close', dist: 2.75, side: 0.36, high: 1.5, fov: 60 }, { name: 'Shoulder', dist: 1.9, side: 0.46, high: 1.58, fov: 64 },
  { name: 'Middle', dist: 4.1, side: 0.26, high: 1.45, fov: 58 }, { name: 'Wide', dist: 6, side: 0, high: 1.4, fov: 56 },
];
export function createCameras(game) {
  const kept = () => ((game.save.data.settings ||= {}).views ||= [0, 0]);
  const make = () => ({ camera: new THREE.PerspectiveCamera(58, 1, 0.1, 900), yaw: 0, pitch: 0.13, dist: 2.75, side: 0.36, high: 1.5, fov: 60, reach: 1, turnX: 0, turnY: 0, y: null, shake: 0, override: null });
  const rigs = [make(), make()], cut = new THREE.Vector3();
  function view(i, n) { const k = (n + VIEWS.length) % VIEWS.length, v = VIEWS[k]; Object.assign(rigs[i], { view: k, dist: v.dist, side: v.side, high: v.high, fov: v.fov }); kept()[i] = k; }
  rigs.forEach((r, i) => view(i, kept()[i] | 0));
  const want = new THREE.Vector3(), look = new THREE.Vector3();
  // How far from the player towards the camera nothing solid stands in the way, 0..1. Uses the same shapes players bump into, a little fatter.
  function open(a, b) {
    const dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z, len = Math.hypot(dx, dz) || 1e-4; let free = 1;
    for (const c of game.world.colliders) {
      if (c.off || c.low) continue; const fat = 0.38, R = (c.r ?? Math.hypot(c.hx, c.hz)) + fat, t = Math.max(0, Math.min(1, ((c.x - a.x) * dx + (c.z - a.z) * dz) / (len * len))), ex = a.x + dx * t - c.x, ez = a.z + dz * t - c.z; if (ex * ex + ez * ez > R * R) continue;
      const top = c.top ?? game.world.heightAt(c.x, c.z) + 2.6;
      for (let k = 1; k <= 10; k++) { const q = k / 10; if (q >= free) break; const y = a.y + dy * q; if (y > top + 0.25) continue; const x = a.x + dx * q - c.x, z = a.z + dz * q - c.z; let hit;
        if (c.r) hit = x * x + z * z < (c.r + fat) ** 2; else { const s = Math.sin(c.yaw || 0), o = Math.cos(c.yaw || 0); hit = Math.abs(x * o - z * s) < c.hx + fat && Math.abs(x * s + z * o) < c.hz + fat; }
        if (hit) { free = Math.max(0.28, q - 0.1); break; } }
    }
    return free;
  }
  function update(dt) {
    rigs.forEach((r, i) => {
      const p = game.players[i], inp = game.input.players[i];
      // Fine near the middle of the stick, quick at the edge, with a very short ease so it feels weighted but never late.
      const curve = (v) => v * (0.35 + 0.65 * v * v), soft = 1 - Math.exp(-22 * dt); r.turnX += (curve(inp.look.x) * 3 - r.turnX) * soft; r.turnY += (curve(inp.look.y) * 1.8 - r.turnY) * soft;
      // Drawing a bow: in over the shoulder, a longer lens, a steadier hand. The crosshair is the exact middle of the view.
      r.aim = (r.aim || 0) + ((p.aiming && !r.override ? 1 : 0) - (r.aim || 0)) * (1 - Math.exp(-(p.aiming ? 11 : 6) * dt)); const a = r.aim, steady = 1 - 0.5 * a;
      r.yaw -= r.turnX * steady * dt; r.pitch = THREE.MathUtils.clamp(r.pitch - r.turnY * steady * dt, -0.3 - 0.35 * a, 0.9);
      if (r.override) { r.override(r.camera, dt); return; }
      if (inp.view?.pressed) { view(i, r.view + 1); game.save.write(); game.events.emit('camera:view', { player: p, name: VIEWS[r.view].name }); }
      const lens = r.fov + (46 - r.fov) * a; if (Math.abs(r.camera.fov - lens) > 0.05) { r.camera.fov += (lens - r.camera.fov) * (1 - Math.exp(-14 * dt)); r.camera.updateProjectionMatrix(); }
      // In a fight the camera steps back and out to the side, so your own shoulders never hide the enemy you are hitting.
      const foe = game.entities.gap(p.pos, 16, 'enemy'); const boss = game.world.level?.kind === 'boss' && foe < 15;
      if (foe < 8) r.calm = 1.6; else r.calm = Math.max(0, (r.calm || 0) - dt); const aim = boss || r.calm > 0 ? 1 : 0; r.fight = (r.fight || 0) + (aim - (r.fight || 0)) * (1 - Math.exp(-(aim ? 4 : 2) * dt));
      r.tall = (r.tall || 0) + ((boss ? 1 : 0) - (r.tall || 0)) * (1 - Math.exp(-1.6 * dt)); if (boss && !inp.look.y && a < 0.1) r.pitch += (0.03 - r.pitch) * (1 - Math.exp(-0.8 * dt)); // gods are tall
      const f = r.fight, D = r.dist + (Math.max(r.dist, boss ? 8.4 : 3.6) - r.dist) * f, S = r.side + (Math.max(r.side, 0.8) - r.side) * f, Da = D + (2.3 - D) * a, Sa = S + (0.6 - S) * a;
      const pace = 1 - Math.exp(-(7 + 8 * a) * dt); r.eased = (r.eased ?? Da) + (Da - (r.eased ?? Da)) * pace; r.slide = (r.slide ?? Sa) + (Sa - (r.slide ?? Sa)) * pace;
      // Height is eased (steps, landings); left, right and distance are exact, so the character never drifts about in the picture.
      r.y = r.y == null || Math.abs(p.pos.y - r.y) > 3 ? p.pos.y : r.y + (p.pos.y - r.y) * (1 - Math.exp(-16 * dt));
      look.copy(p.pos); look.y = r.y + r.high + (0.2 * (r.fight || 0) + 1.15 * (r.tall || 0)) * (1 - a) + 0.14 * a; const out = r.slide * Math.min(1, 0.15 + r.reach); look.x += Math.cos(r.yaw) * out; look.z -= Math.sin(r.yaw) * out; // pushed in close: nearer the middle, or the character leaves the picture
      want.set(Math.sin(r.yaw) * Math.cos(r.pitch), Math.sin(r.pitch), Math.cos(r.yaw) * Math.cos(r.pitch)).multiplyScalar(r.eased).add(look);
      const over = game.world.heightAt(want.x, want.z) + 0.5 - want.y; if (over > 0 && over < 1.4) want.y += over; // gentle ground lifts the camera, a wall brings it closer
      const free = Math.min(game.world.clear?.(look, want) ?? 1, open(look, want)); r.reach = free < r.reach ? free : r.reach + (free - r.reach) * (1 - Math.exp(-4 * dt)); if (r.reach < 0.999) want.sub(look).multiplyScalar(r.reach).add(look);
      const jump = r.camera.position.distanceTo(want); if (jump > 1.2 && jump < 14) r.camera.position.lerp(want, 1 - Math.exp(-14 * dt)); else r.camera.position.copy(want); // eases only after a cinematic or a teleport
      r.shake = Math.max(0, r.shake - dt * 2);
      if (r.shake > 0) { const s = r.shake * r.shake * 0.35; r.camera.position.x += (Math.random() - 0.5) * s; r.camera.position.y += (Math.random() - 0.5) * s; }
      r.camera.lookAt(look);
    });
  }
  function snap() { rigs.forEach((r, i) => { r.camera.position.copy(game.players[i].pos).add(cut.set(Math.sin(r.yaw) * r.dist, 1.9, Math.cos(r.yaw) * r.dist)); r.eased = r.dist; r.reach = 1; r.y = null; r.turnX = r.turnY = 0; }); }
  const views = () => (game.flow.state === 'title' ? [{ camera: rigs[0].camera, player: 0, rect: { x: 0, y: 0, w: 1, h: 1 } }]
    : rigs.map((r, i) => ({ camera: r.camera, player: i, rect: { x: i * 0.5, y: 0, w: 0.5, h: 1 } })));
  return { rigs, view, VIEWS, update, snap, views, shake(i, amount) { rigs[i].shake = Math.min(1, rigs[i].shake + amount); } };
}
