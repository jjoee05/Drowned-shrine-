// Choosing heroes: both at once, in one shot, each on their side. Few words: the hero does the talking.
import { icon, button } from './icons.js';
import { lettering } from './letters.js';
import { classVars } from './style.js';
export function createSelect(S) {
  const { game, el, inp, sound, shot } = S, root = el('div', 'layer off pickroot', S.stage), ids = Object.keys(game.characters.CLASSES); let on = false, leaving = 0, pads = ''; const ready = [false, false];
  const sides = [0, 1].map((i) => { const h = el('div', 'hero ' + 'ab'[i], root); h.innerHTML = '<div class="pips"></div><div class="nm drop"></div><div class="bl sh1"></div><div class="sps"></div><div class="fo"><span class="hs"></span><span class="rd drop"></span></div>'; const $ = (q) => h.querySelector(q); return { h, pips: $('.pips'), nm: $('.nm'), bl: $('.bl'), sps: $('.sps'), hs: $('.hs'), rd: $('.rd') }; }); const go = el('div', 'gomark drop', root); go.innerHTML = lettering('Together');
  const hints = (i) => { const p = inp.raw[i].pad; sides[i].hs.innerHTML = `<span class="hint">${button('prev', i, p)}${button('next', i, p)}</span><span class="hint">${button('jump', i, p)} Choose</span>`; };
  function pips() { sides.forEach((q, i) => { [...q.pips.children].forEach((n, k) => { n.classList.toggle('on', ids[k] === game.save.data.classes[i]); n.classList.toggle('no', ids[k] === game.save.data.classes[1 - i]); }); }); }
  function draw(i) {
    const q = sides[i], id = game.save.data.classes[i], C = game.characters.CLASSES[id], sp = game.combat.SPELLS?.[id] || {}; q.h.style.cssText = classVars(id); if (!q.pips.children.length) q.pips.innerHTML = ids.map((k) => `<span>${icon(k)}</span>`).join('');
    q.nm.innerHTML = lettering(C.name); q.bl.textContent = C.blurb; q.sps.innerHTML = ['spell1', 'spell2', 'ultimate'].map((k) => `<span>${icon(sp[k]?.name)}<b>${sp[k]?.name || ''}</b></span>`).join(''); q.h.classList.remove('in'); void q.h.offsetWidth; q.h.classList.add('in'); pips();
  }
  const mark = () => { sides.forEach((q, i) => q.h.classList.toggle('ready', ready[i])); root.classList.toggle('both', ready[0] && ready[1]); };
  const api = {
    get on() { return on; },
    open() { on = true; ready[0] = ready[1] = false; leaving = 0; S.title.show(false); root.classList.remove('off'); shot.set('select'); sides.forEach((q) => { q.rd.innerHTML = lettering('Ready'); }); draw(0); draw(1); hints(0); hints(1); mark(); },
    close() { if (!on) return; on = false; root.classList.add('off'); },
    update(dt) {
      const now = inp.raw.map((r) => +r.pad).join(''); if (now !== pads) { pads = now; hints(0); hints(1); }
      if (leaving) { if ((leaving -= dt) <= 0) { leaving = 0; S.start(); } return; }
      for (let i = 0; i < 2; i++) {
        const r = inp.raw[i], c = game.save.data.classes; if (Math.abs(r.look.x) > 0.05) shot.turn(i, r.look.x * dt * 3);
        if (r.back) { sound('back'); if (ready[i]) { ready[i] = false; mark(); } else { api.close(); S.title.show(true); return; } continue; } if (ready[i]) continue;
        const d = (r.right || r.hit.next ? 1 : 0) - (r.left || r.hit.prev ? 1 : 0); if (d) { let k = ids.indexOf(c[i]); do k = (k + d + ids.length) % ids.length; while (ids[k] === c[1 - i]); c[i] = ids[k]; shot.wear(i, c[i], d); shot.flash(i); sound('move', i); draw(i); pips(); }
        if (r.ok) { ready[i] = true; mark(); shot.play(i, 'attack3'); shot.flash(i); sound('ready', i); game.input.rumble?.(i, 0.4, 120); if (ready[1 - i]) leaving = 1.25; }
      }
    },
  };
  return api;
}
