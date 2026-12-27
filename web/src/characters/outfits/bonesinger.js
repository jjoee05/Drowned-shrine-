// Bonesinger: broad, a stag's skull and antlers, a wolf-fur mantle over a long moss-green cloak, bones that click as they walk.
import { GLOW, PALETTE as C } from '../../core/art.js';
import { B } from '../rig.js';
import { lerp, shade, step } from '../sculpt.js';
const P = Math.PI, sin = Math.sin, cos = Math.cos;
export const proportions = { height: 1.84, shoulder: 0.208, hip: 0.1, arm: 1.02, leg: 0.985 };
const cloak = shade(C.leaf, { l: -0.1, s: -0.2, wash: C.stoneDark, by: 0.3 }), lining = shade(C.earth, { l: -0.05, s: -0.05 }), tunic = shade(C.earth, { l: 0.05, s: -0.12, wash: C.stone, by: 0.15 }), hide = shade(C.bark, { l: 0.0 }), fur = shade(C.bark, { l: 0.07, wash: C.stone, by: 0.18 }), bone = shade(C.bone, { l: -0.1, s: -0.06 }), skin = shade(C.earth, { l: 0.03, s: -0.05, h: -0.012, wash: C.bone, by: 0.12 }), beard = shade(C.stone, { l: 0.0, s: -0.02, wash: C.earth, by: 0.25 });

export function build({ S, J, K, cloth, tier }) {
  const { k, up } = K, r = S.rand;
  for (const n of ['L', 'R']) {
    const s = n === 'L' ? 1 : -1;
    K.leg(n, { color: shade(C.bark, { l: 0.02, wash: C.earth, by: 0.4 }), girth: 1.2, bootColor: hide, boot: 0.36, cuff: 0.012, wrap: { at: [[0.3, 0.15], [0.25, -0.18], [0.2, 0.16], [0.15, -0.12]], color: shade(C.bone, { l: -0.24, s: -0.06 }), kind: 'cloth', h: 0.02 } });
    for (let i = 0; i < 11; i++) { const a = i / 11 * P * 2, f = J['shin' + n], c = 0.068 * k; S.tuft([f.x + sin(a) * c, f.y * 0.76, f.z - 0.014 + cos(a) * c], [sin(a) * 0.5, -1, cos(a) * 0.5], 0.085, 0.03, { color: shade(fur, { l: (r() - 0.5) * 0.05 }), skin: () => [[B['shin' + n], 1]], up: [sin(a), 0, cos(a)], segs: 2 }); }
    K.sleeve(n, { color: (t) => (t < 0.3 ? fur : tunic), ease: 0.02, girth: 1.12, to: 0.78, rows: 18, wear: 0.06, shape: (t, a) => 1 + 0.045 * sin(t * 40 + cos(a) * 3) * step(0.3, 0.8, t) }); K.sleeve(n, { from: 0.56, to: 0.97, ease: 0.017, girth: 1.08, rows: 8, color: hide, kind: 'leather', wear: 0.4 }); K.hand(n, { color: skin, kind: 'skin', size: 1.14, loose: n === 'L' });
    // Pelt over the shoulder and upper arm. It rides on the arm, so a raised arm stays furred.
    for (const [q, count, len] of [[0.2, 9, 0.12], [0.1, 9, 0.12], [0.0, 7, 0.11]]) for (let i = 0; i < count; i++) { const a = ((i + (r() - 0.5) * 0.5) / (count - 1) - 0.5) * 3.7, p = K.armAt(n, K.armLength * q), c = cos(a) * Math.SQRT1_2, o = [s * c, c, sin(a)], rad = 0.076 * k; S.tuft([p.x + o[0] * rad, p.y + o[1] * rad, p.z + o[2] * rad], [s * 0.72 + o[0] * 0.3, -0.72 + o[1] * 0.3, o[2] * 0.4], (len + r() * 0.04) * k, 0.03 * k, { color: shade(fur, { l: (r() - 0.45) * 0.09 }), skin: () => [[B['arm' + n], q > 0.05 ? 1 : 0.7], [B['clav' + n], q > 0.05 ? 0 : 0.3]], up: o, bend: [0, -0.25, 0], segs: 2, sides: 4, flat: 0.6 }); }
    // Forearm guards: split long bones bound with cord.
    for (let i = 0; i < 4; i++) { const a = -0.9 + i * 0.6, p = K.armAt(n, K.armLength * 0.6), q = K.armAt(n, K.armLength * 0.93), o = 0.062 * k, dx = s * cos(a) * 0.7, dy = cos(a) * 0.7, dz = sin(a), m = (e, w) => [e.x + dx * o * w, e.y + dy * o * w, e.z + dz * o * w]; S.tube([m(p, 1.04), m(p.clone().lerp(q, 0.12), 1.08), m(p.clone().lerp(q, 0.5), 0.98), m(p.clone().lerp(q, 0.9), 0.86), m(q, 0.8)], (t) => 0.0125 + 0.0055 * Math.abs(t * 2 - 1) ** 3, { sides: 7, color: bone, kind: 'bone', skin: () => [[B['fore' + n], 1]] }); }
    for (const q of [0.66, 0.86]) K.sleeve(n, { from: q, to: q + 0.03, ease: 0.034, rows: 2, sides: 16, color: shade(C.bark, { l: 0.05 }), kind: 'leather' });
  }
  K.torso({ from: 0.9, to: 1.47, girth: 1.14, ease: 0.016, color: tunic, wear: 0.06, shape: (t, a) => 1 + 0.012 * sin(a * 9 + t * 5) });
  // Tunic skirt, front and back.
  const srest = (u, v) => { const a = u * P * 2, w = v ** 0.9; return [sin(a) * lerp(0.182, 0.27, w) * k, lerp(up(1.04), up(0.56), v), cos(a) * lerp(0.14, 0.245, w) * k]; };
  const legs = [['thighL', 'shinL', 0.126, 0.092], ['shinL', 'footL', 0.085, 0.07], ['thighR', 'shinR', 0.126, 0.092], ['shinR', 'footR', 0.095, 0.085], ['footL', 'toeL', 0.085, 0.07], ['footR', 'toeR', 0.085, 0.07]];
  const skirt = cloth({ cols: 14, rows: 5, closed: true, pins: 1, rest: srest, shell: true, carry: 0.8, shape: [80, 20], drag: 2, wind: 0.5, bones: (u, v) => { const f = 0.45 * v, l = 0.5 + 0.5 * sin(u * P * 2); return [[B.hips, 1 - f], [B.thighL, f * l], [B.thighR, f * (1 - l)]]; }, hits: legs });
  const sf = (u, v) => 0.012 * step(0, 0.5, v) * sin(u * P * 2 * 13), sh = (u) => 0.95 + 0.05 * sin(u * 40) * sin(u * 17); S.panel(skirt, { nu: 64, nv: 7, color: tunic, lining, fold: sf, hem: sh, thick: 0.012, wear: (u, v) => step(0.8, 1, v) * 0.8 }); S.panel(skirt, { nu: 64, nv: 2, v: [0.74, 0.88], track: true, single: true, lift: 0.003, fold: sf, hem: sh, color: shade(tunic, { l: -0.05 }), emb: (u, v) => [u * 24, ((v / sh(u)) - 0.81) / 0.07, 1] });
  // Belt of braided cord with a carved bone clasp, skulls and charms.
  const belt = (o) => S.belt({ skin: (t, a, p) => K.trunk(p.y), kind: 'leather', color: hide, wear: 0.35, ...o }); belt({ y: up(1.05), rx: 0.187 * k, rz: 0.142 * k, h: 0.07, t: 0.012 }); belt({ y: up(1.05), rx: 0.196 * k, rz: 0.151 * k, h: 0.02, t: 0.008, color: shade(C.bone, { l: -0.22 }), kind: 'cloth' });
  const trunkSkin = (t, a, p) => K.trunk(p.y); S.loft([[-0.045, 0.004], [-0.035, 0.03], [0, 0.044], [0.035, 0.03], [0.045, 0.004]].map(([y, w]) => ({ p: [0, up(1.05) + y, 0.162 * k], w, h: 0.012 })), { sides: 12, skin: trunkSkin, color: bone, kind: 'bone' });
  // The mantle: a yoke of hide, then three rows of fur, thick enough to hide the neck from behind.
  const yoke = (t, a, p) => K.yoke(p, 0.7), mant = [[1.505, 0.1, 0.092], [1.485, 0.14, 0.115], [1.45, 0.2, 0.14], [1.4, 0.252, 0.158], [1.345, 0.272, 0.166]], spot = (q, a) => { const f = q * 4, i = Math.min(3, Math.floor(f)), g = f - i, m = mant[i], n = mant[i + 1]; return [sin(a) * lerp(m[1], n[1], g) * k, up(lerp(m[0], n[0], g)) - 0.02 * cos(a) * q, (cos(a) * lerp(m[2], n[2], g) - 0.02) * k]; };
  S.loft(mant.map(([h, w, d]) => ({ p: [0, up(h), -0.02 * k], w: w * k, h: d * k, dir: [0, -1, 0] })), { sides: 26, color: shade(fur, { l: -0.04 }), kind: 'fur', skin: yoke, capStart: false, capEnd: false });
  for (const [q, count, len, w] of [[1.0, 58, 0.13, 0.028], [0.8, 52, 0.13, 0.027], [0.58, 46, 0.12, 0.026], [0.36, 38, 0.11, 0.025], [0.14, 28, 0.1, 0.024], [0.02, 24, 0.08, 0.022]]) for (let i = 0; i < count; i++) { const a = (i + (r() - 0.5) * 0.7) / count * P * 2, p = spot(q, a), o = q > 0.1 ? 1 : -0.5; if (o < 0 && cos(a) > 0.1) continue; S.tuft(p, [sin(a) * 0.8, -0.62 * o + (r() - 0.5) * 0.2, cos(a) * 0.8], len * (0.8 + r() * 0.5) * k, w * k, { color: shade(fur, { l: (r() - 0.45) * 0.09 + (1 - q) * 0.015 }), skin: () => K.yoke({ x: p[0], y: p[1] }, 0.7), up: [sin(a), 0.5, cos(a)], bend: [(r() - 0.5) * 0.3, -0.4, (r() - 0.5) * 0.3], segs: 2, sides: 4, flat: 0.6 }); }
  // Cloak, shoulder to heel.
  const crest = (u, v) => { const a = lerp(0.75, 2 * P - 0.75, u), w = v ** 0.8, bk = (1 - cos(a)) / 2; return [sin(a) * lerp(0.225, 0.4, w) * k, lerp(up(1.41), up(0.13), v) + 0.012, (cos(a) * lerp(0.15, 0.27, w) - 0.03 - bk * v * 0.12) * k]; };
  const cape = cloth({ over: { spec: skirt.spec, at: (u, v) => [lerp(0.75, 2 * P - 0.75, u) / (2 * P), Math.min(1, Math.max(0, (v * 1.28 - 0.37) / 0.48))], gap: (v) => (v < 0.24 || v > 0.76 ? -9 : 0.055) }, cols: 13, rows: 9, pins: 1, rest: crest, shell: 'back', shape: [60, 3.2], drag: 1.7, wind: 1, bones: (u, v) => { const o = Math.abs(u - 0.5) * 2, a = 0.35 * o * (1 - v); return [[B.chest, 1 - a], [u < 0.5 ? B.armL : B.armR, a]]; }, hits: [...legs, ['hips', 'chest', 0.17, 0.17], ['armL', 'foreL', 0.075], ['armR', 'foreR', 0.075]] });
  const cf = (u, v) => (0.03 * step(0, 0.55, v) * sin(u * P * 13) + 0.008 * sin(u * 71 + v * 6) * v) * k, hem = (u) => 0.965 + 0.02 * sin(u * 23) + 0.015 * sin(u * 57) - 0.05 * Math.abs(u - 0.5) * 2;
  S.panel(cape, { nu: 52, nv: 14, color: (u, v) => (v > 0.9 ? shade(cloak, { wash: C.earth, by: 0.35 }) : cloak), lining, fold: cf, hem, thick: 0.016, wear: (u, v) => step(0.88, 1, v) * 0.85 + (u < 0.015 || u > 0.985 ? 0.4 : 0) });
  S.panel(cape, { nu: 52, nv: 2, v: [0.83, 0.905], track: true, single: true, lift: 0.004, fold: cf, hem, color: shade(cloak, { l: -0.035 }), emb: (u, v) => [u * 34, ((v / hem(u)) - 0.8675) / 0.0375, 1] });
  S.panel(cape, { nu: 18, nv: 9, u: [0.33, 0.67], v: [0.27, 0.69], single: true, lift: 0.004, fold: cf, color: cloak, emb: (u, v) => [(u - 0.5) / 0.165, (0.48 - v) / 0.2, 2] });
  // A strand of vertebrae down the back, and bone toggles along the hem edge.
  for (let i = 0; i < (tier > 1 ? 8 : 6); i++) { const v = 0.115 + i * 0.03, p = crest(0.5, v), sz = 0.034 - i * 0.0024, w = cape.weights(0.5, v).map(([q, x]) => [cape.start + q, x]), sk = () => w, z = p[2] - 0.05 * k + i * 0.004; S.loft([[-1, 0.4], [-0.6, 0.9], [0, 0.65], [0.6, 0.9], [1, 0.4]].map(([t, q]) => ({ p: [0, p[1] + t * 0.015, z], w: sz * q, h: sz * q })), { sides: 9, color: bone, kind: 'bone', skin: sk }); for (const s of [1, -1]) S.tube([[0, p[1], z - 0.01], [s * 0.034, p[1] + 0.006, z - 0.016], [s * 0.062 * (1 - i * 0.07), p[1] - 0.008, z - 0.008]], (t) => 0.0105 * (1 - t * 0.6), { sides: 5, color: bone, kind: 'bone', skin: sk }); }
  head(S, K, J, k, cloth, tier);
  // The bowstring and the arrow of light: three rods, folded away until the staff is drawn.
  for (let i = 0; i < 3; i++) { const sk = S.prop([0, 1, 0]); S.loft([[0, 0.006], [0.005, 0.0065], [0.01, i === 2 ? 0.001 : 0.006]].map(([y, w]) => ({ p: [0, 1 + y, 0], w, h: w })), { sides: 5, color: C.moss, glow: GLOW.magic * (i === 2 ? 0.8 : 0.5), skin: sk, keep: true }); }
  // Wisps that nest in the antlers once the singer has earned them.
  for (let i = 0; i < [0, 0, 3, 6][tier - 1]; i++) { const sk = S.prop([0, 2.2, 0]); S.loft([[-0.075, 0.001], [-0.03, 0.007], [0, 0.0165], [0.016, 0.014], [0.026, 0.002]].map(([z, w]) => ({ p: [0.0, 2.2, z], w, h: w })), { sides: 7, color: C.moss, glow: GLOW.magic * 0.6, skin: sk, keep: true }); }
  return { weapon: staff };
}
function head(S, K, J, k, cloth, tier) {
  const { skull, headSkin, hy, hz, HH } = K, r = S.rand; K.head({ color: skin }); const h = headSkin, at = (x, y, z) => [x * k, hy + y * HH, hz + z * k];
  // Hood of pelt behind the skull, long hair under it.
  for (let i = 0; i < 64; i++) { const a = P + (((i * 0.618) % 1) - 0.5) * 4.0, t = 0.22 + 0.72 * ((i * 0.37) % 1), p = skull(t, a, 0.012); S.tuft(p, [sin(a) * 0.55, -0.75, cos(a) * 0.65], (0.12 + r() * 0.05) * k, 0.021 * k, { color: shade(fur, { l: (r() - 0.5) * 0.08 }), skin: h, up: [sin(a), 0.2, cos(a)], bend: [(r() - 0.5) * 0.3, -0.35, 0], segs: 2, flat: 0.6 }); }
  const rings = []; for (let i = 0; i <= 7; i++) rings.push({ p: [0, 0, 0], w: 1, h: 1, dir: [0, 1, 0] }); S.loft(rings, { sides: 24, from: 1.1, to: 2 * P - 1.1, kind: 'fur', color: shade(fur, { l: -0.03 }), skin: h, move: (p, t, a) => { const [x, y, z] = skull(lerp(0.2, 0.99, t), a, 0.014); p.set(-x, y, z); } });
  // The stag's skull, worn as a half mask: brow, sockets, and a long muzzle over the nose.
  const mask = []; for (const [z, y, w, hh] of [[-0.035, 0.87, 0.05, 0.036], [0.02, 0.86, 0.07, 0.05], [0.065, 0.77, 0.078, 0.055], [0.095, 0.66, 0.067, 0.048], [0.115, 0.56, 0.046, 0.037], [0.137, 0.47, 0.034, 0.028], [0.165, 0.38, 0.0285, 0.023], [0.19, 0.31, 0.027, 0.019], [0.205, 0.275, 0.017, 0.011]]) mask.push({ p: at(0, y, z), w: w * k, h: hh * k });
  S.loft(mask, { sides: 26, up: [0, 1, 0.4], sq: 0.9, color: (t, a, p) => { const e = Math.hypot((Math.abs(p.x) / k - 0.047) / 0.022, (p.y - hy - 0.67 * HH) / (0.13 * HH)); return e < 0.95 && t < 0.62 ? shade(bone, { l: -0.38 }) : bone; }, kind: 'bone', skin: h, move: (p, t) => { const x = Math.abs(p.x) / k, y = (p.y - hy) / HH, e = Math.exp(-(((x - 0.05) / 0.018) ** 2) - ((y - 0.67) / 0.1) ** 2); if (t > 0.2 && t < 0.62) { p.z -= e * 0.032 * k; p.x *= 1 - e * 0.22; } } });
  for (const s of [1, -1]) { S.loft([[-0.011, 0.002], [-0.007, 0.0095], [0, 0.0125], [0.007, 0.0095], [0.011, 0.002]].map(([o, w]) => ({ p: [s * 0.0505 * k, hy + 0.67 * HH + o, hz + 0.077 * k], w, h: w })), { sides: 10, color: C.moss, glow: GLOW.seam * 0.8, skin: h }); // a small green light in each socket
    S.tube([at(s * 0.074, 0.6, 0.06), at(s * 0.078, 0.5, 0.03), at(s * 0.074, 0.42, -0.01)], 0.011 * k, { sides: 6, color: bone, kind: 'bone', skin: h });
    for (let i = 0; i < 3; i++) S.tube([at(s * (0.013 + i * 0.006), 0.27 + i * 0.05, 0.185 - i * 0.016), at(s * (0.013 + i * 0.006), 0.2 + i * 0.05, 0.186 - i * 0.016)], (t) => 0.0065 * (1 - t * 0.7) * k, { sides: 5, color: bone, kind: 'bone', skin: h });
    antler(S, s, at, h, k, tier); }
  // Beard in locks, two of them braided long.
  for (let i = 0; i < 34; i++) { const a = (((i * 0.618) % 1) - 0.5) * 3.3, f = cos(a), p = skull(0.06 + 0.1 * (i % 3) + 0.3 * step(0.8, 0.05, f), a, 0.004); S.tuft(p, [sin(a) * 0.35, -1, 0.35 * f + 0.1], (0.1 + 0.09 * f + r() * 0.04) * k, 0.019 * k, { kind: 'hair', color: shade(beard, { l: (r() - 0.6) * 0.12 }), skin: () => [[B.head, 0.8], [B.chest, 0.2]], up: [sin(a), 0, f], bend: [-sin(a) * 0.35, -0.2, -0.1], sides: 5, segs: 4 }); }
}
function antler(S, s, at, skin, k, tier) {
  const col = (t) => shade(C.bone, { l: -0.24 + 0.2 * t, s: -0.05 }), o = { skin, kind: 'bone', color: col, sides: 7, wear: 0.4, bend: true }, big = 1 + (tier - 1) * 0.08, beam = [[0.034, 0.93, 0.02], [0.075, 1.08, -0.01], [0.17, 1.27, -0.05], [0.29, 1.5, -0.08], [0.365, 1.85, -0.075], [0.355, 2.2, -0.03], [0.3, 2.48, 0.02]].map(([x, y, z], i) => at(s * x * (i > 1 ? big : 1), y * (i > 1 ? 0.5 + 0.5 * big : 1), z));
  S.tube(beam, (t) => (0.021 * (1 - t) ** 0.7 + 0.003) * k, { ...o, sides: 9 }); S.loft([0, 1, 2].map((i) => ({ p: at(s * (0.03 + i * 0.006), 0.92 + i * 0.022, 0.02), w: 0.029 * k, h: 0.029 * k })), { ...o, sides: 9 });
  for (const [a, m, b, w] of [[[0.085, 1.1, -0.012], [0.12, 1.16, 0.07], [0.115, 1.38, 0.14], 0.014], [[0.19, 1.3, -0.055], [0.23, 1.32, 0.03], [0.225, 1.6, 0.1], 0.0135], [[0.3, 1.54, -0.08], [0.41, 1.62, -0.05], [0.47, 1.92, -0.02], 0.0125], [[0.35, 1.8, -0.077], [0.27, 1.95, -0.1], [0.235, 2.22, -0.09], 0.0115], [[0.363, 2.05, -0.05], [0.42, 2.16, -0.03], [0.44, 2.4, 0.0], 0.0105]]) S.tube([a, m, b].map(([x, y, z]) => at(s * x * big, y * (0.5 + 0.5 * big), z)), (t) => (w * (1 - t) ** 0.75 + 0.0025) * k, o);
  // Charms on cords: they hang from the lowest fork.
  S.tube([at(s * 0.225, 1.38, -0.055), at(s * 0.227, 1.1, -0.055)], 0.0035 * k, { skin, sides: 4, color: C.bark }); S.tube([at(s * 0.227, 1.12, -0.055), at(s * 0.229, 1.0, -0.055), at(s * 0.227, 0.9, -0.055)], (t) => (0.012 * sin(0.3 + t * 2.5) + 0.002) * k, { skin, sides: 6, color: bone, kind: 'bone' });
}
// The wisps circle through the antlers.
export function animator({ props, up, J }) {
  const n = props.length - 3, k = J.k, end = [B, B].map(() => J.head.clone()); return (m) => {
    const g = m.rig.pos[B.main], q0 = m.rig.quat[B.main], hand = m.rig.pos[B.off], on = m.drawn > 0 ? 1 : 0.0001; end[0].set(0, 1.16, 0).applyQuaternion(q0).add(g); end[1].set(0, -0.98, 0).applyQuaternion(q0).add(g);
    for (let i = 0; i < 2; i++) m.setBar(props[i], end[i], m.drawn > 0 ? hand : end[i], on); if (m.drawn > 0) { m.vec.copy(g).sub(hand).normalize().multiplyScalar(0.95).add(hand); m.setBar(props[2], hand, m.vec, 1.7); } else m.setBar(props[2], hand, hand, on);
    const h = m.rig.pos[B.head], q = m.rig.quat[B.head]; for (let i = 0; i < n; i++) { const a = m.time * (0.5 + m.power * 1.6) + i / n * P * 2, r = (0.36 + 0.05 * sin(m.time * 1.1 + i * 2)) * k * (1 + m.power * 0.3); m.vec.set(sin(a) * r, (0.52 + 0.07 * sin(m.time * 1.3 + i * 1.7)) * k, cos(a) * r * 0.9 - 0.04).applyQuaternion(q).add(h); m.euler.set(0, a, 0.3 * sin(m.time + i), 'YXZ'); m.quat.setFromEuler(m.euler); m.setProp(props[i + 3], m.vec, m.quat, 0.8 + 0.25 * sin(m.time * 2.1 + i) + m.power * 0.4); } };
}
// The flute-staff: a long bone with finger holes, a carved fork and a cord that becomes the bowstring.
function staff(W, tier) {
  const skin = () => [[0, 1]], c = (y, r, x = 0, z = 0) => ({ p: [x, y, z], w: r, h: r });
  W.loft([c(-0.98, 0.012), c(-0.95, 0.026), c(-0.88, 0.024), c(-0.8, 0.019), c(-0.3, 0.02, 0.006), c(0.1, 0.0195), c(0.5, 0.02, -0.006), c(0.72, 0.024), c(0.84, 0.033), c(0.9, 0.03), c(0.94, 0.02)], { sides: 11, skin, color: bone, kind: 'bone', wear: 0.3 });
  for (const s of [1, -1]) { W.tube([[s * 0.012, 0.86, 0], [s * 0.075, 0.95, 0], [s * 0.13, 1.07, 0.0], [s * 0.125, 1.21, 0], [s * 0.07, 1.32, 0]], (t) => 0.021 * (1 - t) ** 0.7 + 0.003, { skin, sides: 8, color: (t) => shade(C.bone, { l: -0.2 + 0.14 * t }), kind: 'bone' }); W.tube([[s * 0.1, 1.0, 0], [s * 0.17, 1.02, 0.01], [s * 0.21, 1.1, 0.02]], (t) => 0.012 * (1 - t) + 0.0025, { skin, sides: 6, color: bone, kind: 'bone' }); W.tube([[s * 0.01, -0.9, 0], [s * 0.05, -1.0, 0], [s * 0.045, -1.1, 0]], (t) => 0.013 * (1 - t) + 0.0025, { skin, sides: 6, color: bone, kind: 'bone' }); }
  for (let i = 0; i < 6; i++) W.loft([c(0.3 + i * 0.065 - 0.012, 0.002, 0, 0.0175), c(0.3 + i * 0.065, 0.0095, 0, 0.0175), c(0.3 + i * 0.065 + 0.012, 0.002, 0, 0.0175)], { sides: 8, skin, color: C.moss, glow: GLOW.seam * 0.8 }); // the notes glow when it sings
  for (const [a, b] of [[-0.14, 0.13], [0.74, 0.82], [-0.86, -0.8]]) W.loft(Array.from({ length: Math.round((b - a) / 0.014) }, (_, i) => c(a + i * 0.014, 0.0245 + 0.0025 * (i % 2) + (a > 0.5 ? 0.006 : 0))), { sides: 10, skin, color: hide, kind: 'leather', wear: 0.4 });
  // Something small and green held between the tines.
  W.shard([0, 0.98, 0], [0, 1.18, 0], 0.03, 0.024, { skin, color: C.moss, glow: GLOW.magic * 0.55 }); for (let i = 0; i < 5; i++) { const a = i * 1.3; W.tuft([sin(a) * 0.026, 0.79, cos(a) * 0.026], [sin(a) * 0.5, -1, cos(a) * 0.5], 0.17, 0.022, { color: shade(i % 2 ? C.stoneDark : beard, { l: 0 }), skin, up: [sin(a), 0, cos(a)], flat: 0.2 }); }
  return { tip: 1.2, bow: [[0, 1.3, 0], [0, -1.08, 0]] };
}
