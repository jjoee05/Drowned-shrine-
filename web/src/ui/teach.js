// First-time prompts. One at a time per player, shown when it matters, gone once done, never shown again.
import { button } from './icons.js';
export function createTeach(S) {
  const { game, inp } = S, foe = (p, r) => game.enemies.live.some((e) => e.pos.distanceToSquared(p.pos) < r * r), lvl = () => game.flow.state === 'level' || game.flow.state === 'boss', hit = (b) => (i) => inp.raw[i].hit[b];
  const calm = (p) => S.settled > 1.2 && !game.base.raidActive && game.flow.state !== 'boss' && !foe(p, 22);
  const count = [{}, {}]; game.events.on('camera:view', ({ player }) => { count[player.index].view = 1; });
  const BASICS = [
    ['move', 'move', 'Walk', (p) => calm(p), (i) => Math.hypot(inp.raw[i].move.x, inp.raw[i].move.y) > 0.5], ['look', 'look', 'Look around', (p) => calm(p), (i) => Math.abs(inp.raw[i].look.x) > 0.4],
    ['view', 'view', 'Press to change view', (p) => calm(p) && !!game.input.players[0].view, (i) => !!game.input.players[i].view?.pressed || count[i].view > 0], ['jump', 'jump', 'Jump', (p) => calm(p) && game.flow.state === 'home', hit('jump')], ['attack', 'attack', 'Attack', (p) => foe(p, 9), hit('attack')], ['dodge', 'dodge', 'Dodge through danger', (p) => lvl() && foe(p, 7), hit('dodge')], ['parry', 'parry', 'Hold to block', (p) => lvl() && foe(p, 6) && p.state !== 'attack1', hit('parry')],
    ['heavy', 'heavy', 'Heavy attack', (p) => foe(p, 8), hit('heavy')], ['build', 'build', 'Stand on a ring, build', (p) => game.flow.state === 'home' && !game.base.raidActive && !game.base.built.length && game.save.data.scrap >= 10 && game.base.menu?.(p.index)?.kind !== 'build', hit('build')], ['spell1', 'spell1', (p) => 'Cast ' + (game.combat.SPELLS?.[p.classId]?.spell1?.name || 'magic'), (p) => foe(p, 14) && p.mana > 40, hit('spell1')], ['spell2', 'spell2', (p) => 'Cast ' + (game.combat.SPELLS?.[p.classId]?.spell2?.name || 'magic'), (p) => foe(p, 14) && p.mana > 40, hit('spell2')], ['ultimate', 'ultimate', 'Release your ultimate', (p) => p.ult >= p.maxUlt && foe(p, 16), hit('ultimate')],
  ];
  // Job 4 decides what fighting teaches, where and when (combat/lessons.js). Lifting a partner and finishing a foe already have their own line in the display.
  const PLACES = ['home', 'r1-l1', 'r1-l2', 'r1-l3', 'r1-boss'], L = game.combat.LESSONS;
  const STEPS = !L ? BASICS : [...BASICS.filter((b) => ['move', 'look', 'jump', 'view', 'build'].includes(b[0])), ...L.filter((l) => l.id !== 'revive' && l.id !== 'finish').map((l) => {
    const event = Array.isArray(l.done); if (event) game.events.on(l.done[0], (d) => game.players.forEach((p, i) => { if (!l.match || l.match(p)(d)) count[i][l.id] = (count[i][l.id] || 0) + 1; }));
    return [l.id, l.button, (p) => { const n = (l.button === 'spell1' || l.button === 'spell2') && l.id !== 'weave' && game.combat.SPELLS?.[p.classId]?.[l.button]?.name; return n ? 'Cast ' + n : l.text; }, (p) => lvl() && PLACES.indexOf(game.flow.sceneId) >= PLACES.indexOf(l.from) && l.ready(game, p), (i) => (event ? (count[i][l.id] || 0) >= l.done[1] : l.done(game, game.players[i]))];
  })];
  const now = [null, null], wait = [1.5, 1.5], done = [0, 0], age = [0, 0]; const seen = (i) => { const d = game.save.data; if (!Array.isArray(d.taught)) d.taught = [{}, {}]; return d.taught[i]; };
  return { update(dt) {
    for (let i = 0; i < 2; i++) {
      const box = S.hud.halves[i].teach, p = game.players[i], s = now[i];
      if (s) { age[i] += dt; if (done[i] > 0) { if ((done[i] -= dt) <= 0) { now[i] = null; wait[i] = 1.2; box.classList.add('off'); } } else if (s[4](i) && age[i] > 0.25) { seen(i)[s[0]] = 1; done[i] = 0.7; box.classList.add('done'); S.sound('taught', i); } else if (!s[3](p) && (age[i] > 2 || S.busyFight(p)) || p.downed || inp.owner[i]) { now[i] = null; wait[i] = 1; box.classList.add('off'); } else if (age[i] > 16) { seen(i)[s[0]] = 1; now[i] = null; wait[i] = 2; box.classList.add('off'); } continue; }
      if ((wait[i] -= dt) > 0 || p.downed || inp.owner[i] || S.results.on) continue; const got = seen(i), n = STEPS.find((q) => !got[q[0]] && q[3](p)); if (!n) { wait[i] = 0.4; continue; }
      now[i] = n; age[i] = 0; done[i] = 0; box.innerHTML = `${n[1] ? button(n[1], i, inp.raw[i].pad) : ''}<span>${typeof n[2] === 'function' ? n[2](p) : n[2]}</span>`; box.className = 'prompt teach' + (n[1] ? '' : ' plain');
    }
  }, reset() { now[0] = now[1] = null; S.hud.halves.forEach((h) => h.teach.classList.add('off')); } };
}
