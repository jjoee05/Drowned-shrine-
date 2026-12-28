// Poses are { bone: [x, y, z] } in radians, with root: [x, y, z, dx, dy, dz]. Each frame a gait writes the base layer,
// and to() eases named bones towards a key pose on top of it. Bones a pose leaves out keep following the gait.
import { ease, damp } from '../../core/art.js';
export function animator(model) {
  const n = model.bones.length, base = new Float32Array(n * 3), val = new Float32Array(n * 3), from = new Float32Array(n * 3), goal = new Float32Array(n * 3), w = new Float32Array(n), w0 = new Float32Array(n), w1 = new Float32Array(n), more = new Float32Array(n * 3), off = [0, 0, 0], ov = [0, 0, 0], o0 = [0, 0, 0], o1 = [0, 0, 0];
  let t = 1, dur = 1, fn = ease.out; const sw = { x: 0, z: 0, vx: 0, vz: 0, lx: 0, lz: 0, ly: 0 };
  const A = {
    off, phase: Math.random() * 6, time: Math.random() * 10, sway: sw,
    set(b, x, y = 0, z = 0) { const i = model.at[b] * 3; base[i] += x; base[i + 1] += y; base[i + 2] += z; },
    // Added on top of everything, poses included: blows, falls.
    add(b, x, y = 0, z = 0) { const i = model.at[b] * 3; more[i] += x; more[i + 1] += y; more[i + 2] += z; }, has: (b) => model.at[b] !== undefined,
    // pose null returns to the gait.
    to(pose, sec = 0.2, e = ease.inOut) {
      t = 0; dur = Math.max(0.001, sec); fn = e; from.set(val); w0.set(w); o0[0] = ov[0]; o0[1] = ov[1]; o0[2] = ov[2]; o1[0] = o1[1] = o1[2] = 0;
      for (let i = 0; i < n; i++) { const p = pose?.[model.bones[i].name]; w1[i] = p ? 1 : 0; for (let k = 0; k < 3; k++) goal[i * 3 + k] = p ? p[k] : val[i * 3 + k]; if (p && w[i] < 0.01) for (let k = 0; k < 3; k++) from[i * 3 + k] = p[k]; }
      const r = pose?.root; if (r?.length > 3) { o1[0] = r[3]; o1[1] = r[4]; o1[2] = r[5]; }
    },
    begin(dt) { base.fill(0); more.fill(0); off[0] = off[1] = off[2] = 0; A.time += dt; },
    // Feeds the loose parts: tails, ears and rags trail behind the way the body moves and turns.
    drag(e, dt) { if (dt <= 0) return; const c = Math.cos(e.yaw), s = Math.sin(e.yaw), dx = (e.pos.x - sw.lx) / dt, dz = (e.pos.z - sw.lz) / dt, dy = Math.atan2(Math.sin(e.yaw - sw.ly), Math.cos(e.yaw - sw.ly)) / dt; sw.lx = e.pos.x; sw.lz = e.pos.z; sw.ly = e.yaw; const f = Math.max(-9, Math.min(9, dx * s + dz * c)), r = Math.max(-9, Math.min(9, dx * c - dz * s + dy * 1.2)); sw.vx += ((f * 0.07 - sw.x) * 90 - sw.vx * 9) * Math.min(dt, 0.033); sw.x += sw.vx * Math.min(dt, 0.033); sw.vz += ((r * 0.07 - sw.z) * 90 - sw.vz * 9) * Math.min(dt, 0.033); sw.z += sw.vz * Math.min(dt, 0.033); },
    end(dt) {
      t = Math.min(1, t + dt / dur); const k = fn(t); for (let i = 0; i < 3; i++) ov[i] = o0[i] + (o1[i] - o0[i]) * k;
      for (let i = 0; i < n; i++) { w[i] = w0[i] + (w1[i] - w0[i]) * Math.max(0, Math.min(1, k)); const j = i * 3; for (let q = 0; q < 3; q++) val[j + q] = from[j + q] + (goal[j + q] - from[j + q]) * k; const a = w[i], b = 1 - a; model.bones[i].rotation.set(base[j] * b + val[j] * a + more[j], base[j + 1] * b + val[j + 1] * a + more[j + 1], base[j + 2] * b + val[j + 2] * a + more[j + 2]); }
      const r = model.rest[0]; model.bones[0].position.set(r.x + off[0] + ov[0], r.y + off[1] + ov[1], r.z + off[2] + ov[2]);
    },
    bone: (b) => model.bones[model.at[b]],
    world(b, out, x = 0, y = 0, z = 0) { model.bones[model.at[b]].updateWorldMatrix(true, false); return out.set(x, y, z).applyMatrix4(model.bones[model.at[b]].matrixWorld); },
  };
  A.smooth = 0; A.speed = (v, dt) => (A.smooth = damp(A.smooth, v, 9, dt)); return A;
}
const TAU = 6.28318;
// Four legs: names are `${pre}1..3` for thigh, shin and foot. run 0..1 blends from a walk to a gallop.
const LEGS = ['hl', 'hr', 'fl', 'fr'], JOINTS = new Map(), joints = (names) => { let j = JOINTS.get(names); if (!j) JOINTS.set(names, j = names.map((n) => [n + '1', n + '2', n + '3'])); return j; }, NONE = {};
export function fourLegs(A, amount, run, o = NONE) {
  const S = (o.stride ?? 0.5) * amount, J = joints(o.names || LEGS);
  for (let i = 0; i < 4; i++) { const j = J[i], p = A.phase + (i === 0 ? 0 : i === 1 ? 0.5 - run * 0.38 : i === 2 ? 0.75 - run * 0.65 : 0.25 + run * 0.2) * TAU, s = Math.sin(p), lift = Math.max(0, Math.cos(p)) * amount, hind = i < 2; A.set(j[0], -s * S - lift * 0.12); A.set(j[1], lift * (hind ? 0.75 : 1.05) + (hind ? s * S * 0.3 : 0)); A.set(j[2], hind ? -lift * 0.7 - s * S * 0.25 : lift * 0.7); }
  A.off[1] += Math.sin(A.phase * (run > 0.5 ? 1 : 2)) * (o.bob ?? 0.04) * amount; A.set('root', Math.sin(A.phase + 0.6) * 0.1 * run * amount);
}
const PAIR = [['thighl', 'shinl', 'arml'], ['thighr', 'shinr', 'armr']];
export function twoLegs(A, amount, o = NONE) {
  const S = (o.stride ?? 0.6) * amount; for (let i = 0; i < 2; i++) { const n = PAIR[i], k = i * Math.PI, s = Math.sin(A.phase + k), lift = Math.max(0, Math.cos(A.phase + k)) * amount; A.set(n[0], -s * S - lift * 0.25); A.set(n[1], lift * 1.0 + 0.12 * amount); A.set(n[2], s * S * (o.arms ?? 0.7)); }
  A.off[1] += (Math.abs(Math.cos(A.phase)) - 0.8) * (o.bob ?? 0.07) * amount; A.set('hips', 0, Math.sin(A.phase) * 0.16 * amount, Math.cos(A.phase) * 0.07 * amount); A.set('chest', 0, -Math.sin(A.phase) * 0.24 * amount);
}
