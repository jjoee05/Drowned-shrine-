// The surfaces this folder uses, asked from the renderer once. Glows are ours to animate; the rest are shared with the whole game.
import * as THREE from 'three';
import { PALETTE, MAGIC, GLOW } from '../core/art.js';
export const shift = (c, l = 0, s = 0, h = 0) => c.clone().offsetHSL(h, s, l);
export function createSurfaces(game) {
  const R = game.render, V = { vertexColors: true, moving: true }, cache = {};
  const lamp = (color, strength) => { const m = R.glow(color, strength); m.userData.base = strength; return m; };
  const MAKE = {
    slab: () => R.material('stone', { ...V, moss: 0.12, wet: 0.15 }), stone: () => R.material('stone', { ...V, moss: 0.5 }),  earth: () => R.material('earth', V), bark: () => R.material('bark', { ...V, moss: 0.5 }), brass: () => R.material('brass', { ...V, moss: 0.05 }), ceramic: () => R.material('ceramic', { ...V, moss: 0.1, glyph: 0.4 }),
    bone: () => R.material('bone', { ...V, side: THREE.DoubleSide }), leaf: () => R.material('leaf', { ...V, sway: 0.03, side: THREE.DoubleSide }), golden: () => R.material('leaf', { ...V, sway: 0.03, side: THREE.DoubleSide, color: PALETTE.gold }),
    ice: () => R.material('glass', { ...V, color: PALETTE.water.clone().lerp(PALETTE.moon, 0.45), opacity: 0.62, depthWrite: true }), glass: () => R.material('glass', { ...V, opacity: 0.5 }),
    seam: () => lamp(PALETTE.safe, GLOW.seam), heart: () => lamp(PALETTE.safe, GLOW.magic), warm: () => lamp(PALETTE.sun, GLOW.seam), storm: () => lamp(MAGIC.stormbinder.edge, GLOW.magic), spirit: () => lamp(MAGIC.bonesinger.edge, GLOW.seam), omen: () => lamp(PALETTE.danger, GLOW.magic),
  };
  const get = (k) => (cache[k] ||= MAKE[k]?.() || R.material('stone', V));
  return { get, GLOWS: ['seam', 'heart', 'warm', 'storm', 'spirit'],
    // 1 is awake, 0 is dark. The hush uses it on everything at once.
    power(p) { for (const k of this.GLOWS) if (cache[k]) cache[k].emissiveIntensity = cache[k].userData.base * p; }, isGlow: (k) => LIT.has(k),
    dispose() { for (const k in cache) if (cache[k].userData.base) cache[k].dispose(); for (const k in cache) delete cache[k]; } };
}
const LIT = new Set(['seam', 'heart', 'warm', 'storm', 'spirit', 'omen']);
