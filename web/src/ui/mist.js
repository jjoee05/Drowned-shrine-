// The old magic behind the clean pages: mist that drifts over what you have not seen, and the broken moon turning slowly like a compass.
import { fbm } from '../core/art.js';
let sheet = '';
// A cloud picture that repeats without a seam. Drawn once.
export function mist() {
  if (sheet) return sheet; const w = 320, h = 200, c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'), m = g.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const v = fbm(x / w * 5, y / h * 5, { seed: 31, octaves: 5, wrap: 5 }), a = Math.max(0, v - 0.36) * 3.1, o = (y * w + x) * 4; m.data[o] = 196; m.data[o + 1] = 226; m.data[o + 2] = 228; m.data[o + 3] = Math.min(1, a) ** 1.35 * 215; }
  g.putImageData(m, 0, 0); return (sheet = c.toDataURL());
}
const ticks = (r, n, len, skip = 0) => Array.from({ length: n }, (_, i) => { if (skip && i % skip === 0) return ''; const a = i / n * 6.28319, s = Math.sin(a), c = Math.cos(a); return `M${(500 + s * r).toFixed(1)} ${(500 - c * r).toFixed(1)}L${(500 + s * (r + len)).toFixed(1)} ${(500 - c * (r + len)).toFixed(1)}`; }).join('');
// Machine glyphs: small marks built from arcs and bars, never letters.
const glyphs = (r, n) => Array.from({ length: n }, (_, i) => { const a = i / n * 360, k = (i * 7) % 5; return `<g transform="rotate(${a.toFixed(1)} 500 500) translate(500 ${500 - r})">${['<path d="M-7 0A7 7 0 0 1 7 0M0 -7V8"/>', '<path d="M-6 -7V7M6 -7V7M-6 0H6"/>', '<circle r="6"/><path d="M0 -12V-6"/>', '<path d="M0 -8L7 0L0 8L-7 0Z"/>', '<path d="M-7 6A8 8 0 0 0 7 6M0 -8V1"/>'][k]}</g>`; }).join('');
export const moon = () => `<svg class="moonc" viewBox="0 0 1000 1000" fill="none" stroke="var(--safe)" stroke-width="1.6"><g class="r1"><circle cx="500" cy="500" r="470"/><path d="${ticks(452, 120, 9, 10)}"/><path d="${ticks(438, 12, 26)}" stroke-width="3"/></g><g class="r2">${glyphs(404, 36)}<circle cx="500" cy="500" r="380" stroke-dasharray="210 26 60 26"/></g><g class="r3"><path stroke-width="3" d="M500 180A320 320 0 0 0 405 806M560 186A320 320 0 0 1 742 712M480 180L540 372L432 500L520 812"/><circle cx="500" cy="500" r="120" stroke-dasharray="8 14"/></g></svg>`;

// The same ring as a picture, for the strip job 7 draws while building.
export const arc = (col) => `url("data:image/svg+xml,${encodeURIComponent(dial().split('</svg>')[0].replace('<svg class="dl d1"', '<svg xmlns="http://www.w3.org/2000/svg"').replace('currentColor', col) + '</svg>')}")`;
// The ring the build wheel is made of: a piece of the same moon.
export const dial = () => `<svg class="dl d1" viewBox="0 0 700 700" fill="none" stroke="currentColor"><circle cx="350" cy="350" r="338" stroke-width="1.5"/><circle cx="350" cy="350" r="330" stroke-width="5" stroke-dasharray="190 14 46 14" opacity=".55"/>${ringTicks(350, 312, 72, 10)}</svg><svg class="dl d2" viewBox="0 0 700 700" fill="none" stroke="currentColor" stroke-width="2.200"><circle cx="350" cy="350" r="176" stroke-width="1.500"/><g>${runes(350, 194, 24)}</g><circle cx="350" cy="350" r="212" stroke-width="1.500" stroke-dasharray="3 9"/></svg>`;
const ringTicks = (c, r, n, len) => `<path stroke-width="2" d="${Array.from({ length: n }, (_, i) => { const a = i / n * 6.28319, l = i % 6 ? len * 0.5 : len, x = Math.sin(a), y = -Math.cos(a); return `M${(c + x * r).toFixed(1)} ${(c + y * r).toFixed(1)}L${(c + x * (r - l)).toFixed(1)} ${(c + y * (r - l)).toFixed(1)}`; }).join('')}"/>`;
const runes = (c, r, n) => Array.from({ length: n }, (_, i) => `<g transform="rotate(${(i / n * 360).toFixed(1)} ${c} ${c}) translate(${c} ${c - r})">${['<path d="M-6 0A6 6 0 0 1 6 0M0 -6V7"/>', '<path d="M-5 -6V6M5 -6V6M-5 0H5"/>', '<circle r="5"/><path d="M0 -10V-5"/>', '<path d="M0 -7L6 0L0 7L-6 0Z"/>', '<path d="M-6 5A7 7 0 0 0 6 5M0 -7V1"/>'][(i * 7) % 5]}</g>`).join('');
