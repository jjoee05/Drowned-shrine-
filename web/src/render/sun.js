// The one shadow-casting light. The shadow map covers both players while they are near each other and is drawn once per frame;
// when they split up, each view gets its own. It moves in whole texels, so shadows do not crawl.
import * as THREE from 'three';
const HALF = 40, SIZE = 2048;
export function createSun(game, moods) {
  const light = new THREE.DirectionalLight(0xffffff, 3); light.castShadow = true; light.shadow.mapSize.set(SIZE, SIZE); light.shadow.bias = -0.0004; light.shadow.normalBias = 0.045; light.shadow.radius = 1.6;
  Object.assign(light.shadow.camera, { left: -HALF, right: HALF, top: HALF, bottom: -HALF, near: 1, far: 190 }); light.shadow.camera.updateProjectionMatrix(); game.scene.add(light, light.target); light.name = 'sun';
  const mid = new THREE.Vector3(), f = new THREE.Vector3(), r = new THREE.Vector3(), u = new THREE.Vector3(), Y = new THREE.Vector3(0, 1, 0), centres = [new THREE.Vector3(), new THREE.Vector3()], fwd = new THREE.Vector3(); let split = false, count = 1;
  function place(c) {
    f.copy(moods.now.dir); r.crossVectors(Y, f).normalize(); u.crossVectors(f, r); const t = HALF * 2 / SIZE, a = Math.round(c.dot(r) / t) * t, b = Math.round(c.dot(u) / t) * t, d = c.dot(f);
    mid.set(0, 0, 0).addScaledVector(r, a).addScaledVector(u, b).addScaledVector(f, d); light.target.position.copy(mid); light.position.copy(mid).addScaledVector(f, 95); light.target.updateMatrixWorld(); light.updateMatrixWorld();
  }
  return {
    light,
    plan(views) {
      count = views.length; light.color.copy(moods.now.sun); light.intensity = moods.now.sunPower * moods.dip * (moods.now.phys > 0.01 ? 1.7 : 1.35);
      for (let i = 0; i < count; i++) { const e = views[i].camera.matrixWorld.elements; fwd.set(-e[8], 0, -e[10]).normalize(); centres[i].copy(game.players[views[i].player ?? i].pos).addScaledVector(fwd, 14); }
      const d = count > 1 ? centres[0].distanceTo(centres[1]) : 0; split = split ? d > 30 : d > 36; if (!split && count > 1) centres[0].lerp(centres[1], 0.5);
    },
    aim(i, renderer) { if (i > 0 && !split) return; place(centres[i]); renderer.shadowMap.needsUpdate = true; },
  };
}
