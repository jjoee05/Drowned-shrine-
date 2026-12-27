// Root and Wire rules with no graphics. Two lines are drawn by walking a grid of G by G stones. They may share a stone only where there is a knot.
// Each line must reach its own socket and pass through its own buds. In the last stage a knot ties only when both lines have reached it, so the two must meet.
export const G = 7, STAGES = [{ knots: 1, buds: 0, rubble: 7, meet: false }, { knots: 2, buds: 2, rubble: 9, meet: false }, { knots: 2, buds: 2, rubble: 9, meet: true }];
export const id = (x, y) => y * G + x, X = (c) => c % G, Y = (c) => (c / G) | 0, touching = (a, b) => Math.abs(X(a) - X(b)) + Math.abs(Y(a) - Y(b)) === 1;
const DIR = [[1, 0], [-1, 0], [0, 1], [0, -1]];
// A wandering path that never touches itself, not even side by side, so its shape is worth finding.
function wander(rnd, start, end, min, max, allow) {
  const path = [start], used = new Uint8Array(G * G); used[start] = 1; let budget = 500; const ok = (c, from) => { let n = 0; for (const [dx, dy] of DIR) { const x = X(c) + dx, y = Y(c) + dy; if (x < 0 || y < 0 || x >= G || y >= G) continue; if (used[id(x, y)] && id(x, y) !== from) n++; } return n === 0; };
  const go = () => { if (budget-- < 0) return false; const c = path.at(-1); if (c === end) return path.length >= min; if (path.length >= max) return false; const o = DIR.map((d) => [d, rnd()]).sort((a, b) => a[1] - b[1]); for (const [[dx, dy]] of o) { const x = X(c) + dx, y = Y(c) + dy; if (x < 0 || y < 0 || x >= G || y >= G) continue; const q = id(x, y); if (used[q] || !ok(q, c) || (allow && !allow(path, c, q))) continue; used[q] = 1; path.push(q); if (go()) return true; path.pop(); used[q] = 0; } return false; }; return go() ? path : null;
}
export function layout(rnd, stage) {
  const S = STAGES[stage]; for (let t = 0; t < 3000; t++) {
    const a = wander(rnd, id(0, 1 + Math.floor(rnd() * 5)), id(G - 1, 1 + Math.floor(rnd() * 5)), stage ? 11 : 9, 19); if (!a) continue; const at = new Map(a.map((c, i) => [c, i])), straight = (c) => { const i = at.get(c); return i > 0 && i < a.length - 1 && a[i + 1] - a[i] === a[i] - a[i - 1]; };
    let left; const cross = (path, c, q) => { const on = at.has(c), into = at.has(q); if (on) { const p = path.at(-2); return !into && p != null && q - c === c - p; } if (into) { if (!straight(q)) return false; const i = at.get(q); left = path.filter((k) => at.has(k)).length; return left < S.knots && Math.abs(a[i + 1] - a[i]) !== Math.abs(q - c); } return true; };
    // Crossing once ends on the far side; crossing twice brings the wire back to the side it began on.
    const x0 = Math.floor(rnd() * 3), flip = rnd() < 0.5, b0 = id(flip ? G - 1 - x0 : x0, G - 1), x1 = S.knots === 2 ? 4 + Math.floor(rnd() * 3) : 1 + Math.floor(rnd() * 5), b1 = id(flip ? G - 1 - x1 : x1, S.knots === 2 ? G - 1 : 0); if (at.has(b0) || at.has(b1)) continue; const b = wander(rnd, b0, b1, stage ? 9 : 7, 23, cross); if (!b) continue; const knots = b.filter((c) => at.has(c)); if (knots.length !== S.knots || knots.some((k) => k === b[0] || k === b.at(-1))) continue;
    if (S.meet && at.get(knots[0]) > at.get(knots[1])) continue; const buds = [a, b].map((p) => { const o = p.slice(2, -2).filter((c) => !knots.includes(c)), r = []; while (r.length < S.buds && o.length) { const c = o.splice(Math.floor(rnd() * o.length), 1)[0]; if (r.every((q) => Math.abs(p.indexOf(q) - p.indexOf(c)) > 2)) r.push(c); } return r; }); if (buds.some((q) => q.length < S.buds)) continue;
    const free = []; for (let c = 0; c < G * G; c++) if (!at.has(c) && !b.includes(c)) free.push(c); const rubble = []; while (rubble.length < S.rubble && free.length) rubble.push(free.splice(Math.floor(rnd() * free.length), 1)[0]);
    return { stage, ends: [[a[0], a.at(-1)], [b[0], b.at(-1)]], knots, buds, rubble, meet: S.meet, answer: [a, b] }; } return null;
}
export const begin = (L) => ({ L, line: [[L.ends[0][0]], [L.ends[1][0]]] });
export const done = (s, i) => s.line[i].at(-1) === s.L.ends[i][1] && s.L.buds[i].every((b) => s.line[i].includes(b));
// Somebody holding line i steps on stone c. Returns 'grow', 'back', 'block', 'wait' or null.
export function walk(s, i, c) {
  const me = s.line[i], you = s.line[1 - i], L = s.L, head = me.at(-1); if (c === head) return null; const k = me.indexOf(c); if (k >= 0) { me.length = k + 1; return 'back'; } if (!touching(head, c)) return null; if (L.rubble.includes(c) || L.ends[1 - i].includes(c)) return 'block'; if (head === L.ends[i][1]) return null; if (you.includes(c) && !L.knots.includes(c)) return 'block';
  if (L.knots.includes(head)) { if (L.meet && !you.includes(head)) return 'wait'; const p = me.at(-2); if (p != null && c - head !== head - p) return 'block'; } me.push(c); return 'grow';
}
export function prove(L) { const s = begin(L), at = [0, 0]; for (let t = 0; t < 200; t++) { let moved = false; for (const i of [0, 1]) { const c = L.answer[i][at[i] + 1]; if (c == null) continue; const r = walk(s, i, c); if (r === 'grow') { at[i]++; moved = true; } } if (done(s, 0) && done(s, 1)) return true; if (!moved) return false; } return false; }
