// Brasshound: a dead machine's hunting dog, still running. Fast, always in pairs, and it prefers you alone.
import { PALETTE as P, ease } from '../../core/art.js';
import { stamp } from '../kit/great.js';
import { fourLegs } from '../kit/animator.js';
import { flat, yawTo } from '../mob.js';
const brass = [0.42, 1, 0], dark = [0.5, 0, 0.16], ceramic = [0.38, 0, 0];
export function build(R, bare = false) {
  const plate = bare ? [0.9, 0, 0.1] : brass, skin = bare ? P.bark : P.brass;
  R.bone('root', null, 0, 0, 0); R.bone('hip', 'root', 0, 0.98, -0.42); R.bone('chest', 'hip', 0, 1.0, 0.18); R.bone('neck', 'chest', 0, 1.1, 0.48); R.bone('head', 'neck', 0, 1.26, 0.78); R.bone('jaw', 'head', 0, 1.18, 0.86);
  R.tube([[0, 0.96, -0.62, 0.1, 'hip', 0.11], [0, 0.98, -0.42, 0.17, 'hip', 0.17], [0, 0.95, -0.1, 0.12, 'hip', 0.13], [0, 0.93, 0.2, 0.21, 'chest', 0.25], [0, 1.0, 0.44, 0.17, 'chest', 0.2], [0, 1.16, 0.64, 0.105, 'neck', 0.12], [0, 1.26, 0.8, 0.09, 'head', 0.09]], { sides: 12, sub: 4, col: P.ceramic, col2: P.ceramic, m: dark, ridge: 0.03, ridges: 6 });
  // Overlapping brass plates along the back, each one a raised crest.
  if (bare) { for (let i = 0; i < 7; i++) for (const s of [-1, 1]) R.tube([[0, 1.14, 0.36 - i * 0.1, 0.02, 'chest'], [s * 0.2, 1.0, 0.36 - i * 0.1, 0.024, 'chest'], [s * 0.1, 0.78, 0.4 - i * 0.1, 0.018, 'chest']], { sides: 5, col: P.bone, col2: P.bark, m: [0.8, 0, 0] }); for (let i = 0; i < 9; i++) R.spike([0, 1.14, 0.4 - i * 0.11], [0, 1.36 - Math.abs(i - 3) * 0.03, 0.22 - i * 0.12], 0.035, i < 5 ? 'chest' : 'hip', { col: P.bark }); }
  else for (let i = 0; i < 6; i++) { const f = i / 5, z = 0.42 - f * 0.98, y = 1.13 - Math.abs(f - 0.35) * 0.1 + (f < 0.2 ? 0.07 : 0), w = 0.235 - Math.abs(f - 0.2) * 0.12, b = z > 0 ? 'chest' : 'hip'; R.sheet(8, 4, (u, v) => { const a = (u - 0.5) * 2.7; return [Math.sin(a) * w * (1.02 - v * 0.06), y - 0.2 + Math.cos(a) * (0.23 + v * 0.045) + (Math.abs(u - 0.5) < 0.1 ? 0.05 * v : 0), z + 0.1 - v * 0.24]; }, { bone: b, col: P.brass, col2: P.brass, m: brass, thick: 0.022 }); }
  R.ring([0, 0.95, 0.2], 0.255, 0.02, 'chest', { ry: 0.03, col: P.brass, m: brass }); R.ring([0, 0.97, -0.4], 0.2, 0.016, 'hip', { col: P.brass, m: brass }); R.blob([0, 0.86, 0.3], [0.07, 0.06, 0.13], 'chest', { m: [0.5, 0, 1], col: P.danger });
  // A long skull with a split jaw.
  R.sheet(10, 8, (u, v) => { const a = (u - 0.5) * 3.3, k = 1 - v * 0.62 + Math.sin(v * 3.1) * 0.1; return [Math.sin(a) * 0.12 * k, 1.27 + Math.cos(a) * 0.105 * k - v * 0.08, 0.7 + v * 0.42]; }, { bone: 'head', col: bare ? P.bone : P.brass, m: plate, thick: 0.02 });
  R.tube([[0, 1.24, 0.72, 0.08, 'head'], [0, 1.2, 0.95, 0.055, 'head', 0.05], [0, 1.17, 1.1, 0.03, 'head']], { sides: 8, col: P.ceramic, m: dark }); R.tube([[0, 1.14, 0.78, 0.07, 'jaw', 0.035], [0, 1.11, 0.95, 0.05, 'jaw', 0.03], [0, 1.12, 1.08, 0.022, 'jaw']], { sides: 8, col: P.ceramic, m: ceramic });
  for (const s of [-1, 1]) {
    for (let i = 0; i < 4; i++) { R.spike([s * (0.05 - i * 0.006), 1.17, 0.9 + i * 0.05], [s * (0.05 - i * 0.006), 1.1 - (i === 3 ? 0.03 : 0), 0.915 + i * 0.05], 0.014, 'head', { col: P.bone, sub: 1 }); }
    R.blob([s * 0.085, 1.3, 0.86], [0.018, 0.02, 0.045], 'head', { m: [0.4, 0, 1], nu: 8, nv: 5 }); R.bone(s < 0 ? 'earl' : 'earr', 'head', s * 0.08, 1.34, 0.72); R.spike([s * 0.075, 1.32, 0.74], [s * 0.17, 1.52, 0.5], 0.042, s < 0 ? 'earl' : 'earr', { col: skin, m: plate, bend: [0, 0.04, 0] });
    for (const [n, z, y] of [['h', -0.44, 0.98], ['f', 0.26, 0.92]]) {
      const k = n + (s < 0 ? 'l' : 'r'), x = s * 0.17, hind = n === 'h'; R.bone(k + '1', hind ? 'hip' : 'chest', x, y, z); const kz = hind ? z + 0.16 : z - 0.06, ky = 0.58, az = hind ? z - 0.14 : z + 0.02, ay = 0.24; R.bone(k + '2', k + '1', x, ky, kz); R.bone(k + '3', k + '2', x, ay, az);
      R.tube([[x * 0.8, y + 0.04, z, 0.1, k + '1', 0.13], [x * 1.06, (y + ky) / 2, (z + kz) / 2, 0.075, k + '1', 0.1], [x, ky, kz, 0.04, k + '2']], { sides: 9, col: P.ceramic, m: dark, up: [0, 0, 1] }); R.tube([[x, ky, kz, 0.045, k + '2'], [x, (ky + ay) / 2, (kz + az) / 2, 0.034, k + '2', 0.045], [x, ay, az, 0.026, k + '3']], { sides: 8, col: skin, m: plate, up: [0, 0, 1] }); R.tube([[x, ay, az, 0.028, k + '3'], [x, 0.08, az + 0.03, 0.026, k + '3'], [x, 0.035, az + 0.09, 0.045, k + '3', 0.032]], { sides: 7, col: P.ceramic, m: ceramic, up: [0, 0, 1] });
      R.ring([x, ky, kz], 0.047, 0.014, k + '2', { rot: [0, Math.PI / 2, 0], n: 12, col: skin, m: plate }); R.sheet(6, 4, (u, v) => { const a = (u - 0.5) * 2.4; return [x + s * (0.035 + Math.cos(a) * 0.07), y + 0.08 - v * 0.3, z + Math.sin(a) * 0.12 * (1 - v * 0.45) + (kz - z) * v * 0.7]; }, { bone: k + '1', col: skin, m: plate, thick: 0.018 });
      for (const q of [-1, 0, 1]) R.spike([x + q * 0.025, 0.04, az + 0.1], [x + q * 0.04, 0.01, az + 0.2], 0.018, k + '3', { col: P.bone, sub: 1 });
    }
  }
  for (let i = 0; i < 5; i++) R.bone('t' + i, i ? 't' + (i - 1) : 'hip', 0, 1.02 + i * 0.04, -0.62 - i * 0.15); R.tube([[0, 1.0, -0.58, 0.045, 't0'], [0, 1.06, -0.77, 0.034, 't1'], [0, 1.1, -0.92, 0.028, 't2'], [0, 1.14, -1.07, 0.024, 't3'], [0, 1.18, -1.22, 0.02, 't4'], [0, 1.26, -1.4, 0.03, 't4', 0.01]], { sides: 7, col: skin, m: plate, ridge: 0.12, ridges: 4 });
}
const poses = {
  limp: { hip: [0, 0.12, 0], chest: [0, -0.15, 0], neck: [0.2, 0.15, 0], head: [0.1, 0, 0.2], jaw: [0.35, 0, 0], fl1: [-0.6, 0, 0], fr1: [-0.25, 0, 0], hl1: [0.45, 0, 0], hr1: [0.2, 0, 0], fl2: [0.9, 0, 0], fr2: [0.5, 0, 0], hl2: [0.7, 0, 0], hr2: [0.4, 0, 0] },
  reel: { root: [0, 0, 0.35, 0, -0.16, 0], hip: [0, 0.3, 0.2], chest: [-0.1, -0.5, 0], neck: [-0.5, -0.4, 0], head: [0.4, 0, 0.4], jaw: [0.6, 0, 0], fl1: [-0.8, 0, 0], fr1: [0.4, 0, 0], fr2: [0.7, 0, 0] },
  fall: { root: [0, 0, 1.45, 0, -0.66, 0], neck: [0.4, 0.3, 0], fl1: [-0.7, 0, 0], fr1: [-0.3, 0, 0], hl1: [0.6, 0, 0], hr1: [0.3, 0, 0], fl2: [1, 0, 0], hl2: [0.8, 0, 0] },
  coil: { root: [-0.12, 0, 0, 0, -0.3, -0.16], chest: [0.2, 0, 0], neck: [0.1, 0, 0], head: [-0.35, 0, 0], jaw: [0.5, 0, 0], hl1: [-0.75, 0, 0], hr1: [-0.75, 0, 0], hl2: [1.2, 0, 0], hr2: [1.2, 0, 0], hl3: [-0.6, 0, 0], hr3: [-0.6, 0, 0], fl1: [-0.7, 0, -0.1], fr1: [-0.7, 0, 0.1], fl2: [0.9, 0, 0], fr2: [0.9, 0, 0], t0: [0.7, 0, 0], t2: [0.4, 0, 0], earl: [-0.5, 0, 0], earr: [-0.5, 0, 0] },
  bite: { root: [-0.15, 0, 0, 0, 0.18, 0.1], chest: [-0.1, 0, 0], neck: [-0.1, 0, 0], head: [-0.2, 0, 0], jaw: [0.9, 0, 0], fl1: [-1.3, 0, 0], fr1: [-1.1, 0, 0], fl2: [0.3, 0, 0], fr2: [0.5, 0, 0], hl1: [0.9, 0, 0], hr1: [0.8, 0, 0], hl2: [0.2, 0, 0], hr2: [0.2, 0, 0] },
  snap: { neck: [0.25, 0.3, 0], head: [0.15, 0, 0.35], jaw: [0, 0, 0] },
};
function* lunge(e, k) {
  // The partner attacks from the far side a beat later, so a pair has to be read as one.
  const mate = k.live.find((o) => o !== e && o.kind === 'brasshound' && !o.act && !(o.stagger > 0) && o.target === e.target && flat(o.pos, e.target.pos) < 8); if (mate && !e.second) { mate.second = true; mate.slot = e.target; mate.cd = 0; mate.act = (function* () { yield* k.wait(0.5); yield* lunge(mate, k); })(); }
  yield* k.strike(e, { back: poses.coil, hit: poses.bite, bone: 'head', tip: [0, 0, 0.3], wind: 0.62, snap: 0.17, lunge: 4.4, reach: 1.3, arc: 1.0, turn: 9, hold: 0.12, recover: 0.35, star: 0.8 }); e.second = false; if (e.reeling) return;
  // Spring clear again, off to one side.
  const T = e.target; let t = 0; e.anim.to(null, 0.2); while (T && t < 0.55) { const dt = yield; t += dt; const y = yawTo(T.pos, e.pos) + e.side * 0.9; k.push(e, Math.sin(y) * 7 * dt, Math.cos(y) * 7 * dt); k.face(e, y, 14, dt); }
}
function* run(e, k) { // A straight charge down a marked lane.
  const T = e.target; e.anim.to(poses.coil, 0.35); let t = 0; while (t < 0.25) { const dt = yield; t += dt; k.face(e, yawTo(e.pos, T.pos), 12, dt); } const len = 9; k.warn(e, T); e.markId = k.marks.mark('lane', e.pos.x, e.pos.z, len, 0.6, { yaw: e.yaw, w: 0.8 }); yield* k.wait(0.6);
  e.anim.to(null, 0.1); const seen = new Set(); t = 0; while (t < 0.62) { const dt = yield; t += dt; k.go(e, len / 0.62, dt); k.sweep(e, { reach: 0.8, seen, parry: false, dmg: 15, knock: 5 }); } e.markId = null; k.fx.burst('spark', e.pos, { count: 0.7 }); yield* k.wait(0.35);
}
const hound = {
  name: 'Brasshound', hp: 65, radius: 0.5, height: 1.35, speed: 6.4, dmg: 11, reach: 1.3, space: 5.2, rest: 1.5, gait: 1.5, topple: 'side', thick: 0.2, poise: 26, flinch: 0.45, essence: 6, scrap: 7, circle: 0.75, turn: 9, build, poses, skin: { moss: 0.35, mud: 0.4, bump: 0.02, scale: 1.4 },
  attacks: [{ run: stamp(poses.bite, poses.coil), max: 7, weight: 1.6, big: true }, { run: lunge, max: 5, weight: 3 }, { run, min: 4, max: 9, weight: 1.2 }], siege: (e, k) => k.strike(e, { back: poses.coil, hit: poses.bite, bone: 'head', wind: 0.5, reach: 1.3, arc: 1, parry: false }), stop(e) { e.second = false; },
  animate(e, A, w, dt, k) { fourLegs(A, w, Math.min(1, w * 1.1), { stride: 0.75, bob: 0.07 }); const s = A.sway, b = Math.sin(A.time * 2.1); A.set('chest', -0.03, Math.sin(A.time * 0.8) * 0.06); A.set('neck', 0.12 + b * 0.03 + w * 0.15, Math.sin(A.time * 0.7) * 0.2 * (1 - w)); A.set('head', -0.05, 0, Math.sin(A.time * 1.9) * 0.05); A.set('jaw', 0.12 + 0.06 * Math.sin(A.time * 6)); for (let i = 0; i < 5; i++) A.set('t' + i, (i ? 0.12 : 0.1) - s.x * 0.15, s.z * 0.35 + Math.sin(A.time * 3 - i * 0.7) * 0.13); A.set('earl', s.x * -0.3); A.set('earr', s.x * -0.3); },
};
export default hound;
// Runner: what is left when the brass falls off. It ignores buildings and players and goes straight for the Heart.
export const runner = { ...hound, name: 'Runner', hp: 34, radius: 0.42, height: 1.15, speed: 7.2, dmg: 9, essence: 4, scrap: 3, runs: true, poise: 14, flinch: 0.7, build: (R) => build(R, true), skin: { moss: 0.5, mud: 0.6, bump: 0.035, scale: 1.4 }, siege: (e, k) => k.strike(e, { back: poses.coil, hit: poses.bite, bone: 'head', wind: 0.45, reach: 1.3, arc: 1.2, parry: false }) };
