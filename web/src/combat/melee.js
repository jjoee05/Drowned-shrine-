// The light combo, the heavy, parry and riposte, and what every landed hit feels like.
import * as THREE from 'three';
import { WEAPONS } from './weapons.js';
import { clamp, flat, turn, wrap, yawTo } from './util.js';
const NEXT = { attack1: 'attack2', attack2: 'attack3', attack3: 'attack1' };
const chest = new THREE.Vector3(), dir = new THREE.Vector3(), tip = new THREE.Vector3();

export function createMelee(S) {
  const { game, fx, time, status, strike } = S;
  const moveOf = (p) => p.move || WEAPONS[p.classId].moves[p.state];
  // Soft lock-on: helps you face what you are already aiming at, and always loses to the stick.
  function assist(p, reach) {
    const aim = p.wish.len > 0.3 ? p.wish.yaw : p.yaw, cone = p.wish.len > 0.3 ? 0.6 : 1.5; let best = null, score = Infinity;
    for (const e of game.entities.near(p.pos, reach, 'enemy')) { const off = Math.abs(wrap(yawTo(p.pos, e.pos) - aim)), d = flat(p.pos, e.pos) - e.radius; if (off > cone && d > 1) continue; if (off > 2 && p.wish.len > 0.3) continue; const s = d + off * 2.5; if (s < score) { score = s; best = e; } }
    return best;
  }
  function start(p, name, setState) {
    const m = WEAPONS[p.classId].moves[name]; if (!m || p.stamina < m.cost * 0.5) return false;
    p.stamina = Math.max(0, p.stamina - m.cost); p.state = ''; setState(p, m.pose || name); p.move = m; p.moveName = name; p.charge = 0; p.struck = 0; ribbon(p, m); p.aimAt = assist(p, m.reach + 2.6); if (!p.aimAt && p.wish.len > 0.1) p.yaw = p.wish.yaw; if (m.weight > 1.5) fx.gather(p, p.classId, m.weight * 7, m.at, 0.18 + m.weight * 0.14); return true;
  }
  const spread = new THREE.Vector3();
  // A ribbon on the real blade, from wind-up to follow-through.
  function ribbon(p, m) { const s = game.characters?.models?.[p.index]?.sockets; if (!s?.weapon || m.whip !== undefined) return; const o = { color: p.classId, width: 0.05 + m.weight * 0.03, life: 0.16 + m.weight * 0.03, gain: 1.5 }, a = fx.trail(s.weapon, o), b = m.twin && s.offhand ? fx.trail(s.offhand, o) : null, id = p.swingId = (p.swingId || 0) + 1; S.actors.add({ update: () => p.swingId !== id || p.move !== m || p.stateTime > m.at + 0.2, dispose() { a.stop(); b?.stop(); } }); }
  // Runs one frame of a swing. Returns true when it is over.
  function swing(p, dt, move) {
    const m = moveOf(p), t = p.stateTime, before = t < m.at;
    if (before && p.aimAt?.alive) p.yaw = turn(p.yaw, yawTo(p.pos, p.aimAt.pos), 14 * dt);
    if (before) { const gap = p.aimAt?.alive ? flat(p.pos, p.aimAt.pos) - p.aimAt.radius - p.radius - 0.35 : 9, go = clamp(gap, 0, m.lunge) / m.at * Math.min(1, t / m.at * 1.6); p.vel.x = Math.sin(p.yaw) * go; p.vel.z = Math.cos(p.yaw) * go; } else move.brake(p, dt, 34);
    if (m.label === 'finish' && !p.struck && !p.cued && t >= m.at - 0.17) { p.cued = true; if (p.finishing?.alive) S.stage.cue('finish.' + p.classId, p.finishing.pos, p); } if (t < 0.1) p.cued = false; // the sound draws its breath before the blow
    if (t >= m.at && p.struck < 1) { p.struck = 1; hit(p, m, 1); if (m.twin) time.after(0.07, () => { if (!p.downed && p.alive) hit(p, m, -1); }); }
    return t >= m.end;
  }
  function hit(p, m, side, scale = 1, ghost = null) {
    if (m.label === 'finish' && !ghost) { const e = p.finishing; p.finishing = null; if (e?.alive) { draw(WEAPONS[p.classId], m, p.pos, p.yaw, side); S.arts.finish(p, e); S.combo.resonate(p, e); return; } }
    if (!ghost) scale *= 1 + p.charge * 0.9;
    const W = WEAPONS[p.classId], pos = ghost?.pos || p.pos, yaw = ghost?.yaw ?? p.yaw, heavy = m.weight > 2; chest.set(pos.x, pos.y + 1.15, pos.z); draw(W, m, pos, yaw, side); let landed = 0, first = null;
    for (const e of game.entities.near(pos, m.reach + (ghost ? 1.2 : 0), 'enemy')) {
      if (Math.abs(e.pos.y - pos.y) > e.height + 1.2 || (flat(pos, e.pos) > e.radius + 0.4 && Math.abs(wrap(yawTo(pos, e.pos) - yaw)) > m.arc + 0.15)) continue;
      const rip = !ghost && p.riposte > 0; const r = strike(e, p, m.dmg * scale * (rip ? 2.5 : 1), W.type, { knock: m.knock ?? 2, weight: rip ? 3 : m.weight, guard: (m.weight * 9 + (rip ? 26 : 0)) * (m.guard || 1) * (1 + p.charge) * (ghost ? 0.6 : 1), tag: ghost ? null : p.moveName, burst: W.burst, melee: true, ghost: !!ghost, from: pos }); if (r === 'miss') continue; landed++; first ||= e;
      if (!ghost) { S.arts.touch(p, e, m.dmg * scale); S.arts.landed(p, m.dmg * scale); }
      if (rip) { fx.burst('parry', tip.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z)); e.stagger = Math.max(e.stagger || 0, 0.8); } if (W.soaks) status.soak(e, 4 * p.mod('soak')); if (heavy && !ghost) { S.perks.heavy(p, e); S.combo.resonate(p, e); } if (heavy) e.stagger = Math.max(e.stagger || 0, e.isBoss ? 0.12 : 0.6);
    }
    if (heavy && !ghost) S.combo.shatter(p, pos, yaw, m.reach);
    if (landed && !ghost && p.moveName === 'attack3') { p.weave = 1.5; S.hasten(p, 1.2); }
    if (landed && !ghost && side > 0) S.perks.swing(p, p.moveName, yaw, first);
    if (m.quake) quake(p, W, pos, yaw, m);
    if (landed && !ghost) { p.riposte = 0; p.mana = Math.min(p.maxMana, p.mana + 4.5 * landed); }
    if (m.ground) { tip.set(pos.x + Math.sin(yaw) * m.reach * 0.7, pos.y, pos.z + Math.cos(yaw) * m.reach * 0.7); fx.ring(tip, { color: W.color, radius: 2.6, life: 0.45, gain: 1.6 }); fx.burst('dust', tip, { count: 2 }); land(W, tip, m.weight > 2.9 ? 1.4 : 1.05); fx.ring(tip, { kind: 'scorch', color: W.color, radius: 1.5, life: 5 }); if (!ghost) { game.cameras.shake(p.index, 0.35); game.input.rumble(p.index, 0.6, 140); } }
  }
  // Force that travels through the ground, a ring at a time.
  function quake(p, W, pos, yaw, m) { const c = pos.clone(), power = p.charge; for (let i = 1; i <= 3; i++) time.after(i * 0.07, () => { const r = m.quake * (1 + power * 0.4) * i / 3; if (p.classId === 'bonesinger') for (let k = 0; k < 2 + i * 2; k++) { const a = yaw + k / (2 + i * 2) * 6.283 + i * 0.5, q = r * 0.92; spread.set(c.x + Math.cos(a) * q, 0, c.z + Math.sin(a) * q); spread.y = game.world.heightAt(spread.x, spread.z) - 0.15; tip.set(c.x + Math.cos(a) * (q + 0.7), spread.y + 0.9 + i * 0.35, c.z + Math.sin(a) * (q + 0.7)); fx.horn(spread, tip, { to: c, life: 0.8 + i * 0.12, fat: 1.2 }); } fx.ring(c, { color: W.color, from: r * 0.6, radius: r + 1, life: 0.4, gain: 1.2 }); for (let k = 0; k < 5; k++) { const a = yaw + k * 1.257 + i; spread.set(c.x + Math.cos(a) * r, 0, c.z + Math.sin(a) * r); spread.y = game.world.heightAt(spread.x, spread.z) + 0.2; fx.burst(k % 2 ? 'dust' : W.burst, spread, { count: 0.4 }); } for (const e of game.entities.near(c, r + 0.6, 'enemy')) if (Math.abs(flat(e.pos, c) - r) < m.quake / 3 + e.radius) strike(e, p, m.dmg * 0.22, W.type, { knock: 4, weight: 1, burst: W.burst, guard: 7 }); }); }
  function draw(W, m, pos, yaw, side) {
    const s = Math.sin(yaw), c = Math.cos(yaw);
    if (m.whip !== undefined) { // one lash whose tip races ahead of its middle
      const hand = new THREE.Vector3(pos.x + s * 0.5 + c * 0.3, pos.y + 1.35, pos.z + c * 0.5 - s * 0.3), end = new THREE.Vector3(pos.x + s, pos.y + 1, pos.z + c), arc = m.arc * 1.15, w = m.whip, y0 = pos.y; let drop = 0;
      const lash = (b) => { const k = Math.min(1, b.age / 0.13), e = 1 - (1 - k) ** 3, a = w ? yaw + arc * w * (1 - 2 * e) : yaw, reach = m.reach * (0.7 + 0.3 * Math.sin(Math.min(1, k * 1.2) * 1.57)); b.b.set(pos.x + Math.sin(a) * reach, w ? y0 + 1 - e * 0.25 : y0 + 0.25 + 3 * (1 - e), pos.z + Math.cos(a) * reach); end.copy(b.b); b.bend = -w * (1 - k) * 1.8 - w * 0.35; b.sag = w ? 0.25 : 1.6 * (1 - e * 0.6); if (b.age > drop) { drop += 0.03; fx.burst('tide', end, { count: 0.3, scale: 0.8 }); } };
      for (const [width, solid, gain, life] of [[0.17 + m.weight * 0.05, 0.75, 1, 0.3], [0.4 + m.weight * 0.08, 0, 0.35, 0.36]]) fx.beam(hand, end, { color: W.color, width, solid, gain, life, follow: lash });
      if (w) fx.slash(chest, yaw, { color: W.color, radius: m.reach, arc: Math.min(2.8, arc), flip: w > 0, gain: 0.55, life: 0.34 }); return; }
    const big = m.weight > 2, style = W.type === 'spirit' ? 'shadow' : undefined; tip.copy(chest).setY(chest.y - 0.05);
    if (m.fx === 'thrust') { // a lance of light down the line of the spear, and the air it pushed aside
      tip.x += s * 0.7; tip.z += c * 0.7; fx.shape('column', tip, { color: W.color, radius: 0.2 + m.weight * 0.07, height: m.reach + 0.5, pitch: Math.PI / 2, yaw, life: 0.2 + m.weight * 0.04, spin: 9, gain: 1.1 }); tip.x += s * (m.reach - 0.9); tip.z += c * (m.reach - 0.9); fx.shape('dome', tip, { color: W.color, radius: 0.7 + m.weight * 0.35, pitch: Math.PI / 2, yaw, life: 0.24, from: 0.15 }); fx.pierce(tip, yaw, { color: W.color, radius: 0.4 + m.weight * 0.3 }); return; }
    const roll = (m.tilt || 0) * side, flip = (m.flip ? -1 : 1) * side < 0, arc = Math.min(2.9, m.arc * 1.15), life = 0.26 + m.weight * 0.06;
    fx.shape('crescent', tip, { color: W.color, radius: m.reach, height: arc, from: 0.3 + m.weight * 0.07, yaw, roll, flip, life, gain: 1.05 }); if (style) fx.shape('crescent', tip, { style, color: W.color, radius: m.reach * 0.93, height: arc, from: 0.5, yaw, roll, flip, life: life * 1.35 });
    if (big) { fx.shape('crescent', tip, { color: W.color, radius: m.reach * 0.82, height: arc * 0.9, from: 0.6, yaw, roll: roll + 0.16, flip, life: life * 1.3, delay: 0.03, gain: 0.7 }); fx.flash(tip, { color: W.color, power: 22, range: 8, life: 0.25, up: 0 }); }
  }
  // Where a heavy meets the ground: earth thrown up in a ring, and the mark of whoever did it.
  function land(W, at, size) { const sort = W.type; fx.shape('crown', at, { style: 'shadow', color: 'stone', radius: 1.5 * size, height: 0.9 * size, life: 0.6, from: 0.3 }); if (sort === 'storm') { fx.ring(at, { kind: 'sear', color: W.color, radius: 1.6 * size, life: 5 }); fx.shape('column', at, { color: W.color, radius: 0.4 * size, height: 5, life: 0.28, spin: 6 }); } else if (sort === 'tide') S.blows.splash(at, 0.9 * size, { jet: 2 }); else if (sort === 'glass') fx.shape('dome', at, { style: 'glass', color: W.color, radius: 1.8 * size, life: 0.4 }); else fx.shape('crown', at, { style: 'shadow', color: W.color, radius: 1.2 * size, height: 1.7 * size, life: 0.7, from: 0.35 }); }
  return { NEXT, start, swing, hit, assist, moveOf };
}
