// The one shadow-casting light. The shadow map covers both players while they are near each other and is drawn once per frame;
// when they split up, each view gets its own. It moves in whole texels, so shadows do not crawl.
import * as THREE from 'three';
const REACH = [27, 40, 62], SIZE = 2048;
export function createSun(game, moods) {
  const light = new THREE.DirectionalLight(0xffffff, 3); light.castShadow = true; light.shadow.mapSize.set(SIZE, SIZE); light.shadow.bias = -0.0007; light.shadow.normalBias = 0.055; light.shadow.radius = 1.6;
  Object.assign(light.shadow.camera, { left: -27, right: 27, top: 27, bottom: -27, near: 1, far: 190 }); light.shadow.camera.updateProjectionMatrix(); game.scene.add(light, light.target); light.name = 'sun';
  const blind = new THREE.PerspectiveCamera(1, 1, 0.1, 0.2), dot = new THREE.WebGLRenderTarget(1, 1); blind.layers.enableAll(); blind.layers.disable(30); /* parked spell lights (lights.js): seeing them changed the light count and made three rework every material */ blind.position.set(0, 9e4, 0); blind.lookAt(0, 1e5, 1); blind.updateMatrixWorld();
  const mid = new THREE.Vector3(), f = new THREE.Vector3(), r = new THREE.Vector3(), u = new THREE.Vector3(), Y = new THREE.Vector3(0, 1, 0), centres = [new THREE.Vector3(), new THREE.Vector3()], fwd = new THREE.Vector3(); let split = false, count = 1, wide = 0, HALF = REACH[0]; const box = (k) => { wide = k; HALF = REACH[k]; Object.assign(light.shadow.camera, { left: -HALF, right: HALF, top: HALF, bottom: -HALF }); light.shadow.camera.updateProjectionMatrix(); };
  function place(c) {
    f.copy(moods.now.dir); r.crossVectors(Y, f).normalize(); u.crossVectors(f, r); const t = HALF * 2 / SIZE, a = Math.round(c.dot(r) / t) * t, b = Math.round(c.dot(u) / t) * t, d = c.dot(f);
    mid.set(0, 0, 0).addScaledVector(r, a).addScaledVector(u, b).addScaledVector(f, d); light.target.position.copy(mid); light.position.copy(mid).addScaledVector(f, 95); light.target.updateMatrixWorld(); light.updateMatrixWorld();
  }
  return {
    light,
    plan(views, together) {
      count = views.length; light.color.copy(moods.now.sun); light.intensity = moods.now.sunPower * moods.dip * moods.grey * (moods.now.phys > 0.01 ? 2.15 : 1.35);
      for (let i = 0; i < count; i++) { const e = views[i].camera.matrixWorld.elements; fwd.set(-e[8], 0, -e[10]).normalize(); centres[i].copy(game.players[views[i].player ?? i].pos).addScaledVector(fwd, 9); }
      const d = count > 1 ? centres[0].distanceTo(centres[1]) : 0; if (together) { split = false; const need = d * 0.5 + 15; let k = wide; while (k < 2 && need > REACH[k]) k++; while (k > 0 && need < REACH[k - 1] - 4) k--; if (k !== wide) box(k); } else split = split ? d > 18 : d > 23; if (!split && count > 1) centres[0].lerp(centres[1], 0.5);
    },
    // Draws the shadow map on its own, with light versions of everything, before any picture is drawn. Nothing reaches the screen here.
    aim(i, renderer, lod, batch, every, frame) {
      if (i > 0 && !split) return; if (!split && light.shadow.map && frame % every !== 1 % every) return; place(centres[i]);
      const draw = renderer.renderBufferDirect; renderer.renderBufferDirect = function (cam, ...a) { if (cam !== blind) draw.call(renderer, cam, ...a); };
      batch.use(2, null, centres[i], 0, 0, 0.005, HALF * 1.5); lod.use(centres[i], 0, 0, 0.09, 0.005); renderer.shadowMap.needsUpdate = true; try { renderer.setRenderTarget(dot); renderer.render(game.scene, blind); } finally { renderer.renderBufferDirect = draw; lod.back(); batch.back(); }
    },
  };
}
