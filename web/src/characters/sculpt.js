// Builds one merged, skinned mesh out of lofts, cloth sheets, plates and tufts. Everything is authored in the rest pose, in metres.
import * as THREE from 'three';
import { rng } from '../core/art.js';
import { KIND } from './surface.js';
import { NB } from './rig.js';
const v = (a) => new THREE.Vector3(...a), T = new THREE.Vector3(), R = new THREE.Vector3(), U = new THREE.Vector3(), P = new THREE.Vector3(), white = new THREE.Color(1, 1, 1);
export const lerp = (a, b, t) => a + (b - a) * t, sat = (t) => Math.min(1, Math.max(0, t)), step = (a, b, x) => { const t = sat((x - a) / (b - a)); return t * t * (3 - 2 * t); };
// Smooth curve through [x, value] pairs.
export const curve = (pts) => (x) => { let i = 0; while (i < pts.length - 2 && x > pts[i + 1][0]) i++; const [a, p] = pts[i], [b, q] = pts[i + 1], t = sat((x - a) / (b - a)), m0 = i ? (q - pts[i - 1][1]) / (b - pts[i - 1][0]) : (q - p) / (b - a), m1 = i < pts.length - 2 ? (pts[i + 2][1] - p) / (pts[i + 2][0] - a) : (q - p) / (b - a), h = b - a, t2 = t * t, t3 = t2 * t; return (2 * t3 - 3 * t2 + 1) * p + (t3 - 2 * t2 + t) * h * m0 + (3 * t2 - 2 * t3) * q + (t3 - t2) * h * m1; };
export { shade } from './tint.js';

export class Sculpt {
  constructor(seed = 1, detail = 1) { this.detail = detail; this.skip = 0; this.pos = []; this.col = []; this.surf = []; this.emb = []; this.si = []; this.sw = []; this.idx = []; this.parts = []; this.rand = rng(seed); this.sheets = []; this.bones = NB; }
  // Which piece of clothing is being made. Pieces that are not worn are skipped, and each piece can be dyed. See wardrobe/.
  at(slot) { this.slot = slot; this.off = !!this.wear && !this.wear(slot); this.dye = this.dyes?.[slot] || null; }
  // Adds a cloth sheet's particles as extra bones.
  sheet(s) { s.start = this.bones; this.bones += s.count; this.sheets.push(s); return s; }
  vert(x, y, z, c, kind, o, skin) {
    if (this.dye && !(o.glow > 0.01)) c = this.dye(c, kind);
    this.pos.push(x, y, z); this.col.push(c.r, c.g, c.b); this.surf.push(kind, 1, o.glow || 0, o.wear || 0); this.emb.push(o.ex || 0, o.ey || 0, o.pat || 0);
    let n = 0, s = 0; for (const [, w] of skin) s += w; const l = skin.length > 4 ? [...skin].sort((a, b) => b[1] - a[1]).slice(0, 4) : skin; if (l !== skin) { s = 0; for (const [, w] of l) s += w; } for (; n < 4; n++) { this.si.push(l[n] ? l[n][0] : 0); this.sw.push(l[n] ? l[n][1] / s : 0); }
    return this.pos.length / 3 - 1;
  }
  begin(smooth = true) { this.parts.push({ v: this.pos.length / 3, i: this.idx.length, smooth }); }
  end() { const p = this.parts[this.parts.length - 1]; p.v1 = this.pos.length / 3; p.i1 = this.idx.length; return p; }
  /* Skins a tube along rings [{ p, w, h, ... }]. w and h are half sizes across and through. Options:
     up: which way `h` points; sides; skin(t, angle, point) -> weights; kind; color or color(t, angle); shape(t, angle) -> radius multiplier;
     move(point, t, angle) edits the final point; closed: joined ring; caps; hair: true writes strand coordinates; pat: embroidered band */
  loft(rings, o) {
    if (this.off) return null;
    const Q = o.fine && this.detail > 0.6 ? 1 : this.detail; if (Q < 1) { // lighter copies keep the outline and lose the small things
      let big = 0; for (const r of rings) if (r.w < 0.9) big = Math.max(big, r.w, r.h); if (Q < 0.6 && big > 0 && big < 0.0125 && !o.keep) return null;
      const want = Math.max(o.closed ? 8 : 3, Math.round(rings.length * (Q < 0.6 ? Q : Q + 0.08))); if (rings.length > 4 && want < rings.length) rings = Array.from({ length: want }, (_, i) => rings[Math.round(i / (want - (o.closed ? 0 : 1)) * (rings.length - 1))]).filter((r, i, l) => r !== l[i - 1]); }
    const n = rings.length, sides = Q < 1 ? Math.max(Q < 0.6 ? 4 : 5, Math.round((o.sides || 12) * Q)) : o.sides || 12, up = o.up ? v(o.up) : new THREE.Vector3(0, 0, 1), kind = KIND[o.kind || 'cloth'], base = [], pts = rings.map((r) => v(r.p)), a0 = o.from ?? 0, span = (o.to ?? Math.PI * 2) - a0, full = span > 6.28; let len = 0; this.begin(o.smooth !== false);
    for (let i = 0; i < n; i++) {
      const a = o.closed ? pts[(i - 1 + n) % n] : pts[Math.max(0, i - 1)], b = o.closed ? pts[(i + 1) % n] : pts[Math.min(n - 1, i + 1)]; T.subVectors(b, a).normalize(); if (rings[i].dir) T.copy(v(rings[i].dir)).normalize(); if (i) len += pts[i].distanceTo(pts[i - 1]);
      U.copy(rings[i].up ? v(rings[i].up) : up).addScaledVector(T, -T.dot(rings[i].up ? v(rings[i].up) : up)); if (U.lengthSq() < 1e-6) U.set(T.y, -T.x, 0); if (U.lengthSq() < 1e-6) U.set(0, 1, 0); U.normalize(); R.crossVectors(U, T); const t = n > 1 ? i / (n - 1) : 0, sq = rings[i].sq ?? o.sq ?? 1;
      for (let s = 0; s <= sides; s++) {
        const an = a0 + (o.warp ? o.warp(s / sides) : s / sides) * span, ca = Math.cos(an), sa = Math.sin(an), k = o.shape ? o.shape(t, an) : 1, x = Math.sign(sa) * Math.abs(sa) ** sq * rings[i].w * k, y = Math.sign(ca) * Math.abs(ca) ** sq * rings[i].h * k; // angle 0 is `up`
        P.copy(pts[i]).addScaledVector(R, x).addScaledVector(U, y); o.move?.(P, t, an); const c = typeof o.color === 'function' ? o.color(t, an, P) : o.color || white, r = (rings[i].w + rings[i].h) / 2 * span;
        const e = { glow: typeof o.glow === 'function' ? o.glow(t, an) : o.glow, wear: typeof o.wear === 'function' ? o.wear(t, an) : o.wear, pat: o.pat }; if (o.pat === 1) { e.ex = (s / sides) * Math.round(r / (o.unit || 0.05)); e.ey = t * 2 - 1; } else if (kind === 5 || kind === 7) { e.ex = s / sides * (o.strand || r) + (o.seed || 0); e.ey = len * 6; } if (o.emb) { const q = o.emb(t, an, P); e.ex = q[0]; e.ey = q[1]; e.pat = q[2]; }
        base.push(this.vert(P.x, P.y, P.z, c, kind, e, o.skin(t, an, P)));
      }
    }
    const w = sides + 1, seg = o.closed ? n : n - 1; for (let i = 0; i < seg; i++) for (let s = 0; s < sides; s++) { const a = base[i * w + s], b = base[i * w + s + 1], c = base[((i + 1) % n) * w + s], d = base[((i + 1) % n) * w + s + 1]; this.idx.push(a, c, b, b, c, d); }
    if (!o.closed && full) for (const end of [0, n - 1]) { if ((end ? o.capEnd : o.capStart) === false || rings[end].w < 0.0015) continue; const t = end ? 1 : 0, c = typeof o.color === 'function' ? o.color(t, 0, pts[end]) : o.color || white, m = this.vert(pts[end].x, pts[end].y, pts[end].z, c, kind, { glow: typeof o.glow === 'function' ? o.glow(t, 0) : o.glow }, o.skin(t, 0, pts[end])); for (let s = 0; s < sides; s++) { const a = base[end * w + s], b = base[end * w + s + 1]; if (end) this.idx.push(m, b, a); else this.idx.push(m, a, b); } }
    return this.end();
  }
  // A strap round the body: an elliptical ring with a rounded section. at: height, cx cz centre, rx rz radii, h height, t thickness, tilt lifts one side.
  belt({ y, cx = 0, cz = 0, rx, rz, h = 0.04, t = 0.008, tiltX = 0, tiltZ = 0, sides = 36, sq = 1, drop, ...o }) {
    const prof = [[-1, 0], [-0.8, 0.75], [0, 1], [0.8, 0.75], [1, 0]]; const rings = prof.map(([a, b]) => ({ p: [cx, y + a * h / 2, cz], w: rx + b * t, h: rz + b * t, dir: [0, 1, 0], sq })); // stacked ellipses, so it hugs the waist
    return this.loft(rings, { sides, capStart: false, capEnd: false, ...o, move: (p, tt, an) => { p.y += (p.x - cx) * tiltX + (p.z - cz) * tiltZ + (drop ? drop(an) : 0); o.move?.(p, tt, an); } });
  }
  tube(points, radius, o) { if (o.bend && this.detail > 0.6 && points.length === 3) { const [a, m, b] = points, c = m.map((q, i) => q * 2 - (a[i] + b[i]) / 2); points = [0, 0.2, 0.4, 0.6, 0.8, 1].map((t) => a.map((q, i) => q * (1 - t) ** 2 + 2 * c[i] * t * (1 - t) + b[i] * t * t)); } const f = typeof radius === 'function' ? radius : () => radius, n = points.length; return this.loft(points.map((p, i) => ({ p, w: f(i / (n - 1)), h: f(i / (n - 1)) * (o.flat ?? 1) })), { sides: 7, ...o }); }
  /* Draws a region of a cloth sheet with thickness, folds and a hem. Options: u: [from, to], v: [from, to], nu, nv; thick; lift: metres off the sheet;
     fold(u, v) metres; hem(u) 0..1 shortens the hem; color(u, v), lining(u, v); wear(u, v); kind; emb(u, v) -> [x, y, pattern, glow] */
  panel(sh, o) {
    if (this.off) return null;
    const [u0, u1] = o.u || [0, 1], [v0, v1] = o.v || [0, 1], D8 = this.detail, nu = Math.max(3, Math.round((o.nu || 32) * (D8 < 0.6 ? D8 * 0.8 : D8))), nv = Math.max(1, Math.round((o.nv || 12) * D8)), th = o.thick ?? 0.012, kind = KIND[o.kind || 'cloth'], w = [], rest = sh.spec.rest, side = [[], []], closed = sh.spec.closed && u1 - u0 > 0.999, eps = 1e-3; this.begin();
    const C = new THREE.Vector3(), D = new THREE.Vector3(), N = new THREE.Vector3(), Q = new THREE.Vector3(); Object.assign(this.parts[this.parts.length - 1], { sheet: sh, nu, nv, wrap: closed, flip: !!o.flip }); // for the cloth test
    for (const s of o.single ? [0] : [0, 1]) for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) {
      const u = lerp(u0, u1, i / nu), h = o.hem ? o.hem(u) : 1, vv = o.track ? lerp(v0, v1, j / nv) * h : lerp(v0, v0 + (v1 - v0) * h, j / nv), uu = closed ? u % 1 : u; Q.set(...rest(uu, vv)); C.set(...rest(sh.spec.closed ? (uu + eps) % 1 : Math.min(1, uu + eps), vv)).sub(C.clone().set(...rest(sh.spec.closed ? (uu - eps + 1) % 1 : Math.max(0, uu - eps), vv))); D.set(...rest(uu, Math.min(1, vv + eps))).sub(N.set(...rest(uu, Math.max(0, vv - eps)))); N.crossVectors(D, C).normalize(); if (o.flip) N.negate();
      const edge = Math.min(1, Math.min(i, nu - i) + (closed ? 1 : 0), 1) * (j === nv ? 0 : 1), off = (o.lift || 0) + (o.fold ? o.fold(u, vv) : 0) + (s ? -th : 0) * (edge ? 1 : 0.35) + (s || edge ? 0 : -th * 0.35); Q.addScaledVector(N, off); const f = s ? o.lining || o.color : o.color, c = typeof f === 'function' ? f(u, vv) : f || white, e = !s && o.emb ? o.emb(u, vv) : null;
      side[s].push(this.vert(Q.x, Q.y, Q.z, c, kind, { wear: typeof o.wear === 'function' ? o.wear(u, vv) : o.wear, ex: e ? e[0] : kind === 5 || kind === 7 ? u * (o.width || 0.3) : 0, ey: e ? e[1] : vv * 4, pat: e ? e[2] : 0, glow: e ? e[3] : typeof o.glow === 'function' ? o.glow(u, vv) : o.glow }, sh.weights(uu, vv, w).map(([p, q]) => [sh.start + p, q])));
    }
    const W = nu + 1, a = side[0], b = side[1], F = (p, q, r, s) => (o.flip ? this.idx.push(p, r, q, q, r, s) : this.idx.push(p, q, r, q, s, r));
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const k = j * W + i; F(a[k + 1], a[k], a[k + W + 1], a[k + W]); if (!o.single) F(b[k], b[k + 1], b[k + W], b[k + W + 1]); }
    if (!o.single) { for (let i = 0; i < nu; i++) { const k = nv * W + i; F(a[k + 1], a[k], b[k + 1], b[k]); if (v0 > 0) F(a[i], a[i + 1], b[i], b[i + 1]); } if (!closed) for (let j = 0; j < nv; j++) { const k = j * W; F(a[k], b[k], a[k + W], b[k + W]); F(b[k + nu], a[k + nu], b[k + nu + W], a[k + nu + W]); } }
    return this.end();
  }
  // A pointed lock: fur, feather, leaf or shard of hair. bend is added at the tip.
  tuft(p, dir, len, width, { bend = [0, -0.3, 0], sides = 4, segs = 3, flat = 0.45, up = [0, 0, 1], kind = 'fur', root = kind === 'hair' ? 0.4 : 0.75, ...o }) { if (this.detail < 0.6) { if (this.skip++ % 3) return null; width *= 2; segs = 2; sides = 4; } const d = v(dir).normalize(), rings = []; for (let i = 0; i <= segs; i++) { const t = i / segs, q = t * t; rings.push({ p: [p[0] + (d.x * t + bend[0] * q) * len, p[1] + (d.y * t + bend[1] * q) * len, p[2] + (d.z * t + bend[2] * q) * len], w: width * (t < 0.35 ? root + t * (1 - root) / 0.35 : 1.0 * (1 - (t - 0.35) / 0.65) ** 0.8) + 0.0006, h: width * flat * (1 - t * 0.9) + 0.0006 }); } return this.loft(rings, { sides, up, kind, capStart: false, capEnd: false, seed: this.rand() * 9, ...o }); }
  // A lock that lies along the skull and lifts off toward its tip. flow: the way the hair is combed.
  lock(skull, t, a, { flow, len, width, lift = 0.3, bend = [0, -0.3, -0.2], out = 0.006, ...o }) { const p = skull(t, a, out), n = [Math.sin(a) * 0.9, (t - 0.55) * 1.8, Math.cos(a) * 0.9], l = Math.hypot(...n), d = (n[0] * flow[0] + n[1] * flow[1] + n[2] * flow[2]) / (l * l), dir = [0, 1, 2].map((i) => flow[i] - n[i] * d * 0.9 + n[i] / l * lift); return this.tuft(p, dir, len, width, { up: n, bend, kind: 'hair', sides: 5, segs: 4, flat: 0.34, ...o }); }
  // A piece that floats free of the skeleton: rods, shards. It gets its own bone, moved by the class's animate().
  prop(rest) { if (this.off) return () => [[0, 1]]; const i = this.bones++; (this.props ||= []).push({ bone: i, rest: v(rest) }); return () => [[i, 1]]; }
  // A flat-shaded solid from points and faces.
  solid(points, faces, o) { if (this.off) return null; this.begin(false); const kind = KIND[o.kind || 'crystal'], mid = new THREE.Vector3(); for (const p of points) mid.add(T.set(...p)); mid.divideScalar(points.length); for (let f of faces) {
    if (!o.open) { const [a, b, c] = f.map((k) => v(points[k])); if (b.clone().sub(a).cross(c.clone().sub(a)).dot(a.clone().sub(mid)) < 0) f = [...f].reverse(); } for (let i = 1; i < f.length - 1; i++) { const at = [f[0], f[i], f[i + 1]].map((k) => { const p = points[k], c = typeof o.color === 'function' ? o.color(p) : o.color || white; return this.vert(p[0], p[1], p[2], c, kind, { glow: typeof o.glow === 'function' ? o.glow(p) : o.glow, wear: o.wear }, o.skin(0, 0, p)); }); this.idx.push(...at); } } return this.end(); }
  // A long gem or blade splinter: pointed at both ends, six facets, the widest place at `mid`.
  shard(a, b, w, t, o) { if (this.detail < 0.6 && w < 0.03) return null; const A = v(a), D = v(b).sub(A), L = D.length(), d = D.clone().normalize(), up = o.up ? v(o.up) : new THREE.Vector3(0, 0, 1), r = new THREE.Vector3().crossVectors(d, up).normalize(), n = new THREE.Vector3().crossVectors(r, d), at = (k, x, y) => A.clone().addScaledVector(d, L * k).addScaledVector(r, x * w).addScaledVector(n, y * t).toArray(), m = o.mid ?? 0.35, pts = [a, at(m, 1, 0), at(m * 0.8, 0.3, 1), at(m * 1.15, -0.8, 0.25), at(m * 0.9, -0.55, -0.7), at(m * 1.1, 0.4, -1), b]; return this.solid(pts, [[0, 2, 1], [0, 3, 2], [0, 4, 3], [0, 5, 4], [0, 1, 5], [6, 1, 2], [6, 2, 3], [6, 3, 4], [6, 4, 5], [6, 5, 1]], o); }

  finish({ occlude = true } = {}) {
    const n = this.pos.length / 3, nor = new Float32Array(n * 3), pos = this.pos, idx = this.idx, a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3();
    for (let i = 0; i < idx.length; i += 3) { const [p, q, r] = [idx[i] * 3, idx[i + 1] * 3, idx[i + 2] * 3]; a.set(pos[q] - pos[p], pos[q + 1] - pos[p + 1], pos[q + 2] - pos[p + 2]); b.set(pos[r] - pos[p], pos[r + 1] - pos[p + 1], pos[r + 2] - pos[p + 2]); c.crossVectors(a, b); for (const k of [p, q, r]) { nor[k] += c.x; nor[k + 1] += c.y; nor[k + 2] += c.z; } }
    for (const p of this.parts) { if (!p.smooth) continue; const map = new Map(); for (let i = p.v; i < p.v1; i++) { const k = Math.round(pos[i * 3] * 5000) + '_' + Math.round(pos[i * 3 + 1] * 5000) + '_' + Math.round(pos[i * 3 + 2] * 5000), l = map.get(k); if (l) l.push(i); else map.set(k, [i]); } for (const l of map.values()) if (l.length > 1) { let x = 0, y = 0, z = 0; for (const i of l) { x += nor[i * 3]; y += nor[i * 3 + 1]; z += nor[i * 3 + 2]; } if (x * x + y * y + z * z < 1e-16) continue; for (const i of l) { nor[i * 3] = x; nor[i * 3 + 1] = y; nor[i * 3 + 2] = z; } } }
    for (let i = 0; i < n; i++) { const k = i * 3, l = Math.hypot(nor[k], nor[k + 1], nor[k + 2]) || 1; nor[k] /= l; nor[k + 1] /= l; nor[k + 2] /= l; }
    if (occlude) { this.occlude(nor); for (let i = 0; i < n; i++) this.surf[i * 4] += 0.4 * step(0.6, 0.03, pos[i * 3 + 1]); } // mud, thickest at the soles and hems
    const g = new THREE.BufferGeometry(), put = (name, arr, size) => g.setAttribute(name, new THREE.Float32BufferAttribute(arr, size)); put('position', pos, 3); put('normal', nor, 3); put('color', this.col, 3); put('aSurf', this.surf, 4); put('aEmb', this.emb, 3); g.setAttribute('skinIndex', new THREE.Uint16BufferAttribute(this.si, 4)); put('skinWeight', this.sw, 4); g.setIndex(n > 65535 ? new THREE.Uint32BufferAttribute(idx, 1) : new THREE.Uint16BufferAttribute(idx, 1)); return g;
  }
  // Soft contact shadow baked into every point: walks outward through a coarse grid of the finished shape.
  occlude(nor) {
    const pos = this.pos, S = 1 / 0.026, D = 128, grid = new Uint8Array(D * D * D), at = (x, y, z) => { const i = (x * S + 64) | 0, j = (y * S + 8) | 0, k = (z * S + 64) | 0; return i < 0 || j < 0 || k < 0 || i >= D || j >= D || k >= D ? -1 : (j * D + k) * D + i; };
    for (let i = 0; i < this.idx.length; i += 3) { const p = this.idx[i] * 3, q = this.idx[i + 1] * 3, r = this.idx[i + 2] * 3; for (const [a, b, c] of [[1, 0, 0], [0, 1, 0], [0, 0, 1], [0.34, 0.33, 0.33], [0.5, 0.5, 0], [0, 0.5, 0.5], [0.5, 0, 0.5]]) { const g = at(pos[p] * a + pos[q] * b + pos[r] * c, pos[p + 1] * a + pos[q + 1] * b + pos[r + 1] * c, pos[p + 2] * a + pos[q + 2] * b + pos[r + 2] * c); if (g >= 0) grid[g] = 1; } }
    const dirs = []; for (let i = 0; i < 14; i++) { const y = 1 - (i + 0.5) / 7, r = Math.sqrt(1 - y * y), a = i * 2.39996; dirs.push([Math.cos(a) * r, y, Math.sin(a) * r]); }
    for (let i = 0; i < pos.length / 3; i++) { const k = i * 3; let hit = 0, all = 0; for (const [x, y, z] of dirs) { const d = x * nor[k] + y * nor[k + 1] + z * nor[k + 2]; if (d < 0.25) continue; const w = d * (0.7 + 0.3 * Math.max(0, y)); all += w; for (let s = 2; s < 8; s++) { const l = 0.027 * s, g = at(pos[k] + nor[k] * 0.022 + x * l, pos[k + 1] + nor[k + 1] * 0.022 + y * l, pos[k + 2] + nor[k + 2] * 0.022 + z * l); if (g >= 0 && grid[g]) { hit += w * (1 - (s - 2) / 8); break; } } } const soft = this.surf[i * 4] === 5 || this.surf[i * 4] === 7; this.surf[i * 4 + 1] = Math.max(soft ? 0.55 : 0.28, 1 - (soft ? 0.6 : 0.95) * hit / (all || 1)); }
  }
}
