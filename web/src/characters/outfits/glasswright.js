// Glasswright: slim and quick. A faceted mask with no face behind it, a plum coat with two long tails, a cape of glass on one shoulder,
// and a broken pane of shards that hangs in the air behind like half a wing.
import { GLOW, MAGIC, PALETTE as C } from '../../core/art.js';
import { B } from '../rig.js';
import { lerp, shade, step } from '../sculpt.js';
const P = Math.PI, sin = Math.sin, cos = Math.cos;
export const proportions = { height: 1.75, shoulder: 0.16, hip: 0.084, arm: 0.99, leg: 1.045 };
const pink = MAGIC.glasswright.edge, plum = shade(MAGIC.glasswright.dark, { l: -0.045, s: -0.12, wash: C.ceramic, by: 0.25 }), deep = shade(plum, { l: -0.05 }), ivory = shade(C.bone, { l: -0.13, s: -0.08 }), rose = shade(pink, { l: -0.3, s: -0.62 }), hide = shade(C.ceramic, { l: 0.03, wash: MAGIC.glasswright.dark, by: 0.25 }), glass = shade(pink, { l: 0.02, s: -0.35 });

export function build({ S, J, K, cloth, tier }) {
  const { k, up } = K, r = S.rand, trunk = (t, a, p) => K.trunk(p.y), silver = shade(C.stone, { l: 0.08 });
  for (const n of ['L', 'R']) {
    const s = n === 'L' ? 1 : -1; S.at('legs'); K.leg(n, { color: shade(C.ceramic, { l: 0.05, wash: MAGIC.glasswright.dark, by: 0.2 }), girth: 0.94, bootColor: hide, boot: 0.56, cuff: 0.008, wrap: { at: [[0.44, 0.1], [0.14, 0.1]], color: silver, kind: 'metal', h: 0.014 } });
    S.shard([J['shin' + n].x, J['shin' + n].y - 0.1, 0.055 * k + J['shin' + n].z], [J['shin' + n].x, J['shin' + n].y + 0.085, 0.062 * k + J['shin' + n].z], 0.036, 0.024, { skin: () => [[B['shin' + n], 0.8], [B['thigh' + n], 0.2]], color: glass, mid: 0.6 }); // knee
    S.at('chest'); K.sleeve(n, { color: ivory, ease: 0.009, girth: 0.94, to: 0.96, rows: 20, wear: 0.05, shape: (t, a) => 1 + 0.05 * sin(t * 52 + cos(a) * 2) * step(0.45, 0.75, t) }); S.at('arms'); K.sleeve(n, { from: 0.6, to: 0.98, ease: 0.0135, girth: 0.96, rows: 8, color: hide, kind: 'leather', wear: 0.3 }); K.hand(n, { color: hide, size: 0.96 });
    S.at('chest'); K.sleeve(n, { from: 0.27, to: 0.4, ease: 0.0125, girth: 0.94, rows: 3, sides: 16, color: rose, pat: 1, unit: 0.07 }); for (const q of [0.26, 0.4]) K.sleeve(n, { from: q, to: q + 0.018, ease: 0.0165, girth: 0.94, rows: 2, sides: 16, color: silver, kind: 'metal', wear: 0.4 }); // armband
    S.at('arms'); for (let i = 0; i < 3; i++) { const p = K.armAt(n, K.armLength * (0.66 + i * 0.1)), o = 0.05 * k; S.shard([p.x + s * o * 0.7 + s * 0.02, p.y + o * 0.7 - 0.03, p.z], [p.x + s * o * 1.15 - s * 0.03, p.y + o * 1.15 + 0.035, p.z - 0.01], 0.024 - i * 0.003, 0.012, { skin: () => [[B['fore' + n], 1]], color: glass, up: [s, 1, 0] }); }
  }
  // Fitted coat, ivory yoke, a row of small glass buttons.
  S.at('chest'); const emb = (rad, y) => (t, a, p) => (p.z < 0 ? [-p.x / rad, (p.y - y) / rad, 2] : [0, 9, 2]);
  K.torso({ from: 0.93, to: 1.475, girth: 0.93, color: plum, ease: 0.013, wear: 0.04, emb: emb(0.092 * k, up(1.255)) });
  S.at('shoulders'); S.loft([[1.525, 0.066, 0.066], [1.49, 0.073, 0.073], [1.468, 0.098, 0.088], [1.45, 0.132, 0.106], [1.42, 0.166, 0.124], [1.385, 0.184, 0.137], [1.38, 0.18, 0.13]].map(([h, w, d]) => ({ p: [0, up(h), -0.012 * k], w: w * k, h: d * k, dir: [0, -1, 0] })), { sides: 30, sq: 0.95, color: (t) => (t > 0.84 ? silver : deep), kind: 'leather', skin: (t, a, p) => K.yoke(p, 0.55), capStart: false, capEnd: false, wear: (t) => (t > 0.9 ? 0.4 : 0.05), move: (p, t, a) => { p.y -= t * t * 0.05 * Math.abs(cos(a)) ** 3; } });
  S.at('chest'); for (let i = 0; i < 6; i++) { const y = up(1.36 - i * 0.052), z = (0.118 - Math.abs(i - 1.5) * 0.004) * k; S.shard([0.012, y - 0.013, z + 0.004], [0.012, y + 0.013, z + 0.004], 0.011, 0.009, { skin: trunk, color: glass, glow: 0.4 }); }
  S.belt({ y: up(1.065), rx: 0.142 * k, rz: 0.104 * k, h: 0.085, t: 0.007, skin: trunk, color: rose, pat: 1, unit: 0.075, kind: 'cloth' }); S.belt({ y: up(1.022), rx: 0.155 * k, rz: 0.114 * k, h: 0.02, t: 0.008, skin: trunk, color: silver, kind: 'metal', wear: 0.5 });
  // Two long coat tails, cut like blades, and a short split front.
  const legs = [['hips', 'spine', 0.108], ['thighL', 'shinL', 0.09, 0.066], ['shinL', 'footL', 0.08, 0.072], ['thighR', 'shinR', 0.09, 0.066], ['shinR', 'footR', 0.08, 0.072]];
  for (const s of [1, -1]) {
    const rest = (u, v) => { const q = s > 0 ? u : 1 - u, a = lerp(1.15, P - 0.03, q), w = v ** 0.9, g = 1 - 0.55 * v * (1 - q); return [s * sin(a) * lerp(0.15, 0.25, w) * k * g + s * v * 0.03, lerp(up(1.055), up(0.22), v), (cos(a) * lerp(0.112, 0.2, w) - v * 0.05) * k]; };
    const tail = cloth({ name: 'tail', cols: 5, rows: 8, pins: 1, rest, lean: 1.15, wind: 1.15, quick: [15, 7], bones: (u, v) => [[B.hips, 1 - 0.2 * step(0, 0.3, v)], [s > 0 ? B.thighL : B.thighR, 0.2 * step(0, 0.3, v)]], hits: legs }), hem = (u) => { const q = s > 0 ? u : 1 - u; return 0.5 + 0.5 * step(-0.1, 1, q) ** 0.8 + 0.012 * sin(u * 30); }, fold = (u, v) => 0.012 * k * step(0, 0.5, v) * sin(u * 17);
    S.panel(tail, { nu: 26, nv: 18, hem, fold, color: plum, lining: rose, thick: 0.012, wear: (u, v) => step(0.93, 1, v / hem(u)) * 0.7 }); S.panel(tail, { nu: 26, nv: 2, v: [0.84, 0.915], track: true, single: true, lift: 0.003, hem, fold, color: deep, emb: (u, v) => [u * 11, ((v / hem(u)) - 0.8775) / 0.0375, 1] });
    for (let i = 0; i < 4; i++) { const u = (i + 0.5) / 4, v = hem(u) * 0.985, p = rest(u, v), w = tail.weights(u, v).map(([q, x]) => [tail.start + q, x]); S.shard([p[0], p[1] + 0.03, p[2] - 0.006], [p[0], p[1] - 0.085, p[2] - 0.012], 0.02, 0.009, { skin: () => w, color: glass, mid: 0.3, glow: 0.15 }); }
  }
  // The glass cape: overlapping panes sewn to a half cloak on the left shoulder.
  S.at('shoulders'); const crest = (u, v) => { const a = lerp(1.15, P + 0.75, u), w = v ** 0.8; return [(sin(a) * lerp(0.16, 0.27, w) + 0.02) * k, lerp(up(1.45), up(0.86), v) - 0.03 * sin(a), (cos(a) * lerp(0.1, 0.2, w) - 0.015) * k]; };
  const cape = cloth({ name: 'cape', cols: 8, rows: 6, pins: 1, rest: crest, frame: 'chest', lean: 0.6, hang: 0.9, wind: 0.8, quick: [16, 9], hold: 0.12, bones: (u, v) => { const o = 0.35 * Math.exp(-((u / 0.35) ** 2)) * (1 - v * 0.6); return [[B.chest, 1 - o], [B.armL, o]]; }, hits: [['hips', 'chest', 0.14, 0.14], ['chest', 'chest', 0.15]], solids: [['thighL', 'shinL', 0.1, 0.075], ['armL', 'foreL', 0.075, 0.065], ['foreL', 'handL', 0.065, 0.055]] }), ch = (u) => 0.8 + 0.2 * sin(u * P) + 0.02 * sin(u * 40), cfold = (u, v) => 0.012 * k * v * sin(u * 24);
  S.panel(cape, { nu: 36, nv: 9, hem: ch, fold: cfold, color: deep, lining: rose, thick: 0.013, wear: (u, v) => step(0.9, 1, v) * 0.6 });
  for (let j = 0; j < 5; j++) for (let i = 0; i < 8; i++) { const u = (i + (j % 2 ? 0.5 : 0) + 0.3) / 8.6, v = (0.2 + j * 0.18) * ch(u); if (u > 0.98) continue; const p = crest(u, v), a = lerp(1.15, P + 0.75, u), w = cape.weights(u, v).map(([q, x]) => [cape.start + q, x]), n = [sin(a), 0.25, cos(a)], o = 0.016 + r() * 0.006, l = (0.1 + 0.02 * r()) * k; S.shard([p[0] + n[0] * o * 0.7, p[1] + l * 0.42, p[2] + n[2] * o * 0.7], [p[0] + n[0] * o * 1.7, p[1] - l * 0.62, p[2] + n[2] * o * 1.7], (0.033 + r() * 0.006) * k, 0.008, { skin: () => w, color: shade(glass, { l: -0.12 + r() * 0.14, h: (r() - 0.5) * 0.06 }), up: n, mid: 0.5 }); }
  // Hood: smooth, pointed at the back, with a long tail of cloth.
  S.at('head'); const { skull, headSkin, hy, HH } = K; hood(S, K, J, k, cloth);
  // The mask: planes meeting at a ridge. No eyes, only a crack with light in it.
  const M = [[0, 0.02, 0.1], [0, 0.3, 0.118], [0, 0.55, 0.122], [0, 0.9, 0.088], [0.03, 0.08, 0.088], [0.056, 0.3, 0.068], [0.04, 0.46, 0.096], [0.071, 0.52, 0.05], [0.036, 0.68, 0.104], [0.064, 0.78, 0.058], [0.07, 0.34, 0.03]], pts = [], add = (s) => M.map(([x, y, z]) => { pts.push([s * x * k, hy + y * HH, K.hz + z * k]); return pts.length - 1; }), tri = [[0, 4, 1], [4, 5, 1], [1, 5, 6], [1, 6, 2], [6, 5, 7], [2, 6, 8], [6, 7, 8], [8, 7, 9], [2, 8, 3], [8, 9, 3], [5, 10, 7]];
  for (const s of [1, -1]) { const id = add(s); S.solid(pts, tri.map((f) => (s > 0 ? f : [...f].reverse()).map((q) => id[q])), { skin: headSkin, color: (p) => shade(glass, { l: -0.22 + 0.2 * ((p[1] - hy) / HH) }), open: true }); }
  S.tube([[0.004, 0.9, 0.093], [-0.006, 0.72, 0.114], [0.008, 0.6, 0.124], [-0.004, 0.46, 0.123], [0.005, 0.33, 0.121], [-0.002, 0.2, 0.113]].map(([x, y, z]) => [x * k, hy + y * HH, K.hz + z * k]), (t) => 0.0052 * sin(0.25 + t * 2.7), { sides: 6, skin: headSkin, color: C.bone, glow: GLOW.seam * 1.2 });
  // Hanging shards.
  S.at('back'); const N = [6, 8, 11, 14][tier - 1]; for (let i = 0; i < N; i++) { const l = (0.34 - Math.abs(i - 2) * 0.03) * (0.9 + r() * 0.2), y = 1.2, sk = S.prop([0, y, -0.5]); S.shard([0, y - l * 0.42, -0.5], [0, y + l * 0.58, -0.5], (0.042 + r() * 0.014) * k, 0.012, { skin: sk, color: shade(glass, { l: -0.1 + r() * 0.12, h: (r() - 0.5) * 0.08 }), mid: 0.32 + r() * 0.2, glow: 0.12 }); }
  return { weapon: blade, offhand: blade };
}
function hood(S, K, J, k, cloth) {
  const { skull, headSkin, hy, HH } = K, skin = (t, a, p) => { const c = step(0.12, -0.12, (p.y - hy) / HH); return [[B.head, 1 - c * 0.7], [B.chest, c * 0.7]]; };
  for (const inn of [0, 1]) { const rings = []; for (let i = 0; i <= 14; i++) rings.push({ p: [0, 0, 0], w: 1, h: 1, dir: [0, 1, 0] }); const e = 0.78; S.loft(rings, { sides: 34, fine: true, from: inn ? 2 * P - e : e, to: inn ? e : 2 * P - e, color: inn ? deep : plum, skin, wear: (t, a) => (Math.abs(sin(a)) > 0.6 && cos(a) > 0.6 ? 0.6 : 0.04), move: (p, t, a) => { const q = lerp(-0.28, 1.0, t), b = Math.max(0, -cos(a)), f = Math.max(0, cos(a)), g = 0.024 - inn * 0.008; const [x, y, z] = skull(Math.max(0.12, Math.min(0.995, q)), a, g + (q < 0.12 ? (0.12 - q) * 0.09 : 0)); p.set(-x, y + (q < 0.12 ? (q - 0.12) * HH : 0) + b * step(0.55, 0.95, q) * 0.02, z - b * step(0.3, 0.85, q) * 0.045 + f * 0.022); p.y += 0.004 * sin(a * 9) * (q < 0.2 ? 1 : 0); } }); }
  // The hood's tail streams behind: a narrow scarf that starts at the point.
  const p0 = skull(0.86, P, 0.03), rest = (u, v) => [(u - 0.5) * lerp(0.085, 0.06, v) * k, p0[1] - v * 0.62 * k, p0[2] - 0.03 - v * 0.1], sh = cloth({ name: 'scarf', cols: 2, rows: 7, pins: 1, rest, frame: 'neck', lean: 1.6, max: 0.8, hang: 1, wind: 1.5, quick: [12, 5.5], hold: 0.04, bones: () => [[B.head, 1]], hits: [['head', 'head', 0.13], ['neck', 'chest', 0.11, 0.17], ['chest', 'hips', 0.16, 0.15]] });
  S.panel(sh, { nu: 6, nv: 22, thick: 0.012, color: plum, lining: rose, flip: true, hem: (u) => 1 - 0.12 * Math.abs(u - 0.5) * 2, fold: (u) => 0.008 * cos((u - 0.5) * P) }); S.panel(sh, { nu: 6, nv: 6, v: [0.72, 0.86], single: true, lift: 0.003, flip: true, color: deep, fold: (u) => 0.008 * cos((u - 0.5) * P), emb: (u, v) => [(v - 0.79) * 26, (u - 0.5) * 2.1, 1] });
}
// Six or more shards in a half-open fan behind the right shoulder. They breathe, and snap wide when power is used.
export function animator({ J, props, up }) {
  const S = new Float64Array(1); const n = props.length, k = J.k;
  return (m, dt) => { const chest = m.rig.quat[B.chest], c = m.rig.pos[B.chest]; S[0] += (Math.max(m.power, m.speed > 5 ? 0.25 : 0) - S[0]) * Math.min(1, dt * 11);
    for (let i = 0; i < n; i++) { const f = n > 1 ? i / (n - 1) : 0, a = lerp(n > 10 ? -2.2 : -0.35, 2.15, f) * (1 + S[0] * 0.28) + sin(m.time * 0.9 + i) * 0.03, r = (0.34 + 0.13 * Math.abs(sin((n > 10 ? 2 : 1) * f * P)) + S[0] * 0.12 + sin(m.time * 1.4 + i * 1.7) * 0.014) * k; m.vec.set((-0.04 - sin(a) * r) , up(1.33) - J.chest.y + cos(a) * r, -0.21 * k - 0.035 * (i % 2) - S[0] * 0.05).applyQuaternion(chest).add(c); m.euler.set(0.12 + 0.15 * sin(m.time * 0.7 + i * 2), 0.35 * sin(m.time * 0.5 + i * 1.3), a + 0.12 * sin(i * 5), 'ZXY'); m.quat.setFromEuler(m.euler).premultiply(chest); m.setProp(props[i], m.vec, m.quat, 1 + S[0] * 0.15); } };
}
// Twin blades: a leaf of glass on a dark spine.
function blade(W, tier) {
  const skin = () => [[0, 1]], c = (y, r, h = r) => ({ p: [0, y, 0], w: r, h }), L = 0.66;
  W.loft([c(-0.12, 0.004), c(-0.115, 0.016), c(-0.1, 0.0175), c(-0.09, 0.013), c(0.07, 0.014)], { sides: 9, skin, color: silver(), kind: 'metal', wear: 0.5 }); W.loft(Array.from({ length: 11 }, (_, i) => c(-0.085 + i * 0.015, 0.0165 + 0.002 * (i % 2))), { sides: 9, skin, color: hide, kind: 'leather', wear: 0.4 });
  W.tube([[-0.075, 0.12, 0], [-0.045, 0.085, 0], [0, 0.075, 0], [0.045, 0.085, 0], [0.09, 0.055, 0]], (t) => 0.013 * sin(0.4 + t * 2.4) + 0.003, { skin, sides: 7, color: silver(), kind: 'metal', wear: 0.5 });
  const pts = [[0, 0.08, 0.012], [0, 0.08, -0.012], [0.03, 0.1, 0], [-0.026, 0.1, 0], [0.052, 0.3, 0], [-0.03, 0.34, 0], [0, 0.32, 0.014], [0, 0.32, -0.014], [0.046, 0.52, 0], [-0.02, 0.5, 0], [0.012, 0.52, 0.01], [0.012, 0.52, -0.01], [0.006, L + 0.1, 0]], f = [[0, 2, 4, 6], [0, 6, 5, 3], [6, 4, 8, 10], [6, 10, 9, 5], [10, 8, 12], [10, 12, 9]]; W.solid(pts, [...f, ...f.map((q) => q.map((i) => ({ 0: 1, 6: 7, 10: 11 })[i] ?? i).reverse())], { skin, open: true, color: (p) => shade(glass, { l: -0.12 + p[1] * 0.18 }), glow: (p) => 0.08 + (Math.abs(p[2]) < 0.001 ? 0.45 : 0) });
  W.tube([[0, 0.1, 0.013], [0.003, 0.3, 0.0165], [0.012, 0.5, 0.012]], (t) => 0.005 * (1 - t * 0.6), { skin, sides: 5, color: C.bone, glow: GLOW.seam }); W.tube([[0, 0.1, -0.013], [0.003, 0.3, -0.0165], [0.012, 0.5, -0.012]], (t) => 0.005 * (1 - t * 0.6), { skin, sides: 5, color: C.bone, glow: GLOW.seam });
  return { tip: 0.74 };
}
function silver() { return shade(C.stone, { l: 0.08 }); }
