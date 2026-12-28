// Essence and scrap are paid here and nowhere else (docs/LINKS.md). Says what was paid through `base:paid` so the interface can show it.
import { FOE } from './economy.js';
export function createRewards(game) {
  const D = () => game.save.data, carry = { essence: 0, scrap: 0 }, seen = { target: null, essence: 0, scrap: 0 };
  // The 'hit' that kills comes just before 'death'. If something else already paid for this foe in between, do not pay twice.
  game.events.on('hit', ({ target }) => { if (target.team === 'enemy' && target.hp <= 0) { seen.target = target; seen.essence = D().essence; seen.scrap = D().scrap; } });
  game.events.on('death', ({ target }) => {
    if (target.team !== 'enemy' || target.practice || target.paid) return; target.paid = true; if (seen.target === target && (D().essence !== seen.essence || D().scrap !== seen.scrap)) return;
    const def = target.reward || target.def || {}, k = target.isBoss ? FOE.boss : target.raider ? { essence: FOE.raider, scrap: FOE.raider } : FOE, m = target.elite && !target.raider && !target.reward ? FOE.elite : 1, out = { target, essence: 0, scrap: 0 };
    for (const c of ['essence', 'scrap']) { carry[c] += (def[c] ?? (target.isBoss ? (c === 'essence' ? 200 : 100) : 5)) * k[c] * m * (c === 'essence' && (D().bossesDone || []).length ? FOE.later : 1); const n = Math.floor(carry[c] + 1e-6); carry[c] -= n; D()[c] += n; out[c] = n; }
    if (out.essence || out.scrap) game.events.emit('base:paid', out);
  });
}
