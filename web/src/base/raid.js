// One night: dusk, five waves, a surprise in the middle, a champion, dawn. What comes is decided in raidplan.js.
import * as THREE from 'three';
import { plan, ROSTER, SURPRISES, BREATH, STAND_IN, RISE, AURA, RUN } from './raidplan.js';
import { BUILDINGS } from './data.js';
import { PAY } from './economy.js';
const WARN = 7, HUSH = 20, LAST = 275; // seconds of warning, longest hush, and when the sun rises whatever is left
const V = new THREE.Vector3(), W = new THREE.Vector3();
export function createRaid(game, base) {
  const D = () => game.save.data, fx = () => game.combat.fx, say = (t, s) => game.ui.say?.(t, s), SIDE = ['west', 'east', 'south', 'the lake']; let P = null, t = 0, wave = 0, next = 0, queue = [], foes = [], warned = false, hush = 0, wells = [], paths = [], champion = null, touched = false, aura = 0, cut = 0, dusk = false, omen = 0, twist = 0;
  const lie = [0, 0], cams = [null, null];
  const sideOf = (p) => { if (p === 3) return SIDE[3]; const q = paths[p]?.[0]; return !q ? '' : Math.abs(q.x) > Math.abs(q.z) ? (q.x < 0 ? 'west' : 'east') : q.z > 0 ? 'south' : 'north'; };
  const types = (w) => [...new Set([...w.spawns.map((s) => s.type), ...(w.champion ? [w.champion.type] : [])])];
  function info(w, i) { return { index: i + 1, of: P.waves.length, paths: w.paths, sides: w.paths.map(sideOf), types: types(w), count: w.count + (w.champion ? 1 : 0), surprise: w.surprise ? SURPRISES[w.surprise] : null, champion: w.champion?.name || null }; }
  function spawn(q) {
    const real = game.enemies.TYPES[q.type] ? q.type : STAND_IN[q.type] || q.type, big = q.champ || (q.type === 'giant' && real !== 'giant'), p = lure(paths[q.path] || paths[0], q), j = Math.random() * 2 - 1, e = game.enemies.spawn(real, p[0].x + j * 1.5, p[0].z + (Math.random() * 2 - 1) * 1.5, { path: p, raid: true, power: P.tough, elite: !!big, champion: !!q.champ, name: q.name }); if (!e) return;
    const hp = (q.champ ? q.hp : (ROSTER[q.type] || ROSTER.husk).hp) * P.tough; e.hp = e.maxHp = hp; e.raider = true; if (q.runner && e.def) { e.def = Object.create(e.def, { aggro: { value: 1.1 }, speed: { value: e.def.speed * RUN } }); e.runner = true; e.trail = 0; } e.champion = !!q.champ; if (q.champ) { e.name = q.name; champion = e; game.events.emit('base:champion', { enemy: e, name: q.name }); say(q.name, 4); } foes.push(e); if (q.path === 3) { V.copy(e.pos).y += 0.4; fx().burst('tide', V, { count: 2, scale: 1.4 }); }
  }
  // Walls and buildings draw raiders off the road. A wall within reach of a path always does; other buildings tempt about half of those who pass. An unguarded cannon is the best prize of all, because it cannot hit what is close.
  function lure(p, q) {
    if (q.type === 'wisp') return p; let pick = null, seg = 0, top = 0; for (const b of base.buildings.built) { if (b.ruined || BUILDINGS[b.type].low) continue; const wall = b.type === 'wall', gun = b.type === 'cannon'; for (let i = 1; i < p.length; i++) { const a = p[i - 1], c = p[i], dx = c.x - a.x, dz = c.z - a.z, k = Math.max(0, Math.min(1, ((b.at.x - a.x) * dx + (b.at.z - a.z) * dz) / (dx * dx + dz * dz || 1))), d = Math.hypot(a.x + dx * k - b.at.x, a.z + dz * k - b.at.z); if (d > (gun ? 13 : wall ? 8 : 7)) continue; const v = (wall ? 1.6 : gun ? 0.75 + Math.random() * 0.5 : Math.random()) + Math.hypot(b.at.x, b.at.z) * 0.01 - (wall ? 0 : 0.5); if (v > top) { top = v; pick = b; seg = i; } } }
    if (!pick) return p; const out = p.slice(0, seg), l = Math.hypot(pick.at.x, pick.at.z) || 1; out.push({ x: pick.at.x * (1 + 1.2 / l) + (Math.random() - 0.5) * 1.6, z: pick.at.z * (1 + 1.2 / l) + (Math.random() - 0.5) * 1.6 }, ...p.slice(seg)); return out;
  }
  function mark(w) { // the lanterns along a path turn ember, and embers run down it toward the Heart
    base.heart.warn(w.paths); omen = 0; const i = info(w, wave); game.events.emit('base:warn', { ...i, seconds: WARN }); if (!w.surprise) say(w.champion ? 'Something large is coming from the ' + i.sides[0] : `From the ${i.sides.join(' and the ')}`.replace('the the', 'the'), 3); }
  function begin(w) {
    for (const s of w.spawns) queue.push({ ...s, at: t + s.t }); if (w.champion) queue.push({ ...w.champion, champ: true, at: t + 4 }); warned = false; const i = info(w, wave); game.events.emit('base:wave', i); if (w.surprise) { say(SURPRISES[w.surprise].text, 4); game.events.emit('base:surprise', { kind: w.surprise, ...SURPRISES[w.surprise] }); if (w.surprise === 'hush') quiet(); if (w.surprise === 'lake') fx().ring(paths[3][0], { color: 'danger', kind: 'warn', radius: 6, life: 2 }); } wave++; next = wave < P.waves.length ? t + P.waves[wave].at - w.at : Infinity;
  }
  // The hush: every light fails until each of two wells, one on each side, has been stood in.
  function quiet() { hush = HUSH; const c = base.heart.e.pos; wells = [-1, 1].map((s) => { V.set(c.x + s * 14.5, 0, c.z + 1.5); return { x: V.x, z: V.z, k: 0, tick: 0 }; }); game.events.emit('base:hush', { on: true, wells }); }
  function hushing(dt) {
    hush -= dt; for (const w of wells) { const on = game.players.some((p) => !p.downed && Math.hypot(p.pos.x - w.x, p.pos.z - w.z) < 2.6); if (w.k < 1) w.k = Math.max(0, Math.min(1, w.k + (on ? dt / 2.2 : -dt * 0.15))); if ((w.tick -= dt) <= 0) { w.tick = 0.5; V.set(w.x, game.world.heightAt(w.x, w.z), w.z); fx().ring(V, { kind: 'glyph', color: 'safe', radius: 2.6, life: 0.9, gain: 0.7 + w.k }); fx().light(V, { color: 'safe', radius: 3 + w.k * 3, life: 0.7 }); V.y += 0.3; fx().burst('heal', V, { count: 0.25 + w.k * 0.5, spread: 1.6 }); } if (w.k >= 1 && !w.done) { w.done = true; fx().beam(V.set(w.x, game.world.heightAt(w.x, w.z) + 0.5, w.z), base.heart.point, { color: 'safe', width: 0.35, life: 1.2, sag: 3 }); base.heart.beat(0.7); game.events.emit('base:well', { index: wells.indexOf(w) }); } }
    if (wells.every((w) => w.done) || hush <= 0) { const good = hush > 0; hush = 0; wells = []; base.heart.beat(1); burst(good); game.events.emit('base:hush', { on: false, good }); if (good) say('Light returns', 2.5); }
  }
  function burst(good) { fx().ring(base.heart.e.pos, { color: 'safe', radius: 24, life: 1.2, gain: 1.4 }); if (good) for (const e of foes) if (e.alive && Math.hypot(e.pos.x, e.pos.z) < 26) { e.stagger = Math.max(e.stagger || 0, 1.2); game.entities.damage(e, { amount: 14, source: base.heart.e, type: 'tide', knock: 0, parryable: false }); } }
  function fallen(dt) { // home ground lifts a fallen player, once their partner has held on alone for a while
    game.players.forEach((p, i) => { if (!p.downed || game.players[1 - i].downed) { lie[i] = 0; return; } lie[i] += dt; if (lie[i] > RISE.after) { lie[i] = 0; const e = base.heart.e; e.hp = Math.max(1, e.hp - e.maxHp * RISE.cost); fx().beam(base.heart.point, W.copy(p.pos).setY(p.pos.y + 1), { color: 'safe', width: 0.3, life: 0.8, sag: 2 }); base.lift(p, 0.5); } });
    aura -= dt; if (aura <= 0) { aura = 0.5; for (const p of game.players) if (!p.downed && p.hp < p.maxHp && Math.hypot(p.pos.x - base.heart.e.pos.x, p.pos.z - base.heart.e.pos.z) < AURA.range) { p.hp = Math.min(p.maxHp, p.hp + AURA.heal * 0.5); fx().burst('aura', V.copy(p.pos).setY(p.pos.y + 0.8), { color: 'safe', count: 2 }); } }
  }
  function win() {
    const n = P.n, d = D(), perfect = !touched, scrap = PAY.raid(n) + (perfect ? PAY.perfect : 0), essence = PAY.essenceRaid(n) + PAY.champion; api.active = false; d.raidsWon++; d.scrap += scrap; d.essence += essence; hush = 0; base.heart.warn([]); base.heart.toll(3); base.heart.beat(1.4); const c = base.heart.e; c.hp = c.maxHp; base.buildings.mend(0.3); base.buildings.store();
    const seeds = base.memorial.seeds; base.memorial.dawn(); d.nights ||= []; d.nights.push({ n, perfect, seconds: Math.round(t) }); game.save.write(); fx().ring(c.pos, { color: 'safe', radius: 30, life: 2, gain: 1.5 }); fx().burst('heal', base.heart.point, { count: 4, scale: 2 }); game.render.drain?.(); game.world.heal?.(c.pos.x, c.pos.z, 30); game.render.setMood('dusk', 1.5); cut = 6; view(); game.events.emit('raid:won', { n, perfect, scrap, essence, flowers: seeds, seconds: t }); if (perfect) game.events.emit('base:perfect', {}); P = null;
  }
  // Dawn: both halves become one slow rising look at the Heart while the flowers open outward.
  function view() { const c = base.heart.point; game.cameras.rigs.forEach((r, i) => { const a0 = Math.atan2(game.players[i].pos.x - c.x, game.players[i].pos.z - c.z), dir = i ? 1 : -1; let k = 0; cams[i] = r.override = (cam, dt) => { k += dt; const e = Math.min(1, k / 6), s = e * e * (3 - 2 * e), a = a0 + dir * s * 0.55, d = 9 + s * 7, y = c.y + 0.6 + s * 4.2; V.set(c.x + Math.sin(a) * d, y, c.z + Math.cos(a) * d); V.y = Math.max(V.y, game.world.heightAt(V.x, V.z) + 1); cam.position.lerp(V, 1 - Math.exp(-3.2 * dt)); W.set(c.x, c.y - 0.6 + s * 0.2, c.z); cam.lookAt(W); }; }); }
  function release() { game.cameras.rigs.forEach((r, i) => { if (r.override && r.override === cams[i]) r.override = null; cams[i] = null; }); }
  const api = {
    active: false, get hush() { return hush; }, get wells() { return wells; }, get champion() { return champion?.alive ? champion : null; }, get power() { return hush > 0 ? 0 : 1; },
    // For the interface: everything about the night so far, or null by day.
    get wave() { if (!P) return null; const w = P.waves[wave]; return { n: P.n, index: wave, of: P.waves.length, seconds: t, left: foes.length + queue.length, next: w ? { ...info(w, wave), in: Math.max(0, next - t) } : null, warning: warned, hush: hush > 0 ? { left: hush, wells } : null, champion: champion?.alive ? { name: champion.name, hp: champion.hp / champion.maxHp } : null, heart: base.heart.e.hp / base.heart.e.maxHp }; },
    forecast() { paths = route(); const q = plan(D().raidsWon + 1, game.world.level.raidPaths?.length || 3), all = {}, roads = {}; for (const w of q.waves) if (!w.surprise) for (const s of w.spawns) { const k = sideOf(s.path); ((roads[k] ||= {})[s.type] = (roads[k][s.type] || 0) + 1); } for (const w of q.waves) for (const s of w.spawns) all[s.type] = (all[s.type] || 0) + 1; return { n: q.n, count: q.waves.reduce((s, w) => s + w.count, 0) + 1, types: all, roads, champion: q.champion.name, firstSide: (paths = route(), sideOf(q.waves[0].paths[0])), reward: { scrap: PAY.raid(q.n), essence: PAY.essenceRaid(q.n) + PAY.champion } }; },
    start() {
      if (api.active || game.world.level.kind !== 'home' || !base.heart.e) return false; release(); paths = route(); P = plan(D().raidsWon + 1, game.world.level.raidPaths.length); api.active = true; t = 0; wave = 0; next = P.waves[0].at; queue = []; foes = []; champion = null; touched = false; warned = false; hush = 0; dusk = true; lie[0] = lie[1] = 0; base.calm.pause(true);
      base.heart.toll(7); base.heart.beat(0.8); game.render.setMood('dusk', 1.2); for (let i = 0; i < 4; i++) fx().ring(base.heart.bellPos || base.heart.e.pos, { color: 'moon', radius: 12 + i * 9, life: 1.4 + i * 0.4, delay: i * 0.25, gain: 0.7 }); game.events.emit('raid:start', { size: P.waves.reduce((s, w) => s + w.count, 0) + 1, n: P.n, waves: P.waves.length }); return true;
    },
    lose(why = 'heart') { if (!api.active) return; api.active = false; base.buildings.batter(); base.heart.warn([]); game.save.write(); fx().burst('glass', base.heart.point, { color: 'safe', count: 3, scale: 2 }); fx().ring(base.heart.e.pos, { color: 'danger', radius: 18, life: 1.4 }); game.players.forEach((p) => game.cameras.shake(p.index, 0.8)); game.events.emit('raid:lost', { why, wave }); P = null; queue = []; if (why === 'heart') game.flow.restartIn = 3.5; },
    unload() { release(); api.active = false; P = null; queue = []; foes = []; wells = []; hush = 0; champion = null; cut = 0; },
    update(dt) {
      if (cut > 0) { cut -= dt; if (cut < 4 && cut + dt >= 4) game.render.setMood('day', 5); if (cut <= 0) { release(); base.calm.pause(false); } } if (!api.active) return; t += dt; if (dusk && t > 3) { dusk = false; game.render.setMood(game.render.drain ? 'raid' : 'night', 6); }
      if (base.heart.e.hp < base.heart.e.maxHp) touched = true; const w = P.waves[wave]; if (w && !warned && next - t < WARN) { warned = true; mark(w); } if (w && t >= next) begin(w); else if (w && wave && !foes.length && !queue.length) next = Math.min(next, t + BREATH);
      if (warned && w && (omen -= dt) <= 0) { omen = 0.28; twist = (twist + 0.045) % 1; for (const p of w.paths) { along(paths[p], twist, V); fx().burst('aura', V, { color: 'danger', count: 3, scale: 1.6 }); fx().light(V, { color: 'danger', radius: 3, life: 0.8 }); } }
      for (let i = queue.length - 1; i >= 0; i--) if (queue[i].at <= t) spawn(queue.splice(i, 1)[0]); for (let i = foes.length - 1; i >= 0; i--) if (!foes[i].alive) { base.memorial.fell(foes[i].pos); foes.splice(i, 1); }
      for (const e of foes) if (e.runner && (e.trail -= dt) < 0) { e.trail = 0.14; fx().burst('aura', V.set(e.pos.x, e.pos.y + 0.9, e.pos.z), { color: 'danger', scale: 1.3 }); } if (hush > 0) hushing(dt); fallen(dt); if (t > LAST) for (const e of [...foes]) { if ((e.burnt = (e.burnt || 0) - dt) < 0) { e.burnt = 0.5; fx().burst('heal', V.copy(e.pos).setY(e.pos.y + 1), { count: 0.4 }); game.entities.damage(e, { amount: e.maxHp * 0.07, source: base.heart.e, type: 'spirit', knock: 0, parryable: false }); } }
      if (wave === P.waves.length && !queue.length && !foes.length) win();
    },
  };
  // Three roads, and the way out of the lake that only a surprise uses.
  function route() { const L = game.world.level, d = L.areas?.dock || { x: 33, z: 18 }, r = L.raidPaths.slice(0, 3); r[3] = [{ x: d.x, z: d.z }, { x: d.x * 0.7, z: d.z * 0.7 }, { x: d.x * 0.3, z: d.z * 0.3 }, { x: L.shrine.x, z: L.shrine.z }]; return r; }
  function along(p, k, out) { const f = k * (p.length - 1), i = Math.min(p.length - 2, f | 0), q = f - i; out.set(p[i].x + (p[i + 1].x - p[i].x) * q, 0, p[i].z + (p[i + 1].z - p[i].z) * q); out.y = game.world.heightAt(out.x, out.z) + 0.5; return out; }
  return api;
}
