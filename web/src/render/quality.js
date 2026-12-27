// Watches real frame time. A step down must prove that it helped; if it did not, it is undone, because then the processor is the limit and
// a smaller picture only adds blur. Then it tries the other way: if a sharper picture costs nothing, the players get it. Work for the processor (mirrors, shadows, passes) goes before sharpness.
const LEVELS = [
  { scale: 1.0, refl: 0.5, every: 3, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 2, slack: 2.4, grass: 1 },
  { scale: 0.9, refl: 0.5, every: 3, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 2, slack: 2.4, grass: 1 },
  { scale: 0.8, refl: 0.4, every: 3, shafts: true, ao: true, samples: 4, fxaa: false, shadowEvery: 2, slack: 2.6, grass: 0.85 },
  { scale: 0.8, refl: 0.35, every: 4, shafts: true, ao: true, samples: 2, fxaa: true, shadowEvery: 2, slack: 3, grass: 0.7 },
  { scale: 0.8, refl: 0.33, every: 6, shafts: true, ao: true, samples: 0, fxaa: true, shadowEvery: 3, slack: 3.4, grass: 0.55 },
  { scale: 0.7, refl: 0.3, every: 6, shafts: false, ao: true, samples: 0, fxaa: true, shadowEvery: 3, slack: 3.6, grass: 0.45 },
  { scale: 0.62, refl: 0.25, every: 8, shafts: false, ao: false, samples: 0, fxaa: true, shadowEvery: 4, slack: 4, grass: 0.35 },
];
const KEY = 'drowned-shrine-quality-2';
export function createQuality(locked) {
  let saved = locked ? 0 : 2; if (!locked) try { const k = localStorage.getItem(KEY); if (k !== null) saved = Math.max(0, Math.min(4, k | 0)); } catch {}
  let level = saved, ms = 16.7, last = 0, slow = 0, fast = 0, wait = 420, trial = 0, dir = 1, before = 0, rest = 0, tryUp = false, patience = 1500; const settle = () => { tryUp = false; rest = patience; patience = Math.min(patience * 2, 24000); }; const keep = () => { try { localStorage.setItem(KEY, level); } catch {} };
  return {
    auto: !locked, LEVELS, get level() { return level; }, set level(v) { level = Math.max(0, Math.min(LEVELS.length - 1, v | 0)); }, get now() { return LEVELS[level]; }, get ms() { return ms; },
    tick(t) {
      const d = t - last; last = t; if (d <= 0 || d > 250) return; ms += (d - ms) * 0.05; if (!this.auto) return; if (rest > 0) rest--;
      if (trial > 0) {
        if (--trial === 0) {
          if (dir > 0 && ms > before * 0.95) { level--; keep(); rest = 240; tryUp = true; } // smaller was no faster: undo, the processor is the limit
          else if (dir < 0 && ms > before * 1.04) { level++; keep(); settle(); } // sharper cost time: undo, and leave it alone, longer each time
          else if (dir < 0) rest = 120;
          slow = fast = 0;
        }
        return;
      }
      if (tryUp && rest === 0) { if (level > 0 && ms > 18.6) { before = ms; dir = -1; level--; keep(); trial = 110; } else settle(); return; }
      if (ms > 18.6) { slow++; fast = 0; } else { slow = Math.max(0, slow - 2); fast++; }
      if (slow > 50 && rest === 0 && level < LEVELS.length - 1) { before = ms; dir = 1; level++; keep(); slow = 0; trial = 110; if (fast === 0) wait = Math.min(wait * 1.5, 18000); }
      else if (fast > wait && level > 0) { level--; keep(); fast = 0; }
    },
  };
}
