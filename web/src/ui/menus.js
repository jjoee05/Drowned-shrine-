// Pause, settings and controls. Either player can steer.
import { button } from './icons.js';
import { lettering } from './letters.js';
const HELP = [['move', 'Walk'], ['look', 'Look around'], ['jump', 'Jump'], ['dodge', 'Dodge'], ['attack', 'Attack, then keep the rhythm'], ['heavy', 'Heavy attack'], ['parry', 'Parry on the white flash'], ['interact', 'Lift partner, use, ring'], ['spell1', 'First spell'], ['spell2', 'Second spell'], ['ultimate', 'Ultimate, when it glows'], ['build', 'Build on a ring'], ['view', 'Camera distance, press the stick']];
export function createMenus(S) {
  const { game, el, inp, settings, sound } = S, root = el('div', 'layer off fade', S.stage), card = el('div', 'card panel', root); root.id = 'shade'; let page = '', from = '', at = 0, ask = null, fresh = false;
  const foot = (words) => `<div class="foot">${words.map(([b, t]) => `<span class="hint">${button(b, 0, inp.raw[0].pad)} ${t}</span>`).join('')}</div>`;
  const resume = () => { S.shot.set(''); S.still(false); S.book.close(); close(); game.paused = false; game.events.emit('pause', { paused: false }); };
  const leave = (to) => () => { resume(); game.flow.go(to); };
  const items = () => [['Carry on', resume], ['Settings', () => open('settings', 'pause')], ['Controls', () => open('controls', 'pause')], ...(game.flow.state === 'home' ? [] : [['Start again', leave(game.flow.sceneId), 'Lose your progress here?'], ['Go home', leave('home'), 'Lose your progress here?']]), ['Leave the game', () => { game.save.write(); location.reload(); }, 'Your journey is saved']];
  function draw() {
    if (page === 'pause') { card.className = 'card open side'; card.style.width = ''; card.innerHTML = `${ask ? `<h2>${lettering('Are you sure')}</h2>` : ''}${ask ? `<div style="font-size:32px;margin-bottom:10px">${ask[2]}</div>${foot([['jump', 'Yes'], ['dodge', 'No']])}` : `<div class="menu">${items().map(([n], i) => `<div class="row${i === at ? ' on' : ''}"><span>${lettering(n)}</span></div>`).join('')}</div>${foot([['move', 'Move'], ['jump', 'Choose'], ['dodge', 'Back']])}`}`; }
    if (page === 'settings') { card.className = 'card open side set'; card.style.width = ''; card.innerHTML = `<h2>${lettering('Settings')}</h2><div class="menu">${settings.rows.map((r, i) => `<div class="row${i === at ? ' on' : ''}"><span>${r.name}</span><span class="val">${r.bar ? `<span class="sl"><i style="transform:scaleX(${r.bar().toFixed(2)})"></i></span>` : ''}<span style="min-width:${r.bar ? 96 : 200}px;text-align:right">${r.text()}</span></span></div>`).join('')}</div>${foot([['move', 'Move and change'], ['dodge', 'Done']])}`; }
    if (page === 'controls') { card.className = 'card open ctl'; card.style.width = ''; const col = (i) => HELP.map(([b, t]) => `<div class="c"><span>${button(b, i, inp.raw[i].pad)}</span><span>${t}</span></div>`).join(''), same = inp.raw[0].pad && inp.raw[1].pad; card.innerHTML = `<h2>${lettering('Controls')}</h2><div class="cols2">${same ? col(0) : `<div><div class="dim" style="padding-left:208px">Player 1</div>${col(0)}</div><div><div class="dim" style="padding-left:208px">Player 2</div>${col(1)}</div>`}</div>${foot([['dodge', 'Back']])}`; }
  }
  function open(p, back = '') { if (!page) { inp.take(0, inp.owner[0] || 'menu'); inp.take(1, inp.owner[1] || 'menu'); } page = p; from = back; at = 0; fresh = true; ask = null; root.classList.remove('off'); S.title.root.classList.toggle('behind', true); root.classList.remove('in'); void root.offsetWidth; root.classList.add('in'); root.classList.toggle('wide', p === 'settings'); root.classList.toggle('all', p === 'controls'); draw(); }
  function close() { page = ''; S.title.root.classList.remove('behind'); root.classList.add('off'); inp.give(0, 'menu'); inp.give(1, 'menu'); }
  function back() { sound('back'); if (ask) { ask = null; draw(); return; } if (page === 'settings') game.save.write(); if (from) { open(from); return; } if (page === 'pause') resume(); else close(); }
  game.events.on('pause', ({ paused, by }) => { if (by === 'map') return; if (paused) { const who = inp.raw[1].hit.pause ? 1 : 0; S.shot.set('pause', who); S.still(true); S.book.open(0, who); sound('open'); } else { if (S.shot.mode === 'pause') { S.shot.set(''); S.still(false); } S.book.close(); if (page) close(); } });
  // The map button opens and closes the same menu.
  game.events.on('map:toggle', ({ player }) => { const i = player?.index ?? player ?? 0; if (game.flow.state === 'title' || game.flow.busy) return; if (S.book.on) { resume(); return; } if (inp.owner[i]) return; game.paused = true; S.shot.set('pause', i); S.still(true); S.book.open(0, i); sound('open'); game.events.emit('pause', { paused: true, by: 'map' }); });
  return { open, close, resume, get page() { return ask ? 'ask' : page; }, get on() { return !!page; },
    update() {
      if (fresh) { fresh = false; return; } // the press that opened this page must not also act on it
      for (const r of inp.raw) {
        if (!page) return; if (r.back) { back(); return; } const rows = page === 'settings' ? settings.rows : page === 'pause' && !ask ? items() : [];
        if (ask) { if (r.ok) { sound('accept'); const go = ask[1]; ask = null; go(); return; } continue; }
        const d = r.down - r.up; if (d && rows.length) { at = (at + d + rows.length) % rows.length; sound('move'); draw(); }
        if (page === 'settings') { const m = r.right - r.left || (r.ok ? 1 : 0); if (m) { rows[at].move(m); settings.apply(); sound('move'); draw(); } }
        else if (page === 'pause' && r.ok) { sound('accept'); const it = items()[at]; if (it[2]) { ask = it; draw(); } else it[1](); return; }
      }
    } };
}
