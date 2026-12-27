// What to teach, where, and when. For the interface (job 8): show one at a time, per player, and drop it once done has happened.
// from: first place it may appear. ready(game, player): worth showing now. done: [event, how many times], or a test on the player.
import { flat } from './util.js';
const ORDER = ['home', 'r1-l1', 'r1-l2', 'r1-l3', 'r1-boss'], foe = (g, p, r) => g.entities.nearest(p.pos, r, 'enemy'), mine = (p) => (d) => (d.player || d.target || d.hit?.source) === p;
export const LESSONS = [
  // Lantern Marsh: hit, get out of the way, turn a blow aside.
  { id: 'attack', from: 'r1-l1', button: 'attack', text: 'Attack', ready: (g, p) => !!foe(g, p, 5), done: (g, p) => p.state === 'attack3' },
  { id: 'dodge', from: 'r1-l1', button: 'dodge', text: 'Dodge the orange marks', ready: (g, p) => !!foe(g, p, 7), done: (g, p) => p.state === 'dodge' && !!foe(g, p, 7) },
  { id: 'parry', from: 'r1-l1', button: 'parry', text: 'Parry the white flash', ready: (g, p) => !!foe(g, p, 4), done: ['parry', 1], match: mine },
  { id: 'spell', from: 'r1-l1', button: 'spell1', text: 'Use your magic', ready: (g, p) => p.mana > 60 && !!foe(g, p, 13), done: ['spell', 1], match: mine },
  { id: 'revive', from: 'r1-l1', button: 'interact', text: 'Hold to lift your partner', ready: (g, p) => !p.downed && g.players[1 - p.index].downed, done: (g, p) => p.state === 'revive' },
  // The Sunken Stair: break their guard.
  { id: 'heavy', from: 'r1-l2', button: 'heavy', text: 'Heavy hits break guard', ready: (g, p) => !!foe(g, p, 5), done: (g, p) => p.state === 'heavy' },
  { id: 'finish', from: 'r1-l2', button: 'heavy', text: 'Gold sparks: finish it', ready: (g, p) => !!g.combat.arts.openFoe(p, 5), done: ['combat:finisher', 1], match: mine },
  { id: 'spell2', from: 'r1-l2', button: 'spell2', text: 'Your second spell', ready: (g, p) => p.mana > 60 && !!foe(g, p, 13), done: ['spell', 3], match: mine },
  { id: 'together', from: 'r1-l2', button: null, text: 'Mix your magic together', ready: (g, p) => !!foe(g, p, 13) && flat(p.pos, g.players[1 - p.index].pos) < 12, done: ['spell:combo', 1] },
  // Hall of the Quiet Machine: weave.
  { id: 'weave', from: 'r1-l3', button: 'spell1', text: 'Three hits, then magic', ready: (g, p) => p.weave > 0, done: ['combat:woven', 1], match: mine },
  { id: 'ultimate', from: 'r1-l2', button: 'ultimate', text: 'You are glowing. Let go', ready: (g, p) => p.ult >= p.maxUlt && !!foe(g, p, 16), done: (g, p) => p.state === 'ultimate' },
  { id: 'resonance', from: 'r1-boss', button: 'heavy', text: 'Both heavy at once', ready: (g, p) => { const e = foe(g, p, 6); return !!e && flat(e.pos, g.players[1 - p.index].pos) < 6; }, done: ['combat:combo', 1] },
];
export const lessonAllowed = (l, scene) => ORDER.indexOf(scene) >= ORDER.indexOf(l.from);
