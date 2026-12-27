// Embroidery. Each class has a hem band and an emblem for the back, drawn once into two small textures.
// Red is thread, green is the part of it that can glow.
import * as THREE from 'three';
const { abs, hypot, sin, cos, floor, min, max, PI } = Math, sat = (v) => min(1, max(0, v)), fract = (v) => v - floor(v);
const ss = (a, b, v) => { const t = sat((v - a) / (b - a)); return t * t * (3 - 2 * t); }, AA = 0.018, ln = (d, w) => ss(w + AA, w - AA * 0.4, abs(d));
const seg = (x, y, ax, ay, bx, by, w) => { const ex = bx - ax, ey = by - ay, t = sat(((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey)); return ln(hypot(x - ax - ex * t, y - ay - ey * t), w); }, arc = (x, y, cx, cy, r, w) => ln(hypot(x - cx, y - cy) - r, w);
export const PERIOD = { stormbinder: 1 / 0.42, bonesinger: PI * 2 / 2.6, glasswright: 1 / 0.8, tidecaller: 1 / 0.72 };
const BAND = {
  stormbinder(x, y) { const z = abs(fract(x * 0.42) - 0.5) * 2, k = y * 0.95 - (z - 0.5); return [max(ln(k, 0.1), ln(k - 0.32, 0.04) * (abs(y) < 0.6)), ln(k, 0.05)]; },
  bonesinger(x, y) { const s = sin(x * 2.6) * 0.45, c = hypot((fract(x * 2.6 / PI) - 0.5) * PI / 2.6, y); return [max(ln(y - s, 0.085), ln(y + s, 0.085), ln(c - 0.2, 0.03)), ss(0.17, 0.09, c)]; },
  glasswright(x, y) { const f = abs(fract(x * 0.8) * 2 - 1), u = y * 0.5 + 0.5; return [max(ln(u - f, 0.06), ln(u * 0.6 - f + 0.05, 0.03)), ss(0, 0.08, u * 0.42 - f - 0.08) * (u < 0.8)]; },
  tidecaller(x, y) { let t = 0; for (let i = -1; i <= 1; i++) { const r = hypot(x - (floor(x * 0.72) + 0.5 + i) / 0.72, y + 0.72); if (r < 1.38) t = max(t, ln(r - 1.25, 0.075), ln(r - 0.88, 0.05), ln(r - 0.5, 0.05)); } return [t, ln(y + 0.72, 0.03)]; },
};
const EMBLEM = {
  stormbinder(x, y) { // the broken ring, eight rods, one bolt through it
    const r = hypot(x, y), an = Math.atan2(x, y) / (2 * PI); let t = max(ln(r - 0.86, 0.045) * (abs(fract(an * 3 + 0.12) - 0.5) > 0.16), ln(r - 0.66, 0.022) * (abs(fract(an * 3 - 0.1) - 0.5) > 0.22)); for (let i = 0; i < 8; i++) { const b = i * PI / 4; t = max(t, seg(x, y, sin(b) * 0.42, cos(b) * 0.42, sin(b) * 0.55, cos(b) * 0.55, 0.028)); }
    const g = max(seg(x, y, 0.16, 0.98, -0.13, 0.12, 0.045), seg(x, y, -0.13, 0.12, 0.13, 0.04, 0.04), seg(x, y, 0.13, 0.04, -0.12, -0.98, 0.045)); return [max(t, g), g]; },
  bonesinger(x, y) { // a stag's skull holding a small moon in its antlers
    const a = abs(x), S = [[0, -0.78, 0.13, -0.42, 0.035], [0.13, -0.42, 0.19, -0.12, 0.035], [0.19, -0.12, 0.07, 0.02, 0.03], [0.19, -0.12, 0.4, -0.02, 0.03], [0.16, -0.02, 0.36, 0.14, 0.036], [0.36, 0.14, 0.5, 0.4, 0.034], [0.5, 0.4, 0.5, 0.7, 0.03], [0.5, 0.7, 0.4, 0.96, 0.024], [0.4, 0.2, 0.78, 0.26, 0.028], [0.52, 0.42, 0.76, 0.7, 0.028], [0.3, 0.1, 0.26, 0.5, 0.026]]; let t = 0; for (const s of S) t = max(t, seg(a, y, ...s));
    const m = hypot(x, y - 0.56), g = max(ss(0.055, 0.025, hypot(a - 0.1, y + 0.2)), ln(m - 0.16, 0.03), ss(0.08, 0.05, m)); return [max(t, g), g]; },
  glasswright(x, y) { // six panes about a centre
    const r = hypot(x, y), s = PI / 3, an = Math.atan2(x, y) + s / 2, b = an - floor(an / s) * s - s / 2, kx = abs(sin(b) * r), ky = cos(b) * r, k = 0.17 - kx * 1.7 - abs(ky - 0.56) * 0.62; return [max(ln(ky - 0.84, 0.03), seg(kx, ky, 0, 0, 0.485, 0.84, 0.022), seg(kx, ky, 0, 0.84, 0.27, 0.46, 0.022), seg(kx, ky, 0, 0.3, 0.27, 0.46, 0.025), ln(k, 0.02)), ss(0, 0.03, k)]; },
  tidecaller(x, y) { // the drowned moon over three waves
    const r = hypot(x, y), g = ss(0.62, 0.59, r) * ss(0.5, 0.53, hypot(x - 0.17, y - 0.14)); let t = ln(r - 0.9, 0.035); for (let i = 0; i < 3; i++) t = max(t, ln(y + 0.3 + i * 0.2 - 0.055 * sin(x * 9 + i * 2), 0.026) * (r < 0.84) * (g < 0.02)); return [max(t, g), g]; },
};
const made = {};
export function patterns(id) {
  if (made[id]) return made[id]; const bake = (w, h, f, wrap) => { const d = new Uint8Array(w * h * 4); for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) { const [t, g] = f((i + 0.5) / w, (j + 0.5) / h), o = (j * w + i) * 4; d[o] = sat(t) * 255; d[o + 1] = sat(g) * 255; d[o + 3] = 255; } const x = new THREE.DataTexture(d, w, h); x.wrapS = wrap ? THREE.RepeatWrapping : THREE.ClampToEdgeWrapping; x.minFilter = THREE.LinearMipmapLinearFilter; x.magFilter = THREE.LinearFilter; x.generateMipmaps = true; x.anisotropy = 4; x.needsUpdate = true; return x; };
  const band = bake(128, 128, (u, v) => { const y = v * 2.2 - 1.1, [t, g] = BAND[id](u * PERIOD[id], y), a = abs(y); return [max(ln(a - 0.86, 0.06), ln(a - 0.68, 0.025), t * (a < 0.7)), g * (a < 0.66)]; }, true), emblem = bake(256, 256, (u, v) => EMBLEM[id](u * 2.1 - 1.05, v * 2.1 - 1.05));
  return (made[id] = { band, emblem, period: PERIOD[id] });
}
