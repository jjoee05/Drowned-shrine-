// Husk: a drowned traveller grown over with root and bark. Teaches the basics: read the draw back, block the star, dodge the leap.
import { PALETTE as P, ease, rng } from '../../core/art.js';
import { twoLegs } from '../kit/animator.js';
import { flat, yawTo } from '../mob.js';
const bark = [0.88, 0, 0.12], hot = [0.7, 0, 0.42], cloth = [0.95, 0, 0];
export function build(R) {
  const r = rng(7); R.bone('root', null, 0, 0, 0); R.bone('hips', 'root', 0, 0.92, 0); R.bone('chest', 'hips', 0, 1.18, 0.06); R.bone('neck', 'chest', 0, 1.52, 0.24); R.bone('jaw', 'neck', 0, 1.55, 0.36); R.bone('rag', 'hips', 0, 0.95, -0.12); R.bone('rag2', 'rag', 0, 0.62, -0.2);
  R.tube([[0, 0.84, 0.0, 0.13, 'hips', 0.11], [0, 0.98, -0.01, 0.17, 'hips', 0.13], [0, 1.14, 0.02, 0.145, 'chest', 0.12], [0, 1.34, 0.05, 0.25, 'chest', 0.18], [0, 1.48, 0.11, 0.24, 'chest', 0.15], [0, 1.55, 0.2, 0.09, 'neck', 0.085]], { sides: 14, sub: 4, col: P.bark, col2: P.stoneDark, m: hot, noise: 0.16, up: [0, 0, 1] });
  for (let i = 0; i < 4; i++) for (const s of [-1, 1]) R.tube([[s * 0.03, 1.2 + i * 0.075, 0.2, 0.016, 'chest'], [s * 0.17, 1.24 + i * 0.075, 0.17, 0.024, 'chest'], [s * (0.25 - i * 0.008), 1.27 + i * 0.07, 0.02, 0.02, 'chest']], { sides: 6, col: P.bone, col2: P.bark, m: [0.75, 0, 0] });
  // A face that is a split wooden mask, lit from inside.
  R.blob([0, 1.62, 0.28], [0.1, 0.13, 0.115], 'neck', { col: P.bark, col2: P.bark, m: [0.8, 0, 1], nu: 10, nv: 7 });
  R.sheet(18, 16, (u, v) => {
    const a = (u - 0.5) * 2.7, side = Math.abs(u - 0.5) * 2, y = 0.24 - v * 0.5, taper = 1 - Math.pow(Math.max(0, v - 0.4) * 1.45, 2) * 0.75, w = 0.15 * taper;
    const slit = Math.abs(side - 0.4) < 0.2 && Math.abs(v - (0.4 - (side - 0.4) * 0.28)) < 0.045 ? 0.045 : 0, brow = Math.exp(-(((v - 0.31) / 0.05) ** 2)) * 0.022, nose = side < 0.13 && v > 0.36 && v < 0.62 ? 0.028 * (v - 0.36) / 0.26 : 0, cheek = Math.exp(-(((v - 0.6) / 0.1) ** 2) - (((side - 0.5) / 0.22) ** 2)) * 0.014;
    const chip = v > 0.86 ? (v - 0.86) * (Math.sin(u * 23) * 0.28 + Math.sin(u * 41) * 0.16) : v < 0.08 ? (0.08 - v) * Math.sin(u * 17) * 0.5 : 0, r = w + brow + nose + cheek - slit; return [Math.sin(a) * r, 1.63 + y + chip, 0.29 + Math.cos(a) * (r + 0.015) + 0.02 - Math.abs(y) * 0.12]; }, { bone: 'neck', col: P.bone, col2: P.bark, shade: (u, v) => Math.min(1, v * 0.75 + (u > 0.62 ? 0.3 : 0)), thick: 0.02, m: [0.7, 0, 0.16] });
  // Broken branches from the back and one shoulder: the spiked outline.
  const thorns = [[0.2, 1.52, -0.02, 0.44, 1.98, -0.22, 0.055], [0.12, 1.5, -0.1, 0.2, 2.16, -0.36, 0.06], [0.03, 1.46, -0.12, -0.02, 1.96, -0.5, 0.045], [-0.17, 1.48, -0.06, -0.33, 1.82, -0.3, 0.05], [0.26, 1.46, 0.02, 0.6, 1.66, -0.08, 0.04], [-0.22, 1.4, -0.04, -0.46, 1.56, -0.16, 0.035]];
  for (const [a, b, c, d, e, f, w] of thorns) { R.spike([a, b, c], [d, e, f], w, 'chest', { col: P.bark, col2: P.stoneDark, m: bark, bend: [r() * 0.1 - 0.05, 0.02, -0.05], sub: 3 }); R.spike([(a + d) / 2, (b + e) / 2, (c + f) / 2], [(a + d) / 2 + (r() - 0.3) * 0.22, (b + e) / 2 + 0.17, (c + f) / 2 - 0.1], w * 0.5, 'chest', { col: P.bark, m: bark }); }
  R.blob([0.2, 1.47, 0.02], [0.15, 0.11, 0.15], 'chest', { col: P.moss, col2: P.bark, noise: 0.3, m: bark });
  for (const s of [-1, 1]) {
    const k = s < 0 ? 'l' : 'r', big = s > 0 ? 1.22 : 1; R.bone('arm' + k, 'chest', s * 0.25, 1.43, 0.06); R.bone('fore' + k, 'arm' + k, s * 0.36, 1.08, 0.08); R.bone('hand' + k, 'fore' + k, s * 0.39, 0.7, 0.2);
    R.tube([[s * 0.2, 1.45, 0.05, 0.085 * big, 'arm' + k], [s * 0.3, 1.28, 0.06, 0.07 * big, 'arm' + k], [s * 0.36, 1.08, 0.08, 0.05 * big, 'fore' + k], [s * 0.38, 0.9, 0.13, 0.066 * big, 'fore' + k], [s * 0.39, 0.7, 0.2, 0.05 * big, 'hand' + k], [s * 0.39, 0.62, 0.23, 0.07 * big, 'hand' + k]], { sides: 9, col: P.bark, col2: P.earth, m: s > 0 ? hot : bark, noise: 0.22, seed: s + 5, ridge: 0.08 });
    for (let i = 0; i < 4; i++) { const f = i - 1.5; R.spike([s * 0.39 + f * 0.035, 0.63, 0.24], [s * 0.39 + f * 0.09, 0.63 - 0.3 * big - (i % 2) * 0.05, 0.34 + (i % 2) * 0.05], 0.027 * big, 'hand' + k, { col: P.bone, col2: P.bark, m: bark, bend: [f * 0.02, 0, 0.07] }); }
    R.bone('thigh' + k, 'hips', s * 0.11, 0.9, 0); R.bone('shin' + k, 'thigh' + k, s * 0.14, 0.5, 0.06); R.bone('foot' + k, 'shin' + k, s * 0.14, 0.1, -0.02);
    R.tube([[s * 0.09, 0.93, 0, 0.115, 'thigh' + k], [s * 0.13, 0.72, 0.04, 0.095, 'thigh' + k], [s * 0.14, 0.5, 0.06, 0.066, 'shin' + k], [s * 0.145, 0.3, 0.01, 0.072, 'shin' + k], [s * 0.14, 0.1, -0.02, 0.055, 'foot' + k], [s * 0.14, 0.045, 0.02, 0.07, 'foot' + k, 0.045]], { sides: 9, col: P.bark, col2: P.earth, m: bark, noise: 0.2, seed: 8, up: [0, 0, 1] });
    for (let i = 0; i < 4; i++) { const a = (i - 1.5) * 0.55; R.spike([s * 0.14, 0.05, 0.02], [s * 0.14 + Math.sin(a) * 0.17, 0.015, 0.04 + Math.cos(a) * 0.2], 0.035, 'foot' + k, { col: P.earth, m: bark, bend: [0, 0.03, 0] }); }
  }
  // What is left of a traveller's cloth.
  for (const [a, w, len, z] of [[0, 0.3, 0.62, -0.15], [2.5, 0.16, 0.42, 0.13]]) R.sheet(6, 7, (u, v) => { const x = (u - 0.5) * w * (1 + v * 0.35), tear = v > 0.7 ? Math.sin(u * 17 + a) * 0.07 : 0; return [x, 0.98 - v * len + tear * v, z - Math.sign(-z) * (v * 0.13 + Math.sin(u * 9 + a) * 0.018 * (0.4 + v))]; }, { bone: (u, v) => ['rag', 'rag2', z < 0 ? Math.max(0, v * 1.3 - 0.3) : 0], col: P.waterDeep, col2: P.earth, m: cloth, thick: 0.014 });
}
const poses = {
  limp: { hips: [0.1, 0.15, 0.05], chest: [-0.12, -0.1, 0.05], neck: [0.25, 0.35, 0.15], arml: [0.3, 0, -1.15], armr: [0.25, 0, 0.75], forel: [0.1, 0, 0.3], forer: [0.35, 0, 0], thighl: [-0.45, 0, -0.12], thighr: [-0.12, 0, 0.15], shinl: [0.8, 0, 0], shinr: [0.25, 0, 0] },
  reel: { root: [-0.12, 0, 0, 0, 0, -0.1], hips: [-0.2, 0.2, 0], chest: [-0.45, 0.35, 0.1], neck: [-0.5, 0.2, 0.2], arml: [-0.3, 0, -0.9], armr: [-0.3, 0, 0.9], forel: [-0.4, 0, 0], forer: [-0.4, 0, 0] },
  fall: { root: [-0.9, 0, 0.2, 0, 0, -0.3], chest: [-0.4, 0.2, 0], neck: [-0.7, 0, 0.3], arml: [-1.2, 0, -0.9], armr: [-1.2, 0, 0.9], thighl: [-0.6, 0, 0], thighr: [-0.3, 0, 0], shinl: [1.1, 0, 0], shinr: [0.7, 0, 0] },
  backR: { hips: [0.05, -0.35, 0], chest: [0.02, -0.75, -0.12], neck: [-0.15, 0.85, 0], armr: [-1.5, -0.5, 1.5], forer: [-1.0, 0, 0.3], handr: [-0.5, 0, 0], arml: [-0.5, 0, -0.35], forel: [-0.7, 0, 0], thighl: [-0.35, 0, 0], thighr: [0.3, 0, 0], shinr: [0.35, 0, 0] },
  hitR: { root: [0.12, 0, 0, 0, -0.08, 0.1], hips: [0.2, 0.5, 0], chest: [0.4, 0.95, 0.15], neck: [-0.3, -0.7, 0], armr: [-1.15, 0.9, -0.5], forer: [-0.15, 0, 0], handr: [0.3, 0, 0], arml: [0.7, 0, -0.5], thighl: [0.4, 0, 0], thighr: [-0.65, 0, 0], shinr: [0.5, 0, 0] },
  backL: { hips: [0.05, 0.35, 0], chest: [0.05, 0.75, 0.12], neck: [-0.15, -0.85, 0], arml: [-1.5, 0.5, -1.5], forel: [-1.0, 0, -0.3], armr: [-0.5, 0, 0.35], forer: [-0.7, 0, 0], thighr: [-0.35, 0, 0], thighl: [0.3, 0, 0], shinl: [0.35, 0, 0] },
  hitL: { root: [0.12, 0, 0, 0, -0.08, 0.1], hips: [0.2, -0.5, 0], chest: [0.4, -0.95, -0.15], neck: [-0.3, 0.7, 0], arml: [-1.15, -0.9, 0.5], forel: [-0.15, 0, 0], armr: [0.7, 0, 0.5], thighr: [0.4, 0, 0], thighl: [-0.65, 0, 0], shinl: [0.5, 0, 0] },
  crouch: { root: [0.25, 0, 0, 0, -0.34, -0.1], hips: [0.2, 0, 0], chest: [0.35, 0, 0], neck: [-0.8, 0, 0], arml: [0.9, 0, -0.7], armr: [0.9, 0, 0.7], forel: [-0.5, 0, 0], forer: [-0.5, 0, 0], thighl: [-1.2, 0, 0], thighr: [-1.0, 0, 0], shinl: [1.6, 0, 0], shinr: [1.6, 0, 0] },
  leap: { root: [0.2, 0, 0], chest: [-0.3, 0, 0], neck: [-0.1, 0, 0], arml: [-2.9, 0, -0.5], armr: [-2.9, 0, 0.5], forel: [-0.6, 0, 0], forer: [-0.6, 0, 0], thighl: [0.6, 0, 0], thighr: [0.2, 0, 0], shinl: [0.8, 0, 0], shinr: [1.1, 0, 0] },
  land: { root: [0.35, 0, 0, 0, -0.38, 0], hips: [0.3, 0, 0], chest: [0.7, 0, 0], neck: [-0.7, 0, 0], arml: [-0.9, 0, -0.35], armr: [-0.9, 0, 0.35], thighl: [-1.3, 0, 0], thighr: [-0.8, 0, 0], shinl: [1.5, 0, 0], shinr: [1.5, 0, 0] },
};
const swipe = (e, k, right = true, o = {}) => k.strike(e, { back: right ? poses.backR : poses.backL, hit: right ? poses.hitR : poses.hitL, bone: right ? 'handr' : 'handl', wind: 0.78, reach: 1.75, arc: 1.15, lunge: 1.5, ...o });
function* leap(e, k) {
  const T = e.target, x0 = e.pos.x, z0 = e.pos.z; e.anim.to(poses.crouch, 0.4, ease.out); k.warn(e, T); let t = 0; while (t < 0.55) { const dt = yield; t += dt; k.face(e, yawTo(e.pos, T.pos), 7, dt); }
  const d = Math.min(6.5, flat(e.pos, T.pos)), tx = e.pos.x + Math.sin(e.yaw) * d, tz = e.pos.z + Math.cos(e.yaw) * d; e.markId = k.marks.mark('disc', tx, tz, 1.9, 0.62); e.anim.to(poses.leap, 0.2); t = 0;
  while (t < 0.62) { const dt = yield; t += dt; const q = Math.min(1, t / 0.62); k.push(e, (x0 + (tx - x0) * q) - e.pos.x, (z0 + (tz - z0) * q) - e.pos.z); e.hop = Math.sin(q * Math.PI) * 1.7; if (q > 0.72 && !e.down) { e.down = 1; e.anim.to(poses.land, 0.14); } }
  e.hop = 0; e.down = 0; e.markId = null; k.sweep(e, { reach: 1.9, dmg: 16, parry: false, knock: 5, tall: 0.9 }); k.fx.burst('dust', e.pos, { scale: 1.8, count: 1.6 }); k.fx.ring(e.pos, { color: 'danger', radius: 2.4, life: 0.35 }); yield* k.wait(0.6); e.anim.to(null, 0.4); yield* k.wait(0.3);
}
function* flurry(e, k) { if ((yield* swipe(e, k, true, { chain: true, hold: 0.05 })) === 'parry') return; yield* swipe(e, k, false, { wind: 0.62, recover: 0.65 }); }
export default {
  name: 'Husk', hp: 75, radius: 0.45, height: 1.85, speed: 3.1, dmg: 12, reach: 1.75, space: 3.6, rest: 1.7, gait: 2.5, topple: 'back', thick: 0.2, poise: 24, flinch: 0.4, essence: 5, scrap: 4, circle: 0.35, build, poses, skin: { moss: 0.55, mud: 0.55, bump: 0.035, scale: 1.1 },
  attacks: [{ run: (e, k) => swipe(e, k, Math.random() < 0.65), max: 2.6, weight: 3 }, { run: flurry, max: 2.5, weight: 1.6 }, { run: leap, min: 3, max: 6.5, weight: 1 }], siege: (e, k) => swipe(e, k, true, { parry: false, wind: 0.6 }),
  stop(e) { e.hop = 0; e.down = 0; },
  animate(e, A, w) { twoLegs(A, w, { stride: 0.55, bob: 0.08, arms: 0.35 }); const b = Math.sin(A.time * 1.7); A.set('chest', 0.3 + w * 0.12 + b * 0.03, 0, Math.sin(A.time * 0.9) * 0.05); A.set('hips', 0.1); A.set('neck', -0.28 + b * 0.05, Math.sin(A.time * 0.6) * 0.15 * (1 - w), Math.sin(A.time * 1.1) * 0.1); A.set('arml', -0.3, 0, -0.18 + b * 0.04); A.set('armr', -0.3, 0, 0.18 - b * 0.04); A.set('forel', -0.45); A.set('forer', -0.4); A.set('handl', -0.3); A.set('handr', -0.3); A.set('thighl', -0.18); A.set('thighr', -0.12); A.set('shinl', 0.3); A.set('shinr', 0.26); A.off[1] -= 0.05; const s = A.sway; A.set('rag', 0.1 + s.x * 0.9 + b * 0.05, 0, s.z * 0.6); A.set('rag2', s.x * 0.8 + 0.05 * Math.sin(A.time * 2.6)); A.off[1] += e.hop || 0; },
};
