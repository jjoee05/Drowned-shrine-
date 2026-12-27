// Map drawing. The place map is made from the real ground; the world map from noise. Both are drawn a slice at a time so nothing stalls.
import { PALETTE, noise, fbm, rng } from '../core/art.js';
const rgb = (c, k = 1) => { const q = c.clone().convertLinearToSRGB(); return [q.r * 255 * k, q.g * 255 * k, q.b * 255 * k]; }, mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t], clamp = (v) => Math.max(0, Math.min(1, v)), step = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const SEA = rgb(PALETTE.waterDeep, 0.62), SHALLOW = rgb(PALETTE.water, 0.95), LOW = rgb(PALETTE.moss, 0.72), HIGH = rgb(PALETTE.bone, 0.92), PATH = rgb(PALETTE.sun, 0.96), INK = rgb(PALETTE.waterDeep, 0.35), FOAM = rgb(PALETTE.foam);
const canvas = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };
export const CELL = 6;
// Roads, read once on a 1 m grid, blurred, then read back smoothly, so they have no square corners.
function roads(world, B) {
  const nx = Math.ceil(B.x1 - B.x0) + 2, nz = Math.ceil(B.z1 - B.z0) + 2; let a = new Float32Array(nx * nz), b = new Float32Array(nx * nz), row = 0;
  const blur = (s, d, st, n, m, sm) => { for (let j = 0; j < m; j++) for (let i = 0; i < n; i++) { const o = j * sm + i * st, l = i > 0 ? o - st : o, r = i < n - 1 ? o + st : o, l2 = i > 1 ? l - st : l, r2 = i < n - 2 ? r + st : r; d[o] = (s[o] * 6 + (s[l] + s[r]) * 4 + s[l2] + s[r2]) / 16; } };
  return { work(until, out) { while (row < nz && performance.now() < until) { for (let i = 0; i < nx; i++) { const x = B.x0 + i, z = B.z0 + row; a[row * nx + i] = out(x, z) < 8 ? world.groundInfo?.(x, z)?.path || 0 : 0; } if (++row === nz) { blur(a, b, 1, nx, nz, nx); blur(b, a, nx, nz, nx, 1); } } return row >= nz; },
    at(x, z) { const u = x - B.x0, v = z - B.z0, i = Math.min(nx - 2, Math.floor(u)), j = Math.min(nz - 2, Math.floor(v)), s = u - i, t = v - j, o = j * nx + i; return (a[o] * (1 - s) + a[o + 1] * s) * (1 - t) + (a[o + nx] * (1 - s) + a[o + nx + 1] * s) * t; } };
}

// Distance outside the walkable shape, 0 inside.
function shape(L) {
  const A = Object.values(L.areas || { all: { x: 0, z: 0, r: 40 } }), K = (L.links || []).map(([a, b, w]) => { const p = L.areas[a], q = L.areas[b]; return p && q ? [p.x, p.z, q.x - p.x, q.z - p.z, w || 3] : null; }).filter(Boolean);
  return (x, z) => { let d = 1e9; for (const a of A) d = Math.min(d, Math.hypot(x - a.x, z - a.z) - a.r); for (const [px, pz, dx, dz, w] of K) { const t = clamp(((x - px) * dx + (z - pz) * dz) / (dx * dx + dz * dz || 1)); d = Math.min(d, Math.hypot(x - px - dx * t, z - pz - dz * t) - w); } return Math.max(0, d); };
}
export function bounds(L) { let x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9; for (const a of Object.values(L.areas || { all: { x: 0, z: 0, r: 40 } })) { x0 = Math.min(x0, a.x - a.r); x1 = Math.max(x1, a.x + a.r); z0 = Math.min(z0, a.z - a.r); z1 = Math.max(z1, a.z + a.r); } const m = L.kind === 'home' ? 30 : 62; return { x0: x0 - m, x1: x1 + m, z0: z0 - m, z1: z1 + m }; }

// The road ahead (-z) runs to the right, because a television is wide. at(x, z) gives 0..1 across and down.
// `fine` below 1 makes a quick rough copy. A finer map can reuse the roads of a rougher one.
export function placeMap(game, L, fine = 1, rough = null) {
  const B = bounds(L), W = B.z1 - B.z0, H = B.x1 - B.x0, k = Math.min(3.4, 1650 / W) * fine, w = Math.round(W * k), h = Math.round(H * k), art = canvas(w, h), dull = canvas(w, h), g = art.getContext('2d'), gd = dull.getContext('2d'), out = shape(L), world = game.world, road = rough?.road || roads(world, B), water = world.waterLevel ?? -99, id = L.name; let col = 0, prev = null, lo = 1e9, hi = -1e9;
  for (const a of Object.values(L.areas || {})) { const y = world.heightAt(a.x, a.z); lo = Math.min(lo, y); hi = Math.max(hi, y); } lo -= 2; hi = Math.max(hi + 9, lo + 14); const gap = hi - lo > 34 ? 4 : 2;
  const M = { road, id, w, h, art, dull, ratio: W / H, bounds: B, done: false, at: (x, z) => [(B.z1 - z) / W, (x - B.x0) / H],
    work(ms) {
      const until = performance.now() + ms; if (!road.work(until, out)) { M.part = 0; return false; } while (col < w && performance.now() < until) {
        const im = g.createImageData(1, h), dm = gd.createImageData(1, h), z = B.z1 - (col + 0.5) / k, line = new Float32Array(h + 1); for (let j = 0; j <= h; j++) line[j] = world.heightAt(B.x0 + (j + 0.5) / k, z); prev ||= line;
        for (let j = 0; j < h; j++) {
          const x = B.x0 + (j + 0.5) / k, y = line[j], o = j * 4, d = out(x, z), fade = 1 - step(20, 58, d); let c, deep = water - y;
          if (deep > 0) { c = mix(SHALLOW, SEA, step(0.1, 2.4, deep)); if (deep < 0.3) c = mix(c, FOAM, (1 - step(0, 0.3, deep)) * 0.5); }
          else { const u = clamp((y - lo) / (hi - lo)), light = clamp(0.5 + ((y - prev[j]) * 0.9 + (y - line[j + 1]) * 0.7) * k * 0.42); c = mix(mix(LOW, HIGH, u ** 0.9), INK, 0.34); c = [c[0] * (0.55 + light * 0.8), c[1] * (0.55 + light * 0.8), c[2] * (0.55 + light * 0.8)]; const a = Math.floor(y / gap), b = Math.floor(line[j + 1] / gap), e = Math.floor(prev[j] / gap); if (a !== b || a !== e) c = mix(c, a % 4 ? INK : FOAM, a % 4 ? 0.42 : 0.26); const p = d < 6 ? road.at(x, z) : 0; if (p > 0.28) c = mix(c, PATH, step(0.28, 0.6, p) * 0.72); if (deep > -0.22) c = mix(c, FOAM, step(-0.22, 0, deep) * 0.45); if (d > 1) c = mix(c, INK, step(1, 9, d) * 0.62); }
          im.data[o] = c[0]; im.data[o + 1] = c[1]; im.data[o + 2] = c[2]; im.data[o + 3] = 255 * fade; const q = (c[0] * 0.3 + c[1] * 0.5 + c[2] * 0.2) * 0.5 + 20; dm.data[o] = q * 0.8; dm.data[o + 1] = q * 0.98; dm.data[o + 2] = q * 1.06; dm.data[o + 3] = 255 * fade * 0.8;
        } g.putImageData(im, col, 0); gd.putImageData(dm, col, 0); prev = line; col++;
      } M.part = col / w; return (M.done = col >= w); } };
  return M;
}
// Which 6 m squares have been seen. Kept as a short string in the save.
export function seenGrid(game, id, L) {
  const B = bounds(L), nx = Math.ceil((B.z1 - B.z0) / CELL), ny = Math.ceil((B.x1 - B.x0) / CELL), store = (game.save.data.explored ||= {}), bits = new Uint8Array(nx * ny); try { const s = atob(store[id] || ''); if (L.kind === 'home') bits.fill(1); else for (let i = 0; i < bits.length; i++) bits[i] = (s.charCodeAt(i >> 3) >> (i & 7)) & 1; } catch {} let dirty = false, version = 0;
  const G = { nx, ny, bits, get version() { return version; },
    look(x, z, r = 21) { const cx = (B.z1 - z) / CELL, cy = (x - B.x0) / CELL, n = r / CELL; for (let j = Math.max(0, Math.floor(cy - n)); j <= Math.min(ny - 1, cy + n); j++) for (let i = Math.max(0, Math.floor(cx - n)); i <= Math.min(nx - 1, cx + n); i++) if (Math.hypot(i + 0.5 - cx, j + 0.5 - cy) < n && !bits[j * nx + i]) { bits[j * nx + i] = 1; dirty = true; version++; } },
    has(x, z) { const i = Math.floor((B.z1 - z) / CELL), j = Math.floor((x - B.x0) / CELL); return i >= 0 && j >= 0 && i < nx && j < ny && !!bits[j * nx + i]; },
    keep() { if (!dirty) return; dirty = false; let s = ''; for (let i = 0; i < bits.length; i += 8) { let b = 0; for (let k = 0; k < 8; k++) b |= (bits[i + k] || 0) << k; s += String.fromCharCode(b); } store[id] = btoa(s); },
    mask() { const c = canvas(nx, ny), g = c.getContext('2d'), m = g.createImageData(nx, ny); for (let i = 0; i < bits.length; i++) { m.data[i * 4] = m.data[i * 4 + 1] = m.data[i * 4 + 2] = 255; m.data[i * 4 + 3] = bits[i] * 255; } g.putImageData(m, 0, 0); return c; } };
  return G;
}
// Colour where you have walked, grey where you have not.
export function compose(ctx, M, G) { const { w, h } = M, t = compose.c && compose.c.width === w && compose.c.height === h ? compose.c : (compose.c = canvas(w, h)), g = t.getContext('2d'); g.globalCompositeOperation = 'source-over'; g.clearRect(0, 0, w, h); g.imageSmoothingEnabled = true; g.imageSmoothingQuality = 'high'; g.filter = 'blur(5px)'; g.drawImage(G.mask(), 0, 0, w, h); g.filter = 'none'; g.globalCompositeOperation = 'source-in'; g.drawImage(M.art, 0, 0); ctx.clearRect(0, 0, w, h); ctx.drawImage(M.dull, 0, 0); ctx.drawImage(t, 0, 0); }

// Where the mist lies: over land you have not walked.
export function veilMask(M, G) { const c = canvas(Math.round(M.w / 3), Math.round(M.h / 3)), g = c.getContext('2d'); g.drawImage(M.dull, 0, 0, c.width, c.height); g.globalCompositeOperation = 'destination-out'; g.filter = 'blur(3px)'; const m = G.mask(); g.drawImage(m, 0, 0, c.width, c.height); g.drawImage(m, 0, 0, c.width, c.height); return c.toDataURL(); }

// The ten regions, in a drowned sea. Only their outlines are known until you reach them.
export const REGIONS = [['Mirefall', 0.145, 0.62, 0.088], ['Amber Steppe', 0.31, 0.79, 0.07], ['The Glass Reef', 0.315, 0.5, 0.062], ['Hollow Spires', 0.17, 0.29, 0.066], ['Ashen Orchard', 0.36, 0.23, 0.066], ['The Still', 0.5, 0.37, 0.06], ['Rootdeep', 0.485, 0.66, 0.074], ['Skerry Lights', 0.635, 0.82, 0.055], ['The Upside Lake', 0.655, 0.53, 0.068], ['The First Shrine', 0.69, 0.25, 0.075]];
export function worldMap(known) {
  const w = 1200, h = 675, art = canvas(w, h), g = art.getContext('2d'); let row = 0, last = null;
  const field = (x, y) => { let best = -1, who = 0; for (let i = 0; i < 10; i++) { const [, cx, cy, r] = REGIONS[i], dx = x / w - cx, dy = (y / h - cy) * h / w, v = 1 - Math.hypot(dx, dy) / r; if (v > best) { best = v; who = i; } } return [best + (fbm(x / 74, y / 74, { seed: 7, octaves: 4 }) - 0.5) * 1.25, who]; };
  return { w, h, art, done: false, part: 0, known, work(ms) { const until = performance.now() + ms; while (row < h && performance.now() < until) { const im = g.createImageData(w, 1), line = new Float32Array(w + 1); for (let x = 0; x < w; x++) { const [v, who] = field(x, row), o = x * 4; line[x] = v; const up = last ? last[x] : v, left = x ? line[x - 1] : v, land = v > 0.18; let c; if (land) { const y = (v - 0.18) * 1.5, light = clamp(0.55 + ((v - up) + (v - left)) * 5), lv = Math.floor(v * 9), edge = lv !== Math.floor(up * 9) || lv !== Math.floor(left * 9); c = mix(mix(LOW, HIGH, clamp(y)), INK, 0.22).map((q) => q * (0.6 + light * 0.7)); if (edge) c = mix(c, INK, 0.38); if (who >= known) { const q = (c[0] + c[1] + c[2]) / 3 * 0.42 + 22; c = [q * 0.82, q * 0.98, q * 1.05]; } } else { const near = clamp((v + 0.3) / 0.48); c = mix(SEA, SHALLOW, near ** 2 * (who < known ? 0.62 : 0.16)); if (((v * 26) | 0) !== ((up * 26) | 0) && v > -0.12) c = mix(c, FOAM, who < known ? 0.22 : 0.08); } if ((left <= 0.18) !== !land || (up <= 0.18) !== !land) c = mix(c, FOAM, who < known ? 0.85 : 0.3); im.data[o] = c[0]; im.data[o + 1] = c[1]; im.data[o + 2] = c[2]; im.data[o + 3] = 255; } g.putImageData(im, 0, row); last = line; row++; } this.part = row / h; return (this.done = row >= h); } };
}
