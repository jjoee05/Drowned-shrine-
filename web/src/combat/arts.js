// The rules that make fights a conversation: guard and finishers, perfect dodges, winning health back, flow, and the touch a spell leaves on your weapon.
import * as THREE from 'three';
import { clamp, flat } from './util.js';
import { WEAPONS } from './weapons.js';
export const FLOW = ['Still', 'Rising', 'Flood', 'Moon-tide'];
const A = new THREE.Vector3(), B = new THREE.Vector3(), OPEN = 3.4, RALLY = 4;

export function createArts(S) {
  const { game, fx, time, status } = S, guardOf = (e) => { const s = status.of(e); if (s.guardMax === undefined) { s.guardMax = e.isBoss ? 170 : clamp(18 + e.maxHp * 0.45, 30, 130); s.guard = s.guardMax; s.calm = 0; s.open = 0; s.mark = 0; } return s; };
  const chest = (e, out = A) => out.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z);

  // Guard is a second bar on every enemy. Empty it and they are open: helpless for a moment, and a heavy becomes a finisher.
  function guard(e, amount) {
    if (!e.alive) return; const s = guardOf(e); if (s.open > 0) return; s.guard -= S.perks.guard(e, amount); s.calm = 2.2; if (s.guard > 0) return;
    s.guard = s.guardMax; s.open = e.isBoss ? OPEN + 1 : OPEN; e.stagger = Math.max(e.stagger || 0, s.open); time.slow(0.35, 0.18); chest(e); fx.burst('glass', A, { color: 'gold', count: 1.4 }); fx.burst('parry', A, { count: 0.7 }); fx.ring(e.pos, { color: 'gold', radius: 3.2 + e.radius, life: 0.5, gain: 1.3 }); game.events.emit('combat:open', { target: e, seconds: s.open });
  }
  const isOpen = (e) => (e.fx?.open || 0) > 0;
  const openFoe = (p, range) => { let best = null, d = range; for (const e of game.entities.near(p.pos, range, 'enemy')) { const l = flat(e.pos, p.pos) - e.radius; if (isOpen(e) && l < d) { d = l; best = e; } } return best; };

  // One unmistakable ending per class.
  function finish(p, e) {
    const W = WEAPONS[p.classId], c = chest(e, new THREE.Vector3()), at = e.pos.clone(), top = e.height; e.fx.open = 0; S.hasten(p, 3); time.slow(0.12, 0.55); S.stage.finisher(p, e); game.cameras.shake(p.index, 0.7); game.input.rumble(p.index, 1, 260);
    const dmg = e.isBoss ? 110 : 70 + e.maxHp * 0.4; p.hp = Math.min(p.maxHp, p.hp + p.maxHp * 0.12); p.rally = 0; p.mana = Math.min(p.maxMana, p.mana + 35); fx.burst('heal', A.copy(p.pos).setY(p.pos.y + 0.7), { count: 0.8 }); fx.burst('heavy', c, { color: W.color, scale: 0.62, count: 1.4 }); fx.light(at, { color: p.classId, radius: 6, life: 0.4, gain: 0.3 });
    if (p.classId === 'stormbinder') { for (let i = 0; i < 4; i++) { const a = i * 1.57 + 0.4; A.set(at.x + Math.cos(a) * 3.4, at.y + 0.1, at.z + Math.sin(a) * 3.4); B.copy(A).y += 5.5; fx.beam(B, c, { color: 'stormbinder', width: 0.22, jitter: 0.5, branches: 2, life: 0.4, gain: 2 }); fx.beam(A, c, { color: 'stormbinder', width: 0.12, jitter: 0.4, life: 0.5 }); } S.blows.smite(at, 1.9, { tall: 12 }); S.blows.crackle(e, 1.6); time.after(0.16, () => S.blows.smite(at, 1.2, { tall: 12 })); }
    if (p.classId === 'bonesinger') { for (let i = 0; i < 7; i++) { const a = i / 7 * 6.283; A.set(at.x + Math.cos(a) * 1.75, 0, at.z + Math.sin(a) * 1.75); A.y = game.world.heightAt(A.x, A.z) - 0.25; B.set(at.x + Math.cos(a) * 0.95, at.y + top * (1.0 + (i % 3) * 0.16), at.z + Math.sin(a) * 0.95); const f = A.clone(), t = B.clone(); time.after(i * 0.022, () => { fx.horn(f, t, { to: at, grow: 0.09, life: 1.5, fat: 1.15 }); fx.burst('dust', f, { count: 0.5 }); }); } fx.burst('feather', c, { count: 3 }); fx.shape('crown', at, { style: 'shadow', color: 'bonesinger', radius: 2.6, height: 3, life: 0.9, from: 0.2 }); fx.shape('vortex', at, { style: 'shadow', color: 'bonesinger', radius: 1.9, height: top + 2, life: 0.9, spin: 8 }); fx.flash(at, { color: 'bonesinger', power: 40, range: 10, life: 0.5 }); }
    if (p.classId === 'glasswright') for (let i = 0; i < 7; i++) time.after(i * 0.035, () => { fx.shape('crescent', c, { color: i % 3 === 1 ? 'stormbinder' : 'glasswright', radius: 2.3 + top * 0.3, height: 1.7, from: 0.22, yaw: p.yaw + (i - 3) * 0.9, roll: i * 0.9, flip: i % 2, life: 0.34, gain: 1.1 }); fx.burst('glass', c, { count: 0.5, scale: 1.2 }); if (i === 6) S.blows.shatter(at, 1.7); });
    if (p.classId === 'tidecaller') { for (let i = 0; i < 5; i++) { const a = i * 1.257; A.set(at.x + Math.cos(a) * 1.5, at.y, at.z + Math.sin(a) * 1.5); B.set(at.x - Math.cos(a) * 0.6, at.y + top + 2.6, at.z - Math.sin(a) * 0.6); const f = A.clone(), t = B.clone(); time.after(i * 0.03, () => { fx.beam(f, t, { color: 'tidecaller', width: 0.26, solid: 0.6, bend: 2, tusk: 1, grow: 0.28, life: 0.95 }); fx.beam(f, t, { color: 'tidecaller', width: 0.5, bend: 2, tusk: 1, grow: 0.28, life: 0.8, gain: 0.35 }); fx.burst('mistsplash', f); }); } S.blows.splash(at, 2.1, { jet: 3.4 }); fx.shape('vortex', at, { style: 'water', color: 'tidecaller', radius: 2, height: top + 3, life: 0.9, spin: 9 }); fx.burst('tide', c, { count: 2.5, scale: 1.4 }); fx.ring(at, { kind: 'puddle', color: 'water', add: 0.15, radius: 4, life: 5 }); for (const q of game.entities.near(at, 5, 'enemy')) status.soak(q, 6); }
    S.strike(e, p, dmg, W.type, { knock: 9, weight: 3, burst: W.burst, noGuard: true, tag: 'finisher' }); for (const q of game.entities.near(at, 4.5, 'enemy')) if (q !== e) { S.strike(q, p, 16, W.type, { knock: 6, weight: 1.4, burst: W.burst, tag: 'finisher' }); guard(q, 14); } S.perks.cutAll(p, at, e); game.events.emit('combat:finisher', { player: p, target: e });
  }

  // Slip an attack at the last moment and the world hangs. The next hit lands like a riposte.
  function perfectDodge(p, hit) {
    if (p.slipped) return; p.slipped = true; S.hasten(p, 2); time.slow(0.22, 0.55); p.invuln = Math.max(p.invuln, 0.5); p.riposte = 1.6; p.stamina = Math.min(p.maxStamina, p.stamina + 30); p.mana = Math.min(p.maxMana, p.mana + 10); p.ult = Math.min(p.maxUlt, p.ult + 5); flow(p, 'slip');
    A.copy(p.pos).y += 1; fx.burst('parry', A, { color: p.classId, count: 0.5 }); fx.ring(p.pos, { color: p.classId, radius: 3.5, life: 0.6 }); fx.shape('dome', p.pos, { style: 'glass', color: p.classId, radius: 1.9, height: 2.3, life: 0.45, from: 0.35, clear: 1 }); game.input.rumble(p.index, 0.4, 90); S.perks.answer(p, hit.source); game.events.emit('combat:slip', { player: p, source: hit.source });
  }
  const damage = game.entities.damage; // wrapped, not replaced: it only listens for dodged hits
  // The Bonesinger wears bone and hide, and stands still to shoot: she takes a little less.
  const TOUGH = { bonesinger: 0.82, glasswright: 0.94 };
  game.entities.damage = (t, h) => { if (t.kind === 'player' && TOUGH[t.classId] && !h.eased) h = { ...h, amount: h.amount * TOUGH[t.classId], eased: true }; if (t.kind === 'player') { const k = S.perks.ease(t, h); if (k < 1) h = { ...h, amount: h.amount * k }; } const kept = t.kind === 'player' ? S.block.take(t, h) : null; if (kept) h = kept; const early = t.kind === 'player' && t.state === 'dodge' && t.stateTime < 0.24 && t.alive && !t.downed && t.invuln > 0 && h.source?.team === 'enemy', r = damage(t, h); if (early && r === 'miss') perfectDodge(t, h); return kept?.blocked && r === 'hit' ? 'block' : r; };

  // Using different moves raises flow. Repeating yourself lets it drain, and being hit costs a level.
  function flow(p, tag) {
    if (!tag) return; const seen = p.recent.indexOf(tag); if (seen >= 0) p.recent.splice(seen, 1); p.recent.unshift(tag); if (p.recent.length > 5) p.recent.length = 5; if (seen >= 0 && seen < 2) return;
    const was = Math.floor(p.flow); p.flow = Math.min(3.6, p.flow + (seen < 0 ? 0.42 : 0.18)); const now = Math.floor(p.flow); if (now > was) { fx.ring(p.pos, { color: p.classId, radius: 1.6 + now, life: 0.55 }); fx.burst('aura', A.copy(p.pos), { color: p.classId, count: 14 }); game.events.emit('combat:flow', { player: p, level: now, name: FLOW[now] }); }
  }
  const level = (p) => Math.min(3, Math.floor(p.flow));

  // A spell stays on your weapon for three hits.
  function touch(p, e, power) {
    if (p.touch <= 0 || p.touchHits <= 0 || !e.alive) return; p.touchHits--;
    if (p.classId === 'stormbinder') { let n = 0; for (const q of game.entities.near(e.pos, 5.5, 'enemy')) { if (q === e || n++ > 1) continue; chest(e, A); chest(q, B); fx.beam(A, B, { color: 'stormbinder', width: 0.12, jitter: 0.4, branches: 1 }); S.strike(q, p, 7, 'storm', { knock: 0.5, weight: 0.7 }); } guard(e, 6); }
    else if (p.classId === 'bonesinger') { const y = p.yaw; time.after(0.22, () => { if (!e.alive) return; chest(e); fx.slash(A, y + 2.4, { color: 'bonesinger', radius: 1.7, arc: 1.2, tilt: 0.9, life: 0.3 }); fx.burst('feather', A, { count: 0.5 }); S.strike(e, p, 8, 'spirit', { knock: 1, weight: 0.8, burst: 'spirit' }); status.mark(e, 2.5); }); }
    else if (p.classId === 'glasswright') { const y = p.yaw; time.after(0.3, () => { if (!e.alive) return; chest(e); fx.slash(A, y, { color: 'glasswright', radius: 2, arc: 1.5, tilt: -0.7, life: 0.3 }); S.strike(e, p, power * 0.45, 'glass', { knock: 1, weight: 0.8, burst: 'glass' }); }); }
    else for (const q of game.players) if (!q.downed && flat(q.pos, p.pos) < 14) { q.hp = Math.min(q.maxHp, q.hp + 1.1); fx.burst('heal', A.copy(q.pos).setY(q.pos.y + 0.6), { count: 0.14 }); }
  }

  for (const p of game.players) Object.assign(p, { rally: 0, rallyLeft: 0, flow: 0, recent: [], touch: 0, touchHits: 0, slipped: false, weave: 0 });
  return {
    guard, isOpen, openFoe, finish, flow, level, touch,
    // Half of what you lose can be won back by hitting something soon.
    hurt(p, amount) { p.rally = Math.min(p.maxHp - p.hp, amount * 0.5 + p.rally * 0.4); p.rallyLeft = RALLY; const was = level(p); p.flow = Math.max(0, p.flow - 1); p.weave = 0; if (level(p) !== was) game.events.emit('combat:flow', { player: p, level: level(p), name: FLOW[level(p)] }); },
    landed(p, amount) { if (p.rally > 0) { const back = Math.min(p.rally, 1.5 + amount * 0.25); p.rally -= back; p.hp = Math.min(p.maxHp, p.hp + back); fx.burst('heal', A.copy(p.pos).setY(p.pos.y + 0.9), { count: 0.12 }); } },
    player(p, dt) { p.flow = Math.max(0, p.flow - dt * (p.recent.length ? 0.1 : 0.2)); p.rallyLeft -= dt; if (p.rallyLeft <= 0) p.rally = Math.max(0, p.rally - 14 * dt); p.touch = Math.max(0, p.touch - dt); p.weave = Math.max(0, p.weave - dt); if (p.state !== 'dodge') p.slipped = false; },
    update(dt) { for (const e of game.entities.list) { const s = e.fx; if (e.team !== 'enemy' || !s || s.guardMax === undefined) continue; if (s.open > 0) { s.open -= dt; s.mark -= dt; if (s.mark <= 0) { s.mark = 0.09; A.set(e.pos.x, e.pos.y + e.height + 0.45, e.pos.z); fx.burst('aura', A, { color: 'gold', count: 1, scale: 0.9 }); } if (s.open <= 0) s.calm = 0; } else if ((s.calm -= dt) <= 0) s.guard = Math.min(s.guardMax, s.guard + s.guardMax * 0.22 * dt); } },
    reset(p) { Object.assign(p, { rally: 0, rallyLeft: 0, flow: 0, touch: 0, touchHits: 0, weave: 0, slipped: false }); p.recent.length = 0; },
  };
}
