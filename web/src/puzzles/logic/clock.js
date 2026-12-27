// The Slow Clock rules with no graphics. Two halves of one yard. The near half runs at full speed. The far half runs at half speed: weights thrown there take twice as long to land.
// A great dial has bells round its edge. Each side has its own hammer. To ring a bell, both hammers must strike it at the same moment, so the slow side must act first.
// Stage 0: the slow hammer takes a fixed time. Stage 1: the hand sweeps, and bells open only as it passes. Stage 2: the two halves swap speeds every few seconds, with a warning.
export const FAST = 0.9, SLOW = 2.7, TOGETHER = 0.42, STAGES = [{ need: 3, spin: 0, swap: 0 }, { need: 4, spin: 0.26, swap: 0 }, { need: 5, spin: 0.22, swap: 9 }], WARN = 2;
export function setup(rnd, stage) { const S = STAGES[stage], order = []; let last = -1; for (let i = 0; i < S.need; i++) { let b; do b = Math.floor(rnd() * 8); while (b === last); last = b; order.push(b); } return { ...S, stage, order, at: 0, dir: rnd() < 0.5 ? -1 : 1, hand: rnd() * 6.28, slowSide: 1, swapIn: S.swap, fly: [null, null], miss: 0 }; }
export const flight = (w, side) => (side === w.slowSide ? SLOW : FAST), angle = (b) => (b + 0.5) / 8 * 6.2831853, OPEN = 0.5;
const gap = (a, b) => Math.abs(Math.atan2(Math.sin(a - b), Math.cos(a - b)));
export const openIn = (w, t) => !w.spin || gap(w.hand + w.dir * w.spin * t, angle(w.order[Math.min(w.at, w.order.length - 1)])) < OPEN;
// A hammer already thrown keeps the speed of the place it was thrown in.
export function throwIt(w, side) { if (w.fly[side] || w.at >= w.need) return false; w.fly[side] = { t: 0, T: flight(w, side) }; return true; }
// Returns 'ring', 'miss' or null. A single hammer landing alone waits TOGETHER seconds for the other.
export function step(w, dt) {
  if (w.at >= w.need) return null; w.hand += w.dir * w.spin * dt; if (w.swap) { w.swapIn -= dt; if (w.swapIn <= 0) { w.swapIn += w.swap; w.slowSide = 1 - w.slowSide; } }
  let ev = null; for (const f of w.fly) if (f) f.t += dt; const [a, b] = w.fly; const A = a && a.t >= a.T, B = b && b.t >= b.T;
  if (A && B) { ev = openIn(w, 0) && Math.abs((a.t - a.T) - (b.t - b.T)) <= TOGETHER ? 'ring' : 'miss'; w.fly[0] = w.fly[1] = null; } else if (A && a.t - a.T > TOGETHER) { ev = 'miss'; w.fly[0] = null; } else if (B && b.t - b.T > TOGETHER) { ev = 'miss'; w.fly[1] = null; }
  if (ev === 'ring') w.at++; if (ev === 'miss') w.miss++; return ev;
}
// Two people who plan the landing time out loud, each with an error of up to a fifth of a second either way.
export function play(w, rnd, limit = 200) { let when = null, wait = 0.5; for (let t = 0; t < limit; t += 1 / 60) { const ev = step(w, 1 / 60); if (w.at >= w.need) return { t, miss: w.miss }; if (ev) { when = null; wait = 1.2; } wait -= 1 / 60;
    if (!when && wait <= 0 && !w.fly[0] && !w.fly[1]) { const L = SLOW + 0.4; if ((!w.swap || w.swapIn > L + 0.3) && openIn(w, L) && openIn(w, L - 0.3) && openIn(w, L + 0.3)) when = [0, 1].map((s) => t + L - flight(w, s) + (rnd() - 0.5) * 0.4); } if (when) for (const s of [0, 1]) if (when[s] != null && t >= when[s]) { throwIt(w, s); when[s] = null; } } return null; }
