// Builds every shader a place needs before anything is drawn, a few at a time, waiting for each. On the console this work goes through
// a slow compiler: asking for all of it at once, or drawing with a shader that is not finished, can stop the graphics process.
import * as THREE from 'three';
import { passes } from './gpu.js';
const AT_ONCE = 3, PATIENCE = 30000, pause = (ms) => new Promise((ok) => setTimeout(ok, ms));
export function createPreparer(game, renderer, noReflect, pair) {
  const camera = new THREE.PerspectiveCamera(58, 1, 0.1, 900), dot = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType }), held = new WeakSet(); camera.layers.enable(noReflect);
  let run = 0; const api = { ready: false, slowest: [], tick: 0 };
  // A material shared by single, repeated and skinned objects makes three work out its settings again at every draw. Each kind gets its own copy
  // of the shared surfaces (render.material), with the same pictures and settings. The same goes for the material that draws shadows.
  const twins = new Map(), depth = {}, kindOf = (o) => (o.isInstancedMesh ? 'i' : o.isSkinnedMesh ? 's' : '') + (o.instanceColor ? 'c' : '') + (o.geometry?.attributes.color?.itemSize === 4 ? 'a' : '');
  function split(o) {
    if (!o.isMesh || Array.isArray(o.material)) return; const m = o.material, k = kindOf(o);
    if (o.castShadow && k && !o.customDepthMaterial && !m.alphaTest && !m.alphaMap && !m.displacementMap) o.customDepthMaterial = depth[k[0]] ||= new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking });
    if (!m.userData.shared) return; const base = m.userData.base || m, key = base.uuid + k; if (!base.userData.first) { base.userData.first = k || '-'; return; } if (base.userData.first === (k || '-')) return;
    if (!twins.has(key)) { const t = base.clone(); t.defines = { ...base.defines }; t.onBeforeCompile = base.onBeforeCompile; t.customProgramCacheKey = base.customProgramCacheKey; t.dispose = () => {}; t.userData = { shared: true, base }; twins.set(key, t); } o.material = twins.get(key);
  }
  // Bones are worked out once per picture, not once for each shadow, mirror and view.
  const once = (o) => { const k = o.skeleton; if (!k || k.frugal) return; k.frugal = true; const work = k.update; let done = -1; k.update = function () { if (done === api.tick) return; done = api.tick; work.call(this); }; };
  function collect(extra) { // one example of every different combination of material and mesh
    const seen = new Map(), look = (o) => {
      split(o); once(o); if (pair.ok) hook(o);
      const list = Array.isArray(o.material) ? o.material : o.material ? [o.material] : []; for (const m of list) {
        if (m.transparent && m.side === THREE.DoubleSide && !m.forceSinglePass) m.forceSinglePass = true; // otherwise built twice and drawn twice
        const a = o.geometry?.attributes || {}, k = [m.uuid, o.isInstancedMesh, !!o.instanceColor, o.isSkinnedMesh, !!a.color && a.color.itemSize, !!a.tangent, !!a.normal, !!o.geometry?.morphAttributes?.position, o.receiveShadow, o.castShadow && (o.customDepthMaterial?.uuid || 1)].join(); if (!seen.has(k)) seen.set(k, o); }
    }; game.scene.traverse(look); for (const o of extra) look(o); return [...seen.values()];
  }
  const plain = THREE.Object3D.prototype.onBeforeRender, here = new THREE.Vector3(), eye = new THREE.Vector3();
  // Meshes that choose their own detail by distance get the nearer of the two cameras.
  const hook = (o) => { const f = o.onBeforeRender; if (f === plain || f.paired) return; const g = function (r, s, cam, ...rest) { let c = cam; if (pair.on && pair.cams[1]) { here.setFromMatrixPosition(o.matrixWorld); const a = eye.setFromMatrixPosition(pair.cams[0].matrixWorld).distanceToSquared(here); if (eye.setFromMatrixPosition(pair.cams[1].matrixWorld).distanceToSquared(here) < a) c = pair.cams[1]; } f.call(this, r, s, c, ...rest); }; g.paired = true; o.onBeforeRender = g; };
  const build = (object, light, screen) => { pair.on = pair.ok && light === game.scene; const before = renderer.getRenderTarget(); renderer.setRenderTarget(screen ? null : dot); renderer.compile(object, screen === undefined ? camera : camera, light); renderer.setRenderTarget(before); pair.on = false; };
  // The shadow picture uses other, smaller shaders. Three picks them while drawing; this makes the same choice early.
  const SIDE = { [THREE.FrontSide]: THREE.BackSide, [THREE.BackSide]: THREE.FrontSide, [THREE.DoubleSide]: THREE.DoubleSide }, casts = new Map();
  function shadow(o) {
    const m = o.material; if (!o.castShadow || !o.isMesh || Array.isArray(m)) return; const side = m.shadowSide ?? SIDE[m.side], cut = m.alphaTest > 0 || !!m.alphaMap || !!(m.map && m.alphaTest > 0), own = o.customDepthMaterial;
    const key = [own?.uuid, side, cut && m.uuid, o.isInstancedMesh, !!o.instanceColor, o.isSkinnedMesh].join(); let d = own || casts.get(key); if (!d) casts.set(key, (d = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking }))); else if (!own) return;
    d.side = side; d.alphaTest = m.alphaTest; d.alphaMap = m.alphaMap || null; d.map = m.map || null; o.material = d; const fog = game.scene.fog; game.scene.fog = null; try { const was = pair.on; pair.on = false; const before = renderer.getRenderTarget(); renderer.setRenderTarget(dot); renderer.compile(o, camera, game.scene); renderer.setRenderTarget(before); pair.on = was; } finally { o.material = m; game.scene.fog = fog; }
  }
  async function settle(first) { // wait until every shader asked for since `first` is finished
    const t = performance.now(); for (;;) { let open = 0; const P = renderer.info.programs; for (let i = first; i < P.length; i++) if (!P[i].isReady()) open++; if (!open || performance.now() - t > PATIENCE) return performance.now() - t; await pause(4); }
  }
  api.late = () => { let n = 0; for (const p of renderer.info.programs) if (!held.has(p)) n++; return api.ready ? n : 0; }; // shaders built during play: should be 0
  api.lateNames = () => renderer.info.programs.filter((p) => !held.has(p)).map((p) => [p.name, p.cacheKey.length, p.cacheKey.slice(0, 40), p.cacheKey.slice(-90)].join(' | '));
  api.materials = () => { const all = new Set(twins.values()); game.scene.traverse((o) => { for (const m of Array.isArray(o.material) ? o.material : o.material ? [o.material] : []) all.add(m); }); return all; };
  api.cancel = () => { run++; api.ready = false; };
  api.start = async (extra, finish) => {
    const mine = ++run; api.ready = false; casts.clear(); const jobs = [...passes.flatMap((p) => p.screen ? [() => build(p.scene, p.scene, true), () => build(p.scene, p.scene, false)] : [() => build(p.scene, p.scene, false)]), ...collect(extra).flatMap((o) => o.castShadow ? [() => build(o, game.scene, false), () => shadow(o)] : [() => build(o, game.scene, false)])]; let slept = performance.now();
    for (let i = 0; i < jobs.length; i += AT_ONCE) {
      game.events.emit('loading', { part: 'render', done: i, of: jobs.length });
      const first = renderer.info.programs.length; for (let k = i; k < Math.min(jobs.length, i + AT_ONCE); k++) jobs[k]();
      if (renderer.info.programs.length > first) { const ms = await settle(first); if (ms > 400) { api.slowest.push([Math.round(ms), renderer.info.programs[first]?.name || jobs.length + ':' + i]); } window.__tell?.(`step Shaders ${Math.min(jobs.length, i + AT_ONCE)} of ${jobs.length}`); }
      if (performance.now() - slept > 60) { await pause(0); slept = performance.now(); } if (mine !== run) return false;
    }
    // Keep them. A level change would otherwise throw most away and build them again.
    for (const p of renderer.info.programs) if (!held.has(p)) { held.add(p); p.usedTimes++; p.scene = true; }
    for (const q of passes) renderer.properties.get(q.material).programs?.forEach((p) => { p.scene = false; });
    // Shaders that nothing has used for two places are let go, so the number stays level however long the brothers play.
    const all = renderer.info.programs; for (let i = all.length - 1; i >= 0; i--) { const p = all[i]; if (!held.has(p) || p.usedTimes > 1) { p.idle = 0; continue; } p.idle = (p.idle || 0) + 1; if (p.idle > 2) { all[i] = all[all.length - 1]; all.pop(); held.delete(p); p.destroy(); } }
    finish?.(); api.ready = true; return true;
  };
  return api;
}
