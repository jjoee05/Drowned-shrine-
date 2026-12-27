// What happens when two kinds of magic meet. One for each pair of classes, plus Resonance, which any pair can do.
// Each shows its name on screen and sends 'combat:combo' { id, name, players }.
import * as THREE from 'three';
import { flat } from './util.js';
import { makeGhost } from './spells/ghost.js';
export const COMBOS = {
  thunderhead: { name: 'Thunderhead', pair: ['stormbinder', 'tidecaller'], how: 'Chain a foe soaked by the Tidecaller' },
  stormwolf: { name: 'Storm-Touched Wolf', pair: ['stormbinder', 'bonesinger'], how: 'Cast Chain near a spectral wolf' },
  prism: { name: 'Prism Lightning', pair: ['stormbinder', 'glasswright'], how: 'Cast Chain through a mirror' },
  split: { name: 'Splintered Pack', pair: ['bonesinger', 'glasswright'], how: 'Call the wolf through a mirror' },
  hunt: { name: 'Riptide Hunt', pair: ['bonesinger', 'tidecaller'], how: 'Undertow a foe the crow has marked' },
  shatter: { name: 'Shatterfall', pair: ['glasswright', 'tidecaller'], how: 'Strike a frozen wave with a heavy' },
  resonance: { name: 'Resonance', pair: null, how: 'Both land a heavy on the same foe within half a second' },
};
export function createCombos(game, S) {
  const { fx, time, status } = S, said = {}, A = new THREE.Vector3(), B = new THREE.Vector3(), other = (p) => game.players[1 - p.index]; let heavies = [], jolt = 0;
  // A boss feels every combo: its guard cracks, it staggers for a moment, and splinters of gold fly.
  function call(id) { const boss = game.enemies.live.find((e) => e.isBoss && e.alive && e.pos.distanceTo(game.players[0].pos) < 45); if (boss && game.time - (jolt || -9) > 1.5) { jolt = game.time; S.arts.guard(boss, 110); boss.stagger = Math.max(boss.stagger || 0, 0.3); A.set(boss.pos.x, boss.pos.y + boss.height * 0.6, boss.pos.z); fx.burst('glass', A, { color: 'gold', count: 1.6, scale: 1.8 }); fx.burst('heavy', A, { color: 'gold', scale: 1.5 }); game.events.emit('combat:jolt', { target: boss, id }); }
    const c = COMBOS[id]; if (game.time - (said[id] ?? -99) < 1.2) return; said[id] = game.time; game.events.emit('combat:combo', { id, name: c.name }); game.events.emit('spell:combo', { id, name: c.name, players: [0, 1] }); }
  const S1 = (e, p, dmg, type, o) => S.strike(e, p, dmg, type, o);
  return {
    // Soaked foes take the bolt twice, and it blows outward.
    chain(p, foe, dmg, from, to) {
      const w = S.things.find('wolf', from, 5, p) || S.things.find('wolf', to, 5, p); if (w && w.charged <= 0) { w.charged = 7; w.by = p; A.copy(w.pos).y += 1; fx.beam(to, A, { color: 'stormbinder', width: 0.22, jitter: 0.5, branches: 3 }); fx.burst('storm', A, { count: 1.6 }); call('stormwolf'); }
      if (!status.wet(foe) || other(p).classId !== 'tidecaller') return; call('thunderhead'); const at = foe.pos.clone();
      time.after(0.12, () => { A.copy(at).y += 8; B.copy(at).y += 0.6; fx.beam(A, B, { color: 'stormbinder', width: 0.3, jitter: 0.8, branches: 4, life: 0.3, gain: 2 }); fx.burst('storm', B, { count: 1.5 }); fx.burst('tide', B, { count: 1.6, scale: 1.3 }); fx.ring(at, { color: 'stormbinder', radius: 4.2, life: 0.45 }); fx.light(at, { color: 'stormbinder', radius: 7 }); for (const e of game.entities.near(at, 3.4, 'enemy')) S1(e, p, dmg * 0.8, 'storm', { knock: 2, weight: 1.6 }); });
    },
    shock(p, foe) { for (const e of game.entities.near(foe.pos, 6, 'enemy').slice(0, 3)) { A.set(foe.pos.x, foe.pos.y + 1, foe.pos.z); B.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z); if (e !== foe) fx.beam(A, B, { color: 'stormbinder', width: 0.13, jitter: 0.4, branches: 1 }); S1(e, p, 9, 'storm', { knock: 0.5, weight: 0.9 }); } },
    prism(p, yaw) {
      const m = S.things.find('mirror', p.pos, 7, p); if (!m) return; call('prism'); m.flash(); const from = m.pos.clone(); fx.burst('glass', from, { count: 1.2 });
      for (let i = -2; i <= 2; i++) time.after(0.05 + Math.abs(i) * 0.04, () => { const a = yaw + i * 0.34, foe = S.aim({ pos: from }, a, 15, 0.22), to = foe ? new THREE.Vector3(foe.pos.x, foe.pos.y + foe.height * 0.6, foe.pos.z) : new THREE.Vector3(from.x + Math.sin(a) * 12, from.y, from.z + Math.cos(a) * 12); fx.beam(from, to, { color: i % 2 ? 'glasswright' : 'stormbinder', width: 0.17, jitter: 0.12, life: 0.4, gain: 1.8 }); if (foe) { S1(foe, p, 20, 'storm', { knock: 2, weight: 1.4 }); } else fx.burst('glass', to, { count: 0.4 }); });
    },
    split(p, yaw) { const m = S.things.find('mirror', p.pos, 7, p); if (!m) return false; call('split'); m.flash(); fx.burst('glass', m.pos, { count: 2 }); return true; },
    hunt(p, at) {
      const foes = game.entities.near(at, 5, 'enemy'), m = foes.find((e) => status.marked(e)); if (!m || other(p).classId !== 'bonesinger') return; call('hunt'); const by = other(p);
      foes.slice(0, 6).forEach((e, i) => { status.mark(e, 8); time.after(0.15 + i * 0.08, () => { if (!e.alive) return; A.set(e.pos.x + 2.5 * Math.cos(i * 2), e.pos.y + 9, e.pos.z + 2.5 * Math.sin(i * 2)); B.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z); S.projectiles.fire({ pos: A, vel: B.clone().sub(A).setLength(34), team: 'player', source: by, amount: 22, type: 'spirit', color: 'bonesinger', burst: 'feather', target: e, turn: 14, width: 0.14, tail: 0.3 }); }); });
    },
    shatter(p, pos, yaw, reach) {
      if (p.classId !== 'glasswright') return; const w = S.things.find('wave', pos, reach + 3.6, p); if (!w || w.broken) return; w.broken = true; call('shatter'); game.players.forEach((q) => game.cameras.shake(q.index, 0.5));
      const foes = game.entities.near(w.pos, 16, 'enemy'); for (let i = 0; i < 16; i++) { const a = w.yaw + (i / 15 - 0.5) * 2.2, foe = foes[i % Math.max(1, foes.length)]; A.set(w.pos.x + Math.cos(w.yaw) * (i / 15 - 0.5) * 6, w.pos.y + 1.4 + (i % 3) * 0.5, w.pos.z - Math.sin(w.yaw) * (i / 15 - 0.5) * 6); B.set(Math.sin(a) * 21, 1.5, Math.cos(a) * 21); S.projectiles.fire({ pos: A, vel: B, team: 'player', source: p, amount: 14, type: 'glass', color: i % 2 ? 'glasswright' : 'tidecaller', burst: 'glass', target: foe, turn: 5, width: 0.13, tail: 0.16, life: 1.1, gravity: 2 }); }
    },
    // The signature moment. Two heavies, one heartbeat: the drowned machine under the ground answers, like a struck bell.
    resonate(p, e) {
      heavies = heavies.filter((h) => game.time - h.t < 0.5); const m = heavies.find((h) => h.e === e && h.p !== p); heavies.push({ e, p, t: game.time }); if (!m || !e.alive) return; heavies = []; call('resonance'); const c = e.pos.clone(), q = other(p); time.slow(0.12, 0.42);
      game.players.forEach((k) => { game.cameras.shake(k.index, 0.8); game.input.rumble(k.index, 1, 420); k.mana = Math.min(k.maxMana, k.mana + 30); k.ult = Math.min(k.maxUlt, k.ult + 12); });
      const bell = makeGhost(game, 'bell', 'gold', 1.35), low = c.y + Math.max(2.3, e.height * 1.05), a0 = Math.random() * 6; let t = 0, rung = false; S.stage.cue('toll', c, p);
      S.actors.add({ update(dt) { t += dt; const d = Math.min(1, t / 0.09), hang = low + (1 - d) * (1 - d) * 11; bell.mesh.position.set(c.x, hang, c.z); const sw = Math.max(0, t - 0.09); bell.mesh.rotation.set(Math.sin(sw * 5.2) * 0.2 * Math.exp(-sw * 1.1), a0, 0); bell.fade(Math.min(1, t * 14) * Math.min(1, Math.max(0, 2.4 - t)) * 0.62); bell.tick(); if (d >= 1 && !rung) { rung = true; fx.ring(c, { color: 'gold', radius: 15, life: 1, gain: 2, width: 0.45 }); fx.burst('dust', c, { count: 3, scale: 2, spread: 2 }); } return t > 2.4; }, dispose() { fx.burst('heal', A.copy(c).setY(low + 2), { color: 'gold', count: 0.49, scale: 1.6 }); bell.dispose(); } });
      A.copy(c).y += 1.2; fx.burst('parry', A, { count: 1.4, scale: 1.3 }); fx.burst('heavy', A, { color: p.classId }); fx.burst('heavy', A, { color: q.classId }); fx.light(c, { color: 'safe', radius: 13, life: 1.4, gain: 0.35 });
      for (let i = 0; i < 6; i++) { A.set(c.x, c.y + 0.25 + i * 1.05, c.z); fx.halo(A, { color: i % 2 ? p.classId : q.classId, from: 0.6, radius: 4.6 - Math.abs(i - 1.5) * 0.7, life: 1.25 - i * 0.08, delay: i * 0.045, gain: 1.1 }); }
      for (let i = 0; i < 3; i++) time.after(0.08 + i * 0.2, () => { fx.ring(c, { color: i % 2 ? 'gold' : 'safe', radius: 7 + i * 3, life: 0.8, gain: 1.4 }); A.copy(c).y += 0.5; fx.burst('heal', A, { count: 0.49, scale: 1.8 }); fx.burst('heal', A, { count: 0.49, scale: 1.8 }); for (const f of game.entities.near(c, 5 + i * 2.5, 'enemy')) { S1(f, i % 2 ? q : p, f === e ? 34 : 18, i % 2 ? 'spirit' : 'physical', { knock: 7, weight: 2.4 }); f.stagger = Math.max(f.stagger || 0, f.isBoss ? 1.4 : 2.2); } });
    },
    update() {}, clear() { heavies = []; jolt = 0; for (const k in said) delete said[k]; },
  };
}
