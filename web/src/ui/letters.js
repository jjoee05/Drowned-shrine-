// Lettering made for this game: a flared, stone-cut capital alphabet drawn from skeleton strokes, so no font file is needed.
// Vertical strokes are thick, horizontal ones thin, and every end widens slightly, as if cut with a chisel.
const G = {
  A: [80, 'M40 0L5 100', 'M40 0L75 100', 'M17 68L63 68'], B: [66, 'M12 0L12 100', 'M12 2C54 -2 58 46 12 47', 'M12 47C72 44 68 102 12 98'], C: [74, 'M70 18C52 -8 6 -4 6 50C6 104 52 108 70 82'],
  D: [80, 'M12 0L12 100', 'M12 2C94 -4 94 104 12 98'], E: [60, 'M12 0L12 100', 'M12 2L55 2', 'M12 48L47 48', 'M12 98L57 98'], F: [56, 'M12 0L12 100', 'M12 2L54 2', 'M12 49L45 49'],
  G: [80, 'M70 18C52 -8 6 -4 6 50C6 104 52 108 70 86', 'M70 100L70 56', 'M50 56L78 56'], H: [80, 'M12 0L12 100', 'M68 0L68 100', 'M12 49L68 49'], I: [24, 'M12 0L12 100'], J: [40, 'M28 0L28 76C28 102 12 106 0 98'],
  K: [70, 'M12 0L12 100', 'M60 0L14 56', 'M27 42L66 100'], L: [58, 'M12 0L12 100', 'M12 98L55 98'], M: [96, 'M16 0L8 100', 'M16 0L48 78', 'M80 0L48 78', 'M80 0L88 100'], N: [82, 'M12 100L12 0', 'M12 0L70 100', 'M70 100L70 0'],
  O: [94, 'M47 0C-9 0 -9 100 47 100C103 100 103 0 47 0'], P: [62, 'M12 0L12 100', 'M12 2C68 -5 68 58 12 54'], Q: [94, 'M47 0C-9 0 -9 100 47 100C103 100 103 0 47 0', 'M50 72L90 112'], R: [70, 'M12 0L12 100', 'M12 2C66 -5 66 56 12 53', 'M32 53L68 100'],
  S: [62, 'M56 15C44 -9 5 -3 8 26C11 53 58 44 58 74C58 105 14 108 4 84'], T: [70, 'M35 0L35 100', 'M1 2L69 2'], U: [80, 'M12 0L12 62C12 113 68 113 68 62L68 0'], V: [76, 'M4 0L38 100', 'M72 0L38 100'],
  W: [110, 'M4 0L30 100', 'M55 12L30 100', 'M55 12L80 100', 'M106 0L80 100'], X: [72, 'M5 0L67 100', 'M67 0L5 100'], Y: [70, 'M3 0L35 52', 'M67 0L35 52', 'M35 52L35 100'], Z: [66, 'M6 2L62 2', 'M62 2L4 98', 'M4 98L62 98'],
  '-': [44, 'M8 56L36 56'], "'": [20, 'M11 0L8 24'], ',': [20, 'M12 90L6 116'], '.': [20, 'M10 90L10 100'], '&': [74, 'M70 100L18 26C10 4 44 -6 44 18C44 42 6 46 6 74C6 106 54 108 66 58'],
};
const shapes = {};
function points(d) {
  const out = []; let x = 0, y = 0;
  for (const [, op, args] of d.matchAll(/([MLC])([^MLC]*)/g)) {
    const n = args.trim().split(/\s+/).map(Number);
    if (op === 'M') { [x, y] = n; out.push([x, y]); }
    else if (op === 'L') { const [a, b] = n; for (let i = 1; i <= 8; i++) out.push([x + (a - x) * i / 8, y + (b - y) * i / 8]); [x, y] = n; }
    else { const [a, b, c, e, f, g] = n; for (let i = 1; i <= 18; i++) { const t = i / 18, u = 1 - t; out.push([u * u * u * x + 3 * u * u * t * a + 3 * u * t * t * c + t * t * t * f, u * u * u * y + 3 * u * u * t * b + 3 * u * t * t * e + t * t * t * g]); } x = f; y = g; }
  }
  return out;
}
function outline(d, weight) {
  const p = points(d), run = [0]; for (let i = 1; i < p.length; i++) run.push(run[i - 1] + Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1]));
  const all = run[run.length - 1], closed = Math.hypot(p[0][0] - p[p.length - 1][0], p[0][1] - p[p.length - 1][1]) < 0.5, L = [], R = [];
  p.forEach((q, i) => {
    const a = p[Math.max(0, i - 1)], b = p[Math.min(p.length - 1, i + 1)], dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy) || 1, end = Math.min(run[i], all - run[i]);
    const flare = closed ? 0 : 5 * Math.max(0, 1 - end / 24) ** 2, w = (5.5 + 8.5 * (Math.abs(dy) / l) ** 1.3 + flare) * weight / 2, nx = -dy / l * w, ny = dx / l * w;
    L.push(`${(q[0] + nx).toFixed(1)} ${(q[1] + ny).toFixed(1)}`); R.push(`${(q[0] - nx).toFixed(1)} ${(q[1] - ny).toFixed(1)}`);
  });
  return closed ? `M${L.join('L')}ZM${R.reverse().join('L')}Z` : `M${L.join('L')}L${R.reverse().join('L')}Z`;
}
export function glyph(ch, weight = 1) { const k = ch + weight; if (!shapes[k]) { const g = G[ch]; shapes[k] = g ? { w: g[0], d: g.slice(1).map((s) => outline(s, weight)).join('') } : { w: 34, d: '' }; } return shapes[k]; }
// Lays a line out. Capitals stand tall and the rest are small capitals on the same baseline. Returns { w, parts:[{x, s, d, ch}] }.
export function layout(text, { space = 9, small = 0.76, weight = 1 } = {}) {
  let x = 0; const parts = [];
  for (const c of text.normalize('NFD').replace(/[\u0300-\u036f]/g, '')) { const up = c.toUpperCase(), s = c !== up ? small : 1, g = glyph(up, weight / (s < 1 ? 0.9 : 1)); if (g.d) parts.push({ x, s, d: g.d, ch: up, w: g.w * s }); x += g.w * s + (g.d ? space : 0); }
  return { w: Math.max(1, x - space), parts };
}
// An inline picture of a line of text. Size it with CSS height; colour comes from `color`.
export function lettering(text, opts = {}) {
  const { w, parts } = layout(text, opts), esc = text.replace(/[<&"]/g, '');
  return `<svg class="lt" role="img" aria-label="${esc}" viewBox="-8 -10 ${(w + 16).toFixed(0)} 128" fill="currentColor">${parts.map((p) => `<path transform="translate(${p.x.toFixed(1)} ${(100 - 100 * p.s).toFixed(1)}) scale(${p.s})" d="${p.d}"/>`).join('')}</svg>`;
}
