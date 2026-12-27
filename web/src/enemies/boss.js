// The boss framework. A god is data: phases, attacks with weights and cooldowns, a skeleton and a few scripts. Vael uses this; gods 2 to 10 can too.
// An attack is { id, cd, phase?, weight(context), run*(boss, kit, context) }.
import { flat, yawTo, wrap } from './mob.js';
export function read(b, game) { // Who is close, who is far, who is behind, who is helping a friend up.
  const up = game.players.filter((p) => !p.downed && p.alive); if (!up.length) return null; up.sort((x, y) => flat(x.pos, b.pos) - flat(y.pos, b.pos)); const near = up[0], far = up[up.length - 1];
  return { up, near, far, dNear: flat(near.pos, b.pos), dFar: flat(far.pos, b.pos), reviving: up.find((p) => p.state === 'revive') || null, behind: up.find((p) => flat(p.pos, b.pos) < 7 && Math.abs(wrap(yawTo(b.pos, p.pos) - b.yaw)) > 2.2) || null, phase: b.phase };
}
export function choose(b, list, c, now) {
  let total = 0; const w = list.map((a) => { const ok = (a.phase || 1) <= c.phase && (b.ready[a.id] || 0) <= now && !(b.only && !b.only.includes(a.id)); const q = ok ? a.weight(c) * (a.id === b.last ? 0.3 : 1) : 0; total += q; return q; });
  if (total <= 0) return null; let r = Math.random() * total; for (let i = 0; i < list.length; i++) if ((r -= w[i]) <= 0 && w[i] > 0) { b.last = list[i].id; b.ready[list[i].id] = now + list[i].cd; return list[i]; } return null;
}
