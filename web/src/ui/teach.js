// First-time prompts. One at a time per player, shown when it matters, gone once done, never shown again.
import { button } from './icons.js';
export function createTeach(S) {
  const { game, inp } = S, foe = (p, r) => game.enemies.live.some((e) => e.pos.distanceToSquared(p.pos) < r * r), lvl = () => game.flow.state === 'level' || game.flow.state === 'boss', hit = (b) => (i) => inp.raw[i].hit[b];
  const STEPS = [
    ['move', 'move', 'Walk', () => true, (i) => Math.hypot(inp.raw[i].move.x, inp.raw[i].move.y) > 0.5], ['look', 'look', 'Look around', () => true, (i) => Math.abs(inp.raw[i].look.x) > 0.4],
    ['jump', 'jump', 'Jump', () => game.flow.state === 'home', hit('jump')], ['attack', 'attack', 'Attack', (p) => foe(p, 9), hit('attack')], ['dodge', 'dodge', 'Dodge through danger', (p) => lvl() && foe(p, 7), hit('dodge')], ['parry', 'parry', 'Parry on the white flash', (p) => lvl() && foe(p, 6) && p.state !== 'attack1', hit('parry')],
    ['heavy', 'heavy', 'Heavy attack', (p) => foe(p, 8), hit('heavy')], ['build', 'build', 'Stand on a ring, build', (p) => game.flow.state === 'home' && !game.base.raidActive && !game.base.built.length && game.save.data.scrap >= 10, hit('build')], ['spell1', 'spell1', (p) => 'Cast ' + (game.combat.SPELLS?.[p.classId]?.spell1?.name || 'magic'), (p) => foe(p, 14) && p.mana > 40, hit('spell1')], ['spell2', 'spell2', (p) => 'Cast ' + (game.combat.SPELLS?.[p.classId]?.spell2?.name || 'magic'), (p) => foe(p, 14) && p.mana > 40, hit('spell2')], ['ultimate', 'ultimate', 'Release your ultimate', (p) => p.ult >= p.maxUlt && foe(p, 16), hit('ultimate')],
  ];
  const now = [null, null], wait = [1.5, 1.5], done = [0, 0], age = [0, 0]; const seen = (i) => { const d = game.save.data; if (!Array.isArray(d.taught)) d.taught = [{}, {}]; return d.taught[i]; };
  return { update(dt) {
    for (let i = 0; i < 2; i++) {
      const box = S.hud.halves[i].teach, p = game.players[i], s = now[i];
      if (s) { age[i] += dt; if (done[i] > 0) { if ((done[i] -= dt) <= 0) { now[i] = null; wait[i] = 1.2; box.classList.add('off'); } } else if (s[4](i) && age[i] > 0.25) { seen(i)[s[0]] = 1; done[i] = 0.7; box.classList.add('done'); S.sound('taught', i); } else if (!s[3](p) && age[i] > 2 || p.downed || inp.owner[i]) { now[i] = null; wait[i] = 1; box.classList.add('off'); } else if (age[i] > 16) { seen(i)[s[0]] = 1; now[i] = null; wait[i] = 2; box.classList.add('off'); } continue; }
      if ((wait[i] -= dt) > 0 || p.downed || inp.owner[i] || S.results.on) continue; const got = seen(i), n = STEPS.find((q) => !got[q[0]] && q[3](p)); if (!n) { wait[i] = 0.4; continue; }
      now[i] = n; age[i] = 0; done[i] = 0; box.innerHTML = `${button(n[1], i, inp.raw[i].pad)}<span>${typeof n[2] === 'function' ? n[2](p) : n[2]}</span>`; box.className = 'prompt teach';
    }
  }, reset() { now[0] = now[1] = null; S.hud.halves.forEach((h) => h.teach.classList.add('off')); } };
}
