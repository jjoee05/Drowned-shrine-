// Each player's half: bars, magic, partner, warnings from off screen, and the one line that says what a button does here.
import { moon } from './mist.js';
import { icon, button } from './icons.js';
import { classVars } from './style.js';
import { lettering } from './letters.js';
const RINGS = 182.2, disc = (cls) => `<svg class="dc" viewBox="0 0 64 64"><circle cx="32" cy="32" r="31" class="bk"/><path class="nt" d="M32 -5L35.500 -1L32 3L28.500 -1Z"/><circle cx="32" cy="32" r="29" class="${cls}" stroke-dasharray="${RINGS}" transform="rotate(-90 32 32)"/></svg>`;
const RING = RINGS, MRING = 2 * Math.PI * 36, SLOTS = ['spell1', 'spell2'];
export function createHud(S) {
  const { game, el, inp } = S, V = new game.THREE.Vector3(), root = el('div', 'layer', S.stage);
  const text = (q, k, v) => { if (q.was[k] !== v) { q.was[k] = v; return true; } return false; };
  const halves = [0, 1].map((i) => {
    const h = el('div', 'half ' + 'ab'[i], root); h.innerHTML = `<div class="hurt"></div><div class="downed off fade"></div>${'<div class="warnp off">' + '<svg viewBox="-200 -30 400 60"><path d="M-92 20Q0 -20 92 20Q0 -4 -92 20Z"/></svg>' + '</div>'}`.replace(/(<div class="warnp.*<\/div>)/, '$1$1$1$1') +
      `<div class="haven off"><div class="tip"></div><svg viewBox="0 0 96 96"><circle cx="48" cy="48" r="44" fill="var(--ink)" fill-opacity=".8"/><circle class="v" cx="48" cy="48" r="40" fill="none" stroke="var(--safe)" stroke-width="7" stroke-dasharray="251.3" transform="rotate(-90 48 48)"/></svg><span class="i"></span></div><div class="mate off"><div class="tip"></div><svg class="ring" viewBox="0 0 84 84"><circle cx="42" cy="42" r="40" fill="var(--ink)" fill-opacity=".8"/><circle class="v" cx="42" cy="42" r="36" fill="none" stroke="var(--bone)" stroke-width="6" stroke-dasharray="${MRING}" transform="rotate(-90 42 42)"/></svg><span class="i"></span><div class="far sh1"></div></div>
      <div class="vit"><div class="sk">${SLOTS.map(() => `<div class="slot">${disc('fill')}<span class="i"></span><span class="cd"></span><span class="b"></span></div>`).join('')}<div class="slot ult">${disc('u')}<span class="i"></span><span class="b ub"></span></div><div class="flow"><b></b><b></b><b></b></div></div><div class="bar hp"><i class="rally"></i><i class="lag"></i><i class="v"></i></div><div class="bar mp"><i class="v"></i></div><div class="bar st"><i class="v"></i></div></div>
      <div class="rev off"><svg viewBox="0 0 150 150"><circle cx="75" cy="75" r="64" fill="none" stroke="var(--ink)" stroke-opacity=".8" stroke-width="16"/><circle class="v" cx="75" cy="75" r="64" fill="none" stroke="var(--safe)" stroke-width="12" stroke-linecap="round" stroke-dasharray="402" stroke-dashoffset="402" transform="rotate(-90 75 75)"/></svg></div>
      <div class="foe off"><i class="lag"></i><i class="v"></i></div><div class="mine off"></div><div class="viewn off"></div><div class="cross off"><i></i><i></i><i></i><i></i><b></b><svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="30" pathLength="100"/></svg></div><div class="sight off"><svg viewBox="0 0 200 200" fill="none" stroke="var(--safe)" stroke-width="3" stroke-linecap="round"><circle cx="100" cy="100" r="58" stroke-dasharray="60 31.100" transform="rotate(-60 100 100)"/><path d="M100 20V52M100 148V180M20 100H52M148 100H180M88 124H112M92 140H108"/><circle cx="100" cy="100" r="3" fill="var(--foam)" stroke="none"/></svg></div><div class="night off fade"></div><div class="prompt teach off"></div><div class="prompt act off"></div>`;
    const $ = (s) => h.querySelector(s);
    return { h, hurt: $('.hurt'), downed: $('.downed'), warns: [...h.querySelectorAll('.warnp')], haven: $('.haven'), hv: $('.haven .v'), htip: $('.haven .tip'), mate: $('.mate'), mv: $('.mate .v'), mi: $('.mate .i'), tip: $('.mate .tip'), far: $('.mate .far'), vit: $('.vit'), med: $('.ult'), u: $('.u'), mic: $('.ult .i'), ub: $('.ub'), hp: $('.hp .v'), lag: $('.hp .lag'), mp: $('.mp .v'), st: $('.st .v'), slots: [...h.querySelectorAll('.slot:not(.ult)')], quiet: 0, rev: $('.rev'), revv: $('.rev .v'), act: $('.act'), rally: $('.hp .rally'), flow: [...h.querySelectorAll('.flow b')], own: $('.mine'), foe: $('.foe'), foeV: $('.foe .v'), foeL: $('.foe .lag'), foeAt: null, foeLeft: 0, sight: $('.sight'), cross: $('.cross'), viewn: $('.viewn'), viewLeft: 0, night: $('.night'), ownLeft: 0, alarms: [0, 0, 0].map(() => ({ left: 0, dir: 0 })), teach: $('.teach'), was: {}, pain: 0, painYaw: 0 };
  });
  el('div', '', root).id = 'cut';
  const scale = (q, k, node, v) => { v = Math.round(Math.max(0, Math.min(1, v)) * 200) / 200; if (text(q, k, v)) node.style.transform = `scaleX(${v})`; };
  const onoff = (q, k, node, v) => { if (text(q, k, v)) node.classList.toggle('off', !v); }, flag = (q, k, node, c, v) => { if (text(q, k, v)) node.classList.toggle(c, v); };
  const replay = (n, c) => { n.classList.remove(c); void n.offsetWidth; n.classList.add(c); };
  game.events.on('spell', ({ player, slot }) => { const s = halves[player.index]?.slots[slot - 1]; if (s) replay(s, 'used'); });
  // The enemy you last struck wears a thin bar for three seconds, in your half only.
  game.events.on('hit', ({ target, hit }) => { if (target.kind !== 'player') { const s = hit.source, i = s?.kind === 'player' ? s.index : s?.player?.index; if (i != null && target.team === 'enemy' && !target.isBoss) { const q = halves[i]; if (q.foeAt !== target) q.was.foeL = -1; q.foeAt = target; q.foeLeft = 3; } return; } const q = halves[target.index]; q.pain = 1; const s = hit.source?.pos; q.painFrom = s ? { x: s.x, z: s.z } : null; });
  let told = false; game.events.on('enemies:warn', ({ player, dir }) => { told = true; const q = halves[player.index], a = q.alarms.reduce((x, y) => (x.left <= y.left ? x : y)); a.left = 0.75; a.dir = dir - 0; a.yaw = game.cameras.rigs[player.index].yaw; });
  game.events.on('parry', ({ target }) => { if (target.kind === 'player') replay(halves[target.index].vit, 'flash'); }); game.events.on('block', ({ target }) => { if (target?.kind === 'player') replay(halves[target.index].vit, 'flash'); }); game.events.on('combat:slip', ({ player }) => player && replay(halves[player.index].vit, 'flash'));
  game.events.on('camera:view', ({ player, name }) => { const q = halves[player.index]; if (!name) return; q.viewn.innerHTML = `${name}`; q.viewn.classList.remove('off'); q.viewLeft = 1.1; });
  game.events.on('base:craft', ({ player, on }) => { const i = player?.index ?? player; if (halves[i]) halves[i].h.classList.toggle('wheeling', !!on); }); game.events.on('scene:leave', () => halves.forEach((q) => q.h.classList.remove('wheeling')));
  const openFoe = (p) => { for (const e of game.enemies.live) if (e.alive && e.fx?.open > 0 && e.pos.distanceToSquared(p.pos) < 21) return true; return false; };
  const winding = (e) => e.wind > 0 || e.windup > 0 || e.telegraph > 0 || e.telegraph === true;

  // The most useful thing a button does right now, or null. Order matters.
  function action(p, mate, q) {
    const h = game.world.level, near = (o, r) => o && Math.hypot(o.x - p.pos.x, o.z - p.pos.z) < r;
    if (manned(p)) return (game.base.cannon?.(p.index)?.reload ?? 1) < 0.99 ? { t: 'Loading', s: 'Dodge to climb off', plain: 1 } : { b: 'heavy', t: 'Fire', s: 'Dodge to climb off' };
    if (p.downed) return { t: mate.downed ? 'You both fell' : 'Your partner can lift you', plain: 1 };
    if (mate.downed && mate.pos.distanceTo(p.pos) < 2.4) return { b: 'interact', t: 'Hold to lift them', hot: 1 };
    if (openFoe(p)) return { b: 'heavy', t: 'Finish it!', white: 1 };
    if (haven && Math.hypot(haven.x - p.pos.x, haven.z - p.pos.z) > haven.r) return { t: 'Run to the light', hot: 1, plain: 1 };
    if (p.riposte > 0) return { b: 'attack', t: 'Strike back!', white: 1 };
    if (h.kind === 'home') {
      const base = game.base; if (base.menu) { const m = base.menu(p.index); return m ? spot(m, p) : S.toBuild() && !base.raidActive && game.flow.raidDue() && !S.hud.halves[p.index].h.classList.contains('wheeling') ? { b: 'build', t: 'Build a defence', s: 'On any open ground' } : null; } const node = S.radial.nodeFor(p);
      if (!base.raidActive && game.flow.raidDue() && near(h.bell, 2.6)) return { b: 'interact', t: 'Ring in the night' };
      if (S.wardrobe?.near(p)) return { b: 'interact', t: 'Change clothes' };
      if (S.tree.near(p)) return { b: 'interact', t: 'Spend essence' };
      if (node) return { b: 'build', t: S.radial.at(node) ? 'Tend this defence' : 'Build here' };
    }
    if (game.flow.exitOpen && near(h.exit, h.exit?.r)) return near(h.exit, h.exit.r) && Math.hypot(mate.pos.x - h.exit.x, mate.pos.z - h.exit.z) > h.exit.r ? { t: 'Wait for your partner', plain: 1 } : null;
    const z = game.puzzles.live.find((k) => !k.solved && k.spec && Math.hypot(k.spec.x - p.pos.x, k.spec.z - p.pos.z) < 17); return z?.hint ? { t: z.hint, plain: 1 } : null;
  }
  // What job 7 says can be done here, in one line.
  function spot(m, p) {
    if (!m) return null; const it = m.items?.[m.index], many = m.items?.length > 1;
    if (m.kind === 'build') return { b: 'build', t: 'Build here' }; if (m.kind === 'building' && m.use) return { b: m.use.button, t: m.use.text, s: m.use.hold ? 'Hold' : `${m.title}, tier ${m.tier || 1}`, hot: m.use.hold && game.base.raidActive, share: m.use.hold ? m.use.share : 0 }; if (m.kind === 'building') return { b: 'build', t: m.building?.ruined ? 'Raise it again' : m.title, s: m.building?.ruined ? '' : `Tier ${m.tier || 1} of ${m.tiers || 3}` };
    if (m.kind === 'heart') return { b: 'interact', t: 'Spend essence' }; if (m.kind === 'bell') return it ? { b: 'interact', t: 'Ring in the night', s: m.text } : null;
    if (!it) return { t: m.title, s: m.text, plain: 1 }; return { b: m.button, t: it.name, price: /scrap/.test(it.name) ? 0 : it.cost, poor: !it.ok, s: m.kind === 'garden' || m.kind === 'practice' || m.kind === 'fish' ? m.text : it.text, side: many, hot: m.urgent };
  }
  function partner(q, p, mate, w) {
    const cam = game.cameras.rigs[p.index].camera; V.copy(mate.pos); V.y += 1.4; const d = mate.pos.distanceTo(p.pos); V.project(cam); const behind = V.z > 1; let x = V.x, y = -V.y; if (behind) { x = -x; y = -y; }
    const inside = !behind && Math.abs(x) < 0.94 && y > -0.85 && y < 0.8; onoff(q, 'mate', q.mate, (!inside || mate.downed || d > 26) && !S.hidden); flag(q, 'mdown', q.mate, 'down', !!mate.downed);
    let px, py; if (inside) { px = (x * 0.5 + 0.5) * w; py = (y * 0.5 + 0.5) * 1080 - 90; } else { if (behind && Math.abs(x) < 0.3) x = x < 0 ? -0.3 : 0.3; const k = Math.max(Math.abs(x) / 0.8, Math.abs(y) / 0.42, 1e-3); px = (x / k * 0.5 + 0.5) * w; py = (y / k * 0.5 + 0.47) * 1080; }
    q.mate.style.transform = `translate(${px.toFixed(1)}px,${py.toFixed(1)}px)`; q.tip.style.transform = `rotate(${(inside ? 90 : Math.atan2(y * 1080, x * w) * 57.3).toFixed(0)}deg)`;
    const v = Math.round(mate.hp / mate.maxHp * 40) / 40; if (text(q, 'mhp', v)) q.mv.style.strokeDashoffset = MRING * (1 - v); const far = mate.downed ? 'Fallen' : d > 26 ? Math.round(d) + ' m' : ''; if (text(q, 'far', far)) q.far.textContent = far;
  }
  function warnings(q, p, dt) {
    const yaw = game.cameras.rigs[p.index].yaw, cam = game.cameras.rigs[p.index].camera; let n = 0;
    q.pain = Math.max(0, q.pain - dt * 1.9); const o = Math.round(q.pain * q.pain * 25) / 25; if (text(q, 'pain', o)) q.hurt.style.opacity = o;
    const put = (x, z) => { if (n > 3) return; const node = q.warns[n++], a = Math.atan2(x - p.pos.x, z - p.pos.z) - (yaw + Math.PI); node.style.transform = `rotate(${(-a * 57.3).toFixed(0)}deg)`; };
    if (q.pain > 0.3 && q.painFrom) put(q.painFrom.x, q.painFrom.z);
    for (const a of q.alarms) if ((a.left -= dt) > 0 && n < 4) q.warns[n++].style.transform = `rotate(${(-(a.dir + a.yaw - yaw) * 57.3).toFixed(0)}deg)`;
    if (!p.downed && !told) for (const e of game.enemies.live) { if (!winding(e) || e.pos.distanceToSquared(p.pos) > 200) continue; V.copy(e.pos); V.y += 1; V.project(cam); if (V.z < 1 && Math.abs(V.x) < 0.95 && Math.abs(V.y) < 1) continue; put(e.pos.x, e.pos.z); }
    for (let k = 0; k < 4; k++) onoff(q, 'w' + k, q.warns[k], k < n);
  }
  // Vael's eclipse: the one lit circle, with the seconds left around the marker. Always shown, so nobody loses it in the dark.
  let haven = null; game.events.on('enemies:light', ({ x, z, r, seconds }) => { haven = { x, z, r: r || 4, left: seconds || 5, of: seconds || 5 }; }); game.events.on('enemies:eclipse', ({ on }) => { if (!on) haven = null; }); game.events.on('scene:leave', () => { haven = null; });
  function shelter(q, p, w) {
    const go = haven || errand(p); if (go && text(q, 'hic', go.icon || 'heart')) q.haven.querySelector('.i').innerHTML = icon(go.icon || 'heart'); if (go !== haven) return point(q, p, w, go);
    const safe = haven && Math.hypot(haven.x - p.pos.x, haven.z - p.pos.z) < haven.r; onoff(q, 'haven', q.haven, !!haven && !safe && !p.downed); if (!haven || safe || p.downed) return; point(q, p, w, haven);
  }
  // What the pair should walk to next at home: the bell, once there is something to defend with. Building needs no marker: it works on any open ground.
  const NEXT = { x: 0, z: 0, r: 3, left: 1, of: 1, icon: 'hammer' };
  function errand(p) {
    const due = game.flow.raidDue();
    if (game.flow.state !== 'home' || game.base.raidActive || !(due || game.flow.exitOpen && S.tree.can(p.index)) || S.results.on || p.downed || inp.owner[p.index]) return null; const L = game.world.level; let best = null, d = 1e9;
    if (due && S.toBuild()) return null; { best = due ? L.bell : L.shrine; NEXT.icon = due ? 'bell' : 'heart'; if (best) d = Math.hypot(best.x - p.pos.x, best.z - p.pos.z); }
    if (!best || d < (due ? 3 : 5)) return null; NEXT.x = best.x; NEXT.z = best.z; return NEXT;
  }
  function point(q, p, w, haven) {
    onoff(q, 'haven', q.haven, !!haven); if (!haven) return; V.set(haven.x, game.world.heightAt(haven.x, haven.z) + 2.4, haven.z).project(game.cameras.rigs[p.index].camera); const behind = V.z > 1; let x = V.x, y = -V.y; if (behind) { x = -x; y = -y; }
    const inside = !behind && Math.abs(x) < 0.85 && y > -0.7 && y < 0.24; let a = 90; if (!inside) { if (behind && Math.abs(x) < 0.3) x = x < 0 ? -0.3 : 0.3; a = Math.atan2(y * 1080, x * w) * 57.3; const k = Math.max(Math.abs(x) / 0.78, Math.abs(y) / (y > 0 ? 0.24 : 0.5), 1e-3); x /= k; y /= k; } q.haven.style.transform = `translate(${((x * 0.5 + 0.5) * w).toFixed(1)}px,${((y * 0.5 + 0.5) * 1080).toFixed(1)}px)`; q.htip.style.transform = `rotate(${a.toFixed(0)}deg)`; const v = Math.round(haven.left / haven.of * 40) / 40; if (text(q, 'hleft', v)) q.hv.style.strokeDashoffset = 251.3 * (1 - v);
  }
  const manned = (p) => !p.downed && (p.state === 'cannon' || !!p.manning);
  // The sight rides on the spot where the shell will land, when job 7 gives one.
  function foeBar(q, p, w, dt) {
    const e = q.foeAt; if (!e) return; q.foeLeft -= dt; if (!e.alive) q.foeLeft = Math.min(q.foeLeft, 0.35); if (q.foeLeft <= 0 || p.downed || inp.owner[p.index]) { q.foeAt = null; onoff(q, 'foe', q.foe, false); return; }
    V.set(e.pos.x, e.pos.y + (e.height || 1.8) + 0.35, e.pos.z).project(game.cameras.rigs[p.index].camera); const seen = V.z < 1 && Math.abs(V.x) < 0.98; onoff(q, 'foe', q.foe, seen); if (!seen) return;
    q.foe.style.transform = `translate(${(V.x * 0.5 * w).toFixed(1)}px,${(Math.max(-0.38, -V.y * 0.5) * 1080).toFixed(1)}px)`; const v = Math.round(Math.max(0, e.hp / e.maxHp) * 100) / 100; if (text(q, 'foeV', v)) q.foeV.style.transform = `scaleX(${v})`; if (q.was.foeL === -1) { q.foeL.style.transition = 'none'; q.foeL.style.transform = 'scaleX(1)'; void q.foeL.offsetWidth; q.foeL.style.transition = ''; } if (text(q, 'foeL', v)) q.foeL.style.transform = `scaleX(${v})`;
  }
  function aim(q, p, w) { const c = game.base.cannon?.(p.index); if (!c?.target) return; V.set(c.target.x, c.target.y, c.target.z).project(game.cameras.rigs[p.index].camera); if (V.z > 1) return; q.sight.style.transform = `translate(${(V.x * 0.5 * w).toFixed(1)}px,${((-V.y * 0.5 + 0.06) * 1080).toFixed(1)}px)`; }
  // The coming night, before the bell is rung: who comes, from where, and what it pays.
  const NAMES = { husk: 'Husk', lanternfox: 'Lantern Fox', bogknight: 'Bog Knight', mirecaller: 'Mirecaller', wisp: 'Wisp', brasshound: 'Brasshound' };
  const many = (s, n) => (n === 1 ? s : /x$/.test(s) ? s + 'es' : s + 's');
  const night = (f) => `<div class="moonb">${moon()}</div><div class="nh">${lettering('Night ' + (['one', 'two', 'three', 'four', 'five', 'six'][f.n - 1] || 'falls'))}</div>${f.roads ? Object.entries(f.roads).map(([side, t]) => `<div class="nr"><span>${side.replace(/^./, (c) => c.toUpperCase())}</span><span class="kinds">${Object.entries(t).map(([k, n]) => `${n} ${many(NAMES[k] || k, n)}`).join("<br>")}</span></div>`).join('') : Object.entries(f.types || {}).map(([k, n]) => `<div class="nr"><span>${NAMES[k] || k.replace(/^./, (c) => c.toUpperCase())}</span><b>${n}</b></div>`).join('')}${f.champion ? `<div class="nr hot"><span>${f.champion}</span>${icon('drowned')}</div>` : ''}<div class="nf">First: the ${String(f.firstSide || 'dark').replace(/^the /, '')}</div>${f.reward ? `<div class="np"><span class="price es">${icon('essence')}+${f.reward.essence}</span><span class="price">${icon('scrap')}+${f.reward.scrap}</span></div>` : ''}`;
  return {
    root, halves, name(i, text) { const q = halves[i]; q.own.innerHTML = lettering(text); replay(q.own, 'in'); q.own.classList.remove('off'); q.ownLeft = 1.4; }, denied(i, slot) { replay(halves[i].slots[slot], 'no'); },
    update(dt) {
      const w = S.w / 2; if (haven && (haven.left -= dt) <= 0) haven = null;
      game.players.forEach((p, i) => {
        const q = halves[i], mate = game.players[1 - i], pad = inp.raw[i].pad;
        if (text(q, 'class', p.classId + mate.classId + pad)) { q.h.style.cssText = classVars(p.classId); q.mate.style.cssText = classVars(mate.classId); q.mic.innerHTML = icon(game.combat.SPELLS?.[p.classId]?.ultimate?.name); q.mi.innerHTML = icon(mate.classId); q.was.hic = null; q.ub.innerHTML = button('ultimate', i, pad); const set = game.combat.SPELLS?.[p.classId]; q.slots.forEach((n, k) => { n.querySelector('.i').innerHTML = icon(set?.[SLOTS[k]]?.name); n.querySelector('.b').innerHTML = button(SLOTS[k], i, pad); }); q.was.act = null; }
        scale(q, 'hp', q.hp, p.downed ? 0 : p.hp / p.maxHp); if (text(q, 'lag', q.was.hp)) q.lag.style.transform = `scaleX(${q.was.hp})`; scale(q, 'rally', q.rally, p.downed ? 0 : (p.hp + (p.rally || 0)) / p.maxHp); const fl = Math.min(3, Math.floor((p.flow || 0) + 0.01)); if (text(q, 'flow', fl)) { q.flow.forEach((b, k) => b.classList.toggle('on', k < fl)); q.flow[0].parentNode.classList.toggle('any', fl > 0); } flag(q, 'woven', q.h, 'woven', p.weave > 0); if (q.viewLeft > 0 && (q.viewLeft -= dt) <= 0) q.viewn.classList.add('off'); if (q.ownLeft > 0 && (q.ownLeft -= dt) <= 0) q.own.classList.add('off'); scale(q, 'mp', q.mp, p.mana / p.maxMana); scale(q, 'st', q.st, p.stamina / p.maxStamina); flag(q, 'stu', q.st.parentNode, 'use', p.stamina / p.maxStamina < 0.97);
        // Out of danger and at full strength, the whole thing steps out of the picture.
        const busy = p.fighting || q.pain > 0 || p.hp < p.maxHp - 0.5 || p.mana < p.maxMana - 1 || p.stamina < p.maxStamina - 1 || game.base.raidActive || game.flow.state === 'boss' || (p.cool && (p.cool.spell1 > 0 || p.cool.spell2 > 0)); q.quiet = busy ? 0 : q.quiet + dt; flag(q, 'idle', q.vit, 'idle', q.quiet > 5); flag(q, 'low', q.vit, 'low', p.hp / p.maxHp < 0.3 && !p.downed);
        const u = Math.round((p.ult || 0) / (p.maxUlt || 100) * 60) / 60; if (text(q, 'u', u)) q.u.style.strokeDashoffset = RING * (1 - u); flag(q, 'go', q.med, 'go', u >= 1 && !p.downed);
        const set = game.combat.SPELLS?.[p.classId]; for (let k = 0; k < 2; k++) { const sp = set?.[SLOTS[k]]; if (!sp) continue; const key = SLOTS[k], cd = p.cool?.[key] || 0, cdMax = p.coolMax?.[key] || cd || 1, free = !!sp.free?.(p) && !cd, cost = Math.round((sp.cost || 0) * (p.mod?.('cost') ?? 1)), have = free ? 1 : cd > 0 ? 1 - cd / cdMax : Math.min(1, p.mana / (cost || 1)), n = q.slots[k], v = Math.round(have * 50) / 50; if (text(q, 'f' + k, v)) n.querySelector('.fill').style.strokeDashoffset = (RINGS * (1 - v)).toFixed(1); flag(q, 'p' + k, n, 'poor', have < 1); if (text(q, 'cdn' + k, Math.ceil(cd))) { const was = n.classList.contains('cooling'); n.classList.toggle('cooling', cd > 0); n.querySelector('.cd').textContent = cd > 0 ? Math.ceil(cd) : ''; if (was && !(cd > 0)) replay(n, 'back'); } flag(q, 'fr' + k, n, 'free', free); if (have < 1 && inp.raw[i].hit[SLOTS[k]] && !inp.owner[i] && !p.downed) { replay(n, 'no'); S.sound('deny', i); } }
        onoff(q, 'downed', q.downed, !!p.downed); const r = mate.downed && !p.downed ? mate.reviving : p.reviving, rv = Math.round((r || 0) * 40) / 40; onoff(q, 'rev', q.rev, rv > 0 && (p.downed || mate.downed)); if (text(q, 'rv', rv)) q.revv.style.strokeDashoffset = 402 * (1 - rv);
        const a = inp.owner[i] ? null : action(p, mate, q), share = a?.share ? Math.round(a.share * 20) / 20 : 0, key = a ? (a.b || '') + a.t + (a.s || '') + share + (a.price || '') + (a.poor ? 'p' : '') + (a.side ? 1 : 0) + pad : ''; if (text(q, 'act', key)) { if (a) { q.act.innerHTML = (a.b ? button(a.b, i, pad) : '') + `<span class="tx"><span></span>${a.s ? '<small></small>' : ''}</span>` + (a.price ? `<span class="price${a.poor ? ' poor' : ''}">${icon('scrap')}${a.price}</span>` : '') + (share ? `<i class="share" style="transform:scaleX(${share})"></i>` : '') + (a.side ? button('prev', i, pad) + button('next', i, pad) : ''); q.act.querySelector('.tx').firstChild.textContent = a.t; if (a.s) q.act.querySelector('small').textContent = a.s; q.act.className = 'prompt act' + (a.hot ? ' hot' : '') + (a.white ? ' white' : '') + (a.b ? '' : ' plain'); } else q.act.classList.add('off'); }
        const gun = manned(p); onoff(q, 'sight', q.sight, gun); if (gun) aim(q, p, w);
        // The crosshair: a faint mark in every fight, drawn together as the bow is drawn, bright when an enemy is under it.
        const drawn = p.aiming ? Math.round((p.drawn || 0) * 20) / 20 : -1; onoff(q, 'cross', q.cross, !gun && !inp.owner[i] && !p.downed && !game.cameras.rigs[i].override && (p.aiming || !!p.fighting)); flag(q, 'crossb', q.cross, 'bow', drawn >= 0); flag(q, 'crossh', q.cross, 'hot', !!p.sight?.foe?.alive); flag(q, 'crossf', q.cross, 'full', drawn >= 1); if (text(q, 'crossd', drawn)) q.cross.style.setProperty('--d', Math.max(0, drawn)); const m = !inp.owner[i] && !p.downed && game.base.menu?.(i), f = m && m.kind === 'bell' ? m.forecast : null; onoff(q, 'night', q.night, !!f); if (f && text(q, 'fc', f.n)) q.night.innerHTML = night(f);
        shelter(q, p, w); partner(q, p, mate, w); warnings(q, p, dt); foeBar(q, p, w, dt);
      });
    },
  };
}
