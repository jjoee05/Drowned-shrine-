// Title: the live world behind lettering that is still under water. Each level finished lowers the waterline, so the name of the game surfaces as you win it back.
import { layout, lettering } from './letters.js';
import { button } from './icons.js';
import { PALETTE } from '../core/art.js';
const W = 1480, H = 520, hex = (c) => '#' + c.getHexString();
// The O is the broken moon. It mends when Vael is freed.
function art(under, mended) {
  const line = (text, y, h, weight, space) => { const l = layout(text, { weight, space }), s = h / 100, x0 = (W - l.w * s) / 2; return l.parts.map((p) => { const t = `translate(${(x0 + p.x * s).toFixed(1)} ${(y + h - h * p.s).toFixed(1)}) scale(${(s * p.s).toFixed(3)})`; if (p.ch !== 'O' || h < 150) return `<path transform="${t}" d="${p.d}"/>`; return `<g transform="${t}"><path d="${p.d}"/><g fill="none" stroke="${hex(PALETTE.safe)}" stroke-width="3" opacity=".95">${mended ? `<circle cx="47" cy="50" r="23" fill="${hex(PALETTE.safe)}" fill-opacity=".35"/>` : '<path d="M47 27A23 23 0 0 0 40 72M52 27.500A23 23 0 0 1 64 66M46 27L52 42L42 52L50 73"/>'}</g></g>`; }).join(''); };
  const fill = under ? 'url(#u)' : 'url(#a)';
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><defs><linearGradient id="a" x1="0" y1="0" x2="0" y2="${H}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${hex(PALETTE.foam)}"/><stop offset=".45" stop-color="${hex(PALETTE.bone)}"/><stop offset="1" stop-color="${hex(PALETTE.moon)}"/></linearGradient><linearGradient id="u" x1="0" y1="80" x2="0" y2="${H}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${hex(PALETTE.safe)}"/><stop offset="1" stop-color="${hex(PALETTE.water)}"/></linearGradient></defs><g fill="${fill}">${line('THE', 0, 50, 0.95, 26)}${line('DROWNED', 86, 196, 1.12, 11)}${line('SHRINE', 330, 160, 1.05, 24)}</g></svg>`;
}
export function createTitle(S) {
  const { game, el, inp, sound } = S, root = el('div', 'layer', S.stage), logo = el('div', '', root), menu = el('div', 'menu', root), ask = el('div', 'ask panel off', root), foot = el('div', 'foot sh1', root), any = el('div', 'any', root); root.id = 'title'; any.innerHTML = lettering('Press any button'); logo.id = 'logo';
  let at = 0, items = [], state = 'splash', opened = false;
  function draw() {
    const d = game.save.data, freed = d.bossesDone.length > 0, y = freed ? 505 : 212 + Math.min(3, d.levelsDone.length) * 72, uri = (u) => `url("data:image/svg+xml,${encodeURIComponent(art(u, freed))}")`, below = uri(true), n = Math.max(2, Math.round((H - y) / 7)), h = (H - y) / n;
    // Two still pictures of the drowned part, each bent differently, breathe into one another. Cheap enough for a console, and it reads as water.
    let html = `<div class="up" style="height:${y}px;bottom:auto;background:${uri(false).replace(/"/g, '&quot;')} no-repeat"></div>`; const bg = below.replace(/"/g, '&quot;');
    for (const flip of [1, -1]) { html += `<div class="deep ${flip > 0 ? 'd1' : 'd2'}">`; for (let i = 0; i < n && y < 500; i++) html += `<div class="slice" style="left:${(-30 + flip * (2 + 8 * Math.min(1, i / 16)) * Math.sin(i * 0.42 + (flip > 0 ? 0 : 0.9))).toFixed(1)}px;top:${(y + i * h).toFixed(1)}px;height:${(h + 0.4).toFixed(1)}px;background-image:${bg};background-position:30px ${(-y - i * h).toFixed(1)}px"></div>`; html += '</div>'; }
    logo.innerHTML = html + `<div class="glow" style="top:${y}px"></div><div class="line" style="top:${y - 1}px"></div>`;
  }
  function build() {
    const has = game.save.exists() && (game.save.data.levelsDone.length || game.save.data.buildings.length || game.save.data.essence > 0 || game.save.data.started);
    items = [...(has ? [['Continue', () => S.start()]] : []), ['New journey', () => (has ? question() : begin())], ['Settings', () => S.menus.open('settings')], ['Controls', () => S.menus.open('controls')]];
    const d = game.save.data, left = game.flow.nextLevel(), hrs = Math.floor((d.played || 0) / 3600), min = Math.floor((d.played || 0) / 60) % 60, sum = `${left ? 'Next, ' + game.world.levels[left].name : 'Mirefall is free'}${d.played > 60 ? `<i></i>${hrs ? hrs + ' h ' : ''}${min} min` : ''}`; menu.innerHTML = items.map(([n]) => `<div class="row"><span>${lettering(n)}${n === 'Continue' ? `<small>${sum}</small>` : ''}</span></div>`).join(''); at = 0; mark();
  }
  const footer = () => { const same = inp.raw[0].pad === inp.raw[1].pad && inp.raw[0].pad; foot.innerHTML = same ? `<span class="hint">${button('move', 0, true)} Move</span><span class="hint">${button('jump', 0, true)} Choose</span>` : [0, 1].map((i) => `<span class="hint">${button('jump', i, inp.raw[i].pad)} Player ${i + 1} choose</span>`).join(''); };
  const mark = () => [...menu.children].forEach((c, i) => c.classList.toggle('on', i === at));
  function question() { state = 'ask'; ask.innerHTML = `<div style="font-size:36px;margin-bottom:12px">Leave your old journey behind?</div><div class="dim" style="margin-bottom:24px">Everything you built will be lost.</div><div style="display:flex;justify-content:center;gap:50px"><span class="hint">${button('jump', 0, inp.raw[0].pad)} Begin again</span><span class="hint">${button('dodge', 0, inp.raw[0].pad)} Keep it</span></div>`; ask.classList.remove('off'); menu.classList.add('off'); }
  function begin() { game.save.reset(); state = 'menu'; S.select.open(); }
  const api = {
    root, get state() { return state; },
    show(on) { root.classList.toggle('off', !on); if (on) { draw(); build(); state = opened ? 'menu' : 'splash'; root.classList.toggle('splash', !opened); ask.classList.add('off'); menu.classList.remove('off'); footer(); if (game.render) S.shot.set('title'); } },
    update() {
      const pads = inp.raw.map((r) => +r.pad).join(''); if (pads !== api.pads) { api.pads = pads; footer(); }
      if (state === 'splash') { if (inp.raw.some((r) => r.ok || r.back || Object.values(r.hit).some(Boolean))) { opened = true; state = 'menu'; root.classList.remove('splash'); sound('accept'); } return; }
      for (const r of inp.raw) {
        if (state === 'ask') { if (r.ok) { sound('accept'); begin(); return; } if (r.back) { sound('back'); state = 'menu'; ask.classList.add('off'); menu.classList.remove('off'); } continue; }
        const d = r.down - r.up; if (d) { at = (at + d + items.length) % items.length; mark(); sound('move'); } if (r.ok) { sound('accept'); items[at][1](); return; }
      }
    },
  };
  return api;
}
export { lettering };
