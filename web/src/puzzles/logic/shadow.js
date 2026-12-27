// Shadow Bridge rules with no graphics, so they can be proved. Metres, puzzle space, players arrive from +z.
export const H = 2.9, REACH = 9.6, CAP = 0.95, BODY = 0.55, EDGE = 8.4, MIN = 1.15;
// Posts for a stage. Everyone walks from the near ledge (z = EDGE) to the far one (z = -EDGE).
export function layout(rnd, stage) {
  for (let tries = 0; tries < 200; tries++) {
    const n = stage === 0 ? 2 : 3, side = rnd() < 0.5 ? -1 : 1, posts = [];
    for (let i = 0; i < n; i++) { const t = (i + 1) / (n + 1), amp = stage === 0 ? 0.9 + rnd() * 0.7 : 1.5 + rnd() * 0.9; posts.push({ x: side * (i % 2 ? -1 : 1) * amp, z: EDGE + CAP * 0 - t * EDGE * 2 + (rnd() - 0.5) * 0.7 }); }
    const links = solveLinks(posts); if (links) return { posts, links };
  } return null;
}
// The shadow of post p for a lantern at l: a strip that starts under the post and ends where the light does.
export function strip(l, p, out = {}) {
  const dx = p.x - l.x, dz = p.z - l.z, d = Math.hypot(dx, dz); out.on = d > MIN && d < REACH - 1.2; if (!out.on) return out;
  out.x = p.x; out.z = p.z; out.dx = dx / d; out.dz = dz / d; out.len = REACH - d; out.d = d; return out;
}
export const halfWidth = (s, t) => Math.min(1.05, BODY * 1.05 * (1 + t / s.d * 0.55)) * Math.min(1, (s.len - t) / 0.8 + 0.35);
export function inStrip(s, x, z) { if (!s.on) return false; const rx = x - s.x, rz = z - s.z, t = rx * s.dx + rz * s.dz; if (t < 0 || t > s.len) return false; return Math.abs(rx * s.dz - rz * s.dx) < halfWidth(s, t); }
export const onCap = (p, x, z) => (x - p.x) ** 2 + (z - p.z) ** 2 < CAP * CAP;
// Can a lantern carrier stand here?
export function free(x, z, posts) { if (Math.hypot(x, z) > 12.4) return false; if (Math.abs(x) < 3.1 && Math.abs(z) > EDGE - 0.6) return false; if ((z > 8.6 && x > 0) || (z < -8.6 && x < 0)) return false; return posts.every((p) => Math.hypot(x - p.x, z - p.z) > 1.3); }
export const holds = (posts, l, x, z) => Math.abs(z) > EDGE || posts.some((p) => onCap(p, x, z) || inStrip(strip(l, p), x, z));
const walkable = (posts, l, a, b) => { const n = Math.ceil(Math.hypot(b.x - a.x, b.z - a.z) / 0.15); for (let i = 0; i <= n; i++) { const x = a.x + (b.x - a.x) * i / n, z = a.z + (b.z - a.z) * i / n; for (const o of [-0.22, 0.22]) if (!holds(posts, l, x + o, z)) return false; } return true; };
// For each gap in turn: where to stand with the lantern, and the line to walk. Null if any gap has no answer.
export function solveLinks(posts) {
  const nodes = [{ x: Math.max(-1.8, Math.min(1.8, posts[0].x)), z: EDGE + 0.5 }, ...posts, { x: Math.max(-1.8, Math.min(1.8, posts.at(-1).x)), z: -EDGE - 0.5 }], out = [];
  for (let i = 0; i < nodes.length - 1; i++) {
    const a = nodes[i], b = nodes[i + 1], len = Math.hypot(b.x - a.x, b.z - a.z), ux = (b.x - a.x) / len, uz = (b.z - a.z) / len; let best = null, room = 0;
    for (const [p, s] of [[i > 0 && a, -1], [i < nodes.length - 2 && b, 1]]) { if (!p) continue; for (let d = 1.4; d < 5.5; d += 0.2) for (const w of [-0.5, -0.25, 0, 0.25, 0.5]) { const l = { x: p.x + s * ux * d - uz * w, z: p.z + s * uz * d + ux * w }; if (!free(l.x, l.z, posts) || !walkable(posts, l, a, b)) continue; room++; const score = -Math.abs(w) * 2 - Math.abs(d - 2.4); if (!best || score > best.score) best = { x: l.x, z: l.z, score }; } }
    if (!best || room < 6) return null; out.push({ from: a, to: b, lamp: { x: best.x, z: best.z }, room });
  } return out;
}
