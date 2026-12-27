// The build wheel. Point with the left stick, build with A. One wheel per player, and the world keeps moving.
// Works with whatever game.base offers: BUILDINGS, place(node, type), and when job 7 adds them, upgrade(node), repair(node), remove(node).
import { MAGIC } from '../core/art.js'; import { lettering } from './letters.js'; import { dial, mist } from './mist.js';
import { button, buildingIcon, icon } from './icons.js';
// Each defence shines in its own light.
const LIGHT = { bolt: '#stormbinder', wall: 'moss', frost: 'moon', mirror: '#glasswright', ember: 'danger', bell: 'gold', kennel: '#bonesinger', lantern: 'sun', cannon: 'safe', upgrade: 'safe', repair: 'sun', sell: 'stone' };
const light = (id = '') => { const v = LIGHT[id.split(':')[0]] || 'safe'; return v[0] === '#' ? '#' + MAGIC[v.slice(1)].edge.getHexString() : `var(--${v})`; };
export function createRadial(S) {
  const { game, el, inp, sound } = S, wheels = [0, 1].map((i) => ({ box: el('div', 'wheel off fade', S.hud.halves[i].h), node: null, at: 0, opts: [], key: '' })), REACH = 2.6;
  const at = (node) => game.base.built.find((b) => b.node?.id === node.id), nodeFor = (p) => { let best = null, d = REACH; if (game.base.ownsMenu) return null; for (const n of game.world.level.buildNodes || []) { const q = Math.hypot(n.x - p.pos.x, n.z - p.pos.z); if (q < d) { d = q; best = n; } } return best && at(best) && !tend(at(best)).length ? null : best; };
  const words = (B) => B.about || B.blurb || B.text || B.desc || [B.dmg && `Hits for ${B.dmg}`, B.range && `reaches ${B.range}\u00a0m`, !B.dmg && B.hp && `Blocks with ${B.hp} health`].filter(Boolean).join(', ');
  function tend(b) { const G = game.base, B = G.BUILDINGS[b.type] || {}, o = [], call = (f) => () => f.call(G, b.node); const next = G.upgradeCost?.(b.node); if (G.upgrade && next !== null && next !== false) o.push({ name: 'Upgrade', ic: icon('up'), cost: next || 0, about: `${B.name}, tier ${(b.tier || 1) + 1}`, go: call(G.upgrade) }); if (G.repair && b.e && b.e.hp < b.e.maxHp) o.push({ name: 'Repair', ic: icon('hammer'), cost: G.repairCost?.(b.node) || 0, about: 'Make it whole', go: call(G.repair) }); const rm = G.remove || G.sell; if (rm) o.push({ name: 'Take down', ic: icon('close'), cost: 0, about: 'Returns some scrap', go: call(rm) }); return o; }
  // Job 7's own list, with prices and reasons already worked out.
  const fromMenu = (i, m) => m.items.map((q, k) => ({ id: m.kind === 'build' ? q.id : null, raw: q.id, name: q.name, ic: m.kind === 'build' ? buildingIcon(q.id, q.name) : icon({ repair: 'hammer', upgrade: 'up', 'upgrade:a': 'star', 'upgrade:b': 'heart', sell: 'close', move: 'link', skyfall: 'star', leviathan: 'heart', storm: 'stormbinder', rod: 'bolt', thorn: 'wall', gate: 'gate' }[q.id] || q.icon || 'up'), cost: q.cost, about: m.kind === 'build' ? q.text : q.gives || q.text, tip: q.hint, sure: q.id === 'sell', no: () => !(game.base.menu(i)?.items[k]?.ok ?? true), go: () => { const n = game.base.menu(i); if (!n || n.kind !== m.kind) return false; game.base.choose(i, k - n.index); return game.base.confirm(i); } }));
  function open(i, node, m) {
    const w = wheels[i], b = !m && at(node); w.node = node; w.kind = m?.kind; w.title = m?.kind === 'building' ? m.title : ''; w.opts = m ? fromMenu(i, m) : b ? tend(b) : Object.entries(game.base.BUILDINGS).map(([id, B]) => ({ id, raw: id, name: B.name, ic: buildingIcon(id, B.name), cost: B.cost || 0, about: words(B), go: () => game.base.place(node, id) })); if (!w.opts.length) { w.node = null; return; }
    w.at = Math.max(0, w.opts.findIndex((o) => o.id && o.id === game.base.choice?.[i])); w.key = ''; w.sure = -1; inp.take(i, 'wheel'); build(i); w.turn = undefined; S.hud.halves[i].h.classList.add('wheeling'); w.box.classList.remove('off'); draw(i); sound('open', i);
  }
  function close(i) { wheels[i].node = null; wheels[i].box.classList.add('off'); S.hud.halves[i].h.classList.remove('wheeling'); inp.give(i, 'wheel'); }
  // The wheel is built once when it opens. After that only light moves, so nothing restarts or stutters.
  function build(i) {
    const w = wheels[i], n = w.opts.length; w.box.style.setProperty('--mist', `url(${mist()})`);
    w.box.innerHTML = `<div class="disc"><i class="fogw"></i></div><div class="dials">${dial()}</div>${Array.from({ length: 14 }, (_, k) => { const a = k * 2.4, r = 60 + (k * 53) % 250; return `<s class="st" style="left:${(Math.sin(a) * r).toFixed(0)}px;top:${(Math.cos(a) * r).toFixed(0)}px;animation-delay:${(-k * 0.37).toFixed(2)}s"></s>`; }).join('')}<div class="ray"></div>${w.opts.map((q, k) => { const a = k / n * 6.2832; return `<div class="opt" style="--l:${light(q.raw)};left:${(Math.sin(a) * 262).toFixed(0)}px;top:${(-Math.cos(a) * 262).toFixed(0)}px;--d:${(k * 0.03).toFixed(2)}s"><b></b>${q.ic}</div>`; }).join('')}<div class="mid"></div><div class="tipline"></div><div class="foot"></div>`;
  }
  function draw(i) {
    const w = wheels[i], scrap = game.save.data.scrap, key = [w.at, scrap, inp.raw[i].pad, w.sure].join(); if (key === w.key) return; w.key = key; const n = w.opts.length, o = w.opts[w.at], poor = o.no ? o.no() : o.cost > scrap, pad = inp.raw[i].pad, $ = (c) => w.box.querySelector(c);
    w.box.style.setProperty('--l', light(o.raw)); w.box.querySelectorAll('.opt').forEach((e, k) => { const q = w.opts[k]; e.classList.toggle('on', k === w.at); e.classList.toggle('poor', !!(q.no ? q.no() : q.cost > scrap)); }); const turn = w.at / n * 360, was = w.turn ?? turn; w.turn = was + ((turn - was + 540) % 360) - 180; $('.ray').style.transform = `rotate(${w.turn.toFixed(1)}deg)`;
    const m = $('.mid'); m.innerHTML = `<div class="orb">${o.ic}</div>${w.title ? `<span class="dim">${w.title}</span>` : ''}<b>${lettering(o.sure && w.sure === w.at ? 'Press again' : o.name)}</b><span>${o.about}</span>${o.cost ? `<span class="price${poor ? ' poor' : ''}">${icon('scrap')}${o.cost}<small>of ${scrap}</small></span>` : ''}`; $('.tipline').textContent = o.tip || ''; $('.foot').innerHTML = `<span class="hint sh1">${button('move', i, pad)} Point</span><span class="hint sh1">${button('jump', i, pad)} ${o.id ? 'Build' : 'Do it'}</span><span class="hint sh1">${button('dodge', i, pad)} Close</span>`;
  }
  return { nodeFor, at, close, get open0() { return !!(wheels[0].node || wheels[1].node); },
    input(i) { const p = game.players[i]; if (wheels[i].node || inp.owner[i] || game.paused || !inp.raw[i].hit.build || p.downed || p.manning) return; if (game.flow.state !== 'home') return; const m = game.base.menu?.(i); if (m) { if (m.kind === 'build' || m.kind === 'building') { inp.swallow(i, 'build'); open(i, m.node, m); } return; } if (game.base.menu) return; const n = nodeFor(p); if (n) { inp.swallow(i, 'build'); open(i, n); } },
    update() {
      for (let i = 0; i < 2; i++) {
        const w = wheels[i], r = inp.raw[i]; if (!w.node) continue; const m = game.base.menu?.(i); if (game.players[i].downed || (game.base.menu && m?.node !== w.node) || r.back || r.hit.build && w.key && !r.pad) { close(i); sound('back', i); continue; }
        const n = w.opts.length, was = w.at, len = Math.hypot(r.move.x, r.move.y); if (r.pad && len > 0.5) w.at = Math.round((Math.atan2(r.move.x, r.move.y) + 6.2832) / 6.2832 * n) % n; else if (!r.pad) w.at = (w.at + (r.right || r.down) - (r.left || r.up) + n) % n; if (w.at !== was) { w.sure = -1; sound('move', i); if (w.opts[w.at].id && game.base.choice) game.base.choice[i] = w.opts[w.at].id; }
        if (r.ok) { const o = w.opts[w.at]; if (o.sure && w.sure !== w.at) { w.sure = w.at; w.key = ''; sound('move', i); draw(i); continue; } if ((!o.no && o.cost > game.save.data.scrap) || o.go() === false) { sound('deny', i); w.box.querySelector('.mid').animate([{ transform: 'translateX(-9px)' }, { transform: 'translateX(9px)' }, { transform: 'none' }], 240); } else { if (o.id && game.base.choice) game.base.choice[i] = o.id; sound('accept', i); close(i); continue; } }
        draw(i);
      }
    } };
}
