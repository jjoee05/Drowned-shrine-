// Spending essence at the Heart. Each player gets their own half, so both can choose at the same time.
import { moon } from './mist.js';
import { button, icon } from './icons.js';
import { lettering } from './letters.js';
import { classVars } from './style.js';
const star = 'M26 5C27.5 19 33 24.5 47 26C33 27.5 27.5 33 26 47C24.5 33 19 27.5 5 26C19 24.5 24.5 19 26 5Z';
const node = (kind) => `<svg class="k k-${kind}" viewBox="0 0 52 52"><path d="${star}"/>${kind === 'next' ? '<circle cx="26" cy="26" r="23" stroke-dasharray="5 7"/>' : ''}</svg>`;
export function createTree(S) {
  const { game, el, inp, sound } = S, st = [0, 1].map((i) => ({ box: el('div', 'tree panel off fade', S.hud.halves[i].h), on: false, col: 0, at: [0, 0], key: '' }));
  const set = (i) => Object.entries(game.combat.UPGRADES?.[game.players[i].classId] || {}), owned = (i, k) => (game.save.data.upgrades[i] ||= {})[k] | 0;
  const heart = (i) => { const m = game.base.menu?.(i); return m?.kind === 'heart' ? m : null; }, relics = (i) => (heart(i)?.items || []).filter((q) => q.relic);
  const near = (p) => { if (game.base.menu) return !!heart(p.index); const s = game.world.level.shrine; return !!s && game.flow.state === 'home' && !game.base.raidActive && !p.downed && Math.hypot(s.x - p.pos.x, s.z - p.pos.z) < (game.base.shrine?.radius || 1.5) + 2.6; };
  function open(i) { const s = st[i]; s.on = true; s.key = ''; s.col = 0; set(i).forEach(([k], c) => (s.at[c] = Math.min(5, owned(i, k)))); inp.take(i, 'tree'); s.box.classList.remove('off'); draw(i); sound('open', i); }
  function close(i) { st[i].on = false; st[i].box.classList.add('off'); inp.give(i, 'tree'); }
  function buy(i, path, n) {
    const have = owned(i, path), d = game.save.data; if (n.tier !== have + 1 || d.essence < n.cost) return false;
    if (game.base.menu) { const m = heart(i), k = m ? m.items.findIndex((q) => q.path === path) : -1; if (k < 0) return false; game.base.choose(i, k - m.index); return game.base.confirm(i); }
    d.essence -= n.cost; d.upgrades[i][path] = have + 1; game.save.write(); game.events.emit('ui:upgrade', { player: game.players[i], path, tier: n.tier, name: n.name }); return true;
  }
  function wear(i, q) { const m = heart(i), k = m ? m.items.findIndex((x) => x.id === q.id) : -1; if (k < 0) return false; game.base.choose(i, k - m.index); return game.base.confirm(i); }
  const pages = (i) => set(i).length + (relics(i).length ? 1 : 0);
  function drawRelics(s, i) { const R = relics(i), q = R[(s.rat = Math.min(s.rat || 0, R.length - 1))], pad = inp.raw[i].pad, key = 'relic' + [s.rat, pad, R.map((r) => r.id + r.worn).join()].join('|'); if (key === s.key) return; s.key = key; s.box.innerHTML = `<div class="hd"><span>Relics</span></div><div class="dim">Carry one each</div><div class="cols"><div class="col on">${R.map((r, j) => `<div class="nd${r.worn ? ' own' : ''}${j === s.rat ? ' at' : ''}">${icon('relic')}<span>${r.name}${r.worn ? ', carried' : ''}</span></div>`).join('')}</div></div><div class="det"><b>${q.name}</b><div>${q.text}</div></div><div class="foot"><span class="hint">${button('jump', i, pad)} ${q.verb || 'Carry'}</span><span class="hint">${button('dodge', i, pad)} Close</span></div>`; }
  function draw(i, fresh = '') {
    const s = st[i], P = set(i); if (s.col >= P.length) { drawRelics(s, i); return; } const key = [s.col, s.at.join(), game.save.data.essence, P.map(([k]) => owned(i, k)).join(), inp.raw[i].pad, game.players[i].classId].join('|'); if (key === s.key) return; s.key = key; if (!P.length) return;
    const [pk, path] = P[s.col], n = path.nodes[s.at[s.col]], have = owned(i, pk), pad = inp.raw[i].pad, own = n.tier <= have, next = n.tier === have + 1, poor = n.cost > game.save.data.essence;
    s.box.style.cssText = classVars(game.players[i].classId); s.box.innerHTML = `<div class="moonb">${moon()}</div><div class="hd"><span>${lettering(game.characters.CLASSES[game.players[i].classId].name)}</span><span class="price es">${icon('essence')}${game.save.data.essence}</span></div><div class="cols">${P.map(([k, p], c) => { const h = owned(i, k); return `<div class="col${c === s.col ? ' on' : ''}"><div class="pn">${lettering(p.name)}</div><div class="ab dim">${p.about}</div>${p.nodes.map((q, j) => `<div class="nd ${q.tier <= h ? 'own' : q.tier > h + 1 ? 'far' : ''}${c === s.col && j === s.at[c] ? ' at' : ''}">${node(q.tier <= h ? 'own' : q.tier > h + 1 ? 'far' : 'next').replace('class="k"', `class="k${fresh === k + q.tier ? ' bought' : ''}"`)}<span>${q.name}</span></div>`).join('')}</div>`; }).join('')}</div>
      <div class="det"><div class="r"><b>${n.name}</b><span class="price es${!own && poor ? ' poor' : ''}">${own ? 'Yours' : icon('essence') + n.cost}</span></div><div>${n.text}</div></div><div class="foot">${next ? `<span class="hint">${button('jump', i, pad)} ${poor ? 'Not enough essence' : 'Learn'}</span>` : `<span class="dim">${own ? '' : 'Learn the one above first'}</span>`}<span class="hint">${button('dodge', i, pad)} Close</span>${relics(i).length ? `<span class="hint">${button('next', i, pad)} Relics</span>` : ''}</div>`;
  }
  // Can this player learn anything right now? Worked out only when the essence or the class changes.
  const know = [0, 1].map(() => ({ e: -1, c: '', can: false }));
  function can(i) { const q = know[i], e = game.save.data.essence, c = game.players[i].classId; if (q.e !== e || q.c !== c) { q.e = e; q.c = c; q.can = set(i).some(([k, p]) => p.nodes.some((n) => n.tier === owned(i, k) + 1 && n.cost <= e)); } return q.can; }
  return { near, close, can,
    input(i) { if (st[i].on || inp.owner[i] || game.paused || game.players[i].manning || !(inp.raw[i].hit.interact || (game.base.menu && inp.raw[i].hit.build)) || !near(game.players[i]) || game.players[1 - i].downed) return; const b = game.world.level.bell, p = game.players[i].pos; if (game.flow.raidDue() && b && Math.hypot(b.x - p.x, b.z - p.z) < 2.6) return; inp.swallow(i, 'interact'); inp.swallow(i, 'build'); open(i); },
    update() {
      for (let i = 0; i < 2; i++) {
        const s = st[i], r = inp.raw[i]; if (!s.on) continue; if (r.back || !near(game.players[i])) { close(i); sound('back', i); continue; } const P = set(i); if (!P.length) { close(i); continue; }
        if (r.left || r.right) { const n = pages(i); s.col = (s.col + (r.right ? 1 : n - 1)) % n; sound('move', i); } const d = r.down - r.up;
        if (s.col >= P.length) { const R = relics(i); if (!R.length) { s.col = 0; continue; } if (d) { s.rat = ((s.rat || 0) + d + R.length) % R.length; sound('move', i); } if (r.ok) { sound(wear(i, R[s.rat || 0]) ? 'accept' : 'deny', i); s.key = ''; } draw(i); continue; } if (d) { s.at[s.col] = Math.max(0, Math.min(5, s.at[s.col] + d)); sound('move', i); }
        if (r.ok) { const [k, p] = P[s.col], n = p.nodes[s.at[s.col]]; if (buy(i, k, n)) { sound('learn', i); const pl = game.players[i]; game.combat.fx?.burst('aura', pl.pos, { color: pl.classId, count: 5 }); game.combat.fx?.ring(pl.pos, { kind: 'glyph', color: pl.classId, radius: 3, life: 1.6 }); s.at[s.col] = Math.min(5, s.at[s.col] + 1); s.key = ''; draw(i, k + n.tier); continue; } sound('deny', i); }
        draw(i);
      }
    } };
}
