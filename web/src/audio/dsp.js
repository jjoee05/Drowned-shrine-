// Small sound-drawing tools. Every function adds into a Float32Array. No Web Audio here, so a worker or Node can run it.
export const SR = 32000;
const TAU = Math.PI * 2;
export const rand = (seed) => { let s = seed >>> 0 || 1; return () => { s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; };
export const make = (sec) => new Float32Array(Math.ceil(sec * SR));
// a: attack seconds. d: time for the level to fall by 60 dB. hold: seconds at full level first.
const envAt = (t, a, d, hold) => (t < a ? t / a : t < a + hold ? 1 : Math.exp(-6.9 * (t - a - hold) / d));
const WAVES = { sin: (p) => Math.sin(p * TAU), tri: (p) => 4 * Math.abs(p - 0.5) - 1, saw: null, sq: null };
const blep = (p, dt) => { if (p < dt) { p /= dt; return p + p - p * p - 1; } if (p > 1 - dt) { p = (p - 1) / dt; return p * p + p + p + 1; } return 0; };
// A pitched voice. Pitch moves from f to f1 with time constant `bend`. vib is depth in semitones.
export function tone(o, { f, f1 = f, bend = 0.05, a = 0.003, d = 0.3, hold = 0, g = 1, t = 0, wave = 'sin', vib = 0, rate = 5.2, vibIn = 0.3, fm = 0, fmr = 2, fmd = 0.3 }) {
  const s0 = Math.floor(t * SR), n = Math.min(o.length, s0 + Math.ceil((a + hold + d * 1.15) * SR)), fn = WAVES[wave]; let p = 0, q = 0;
  for (let i = s0; i < n; i++) {
    const x = (i - s0) / SR; let fr = f1 + (f - f1) * Math.exp(-x / bend); if (vib) fr *= 2 ** (vib / 12 * Math.sin(TAU * rate * x) * Math.min(1, x / vibIn)); const dt = fr / SR; p += dt; p -= Math.floor(p); let v;
    if (fm) { q += dt * fmr; v = Math.sin(TAU * p + fm * Math.exp(-x / fmd) * Math.sin(TAU * q)); } else v = fn ? fn(p) : wave === 'saw' ? 2 * p - 1 - blep(p, dt) : (p < 0.5 ? 1 : -1) + blep(p, dt) - blep((p + 0.5) % 1, dt);
    o[i] += v * g * envAt(x, a, d, hold);
  } return o;
}
// Filtered noise. The filter moves from f to f1. type: lp bp hp.
export function hiss(o, { r, f, f1 = f, bend = 0.1, q = 1, a = 0.002, d = 0.2, hold = 0, g = 1, t = 0, type = 'bp', flutter = 0, rate = 9 }) {
  const s0 = Math.floor(t * SR), n = Math.min(o.length, s0 + Math.ceil((a + hold + d * 1.15) * SR)); let s1 = 0, s2 = 0, G = 0, k = 1 / q, a1 = 0, a2 = 0, a3 = 0;
  for (let i = s0; i < n; i++) {
    const x = (i - s0) / SR; if (((i - s0) & 15) === 0) { let fc = f1 + (f - f1) * Math.exp(-x / bend); if (flutter) fc *= 1 + flutter * Math.sin(TAU * rate * x); G = Math.tan(Math.PI * Math.min(0.46, Math.max(10, fc) / SR)); a1 = 1 / (1 + G * (G + k)); a2 = G * a1; a3 = G * a2; }
    const v0 = r() * 2 - 1, v3 = v0 - s2, v1 = a1 * s1 + a2 * v3, v2 = s2 + a2 * s1 + a3 * v3; s1 = 2 * v1 - s1; s2 = 2 * v2 - s2; const v = type === 'lp' ? v2 : type === 'hp' ? v0 - k * v1 - v2 : v1 * k * 1.6; o[i] += v * g * envAt(x, a, d, hold);
  } return o;
}
// Struck objects: many ringing modes. list: [ratio, level, decay share].
export const BODY = {
  bell: [[0.5, 0.5, 1.2], [1, 1, 1], [1.19, 0.55, 0.8], [1.5, 0.35, 0.7], [2, 0.75, 0.6], [2.52, 0.35, 0.4], [3.01, 0.3, 0.32], [4.17, 0.22, 0.22], [5.43, 0.14, 0.15]],
  chime: [[1, 1, 1], [2.76, 0.5, 0.55], [5.4, 0.28, 0.3], [8.93, 0.14, 0.16]], glass: [[1, 1, 1], [2.32, 0.7, 0.7], [4.25, 0.5, 0.45], [6.63, 0.4, 0.3], [9.38, 0.25, 0.2]],
  plate: [[1, 1, 1], [1.47, 0.8, 0.8], [2.09, 0.8, 0.7], [2.56, 0.6, 0.6], [3.39, 0.6, 0.5], [4.08, 0.5, 0.4], [5.21, 0.4, 0.3], [6.7, 0.35, 0.22]], wood: [[1, 1, 1], [2.57, 0.45, 0.5], [4.65, 0.25, 0.3], [6.9, 0.12, 0.2]], stone: [[1, 1, 1], [1.83, 0.8, 0.7], [2.71, 0.6, 0.6], [4.3, 0.45, 0.4], [6.1, 0.3, 0.3]], drum: [[1, 1, 1], [1.59, 0.5, 0.6], [2.14, 0.35, 0.45], [2.65, 0.22, 0.35], [3.5, 0.12, 0.25]],
};
export function strike(o, { f, body = 'bell', d = 1, g = 1, t = 0, bright = 1, r = null, a = 0.0006 }) {
  const s0 = Math.floor(t * SR), at = Math.max(1, a * SR); let sum = 0; for (const m of BODY[body]) sum += m[1];
  BODY[body].forEach(([ratio, level, share], j) => {
    const fr = f * ratio * (r ? 1 + (r() - 0.5) * 0.012 : 1); if (fr > SR * 0.45) return; const w = TAU * fr / SR, dec = d * share, R = Math.exp(-6.9 / (dec * SR)), c = 2 * Math.cos(w) * R, R2 = R * R; let y1 = 0, y2 = -Math.sin(w), n = Math.min(o.length, s0 + Math.ceil(dec * 1.2 * SR)); const amp = g * level * bright ** j / sum * 1.7; y1 = 0;
    for (let i = s0; i < n; i++) { const y = c * y1 - R2 * y2; y2 = y1; y1 = y; const k = i - s0; o[i] += y * amp * (k < at ? k / at : 1); }
  }); return o;
}
// A plucked string.
export function pluck(o, { r, f, d = 2, g = 1, t = 0, tone: dark = 0.5 }) {
  const N = SR / f, n = Math.floor(N), fr = N - n, line = new Float32Array(n + 1); let lp = 0; for (let i = 0; i <= n; i++) { lp += ((r() * 2 - 1) - lp) * (0.25 + dark * 0.7); line[i] = lp; }
  const fb = Math.exp(-6.9 / (d * f)), s0 = Math.floor(t * SR), end = Math.min(o.length, s0 + Math.ceil(d * 1.1 * SR)); let p = 0, last = 0;
  for (let i = s0; i < end; i++) { const q = (p + 1) % (n + 1), y = line[p] * (1 - fr) + line[q] * fr; const v = (y * 0.5 + last * 0.5) * fb; last = y; line[p] = v; p = q; o[i] += y * g * Math.min(1, (i - s0) / 20); } return o;
}
export function crackle(o, { r, rate = 60, d = 0.4, a = 0.002, g = 1, t = 0, hold = 0 }) { const s0 = Math.floor(t * SR), n = Math.min(o.length, s0 + Math.ceil((a + hold + d) * SR)); let v = 0, w = 0; for (let i = s0; i < n; i++) { if (r() < rate / SR) w = (r() * 2 - 1) * (0.4 + r() * 0.6); v = w; w *= 0.72; o[i] += v * g * envAt((i - s0) / SR, a, d, hold); } return o; }
// A throat: buzz through moving mouth shapes. shapes: [[f1, f2, f3], ...] across the length.
export function voice(o, { r, f, f1 = f, bend = 0.3, a = 0.05, d = 0.5, hold = 0.3, g = 1, t = 0, shapes = [[600, 1000, 2400]], breath = 0.1, vib = 0.2, rate = 5, growl = 0, qf = 8 }) {
  const s0 = Math.floor(t * SR), len = a + hold + d, n = Math.min(o.length, s0 + Math.ceil(len * SR)), st = shapes[0].map(() => [0, 0, 0, 0, 0]); let p = 0;
  for (let i = s0; i < n; i++) {
    const x = (i - s0) / SR, fr = (f1 + (f - f1) * Math.exp(-x / bend)) * 2 ** (vib / 12 * Math.sin(TAU * rate * x)), dt = fr / SR; p += dt; p -= Math.floor(p); let src = (2 * p - 1 - blep(p, dt)) * (1 - breath) + (r() * 2 - 1) * breath; if (growl) src *= 1 - growl * 0.5 * (1 + Math.sin(TAU * 27 * x + 2 * Math.sin(TAU * 9 * x)));
    if (((i - s0) & 31) === 0) { const u = x / len * (shapes.length - 1), j = Math.min(shapes.length - 1, Math.floor(u)), k = Math.min(shapes.length - 1, j + 1), m = u - j; st.forEach((s, z) => { const fc = shapes[j][z] * (1 - m) + shapes[k][z] * m, G = Math.tan(Math.PI * Math.min(0.45, fc / SR)), K = 1 / qf; s[2] = 1 / (1 + G * (G + K)); s[3] = G * s[2]; s[4] = G * s[3]; }); }
    let y = 0; for (let z = 0; z < st.length; z++) { const s = st[z], v3 = src - s[1], v1 = s[2] * s[0] + s[3] * v3, v2 = s[1] + s[3] * s[0] + s[4] * v3; s[0] = 2 * v1 - s[0]; s[1] = 2 * v2 - s[1]; y += v1 * [1, 0.6, 0.3][z]; } o[i] += y * g * envAt(x, a, d, hold) * 0.6;
  } return o;
}
export const sat = (o, k = 2) => { const m = Math.tanh(k); for (let i = 0; i < o.length; i++) o[i] = Math.tanh(o[i] * k) / m; return o; };
export const reverse = (o) => o.reverse();
export const add = (o, b, g = 1, t = 0) => { const s = Math.floor(t * SR); for (let i = 0; i < b.length && i + s < o.length; i++) o[i + s] += b[i] * g; return o; };
export const lowpass = (o, f) => { const k = 1 - Math.exp(-TAU * f / SR); let y = 0, z = 0; for (let i = 0; i < o.length; i++) { y += (o[i] - y) * k; z += (y - z) * k; o[i] = z; } return o; };
export const echo = (o, sec, fb = 0.4) => { const n = Math.floor(sec * SR); for (let i = n; i < o.length; i++) o[i] += o[i - n] * fb; return o; };
// Removes any offset, ends in silence, sets the loudest point.
export function finish(o, peak = 0.9, tail = 0.03) { let x1 = 0, y1 = 0, m = 1e-6; for (let i = 0; i < o.length; i++) { const x = o[i]; y1 = x - x1 + 0.9965 * y1; x1 = x; o[i] = y1; } const n = Math.min(o.length, Math.floor(tail * SR)); for (let i = 0; i < n; i++) o[o.length - 1 - i] *= i / n; for (let i = 0; i < 16; i++) o[i] *= i / 16; for (const v of o) m = Math.max(m, Math.abs(v)); const g = peak / m; for (let i = 0; i < o.length; i++) o[i] *= g; return o; }
// Folds the end over the beginning so it can loop with no seam.
export function loop(o, sec) { const n = Math.floor(sec * SR), L = o.length - n, out = o.slice(0, L); for (let i = 0; i < n; i++) { const k = i / n; out[i] = o[i] * Math.sqrt(k) + o[L + i] * Math.sqrt(1 - k); } let m = 1e-6; for (const v of out) m = Math.max(m, Math.abs(v)); for (let i = 0; i < L; i++) out[i] *= 0.9 / m; return out; }
