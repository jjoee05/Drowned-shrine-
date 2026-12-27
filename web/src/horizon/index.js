// Everything past walking distance, painted offline (dev/paint.c) and drawn in one call per view. See README.md.
import * as THREE from 'three';
import { atm } from '../render/atmosphere.js';
import { PALETTE, GLOW } from '../core/art.js';
import { VERT, FRAG, mirrorShader } from './shader.js';

// centre: where the painter stood. eye: metres above the water. walls: distance of the two layers, which sets how they slide as players walk. sheet: height, start, strength and scale of the mist on the water.
const PLACES = {
  home: { name: 'home', rows: [472, 456], eye: 4, walls: [1150, 8000], air: 0.62, sheet: [0.7, 60, 0.34, 0.021] },
  'r1-l1': { name: 'marsh', rows: [240, 408], eye: 5, walls: [900, 7000], air: 1, sheet: [0.9, 60, 0.5, 0.021] },
  'r1-l2': { name: 'stair', rows: [432, 424], eye: 30, walls: [900, 8000], air: 1, sheet: [3.4, 34, 1.7, 0.011] },
  'r1-boss': { name: 'boss', rows: [480, 416], eye: 5, walls: [480, 7500], air: 1, sheet: [0.8, 50, 0.4, 0.021] },
};

function geometry() { // a round band for the painting, then a flat ring for the mist: one mesh, one draw
  const pos = [], kind = [], idx = [], N = 72, D = Math.PI / 180, band = [-40, -8, 0, 12, 26, 43], ring = [30, 90, 200, 420, 695];
  const strip = (rows, at, k) => { rows.forEach((q, j) => { for (let i = 0; i <= N; i++) { const a = (i / N) * Math.PI * 2, [r, y] = at(q), o = pos.length / 3; pos.push(Math.sin(a) * r, y, Math.cos(a) * r); kind.push(k); if (j && i < N) { const p = o - N - 1; idx.push(p, p + 1, o, p + 1, o + 1, o); } } }); };
  strip(band, (e) => [100, 100 * Math.tan(e * D)], 0); strip(ring, (r) => [r, 0], 1);
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('kind', new THREE.Float32BufferAttribute(kind, 1)); g.setIndex(idx); return g;
}
// Pictures are unpacked by the browser's own workers, one at a time, so at most one unpacked copy exists beside those already on the graphics card.
async function unpack(blob, most) {
  const plain = { premultiplyAlpha: 'none', colorSpaceConversion: 'none' }; let image = await createImageBitmap(blob, plain);
  if (image.width > most) { const h = Math.round(image.height * most / image.width); image.close(); image = await createImageBitmap(blob, { ...plain, resizeWidth: most, resizeHeight: h, resizeQuality: 'high' }); }
  const t = new THREE.Texture(image); t.flipY = false; t.wrapS = THREE.RepeatWrapping; t.wrapT = THREE.ClampToEdgeWrapping; t.generateMipmaps = true; t.minFilter = THREE.LinearMipmapLinearFilter; t.needsUpdate = true; t.onUpdate = () => { t.onUpdate = null; image.close(); }; return t;
}
const file = async (name) => { const r = await fetch(new URL(`./baked/${name}.webp`, import.meta.url)); if (!r.ok) throw new Error('missing picture ' + name); return r.blob(); };
const breathe = () => new Promise((ok) => setTimeout(ok, 0));

export function createHorizon(game) {
  if (game.world) game.world.farScenery = false; // job 2 leaves out its own mountains and far trees
  const blank = new THREE.DataTexture(new Uint8Array(4), 1, 1), v = (value) => ({ value }), ref = () => game.render.sky.uniforms; blank.needsUpdate = true;
  let mesh = null, live = [], run = 0, hills = null, flat = null, held = null; const report = { place: null, ms: 0, slowestUpload: 0, cardMB: 0, peakMB: 0 };
  const u = { atm: v(atm), colourTex: v(blank), lightTex: v(blank), marksTex: v(blank), noiseTex: v(null), centre: v(new THREE.Vector4()), sheet: v(new THREE.Vector4()), look: v(new THREE.Vector4()), rows: v(new THREE.Vector2(512, 1024)), teal: v(PALETTE.safe), skyCol: v(null), horizonCol: v(null), ambient: v(1), air: v(1), dip: v(1) };
  function build() { // shares the sky's own numbers, so nothing is copied per frame
    const s = ref(); for (const k of ['noiseTex', 'skyCol', 'horizonCol', 'ambient', 'air', 'dip']) u[k] = s[k];
    const m = new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: FRAG, uniforms: u, transparent: true, depthWrite: false, side: THREE.DoubleSide, forceSinglePass: true, toneMapped: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, blendSrcAlpha: THREE.ZeroFactor, blendDstAlpha: THREE.OneMinusSrcAlphaFactor });
    mesh = new THREE.Mesh(geometry(), m); mesh.name = 'horizon'; mesh.frustumCulled = false; mesh.matrixAutoUpdate = false; mesh.renderOrder = -9; mesh.layers.set(1); game.scene.add(mesh); // after the water, never in mirrors: they show the drowned city
    // Water mirrors the painting: the mirror's sky keeps its air, clouds and moon, and reads the same pictures for the land. Still one draw.
    const mirror = game.render.sky.mirrorDome.material, src = mirrorShader(mirror.fragmentShader); hills = s.hillTex.value; flat = new THREE.DataTexture(new Uint8Array([0, 128, 0, 255]), 1, 1); flat.needsUpdate = true;
    mirror.uniforms = { ...s, hillTex: v(hills) }; if (src) { mirror.fragmentShader = src; for (const k of ['colourTex', 'lightTex', 'marksTex', 'centre', 'sheet', 'look', 'rows', 'teal']) mirror.uniforms[k] = u[k]; mirror.needsUpdate = true; }
  }
  const free = () => { held = null; for (const t of live) t.dispose(); live = []; u.colourTex.value = u.lightTex.value = u.marksTex.value = blank; };
  const api = {
    get mesh() { return mesh; }, get replaces() { return !!mesh?.visible; }, report,
    async load(id) {
      const mine = ++run, P = PLACES[id]; if (!mesh) build(); mesh.visible = false; if (held !== id) free(); if (!P) return;
      const L = game.world.level, A = Object.values(L.areas), mid = (k) => (Math.min(...A.map((a) => a[k])) + Math.max(...A.map((a) => a[k]))) / 2, home = L.kind !== 'level', hill = game.render.sky.uniforms.hillTex;
      u.centre.value.set(home ? 0 : mid('x'), game.world.waterLevel, home ? 0 : mid('z'), P.eye); u.sheet.value.set(...P.sheet); u.look.value.set(...P.walls, P.air, GLOW.seam); u.rows.value.set(...P.rows);
      if (held !== id) {
        const t0 = performance.now(), R = game.render.renderer, slots = [u.colourTex, u.lightTex, u.marksTex]; Object.assign(report, { place: id, slowestUpload: 0, cardMB: 0, peakMB: 0 });
        try {
          const blobs = await Promise.all(['a', 'b', 'c'].map((k) => file(`${P.name}-${k}`)));
          for (let i = 0; i < 3; i++) {
            if (mine !== run) return; const t = await unpack(blobs[i], R.capabilities.maxTextureSize); if (mine !== run) { t.image.close(); t.dispose(); return; }
            const mb = t.image.width * t.image.height * 4 / 1048576, a = performance.now(); live.push(t); report.peakMB = Math.max(report.peakMB, Math.round(report.cardMB + mb * 7 / 3)); R.initTexture(t); report.slowestUpload = Math.max(report.slowestUpload, Math.round(performance.now() - a)); report.cardMB = Math.round(report.cardMB + mb * 4 / 3); slots[i].value = t; await breathe();
          }
        } catch (e) { console.warn('horizon: painting not loaded, using the plain hills', e.message); if (mine === run) { free(); hill.value = hills; } return; }
        held = id; report.ms = Math.round(performance.now() - t0);
      }
      hill.value = flat; mesh.visible = true; clearOld();
    },
    unload() { run++; if (mesh) mesh.visible = false; if (game.flow?.sceneId) free(); }, // from the title the same place comes next: keep it
  };
  // The older mountains and the repeated far trees make way. Job 2's shared far trees change as players walk (dynamic) and must stay.
  function clearOld() { game.world.root.traverse((o) => { if (o.name === 'mountains' || (o.name === 'trees' && o.userData.from === undefined && o.instanceMatrix?.usage === THREE.StaticDrawUsage)) { o.visible = false; if (o.userData.reach) o.userData.reach = -1e3; } }); }
  return api;
}
export const create = createHorizon;
