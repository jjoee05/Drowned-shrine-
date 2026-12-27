// The height field. Baked once per level to a 1 m grid; the visible mesh uses the same grid and the same triangles, so feet always touch.
import { landOf } from './highlands.js';
import { fbm, noise } from '../core/art.js';
const LIFT = 0.055; // same as paving.js
const sm = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const mix = (a, b, t) => a + (b - a) * t;
export const STEP = 0.16; // stair riser

// What lies beyond the walkable shape. d = metres past the edge, H = height of the nearest ground.
const EDGE = {
  lake: (x, z, d, H, W, s) => { const far = sm(48, 100, d + fbm(x * 0.03, z * 0.03, { seed: s, octaves: 3 }) * 26); return mix(mix(H, W - 2.6, sm(0.2, 5, d)), W - 1.2 + far * 3 * fbm(x * 0.02, z * 0.02, { seed: s + 5, octaves: 4 }), far); },
  marsh: (x, z, d, H, W, s) => {
    const n = fbm(x * 0.028, z * 0.028, { seed: s, octaves: 3 }), land = sm(0.55, 0.64, n), far = sm(26, 66, d);
    const high = Math.max(0, H - W - 2), bed = mix(H, W - 1.1 - 0.5 * n, sm(0.1, 3.4 + high * 1.7, d + (fbm(x * 0.2, z * 0.2, { seed: s + 14, octaves: 3 }) - 0.5) * Math.min(7, high))), bank = H + (1 - Math.exp(-d / 9)) * 3.4 * n + (fbm(x * 0.09, z * 0.09, { seed: s + 9, octaves: 3 }) - 0.5) * sm(1, 6, d) * 1.6;
    return mix(bed, bank, land * sm(0, 2, d)) * (1 - far) + far * (W - 1.2 + 3.4 * fbm(x * 0.02, z * 0.02, { seed: s + 5, octaves: 4 }));
  },
  cliff: (x, z, d0, H, W, s) => {
    const d = Math.max(0, d0 - 2.6 * sm(0.4, 3, d0) * (1 - Math.abs(fbm(x * 0.13 + 7, z * 0.13, { seed: s + 11, octaves: 3 }) * 2 - 1) * 1.9));
    const n = fbm(x * 0.022, z * 0.022, { seed: s, octaves: 3 }), up = sm(0.47, 0.53, n), r = fbm(x * 0.12, z * 0.12, { seed: s + 3, octaves: 4 });
    const e = sm(0.3, 2.6 + r * 3, d), step2 = sm(6 + r * 5, 9 + r * 6, d), drop = mix(H, Math.max(W - 2, H - 15 - 5 * r), e), rise = H + e * (5.5 + 3 * r) + step2 * (6 + 6 * r) + sm(18, 50, d) * 16 * r;
    // shelves: the face steps back every few metres, unevenly, so it has ledges to catch light, moss and trees
    const f = mix(drop, rise, up), q = f / 2.7 + fbm(x * 0.05, z * 0.05, { seed: s + 21, octaves: 2 }) * 1.7, w = q - Math.floor(q), led = (Math.floor(q) + sm(0.5, 1, w) - q) * 2.7; return f + led * 0.82 * sm(0.8, 3.2, d) * (1 - sm(20, 34, d));
  },
  hall: (x, z, d0, H, W, s) => { const d = Math.max(0, d0 - 1.7 * sm(0.5, 2, d0) * fbm(x * 0.3, z * 0.3, { seed: s + 11, octaves: 3 })); return H + sm(0.6, 2.4, d) * 17 + (fbm(x * 0.15, z * 0.15, { seed: s, octaves: 3 }) - 0.5) * sm(1, 3, d) * 3; },
  pool: (x, z, d, H, W, s) => { const r = fbm(x * 0.05, z * 0.05, { seed: s, octaves: 4 }); return H + sm(1, 7, d) * (0.9 + r * 1.2) + sm(9, 40, d) * 9 * r * (1 - Math.exp(-(x * x) / 1400) * (z < 0 ? 1 : 0.6)) - (z < 0 ? sm(7, 26, d) * Math.exp(-(x * x) / 1400) * 5 : 0); },
};

export function createField(L) {
  const A = Object.entries(L.areas).map(([id, a]) => ({ id, ...a })), by = Object.fromEntries(A.map((a) => [a.id, a]));
  const links = L.links.map(([p, q, w, o = {}]) => {
    const a = by[p], b = by[q], dx = b.x - a.x, dz = b.z - a.z, len = Math.hypot(dx, dz), t0 = Math.min(0.45, (a.r - 1) / len), t1 = Math.max(0.55, 1 - (b.r - 1) / len);
    return { a, b, w, len, dx: dx / len, dz: dz / len, t0, t1, stair: !!o.stair, boards: !!o.boards, key: p + '-' + q, bend: o.stair || o.boards ? 0 : o.bend ?? Math.min(5, len * 0.07) * (p.length % 2 ? 1 : -1), wave: o.stair || o.boards ? 0 : o.wave || 0, ford: !!o.ford, arm: !!o.arm, gallery: o.gallery, rings: !!o.rings, plain: !!o.plain, wood: o.wood };
  });
  const seed = L.seed, W = L.water;
  // Sideways distance to a link. Unstaired paths curve gently so no path is a straight line.
  const q = { t: 0, side: 0, cx: 0, cz: 0, d: 0 };
  const SEG = 22; for (const k of links) if (k.bend || k.wave) { k.reach = Math.abs(k.bend) + Math.abs(k.wave); k.pts = new Float32Array((SEG + 1) * 2); for (let i = 0; i <= SEG; i++) { const t = i / SEG, b = Math.sin(t * Math.PI) * k.bend + Math.sin(t * Math.PI * 2) * k.wave; k.pts[i * 2] = k.a.x + k.dx * k.len * t - k.dz * b; k.pts[i * 2 + 1] = k.a.z + k.dz * k.len * t + k.dx * b; } }
  // On a curve, the true nearest point: a guess from the straight line would snag anyone hugging the edge of a bend.
  function onCurve(k, x, z) {
    const P = k.pts; let best = 1e18; for (let i = 0; i < SEG; i++) { const ax = P[i * 2], az = P[i * 2 + 1], ux = P[i * 2 + 2] - ax, uz = P[i * 2 + 3] - az, s = Math.min(1, Math.max(0, ((x - ax) * ux + (z - az) * uz) / (ux * ux + uz * uz))), cx = ax + ux * s, cz = az + uz * s, d = (x - cx) * (x - cx) + (z - cz) * (z - cz); if (d < best) { best = d; q.t = (i + s) / SEG; q.cx = cx; q.cz = cz; } }
    q.side = Math.sqrt(best); q.d = q.side - k.w; return q;
  }
  function onLink(k, x, z) {
    const px = x - k.a.x, pz = z - k.a.z; let t = Math.min(1, Math.max(0, (px * k.dx + pz * k.dz) / k.len)); if (k.pts && Math.abs(pz * k.dx - px * k.dz) < k.reach + 40) return onCurve(k, x, z);
    const b = Math.sin(t * Math.PI) * k.bend + Math.sin(t * Math.PI * 2) * k.wave; q.t = t; q.cx = k.a.x + k.dx * k.len * t - k.dz * b; q.cz = k.a.z + k.dz * k.len * t + k.dx * b;
    q.side = Math.hypot(x - q.cx, z - q.cz); q.d = q.side - k.w; return q;
  }
  const linkY = (k, t) => { const u = Math.min(1, Math.max(0, (t - k.t0) / (k.t1 - k.t0))); const y = mix(k.a.y, k.b.y, k.stair ? u : u * u * (3 - 2 * u)); return k.ford ? mix(y, W - 0.2, sm(0.05, 0.3, u) * sm(0.95, 0.7, u)) : y; };
  // A point on a link, `side` metres to its left
  const along = (k, t, side = 0) => { const b = Math.sin(t * Math.PI) * k.bend + Math.sin(t * Math.PI * 2) * k.wave + side; return { x: k.a.x + k.dx * k.len * t - k.dz * b, z: k.a.z + k.dz * k.len * t + k.dx * b }; };
  // Signed distance to the walkable shape, negative inside.
  function edge(x, z) { let m = 1e9; for (const a of A) m = Math.min(m, Math.hypot(x - a.x, z - a.z) - a.r); for (const k of links) m = Math.min(m, onLink(k, x, z).d); return m; }
  // Keep a walker on the walkable shape: slide it back towards the nearest part.
  function confine(pos, margin) {
    let m = 1e9, cx = 0, cz = 0, r = 0;
    for (const a of A) { const d = Math.hypot(pos.x - a.x, pos.z - a.z) - a.r; if (d < m) { m = d; cx = a.x; cz = a.z; r = a.r; } }
    if (m <= margin) return;
    for (const k of links) { onLink(k, pos.x, pos.z); if (q.d < m) { m = q.d; cx = q.cx; cz = q.cz; r = k.w; } }
    if (m <= margin) return;
    const dx = pos.x - cx, dz = pos.z - cz, l = Math.hypot(dx, dz) || 1, R = r + margin; pos.x = cx + dx / l * R; pos.z = cz + dz / l * R;
  }
  // Grid bounds
  let x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9; for (const a of A) { x0 = Math.min(x0, a.x - a.r); x1 = Math.max(x1, a.x + a.r); z0 = Math.min(z0, a.z - a.r); z1 = Math.max(z1, a.z + a.r); }
  const pad = L.style === 'hall' ? 12 : 56, nx = Math.ceil((x1 - x0 + pad * 2) / 48) * 48, nz = Math.ceil((z1 - z0 + pad * 2) / 48) * 48; x0 = Math.floor((x0 + x1) / 2 - nx / 2); z0 = Math.floor((z0 + z1) / 2 - nz / 2);
  const vx = nx + 1, vz = nz + 1, H = new Float32Array(vx * vz), info = new Float32Array(vx * vz * 4), done = new Uint8Array(vx * vz); // info: path, wet, grass, edge distance
  const E = EDGE[L.style], land = landOf(L), J0 = { lake: 40, marsh: 14, cliff: 34, pool: 26 }[L.style], J1 = { lake: 56, marsh: 48, cliff: 54, pool: 50 }[L.style];
  function cell(i, j) {
    const x = x0 + i, z = z0 + j; let m = 1e9, path = 0, flat = 0;
    const ds = []; for (const a of A) { const d = Math.hypot(x - a.x, z - a.z) - a.r; ds.push(a.flat && d < -1 ? d - 6 : d, a.y); m = Math.min(m, d); if (a.flat) flat = Math.max(flat, 1 - sm(-2.5, 0, d)); }
    for (const k of links) { onLink(k, x, z); if (q.t > k.t0 * 0.3 && q.t < 1) ds.push(q.d, linkY(k, q.t)); else ds.push(q.d + 3, linkY(k, q.t)); m = Math.min(m, q.d); if (!k.boards || q.t < k.t0 + 0.02 || q.t > k.t1 - 0.02) path = Math.max(path, 1 - sm(k.w * 0.35, k.w * 0.95, q.side + (noise(x * 0.5, z * 0.5, seed) - 0.5) * 1.5 + (noise(x * 1.7, z * 1.7, seed + 3) - 0.5) * 1.1)); }
    let w = 0, y = 0; for (let n = 0; n < ds.length; n += 2) { const g = Math.exp(-Math.max(ds[n] < -6 ? -7 : 0, ds[n] + 1 - Math.max(0, m)) * 0.9); w += g; y += g * ds[n + 1]; } y /= w;
    const d = Math.max(0, m), roll = (fbm(x * 0.07, z * 0.07, { seed: seed + 2, octaves: 3 }) - 0.5) * (L.kind === 'home' ? 1.5 : 2.6) * (1 - flat) * sm(0.5, -6, m) * (1 - path * 0.7) * (L.style === 'hall' || L.style === 'pool' ? 0.25 : L.kind === 'home' ? sm(12, 19, Math.hypot(x, z)) : 1);
    let h = d > 0 ? E(x, z, d, y, W, seed) : y; h += roll; if (land && d > J0) { const g = land.at(x, z), up = sm(W + 1.5, W + 6, g), s = Math.hypot(land.at(x + 3, z) - land.at(x - 3, z), land.at(x, z + 3) - land.at(x, z - 3)) / 6, st = sm(0.28, 0.7, s), cr = 1 - Math.abs(fbm(x * 0.11, z * 0.11, { seed: seed + 81, octaves: 4 }) * 2 - 1), q0 = g / 3.1 + fbm(x * 0.06, z * 0.06, { seed: seed + 83, octaves: 3 }) * 2.2, w0 = q0 - Math.floor(q0), out = sm(J1 + 20, J1, d); h = mix(h, g + up * out * (st * ((Math.floor(q0) + sm(0.6, 0.92, w0) - q0) * 2.9 + (cr - 0.55) * 4.2) + (fbm(x * 0.13, z * 0.13, { seed: seed + 85, octaves: 3 }) - 0.5) * 2.4), sm(J0, J1, d)); }
    for (const k of links) if (k.boards) { onLink(k, x, z); const g = sm(k.t0 + 1 / k.len, k.t0 + 4 / k.len, q.t) * sm(k.t1 - 1 / k.len, k.t1 - 4 / k.len, q.t) * sm(k.w + 6, k.w + 1.5, q.side); if (g > 0) { let inA = 1e9; for (const a of A) inA = Math.min(inA, Math.hypot(x - a.x, z - a.z) - a.r); h = mix(h, Math.min(h, W - 0.75 - 0.3 * noise(x * 0.3, z * 0.3, 4)), g * sm(-0.8, 1.2, inA)); } }
    for (const c of L.courts || []) path = Math.max(path, 1 - sm(c.r - 0.9, c.r + 0.5, Math.hypot(x - c.x, z - c.z) + (noise(x * 0.6, z * 0.6, 7) - 0.5) * 1.8));
    // woodland stands on its own low banks, higher the further from the road, with hollows between
    for (const k of links) if (k.wood && L.style === 'marsh') { onLink(k, x, z); if (q.t > 0.02 && q.t < 0.98 && q.d > -0.5 && q.d < 22) { const b = fbm(x * 0.085, z * 0.085, { seed: seed + 17, octaves: 4 }), want = linkY(k, q.t) + sm(0.5, 9, q.d) * (0.3 + 3.4 * b) + (noise(x * 0.45, z * 0.45, 12) - 0.5) * 0.5; h = mix(h, Math.max(h, want), sm(22, 13, q.d) * sm(0.2, 2.5, m) * (L.crags || []).reduce((s, c) => s * sm(5.5, 13, Math.hypot(x - c.x - Math.sin(c.yaw) * 9, z - c.z - Math.cos(c.yaw) * 9)), 1)); } }
    // a crag: a shoulder of rock with one broken face, and a pool at its foot. yaw is the way the face looks
    for (const c of L.crags || []) { const ux = x - c.x, uz = z - c.z, u = ux * Math.sin(c.yaw) + uz * Math.cos(c.yaw), v = ux * Math.cos(c.yaw) - uz * Math.sin(c.yaw), n = fbm(x * 0.14, z * 0.14, { seed: seed + 31, octaves: 4 }) - 0.5, big = fbm(x * 0.055 + 3, z * 0.055, { seed: seed + 52, octaves: 2 }) - 0.5, d1 = Math.hypot(Math.min(0, u + 1) * 0.86, v * 0.7) + n * 7 + big * 9, lip = u + n * 3.4 + v * v * 0.02; if (Math.hypot(ux, uz) > c.r * 2.2) continue; const body = 0.55 * sm(c.r * 0.92, c.r * 0.78, d1) + 0.45 * sm(c.r * 0.66, c.r * 0.5, d1 + n * 3), keep = sm(0.8, 3.5, m), raw = c.h * (0.84 + n * 0.35 + big * 0.5) * body * (lip < 1.2 ? 1 : lip < 2.4 ? 0.62 : lip < 3.7 ? 0.3 : 0), rough = (fbm(x * 0.42, z * 0.42, { seed: seed + 44, octaves: 3 }) - 0.5) * 2.6 * sm(0.4, 3, raw), st = raw / 2.1 + n * 1.6, w1 = st - Math.floor(st), ledge = (Math.floor(st) + sm(0.55, 0.95, w1) - st) * 2.1; h += (raw + (ledge * 0.85 + rough) * sm(0.8, 2.6, raw)) * keep; const pd = Math.hypot(u - 6.4, v * 0.8) + n * 2.4; h = mix(h, Math.min(h, W - 0.85), sm(5, 3, pd) * keep); }
    // a gallery road is cut into a cliff: rock rises on one side, the ground falls away on the other
    for (const k of links) if (k.gallery) { onLink(k, x, z); const [g0, g1, sd] = k.gallery, s = ((x - q.cx) * -k.dz + (z - q.cz) * k.dx) * sd, e = q.side, on = sm(g0 - 0.12, g0 + 0.02, q.t) * sm(g1 + 0.12, g1 - 0.02, q.t); if (on > 0) { let inA = 1e9; for (const a of A) inA = Math.min(inA, Math.hypot(x - a.x, z - a.z) - a.r); const f = on * sm(-0.5, 3.5, inA), ry = linkY(k, q.t); if (s > 0) h = mix(h, Math.min(h, ry - 13), f * sm(k.w + 0.7, k.w + 2.6, e) * sm(30, 20, e)); else h = mix(h, Math.max(h, ry + 9 + 3 * noise(x * 0.2, z * 0.2, 5)), f * sm(k.w + 1.5, k.w + 4.5, e) * sm(22, 13, e)); } }
    if (flat > 0 && L.style !== 'hall' && L.style !== 'pool') for (const a of A) if (a.flat) { const e = Math.hypot(x - a.x, z - a.z); if (e < a.r - 1) path = Math.max(path, 0.95 * sm(0.5, 0.64, fbm(x * 0.17 + 3, z * 0.17, { seed: seed + 31, octaves: 3 }) + 0.12 * sm(6, 2, e)) * sm(a.r - 1, a.r - 4, e)); }
    const o = j * vx + i; H[o] = h; info[o * 4] = path; info[o * 4 + 3] = m;
  }
  // Every fourth point first. Between four points that are all far from any road, blending is enough; near roads every metre is worked out.
  const C = 4; for (let j = 0; j < vz; j += C) for (let i = 0; i < vx; i += C) cell(i, j);
  for (let j = 0; j < nz; j += C) for (let i = 0; i < nx; i += C) {
    const o = [j * vx + i, j * vx + i + C, (j + C) * vx + i, (j + C) * vx + i + C], far = o.every((k) => info[k * 4 + 3] > 15);
    for (let b = 0; b <= C; b++) for (let a = 0; a <= C; a++) { if ((a === 0 || a === C) && (b === 0 || b === C)) continue; if ((a === C && i + C < nx) || (b === C && j + C < nz)) { if (far) continue; } const k = (j + b) * vx + i + a; if (!far) { if (!done[k]) { done[k] = 1; cell(i + a, j + b); } continue; } if (done[k]) continue; const u = a / C, v = b / C, w = [(1 - u) * (1 - v), u * (1 - v), (1 - u) * v, u * v]; H[k] = info[k * 4 + 3] = 0; for (let q = 0; q < 4; q++) { H[k] += H[o[q]] * w[q]; info[k * 4 + 3] += info[o[q] * 4 + 3] * w[q]; } }
  }
  const at = (i, j) => H[Math.min(vz - 1, Math.max(0, j)) * vx + Math.min(vx - 1, Math.max(0, i))];
  for (let j = 0; j < vz; j++) for (let i = 0; i < vx; i++) {
    const o = j * vx + i, h = H[o], gx = (at(i + 1, j) - at(i - 1, j)) / 2, gz = (at(i, j + 1) - at(i, j - 1)) / 2, sl = Math.hypot(gx, gz), x = x0 + i, z = z0 + j, n = fbm(x * 0.06, z * 0.06, { seed: seed + 7, octaves: 3 });
    let wet = 1 - sm(0.05, 0.9, h - W); if (L.style === 'hall') wet = sm(0.6, 0.75, n);
    info[o * 4 + 1] = wet;
    let g = sm(0.2, 0.42, n + 0.12) * (1 - sm(0.1, 0.34, info[o * 4])) * (1 - sm(0.55, 0.95, sl)) * sm(0.12, 0.5, h - W); if (L.style === 'hall') g = 0; if (L.style === 'pool') g *= sm(29, 35, Math.hypot(x, z)); 
    for (const a of A) if (a.flat) g *= mix(0.3 + 0.32 * noise(x * 0.45, z * 0.45, 12), 1, sm(a.r - 4, a.r + 1, Math.hypot(x - a.x, z - a.z)));
    for (const c of L.clearings || []) g *= sm((c.r || 5.4), (c.r || 5.4) + 1, Math.hypot(x - c.x, z - c.z)); for (const b of L.buildNodes || []) g *= sm(1.6, 2.4, Math.hypot(x - b.x, z - b.z)); info[o * 4 + 2] = g;
  }
  const decks = []; // { x, z, hx, hz, yaw, y0, y1, step } ramps and bridges that stand above the ground
  // Same diagonal as the mesh in terrain.js
  function ground(x, z) {
    const fx = Math.min(nx - 1e-3, Math.max(0, x - x0)), fz = Math.min(nz - 1e-3, Math.max(0, z - z0)), i = fx | 0, j = fz | 0, u = fx - i, v = fz - j, o = j * vx + i;
    const a = H[o], b = H[o + 1], c = H[o + vx], e = H[o + vx + 1]; return u + v <= 1 ? a + (b - a) * u + (c - a) * v : e + (c - e) * (1 - u) + (b - e) * (1 - v);
  }
  const slabs = L.style === 'lake' || L.style === 'cliff', pathAt = (x, z) => { const fx = Math.min(nx - 1e-3, Math.max(0, x - x0)), fz = Math.min(nz - 1e-3, Math.max(0, z - z0)), i = fx | 0, j = fz | 0, u = fx - i, v = fz - j, o = (j * vx + i) * 4, p = vx * 4; return (info[o] * (1 - u) + info[o + 4] * u) * (1 - v) + (info[o + p] * (1 - u) + info[o + p + 4] * u) * v; };
  function heightAt(x, z) {
    let g = ground(x, z); if (slabs) g += LIFT * sm(0.3, 0.55, pathAt(x, z));
    for (const k of decks) {
      const dx = x - k.x, dz = z - k.z, s = Math.sin(k.yaw), c = Math.cos(k.yaw), lx = dx * c - dz * s, lz = dx * s + dz * c;
      if (Math.abs(lx) > k.hx || Math.abs(lz) > k.hz) continue;
      const t = (lz + k.hz) / (2 * k.hz); let y = mix(k.y0, k.y1, t) + (k.arch || 0) * Math.sin(t * Math.PI); if (k.step) y = k.y0 + Math.sign(k.y1 - k.y0) * k.step * Math.min(k.count, Math.floor(t * k.count) + 1);
      g = Math.max(g, y);
    }
    return g;
  }
  const infoAt = (x, z, c) => { const i = Math.round(x - x0), j = Math.round(z - z0); return i < 0 || j < 0 || i >= vx || j >= vz ? (c === 3 ? 99 : 0) : info[(j * vx + i) * 4 + c]; };
  const slopeAt = (x, z) => Math.hypot(ground(x + 0.7, z) - ground(x - 0.7, z), ground(x, z + 0.7) - ground(x, z - 0.7)) / 1.4;
  return { noReflect: (o) => o, land, L, areas: A, by, links, x0, z0, nx, nz, vx, vz, H, info, decks, ground, heightAt, infoAt, slopeAt, edge, confine, onLink, linkY, along };
}
