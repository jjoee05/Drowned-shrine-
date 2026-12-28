// Everything both players need, drawn complete in each half, so nothing ever crosses the middle line: what to do next, the boss, the raid, and words that arrive and leave.
import { lettering } from './letters.js';
import { icon } from './icons.js';
import { MAGIC } from '../core/art.js';
const SEAL = 2 * Math.PI * 16, seal = `<svg class="seal" viewBox="0 0 40 40"><circle cx="20" cy="20" r="16" class="o"/><circle class="c" cx="20" cy="20" r="16" stroke-dasharray="${SEAL}" stroke-dashoffset="${SEAL}" transform="rotate(-90 20 20)"/><circle class="m" cx="20" cy="20" r="17"/></svg>`;
export function createShared(S) {
  const two = [0, 1].map((i) => pane(S, i)); return { root: two[0].root, say: (t, s) => two.forEach((p) => p.say(t, s)), banner: (...a) => two.forEach((p) => p.banner(...a)), get boss() { return two[0].boss; }, tell: (o) => two.forEach((p, i) => { const w = o.player?.index ?? o.player; if (w == null || w === i) p.tell(o); }), update: (dt) => two.forEach((p) => p.update(dt)) };
}
function pane(S, side) {
  const { game, el } = S, root = el('div', 'pane', S.hud.halves[side].h), top = el('div', 'topp', root), goal = el('div', 'goal', top), big = el('div', 'big off', top), sayBox = el('div', 'say off', root), ban = el('div', 'ban off', root), combo = el('div', 'combo off', root); let shown = 0;
  let boss = null, bossName = '', raid = null, left = 0, banLeft = 0, comboLeft = 0, pend = null, was = {}, stages = {}, lastCombo = '', lastAt = -9;
  const changed = (k, v) => (was[k] === v ? false : ((was[k] = v), true)), replay = (n) => { n.classList.remove('in', 'off'); void n.offsetWidth; n.classList.add('in'); };
  const banner = (text, sub = '', sec = 3.4, color = 'var(--safe)') => { ban.style.setProperty('--bc', color); ban.innerHTML = `<div class="drop">${lettering(text)}</div>${sub ? `<div class="sh1">${sub}</div>` : ''}`; replay(ban); banLeft = sec; };
  const say = (text, sec = 3) => { pend = { text: text ?? '', sec }; };
  const flush = () => { if (!pend) return; const { text, sec } = pend; pend = null; if (!text) { left = 0; return; } sayBox.innerHTML = '<span class="sh1"></span>'; sayBox.firstChild.textContent = text; sayBox.classList.remove('off'); left = sec; };
  function onCombo({ name, players }) {
    if (name && players?.length === 1) { const i = players[0]?.index ?? players[0]; if (pend?.text === name) pend = null; if (i === side) S.hud.name(i, name); return; }
    if (!name || (name === lastCombo && performance.now() / 1000 - lastAt < 1)) return; lastCombo = name; lastAt = performance.now() / 1000; if (pend?.text === name) pend = null;
    const c = game.players.map((p) => '#' + MAGIC[p.classId].edge.getHexString()); combo.innerHTML = `<div class="ct">${lettering(name)}</div><div class="l" style="--c1:${c[0]};--c2:${c[1]}"></div>`; replay(combo); comboLeft = 1.7;
  }
  game.events.on('combat:combo', onCombo); game.events.on('spell:combo', onCombo);
  game.events.on('enemies:hint', ({ text }) => say(text, 4)); game.events.on('enemies:phase', ({ phase: n }) => { if (boss) boss.uiPhase = n; });
  game.events.on('puzzle:progress', ({ id, stage, of }) => { stages[id] = of ? stage / of : 0; });
  game.events.on('puzzle:solved', () => { const L = game.puzzles.live, n = L.filter((p) => p.solved).length; say(n === L.length ? 'Every seal is lit' : 'A seal is lit'); });
  game.events.on('exit', ({ open }) => { if (open && game.flow.state !== 'home') say('The gate is open', 4); });
  game.events.on('boss:start', ({ boss: b, name }) => { boss = b; bossName = name; const [a, ...r] = name.split(', '); banner(a, r.join(', '), 4, 'var(--danger)'); });
  game.events.on('raid:start', ({ size }) => { raid = { size, dead: 0 }; banner('Night falls', 'Hold the Heart until dawn', 3.6, 'var(--moon)'); });
  game.events.on('raid:won', () => { raid = null; }); game.events.on('raid:lost', () => { raid = null; banner('The Heart went dark', 'Try the night again', 3, 'var(--danger)'); }); game.events.on('wipe', () => banner('You both fell', 'The spark remembers you', 3, 'var(--danger)'));
  game.events.on('death', ({ target }) => { if (raid && target.team === 'enemy') raid.dead++; }); game.events.on('scene:leave', () => { boss = raid = null; stages = {}; was = {}; ban.classList.add('off'); left = 0; pend = null; });
  function bossBar() { const marks = boss.phaseMarks || [0.66, 0.33]; if (changed('big', 'boss' + bossName)) { big.className = 'big boss'; big.innerHTML = `<div class="nm">${lettering(bossName.split(',')[0])}</div><div class="track"><i class="lag"></i><i class="v"></i>${marks.map((m) => `<span class="mark" style="left:${m * 100}%"></span>`).join('')}</div>`; } const v = Math.round(boss.hp / boss.maxHp * 300) / 300; if (changed('bv', v)) { big.querySelectorAll('i').forEach((n) => { n.style.transformOrigin = '0 50%'; n.style.transform = `scaleX(${v})`; }); big.querySelectorAll('.mark').forEach((n, k) => n.classList.toggle('gone', v <= marks[k] || (boss.uiPhase || 1) > k + 1)); } }
  function raidBar() {
    const s = game.base.shrine, w = game.base.wave || {}; if (!s) return; if (changed('big', 'raid')) { big.className = 'big raid'; big.innerHTML = `<div class="nm"><span class="t"></span></div><div class="track"><i class="lag"></i><i class="v"></i></div><div class="champ off"><span class="sh1"></span><div class="track"><b></b></div></div>`; }
    const c = w.champion; if (changed('ch', c?.name || '')) { const n = big.querySelector('.champ'); n.classList.toggle('off', !c); if (c) n.firstChild.textContent = c.name; } if (c) { const cv = Math.round(c.hp * 100) / 100; if (changed('cv', cv)) big.querySelector('.champ b').style.transform = `scaleX(${cv})`; }
    const v = Math.round(Math.max(0, s.hp / s.maxHp) * 200) / 200; if (changed('rv', v)) { big.querySelectorAll('.track i').forEach((n) => (n.style.transform = `scaleX(${v})`)); big.classList.toggle('bad', v < 0.35); }
    const num = (x) => (typeof x === 'number' ? x : null), n = num(w.wave) ?? num(w.index), of = num(w.waves) ?? num(w.of) ?? num(w.total), l = num(w.left) ?? (raid ? Math.max(0, raid.size - raid.dead) : game.enemies.live.length), soon = w.next && w.next.in < 9 && w.next.sides?.length, tail = w.hush ? 'Stand in the light' : soon ? `From the ${w.next.sides.join(' and the ').replace(/the the/g, 'the')} in ${Math.ceil(w.next.in)}` : l ? `${l} drowned remain` : 'Get ready', t = `${n != null && of ? `Wave ${Math.max(1, n)} of ${of} \u00a0\u00b7\u00a0 ` : ''}${tail}`; if (changed('rt', t)) big.querySelector('.t').textContent = t;
  }
  let step = 0;
  function objective() {
    const f = game.flow, L = game.puzzles.live, n = L.length, home = f.state === 'home', done = L.filter((p) => p.solved).length; let html, key;
    if (home) { const d = game.save.data, t = f.raidDue() ? (S.toBuild() ? 'Build a defence' : 'Ring the bell') : f.exitOpen ? (!d.taught?.[side]?.look ? '' : S.tree.can(side) ? 'Spend essence at the Heart' : 'Enter the gate together') : f.nextLevel() ? '' : 'Mirefall is free'; key = `h${d.essence}|${d.scrap}|${t}`; const left2 = f.raidDue() && S.toBuild() ? game.base.built.length : -1; key += left2; html = `${icon('essence')}<span class="n">${d.essence}</span>${icon('scrap')}<span class="n">${d.scrap}</span>${t ? `<span class="gt">${t}</span>` : ''}${left2 >= 0 ? `<span class="seals two">${[0, 1].map((k) => seal.replace('class="seal', `class="seal${k < left2 ? ' lit full' : ''}`)).join('')}</span>` : ''}`; }
    else { const t = f.exitOpen ? 'Enter the gate together' : done < n ? 'Wake the machines' : f.state === 'boss' ? 'Free the old god' : 'Clear the drowned'; key = `l${n}|${t}`; html = `${n ? `<span class="seals">${seal.repeat(n)}</span>` : ''}<span class="gt">${t}</span>`; }
    if (changed('goal', key)) { goal.innerHTML = html; was.seals = null; shown = 0; goal.classList.remove('calm'); } else if (!home && (shown += step) > 7) goal.classList.add('calm');
    if (!home && n) { let s = ''; for (const p of L) s += p.solved ? '1,' : (Math.round((stages[p.spec?.id] || 0) * 20) / 20) + ','; if (changed('seals', s) && ((shown = 0), goal.classList.remove('calm'), true)) [...goal.querySelectorAll('.seal')].forEach((q, i) => { const p = L[i], v = p.solved ? 1 : stages[p.spec?.id] || 0; q.querySelector('.c').style.strokeDashoffset = SEAL * (1 - v); q.classList.toggle('lit', !!p.solved); }); }
  }
  // Essence and scrap gained in a level, gathered into one quiet line.
  const gain = el('div', 'gain off', root); let purse = null, got = { essence: 0, scrap: 0 }, gainLeft = 0;
  function purseWatch(dt) {
    const d = game.save.data; if (!purse || game.flow.state === 'home') { purse = { essence: d.essence, scrap: d.scrap }; if (gainLeft > 0) { gainLeft = 0; gain.classList.add('off'); } got.essence = got.scrap = 0; return; }
    const e = d.essence - purse.essence, s = d.scrap - purse.scrap; if (e || s) { purse.essence = d.essence; purse.scrap = d.scrap; if (e > 0 || s > 0) { got.essence += Math.max(0, e); got.scrap += Math.max(0, s); gain.innerHTML = (got.essence ? `<span class="price es">${icon('essence')}+${got.essence}</span>` : '') + (got.scrap ? `<span class="price">${icon('scrap')}+${got.scrap}</span>` : ''); replay(gain); gainLeft = 2.4; } }
    if (gainLeft > 0 && (gainLeft -= dt) <= 0) { gain.classList.add('off'); got.essence = got.scrap = 0; }
  }
  const told = el('div', 'tell off', root); let tellLeft = 0; const tell = ({ title, text, who, seconds = 6 }) => { told.innerHTML = `${title ? `<h4>${lettering(title)}</h4>` : ''}${who ? `<b>${who}</b>` : ''}<p></p>`; told.lastChild.textContent = text || ''; replay(told); tellLeft = seconds; };
  return { root, tell, say, banner, get boss() { return boss; },
    update(dt) {
      step = dt; flush(); purseWatch(dt); if (left > 0 && (left -= dt) <= 0) sayBox.classList.add('off'); else if (left <= 0) sayBox.classList.add('off');
      if (tellLeft > 0 && (tellLeft -= dt) <= 0) told.classList.add('off');
      if (banLeft > 0 && (banLeft -= dt) <= 0) ban.classList.add('off'); if (comboLeft > 0 && (comboLeft -= dt) <= 0) combo.classList.add('off');
      if (boss && !boss.alive) boss = null; const show = boss ? 'boss' : game.base.raidActive ? 'raid' : ''; if (show === 'boss') bossBar(); else if (show) raidBar(); if (changed('show', show)) { big.classList.toggle('off', !show); big.style.display = show ? '' : 'none'; goal.style.display = show ? 'none' : ''; } if (!show) { was.big = null; objective(); }
    } };
}
