// Turns MOODS from core/art.js into everything the renderer needs, and blends smoothly from one to the next over two seconds.
import * as THREE from 'three';
import { MOODS, PALETTE, ease } from '../core/art.js';
import { atm } from './atmosphere.js';

// Low sun from the side and a little ahead: grass and leaves glow, stones show their shape, shadows reach toward the players. With the sun
// behind the camera everything was evenly lit and flat. Set here for every module that reads MOODS; requested for core/art.js.
Object.assign(MOODS.day, { sunTurn: 112, sunHeight: 20, sun: '#ffd08c' });
// The hall lies under the same golden day: it falls through the broken roof as warm pillars of light, and everything else stays cold.
Object.assign(MOODS.cave, { sun: '#ffbe70', sunPower: 4.4, sunHeight: 79, sunTurn: 304, exposure: 1.85 });
const C = (h) => new THREE.Color(h);
const EXTRA = {
  // mist: strength of light shafts. mie: glow round the sun. moon: size of the disc in radians, 0 hides it. moonLit: brightness. moonAir: how much daylight veils it.
  // memory: how clearly the water remembers the drowned city. shadow/high: colour grade for dark and bright tones.
  day:   { rim: 0.34, foe: 0, air: 0.56, low: 0.16, mist: 1.5, mie: 1.25, phys: 0.55, cloud: 0.05, cloudShadow: 0.4, stars: 0, moon: 0.15, moonLit: 0.62, moonAir: 0.42, hills: 1, memory: 0.62, bounce: C(PALETTE.earth).lerp(C(PALETTE.gold), 0.45).multiplyScalar(1.5), shadow: C('#8e98a3'), high: C('#ffd694'), sat: 1.16, contrast: 1.15, bloom: 0.6, vignette: 0.24, envBoost: 2.0 },
  dusk:  { rim: 0.36, foe: 0.15, air: 0.5, low: 0.16, mist: 0.9, mie: 1.5, phys: 0.5, cloud: 0.1, cloudShadow: 0.25, stars: 0.12, moon: 0.15, moonLit: 0.75, moonAir: 0.3, hills: 1, memory: 0.85, bounce: C(PALETTE.earth), shadow: C('#7186b0'), high: C('#ffdcb8'), sat: 0.95, contrast: 1.12, bloom: 0.65, vignette: 0.3, envBoost: 2.9 },
  night: { rim: 0.4, foe: 0.5, air: 0.6, low: 0.16, mist: 0.7, mie: 0.35, phys: 0, cloud: -0.01, cloudShadow: 0.25, stars: 1, moon: 0.15, moonLit: 0.95, moonAir: 0.06, hills: 1, memory: 1, bounce: C('#3f5f78'), shadow: C('#5f86a8'), high: C('#e6efff'), sat: 0.82, contrast: 1.06, bloom: 0.8, vignette: 0.34, envBoost: 7.4 },
  cave:  { rim: 0.42, foe: 0.3, air: 0.6, low: 0.16, mist: 4.5, mie: 0.12, phys: 0, cloud: 0, cloudShadow: -0.85, stars: 0, moon: 0, moonLit: 0, moonAir: 0, hills: 0, memory: 0.9, bounce: C(PALETTE.stoneDark).lerp(C(PALETTE.gold), 0.25), shadow: C('#6f8fb4'), high: C('#ffe2b4'), sat: 0.96, contrast: 1.14, bloom: 0.9, vignette: 0.34, envBoost: 15 },
  boss:  { rim: 0.5, foe: 0, air: 0.5, low: 0.16, mist: 0.9, mie: 0.5, phys: 0, cloud: 0.03, cloudShadow: 0.3, stars: 0.8, moon: 0.19, moonLit: 1.0, moonAir: 0.05, hills: 1, memory: 1, bounce: C('#3f5f78'), shadow: C('#6d8db8'), high: C('#f2f4ff'), sat: 0.85, contrast: 1.1, bloom: 0.8, vignette: 0.34, envBoost: 3.0 },
};
const D = Math.PI / 180, COLOURS = ['sun', 'sky', 'horizon', 'fog', 'bounce', 'shadow', 'high'];
const full = {};
for (const [name, m] of Object.entries(MOODS)) {
  const e = EXTRA[name] || EXTRA.day, h = m.sunHeight * D, t = m.sunTurn * D;
  full[name] = { ...e, ...m, sun: C(m.sun).lerp(C('#ffffff'), 0), sky: C(m.sky), horizon: C(m.horizon), fog: C(m.fog).lerp(C(m.sky), name === 'day' ? 0.34 : 0.1), sunPower: m.sunPower * (name === 'night' ? 1.4 : 1), fogDensity: m.fogDensity * (name === 'day' ? 0.62 : name === 'dusk' ? 0.8 : name === 'cave' ? 0.6 : 1), dir: new THREE.Vector3(Math.sin(t) * Math.cos(h), Math.sin(h), Math.cos(t) * Math.cos(h)) };
}
// The Drowned Hour: night, colder, with silver mist lying low. tide.js adds the black water.
full.raid = full.raid || { ...full.night, sun: full.night.sun.clone(), sky: full.night.sky.clone().multiplyScalar(0.8), horizon: C('#3a5a6c'), fog: C('#33505e'), dir: full.night.dir.clone(), fogDensity: 0.02, low: 0.42, mist: 1.3, sat: 0.74, vignette: 0.4, rim: 0.4, foe: 0.6 };
const copy = (a) => { const o = { ...a, dir: a.dir.clone() }; for (const k of COLOURS) o[k] = a[k].clone(); return o; };

export function createMoods() {
  const now = copy(full.day), from = copy(full.day); let to = full.day, t = 1;
  const api = { disc: new THREE.Vector3(0, 0.3, -0.95).normalize(), name: 'day', from: 'day', progress: 1, flip: 1, now, dip: 1, changing: false, version: 0, SECONDS: 2 };
  let wet = 0; const write = () => { // wet: rain dims the sun and greys the air
    const f = now.fog, s = now.sun, g = 1 - 0.62 * wet, grey = (f.r * 0.3 + f.g * 0.6 + f.b * 0.1) * 0.9, k = 1 - wet * 0.75;
    atm[0] = now.dir.x; atm[1] = now.dir.y; atm[2] = now.dir.z;
    const glow = g * 0.34 * now.sunPower * api.dip / 3.4; atm[4] = s.r * glow; atm[5] = s.g * glow; atm[6] = s.b * glow; atm[7] = now.mie;
    const a = now.air; atm[8] = (f.r * k + grey * 0.88 * (1 - k)) * a; atm[9] = (f.g * k + grey * 0.98 * (1 - k)) * a; atm[10] = (f.b * k + grey * 1.08 * (1 - k)) * a; atm[11] = now.fogDensity * (1 + 0.7 * wet);
    atm[12] = now.low; atm[13] = -1; atm[14] = 6; atm[15] = 0.985;
    atm[27] = now.cloudShadow; atm[31] = now.sunPower * api.dip * g;
    atm[49] = now.foe; atm[36] = s.r; atm[37] = s.g; atm[38] = s.b;
  };
  api.set = (name, seconds = 2) => {
    const instant = seconds === true || seconds <= 0; api.SECONDS = instant ? 2 : Math.max(0.1, +seconds || 2);
    if (!full[name]) name = 'day';
    if (name === api.name && !instant) return;
    api.from = instant ? name : api.name; api.name = name; to = full[name];
    for (const k in now) { if (COLOURS.includes(k) || k === 'dir') from[k].copy(now[k]); else from[k] = now[k]; }
    if (api.flip < 0) from.dir.x *= -1;
    t = instant ? 1 : 0; api.changing = !instant; blend(1 * instant); api.version++;
  };
  function blend(p) {
    const k = ease.inOut(p); api.progress = k; const far = from.dir.dot(to.dir) < 0.98;
    for (const q in to) { if (COLOURS.includes(q)) now[q].copy(from[q]).lerp(to[q], k); else if (typeof to[q] === 'number') now[q] = from[q] + (to[q] - from[q]) * k; }
    // The old light fades out, moves while dark, and the new one rises, so shadows never sweep or jump.
    if (far) { now.dir.copy(p < 0.5 ? from.dir : to.dir); api.dip = p >= 1 ? 1 : Math.min(1, Math.abs(p - 0.5) * 2.4); } else { now.dir.copy(from.dir).lerp(to.dir, k).normalize(); api.dip = 1; }
    if (api.flip < 0) now.dir.x *= -1; // the same sky, mirrored, for a place whose entrance would lie in shade
    write();
  }
  api.rain = (w) => { if (w < 0.002) w = 0; if (w === wet) return; wet = w; write(); }; Object.defineProperty(api, 'grey', { get: () => 1 - 0.62 * wet });
  api.update = (dt) => { if (t >= 1) return false; t = Math.min(1, t + dt / api.SECONDS); blend(t); api.changing = t < 1; return true; };
  // Hangs the moon over the way forward: from where players enter toward the way out.
  api.aimMoon = (x, z, height = 0.25) => { const l = Math.hypot(x, z) || 1; api.disc.set(x / l, height, z / l).normalize(); };
  write(); return api;
}
