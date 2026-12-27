// The build wheel. Point with the left stick, build with A. One wheel per player, and the world keeps moving.
// Works with whatever game.base offers: BUILDINGS, place(node, type), and when job 7 adds them, upgrade(node), repair(node), remove(node).
import { button, buildingIcon, icon } from './icons.js';
export function createRadial(S) {
  const { game, el, inp, sound } = S, wheels = [0, 1].map((i) => ({ box: el('div', 'wheel off fade', S.hud.halves[i].h), node: null, at: 0, opts: [], key: '' })), REACH = 2.6;
  const at = (node) => game.base.built.find((b) => b.node?.id === node.id), nodeFor = (p) => { let best = null, d = REACH; if (game.base.ownsMenu) return null; for (const n of game.world.level.buildNodes || []) { const q = Math.hypot(n.x - p.pos.x, n.z - p.pos.z); if (q < d) { d = q; best = n; } } return best && at(best) && !tend(at(best)).length ? null : best; };
  const words = (B) => B.about || B.blurb || B.text || B.desc || [B.dmg && `Hits for ${B.dmg}`, B.range && `reaches ${B.range} m`, !B.dmg && B.hp && `Blocks with ${B.hp} health`].filter(Boolean).join(', ');
  function tend(b) { const G = game.base, B = G.BUILDINGS[b.type] || {}, o = [], call = (f) => () => f.call(G, b.node); const next = G.upgradeCost?.(b.node); if (G.upgrade && next !== null && next !== false) o.push({ name: 'Upgrade', ic: icon('up'), cost: next || 0, about: `${B.name}, tier ${(b.tier || 1) + 1}`, go: call(G.upgrade) }); if (G.repair && b.e && b.e.hp < b.e.maxHp) o.push({ name: 'Repair', ic: icon('hammer'), cost: G.repairCost?.(b.node) || 0, about: 'Make it whole', go: call(G.repair) }); const rm = G.remove || G.sell; if (rm) o.push({ name: 'Take down', ic: icon('close'), cost: 0, about: 'Returns some scrap', go: call(rm) }); return o; }
  function open(i, node) {
    const w = wheels[i], b = at(node); w.node = node; w.opts = b ? tend(b) : Object.entries(game.base.BUILDINGS).filter(([, B]) => !B.hidden).map(([id, B]) => ({ id, name: B.name, ic: buildingIcon(id, B.name), cost: B.cost ?? B.tiers?.[0]?.cost ?? 0, about: words(B.tiers?.[0] ? { ...B, ...B.tiers[0], about: B.about } : B), locked: !!B.locked, go: () => game.base.place(node, id) })); if (!w.opts.length) return;
    w.at = Math.max(0, w.opts.findIndex((o) => o.id === game.base.choice?.[i])); w.key = ''; inp.take(i, 'wheel'); w.box.classList.remove('off'); draw(i); sound('open', i);
  }
  function close(i) { wheels[i].node = null; wheels[i].box.classList.add('off'); inp.give(i, 'wheel'); }
  function draw(i) {
    const w = wheels[i], scrap = game.save.data.scrap, key = [w.at, scrap, inp.raw[i].pad].join(); if (key === w.key) return; w.key = key; const n = w.opts.length, o = w.opts[w.at], poor = o.cost > scrap, pad = inp.raw[i].pad;
    w.box.innerHTML = `<div class="disc"></div>${w.opts.map((q, k) => { const a = k / n * 6.2832; return `<div class="opt${k === w.at ? ' on' : ''}${q.cost > scrap || q.locked ? ' poor' : ''}" style="left:${(Math.sin(a) * 252).toFixed(0)}px;top:${(-Math.cos(a) * 252).toFixed(0)}px">${q.ic}</div>`; }).join('')}<div class="mid"><b>${o.name}</b><span class="dim">${o.locked ? 'Free the next god' : o.about}</span>${o.cost ? `<span class="price${poor ? ' poor' : ''}">${icon('scrap')}${o.cost} of ${scrap}</span>` : ''}</div><div class="foot"><span class="hint sh1">${button('move', i, pad)} Point</span><span class="hint sh1">${button('jump', i, pad)} ${o.id ? 'Build' : 'Do it'}</span><span class="hint sh1">${button('dodge', i, pad)} Close</span></div>`;
  }
  return { nodeFor, at, close, get open0() { return !!(wheels[0].node || wheels[1].node); },
    input(i) { const p = game.players[i]; if (wheels[i].node || inp.owner[i] || game.paused || !inp.raw[i].hit.build || p.downed) return; const n = game.flow.state === 'home' && nodeFor(p); if (n) { inp.swallow(i, 'build'); open(i, n); } },
    update() {
      for (let i = 0; i < 2; i++) {
        const w = wheels[i], r = inp.raw[i]; if (!w.node) continue; if (game.players[i].downed || r.back || r.hit.build && w.key && !r.pad) { close(i); sound('back', i); continue; }
        const n = w.opts.length, was = w.at, len = Math.hypot(r.move.x, r.move.y); if (r.pad && len > 0.5) w.at = Math.round((Math.atan2(r.move.x, r.move.y) + 6.2832) / 6.2832 * n) % n; else if (!r.pad) w.at = (w.at + (r.right || r.down) - (r.left || r.up) + n) % n; if (w.at !== was) sound('move', i);
        if (r.ok) { const o = w.opts[w.at]; if (o.cost > game.save.data.scrap || o.locked || o.go() === false) { sound('deny', i); w.box.querySelector('.mid').animate([{ transform: 'translateX(-9px)' }, { transform: 'translateX(9px)' }, { transform: 'none' }], 240); } else { if (o.id && game.base.choice) game.base.choice[i] = o.id; sound('accept', i); close(i); continue; } }
        draw(i);
      }
    } };
}
