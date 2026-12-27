// Glyph Tongue rules with no graphics. Six machine words. Two of doing, two of place, two of thing: a sentence is [doing, thing, place].
// Players are never told what a word means. They learn by speaking: the machine does what it is told, on a small stage everyone can see.
// The stage: two things (0 moon, 1 water) each at one of three heights (0 low, 1 middle, 2 high). Doing: 0 raise or lower towards a place, 1 swap with the other thing.
export const WORDS = ['move', 'trade', 'moon', 'water', 'up', 'down'], KIND = [0, 0, 1, 1, 2, 2];
// say(state, [doing, thing, place]) returns the new state, or null when the machine cannot do it.
export function say(s, [doing, thing, place]) {
  const t = thing - 2, d = place === 4 ? 1 : -1, out = [...s]; if (doing === 0) { const h = s[t] + d; if (h < 0 || h > 2) return null; out[t] = h; return out; } const o = 1 - t; if (s[0] === s[1]) return null; if ((d > 0) !== (s[o] > s[t])) return null; out[t] = s[o]; out[o] = s[t]; return out;
}
export const valid = (w) => w.length === 3 && KIND[w[0]] === 0 && KIND[w[1]] === 1 && KIND[w[2]] === 2;
const all = []; for (const a of [0, 1]) for (const b of [2, 3]) for (const c of [4, 5]) all.push([a, b, c]);
export const SENTENCES = all;
// Fewest sentences from one arrangement to another.
export function route(from, to) { const key = (s) => s[0] * 3 + s[1], q = [[from, []]], seen = new Set([key(from)]); for (let h = 0; h < q.length; h++) { const [s, p] = q[h]; if (key(s) === key(to)) return p; for (const w of all) { const n = say(s, w); if (n && !seen.has(key(n))) { seen.add(key(n)); q.push([n, [...p, w]]); } } } return null; }
const shuffle = (a, rnd) => { a = [...a]; for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
// look[w] is the sign carved for word w: different on every visit, so the language must be learned again.
// Words of doing stand on one side and words of place on the other, so no one can say a whole sentence alone.
export function setup(rnd) {
  const left = rnd() < 0.5, th = shuffle([2, 3], rnd), A = shuffle([0, 1, th[0]], rnd), B = shuffle([4, 5, th[1]], rnd), stones = left ? [...A, ...B] : [...B, ...A], look = shuffle([0, 1, 2, 3, 4, 5], rnd), any = () => [Math.floor(rnd() * 3), Math.floor(rnd() * 3)];
  const pick = (from, d) => { for (let i = 0; i < 200; i++) { const t = any(), r = route(from, t); if (r && r.length === d) return t; } return null; }; const start = [0, 0], goals = []; let s = start; for (const d of [1, 2, 2, 2]) { const t = pick(s, d); if (!t) return setup(rnd); goals.push(t); s = t; }
  const orders = []; let o = [1, 1]; const first = o; for (let i = 0; i < 5; i++) { const ok = all.filter((w) => say(o, w) && (i < 2 || !orders.length || orders.at(-1).join() !== w.join())), w = ok[Math.floor(rnd() * ok.length)]; orders.push(w); o = say(o, w); } return { stones, look, start, goals, first, orders };
}
