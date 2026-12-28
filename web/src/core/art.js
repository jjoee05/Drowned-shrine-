// The one source of colour, light and motion for every module. See docs/ART.md. Import from here; do not invent values.
import * as THREE from 'three';
const c = (hex) => new THREE.Color(hex); // sRGB hex, stored linear by three
export const PALETTE = {
  stone: c('#8d9488'), stoneDark: c('#4f5650'), moss: c('#5f7f3b'), grass: c('#7f9a3a'), gold: c('#d9a63a'), leaf: c('#4f7434'), bark: c('#4a382b'), earth: c('#5d4a35'),
  water: c('#2f6f78'), waterDeep: c('#12343c'), foam: c('#dcefe8'), brass: c('#b58a3e'), ceramic: c('#23292c'), bone: c('#e4dcc2'), cloth: c('#33507a'),
  safe: c('#6fe8d8'), danger: c('#ff6a3d'), parry: c('#ffffff'), moon: c('#a9c8ff'), sun: c('#ffd9a0'),
};
// Magic colours: core is the hot centre, edge is the falloff, dark is the shadow side.
export const MAGIC = {
  stormbinder: { core: c('#f2f8ff'), edge: c('#6aa8ff'), dark: c('#27306e') },
  bonesinger: { core: c('#fbffe8'), edge: c('#b9e37a'), dark: c('#3b5230') },
  glasswright: { core: c('#fff4fb'), edge: c('#ff9fdc'), dark: c('#5a2f63') },
  tidecaller: { core: c('#eafffa'), edge: c('#37d6bd'), dark: c('#0f4a55') },
  enemy: { core: c('#fff0d8'), edge: c('#ff6a3d'), dark: c('#4a1720') },
};
// Emissive strength in HDR units. Bloom starts at 1.0, so only these values glow.
export const GLOW = { hint: 0.8, seam: 1.6, magic: 3, hit: 6, ultimate: 9 };
export const MOODS = {
  day: { sun: '#ffd08c', sunPower: 3.4, sunHeight: 20, sunTurn: 112, sky: '#4f9bd9', horizon: '#dfe6d2', ambient: 0.85, fog: '#c4d6d2', fogDensity: 0.0075, exposure: 1.0 },
  dusk: { sun: '#ff9a5a', sunPower: 2.6, sunHeight: 7, sunTurn: 35, sky: '#3b5b8f', horizon: '#f2b483', ambient: 0.6, fog: '#d3a58c', fogDensity: 0.01, exposure: 1.05 },
  night: { sun: '#a9c8ff', sunPower: 1.3, sunHeight: 48, sunTurn: 160, sky: '#0d2233', horizon: '#29506a', ambient: 0.45, fog: '#1d3d50', fogDensity: 0.012, exposure: 1.3 },
  cave: { sun: '#ffbe70', sunPower: 4.4, sunHeight: 79, sunTurn: 304, sky: '#0d1c20', horizon: '#1f3f42', ambient: 0.4, fog: '#17353a', fogDensity: 0.02, exposure: 1.85 },
  boss: { sun: '#c9dcff', sunPower: 1.9, sunHeight: 38, sunTurn: 160, sky: '#16304c', horizon: '#6f8fae', ambient: 0.5, fog: '#4a6a82', fogDensity: 0.009, exposure: 1.15 },
};
export const ease = {
  out: (t) => 1 - (1 - t) ** 3, in: (t) => t ** 3, inOut: (t) => (t < 0.5 ? 4 * t ** 3 : 1 - (-2 * t + 2) ** 3 / 2),
  back: (t) => 1 + 2.7 * (t - 1) ** 3 + 1.7 * (t - 1) ** 2, spring: (t) => 1 - Math.exp(-6 * t) * Math.cos(12 * t),
};
// Frame-rate independent smoothing: value = damp(value, target, 10, dt)
export const damp = (a, b, rate, dt) => b + (a - b) * Math.exp(-rate * dt);
// Repeatable random numbers, so a place looks the same on every visit.
export function rng(seed = 1) { let s = seed >>> 0; return () => { s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
const hash = (x, y, s) => { let h = Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(s, 1274126177); h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
// Value noise 0..1. Give `wrap` a whole number of cells to make a texture that tiles.
export function noise(x, y, seed = 0, wrap = 0) {
  const xi = Math.floor(x), yi = Math.floor(y), u = x - xi, v = y - yi, w = (n) => (wrap ? ((n % wrap) + wrap) % wrap : n), f = (t) => t * t * t * (t * (t * 6 - 15) + 10), a = f(u), b = f(v);
  const p = hash(w(xi), w(yi), seed), q = hash(w(xi + 1), w(yi), seed), r = hash(w(xi), w(yi + 1), seed), t = hash(w(xi + 1), w(yi + 1), seed);
  return (p + (q - p) * a) * (1 - b) + (r + (t - r) * a) * b;
}
export function fbm(x, y, { seed = 0, octaves = 5, wrap = 0 } = {}) { let s = 0, a = 0.5, n = 0, f = 1; for (let i = 0; i < octaves; i++) { s += a * noise(x * f, y * f, seed + i, wrap * f); n += a; a *= 0.5; f *= 2; } return s / n; }
