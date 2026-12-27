// Light Loom rules with no graphics. Six crystals stand in a ring. Each sends light on to the next, back to the last, or inwards. A drum with two gaps turns between them and the heart.
// The heart fills only while light reaches it and its collector faces that way. In the last stage two threads must arrive from opposite sides at once.
export const N = 6, STEP = Math.PI * 2 / N, CATCH = 0.42, wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a));
export const STAGES = [{ spin: 0.14, gap: 0.94, need: 14, sources: 1, dead: false }, { spin: 0.2, gap: 0.84, need: 18, sources: 1, dead: true }, { spin: 0.12, gap: 0.96, need: 16, sources: 2, dead: false }];
export const TURNS = [0, 1, -1]; // inwards, onwards, back
export function setup(rnd, stage) {
  const S = STAGES[stage], s = Math.floor(rnd() * N), dir = rnd() < 0.5 ? -1 : 1; const dead = S.dead ? (s + 2 + Math.floor(rnd() * 3)) % N : -1;
  return { ...S, stage, src: S.sources === 2 ? [s, (s + 3) % N] : [s], deadAt: dead, dir, phi: rnd() * 6.28, theta: rnd() * 6.28, face: Array.from({ length: N }, () => Math.floor(rnd() * 3)), charge: 0 };
}
// Follows each thread. Returns for each: the crystals it passes, and the one that sends it inwards or -1. A crystal can carry only one thread.
export function trace(w, out = []) {
  const used = trace.used ||= new Uint8Array(N); used.fill(0); w.src.forEach((s, i) => { const r = (out[i] ||= { path: [], to: -1 }); r.path.length = 0; r.to = -1; let k = s; while (!used[k] && k !== w.deadAt) { used[k] = 1; r.path.push(k); const t = TURNS[w.face[k]]; if (!t) { r.to = k; break; } k = (k + t + N) % N; } r.stop = r.to < 0 ? k : -1; }); return out;
}
export const open = (w, k, edge = 0) => { const a = k * STEP; return Math.abs(wrap(a - w.phi)) < w.gap / 2 - edge || Math.abs(wrap(a - w.phi - Math.PI)) < w.gap / 2 - edge; };
export const caught = (w, k, i) => Math.abs(wrap(k * STEP - w.theta - i * Math.PI)) < CATCH;
export function step(w, dt, beams) {
  w.phi = (w.phi + w.dir * w.spin * dt) % 6.2831853; trace(w, beams); let all = true; beams.forEach((b, i) => { b.through = b.to >= 0 && open(w, b.to); b.lands = b.through && caught(w, b.to, i); if (!b.lands) all = false; }); w.charge = Math.max(0, Math.min(w.need, w.charge + (all ? dt : -dt * 0.16))); w.fed = all; return w.charge >= w.need;
}
// What two sensible people would do now: which crystal should send light in, and which way each crystal must face.
export function advise(w) {
  let best = null; const reach = w.sources === 2 ? 3 : N; for (let j = 0; j < reach; j++) { const k = (w.src[0] + j) % N; if (k === w.deadAt) continue; const ways = []; for (const d of w.sources === 2 ? [1] : [1, -1]) { const p = []; let q = w.src[0], ok = true; for (let n = 0; n < N; n++) { if (q === w.deadAt) { ok = false; break; } p.push([q, d]); if (q === k) break; q = (q + d + N) % N; } if (ok) ways.push(p); } if (!ways.length) continue; const p = ways.sort((a, b) => a.length - b.length)[0]; const a = k * STEP; let wait = 99, left = 0; for (const g of [0, Math.PI]) { const d = wrap(a - w.phi - g) * w.dir, h = w.gap / 2; if (Math.abs(d) < h) { wait = 0; left = (d + h) / w.spin; } else { const t = ((d - h + 6.2832) % 6.2832) / w.spin; if (t < wait) { wait = t; left = w.gap / w.spin; } } }
    const face = {}; const lay = (p, off) => p.forEach(([q, d], i) => (face[(q + off) % N] = i === p.length - 1 ? 0 : d > 0 ? 1 : 2)); lay(p, 0); if (w.sources === 2) lay(p, 3); let turns = 0; for (const q in face) turns += (face[q] - w.face[q] + 3) % 3; const score = wait === 0 ? left - turns * 0.9 : -wait - turns * 0.5 + 1; if (!best || score > best.score) best = { k, face, score, theta: a }; } return best;
}
// Plays with ordinary reactions: one turn of a crystal each 0.9 s, the collector swung at 1.1 radians a second, a new plan at most twice a second.
export function play(w, limit = 240) { const beams = []; let cool = 0, plan = null, think = 0; for (let t = 0; t < limit; t += 1 / 30) { if (step(w, 1 / 30, beams)) return t; think -= 1 / 30; cool -= 1 / 30; if (think <= 0) { think = 0.5; plan = advise(w); } if (plan && cool <= 0) for (const q in plan.face) if (w.face[q] !== plan.face[q]) { w.face[q] = (w.face[q] + 1) % 3; cool = 0.9; break; } if (plan) { const d = wrap(plan.theta - w.theta); w.theta += Math.sign(d) * Math.min(Math.abs(d), 1.1 / 30); } } return 0; }
