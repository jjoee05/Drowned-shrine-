// The light combo, the heavy, parry and riposte, and what every landed hit feels like.
import * as THREE from 'three';
import { WEAPONS } from './weapons.js';
import { clamp, flat, turn, wrap, yawTo } from './util.js';
const NEXT = { attack1: 'attack2', attack2: 'attack3', attack3: 'attack1' };
const chest = new THREE.Vector3(), dir = new THREE.Vector3(), tip = new THREE.Vector3();

export function createMelee(S) {
  const { game, fx, time, status, strike } = S;
  const moveOf = (p) => WEAPONS[p.classId].moves[p.state];
  // Soft lock-on: helps you face what you are already aiming at, and always loses to the stick.
  function assist(p, reach) {
    const aim = p.wish.len > 0.3 ? p.wish.yaw : p.yaw, cone = p.wish.len > 0.3 ? 0.6 : 1.5; let best = null, score = Infinity;
    for (const e of game.entities.near(p.pos, reach, 'enemy')) { const off = Math.abs(wrap(yawTo(p.pos, e.pos) - aim)), d = flat(p.pos, e.pos) - e.radius; if (off > cone && d > 1) continue; if (off > 2 && p.wish.len > 0.3) continue; const s = d + off * 2.5; if (s < score) { score = s; best = e; } }
    return best;
  }
  function start(p, name, setState) {
    const m = WEAPONS[p.classId].moves[name]; if (p.stamina < m.cost * 0.5) return false;
    p.stamina = Math.max(0, p.stamina - m.cost); p.state = ''; setState(p, name); p.struck = 0; p.aimAt = assist(p, m.reach + 2.6); if (!p.aimAt && p.wish.len > 0.1) p.yaw = p.wish.yaw; return true;
  }
  // Runs one frame of a swing. Returns true when it is over.
  function swing(p, dt, move) {
    const m = moveOf(p), t = p.stateTime, before = t < m.at;
    if (before && p.aimAt?.alive) p.yaw = turn(p.yaw, yawTo(p.pos, p.aimAt.pos), 14 * dt);
    if (before) { const gap = p.aimAt?.alive ? flat(p.pos, p.aimAt.pos) - p.aimAt.radius - p.radius - 0.35 : 9, go = clamp(gap, 0, m.lunge) / m.at * Math.min(1, t / m.at * 1.6); p.vel.x = Math.sin(p.yaw) * go; p.vel.z = Math.cos(p.yaw) * go; } else move.brake(p, dt, 34);
    if (t >= m.at && p.struck < 1) { p.struck = 1; hit(p, m, 1); if (m.twin) time.after(0.07, () => { if (!p.downed && p.alive) hit(p, m, -1); }); }
    return t >= m.end;
  }
  function hit(p, m, side, scale = 1, ghost = null) {
    const W = WEAPONS[p.classId], pos = ghost?.pos || p.pos, yaw = ghost?.yaw ?? p.yaw, heavy = m.weight > 2; chest.set(pos.x, pos.y + 1.15, pos.z); draw(W, m, pos, yaw, side); let landed = 0;
    for (const e of game.entities.near(pos, m.reach + (ghost ? 1.2 : 0), 'enemy')) {
      if (Math.abs(e.pos.y - pos.y) > e.height + 1.2 || (flat(pos, e.pos) > e.radius + 0.4 && Math.abs(wrap(yawTo(pos, e.pos) - yaw)) > m.arc + 0.15)) continue;
      const rip = !ghost && p.riposte > 0; const r = strike(e, p, m.dmg * scale * (rip ? 2.5 : 1), W.type, { knock: m.knock ?? 2, weight: rip ? 3 : m.weight, burst: W.burst, melee: true, ghost: !!ghost, from: pos }); if (r === 'miss') continue; landed++;
      if (rip) { fx.burst('parry', tip.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z)); e.stagger = Math.max(e.stagger || 0, 0.8); } if (W.soaks) status.soak(e, 4 * p.mod('soak')); if (heavy && !ghost) S.combo.resonate(p, e); if (heavy) e.stagger = Math.max(e.stagger || 0, e.isBoss ? 0.12 : 0.6);
    }
    if (heavy && !ghost) S.combo.shatter(p, pos, yaw, m.reach);
    if (landed && !ghost) { p.riposte = 0; p.mana = Math.min(p.maxMana, p.mana + 3 * landed); }
    if (m.ground) { tip.set(pos.x + Math.sin(yaw) * m.reach * 0.7, pos.y, pos.z + Math.cos(yaw) * m.reach * 0.7); fx.ring(tip, { color: W.color, radius: 2.6, life: 0.45, gain: 1.6 }); fx.burst('dust', tip, { count: 2 }); fx.ring(tip, { kind: 'scorch', color: W.color, radius: 1.5, life: 5 }); if (!ghost) { game.cameras.shake(p.index, 0.35); game.input.rumble(p.index, 0.6, 140); } }
  }
  function draw(W, m, pos, yaw, side) {
    const s = Math.sin(yaw), c = Math.cos(yaw);
    if (m.whip !== undefined) { const n = m.arc > 1.2 ? 3 : 2; for (let i = 0; i < n; i++) { const a = yaw + (i / (n - 1) - 0.5) * m.arc * 1.1 * (m.whip || 0.25); dir.set(pos.x + Math.sin(a) * m.reach, pos.y + 0.7, pos.z + Math.cos(a) * m.reach); tip.set(pos.x + s * 0.5 + c * 0.4, pos.y + 1.3, pos.z + c * 0.5 - s * 0.4); time.after(i * 0.04, whipLash.bind(null, tip.clone(), dir.clone(), W.color, m.weight)); } if (m.whip) fx.slash(chest, yaw, { color: W.color, radius: m.reach, arc: m.arc, flip: m.whip < 0, gain: 0.7, life: 0.3 }); return; }
    if (m.fx === 'thrust') { tip.copy(chest); tip.x += s * m.reach * 0.55; tip.z += c * m.reach * 0.55; fx.slash(tip, yaw, { kind: 'thrust', color: W.color, radius: m.reach * 0.62, gain: 2, life: 0.24 }); fx.slash(tip, yaw, { kind: 'thrust', color: W.color, radius: m.reach * 0.62, gain: 2, life: 0.24, tilt: 1.57 }); fx.pierce(tip, yaw, { color: W.color, radius: 0.5 + m.weight * 0.35 }); return; }
    fx.slash(chest, yaw, { color: W.color, radius: m.reach, arc: Math.min(2.9, m.arc * 1.15), tilt: (m.tilt || 0) * side, flip: (m.flip ? -1 : 1) * side < 0, gain: 1.2 + m.weight * 0.3, life: 0.2 + m.weight * 0.05 });
  }
  function whipLash(a, b, color, weight) { fx.beam(a, b, { color, width: 0.1 + weight * 0.04, solid: 0.7, sag: 0.9, life: 0.3, gain: 1.1 }); fx.burst('tide', b, { count: 0.5, scale: 0.8 }); }
  return { NEXT, start, swing, hit, assist, moveOf };
}
