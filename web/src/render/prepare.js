// Builds every shader a place needs before anything is drawn, a few at a time, waiting for each. On the console this work goes through
// a slow compiler: asking for all of it at once, or drawing with a shader that is not finished, can stop the graphics process.
import * as THREE from 'three';
import { passes } from './gpu.js';
const AT_ONCE = 3, PATIENCE = 30000, pause = (ms) => new Promise((ok) => setTimeout(ok, ms));
export function createPreparer(game, renderer, noReflect) {
  const camera = new THREE.PerspectiveCamera(58, 1, 0.1, 900), dot = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType }), held = new WeakSet(); camera.layers.enable(noReflect);
  let run = 0; const api = { ready: false, slowest: [] };
  function collect(extra) { // one example of every different combination of material and mesh
    const seen = new Map(), look = (o) => {
      const list = Array.isArray(o.material) ? o.material : o.material ? [o.material] : []; for (const m of list) {
        if (m.transparent && m.side === THREE.DoubleSide && !m.forceSinglePass) m.forceSinglePass = true; // otherwise built twice and drawn twice
        const a = o.geometry?.attributes || {}, k = [m.uuid, o.isInstancedMesh, !!o.instanceColor, o.isSkinnedMesh, !!a.color && a.color.itemSize, !!a.tangent, !!a.normal, !!o.geometry?.morphAttributes?.position, o.receiveShadow].join(); if (!seen.has(k)) seen.set(k, o); }
    }; game.scene.traverse(look); for (const o of extra) look(o); return [...seen.values()];
  }
  const build = (object, light, screen) => { const before = renderer.getRenderTarget(); renderer.setRenderTarget(screen ? null : dot); renderer.compile(object, screen === undefined ? camera : camera, light); renderer.setRenderTarget(before); };
  async function settle(first) { // wait until every shader asked for since `first` is finished
    const t = performance.now(); for (;;) { let open = 0; const P = renderer.info.programs; for (let i = first; i < P.length; i++) if (!P[i].isReady()) open++; if (!open || performance.now() - t > PATIENCE) return performance.now() - t; await pause(4); }
  }
  api.cancel = () => { run++; api.ready = false; };
  api.start = async (extra, finish) => {
    const mine = ++run; api.ready = false; const jobs = [...passes.map((p) => () => build(p.scene, p.scene, p.screen)), ...collect(extra).map((o) => () => build(o, game.scene, false))]; let slept = performance.now();
    for (let i = 0; i < jobs.length; i += AT_ONCE) {
      const first = renderer.info.programs.length; for (let k = i; k < Math.min(jobs.length, i + AT_ONCE); k++) jobs[k]();
      if (renderer.info.programs.length > first) { const ms = await settle(first); if (ms > 400) { api.slowest.push([Math.round(ms), renderer.info.programs[first]?.name || jobs.length + ':' + i]); } window.__tell?.(`step Shaders ${Math.min(jobs.length, i + AT_ONCE)} of ${jobs.length}`); }
      if (performance.now() - slept > 60) { await pause(0); slept = performance.now(); } if (mine !== run) return false;
    }
    // Keep them. A level change would otherwise throw most away and build them again.
    for (const p of renderer.info.programs) if (!held.has(p)) { held.add(p); p.usedTimes++; }
    finish?.(); api.ready = true; return true;
  };
  return api;
}
