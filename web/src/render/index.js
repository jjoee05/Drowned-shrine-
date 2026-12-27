// PLACEHOLDER, owned by job 1. Plain forward render of each view. Keep create(), frame(), and the methods below.
import * as THREE from 'three';
export function create(game) {
  const renderer = new THREE.WebGLRenderer({ canvas: game.canvas, antialias: true, powerPreference: 'high-performance' });
  renderer.shadowMap.enabled = true; renderer.toneMapping = THREE.ACESFilmicToneMapping;
  let W = 0, H = 0;
  function resize() { W = innerWidth; H = innerHeight; renderer.setPixelRatio(1); renderer.setSize(W, H, false); }
  addEventListener('resize', resize); resize();
  return {
    renderer,
    material(kind, opts = {}) { const c = { stone: 0x8d9488, moss: 0x5f7f3b, wood: 0x6d4b33, brass: 0xb58a3e, bark: 0x4a382b, cloth: 0x33507a, bone: 0xe4dcc2, ground: 0x64803f, glass: 0xbfefff }[kind] ?? 0xffffff; return new THREE.MeshStandardMaterial({ color: c, roughness: 0.8, ...opts }); },
    glow(color = 0x6fe8ff, strength = 2) { return new THREE.MeshStandardMaterial({ color: 0x000000, emissive: color, emissiveIntensity: strength }); },
    setMood() {},
    frame(views) {
      renderer.setScissorTest(true);
      for (const v of views) {
        const x = v.rect.x * W, w = v.rect.w * W, h = v.rect.h * H, y = H - v.rect.y * H - h;
        renderer.setViewport(x, y, w, h); renderer.setScissor(x, y, w, h);
        v.camera.aspect = w / h; v.camera.updateProjectionMatrix(); renderer.render(game.scene, v.camera);
      }
    },
  };
}
