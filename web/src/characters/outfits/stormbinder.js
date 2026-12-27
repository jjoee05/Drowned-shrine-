// Stormbinder: tall, a long torn slate coat lined with ochre, and a slow halo of iron rods behind the shoulders.
import { GLOW, PALETTE as C } from '../../core/art.js';
import { B } from '../rig.js';
import { lerp, sat, shade, step } from '../sculpt.js';
const P = Math.PI, sin = Math.sin, cos = Math.cos;
export const proportions = { height: 1.88, shoulder: 0.182, hip: 0.09, arm: 1.03, leg: 1.035 };
const coat = shade(C.cloth, { l: -0.06, s: -0.16, wash: C.stoneDark, by: 0.35 }), coatDark = shade(coat, { l: -0.05 }), ochre = shade(C.gold, { l: -0.2, s: -0.26, wash: C.earth, by: 0.35 }), iron = shade(C.stoneDark, { l: 0.02 }), hide = shade(C.bark, { l: 0.03 }), ash = shade(C.bone, { l: -0.06, wash: C.moon, by: 0.25 }), skin = shade(C.earth, { l: 0.09, s: -0.08, h: -0.012, wash: C.bone, by: 0.3 });

export function build({ S, J, K, cloth, tier }) {
  const { k, up } = K, y0 = up(1.07), hem = tier > 1 ? 0.27 : 0.33;
  for (const n of ['L', 'R']) {
    S.at('legs'); K.leg(n, { color: shade(C.stoneDark, { l: -0.09, wash: C.cloth, by: 0.3 }), girth: 1.02, bootColor: hide, boot: 0.4, cuff: 0.02, wrap: { at: [[0.31, 0.2], [0.24, -0.15], [0.16, 0.12]], color: shade(C.bark, { l: -0.03 }), h: 0.02 } });
    S.at('chest'); K.sleeve(n, { color: coat, ease: 0.017, wear: (t) => (t > 0.94 ? 0.5 : 0.05), to: 0.9, rows: 22, shape: (t, a) => 1 + 0.05 * sin(t * 46 + cos(a) * 2.4) * Math.exp(-(((t - 0.62) / 0.14) ** 2)) + 0.03 * sin(a * 2 + t * 12) });
    S.at('arms'); K.sleeve(n, { from: 0.7, to: 0.93, ease: 0.022, rows: 6, color: ochre, wear: 0.3, pat: 1, unit: 0.09, extra: (q) => (0.94 - q) * 0.1, sides: 16 }); // turned-back cuff
    K.sleeve(n, { from: 0.9, to: 1.03, ease: 0.008, rows: 5, color: hide, kind: 'leather', wear: 0.3 }); K.hand(n, { color: hide, size: 1.05, loose: n === 'L' });
    for (const q of [0.955, 0.995]) K.sleeve(n, { from: q, to: q + 0.018, ease: 0.0145, rows: 2, color: C.moon, kind: 'metal', glow: GLOW.seam * 0.55, sides: 14 });
  }
  S.at('chest'); const emb = (r, y) => (t, a, p) => (p.z < 0 ? [-p.x / r, (p.y - y) / r, 2] : [0, 9, 2]);
  K.torso({ from: 1.0, to: 1.48, color: (t, a, p) => (p.z > 0 && Math.abs(p.x) < 0.022 * k ? coatDark : coat), ease: 0.014, emb: emb(0.115 * k, up(1.285)), wear: 0.05 });
  K.torso({ from: 0.985, to: 1.07, color: coatDark, ease: 0.008 });
  // Collar: high at the back, open at the throat, ochre inside.
  for (const inn of [0, 1]) S.loft([[1.452, 0.082, 0.073, -0.016], [1.49, 0.077, 0.074, -0.02], [1.53, 0.086, 0.086, -0.026], [1.572, 0.1, 0.1, -0.032], [1.585, 0.101, 0.101, -0.033]].map(([h, w, d, z]) => ({ p: [0, up(h), z * k], w: (w - inn * 0.007) * k, h: (d - inn * 0.007) * k, dir: [0, 1, 0] })), { sides: 26, from: inn ? 2 * P - 0.55 : 0.55, to: inn ? 0.55 : 2 * P - 0.55, color: inn ? ochre : coat, wear: (t) => (t > 0.9 ? 0.7 : 0.05), skin: (t) => [[B.chest, 1 - 0.45 * t], [B.neck, 0.45 * t]], move: (p, t, a) => { const f = (1 + cos(a)) / 2; p.y -= t * f * 0.06 * k; p.z += t * f * 0.012; } });
  // Two coat halves with a vent at the back.
  const rest = (s) => (u, v) => { const a = s > 0 ? lerp(0.2, P + 0.12, u) : lerp(P - 0.12, 2 * P - 0.2, u), w = v ** 0.85, back = (1 - cos(a)) / 2, rx = lerp(0.152, 0.27, w) * k, rz = lerp(0.112, 0.25, w) * k; return [sin(a) * rx + s * back * v * 0.02, lerp(y0, up(hem), v), cos(a) * rz - 0.004 - back * v * 0.05 - (s > 0 ? 0 : 0.006)]; };
  for (const s of [1, -1]) {
    const sh = cloth({ name: 'coat', cols: 8, rows: 8, pins: 1, rest: rest(s), lean: 1, wind: 1, bones: (u, v) => { const front = Math.abs((s > 0 ? u : 1 - u) - 0) < 0.4 ? 1 : 0.4, th = 0.28 * front * step(0, 0.35, v); return [[B.hips, 1 - th], [s > 0 ? B.thighL : B.thighR, th]]; }, hits: [['hips', 'spine', 0.142, 0.135], ['thighL', 'shinL', 0.108, 0.088], ['shinL', 'footL', 0.098, 0.088], ['thighR', 'shinR', 0.108, 0.088], ['shinR', 'footR', 0.098, 0.088]] });
    const r = S.rand, notch = Array.from({ length: 34 }, () => r()), cut = (u) => { const x = u * 32, i = Math.floor(x), f = x - i, a = notch[i], b = notch[i + 1] ?? a; return 1 - 0.05 * (a + (b - a) * f) - (a > 0.8 ? 0.13 * (1 - Math.abs(f - 0.5) * 2) : 0) - 0.05 * (0.5 + 0.5 * sin(u * 7 + s)); };
    const fold = (u, v) => 0.017 * k * step(0, 0.5, v) * sin(u * 26 + s) + 0.006 * sin(u * 61 + v * 5) * v;
    S.panel(sh, { nu: 46, nv: 13, hem: cut, fold, thick: 0.013, color: (u, v) => (v > 0.93 ? shade(coat, { l: -0.02, wash: C.earth, by: 0.25 }) : coat), lining: ochre, wear: (u, v) => step(0.82, 1.0, v / cut(u)) * 0.95 + (u < 0.02 || u > 0.98 ? 0.35 : 0) });
    S.panel(sh, { nu: 46, nv: 2, v: [0.8, 0.875], track: true, single: true, hem: cut, fold, lift: 0.003, color: coatDark, emb: (u, v) => [u * 15, ((v / cut(u)) - 0.8375) / 0.0375, 1] });
  }
  // Belts, buckle, pouches and a hanging coil of wire.
  K.belt = (o) => S.belt({ skin: (t, a, p) => K.trunk(p.y), kind: 'leather', color: hide, wear: 0.35, ...o });
  K.belt({ y: up(1.06), cz: 0.001, rx: 0.156 * k, rz: 0.117 * k, h: 0.046, t: 0.009 }); K.belt({ y: up(1.02), rx: 0.172 * k, rz: 0.13 * k, h: 0.03, t: 0.008, tiltX: 0.28, color: shade(C.bark, { l: 0.06 }) });
  const box = (c, s, o) => { const [x, y, z] = c, [w, h, d] = s; S.loft([[-1, 0.86], [-0.86, 1], [0.86, 1], [1, 0.86]].map(([t, q]) => ({ p: [x, y + t * h, z], w: w * q, h: d * q })), { sides: 16, sq: 0.45, skin: (t, a, p) => K.trunk(p.y), kind: 'leather', wear: 0.4, ...o }); };
  box([0, up(1.06), 0.128 * k], [0.027, 0.026, 0.006], { kind: 'metal', color: C.brass }); box([0.155 * k, up(1.0), -0.045], [0.022, 0.042, 0.036], { color: hide }); box([0.155 * k, up(1.038), -0.045], [0.025, 0.013, 0.039], { color: shade(hide, { l: 0.03 }) }); box([-0.1 * k, up(1.02), -0.125 * k], [0.04, 0.034, 0.02], { color: hide });
  // Harness across the back that holds the halo.
  S.at('back'); for (const s of [1, -1]) S.tube([[s * 0.1, 1.45, 0.05], [s * 0.115, 1.475, -0.02], [s * 0.105, 1.43, -0.115], [s * 0.058, 1.34, -0.147], [0, 1.26, -0.148]].map(([x, y, z]) => [x * k, up(y), z * k]), 0.014 * k, { flat: 0.5, up: [0, 0.3, -1], sides: 8, color: hide, kind: 'leather', wear: 0.35, skin: (t, a, p) => K.yoke(p, 0.3) });
  // Layered shoulder guards; the left is heavier.
  S.at('shoulders'); for (const [s, count] of [[1, 3], [-1, tier > 1 ? 3 : 2]]) for (let i = 0; i < count; i++) { const n = s > 0 ? 'L' : 'R', q = 0.0 + i * 0.085; K.sleeve(n, { from: q - 0.1, to: q + 0.06, ease: 0.026 + (count - i) * 0.003, rows: 5, sides: 18, color: i % 2 ? shade(iron, { l: 0.03 }) : iron, kind: 'metal', wear: (t) => (t > 0.7 ? 0.8 : 0.1), extra: (e) => (e - q + 0.1) * 0.05 }); }
  // Piping down the coat fronts, two rows of buttons, a bandolier with charged vials, and a rolled scarf.
  S.at('chest'); for (const s of [1, -1]) { S.tube(Array.from({ length: 12 }, (_, i) => { const h = lerp(1.455, 1.085, i / 11), x = (0.05 + 0.012 * sin(i * 0.3)) * k, q = K.trunkRing(h, 0.0145), e = Math.min(0.98, Math.abs(x) / q.w); return [s * x, up(h), q.p[2] + q.h * (1 - e ** (2 / 0.92)) ** 0.46]; }), 0.0065 * k, { sides: 6, fine: true, color: ochre, skin: (t, a, p) => K.yoke(p, 0.35) }); for (let i = 0; i < 5; i++) { const y = up(1.375 - i * 0.062), z = [0.124, 0.139, 0.138, 0.129, 0.121][i] * k; S.loft([[-0.004, 0.009], [0.004, 0.0105], [0.008, 0.007], [0.0095, 0.001]].map(([o, w]) => ({ p: [s * 0.074 * k, y, z + o - 0.008], w, h: w })), { sides: 9, up: [0, 1, 0], color: C.brass, kind: 'metal', wear: 0.5, skin: (t, a, p) => K.yoke(p, 0.35) }); } }
  S.tube([[0.13, 1.455, 0.02], [0.115, 1.41, 0.1], [0.07, 1.33, 0.143], [0.01, 1.25, 0.15], [-0.07, 1.16, 0.137], [-0.13, 1.09, 0.09]].map(([x, y, z]) => [x * k, up(y), z * k]), 0.017 * k, { flat: 0.4, up: [0.2, 0.2, 1], sides: 8, color: hide, kind: 'leather', wear: 0.4, skin: (t, a, p) => K.yoke(p, 0.3) });
  for (let i = 0; i < 3; i++) { const x = (0.055 - i * 0.045) * k, y = up(1.318 - i * 0.055), z = (0.148 - i * 0.002) * k, c = (o, w) => ({ p: [x + o * 0.35, y + o, z + 0.012], w, h: w }), sk = (t, a, p) => K.trunk(p.y); S.loft([c(-0.03, 0.002), c(-0.027, 0.0085), c(0.012, 0.0085), c(0.016, 0.006)], { sides: 8, color: C.moon, glow: 0.75, skin: sk }); S.loft([c(0.014, 0.008), c(0.016, 0.0105), c(0.028, 0.0105), c(0.031, 0.004)], { sides: 8, color: C.brass, kind: 'metal', wear: 0.4, skin: sk }); }
  S.at('shoulders'); for (const [h, w, d, t] of [[1.482, 0.07, 0.068, 0.017], [1.508, 0.062, 0.063, 0.015]]) S.loft(Array.from({ length: 21 }, (_, i) => { const a = i / 20 * 2 * P, q = 1 + 0.16 * sin(i * 2.3 + h * 40); return { p: [sin(a) * w * k, up(h) + 0.006 * sin(a * 2 + h * 30) - 0.012 * cos(a), (cos(a) * d - 0.008) * k], w: t * q, h: t * q * 0.85, up: [0, 1, 0] }; }), { sides: 8, color: shade(ochre, { l: 0.02 }), wear: 0.12, skin: () => [[B.chest, 0.5], [B.neck, 0.5]] });
  S.at('head'); head(S, K, k);
  // Halo rods: iron, two brass collars, one live ring each.
  S.at('back'); const R = [6, 8, 8, 10][tier - 1], cy = up(1.36), cz = -0.27 * k;
  for (let i = 0; i < R; i++) { const long = i % 2 ? 0.3 : 0.4, skinR = S.prop([0, cy + 0.42, cz]), y = cy + 0.42;
    const c = (a, r) => ({ p: [0, y + a, cz], w: r, h: r }); S.loft([c(-long / 2, 0.004), c(-long / 2 + 0.03, 0.0125), c(0, 0.0145), c(long / 2 - 0.09, 0.0125), c(long / 2 - 0.075, 0.021), c(long / 2 - 0.05, 0.017), c(long / 2, 0.001)], { sides: 7, color: iron, kind: 'metal', wear: 0.55, skin: skinR });
    for (const a of [-0.06, 0.03]) S.loft([c(a - 0.011, 0.014), c(a - 0.009, 0.022), c(a + 0.009, 0.022), c(a + 0.011, 0.014)], { sides: 9, color: C.brass, kind: 'metal', wear: 0.5, skin: skinR }); S.loft([c(-0.032, 0.012), c(-0.028, 0.019), c(-0.004, 0.019), c(0, 0.012)], { sides: 9, color: C.moon, glow: GLOW.seam, skin: skinR }); }
  // The broken ring they ride on.
  const ring = S.prop([0, cy, cz]); for (const [a0, a1] of [[0.25, 1.7], [2.1, 3.0], [3.35, 5.1], [5.5, 6.1]]) { const n = Math.ceil((a1 - a0) * 6); S.loft(Array.from({ length: n + 1 }, (_, i) => { const a = lerp(a0, a1, i / n), q = i === 0 || i === n ? 0.35 : 1; return { p: [sin(a) * 0.3 * k, cy + cos(a) * 0.3 * k, cz], w: 0.0095 * q, h: 0.013 * q }; }), { sides: 6, sq: 0.7, color: iron, kind: 'metal', wear: 0.6, skin: ring }); }
  if (tier > 2) for (const [a0, a1] of [[0.6, 2.4], [2.9, 4.3], [4.7, 6.5]]) S.loft(Array.from({ length: 10 }, (_, i) => { const a = lerp(a0, a1, i / 9), q = i % 9 ? 1 : 0.3; return { p: [sin(a) * 0.36 * k, cy + cos(a) * 0.36 * k, cz - 0.01], w: 0.0065 * q, h: 0.0065 * q }; }), { sides: 5, color: C.moon, glow: GLOW.seam * 0.8, skin: ring, keep: true }); // the ring comes alive
  S.at('base'); return { weapon: spear };
}
// The ring drifts, then spins up and opens when power runs through it.
export function animator({ J, props, up }) {
  const S = new Float64Array(2); const R = props.length - 1, k = J.k;
  return (m, dt) => { const chest = m.rig.quat[B.chest], c = m.rig.pos[B.chest]; S[1] += (Math.max(m.power, m.speed > 5 ? 0.12 : 0) - S[1]) * Math.min(1, dt * 9); S[0] += dt * (0.22 + S[1] * 5);
    for (let i = 0; i < R; i++) { const a = S[0] + i / R * P * 2, bob = sin(m.time * 1.3 + i * 1.9) * 0.012, r = 0.43 * k + S[1] * 0.13 + bob; m.vec.set(sin(a) * r, up(1.36) - J.chest.y + cos(a) * r, -0.25 * k - S[1] * 0.05 - bob).applyQuaternion(chest).add(c); m.euler.set(0.14 + S[1] * 0.25, 0, -a, 'ZXY'); m.quat.setFromEuler(m.euler).premultiply(chest); m.setProp(props[i], m.vec, m.quat, 1); }
    m.vec.set(0, up(1.36) - J.chest.y, -0.25 * k - S[1] * 0.08).applyQuaternion(chest).add(c); m.euler.set(0.05 * sin(m.time * 0.7), 0, S[0] * 0.7, 'XYZ'); m.quat.setFromEuler(m.euler).premultiply(chest); m.setProp(props[R], m.vec, m.quat, 1 + S[1] * 0.2); };
}
function head(S, K, k) {
  const { skull, headSkin, hy, HH } = K; K.head({ color: skin, fine: true });
  // A dark ceramic blindfold with one live line.
  const band = (t0, t1, grow, a0, a1, o) => { const rings = []; for (let i = 0; i <= 5; i++) rings.push({ p: [0, hy + lerp(t0, t1, i / 5) * HH, 0], w: 1, h: 1, dir: [0, 1, 0] }); S.loft(rings, { sides: 34, from: a0, to: a1, skin: headSkin, move: (p, t, a) => { const e = t < 0.05 || t > 0.95 ? -0.006 : 0, nose = Math.exp(-((sin(a) / 0.22) ** 2)) * Math.max(0, cos(a)), [x, y, z] = skull(lerp(t0, t1, t) - 0.045 * nose * (t < 0.5 ? 1 - t * 2 : 0), a, grow + e + nose * 0.012); p.set(-x, y, z); }, ...o }); };
  band(0.465, 0.635, 0.009, 0, 2 * P, { color: shade(C.ceramic, { l: 0.01 }), kind: 'leather', wear: 0.25 }); band(0.515, 0.545, 0.0125, -1.15, 1.15, { color: C.moon, glow: GLOW.seam * 1.15 });
  // Swept hair: a cap, then locks blown back, then the tail.
  band(0.56, 0.995, 0.007, 0, 2 * P, { color: shade(ash, { l: -0.1 }), kind: 'hair', strand: 0.5 }); band(0.24, 0.6, 0.006, 1.75, 2 * P - 1.75, { color: shade(ash, { l: -0.12 }), kind: 'hair', strand: 0.3 });
  const r = S.rand, comb = (t, a, o) => S.lock(skull, t, a, { flow: [sin(a) * 0.25, 0.32, -1], width: (0.026 + r() * 0.009) * k, color: shade(ash, { l: (r() - 0.6) * 0.1 }), skin: headSkin, ...o });
  for (let i = 0; i < 9; i++) comb(0.68 + 0.05 * (i % 2), (i - 4) * 0.27, { len: (0.15 + r() * 0.05) * k, lift: 0.26, bend: [0, -0.3, -0.35] }); // lifted off the brow
  for (let i = 0; i < 30; i++) { const a = (i * 2.39996) % (2 * P), back = cos(a) < 0; comb((back ? 0.5 : 0.76) + (back ? 0.46 : 0.2) * ((i * 0.618) % 1), a, { len: (0.14 + r() * 0.08) * k, lift: 0.1 + r() * 0.16, bend: [sin(a) * 0.1, -0.2 - r() * 0.25, -0.25] }); }
  for (let i = 0; i < 12; i++) comb(0.26 + 0.2 * (i % 3) / 2, P + (i / 11 - 0.5) * 2.5, { flow: [0, -0.8, -0.5], len: (0.09 + r() * 0.04) * k, lift: 0.16, bend: [0, 0.15, -0.2] });
  for (const s of [1, -1]) comb(0.6, s * 1.05, { flow: [s * 0.1, -1, 0.1], len: 0.15 * k, lift: 0.12, width: 0.017 * k, bend: [0, -0.2, -0.3] });
}
// The rod-spear. Built upright: y is the shaft, the grip is at 0.
function spear(W, tier) {
  const skin = () => [[0, 1]], c = (y, r) => ({ p: [0, y, 0], w: r, h: r }), hot = GLOW.seam;
  W.loft([c(-0.82, 0.004), c(-0.8, 0.014), c(-0.72, 0.021), c(-0.7, 0.0155), c(-0.2, 0.0165), c(0.6, 0.0155), c(1.0, 0.0145)], { sides: 10, skin, color: iron, kind: 'metal', wear: 0.4 });
  for (const [a, b] of [[-0.14, 0.14], [0.32, 0.54]]) W.loft(Array.from({ length: 15 }, (_, i) => c(lerp(a, b, i / 14), 0.0195 + 0.0022 * (i % 2))), { sides: 10, skin, color: hide, kind: 'leather', wear: 0.4 });
  for (const y of [-0.68, 0.2, 0.6, 0.98]) W.loft([c(y - 0.014, 0.015), c(y - 0.011, 0.026), c(y + 0.011, 0.026), c(y + 0.014, 0.015)], { sides: 12, skin, color: C.brass, kind: 'metal', wear: 0.6 });
  // Head: a long leaf blade between two curved prongs, with a live core.
  W.solid([[0, 1.0, 0], [0.036, 1.1, 0], [0, 1.12, 0.011], [-0.036, 1.1, 0], [0, 1.12, -0.011], [0, 1.46, 0]], [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 1], [5, 1, 2], [5, 2, 3], [5, 3, 4], [5, 4, 1]], { skin, color: shade(C.stone, { l: 0.04 }), kind: 'metal', wear: 0.6 });
  for (const s of [1, -1]) { W.tube([[s * 0.012, 0.98, 0], [s * 0.066, 1.03, 0], [s * 0.088, 1.11, 0], [s * 0.074, 1.2, 0], [s * 0.056, 1.27, 0]], (t) => 0.012 * (1 - t * 0.85) + 0.002, { skin, color: iron, kind: 'metal', wear: 0.5, sides: 8 }); W.tube([[s * 0.05, 1.05, 0.006], [s * 0.074, 1.11, 0.006], [s * 0.066, 1.18, 0.006]], 0.008, { skin, color: C.moon, glow: hot, sides: 6 }); }
  W.loft([c(0.74, 0.0155), c(0.75, 0.019), c(0.86, 0.019), c(0.87, 0.0155)], { sides: 10, skin, color: C.moon, glow: hot }); if (tier > 1) for (const y of [0.66, 0.92]) W.loft([c(y - 0.01, 0.0155), c(y - 0.008, 0.02), c(y + 0.008, 0.02), c(y + 0.01, 0.0155)], { sides: 10, skin, color: C.moon, glow: hot });
  return { tip: 1.42 };
}
