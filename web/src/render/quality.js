// Watches real frame time and gives up quality in a fixed order: resolution, then reflections, then light shafts and contact shade.
const LEVELS = [
  { scale: 1.0, refl: 0.5, every: 2, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 1, slack: 2.4 },
  { scale: 0.9, refl: 0.5, every: 2, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 1, slack: 2.4 },
  { scale: 0.8, refl: 0.5, every: 2, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 1, slack: 2.6 },
  { scale: 0.75, refl: 0.4, every: 2, shafts: true, ao: true, samples: 2, fxaa: true, shadowEvery: 1, slack: 3 },
  { scale: 0.75, refl: 0.33, every: 3, shafts: true, ao: true, samples: 0, fxaa: true, shadowEvery: 2, slack: 3.2 },
  { scale: 0.72, refl: 0.25, every: 4, shafts: true, ao: false, samples: 0, fxaa: true, shadowEvery: 2, slack: 3.6 },
  { scale: 0.66, refl: 0.25, every: 4, shafts: false, ao: false, samples: 0, fxaa: true, shadowEvery: 2, slack: 4.2 },
  { scale: 0.55, refl: 0.2, every: 6, shafts: false, ao: false, samples: 0, fxaa: true, shadowEvery: 2, slack: 5 },
];
const KEY = 'drowned-shrine-quality';
export function createQuality(locked) {
  // First launch begins at level 2 and climbs, rather than starting at the top and stuttering down.
  let saved = locked ? 0 : 2; if (!locked) try { const k = localStorage.getItem(KEY); if (k !== null) saved = Math.max(0, Math.min(LEVELS.length - 1, k | 0)); } catch {}
  const keep = () => { try { localStorage.setItem(KEY, level); } catch {} };
  let level = saved, ms = 16.7, last = 0, slow = 0, fast = 0, wait = 420, trial = 0;
  return {
    auto: !locked, LEVELS, get level() { return level; }, set level(v) { level = Math.max(0, Math.min(LEVELS.length - 1, v | 0)); }, get now() { return LEVELS[level]; }, get ms() { return ms; },
    tick(t) {
      const d = t - last; last = t; if (d <= 0 || d > 250) return; ms += (d - ms) * 0.06; if (!this.auto) return;
      if (ms > 18.6) { slow++; fast = 0; } else { slow = Math.max(0, slow - 2); fast++; }
      if ((slow > 40 || (slow > 14 && ms > 27)) && level < LEVELS.length - 1) { level = Math.min(LEVELS.length - 1, level + (ms > 27 ? 2 : 1)); keep(); slow = 0; ms = 16.7; if (trial > 0) wait = Math.min(wait * 3, 36000); trial = 0; } // the last step up did not hold: wait longer before trying again
      else if (fast > wait && level > 0) { level--; keep(); fast = 0; trial = 600; } else if (trial > 0) trial--;
    },
  };
}
