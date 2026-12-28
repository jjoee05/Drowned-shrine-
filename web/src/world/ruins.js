// The ruins kit: old-world shapes lean, taper and break; machine shapes are exact arcs, half swallowed by the ground.
import { rng, noise } from '../core/art.js';
import { box, tread, sweep, arc, lathe, rock, V } from './kit.js';
const TAU = Math.PI * 2;
export function ruins(ctx, B) {
  const { F, L, colliders } = ctx, r = rng(L.seed * 7 + 1), R = (a, b) => a + (b - a) * r(), y = (x, z) => F.heightAt(x, z), block = (w, h, d, j = 0.05) => box(w, h, d, Math.min(0.07, h * 0.18), j, r);
  const solid = (x, z, rad, top) => colliders.push({ x, z, r: rad, top, low: rad < 0.45 || undefined }), wallCol = (x, z, hx, hz, yaw) => colliders.push({ x, z, hx, hz, yaw });
  // Exact strips of light: a thin glowing line with its u running along the length, used by the seam material
  const strip = (R0, w, a0, a1, segs) => { const p = [], n = [], i = [], uv = []; for (let s = 0; s <= segs; s++) { const a = a0 + (a1 - a0) * s / segs; for (const k of [-1, 1]) { p.push((R0 + k * w / 2) * Math.cos(a), (R0 + k * w / 2) * Math.sin(a), 0); n.push(0, 0, 1); uv.push(a * R0 / (w * 4), (k + 1) / 2); } if (s < segs) i.push(s * 2, s * 2 + 1, s * 2 + 2, s * 2 + 1, s * 2 + 3, s * 2 + 2); } return { m: { p, n, i }, uv }; };
  const line = (len, w) => ({ m: { p: [-len / 2, -w / 2, 0, len / 2, -w / 2, 0, len / 2, w / 2, 0, -len / 2, w / 2, 0], n: [0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1], i: [0, 1, 2, 0, 2, 3] }, uv: [0, 0, len / (w * 4), 0, len / (w * 4), 1, 0, 1] });
  const K = { R, y, r, solid, strip, line, block };
  const onPath = (x, z, e) => F.links.some((k) => F.onLink(k, x, z).side < k.w + e) || L.spawns.some((s) => Math.hypot(s.x - x, s.z - z) < 1.6 + e) || (L.buildNodes || []).some((b) => Math.hypot(b.x - x, b.z - z) < 1.7 + e) || L.puzzles.some((q) => Math.hypot(q.x - x, q.z - z) < 14.2 + e) || (L.lifts || []).some((q) => Math.min(Math.hypot(q.a.x - x, q.a.z - z), Math.hypot(q.b.x - x, q.b.z - z)) < 2 + e) || (L.quiet || []).some((q) => Math.hypot(q.x - x, q.z - z) < (q.kind === 'bells' ? 4.4 : 3) + e) || (L.clearings || []).some((q) => Math.hypot(q.x - x, q.z - z) < (q.r || 9) + e) || L.secrets.some((q) => Math.hypot(q.x - x, q.z - z) < 0.6 + e); K.onPath = onPath;

  K.rock = (x, z, s, col = s > 0.5, sink = 0.3) => { if (onPath(x, z, s + (col ? 0.6 : 0)) || F.slopeAt(x, z) > 1.5) return; const g = rock(r, s, s > 1.4 ? 2 : 1); B.add('stone', g, x, F.ground(x, z) + s * (0.55 - sink), z, r() * TAU, R(-0.3, 0.3), R(-0.3, 0.3), { tint: R(0.8, 1.05) }); if (col) solid(x, z, s * 0.8, F.ground(x, z) + s); };
  // An outcrop: old bedrock pushing up beside the road, taller than a man, with its own rubble
  K.outcrop = (x, z, s) => { if (onPath(x, z, s * 1.3) || F.slopeAt(x, z) > 1.1) return; const a = r() * TAU; for (let i = 0; i < 3; i++) { const d = i * s * 0.72, q = s * (1 - i * 0.2) * R(0.85, 1.1), X = x + Math.cos(a) * d + R(-0.4, 0.4), Z = z + Math.sin(a) * d + R(-0.4, 0.4); if (onPath(X, Z, q + 0.6)) continue; B.add('stone', rock(r, q, i || s < 1.8 ? 1 : 2, 6), X, F.ground(X, Z) + q * R(0.12, 0.34), Z, a + R(-0.4, 0.4), R(-0.25, 0.25), R(-0.35, 0.35), { tint: R(0.66, 0.92), moss: 0.9 }); solid(X, Z, q * 0.86, F.ground(X, Z) + q * 1.1); } for (let i = 0; i < 5; i++) { const e = r() * TAU, d = s * R(1.2, 2.1); K.rock(x + Math.cos(e) * d, z + Math.sin(e) * d, s * R(0.12, 0.3)); } };
  K.cluster = (x, z, s) => { if (onPath(x, z, s * 1.7)) return; K.rock(x, z, s); for (let i = 0; i < 4; i++) { const a = r() * TAU, d = s * R(0.9, 1.5); K.rock(x + Math.cos(a) * d, z + Math.sin(a) * d, s * R(0.18, 0.5)); } };
  // Stacked drums, a flared foot and a worn capital. broken: 0 whole, 1 stump
  K.pillar = (x, z, h, rad, broken = 0) => { if (onPath(x, z, rad * 1.35 + 0.3)) return 0;
    const y0 = F.ground(x, z) - 0.3, top = broken ? h * R(0.25, 0.5) : h, at = [0]; for (let q = 3.9; q < top - 1.6; q += 5.6) at.push(q); B.push(x, y0, z, r() * TAU);
    B.add('ceramic', lathe([[rad * 1.75, 0], [rad * 1.75, 0.42], [rad * 1.6, 0.56], [rad * 1.3, 0.66], [rad * 1.22, 0.95]], 8)); B.add('ceramic', lathe([[rad * 1.02, 0.9], [rad, 1.2], [rad * 0.95, top * 0.5], [rad * 0.97, top - 0.2], [rad * 0.8, top]], 16, 0.09));
    for (const q of at) { B.add('brass', lathe([[rad * 0.98, q + 1.0], [rad * 1.14, q + 1.05], [rad * 1.14, q + 1.27], [rad * 0.98, q + 1.32]], 10)); if (q < top - 3) { const s2 = lathe([[rad * 1.012, q + 1.42], [rad * 1.012, q + 1.62]], 10), uv = []; for (let k = 0; k < s2.p.length / 3; k++) uv.push((k % 11) * 0.76, k > 10 ? 1 : 0); B.add('seam', s2, 0, 0, 0, 0, 0, 0, { uv }); } }
    if (!broken) B.add('ceramic', lathe([[rad * 0.96, top - 1.5], [rad * 1.2, top - 1.0], [rad * 1.9, top - 0.25], [rad * 2.1, top + 0.4]], 8)); else B.add('stone', rock(r, rad * 0.9, 1, 6), 0, top - rad * 0.2, 0);
    B.pop(); solid(x, z, rad * 1.6); return y0 + top; };
  K.column = (x, z, h, rad, broken = 0, lean = 0) => { if (onPath(x, z, rad * 1.35 + 0.3)) return 0;
    const y0 = F.ground(x, z) - 0.25, top = broken ? h * (1 - broken * R(0.45, 0.8)) : h; B.push(x, y0, z, r() * TAU, lean, lean * 0.5);
    B.add('stone', block(rad * 2.9, 0.5, rad * 2.9), 0, 0.2, 0); B.add('stone', lathe([[rad * 1.35, 0.4], [rad * 1.38, 0.62], [rad * 1.12, 0.78], [rad * 1.02, 0.95]], 20));
    let at = 0.9; while (at < top - 0.2) { const d = Math.min(R(1.1, 1.7) * (h > 9 ? 2.1 : 1), top - at), k = 1 - at / h * 0.16, e = 0.045; B.add('stone', lathe([[rad * k - e, 0], [rad * k, e], [rad * k * 0.985, d - e], [rad * k * 0.985 - e, d]], h > 9 ? 13 : 14, 0.05), R(-0.02, 0.02), at, R(-0.02, 0.02), r() * TAU, 0, 0, { tint: R(0.86, 1.08) }); at += d; }
    if (!broken) { B.add('stone', lathe([[rad * 0.86, 0], [rad * 1.0, 0.14], [rad * 1.32, 0.34], [rad * 1.36, 0.42]], 20), 0, at, 0); B.add('stone', block(rad * 2.9, 0.36, rad * 2.9), 0, at + 0.58, 0); }
    else { B.add('stone', rock(r, rad * 0.93, 2, 6), 0, at - rad * 0.25, 0); for (let i = 0; i < 3; i++) { const a = r() * TAU, d = rad * R(2, 3.6); K_later.push([x + Math.cos(a) * d, z + Math.sin(a) * d, rad * R(0.35, 0.7)]); } }
    B.pop(); solid(x, z, rad * 1.35); return y0 + at + 0.76;
  };
  const K_later = [];
  K.fallen = (x, z, len, rad, yaw) => { for (let q = -len / 2; q <= len / 2; q += 0.5) if (onPath(x + Math.sin(yaw) * q, z + Math.cos(yaw) * q, rad + 0.7)) return; const y0 = F.ground(x, z) + rad * 0.55; let at = -len / 2; while (at < len / 2) { const d = R(1.1, 1.6), q = V(x + Math.sin(yaw) * (at + d / 2), 0, z + Math.cos(yaw) * (at + d / 2)); B.push(q.x, Math.max(y0 - 0.2, F.ground(q.x, q.z) + rad * R(0.45, 0.7)), q.z, yaw + R(-0.06, 0.06), Math.PI / 2 + R(-0.05, 0.05)); B.add('stone', lathe([[0.01, -d / 2 + 0.05], [rad - 0.06, -d / 2 + 0.05], [rad, -d / 2 + 0.1], [rad, d / 2 - 0.12], [rad - 0.06, d / 2 - 0.05], [0.01, d / 2 - 0.05]], 18, 0.05), 0, 0, 0, r() * 6); B.pop(); at += d + (r() > 0.6 ? R(0.15, 0.5) : 0.02); } wallCol(x, z, rad, len / 2, yaw); };
  // Coursed wall that crumbles towards one end
  K.wall = (x, z, len, h, yaw, crumble = 0.6) => {
    const c = Math.cos(yaw), s = Math.sin(yaw); for (let q = -len / 2; q <= len / 2; q += 0.5) if (onPath(x + c * q, z - s * q, 1.2)) return; const y0 = Math.min(F.ground(x + c * len / 2, z - s * len / 2), F.ground(x - c * len / 2, z + s * len / 2), F.ground(x, z)) - 0.3, rowH = 0.52, n = Math.ceil(h / rowH); B.push(x, y0, z, yaw);
    for (let j = 0; j < n; j++) { let at = -len / 2 + (j % 2) * -0.35; while (at < len / 2) { const w = R(0.8, 1.5), t = (at + w / 2 + len / 2) / len, lim = h * (1 - crumble * t * t) - noise(t * 6, j * 0.4, L.seed) * h * 0.3 * crumble; if (j * rowH < lim) B.add('stone', block(w - 0.02, rowH - 0.015, R(0.72, 0.86) - j * 0.02), at + w / 2, j * rowH + rowH / 2, R(-0.03, 0.03), R(-0.02, 0.02), 0, 0, { tint: R(0.82, 1.1) }); at += w; } }
    B.pop(); wallCol(x, z, len / 2, 0.45, yaw); for (let i = 0; i < 3; i++) K.rock(x + c * R(0.2, 0.6) * len + s * R(0.8, 1.6), z - s * R(0.2, 0.6) * len + c * R(0.8, 1.6), R(0.2, 0.42));
  };
  // Steps for a stair link, with low broken kerbs, and the deck that heightAt() uses.
  K.stairs = (k) => {
    const up = k.b.y > k.a.y, lo = up ? k.a : k.b, dir = up ? 1 : -1, t0 = up ? k.t0 : 1 - k.t1, len = (k.t1 - k.t0) * k.len, dy = Math.abs(k.b.y - k.a.y), n = Math.max(2, Math.round(dy / 0.165)), rise = dy / n, deep = len / n, yaw = Math.atan2(k.dx * dir, k.dz * dir), ox = lo.x + k.dx * dir * t0 * k.len, oz = lo.z + k.dz * dir * t0 * k.len;
    F.decks.push({ x: ox + k.dx * dir * len / 2, z: oz + k.dz * dir * len / 2, hx: k.w + 0.55, hz: len / 2, yaw, y0: lo.y, y1: lo.y + dy, step: rise, count: n });
    B.push(ox, lo.y, oz, yaw); const W = (k.w + 0.5) * 2;
    for (let i = 0; i < n; i++) { const parts = 2; let at = -W / 2; for (let j = 0; j < parts; j++) { const w = j === parts - 1 ? W / 2 - at : W / parts * R(0.8, 1.2); B.add('step', tread(w - 0.02, 0.3, deep + 0.12, 0.035), at + w / 2, (i + 1) * rise, (i + 0.5) * deep + 0.04, 0, 0, 0, { tint: R(0.88, 1.1), moss: 0.55 }); at += w; } }
    for (const s of [-1, 1]) { const m = Math.max(1, Math.round(len / 1.5)); for (let i = 0; i < m; i++) { if (r() < 0.2) continue; const q = (i + 0.5) / m, hh = R(0.45, 0.95); B.add('stone', block(0.55, 0.9 + hh, len / m - 0.05), s * (W / 2 + 0.32), q * dy + hh / 2 - 0.1, q * len, R(-0.03, 0.03), 0, 0, { tint: R(0.85, 1.05) });
      const lx = s * (W / 2 + 0.32), lz = q * len; colliders.push({ x: ox + Math.cos(yaw) * lx + Math.sin(yaw) * lz, z: oz - Math.sin(yaw) * lx + Math.cos(yaw) * lz, hx: 0.28, hz: len / m / 2, yaw, top: lo.y + q * dy + hh + 0.35 }); } }
    B.pop();
  };
  // Boardwalk: sagging planks on leaning posts over water
  K.boards = (k) => {
    const len = (k.t1 - k.t0) * k.len + 1.6, cx = k.a.x + k.dx * k.len * (k.t0 + k.t1) / 2, cz = k.a.z + k.dz * k.len * (k.t0 + k.t1) / 2, yaw = Math.atan2(k.dx, k.dz), ya = k.a.y, yb = k.b.y, W = k.w + 0.45;
    F.decks.push({ x: cx, z: cz, hx: W, hz: len / 2, yaw, y0: ya + 0.06, y1: yb + 0.06 }); const at = (t) => ya + (yb - ya) * t; B.push(cx, 0, cz, yaw); const n = Math.round(len / 0.31);
    for (let i = 0; i < n; i++) { const t = (i + 0.5) / n, w = W * 2 * R(0.94, 1.07); if (r() < 0.02) continue; B.add('plank', tread(w, 0.085, len / n - 0.035, 0.018, true), R(-0.09, 0.09), at(t) + 0.06 + R(-0.012, 0.012), (t - 0.5) * len, R(-0.03, 0.03), Math.atan2(ya - yb, len), R(-0.008, 0.008), { tint: R(0.72, 1.25), ao: 1.1 }); }
    for (const s of [-1, 1]) { B.add('wood', box(0.16, 0.2, len, 0.03), s * W * 0.7, at(0.5) - 0.13, 0, 0, Math.atan2(ya - yb, len), 0, { tint: 0.6 }); const m = Math.round(len / 2.6); let last = null; for (let i = 0; i <= m; i++) { const t = i / m, h = R(0.75, 1.05), px = s * (W + 0.12), z0 = (t - 0.5) * (len - 0.4), top = V(px + R(-0.06, 0.06), at(t) + h, z0 + R(-0.06, 0.06)); B.add('wood', sweep([V(px + R(-0.1, 0.1), at(t) - 2.2, z0), V(px, at(t), z0), top], (q) => 0.105 - q * 0.02, 8), 0, 0, 0, 0, 0, 0, { tint: R(0.7, 0.95) }); if (last) { const mid = last.clone().lerp(top, 0.5); mid.y -= 0.24; B.add('wood', sweep([last, last.clone().lerp(mid, 0.6), mid, top.clone().lerp(mid, 0.6), top].map((q) => q.clone().setY(q.y - 0.1)), () => 0.026, 5, false), 0, 0, 0, 0, 0, 0, { tint: 1.5 }); } last = r() < 0.15 ? null : top; } }
    B.pop();
  };
  // Lantern: a leaning stone stele with a hooded head. Returns where its flame sits, so light can be woken along the path.
  K.lamps = []; K.lantern = (x, z, s = 1, t = 0) => { if ((L.buildNodes || []).some((b) => Math.hypot(b.x - x, b.z - z) < 4.1)) return;
    const y0 = F.ground(x, z) - 0.12; B.push(x, y0, z, r() * TAU, R(-0.05, 0.05), R(-0.05, 0.05), s); B.add('stone', block(0.72, 0.3, 0.72), 0, 0.14, 0); B.add('stone', lathe([[0.27, 0.25], [0.29, 0.36], [0.19, 0.5], [0.15, 0.95], [0.17, 1.3], [0.32, 1.42], [0.34, 1.5], [0.3, 1.56]], 12)); for (let i = 0; i < 4; i++) B.add('stone', box(0.085, 0.44, 0.085, 0.02), Math.cos(i * TAU / 4) * 0.215, 1.77, Math.sin(i * TAU / 4) * 0.215, i * TAU / 4); B.add('stone', lathe([[0.3, 1.98], [0.46, 2.0], [0.48, 2.06], [0.3, 2.2], [0.13, 2.36], [0.1, 2.44], [0.13, 2.52], [0.01, 2.64]], 12)); B.pop(); K.lamps.push({ x, y: y0 + 1.78 * s, z, s: 0.17 * s, t }); solid(x, z, 0.32 * s);
  };
  // Half-buried machine ring: concentric exact arcs, hexagonal joints, brass inlay and a seam of glyphs
  K.ring = (x, z, Rr, o = {}) => {
    B.land = Rr > 6.5 ? 'r' + Math.round(x / 90) + Math.round(z / 90) : ''; const { yaw = 0, tilt = 0, sink = Rr * 0.35, a0 = 0, a1 = TAU, w = Rr * 0.11, d = Rr * 0.13, lift = 0, solidAt = true } = o, y0 = (o.y ?? F.ground(x, z)) - sink + lift; B.push(x, y0, z, yaw, tilt, 0); const seg = Math.max(14, Math.round((22 + Rr * 2.4) * (a1 - a0) / TAU)), ca = Math.ceil((a1 - a0) / (TAU / 12));
    B.add('ceramic', arc(Rr, w, d, a0, a1, seg, w * 0.08)); B.add('brass', arc(Rr + w * 0.56, w * 0.14, d * 0.72, a0, a1, seg, 0.02)); B.add('brass', arc(Rr - w * 0.56, w * 0.14, d * 0.72, a0, a1, seg, 0.02));
    for (const s of [-1, 1]) { const q = strip(Rr, w * 0.3, a0, a1, seg); B.push(0, 0, s * (d / 2 + 0.012), s < 0 ? Math.PI : 0); B.add('seam', q.m, 0, 0, 0, 0, 0, 0, { uv: q.uv }); B.pop(); }
    for (let i = 0; i <= ca; i++) { const a = a0 + (a1 - a0) * i / ca; if (a1 - a0 > 6.2 && i === ca) break; B.push(Math.cos(a) * Rr, Math.sin(a) * Rr, 0, 0, 0, a); B.add('brass', lathe([[0.01, -d * 0.62], [w * 0.62, -d * 0.62], [w * 0.7, -d * 0.54], [w * 0.7, d * 0.54], [w * 0.62, d * 0.62], [0.01, d * 0.62]], 6), 0, 0, 0, 0, Math.PI / 2); B.pop(); }
    B.land = ''; B.pop(); if (solidAt) for (let i = 0; i <= 40; i++) { const a = a0 + (a1 - a0) * i / 40, ly = Math.sin(a) * Rr, lx = Math.cos(a) * Rr, wy = y0 + ly * Math.cos(tilt), wx = x + lx * Math.cos(yaw) + ly * Math.sin(tilt) * Math.sin(yaw), wz = z - lx * Math.sin(yaw) + ly * Math.sin(tilt) * Math.cos(yaw), g = F.ground(wx, wz); if (wy > g - 0.8 && wy < g + 2.2 && !onPath(wx, wz, 0.4)) solid(wx, wz, w * 0.6 + 0.15); }
  };
  // Moon gate: the way out of every place. A broken stone ring over a machine ring, on a stepped base.
  K.gate = (x, z, yaw = 0, s = 1, at) => {
    const y0 = at ?? F.ground(x, z), Rr = 2.9 * s, cy = Rr * 0.86; B.push(x, y0, z, yaw); const N = 17;
    for (let i = 0; i < N; i++) { const a = -0.62 + i / N * (Math.PI + 1.24), a1 = -0.62 + (i + 0.97) / N * (Math.PI + 1.24), th = R(0.92, 1.08); if (i === 12 || i === 13) continue; B.add('stone', arc(Rr + 0.62 * s, 0.95 * s * th, 1.15 * s * th, a, a1, 4, 0.07), 0, cy, 0, 0, 0, 0, { tint: R(0.86, 1.08) }); }
    B.add('ceramic', arc(Rr, 0.26 * s, 0.7 * s, 0, TAU, 64, 0.03), 0, cy, 0); B.add('brass', arc(Rr - 0.17 * s, 0.07 * s, 0.5 * s, 0, TAU, 64, 0.02), 0, cy, 0);
    for (const q of [-1, 1]) { const m = strip(Rr, 0.13 * s, 0, TAU, 72); B.push(0, cy, q * (0.35 * s + 0.012), q < 0 ? Math.PI : 0); B.add('seam', m.m, 0, 0, 0, 0, 0, 0, { uv: m.uv }); B.pop(); }
    for (const q of [-1, 1]) { B.add('stone', block(1.7 * s, 1.2 * s, 1.9 * s), q * (Rr + 0.75 * s), 0.3 * s, 0, 0, 0, q * -0.04); B.add('stone', block(1.25 * s, 1.3 * s, 1.5 * s), q * (Rr + 0.95 * s), 1.45 * s, 0, 0.05 * q, 0, q * -0.06); B.add('stone', block(1.0 * s, 0.7 * s, 1.2 * s), q * (Rr + 1.02 * s), 2.4 * s, 0, -0.06 * q, 0, q * -0.09); const c = Math.cos(yaw), n = Math.sin(yaw), px = q * (Rr + 0.85 * s); solid(x + px * c, z - px * n, 1.0 * s); }
    B.pop(); return { x, y: y0 + cy, z, R: Rr - 0.2 * s, yaw };
  };
  // A slab with carved light: marks puzzle sites and secrets
  K.stele = (x, z, h, yaw) => { if (onPath(x, z, h * 0.24 + 0.4)) return; const y0 = F.ground(x, z) - 0.2; B.push(x, y0, z, yaw, R(-0.07, 0.02), R(-0.05, 0.05)); B.add('stone', box(h * 0.42, h, h * 0.2, 0.09, 0.1, r), 0, h / 2, 0); const q = line(h * 0.62, h * 0.11); B.add('seam', q.m, 0, h * 0.55, h * 0.1 + 0.03, 0, 0, Math.PI / 2, { uv: q.uv }); B.pop(); solid(x, z, h * 0.24); };
  K.root = (pts, rad) => { B.add('bark', sweep(pts, (t, a) => rad * (1 - t * 0.82) * (1 + 0.16 * Math.sin(a * 3 + t * 9)), 8)); };
  K.site = (a) => { // puzzle circle: broken ring of posts and slabs outside the clear 14 m
    const n = 11; for (let i = 0; i < n; i++) { const q = i / n * TAU + 0.2, d = 15.6, x = a.x + Math.cos(q) * d, z = a.z + Math.sin(q) * d; if (F.links.some((k) => (k.a.id === a.id || k.b.id === a.id) && F.onLink(k, x, z).side < k.w + 1.7)) continue; const c = r(); if (c < 0.36) K.column(x, z, R(3.6, 5), R(0.36, 0.46), c < 0.24 ? 1 : 0, R(-0.05, 0.05)); else if (c < 0.7) K.stele(x, z, R(1.5, 2.6), Math.atan2(a.x - x, a.z - z)); else K.cluster(x, z, R(0.5, 1.1)); }
  };
  K.end = () => { for (const [x, z, s] of K_later) K.rock(x, z, s, s > 0.45); };
  return K;
}
