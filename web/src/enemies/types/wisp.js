// Wisp: a stolen lamp that thinks it is a star. Keeps its distance and throws slow embers. Block them, or send them back with a mirror.
import { PALETTE as P, ease } from '../../core/art.js';
import { yawTo, flat } from '../mob.js';
import * as THREE from 'three';
const brass = [0.42, 1, 0], V = new THREE.Vector3(), D = new THREE.Vector3();
export function build(R) {
  const y = 1.45; R.bone('root', null, 0, 0, 0); R.bone('body', 'root', 0, y, 0); R.bone('ringa', 'body', 0, y, 0); R.bone('ringb', 'body', 0, y, 0);
  R.blob([0, y, 0], [0.13, 0.16, 0.13], 'body', { m: [0.5, 0, 1], noise: 0.25 }); // the ember heart
  R.sheet(14, 5, (u, v) => { const a = u * 6.283, w = 0.07 + Math.sin(v * 1.45) * 0.2; return [Math.sin(a) * w, y + 0.36 - v * v * 0.16 + (Math.abs(Math.sin(a * 3)) > 0.97 ? 0.02 : 0), Math.cos(a) * w]; }, { wrapU: true, bone: 'body', col: P.brass, col2: P.stoneDark, m: brass, thick: 0.02 }); R.ring([0, y + 0.44, 0], 0.06, 0.016, 'body', { col: P.brass, m: brass, n: 14 }); R.spike([0, y + 0.36, 0], [0.05, y + 0.62, -0.08], 0.05, 'body', { col: P.bark, m: [0.88, 0, 0.1] });
  for (let i = 0; i < 6; i++) { const a = i * 1.047, s = Math.sin(a), c = Math.cos(a); R.tube([[s * 0.24, y + 0.2, c * 0.24, 0.016, 'body'], [s * 0.27, y, c * 0.27, 0.019, 'body'], [s * 0.17, y - 0.22, c * 0.17, 0.018, 'body'], [s * 0.03, y - 0.33, c * 0.03, 0.014, 'body']], { sides: 6, col: P.brass, col2: P.stoneDark, m: brass }); R.spike([s * 0.26, y + 0.19, c * 0.26], [s * 0.42, y + 0.3, c * 0.42], 0.028, 'body', { col: P.stoneDark, m: brass, sub: 1 }); }
  R.ring([0, y, 0], 0.46, 0.02, 'ringa', { rot: [Math.PI / 2, 0, 0], from: 0.4, to: 5.4, n: 28, col: P.brass, m: brass, ry: 0.034 }); R.ring([0, y, 0], 0.58, 0.014, 'ringb', { rot: [0.5, 0, 0], from: 0, to: 3.7, n: 24, col: P.ceramic, m: [0.4, 0, 0.35], ry: 0.028 }); for (let i = 0; i < 3; i++) { const a = 1 + i * 1.6; R.spike([Math.cos(a) * 0.46, y, Math.sin(a) * 0.46], [Math.cos(a) * 0.64, y, Math.sin(a) * 0.64], 0.035, 'ringa', { col: P.brass, m: brass, sub: 1 }); }
  for (let j = 0; j < 7; j++) { const a = j * 0.898, n = 4; for (let i = 0; i < n; i++) R.bone(`w${j}${i}`, i ? `w${j}${i - 1}` : 'body', Math.sin(a) * (0.1 + i * 0.02), y - 0.28 - i * 0.2, Math.cos(a) * (0.1 + i * 0.02)); R.tube(Array.from({ length: n + 1 }, (_, i) => [Math.sin(a) * (0.09 + i * 0.02), y - 0.26 - i * (0.17 + (j % 3) * 0.035), Math.cos(a) * (0.09 + i * 0.02), 0.026 * (1 - i / (n + 0.7)), `w${j}${Math.min(i, n - 1)}`]), { sides: 5, col: P.bark, col2: P.stoneDark, m: [0.8, 0, j % 2 ? 0.4 : 0.1], up: [0, 0, 1] }); }
}
const poses = { reel: { root: [0.5, 0, 0.6, 0, -0.5, 0], ringa: [0.9, 0, 0.3] }, fall: { root: [0.8, 0, 0.9, 0, -1.1, 0] }, gather: { root: [-0.35, 0, 0, 0, 0.2, -0.15] }, throw: { root: [0.55, 0, 0, 0, -0.1, 0.3] } };
function* shot(e, k, n = 1) {
  const T = e.target; e.anim.to(poses.gather, 0.6); k.warn(e, T); let t = 0; while (t < 0.85) { const dt = yield; t += dt; e.fury = 1 + t * 3.2; e.spin = 1 + t * 5; k.face(e, yawTo(e.pos, T.pos), 9, dt); }
  for (let i = 0; i < n; i++) { e.anim.to(poses.throw, 0.09, ease.out); e.anim.world('body', V, 0, 0, 0.3); D.copy(T.pos); D.y += 1.05; D.sub(V).setLength(n > 1 ? 10.5 : 9.5); if (n > 1) D.applyAxisAngle(UP, (i - (n - 1) / 2) * 0.16); k.marks.flash(V, 0.7, null, 0.2); k.shoot({ pos: V, vel: D, source: e, amount: 12 * e.power, turn: 0.7, target: T, glow: 0.55, life: 4 }); k.fx.burst('ember', V, { count: 0.5 }); yield* k.wait(0.26); } e.fury = 0.6; e.anim.to(null, 0.5); yield* k.wait(0.6); e.fury = 1; e.spin = 1;
}
const UP = new THREE.Vector3(0, 1, 0);
function* slip(e, k) { // Too close: fold up and reappear further away.
  const T = e.target, y = yawTo(T.pos, e.pos) + (Math.random() - 0.5) * 1.4; V.copy(e.pos).y += 1.4; k.fx.burst('ember', V, { count: 1.2 }); e.fury = 3; e.invuln = 0.3; let t = 0; while (t < 0.3) { const dt = yield; t += dt; k.push(e, Math.sin(y) * 19 * dt, Math.cos(y) * 19 * dt); } e.fury = 1; k.fx.burst('ember', V.copy(e.pos).setY(e.pos.y + 1.4), { count: 0.6 }); yield* k.wait(0.45);
}
export default {
  name: 'Wisp', hp: 48, radius: 0.5, height: 1.9, speed: 3.4, dmg: 12, reach: 1.6, space: 8.5, rest: 1.7, gait: 1, poise: 15, flinch: 0.8, essence: 6, scrap: 5, circle: 0.6, turn: 7, build, poses, skin: { moss: 0.3, mud: 0, bump: 0.015, scale: 1.6 },
  attacks: [{ run: slip, max: 2.6, weight: 5, free: true }, { run: (e, k) => shot(e, k), min: 2.6, max: 16, weight: 3, free: true }, { run: (e, k) => shot(e, k, 3), min: 2.6, max: 14, weight: 1.2, free: true }], siege: (e, k) => shot(e, k), stop(e) { e.fury = 1; e.spin = 1; },
  animate(e, A, w, dt) { const s = A.sway; e.roll = (e.roll || 0) + dt * (e.spin || 1); A.off[1] += Math.sin(A.time * 1.9) * 0.12; A.set('root', s.x * 0.35, 0, -s.z * 0.35); A.set('ringa', Math.sin(A.time) * 0.25, e.roll * 1.3, 0.2); A.set('ringb', 0.4, -e.roll * 0.9, Math.sin(A.time * 0.8) * 0.4); for (let j = 0; j < 7; j++) for (let i = 0; i < 4; i++) A.set(`w${j}${i}`, s.x * 0.4 + Math.sin(A.time * 2.1 - i * 0.8 + j) * 0.13, 0, s.z * 0.4 + Math.cos(A.time * 1.7 - i * 0.8 + j * 1.7) * 0.13); },
  glow(e, k) { if (e.age < 0.3) return; e.anim.world('body', V); k.marks.dot(V, 0.85 + 0.06 * Math.sin(e.anim.time * 9), P.danger, 0.75 * (e.fury ?? 1)); },
};
