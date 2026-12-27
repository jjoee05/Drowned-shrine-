// Where the feet go when the body faces one way and travels another: forwards, backwards, sideways, and turning on the spot.
// The stride always runs along the direction of travel, so a planted foot moves over the ground exactly as fast as the body. Only the hips choose a side:
// they turn up to 50 degrees towards the travel (or away from it when backing up) while chest and head stay on the player's aim.
import { damp } from '../core/art.js';
const TAU = Math.PI * 2, HIP = 0.87, wrap = (a) => a - Math.round(a / TAU) * TAU, clamp = (v, a, b) => (v < a ? a : v > b ? b : v), soft = (t) => t * t * (3 - 2 * t);
export function createGait() {
  // tx, tz: travel, seen from the body (+x is its left). hip: how far the hips are turned. back: 1 while backing up. ax, az: change of speed, for leaning.
  const G = { tx: 0, tz: 1, hip: 0, back: 0, ax: 0, az: 0, lx: 1e-9, lz: 1e-9, dt: 1e-9, veer: 1e-9, turned: 1e-9 }, soles = [0, 1].map(() => ({ on: false, x: 0, z: 0, ex: 0, ez: 0 })), feet = [{ at: null, from: 0, to: 0, t: 1 }, { at: null, from: 0, to: 0, t: 1 }]; let rear = false, next = 0;
  G.travel = (vx, vz, yaw, dt) => {
    const s = Math.sin(yaw), c = Math.cos(yaw), x = vx * c - vz * s, z = vx * s + vz * c, v = Math.sqrt((x) ** 2 + (z) ** 2);
    G.ax = damp(G.ax, clamp((x - G.lx) / dt, -40, 40), 11, dt); G.az = damp(G.az, clamp((z - G.lz) / dt, -40, 40), 11, dt); G.lx = x; G.lz = z; G.dt = dt; G.turned = wrap(yaw - (G.yaw ?? yaw)); G.yaw = yaw;
    if (v > 0.35) { const k = 1 - Math.exp(-26 * dt); let a = G.tx + (x / v - G.tx) * k, b = G.tz + (z / v - G.tz) * k, l = Math.sqrt((a) ** 2 + (b) ** 2); if (l < 0.2) { a = x / v; b = z / v; l = 1; } G.tx = a / l; G.tz = b / l; }
    const way = Math.atan2(G.tx, G.tz); if (rear ? Math.abs(way) < 1.45 : Math.abs(way) > 1.75) rear = !rear; // a band between the two, so a stick held sideways cannot flicker
    const near = rear ? wrap(way - Math.PI) : way; G.veer = damp(G.veer, near - clamp(near, -HIP, HIP), 13, dt);
    G.back = damp(G.back, rear ? 1 : 0, 13, dt); G.hip = damp(G.hip, v > 0.35 ? clamp(near, -HIP, HIP) : 0, 13, dt);
  };
  // Lays a stride, given as distance along the travel and distance to the side, onto the ground.
  // A foot on the ground is held to its spot: whatever the plan says, it gives way only slowly, and catches up once it is in the air.
  G.lay = (P, downL, downR) => {
    take(P);
    const c = Math.cos(G.hip), s = Math.sin(G.hip), wide = 1 + 0.7 * Math.abs(G.tx * c - G.tz * s);
    for (let i = 0; i < 2; i++) { const f = i * 5, x = Q[f] * wide, z = Q[f + 2]; let X = x * c + G.tx * z, Z = -x * s + G.tz * z; const k = soles[i], a = Math.cos(G.turned), b = -Math.sin(G.turned);
      if (k.on) { if (i ? downR : downL) { const m = Math.exp(-1.5 * G.dt); k.ex = (k.x * a + k.z * b - G.lx * G.dt - X) * m; k.ez = (k.z * a - k.x * b - G.lz * G.dt - Z) * m; } else { const m = Math.exp(-15 * G.dt); k.ex *= m; k.ez *= m; } const l = Math.sqrt((k.ex) ** 2 + (k.ez) ** 2); if (l > 0.24) { k.ex *= 0.24 / l; k.ez *= 0.24 / l; } } else k.ex = k.ez = 0;
      k.on = true; X += k.ex; Z += k.ez; k.x = X; k.z = Z; Q[f] = X; Q[f + 2] = Z; Q[f + 3] += G.hip + G.veer * 0.75; const p = Q[f + 4]; Q[f + 4] = p + (Math.max(0, p) * 0.45 + 0.18 * (p < 0 ? 1 : 0) - p) * G.back; }
    give(P);
    // The left foot stays left of the right one, whichever way they point, so the legs never meet. The one in the air gives way.
    const w = G.hip + G.veer * 0.75, u = Math.cos(w), v = -Math.sin(w), gap = 0.15 - (P.lfx - P.rfx) * u - (P.lfz - P.rfz) * v; if (gap > 0) { const l = downL === downR ? 0.5 : downL ? 0 : 1, r = 1 - l; P.lfx += u * gap * l; P.lfz += v * gap * l; P.rfx -= u * gap * r; P.rfz -= v * gap * r; soles[0].x = P.lfx; soles[0].z = P.lfz; soles[1].x = P.rfx; soles[1].z = P.rfz; }
  };
  // Standing: the feet stay where they are while the body turns over them, then step round one at a time.
  G.stand = (P, yaw, rate, dt) => {
    take(P); let sum = 0; const busy = feet[0].t < 1 || feet[1].t < 1;
    for (let i = 0; i < 2; i++) { const f = feet[i]; if (f.at === null) { f.at = yaw; f.t = 1; }
      if (f.t < 1) { f.t = Math.min(1, f.t + dt / 0.2); f.to = yaw + clamp(rate * 0.1, -0.35, 0.35) * (1 - f.t); f.at = f.from + wrap(f.to - f.from) * soft(f.t); } }
    if (!busy) { const a = Math.abs(wrap(yaw - feet[0].at)), b = Math.abs(wrap(yaw - feet[1].at)), need = Math.abs(rate) > 0.25 ? 0.42 : 0.14, i = a > need && b > need ? next : a > b ? 0 : 1; if ((i ? b : a) > need) { const f = feet[i]; f.from = f.at; f.to = yaw; f.t = 0; next = 1 - i; } }
    for (let i = 0; i < 2; i++) { const f = feet[i], n = i * 5; let d = wrap(f.at - yaw); if (Math.abs(d) > 0.75) { d = clamp(d, -0.75, 0.75); f.at = yaw + d; f.from = f.at; } sum += d; const c = Math.cos(d), s = Math.sin(d), x = Q[n], z = Q[n + 2], up = Math.sin(f.t * Math.PI); Q[n] = x * c + z * s; Q[n + 2] = -x * s + z * c; Q[n + 3] += d; if (f.t < 1) { Q[n + 1] += up * 0.075; Q[n + 4] += up * 0.35; } }
    give(P);
    P.hyaw += sum * 0.3; P.hy -= Math.abs(sum) * 0.02;
  };
  G.loose = () => { soles[0].on = soles[1].on = false; };
  G.lift = () => { feet[0].at = feet[1].at = null; };
  return G;
}
// Both feet in one row of numbers: x, y, z, yaw, pitch, left first. Names joined on the fly would leave litter every frame.
const Q = new Float64Array(10);
function take(P) { Q[0] = P.lfx; Q[1] = P.lfy; Q[2] = P.lfz; Q[3] = P.lfyaw; Q[4] = P.lfpitch; Q[5] = P.rfx; Q[6] = P.rfy; Q[7] = P.rfz; Q[8] = P.rfyaw; Q[9] = P.rfpitch; }
function give(P) { P.lfx = Q[0]; P.lfy = Q[1]; P.lfz = Q[2]; P.lfyaw = Q[3]; P.lfpitch = Q[4]; P.rfx = Q[5]; P.rfy = Q[6]; P.rfz = Q[7]; P.rfyaw = Q[8]; P.rfpitch = Q[9]; }
