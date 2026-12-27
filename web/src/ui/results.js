// What the two of you just did, shown once back at the shrine. It never blocks: walk away and it fades, or press A.
import { moon } from './mist.js';
import { button, icon } from './icons.js';
import { lettering } from './letters.js';
import { classVars } from './style.js';
const fresh = () => ({ start: 0, foes: [0, 0], guard: [0, 0], hurt: [0, 0], lift: [0, 0], dealt: [0, 0], combos: 0, essence: 0, scrap: 0 });
export function createResults(S) {
  const { game, el, inp } = S, root = el('div', 'layer res off', S.stage); let run = fresh(), left = 0, pending = null; const E = game.events, who = (h) => h.source?.kind === 'player' ? h.source.index : h.source?.player?.index;
  const begin = () => { run = fresh(); run.start = game.time; run.essence = game.save.data.essence; run.scrap = game.save.data.scrap; };
  E.on('scene:enter', () => { if (pending) { const p = pending; pending = null; show(p); } begin(); }); E.on('raid:start', begin);
  E.on('hit', ({ target, hit }) => { if (target.kind === 'player') run.hurt[target.index] += hit.amount; else { const i = who(hit); if (i != null) run.dealt[i] += hit.amount; } });
  E.on('death', ({ target, hit }) => { const i = who(hit); if (i != null && target.team === 'enemy') { run.foes[i]++; run.dealt[i] += 0; } }); E.on('block', ({ target }) => { if (target?.kind === 'player') run.guard[target.index]++; }); E.on('revived', ({ player }) => run.lift[1 - player.index]++); E.on('combat:combo', () => run.combos++);
  const take = (title) => ({ ...run, title, time: game.time - run.start, essence: game.save.data.essence - run.essence, scrap: game.save.data.scrap - run.scrap });
  E.on('level:complete', ({ sceneId }) => { pending = take(sceneId.endsWith('boss') ? 'The Stag is free' : 'The way is clear'); }); E.on('raid:won', (d) => { const r = take('Dawn'); show({ ...r, essence: d?.essence ?? r.essence, scrap: d?.scrap ?? r.scrap, perfect: d?.perfect }); });
  function award(r, i) { const best = (k) => r[k][i] > r[k][1 - i] || (r[k][i] === r[k][1 - i] && r[k][i] > 0 && i === 0), untouched = r.hurt[i] === 0 && r.dealt[i] > 0; return r.lift[i] && best('lift') ? ['hand', 'Never left them behind'] : untouched ? ['star', 'Untouched'] : r.guard[i] > 1 && best('guard') ? ['guard', 'Steady hands'] : best('foes') ? ['sword', 'Cleared the path'] : r.dealt[i] >= r.dealt[1 - i] && r.dealt[i] ? ['star', 'Hit the hardest'] : ['heart', 'Kept the light']; }
  function show(r) {
    const t = Math.round(r.time), rows = [['Drowned freed', 'foes'], ['Blocks', 'guard'], ['Damage dealt', 'dealt'], ['Times you lifted them', 'lift']];
    root.innerHTML = game.players.map((p, i) => { const a = award(r, i); return `<div class="rc ${'ab'[i]}" style="${classVars(p.classId)}"><div class="moonb">${moon()}</div><h2>${lettering(r.title)}</h2><div class="aw">${icon(a[0])}${a[1]}</div>${rows.map(([n, k], j) => `<div class="st" style="--d:${(0.15 + j * 0.09).toFixed(2)}s"><span>${n}</span><b>${Math.round(r[k][i])}</b></div>`).join('')}<div class="st"><span>Moves made together</span><b>${r.combos}</b></div><div class="st"><span>Time</span><b>${Math.floor(t / 60)}:${String(t % 60).padStart(2, '0')}</b></div><div class="sum">${r.essence > 0 ? `<span class="price">${icon('essence')}+${r.essence}</span>` : ''}${r.scrap > 0 ? `<span class="price">${icon('scrap')}+${r.scrap}</span>` : ''}${r.perfect ? `<span class="price">${icon('heart')}Untouched Heart</span>` : ''}</div><div class="foot"><span class="hint">${button('jump', i, inp.raw[i].pad)} Continue</span></div></div>`; }).join('');
    root.classList.remove('off'); left = 12; S.sound('results');
  }
  const api = { then: null }; const hide = () => { const go = api.then; api.then = null; if (go && left > 0 || go && root.className.indexOf('off') < 0) go(); left = 0; root.classList.add('off'); };
  return Object.assign(Object.defineProperty(api, 'on', { get: () => left > 0 }), { hide, input(i) { if (left > 0 && left < 11.3 && !inp.owner[i] && inp.raw[i].ok) { inp.swallow(i, 'jump'); S.sound('accept', i); hide(); } }, update(dt) { if (left > 0 && (left -= dt) <= 0) hide(); } });
}
