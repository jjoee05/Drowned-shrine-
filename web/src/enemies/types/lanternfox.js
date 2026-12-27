// Lantern Fox: a marsh spirit that lies. It draws back, waits for you to flinch, and only strikes after the star. Teaches patience.
import { PALETTE as P, ease } from '../../core/art.js';
import { stamp } from '../kit/great.js';
import { fourLegs } from '../kit/animator.js';
import { yawTo } from '../mob.js';
import * as THREE from 'three';
const fur = [0.92, 0, 0], russet = P.gold.clone().lerp(P.bark, 0.42), V = new THREE.Vector3();
export function build(R) {
  R.bone('root', null, 0, 0, 0); R.bone('hip', 'root', 0, 1.0, -0.4); R.bone('chest', 'hip', 0, 1.0, 0.16); R.bone('neck', 'chest', 0, 1.06, 0.4); R.bone('head', 'neck', 0, 1.2, 0.68); R.bone('jaw', 'head', 0, 1.14, 0.78);
  R.tube([[0, 1.0, -0.58, 0.09, 'hip', 0.1], [0, 1.0, -0.4, 0.15, 'hip', 0.16], [0, 1.0, -0.1, 0.125, 'hip', 0.14], [0, 0.96, 0.18, 0.165, 'chest', 0.22], [0, 1.03, 0.4, 0.15, 'chest', 0.19], [0, 1.12, 0.55, 0.12, 'neck', 0.135], [0, 1.2, 0.68, 0.1, 'head', 0.1]], { sides: 12, sub: 4, col: russet, col2: P.bone, m: fur, noise: 0.1 });
  // Ruff and spine of swept-back tufts.
  for (let i = 0; i < 26; i++) { const a = i * 2.4, f = (i % 13) / 13, z = 0.6 - f * 0.4, rad = 0.13 + f * 0.06, y = 1.13 - f * 0.1, x = Math.sin(a) * rad, yy = y + Math.cos(a) * rad * 1.1; R.spike([x, yy, z], [x * 1.9, yy + Math.cos(a) * 0.06 - 0.05, z - 0.24], 0.045, f < 0.5 ? 'neck' : 'chest', { col: Math.cos(a) > -0.2 ? russet : P.bone, col2: P.bark, m: fur, bend: [x * 0.4, 0.03, 0] }); }
  for (let i = 0; i < 9; i++) { const f = i / 8; R.spike([0, 1.13 + Math.sin(f * 3) * 0.02, 0.24 - f * 0.78], [0, 1.27 - f * 0.05, 0.02 - f * 0.86], 0.05, f < 0.35 ? 'chest' : 'hip', { col: P.bark, col2: russet, m: fur }); }
  // A carved bone mask with thin gold lines of light. Behind it there is only fire.
  R.blob([0, 1.215, 0.74], [0.095, 0.09, 0.13], 'head', { m: [0.8, 0, 1], nu: 10, nv: 7 });
  R.sheet(18, 16, (u, v) => { const a = (u - 0.5) * 3.0, side = Math.abs(u - 0.5) * 2, k = v < 0.42 ? 1 - (0.42 - v) * 0.25 : 1 - Math.pow((v - 0.42) / 0.58, 0.85) * 0.78, slit = Math.abs(side - 0.44) < 0.17 && Math.abs(v - (0.36 - (side - 0.44) * 0.3)) < 0.05 ? 0.03 : 0, ridge = side < 0.1 ? 0.012 : 0, r = 0.135 * k + ridge - slit; return [Math.sin(a) * r, 1.24 + Math.cos(a) * r * 0.82 - v * 0.11, 0.64 + v * 0.4]; }, { bone: 'head', col: P.bone, col2: P.bone, shade: (u, v) => (Math.abs(Math.abs(u - 0.5) * 2 - 0.44) < 0.05 ? 1 : 0), m: [0.6, 0, 0.18], thick: 0.018 });
  R.tube([[0, 1.14, 0.72, 0.07, 'jaw', 0.04], [0, 1.09, 0.88, 0.042, 'jaw', 0.026], [0, 1.09, 0.98, 0.016, 'jaw']], { sides: 7, col: P.bark, m: fur });
  for (const s of [-1, 1]) {
    const E = s < 0 ? 'earl' : 'earr'; R.bone(E, 'head', s * 0.08, 1.3, 0.66); R.sheet(4, 5, (u, v) => [s * (0.09 + v * 0.11 + (u - 0.5) * 0.17 * (1 - v * v)), 1.27 + v * 0.36, 0.66 - v * 0.09 + Math.sin(u * 3.14) * -0.05 * (1 - v)], { bone: E, col: P.bark, col2: russet, thick: 0.02, m: fur, shade: (u, v) => 1 - v }); R.blob([s * 0.075, 1.285, 0.835], [0.032, 0.014, 0.026], 'head', { m: [0.5, 0, 1], nu: 8, nv: 5 });
    for (const [n, z, y] of [['h', -0.42, 1.0], ['f', 0.22, 0.94]]) { const k = n + (s < 0 ? 'l' : 'r'), x = s * 0.12, hind = n === 'h', kz = hind ? z + 0.14 : z - 0.05, az = hind ? z - 0.14 : z + 0.02, ky = 0.6, ay = 0.27; R.bone(k + '1', hind ? 'hip' : 'chest', x, y, z); R.bone(k + '2', k + '1', x, ky, kz); R.bone(k + '3', k + '2', x, ay, az); R.tube([[x * 0.7, y + 0.03, z, 0.09, k + '1', 0.13], [x * 1.05, (y + ky) / 2, (z + kz) / 2, 0.062, k + '1', 0.088], [x, ky, kz, 0.037, k + '2'], [x, (ky + ay) / 2, (kz + az) / 2, 0.028, k + '2'], [x, ay, az, 0.024, k + '3'], [x, 0.08, az + 0.03, 0.022, k + '3'], [x, 0.03, az + 0.09, 0.036, k + '3', 0.026]], { sides: 8, col: russet, col2: P.bark, m: fur, up: [0, 0, 1], along: true }); R.spike([x, y - 0.12, z - 0.07], [x * 1.1, y - 0.4, z - 0.24], 0.05, k + '1', { col: P.bone, col2: russet, m: fur }); }
  }
  // The tail carries a paper lantern on a curl of brass.
  const tl = [[1.02, -0.6], [1.1, -0.8], [1.28, -0.98], [1.52, -1.06], [1.76, -1.0], [1.92, -0.84]]; tl.forEach(([y, z], i) => R.bone('t' + i, i ? 't' + (i - 1) : 'hip', 0, y, z)); R.tube(tl.map(([y, z], i) => [0, y, z, [0.06, 0.13, 0.17, 0.145, 0.085, 0.025][i], 't' + i]), { sides: 10, sub: 4, col: russet, col2: P.bark, m: fur, noise: 0.2, up: [1, 0, 0] });
  for (let i = 0; i < 26; i++) { const a = i * 2.4, k = 1 + (i % 4), [y, z] = tl[k]; R.spike([Math.sin(a) * 0.1, y, z + Math.cos(a) * 0.1], [Math.sin(a) * 0.23, y + 0.2, z + Math.cos(a) * 0.2 - 0.02], 0.06, 't' + k, { col: russet, col2: P.bark, m: fur }); }
  R.bone('lamp', 't5', 0, 1.95, -0.76); R.tube([[0, 1.9, -0.85, 0.016, 't5'], [0, 2.0, -0.76, 0.014, 't5'], [0, 1.95, -0.68, 0.012, 'lamp']], { sides: 6, col: P.brass, m: [0.4, 1, 0] }); R.tube([[0, 1.92, -0.68, 0.03, 'lamp'], [0, 1.87, -0.68, 0.085, 'lamp'], [0, 1.77, -0.68, 0.105, 'lamp'], [0, 1.67, -0.68, 0.08, 'lamp'], [0, 1.63, -0.68, 0.03, 'lamp']], { sides: 10, col: P.sun, m: [0.7, 0, 1], up: [0, 0, 1] }); for (const y of [1.92, 1.63]) R.ring([0, y, -0.68], 0.045, 0.014, 'lamp', { rot: [Math.PI / 2, 0, 0], n: 12, col: P.brass, m: [0.4, 1, 0] }); for (let i = 0; i < 5; i++) { const a = i * 1.257; R.tube([[Math.sin(a) * 0.04, 1.92, -0.68 + Math.cos(a) * 0.04, 0.008, 'lamp'], [Math.sin(a) * 0.112, 1.77, -0.68 + Math.cos(a) * 0.112, 0.009, 'lamp'], [Math.sin(a) * 0.04, 1.63, -0.68 + Math.cos(a) * 0.04, 0.008, 'lamp']], { sides: 4, col: P.brass, m: [0.4, 1, 0] }); }
}
const poses = {
  limp: { hip: [0, 0.1, 0], chest: [0, -0.12, 0], neck: [0.25, 0.1, 0], head: [0.2, 0, 0], fl1: [-0.5, 0, 0], fr1: [-0.2, 0, 0], hl1: [0.4, 0, 0], hr1: [0.15, 0, 0], fl2: [0.8, 0, 0], fr2: [0.5, 0, 0], hl2: [0.6, 0, 0], hr2: [0.3, 0, 0], t0: [-0.3, 0, 0], t1: [-0.4, 0, 0], t2: [-0.4, 0, 0] },
  reel: { root: [0, 0, 0.3, 0, -0.18, 0], hip: [0, 0.4, 0.1], chest: [-0.1, -0.6, 0], neck: [-0.5, -0.3, 0], head: [0.5, 0, 0.5], jaw: [0.4, 0, 0], fr1: [0.4, 0, 0], fr2: [0.8, 0, 0] },
  fall: { root: [0, 0, 1.4, 0, -0.75, 0], neck: [0.5, 0, 0], head: [0.4, 0, 0], fl1: [-0.6, 0, 0], hl1: [0.5, 0, 0], fl2: [1, 0, 0], t1: [-0.5, 0, 0], t2: [-0.6, 0, 0] },
  bow: { root: [0.28, 0, 0, 0, -0.16, -0.12], chest: [0.12, 0, 0], neck: [0.25, 0, 0], head: [-0.75, 0, 0.12], fl1: [-0.95, 0, -0.1], fr1: [-0.95, 0, 0.1], fl2: [0.4, 0, 0], fr2: [0.4, 0, 0], hl1: [-0.25, 0, 0], hr1: [-0.25, 0, 0], t0: [0.35, 0, 0], t2: [-0.2, 0, 0], earl: [-0.7, 0, 0], earr: [-0.7, 0, 0] },
  tilt: { root: [0.1, 0, 0, 0, -0.05, -0.1], neck: [-0.1, 0.3, 0], head: [-0.1, 0, 0.75], earl: [0.1, 0, 0], earr: [0.1, 0, 0], fl1: [-0.5, 0, 0], fl2: [1.4, 0, 0], fl3: [0.6, 0, 0] },
  pounce: { root: [-0.2, 0, 0, 0, 0.25, 0.1], chest: [-0.15, 0, 0], head: [-0.1, 0, 0], jaw: [0.8, 0, 0], fl1: [-1.4, 0, 0], fr1: [-1.25, 0, 0], fl2: [0.2, 0, 0], fr2: [0.35, 0, 0], hl1: [1, 0, 0], hr1: [0.85, 0, 0], t0: [-0.4, 0, 0] },
  fling: { root: [0.3, 0, 0, 0, -0.1, 0], hip: [0.2, 0, 0], neck: [-0.3, 0, 0], t0: [0.7, 0, 0], t1: [0.4, 0, 0], t2: [0.35, 0, 0], t3: [0.3, 0, 0] }, coil: { root: [-0.15, 0, 0, 0, -0.12, -0.1], neck: [0.2, 0, 0], t0: [-0.5, 0, 0], t1: [-0.4, 0, 0], t2: [-0.4, 0, 0] },
};
function* trick(e, k) {
  const T = e.target, lies = e.lastLie ? 0 : Math.random() < 0.72 ? 1 + (Math.random() < 0.3) : 0; e.lastLie = lies > 0;
  for (let i = 0; i < lies; i++) { // The same draw back, but no star. Then it hops aside and tilts its head at you.
    e.anim.to(poses.bow, 0.3); let t = 0; while (t < 0.48) { const dt = yield; t += dt; k.face(e, yawTo(e.pos, T.pos), 7, dt); }
    e.side = -e.side; const y = yawTo(e.pos, T.pos) + e.side * 1.5; e.anim.to(poses.tilt, 0.22); t = 0; while (t < 0.32) { const dt = yield; t += dt; e.hop = Math.sin(t / 0.32 * Math.PI) * 0.45; k.push(e, Math.sin(y) * 5.5 * dt, Math.cos(y) * 5.5 * dt); k.face(e, yawTo(e.pos, T.pos), 12, dt); } e.hop = 0; k.fx.burst('dust', e.pos, { count: 0.6 }); yield* k.wait(0.22 + Math.random() * 0.25);
  }
  yield* k.strike(e, { back: poses.bow, hit: poses.pounce, bone: 'head', tip: [0, 0, 0.35], wind: 0.66, snap: 0.15, lunge: 3.4, reach: 1.35, arc: 1, turn: 8, recover: 0.6 });
}
function* ember(e, k) {
  const T = e.target; e.anim.to(poses.coil, 0.45); k.warn(e, T); let t = 0; while (t < 0.6) { const dt = yield; t += dt; e.fury = 1 + t * 3; k.face(e, yawTo(e.pos, T.pos), 8, dt); } e.anim.to(poses.fling, 0.14); yield* k.wait(0.08); e.fury = 0.5; e.anim.world('lamp', V, 0, -0.18, 0.08);
  for (let i = -1; i <= 1; i++) { const y = yawTo(V, T.pos) + i * 0.24; k.shoot({ pos: V, vel: new THREE.Vector3(Math.sin(y) * 9, 3.2, Math.cos(y) * 9), source: e, amount: 8 * e.power, gravity: 7, turn: i ? 0 : 0.8, target: T, glow: 0.42 }); } yield* k.wait(0.3); e.anim.to(null, 0.4); yield* k.wait(0.3); e.fury = 1;
}
export default {
  name: 'Lantern Fox', hp: 85, radius: 0.48, height: 1.45, speed: 5.2, dmg: 14, reach: 1.35, space: 5, rest: 2, gait: 1.7, topple: 'side', thick: 0.14, poise: 30, flinch: 0.4, essence: 7, scrap: 4, circle: 0.7, turn: 8, build, poses, skin: { moss: 0, mud: 0.45, bump: 0.02, scale: 1.8, rimGain: 0.16 },
  attacks: [{ run: stamp(poses.pounce, poses.bow), max: 7, weight: 1.6, big: true }, { run: trick, max: 4.8, weight: 3 }, { run: ember, min: 4.5, max: 12, weight: 1.6, free: true }], stop(e) { e.hop = 0; e.fury = 1; },
  siege: (e, k) => k.strike(e, { back: poses.bow, hit: poses.pounce, bone: 'head', wind: 0.6, reach: 1.35, arc: 1, parry: false }),
  animate(e, A, w) { fourLegs(A, w, Math.min(1, w), { stride: 0.65, bob: 0.06 }); const s = A.sway, b = Math.sin(A.time * 1.8); A.set('neck', b * 0.04 - 0.12 + w * 0.2, Math.sin(A.time * 0.6) * 0.25 * (1 - w)); A.set('head', -w * 0.25, 0, Math.sin(A.time * 0.9) * 0.14 * (1 - w)); A.set('earl', Math.sin(A.time * 5) > 0.93 ? -0.4 : 0); A.set('earr', Math.sin(A.time * 4.3 + 2) > 0.94 ? -0.4 : 0); for (let i = 0; i < 6; i++) A.set('t' + i, s.x * -0.16 - w * 0.1 + Math.sin(A.time * 1.6 - i * 0.6) * 0.06, 0, s.z * 0.2 + Math.sin(A.time * 1.2 - i * 0.7) * 0.12); A.set('lamp', s.x * 0.6 + Math.sin(A.time * 2.2) * 0.12, 0, s.z * -0.8); A.off[1] += e.hop || 0; },
  glow(e, k) { if (e.age < 0.4) return; e.anim.world('lamp', V, 0, -0.18, 0.08); k.marks.dot(V, 0.75 + 0.05 * Math.sin(e.anim.time * 7), P.danger, 0.9 * (e.fury ?? 1)); },
};
