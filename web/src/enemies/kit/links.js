// Short ways into job 4's shared effects and projectiles, plus game-time timers.
import { PALETTE } from '../../core/art.js';
export function createLinks(game, marks) {
  const fx = new Proxy({}, { get: (_, k) => (...a) => game.combat.fx?.[k]?.(...a) }), timers = [];
  const L = {
    fx,
    after(sec, fn) { timers.push({ left: sec, fn }); },
    slow(scale, sec) { game.combat.time?.slow(scale, sec); },
    // Everything that flies goes through game.combat.projectiles, so parries, mirrors and frozen waves answer it.
    shoot(o) { const p = game.combat.projectiles.fire({ team: 'enemy', color: 'danger', burst: 'ember', type: 'physical', parryable: true, radius: 0.4, life: 5, ...o }); p.glow = o.glow ?? 0.5; return p; },
    update(dt) {
      for (let i = timers.length - 1; i >= 0; i--) { const t = timers[i]; t.left -= dt; if (t.left <= 0) { timers.splice(i, 1); t.fn(); } }
      for (const p of game.combat.projectiles?.live || []) if (p.glow) marks.dot(p.pos, p.glow * 2, p.team === 'enemy' ? PALETTE.danger : PALETTE.safe, 2.4);
    },
    clear() { timers.length = 0; },
  };
  return L;
}
