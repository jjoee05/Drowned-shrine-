// One follow camera per player, plus the split-screen rectangles (0..1, origin top left).
import * as THREE from 'three';
export function createCameras(game) {
  const make = () => ({ camera: new THREE.PerspectiveCamera(58, 1, 0.1, 900), yaw: 0, pitch: 0.32, dist: 7.5, shake: 0, override: null });
  const rigs = [make(), make()];
  const want = new THREE.Vector3(), look = new THREE.Vector3();
  function update(dt) {
    rigs.forEach((r, i) => {
      const p = game.players[i], inp = game.input.players[i];
      r.yaw -= inp.look.x * 2.6 * dt; r.pitch = THREE.MathUtils.clamp(r.pitch - inp.look.y * 1.6 * dt, -0.1, 1.1);
      if (r.override) { r.override(r.camera, dt); return; }
      look.copy(p.pos); look.y += 1.5;
      want.set(Math.sin(r.yaw) * Math.cos(r.pitch), Math.sin(r.pitch), Math.cos(r.yaw) * Math.cos(r.pitch)).multiplyScalar(r.dist).add(look);
      const over = game.world.heightAt(want.x, want.z) + 0.5 - want.y; if (over > 0 && over < 1.4) want.y += over; // gentle ground lifts the camera, a wall brings it closer
      const free = game.world.clear?.(look, want) ?? 1; if (free < 1) want.sub(look).multiplyScalar(free).add(look);
      r.camera.position.lerp(want, 1 - Math.exp(-12 * dt));
      r.shake = Math.max(0, r.shake - dt * 2);
      if (r.shake > 0) { const s = r.shake * r.shake * 0.35; r.camera.position.x += (Math.random() - 0.5) * s; r.camera.position.y += (Math.random() - 0.5) * s; }
      r.camera.lookAt(look);
    });
  }
  function snap() { rigs.forEach((r, i) => { r.camera.position.copy(game.players[i].pos).add(new THREE.Vector3(0, 4, 8)); }); }
  const views = () => (game.flow.state === 'title' ? [{ camera: rigs[0].camera, player: 0, rect: { x: 0, y: 0, w: 1, h: 1 } }]
    : rigs.map((r, i) => ({ camera: r.camera, player: i, rect: { x: i * 0.5, y: 0, w: 0.5, h: 1 } })));
  return { rigs, update, snap, views, shake(i, amount) { rigs[i].shake = Math.min(1, rigs[i].shake + amount); } };
}
