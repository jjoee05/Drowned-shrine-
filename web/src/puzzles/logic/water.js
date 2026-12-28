import { GOOD } from './water.good.js';
// Weight of Water rules with no graphics. Tanks in a row, joined by gates. Water in joined tanks finds its level, but a person standing on a raft pushes it down and the others up.
// Shut a gate and the water behind it stays put, whoever steps on or off. The aim is for both to stand on the high ledge past the last raft.
export const UNIT = 1, BASE = 0.32, PUSH = 1.15, CLIMB = 1.7, LEAP = 2.3, MAX = 4.2;
export const top = (level) => BASE + level * UNIT;
// Resting levels. load[i] is how many people or stones are on raft i.
export function settle(levels, gates, load) {
  const out = [...levels]; let i = 0; while (i < levels.length) { let j = i; while (j < gates.length && gates[j]) j++; const n = j - i + 1; if (n > 1) { let v = 0, w = 0; for (let k = i; k <= j; k++) { v += levels[k]; w += load[k]; } for (let k = i; k <= j; k++) out[k] = (v + PUSH * w) / n - PUSH * load[k]; 
      for (let r = 0; r < 4; r++) { let extra = 0, free = 0; for (let k = i; k <= j; k++) { if (out[k] < 0) { extra += out[k]; out[k] = 0; } else if (out[k] > MAX) { extra += out[k] - MAX; out[k] = MAX; } else if (out[k] > 0 && out[k] < MAX) free++; } if (Math.abs(extra) < 1e-6 || !free) break; for (let k = i; k <= j; k++) if (out[k] > 0 && out[k] < MAX) out[k] += extra / free; } } i = j + 1; } return out;
}
export const loads = (n, at, stone) => { const l = Array(n).fill(0); at.forEach((p) => { if (p >= 0 && p < n) l[p]++; }); if (stone >= 0 && stone < n) l[stone]++; return l; };
// Places: -1 the ground, 0..n-1 the rafts, n the ledge.
export const height = (p, n, levels, ledge) => (p < 0 ? 0 : p >= n ? ledge : top(levels[p]));
// Every way two people could play it, shortest first. Returns the list of moves, or null.
export function search(start, ledge, limit = 40000, climb = CLIMB) {
  const n = start.levels.length, key = (s) => s.levels.map((v) => Math.round(v * 20)).join() + '|' + s.gates.map(Number).join('') + '|' + (s.stone == null && s.at[0] > s.at[1] ? [s.at[1], s.at[0]] : s.at).join() + '|' + s.stone + '|' + s.held; const q = [{ ...start, prev: null, move: null }], seen = new Set([key(start)]);
  for (let h = 0; h < q.length && q.length < limit; h++) {
    const s = q[h]; if (s.at[0] === n && s.at[1] === n && (s.stone == null || s.stone === n)) { const out = []; for (let k = s; k.prev; k = k.prev) out.push(k.move); return out.reverse(); }
    const add = (t, move) => { const spot = t.held >= 0 ? t.at[t.held] : t.stone; t.levels = settle(t.levels, t.gates, loads(n, t.at, spot)); if (t.held >= 0) t.stone = spot; const k = key(t); if (seen.has(k)) return; seen.add(k); q.push({ ...t, prev: s, move }); };
    for (let g = 0; g < n - 1; g++) for (const w of [0, 1]) { if (s.at[w] === n || (s.at[w] >= 0 && s.at[w] !== g && s.at[w] !== g + 1)) continue; const gates = [...s.gates]; gates[g] = !gates[g]; add({ ...s, gates, levels: [...s.levels] }, { who: w, gate: g }); break; }
    for (const w of [0, 1]) { const p = s.at[w], y = height(p, n, s.levels, ledge); if (s.stone != null) { if (s.held === w) add({ ...s, held: -1, levels: [...s.levels] }, { who: w, drop: true }); else if (s.held < 0 && s.stone === p) add({ ...s, held: w, levels: [...s.levels] }, { who: w, take: true }); }
      for (let t = -1; t <= n; t++) { if (t === p || (p >= 0 && t >= 0 && Math.abs(t - p) > 1) || (p < 0 && t === n)) continue; if (height(t, n, s.levels, ledge) - y > climb) continue; const at = [...s.at]; at[w] = t; add({ ...s, at, levels: [...s.levels] }, { who: w, to: t }); } }
  } return null;
}
export const begin = (n, total, stone) => ({ levels: Array(n).fill(total / n), gates: Array(n - 1).fill(true), at: [-1, -1], stone: stone ? -1 : null, held: -1 });
// Stage 0: two rafts. Stage 1: three. Stage 2: three and a heavy stone. Kept only if the best answer from "everything open, both on the ground" has a good number of moves:
// that state can always be reached again by hand, so nobody can ever be stuck.
// In the last stage a heavy piece of the moon must come up too, and it weighs as much as a person. CLIMB is an easy jump. LEAP is the most a perfect jump can reach (measured from job 4's movement), and even that must not skip the puzzle.
const WANT = [[4, 9], [7, 14], [8, 20]];
export function attempt(rnd, stage) {
  const n = stage ? 3 : 2, total = +((stage === 2 ? 1.2 : stage ? 2.4 : 1.8) + Math.round(rnd() * (stage === 2 ? 11 : 12)) * 0.25).toFixed(2), ledge = +(stage === 2 ? 3.2 + rnd() * 1.3 : top(1.2 + rnd() * 2.2) + 1.62).toFixed(2), plan = search(begin(n, total, stage === 2), ledge); if (!plan || plan.length < WANT[stage][0] || plan.length > WANT[stage][1]) return null; const short = search(begin(n, total, stage === 2), ledge, 40000, LEAP); if (!short || short.length < [4, 6, 6][stage]) return null; return [total, ledge];
}
// Found ahead of time by: node web/src/puzzles/prove.mjs 1 bake
export function layout(rnd, stage) { const [total, ledge] = GOOD[stage][Math.floor(rnd() * GOOD[stage].length)]; return { n: stage ? 3 : 2, total, ledge, stone: stage === 2 }; }
export const planFor = (L) => search(begin(L.n, L.total, L.stone), L.ledge);
