// Turns MOODS from core/art.js into everything the renderer needs, and blends smoothly from one to the next over two seconds.
import * as THREE from 'three';
import { MOODS, PALETTE, ease } from '../core/art.js';
import { atm } from './atmosphere.js';

const C = (h) => new THREE.Color(h);
const EXTRA = {
  // mist: strength of light shafts. mie: glow round the sun. moon: size of the disc in radians, 0 shows a sun. broken: the machine moon.
  // memory: how clearly the water remembers the drowned city. shadow/high: colour grade for dark and bright tones.
  day:   { air: 0.56, mist: 0.55, mie: 0.9, phys: 0.55, cloud: 0.5, cloudShadow: 0.45, stars: 0, moon: 0, broken: 0, hills: 1, memory: 0.5, bounce: C(PALETTE.earth).lerp(C(PALETTE.grass), 0.35), shadow: C('#6f8fb8'), high: C('#ffe4bd'), sat: 1.0, contrast: 1.06, bloom: 0.55, vignette: 0.24, envBoost: 1.75 },
  dusk:  { air: 0.5, mist: 0.8, mie: 1.5, phys: 0.5, cloud: 0.55, cloudShadow: 0.25, stars: 0.12, moon: 0, broken: 0, hills: 1, memory: 0.85, bounce: C(PALETTE.earth), shadow: C('#7186b0'), high: C('#ffdcb8'), sat: 0.92, contrast: 1.07, bloom: 0.65, vignette: 0.3, envBoost: 2.53 },
  night: { air: 0.6, mist: 0.7, mie: 0.35, phys: 0, cloud: 0.42, cloudShadow: 0.25, stars: 1, moon: 0.055, broken: 0, hills: 1, memory: 1, bounce: C(PALETTE.waterDeep), shadow: C('#5f86a8'), high: C('#e6efff'), sat: 1.05, contrast: 1.06, bloom: 0.8, vignette: 0.34, envBoost: 3.45 },
  cave:  { air: 0.6, mist: 1.5, mie: 0, phys: 0, cloud: 0, cloudShadow: 0, stars: 0, moon: 0, broken: 0, hills: 0, memory: 0.9, bounce: C(PALETTE.waterDeep), shadow: C('#5b8a92'), high: C('#e8fff4'), sat: 1.02, contrast: 1.08, bloom: 0.9, vignette: 0.4, envBoost: 3.45 },
  boss:  { air: 0.5, mist: 0.9, mie: 0.5, phys: 0, cloud: 0.5, cloudShadow: 0.3, stars: 0.8, moon: 0.15, broken: 1, hills: 1, memory: 1, bounce: C(PALETTE.waterDeep), shadow: C('#6d8db8'), high: C('#f2f4ff'), sat: 1.0, contrast: 1.1, bloom: 0.8, vignette: 0.34, envBoost: 3.10 },
};
const D = Math.PI / 180, COLOURS = ['sun', 'sky', 'horizon', 'fog', 'bounce', 'shadow', 'high'];
const full = {};
for (const [name, m] of Object.entries(MOODS)) {
  const e = EXTRA[name] || EXTRA.day, h = m.sunHeight * D, t = m.sunTurn * D;
  full[name] = { ...e, ...m, sun: C(m.sun), sky: C(m.sky), horizon: C(m.horizon), fog: C(m.fog), dir: new THREE.Vector3(Math.sin(t) * Math.cos(h), Math.sin(h), Math.cos(t) * Math.cos(h)) };
}
const copy = (a) => { const o = { ...a, dir: a.dir.clone() }; for (const k of COLOURS) o[k] = a[k].clone(); return o; };

export function createMoods() {
  const now = copy(full.day), from = copy(full.day); let to = full.day, t = 1;
  const api = { name: 'day', now, dip: 1, changing: false, version: 0, SECONDS: 2 };
  const write = () => {
    const f = now.fog, s = now.sun;
    atm[0] = now.dir.x; atm[1] = now.dir.y; atm[2] = now.dir.z;
    const glow = 0.34 * now.sunPower * api.dip / 3.4; atm[4] = s.r * glow; atm[5] = s.g * glow; atm[6] = s.b * glow; atm[7] = now.mie;
    const a = now.air; atm[8] = f.r * a; atm[9] = f.g * a; atm[10] = f.b * a; atm[11] = now.fogDensity;
    atm[12] = 0.16; atm[13] = -1; atm[14] = 6; atm[15] = 0.985;
    atm[27] = now.cloudShadow; atm[31] = now.sunPower * api.dip;
    atm[36] = s.r; atm[37] = s.g; atm[38] = s.b;
  };
  api.set = (name, seconds = 2) => {
    const instant = seconds === true || seconds <= 0; api.SECONDS = instant ? 2 : Math.max(0.1, +seconds || 2);
    if (!full[name]) name = 'day';
    if (name === api.name && !instant) return;
    api.name = name; to = full[name];
    for (const k in now) { if (COLOURS.includes(k) || k === 'dir') from[k].copy(now[k]); else from[k] = now[k]; }
    t = instant ? 1 : 0; api.changing = !instant; blend(1 * instant); api.version++;
  };
  function blend(p) {
    const k = ease.inOut(p), far = from.dir.dot(to.dir) < 0.98;
    for (const q in to) { if (COLOURS.includes(q)) now[q].copy(from[q]).lerp(to[q], k); else if (typeof to[q] === 'number') now[q] = from[q] + (to[q] - from[q]) * k; }
    // The old light fades out, moves while dark, and the new one rises, so shadows never sweep or jump.
    if (far) { now.dir.copy(p < 0.5 ? from.dir : to.dir); now.moon = p < 0.5 ? from.moon : to.moon; now.broken = p < 0.5 ? from.broken : to.broken; api.dip = p >= 1 ? 1 : Math.min(1, Math.abs(p - 0.5) * 2.4); } else { now.dir.copy(from.dir).lerp(to.dir, k).normalize(); api.dip = 1; }
    write();
  }
  api.update = (dt) => { if (t >= 1) return false; t = Math.min(1, t + dt / api.SECONDS); blend(t); api.changing = t < 1; return true; };
  write(); return api;
}
