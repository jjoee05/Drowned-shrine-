// The governor: keeps the game at 60 by itself. When frames are missed for a second and a half it gives something up, then one more thing
// each second, least visible first; resolution goes last. It climbs back one step at a time, only after 20 calm seconds, and waits longer
// each time a climb did not hold, so nothing flickers. If fewer pixels bring no speed, the processor is the limit and the sharp picture returns.
const LEVELS = [ // refl, every: size and age of the water's mirror. shadowEvery: age of shadows. slack: how early far things simplify.
  { scale: 1.0, refl: 0.5, every: 2, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 2, slack: 2.4, grass: 1 },
  { scale: 1.0, refl: 0.45, every: 3, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 3, slack: 2.4, grass: 1 },
  { scale: 1.0, refl: 0.4, every: 4, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 3, slack: 2.8, grass: 0.85 },
  { scale: 1.0, refl: 0.35, every: 6, shafts: true, ao: true, samples: 2, fxaa: true, shadowEvery: 3, slack: 3.2, grass: 0.65 },
  { scale: 1.0, refl: 0.33, every: 6, shafts: false, ao: true, samples: 0, fxaa: true, shadowEvery: 4, slack: 3.6, grass: 0.5 },
  { scale: 0.85, refl: 0.33, every: 6, shafts: false, ao: true, samples: 0, fxaa: true, shadowEvery: 4, slack: 3.6, grass: 0.5 },
  { scale: 0.72, refl: 0.3, every: 8, shafts: false, ao: true, samples: 0, fxaa: true, shadowEvery: 4, slack: 4, grass: 0.4 },
  { scale: 0.6, refl: 0.25, every: 8, shafts: false, ao: false, samples: 0, fxaa: true, shadowEvery: 4, slack: 4, grass: 0.35 },
];
const SHARP = 4, LAST = LEVELS.length - 1, KEY = 'drowned-shrine-quality-3', MISS = 17.9, CALM = 17.3; // SHARP: the last step that keeps every pixel
export function createQuality(locked) {
  const START = 3; let level = locked ? 0 : START; if (!locked) try { const k = localStorage.getItem(KEY); if (k !== null) level = Math.max(0, Math.min(LAST, k | 0)); } catch {}
  let ms = 16.7, last = 0, bad = 0, good = 0, quiet = 2000, patience = 6000, climbed = 0, sharpMs = 0, floor = LAST;
  const go = (n) => { level = n; bad = good = 0; }, keep = () => { try { localStorage.setItem(KEY, level); } catch {} };
  return {
    auto: !locked, LEVELS, get level() { return level; }, set level(v) { go(Math.max(0, Math.min(LAST, v | 0))); }, get now() { return LEVELS[level]; }, get ms() { return ms; },
    settle() { quiet = 2500; bad = good = 0; floor = LAST; ms = 16.7; }, // a new place: ignore the first moments, then judge it afresh
    tick(t) {
      const d = t - last; last = t; if (d <= 0 || d > 250) return; ms += (d - ms) * 0.05; if (!this.auto) return; if (quiet > 0) { quiet -= d; return; }
      climbed += d; if (ms > MISS) { bad += d; good = 0; } else { bad = Math.max(0, bad - d * 2); good = ms < CALM ? good + d : 0; }
      if (bad > 1500 && level < floor) {
        if (climbed < 8000 && patience < 320000) patience = Math.max(20000, patience * 2); else patience = Math.max(20000, patience); // that climb did not hold
        if (level === SHARP) sharpMs = ms; go(level + 1); quiet = 0; bad = 500; climbed = 1e9; keep(); // one more second before the next step
      } else if (bad > 3000 && level === LAST && sharpMs && ms > sharpMs * 0.94) { floor = SHARP; go(SHARP); keep(); } // fewer pixels were no faster
      else if (good > patience && level > 0) { go(level - 1); climbed = 0; keep(); }
    },
  };
}
