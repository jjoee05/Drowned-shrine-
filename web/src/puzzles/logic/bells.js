// Drowned Bells rules with no graphics. Bell k sounds note k + water level (0..3). A bell stays silent once used until the phrase ends.
export const LEVELS = 4, NOTES = 8;
const shuffle = (a, rnd) => { a = [...a]; for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
// Stage 0: three bells, three notes. Stage 1: five bells, five notes, the water leaks. Stage 2: three pairs rung together on a moving tide.
export function song(rnd, stage) {
  for (let t = 0; t < 500; t++) {
    if (stage < 2) { const bells = stage ? [0, 1, 2, 3, 4] : [0, 2, 4], order = shuffle(bells, rnd), notes = []; let last = -1, ok = true; for (const b of order) { let l = Math.floor(rnd() * LEVELS); if (l === last) l = (l + 1 + Math.floor(rnd() * 3)) % LEVELS; last = l; notes.push([b + l]); } for (let i = 1; i < notes.length; i++) if (notes[i][0] === notes[i - 1][0]) ok = false; if (!ok) continue; const plan = solve(bells, notes, false); if (plan) return { bells, notes, plan }; }
    else { const notes = []; for (let i = 0; i < 3; i++) { const l = Math.floor(rnd() * LEVELS), [a, b] = shuffle([0, 1, 2, 3, 4], rnd); if (Math.abs(a - b) < 2) { i--; continue; } notes.push([Math.min(a, b) + l, Math.max(a, b) + l]); } const plan = solve([0, 1, 2, 3, 4], notes, true); if (plan && notes.every((n, i) => !i || n[0] !== notes[i - 1][0] || n[1] !== notes[i - 1][1])) return { bells: [0, 1, 2, 3, 4], notes, plan }; }
  } return null;
}
// Works only from what players can see: the notes and the bells. Returns [{ level, bells }] or null.
export function solve(bells, notes, fresh) {
  const go = (i, left) => { if (i === notes.length) return []; for (let l = 0; l < LEVELS; l++) { const need = notes[i].map((n) => n - l); if (new Set(need).size !== need.length || !need.every((b) => left.includes(b))) continue; const rest = go(i + 1, fresh ? bells : left.filter((b) => !need.includes(b))); if (rest) return [{ level: l, bells: need }, ...rest]; } return null; };
  return go(0, bells);
}
