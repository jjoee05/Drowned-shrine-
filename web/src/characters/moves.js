// Everything the four classes share: walking, running, jumping, dodging, being hurt, falling and getting up.
// Each function writes into P, which already holds the class's own stance.
import { damp } from '../core/art.js';
import { track } from './pose.js';
const TAU = Math.PI * 2, sin = Math.sin, cos = Math.cos, clamp = (v, a, b) => Math.min(b, Math.max(a, v)), mix = (a, b, t) => a + (b - a) * t, soft = (t) => t * t * (3 - 2 * t);

// One foot through one stride. q 0..1, stance first. Contact slides back exactly as fast as the body moves on, so feet do not skate.
const S = new Float64Array(6); // reach, contact, lift, kick, width, phase
function stride(P, left) {
  const reach = S[0], contact = S[1], lift = S[2], kick = S[3], width = S[4], q = left ? S[5] : (S[5] + 0.5) % 1; let z = 0.5, y = 0.5, pitch = 0.5;
  if (q < contact) { const t = q / contact; z = mix(reach, -reach, t); y = 0; pitch = t < 0.18 ? mix(-0.3, 0, t / 0.18) * kick : t > 0.55 ? ((t - 0.55) / 0.45) ** 1.6 * 0.95 * kick : 0; }
  else { const t = (q - contact) / (1 - contact), e = t * t * (3 - 2 * t); z = mix(-reach, reach, e) + sin(t * Math.PI) * 0.06; y = lift * sin(Math.min(1, t * 1.02) * Math.PI) ** 1.1 * (1.25 - t * 0.7); pitch = t < 0.35 ? mix(0.95, 1.25, t / 0.35) * kick : mix(1.25, -0.3, soft((t - 0.35) / 0.65)) * kick; }
  if (left) { P.lfx = P.lfx * 0.2 + width; P.lfz = z; P.lfy = y; P.lfyaw = 0.07; P.lfpitch = pitch; } else { P.rfx = P.rfx * 0.2 - width; P.rfz = z; P.rfy = y; P.rfyaw = -0.07; P.rfpitch = pitch; }
}
export function run(P, m, c) {
  const s = clamp(m.speed / 6.5, 0.12, 1.15), g = m.gait, side = Math.abs(g.tx), strideLen = mix(1.15, c.stride || 3.15, s) * (1 - 0.2 * side - 0.26 * g.back * (1 - side)), contact = mix(0.6, 0.31, s), ph = m.phase, q = ph % 1; m.strideLen = strideLen;
  const reach = strideLen * contact / 2, lift = mix(0.07, 0.33, s) * (1 - 0.4 * g.back - 0.45 * side), kick = mix(0.45, 1, s) * (1 - 0.35 * side); S[0] = reach; S[1] = contact; S[2] = lift; S[3] = kick; S[4] = 0.055; S[5] = q; stride(P, true); stride(P, false);
  const w = q * TAU, mid = contact / 2 * TAU, bob = cos((w - mid) * 2), sway = sin(w - mid + Math.PI / 2), swing = cos(w - mid * 0.4) * (g.tz * (1 - 0.35 * g.back)), into = Math.cos(g.hip) * g.tz + Math.sin(g.hip) * g.tx, over = Math.cos(g.hip) * g.tx - Math.sin(g.hip) * g.tz; g.lay(P, q < contact, (q + 0.5) % 1 < contact); // swing: +1 when the left foot reaches forward
  P.hy = mix(-0.025, -0.085, s) - bob * mix(0.018, 0.042, s); P.hz = 0.02 * s; P.hx = sway * 0.018; P.hyaw = g.hip - swing * mix(0.06, 0.2, s); P.hroll = -sway * mix(0.03, 0.06, s) - over * 0.1 * s; P.hpitch = mix(0.03, 0.16, s) * mix(1, 0.2, g.back) * Math.abs(into);
  P.cyaw = swing * mix(0.06, 0.24, s); P.cpitch = 0.05 + 0.25 * s * (g.tz > 0 ? g.tz : g.tz * 0.12) + 0.06 * s * side + cos((w - mid) * 2 + 0.8) * 0.02 * s; P.croll = sway * 0.03 - g.tx * 0.12 * s; P.npitch = 0.03; P.nyaw = 0;
  c.carry(P, s, swing, bob);
}
// The unarmed arm swings against the legs. n: 'o' or 'w'. side: +1 left, -1 right. amount: +1 in time with the opposite leg.
export function pump(P, n, side, s, swing) { const a = swing * side, x = side * mix(0.27, 0.24, s), y = mix(0.86, 1.0, s) - a * 0.05 + Math.abs(a) * 0.08 * s, z = mix(0.06, 0.1, s) - a * mix(0.14, 0.3, s); if (n === 'o') { P.ox = x; P.oy = y; P.oz = z; } else { P.wx = x; P.wy = y; P.wz = z; } }

const jump = track([[0, { hy: -0.12, cpitch: 0.22, lfy: 0, rfy: 0, lfpitch: 0.5, rfpitch: 0.6 }], [0.09, { hy: 0.06, cpitch: -0.02, lfpitch: 1.0, rfpitch: 1.05, lfz: -0.08, rfz: -0.2 }, 'out'], [0.3, { hy: 0.02, cpitch: 0.16, hpitch: 0.1, lfy: 0.34, lfz: 0.2, lfpitch: 0.35, rfy: 0.12, rfz: -0.26, rfpitch: 1.1 }], [0.6, { lfy: 0.26, lfz: 0.16, rfy: 0.16, rfz: -0.22, cpitch: 0.12 }]]);
const land = track([[0, { hy: -0.2, hz: -0.03, cpitch: 0.34, hpitch: 0.14, lfy: 0, rfy: 0, lfz: 0.12, rfz: -0.12, lfpitch: 0, rfpitch: 0.15 }], [0.05, { hy: -0.27, cpitch: 0.42 }, 'out'], [0.22, { hy: -0.03, cpitch: 0.08, hpitch: 0.02 }]]);
const hurt = track([[0, { hz: -0.06, cpitch: -0.15 }], [0.06, { hz: -0.24, hy: -0.12, cpitch: -0.62, hpitch: -0.2, croll: 0.3, cyaw: -0.75, hyaw: -0.3, npitch: -0.35, nyaw: 0.35, rfz: -0.62, rfpitch: 0.3, lfz: 0.06, lfy: 0.08, lfpitch: -0.35, knee: 0.1 }, 'out'], [0.17, { hz: -0.2, hy: -0.26, cpitch: 0.42, hpitch: 0.1, croll: 0.16, cyaw: -0.35, npitch: 0.3, lfy: 0, lfpitch: 0 }], [0.34, { hz: 0, hy: -0.07, cpitch: 0.12, hpitch: 0, croll: 0, cyaw: 0, hyaw: 0, npitch: 0, nyaw: 0, rfz: -0.24, rfpitch: 0, knee: 0 }]]);
const downed = track([[0, { cpitch: -0.2 }], [0.12, { cpitch: -0.35, npitch: -0.3, hz: -0.1, hy: -0.12, knee: 0.12 }, 'out'], [0.42, { hy: -0.5, hz: -0.02, cpitch: 0.55, hpitch: 0.3, npitch: 0.75, lfx: 0.13, lfz: 0.3, rfx: -0.12, rfz: -0.42, rfpitch: 1.25, lfpitch: 0 }, 'in'], [0.52, { hy: -0.53, cpitch: 0.72 }, 'out'], [0.8, { hy: -0.5, cpitch: 0.62, npitch: 0.8, croll: 0.1 }]]);
const reach = track([[0, {}], [0.12, { ox: 0.16, oy: 1.12, oz: 0.3, cpitch: 0.1, hy: -0.03 }], [0.24, { ox: 0.08, oy: 1.2, oz: 0.52, cpitch: 0.2, cyaw: -0.2, hy: -0.06, obend: 0.5, ocurl: -0.6 }, 'out'], [0.4, { oz: 0.46 }]]);

export function shared(P, state, t, m, c, p) {
  switch (state) {
    case 'run': run(P, m, c); break;
    case 'jump': case 'fall': {
      jump(P, state === 'fall' ? 0.6 : t, P); c.air?.(P, t); const f = m.fall; // m.fall: 0 rising to 1 dropping fast
      if (f > 0) { P.lfy = mix(P.lfy, 0.1, f); P.rfy = mix(P.rfy, 0.22, f); P.lfz = mix(P.lfz, 0.16, f); P.lfpitch = mix(P.lfpitch, 0.55, f); P.rfpitch = mix(P.rfpitch, 0.7, f); P.cpitch = mix(P.cpitch, 0.26, f); P.npitch = 0.25 * f; const fl = sin(m.time * 13) * 0.025 * f; if (!P.oon) { P.ox = mix(P.ox, 0.5, f); P.oy = mix(P.oy, 1.42, f) + fl; P.oz = mix(P.oz, -0.05, f); } P.wy += 0.18 * f; }
      const lead = clamp(m.speed / 6.5, 0, 1); P.lfz += lead * 0.1 * m.gait.tz; P.rfz -= lead * 0.12 * m.gait.tz; P.croll -= lead * 0.1 * m.gait.tx; break; }
    case 'land': land(P, t, P); break;
    case 'hurt': hurt(P, t, P); c.flinch?.(P, t); break;
    case 'downed': { downed(P, t, P); const k = clamp((t - 0.2) / 0.25, 0, 1), b = sin(m.time * 2.4) * 0.012 * k; P.cpitch += b * 1.4; P.hy += b * 0.4; P.oon *= 1 - k; if (!P.ohold) { P.ox = mix(P.ox, 0.2, k); P.oy = mix(P.oy, 0.72, k); P.oz = mix(P.oz, 0.36, k); } c.kneel(P, k); if (p?.reviving > 0) { P.cpitch -= p.reviving * 0.4; P.npitch -= p.reviving * 0.5; P.power = p.reviving; } break; }
    case 'revive': { const k = soft(clamp(t / 0.3, 0, 1)); P.hy = mix(P.hy, -0.47, k); P.cpitch = mix(P.cpitch, 0.42, k); P.npitch = mix(P.npitch, 0.4, k); P.lfz = mix(P.lfz, 0.26, k); P.rfz = mix(P.rfz, -0.4, k); P.rfpitch = 1.2 * k; P.oon *= 1 - k; c.kneel(P, k); P.ox = mix(P.ox, 0.1, k); P.oy = mix(P.oy, 0.98, k) + sin(m.time * 3) * 0.015; P.oz = mix(P.oz, 0.5, k); P.obend = 0.5 * k; P.ocurl = -0.6 * k; P.power = 0.6 * k; break; }
    case 'interact': P.oon = 0; reach(P, t, P); break;
    case 'build': P.oon = 0; reach(P, t, P); P.oy += 0.35 * soft(clamp(t / 0.2, 0, 1)); P.power = 0.5; break;
    // Manning the Moon Cannon: both hands on its grips, weight low, the body riding the kick. player.recoil 1 to 0 after a shot.
    case 'cannon': { const k = soft(clamp(t / 0.25, 0, 1)), kick = p?.recoil || 0, side = m.rig.lefty ? 1 : -1, sway = sin(m.time * 1.3) * 0.01; P.oon = 0; P.ohold = 0; P.mon = 1 - k; P.wx = mix(P.wx, side * 0.24, k); P.wy = mix(P.wy, 1.08, k) + sway; P.wz = mix(P.wz, 0.5, k) - kick * 0.14; P.ox = mix(P.ox, 0.24, k); P.oy = mix(P.oy, 1.08, k) + sway; P.oz = mix(P.oz, 0.5, k) - kick * 0.14; P.mel = P.oel = 0.35 * k; P.mbend = P.obend = 0.35 * k; P.hy = -0.13 * k - kick * 0.05; P.hz = -0.06 * k - kick * 0.1; P.cpitch = 0.24 * k - kick * 0.3; P.npitch = -0.05 * k; P.cyaw = P.hyaw = 0; P.lfz = 0.22; P.rfz = -0.34; P.rfpitch = 0.3; P.power = 0.35 * k + kick * 0.6; break; }
    default: return false;
  }
  return true;
}
// Breath, weight shift and small looks around, on top of whatever standing pose the class has.
export function breathe(P, time, amount, seed) {
  const b = sin(time * 1.55 + seed), slow = sin(time * 0.41 + seed * 2), look = sin(time * 0.23 + seed) * sin(time * 0.37 + 1); P.hy += b * 0.006 * amount; P.hx += slow * 0.016 * amount; P.hroll += slow * 0.02 * amount; P.cpitch -= b * 0.02 * amount; P.croll -= slow * 0.022 * amount; P.wy += b * 0.008 * amount; P.oy += b * 0.009 * amount; P.nyaw += look * 0.42 * amount; P.npitch += b * 0.012 * amount - Math.abs(look) * 0.05 * amount;
  // Every few seconds the weight goes over to the other leg: hips slide and tip, shoulders answer, and the free foot resettles on its toes.
  const s = sin(time * 0.5 + seed * 3), w = soft(clamp(s * 2.6 + 0.5, 0, 1)) * 2 - 1, go = 1 - w * w, k = clamp(amount, 0, 1), l = Math.max(0, -w) * k, r = Math.max(0, w) * k, up = go * 0.022 * k;
  P.hx += w * 0.034 * k; P.hroll += w * 0.045 * k; P.croll -= w * 0.035 * k; P.hyaw += w * 0.05 * k; P.hy -= 0.008 * k + go * 0.008 * k; P.nroll -= w * 0.02 * k;
  P.lfz += l * 0.045; P.lfpitch += l * 0.2; P.lfyaw += l * 0.12; P.rfz += r * 0.045; P.rfpitch += r * 0.2; P.rfyaw -= r * 0.12; if (w * Math.cos(time * 0.5 + seed * 3) < 0) P.lfy += up; else P.rfy += up;
}
export { damp, clamp, mix, soft };
