// Echo Duet rules with no graphics. Time runs in loops of eight beats over five singing stones. The score lists which stones must sound on each beat, up to four at once.
// Two people can hold only two stones, so they must record themselves: each may keep one ghost, which repeats its eight beats for ever.
// Stage 0: three voices, one ghost needed. Stage 1: four voices, two ghosts. Stage 2: ghosts perform in a mirror, so you must record the opposite of what you want.
export const BEATS = 8, STONES = 5, BEAT = 0.95, STAGES = [{ voices: 3, mirror: false }, { voices: 4, mirror: false }, { voices: 4, mirror: true }], flip = (s) => STONES - 1 - s;
// A voice is one person's walk: the same stone or a neighbour on the next beat, and it joins up when the loop comes round.
function voice(rnd) { for (;;) { const v = [Math.floor(rnd() * STONES)]; for (let b = 1; b < BEATS; b++) { const o = [v[b - 1] - 1, v[b - 1], v[b - 1] + 1].filter((s) => s >= 0 && s < STONES); v.push(rnd() < 0.42 ? v[b - 1] : o[Math.floor(rnd() * o.length)]); } if (Math.abs(v[0] - v[BEATS - 1]) <= 1 && new Set(v).size > 1) return v; } }
export function setup(rnd, stage) {
  const S = STAGES[stage]; for (let t = 0; t < 4000; t++) { const v = Array.from({ length: S.voices }, () => voice(rnd)); let clash = 0, full = 0; const need = Array.from({ length: BEATS }, (_, b) => { const s = new Set(v.map((q) => q[b])); clash += S.voices - s.size; if (s.size === S.voices) full++; return [...s].sort(); }); if (clash > (stage ? 4 : 2) || full < 3) continue; return { ...S, stage, need, voices: v }; } return null;
}
export const meets = (need, on) => need.every((s) => on[s]);
// Can it be done? The first voices become ghosts, the last two are performed.
export function prove(L) { const g = L.voices.slice(0, -2).map((v) => (L.mirror ? v.map(flip) : v)), heard = (rec, b) => (L.mirror ? flip(rec[b]) : rec[b]); if (g.length > 2 || L.need.some((n) => n.length > 4) || !L.need.some((n) => n.length > 2)) return false; for (let b = 0; b < BEATS; b++) { const on = Array(STONES).fill(false); g.forEach((r) => (on[heard(r, b)] = true)); L.voices.slice(-2).forEach((v) => (on[v[b]] = true)); if (!meets(L.need[b], on)) return false; } return true; }
