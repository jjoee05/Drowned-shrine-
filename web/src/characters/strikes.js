// The big moves: everything that must read from behind, at arm's length from the camera. Bodies come from real movement (clips.js) where it is better
// than drawn poses, bent in time so that the blow lands exactly when combat says it does. Weapons and hands are drawn on top, per class.
import { CLIPS, KEYS } from './clips.js';
import { IX, NC, load, store, track } from './pose.js';
const IX_NYAW = IX.nyaw, IX_CYAW = IX.cyaw, N = KEYS.length, clamp = (v, a, b) => (v < a ? a : v > b ? b : v), F = new Float64Array(N), AT = Object.fromEntries(KEYS.map((k, i) => [k, i]));
// Reads a clip at any moment, f in its own pictures.
function read(c, f) { const n = c.length / N, g = clamp(f, 0, n - 1), i = Math.min(n - 2, Math.floor(g)), u = g - i, o = i * N; for (let k = 0; k < N; k++) F[k] = c[o + k] + (c[o + N + k] - c[o + k]) * u; }
// Time points: [seconds, picture, seconds, picture, ...], straight between them.
const points = (m) => Float64Array.from(m.flat());
function when(m, t) { let i = 0; while (i < m.length - 4 && t > m[i + 2]) i += 2; return m[i + 1] + (m[i + 3] - m[i + 1]) * clamp((t - m[i]) / (m[i + 2] - m[i]), 0, 1); }
// Lays the clip over the stance. k: how much of it. The weapon hand and the free hand follow only when asked.
const BODY = Int32Array.from('hx hy hz hyaw hpitch hroll cyaw cpitch croll nyaw npitch nroll lfx lfy lfz lfyaw lfpitch rfx rfy rfz rfyaw rfpitch'.split(' ').flatMap((n) => [AT[n], IX[n]])), HANDS = Int32Array.from(['w', 'o'].flatMap((h) => [...['x', 'y', 'z', 'dx', 'dy', 'dz'].map((a) => AT[h + a]), ...['x', 'y', 'z', 'yaw', 'pitch'].map((a) => IX[h + a])])), A = new Float64Array(NC);
function body(P, k, hand, off) {
  load(A, P); for (let i = 0; i < BODY.length; i += 2) { const o = BODY[i + 1]; A[o] += (F[BODY[i]] - A[o]) * k; } A[IX_NYAW] += 0.3 * A[IX_CYAW] * k; const held = P.ohold > 0;
  for (let h = 0; h < 2; h++) { if (h ? !off : !hand) continue; const q = h * 11; for (let a = 0; a < 3; a++) { const o = HANDS[q + 6 + a]; A[o] += (F[HANDS[q + a]] - A[o]) * k; } if (!h || held) { const x = F[HANDS[q + 3]], y = F[HANDS[q + 4]], z = F[HANDS[q + 5]], l = Math.sqrt(x * x + y * y + z * z) || 1; A[HANDS[q + 9]] = Math.atan2(x, z); A[HANDS[q + 10]] = Math.asin(clamp(y / l, -1, 1)); } }
  store(P, A);
}
// Left-handed: the same move in a mirror.
const FLIP = Int32Array.from('hx hyaw hroll cyaw croll nyaw nroll wx wyaw spin'.split(' '), (n) => IX[n]), SWAP = Int32Array.from(['x', 'y', 'z', 'yaw', 'pitch'].flatMap((c) => [IX['lf' + c], IX['rf' + c], c === 'x' || c === 'yaw' ? -1 : 1]));
function mirror(P) { load(A, P); for (let i = 0; i < FLIP.length; i++) A[FLIP[i]] = -A[FLIP[i]]; for (let i = 0; i < SWAP.length; i += 3) { const l = SWAP[i], r = SWAP[i + 1], s = SWAP[i + 2], a = A[l]; A[l] = A[r] * s; A[r] = a * s; } store(P, A); }
// What each hand adds. long: spear and staff, held near the middle so both ends show. whip: flung from the shoulder. twin: a blade in each.
export function strikes(kind, { deep = 1, wide = 1 } = {}) {
  const lefty = kind === 'whip', twin = kind === 'twin', finish = (P) => { P.oon = 0; if (lefty) mirror(P); };
  const start = (P) => { if (lefty) mirror(P); };
  const spin = track([[0, { spin: 0 }], [0.08, { spin: -0.55, hy: -0.34 * deep, hz: -0.08, cpitch: 0.42, cyaw: -1.05, hyaw: -0.5, croll: -0.12, npitch: 0, nyaw: 0.4, wx: -0.5, wy: 1.02, wz: -0.36, wyaw: -2.2, wpitch: -0.12, ox: -0.12, oy: 1.2, oz: 0.42, lfz: 0.22, rfz: -0.3, power: 0.4 }, 'out'], [0.17, { spin: 3.3, hy: -0.08, cpitch: 0.16, cyaw: -0.5, hyaw: -0.2, wx: -0.72, wy: 1.24, wz: 0.02, wyaw: -1.5, wpitch: 0.02, ox: 0.66, oy: 1.3, oz: -0.08, lfz: 0.1, lfy: 0.1, lfpitch: 0.7, rfz: -0.12, rfpitch: 0.8, power: 0.8 }, 'in'],
    [0.24, { spin: 6.283, hy: -0.26 * deep, hz: 0.3, cpitch: 0.4, cyaw: 0.35, hyaw: 0.25, croll: 0.1, nyaw: 0, wx: -0.1, wy: 1.14, wz: 0.62, wyaw: 0.1, wpitch: -0.02, ox: 0.6, oy: 1.25, oz: -0.36, lfz: 0.62, lfy: 0, lfpitch: 0, rfz: -0.52, rfpitch: 1, power: 1 }, 'line'], [0.36, { hy: -0.4 * deep, cyaw: 1.4, hyaw: 0.7, cpitch: 0.5, croll: 0.2, wx: 0.42, wy: 1.05, wyaw: 1.5, wpitch: -0.1, wz: 0.42, ox: 0.12, oy: 1.32, oz: -0.64, power: 0.6 }, 'out'], [0.52, { hy: -0.36 * deep, cyaw: 1.25, power: 0.2 }], [0.78, { hy: -0.1, hz: 0, cyaw: -0.2, hyaw: -0.2, cpitch: 0.14, croll: 0, wx: -0.26, wy: 1.05, wz: 0.14, wyaw: 0.2, wpitch: 0.3, ox: 0.28, oy: 1.0, oz: 0.3, lfz: 0.24, rfz: -0.26, rfpitch: 0, power: 0 }]]);
  const smash = track([[0, {}], [0.13, { hy: -0.36, hz: -0.04, cpitch: 0.5, cyaw: -0.55, hyaw: -0.35, npitch: 0.1, wx: -0.4, wy: 0.86, wz: 0.06, wyaw: -0.7, wpitch: -0.3, ox: -0.05, oy: 0.95, oz: 0.34, ogrip: -0.34, lfz: 0.24, rfz: -0.28, rfpitch: 0.5, power: 0.3 }, 'out'], [0.32, { hy: 0.2, hz: 0.02, cpitch: -0.55, cyaw: -0.25, hyaw: -0.1, hpitch: -0.16, npitch: -0.12, wx: -0.14, wy: 2.02, wz: -0.16, wyaw: 0, wpitch: 2.45, ox: 0.16, oy: 1.98, oz: -0.1, lfy: 0.34, lfz: 0.3, lfpitch: 0.5, rfy: 0.24, rfz: -0.3, rfpitch: 1.15, power: 0.9 }, 'out'],
    [0.45, { hy: -0.5 * deep, hz: 0.34, cpitch: 0.95, cyaw: 0.6, hyaw: 0.4, croll: 0.22, hpitch: 0.35, npitch: 0.1, wx: 0.12, wy: 0.66, wz: 0.62, wyaw: 0.55, wpitch: -0.3, ox: 0.16, oy: 0.8, oz: 0.5, lfy: 0, lfz: 0.72, lfpitch: 0, rfy: 0, rfz: -0.5, rfpitch: 1.1, power: 1 }, 'in'], [0.52, { hy: -0.45 * deep, cpitch: 0.85, cyaw: 0.95, wx: 0.3, wyaw: 1.1 }, 'out'], [0.66, { hy: -0.48 * deep, cpitch: 0.9, power: 0.7 }], [0.95, { hy: -0.1, hz: 0, cpitch: 0.14, croll: 0, hpitch: 0, npitch: 0, cyaw: -0.35, hyaw: -0.25, wx: -0.25, wy: 1.04, wz: 0.1, wyaw: 0.2, wpitch: 0.3, ox: 0.24, oy: 1.02, oz: 0.34, lfz: 0.24, rfz: -0.26, rfpitch: 0, power: 0 }]]);
  // Down from the right shoulder and through to the left hip; then back up the way it came. Two halves of one real sword stroke.
  const down = points([[0, 5], [0.09, 9], [0.18, 13], [0.3, 17], [0.5, 21.5]]), up = points([[0, 21.5], [0.07, 17], [0.16, 12.2], [0.24, 9.5], [0.45, 7]]); // each cut starts where the one before it ended
  function cut(P, t, map, hit, out, lunge) {
    start(P); const rest = clamp((t - out) / 0.22, 0, 1), k = 1 - rest * rest * (3 - 2 * rest); read(CLIPS.slash, when(map, t)); body(P, k, 1, 1); const go = clamp(t / hit, 0, 1) ** 2 * k; P.hz += lunge * go; P.lfz += lunge * go * 0.7; P.rfz += lunge * go * 0.7; P.cyaw = clamp(P.cyaw * wide, -1.5, 1.75); P.hy *= 1 + (deep - 1) * k;
    if (twin) { P.oyaw = P.wyaw + 0.5 * (1 - rest); P.opitch = P.wpitch * 0.6; } P.power = Math.max(0, 1 - Math.abs(t - hit) * 6); finish(P);
  }
  const whole = (tr) => (P, t, g) => { start(P); tr(P, t, P); if (kind === 'long' && tr === smash) { P.oon = 0; } if (twin) { P.oyaw = tr === spin ? 1.9 : P.wyaw - 0.1; P.opitch = P.wpitch; } finish(P); if (kind === 'long' && tr === smash && t < 0.9) P.oon = 1; };
  const spun = whole(spin);
  // Held block: weight low and behind the weapon, front foot dug in. It trembles with effort; each hit on it drives the whole body back.
  const brace = track([[0, {}], [0.09, { hy: -0.32 * deep, hz: -0.05, cpitch: 0.36, cyaw: -0.55, hyaw: -0.45, npitch: -0.05, nyaw: 0.05, lfx: 0.17, lfz: 0.46, lfyaw: 0.1, rfx: -0.2, rfz: -0.48, rfyaw: -0.9, rfpitch: 0.25, power: 0.8, ...(kind === 'long' ? { wx: -0.36, wy: 1.36, wz: 0.36, wyaw: 1.35, wpitch: 0.3, wroll: 0, ogrip: 0.6, oon: 1 } : twin ? { wx: -0.1, wy: 1.32, wz: 0.44, wyaw: 0.9, wpitch: 0.75, ox: 0.1, oy: 1.3, oz: 0.42, oyaw: -0.9, opitch: 0.75 } : { wx: 0.3, wy: 1.5, wz: 0.3, wyaw: -1.1, wpitch: 0.5, ox: 0.02, oy: 1.38, oz: 0.52, obend: 0.9, ocurl: -0.8 }) }, 'out']]);
  const block = (P, t, g, m) => { P.oon = kind === 'long' ? 1 : 0; brace(P, t, P); if (kind !== 'long') P.oon = 0; const h = Math.sin((m?.time || 0) * 34) * 0.004, j = m?.jolt || 0; P.wy += h; P.cpitch += h * 2 - j * 0.42; P.hz -= j * 0.2; P.hy -= j * 0.06; P.wz -= j * 0.16; P.oz -= j * 0.14; P.lfz -= j * 0.12; P.rfz -= j * 0.1; P.power += j * 0.5; };
  return { parry: block, attack1: (P, t) => cut(P, t, down, 0.18, 0.4, 0.16), attack2: (P, t) => cut(P, t, up, 0.16, 0.38, 0.2), attack3: spun, heavy: whole(smash), sweep: (P, t, g) => spun(P, t < 0.45 ? t * 0.24 / 0.45 : 0.24 + (t - 0.45), g) };
}
// A real roll, in whichever direction the player goes. Backwards it runs the other way round.
export function roll(P, t, way) {
  const rear = Math.abs(way) > 2.2, k = clamp(t / 0.44, 0, 1), e = clamp((t - 0.36) / 0.16, 0, 1); read(CLIPS.roll, rear ? 25 - k * 20 : 4 + k * 24 + (t > 0.44 ? (t - 0.44) * 30 : 0));
  body(P, 1, 0, 1); P.hy += 0.02; P.hx = P.hz = 0; P.wx = -0.3; P.wy = 0.95 - 0.1 * (1 - e); P.wz = 0.12; P.wyaw = 0.4; P.wpitch = 0.2; P.oon = 0; P.power = 0.6 * (1 - k); P.spin = (rear ? way - Math.PI * Math.sign(way) : way) * (1 - e * e);
}
// Long cloaks and robes do not roll: the Bonesinger drives off low, shoulder first, and the Tidecaller whirls through like water round a stone.
const low = track([[0, {}], [0.07, { hy: -0.38, hz: 0.1, cpitch: 0.82, hpitch: 0.35, croll: 0.2, cyaw: 0.45, npitch: 0.25, lfz: 0.62, lfx: 0.13, lfy: 0.05, lfpitch: -0.2, lfyaw: 0, rfz: -0.74, rfx: -0.13, rfy: 0.04, rfpitch: 1.15, rfyaw: -0.2, wx: -0.42, wy: 0.92, wz: -0.1, wyaw: 0.3, wpitch: 0.15, ox: 0.1, oy: 1.05, oz: 0.4, power: 0.7 }, 'out'], [0.26, { hy: -0.42, cpitch: 0.76, lfy: 0, rfz: -0.78 }], [0.44, { hy: -0.16, hz: 0, cpitch: 0.3, hpitch: 0.06, croll: 0, cyaw: 0, npitch: 0, lfz: 0.26, lfpitch: 0, rfz: -0.26, rfpitch: 0.2, rfy: 0, power: 0 }]]);
const whirl = track([[0, { spin: 0 }], [0.08, { spin: 0.9, hy: -0.3, cpitch: 0.4, croll: 0.25, cyaw: 0.6, wx: 0.62, wy: 1.2, wz: 0.05, wyaw: 1.4, wpitch: 0.1, ox: 0.58, oy: 1.32, oz: 0.05, lfz: 0.3, rfz: -0.32, rfpitch: 0.9, lfpitch: 0.5, power: 0.8 }, 'out'], [0.3, { spin: 5.7, hy: -0.2, cpitch: 0.24, croll: 0.16, cyaw: 0.3 }, 'line'], [0.44, { spin: 6.283, hy: -0.12, cpitch: 0.14, croll: 0, cyaw: 0.1, wx: 0.36, wy: 1.15, wz: 0.16, wyaw: 0.9, wpitch: 0.3, ox: 0.2, oy: 1.15, oz: 0.38, lfz: 0.24, rfz: -0.26, rfpitch: 0, lfpitch: 0, power: 0 }, 'out']]);
export function slip(P, t, way, kind) {
  const rear = Math.abs(way) > 2.2, turn = rear ? way - Math.PI * Math.sign(way) : way; P.oon = 0; if (kind === 'whirl') { whirl(P, t, P); P.spin += turn * clamp(t / 0.06, 0, 1) * (1 - clamp((t - 0.3) / 0.14, 0, 1)); return; }
  low(P, t, P); const e = clamp((t - 0.28) / 0.16, 0, 1); P.spin = turn * (1 - e * e); P.nyaw -= P.spin * 0.4; if (rear) { P.cpitch *= 0.3; P.hpitch *= -0.6; P.hz = -P.hz; const a = P.lfz; P.lfz = -P.rfz * 0.75; P.rfz = -a; P.rfpitch *= 0.4; }
}
