// What each building does during a night. Numbers come from data.js, so the simulation and the game agree.
import * as THREE from 'three';
import { damp } from '../core/art.js';
import { BUILDINGS } from './data.js';
import { createHounds } from './hounds.js';
const A = new THREE.Vector3(), B = new THREE.Vector3(), D = new THREE.Vector3(), found = []; let stamp = 0;
export function createPowers(game, base) {
  const hounds = createHounds(game, base), shields = new Map(), fx = () => game.combat.fx, status = () => game.combat.status, S = () => game.combat.projectiles?.shields;
  // Raiders in range, nearest first, into one reused list.
  function near(pos, range) { found.length = 0; for (const e of game.enemies.live) { if (!e.alive || e.hidden) continue; const d = Math.hypot(e.pos.x - pos.x, e.pos.z - pos.z) - e.radius; if (d < range) { e.baseD = d; found.push(e); } } return found.sort((p, q) => p.baseD - q.baseD); }
  const wound = (b, e, amount, type) => game.entities.damage(e, { amount: amount * base.relics.mod('defence') * base.homely.powder(), source: b.e, type, knock: 0, parryable: false });
  const chest = (e, v) => v.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z);
  const top = (b, v, k = 0.72) => v.set(b.at.x, b.at.y + BUILDINGS[b.type].height * k + (b.tier - 1) * 0.35, b.at.z);
  const ACT = {
    bolt(b, T) { const F = near(b.at, T.range); if (!F.length) return false; let from = top(b, A), hit = 0; const seen = [...F], mark = ++stamp; for (let i = 0, last = b.at; i <= (T.chain || 0); i++) { let e = null; for (const q of seen) if (q.alive && q.struckBy !== mark && (i === 0 || Math.hypot(q.pos.x - last.x, q.pos.z - last.z) < (status().wet(q) ? 9 : 5))) { e = q; break; } if (!e) break; e.struckBy = mark; chest(e, B); fx().beam(from, B, { color: 'stormbinder', width: T.rate > 2 ? 0.5 : i ? 0.13 : 0.22, jitter: T.rate > 2 ? 0.8 : 0.55, branches: i ? 1 : 3, life: 0.2 }); fx().burst('storm', B, { count: T.rate > 2 ? 2.5 : 0.7 }); if (T.rate > 2) base.buildings.shake(b.at, 0.3); wound(b, e, T.dmg * (i ? 0.6 : 1) * (status().wet(e) ? 1.5 : 1), 'storm'); last = e.pos; from = D.copy(B); hit++; } return hit > 0; },
    frost(b, T) { const F = near(b.at, T.range); if (!F.length) return false; const deep = T.freeze && b.n % T.freeze === 0; fx().ring(b.at, { color: 'tidecaller', radius: T.range, life: 0.75, gain: 0.8 }); top(b, A, 0.55); fx().burst('tide', A, { count: 1.2, scale: 1.2 }); for (const e of [...F]) { status().soak(e, 4); status().slow(e, deep && !e.isBoss && !e.champion ? 0.05 : e.champion ? 0.8 : T.slow, deep ? 1.3 : 2.2); if (deep) fx().burst('glass', chest(e, B), { color: 'moon', count: 0.6 }); wound(b, e, T.dmg, 'tide'); } return true; },
    mirror(b, T) {
      const F = near(b.at, T.range); if (!F.length) return false; const e = F[0]; b.aim = Math.atan2(e.pos.x - b.at.x, e.pos.z - b.at.z) - b.yaw; cast(b, T, e); if (T.split) for (const o of base.buildings.built) if (o !== b && o.type === 'mirror' && o.ready && !o.ruined && o.tier === 3 && o.at.distanceTo(b.at) < 26 && o.cd > 0.3) { o.aim = Math.atan2(e.pos.x - o.at.x, e.pos.z - o.at.z) - o.yaw; o.fire = 1; o.cd = Math.max(o.cd, 0.9); cast(o, T, e, 0.5); } return true;
    },
    ember(b, T) { const F = near(b.at, T.range); if (!F.length || F[0].baseD > T.range * 0.72) return false; b.open = 1; A.copy(b.at).y += 0.4; fx().ring(b.at, { color: 'sun', radius: T.range, life: 0.4, gain: 1.3 }); fx().ring(b.at, { kind: 'scorch', radius: T.range * 0.7, life: 5 }); fx().burst('heavy', A, { scale: 1.4 }); fx().burst('ember', A, { color: 'sun', count: 2.4, scale: 1.5, dir: D.set(0, 2.4, 0) }); fx().light(b.at, { color: 'sun', radius: T.range * 2, life: 0.7 }); base.buildings.shake(b.at, 0.45); for (const e of [...F]) { wound(b, e, T.dmg, 'physical'); if (T.burn && e.alive) burning.push({ e, b, left: 3, tick: 0, dps: T.burn }); } return true; },
    bell(b, T) { const F = near(b.at, T.range); if (!F.length) return false; top(b, A); for (let i = 0; i < 3; i++) fx().ring(b.at, { color: 'moon', radius: T.range * (0.6 + i * 0.2), life: 0.9 + i * 0.25, delay: i * 0.13, gain: 0.8 }); fx().halo(A, { kind: 'shock', color: 'sun', radius: 2.4, life: 0.6 }); for (const e of [...F]) { status().slow(e, e.champion || e.isBoss ? 0.75 : T.slow, T.hold); if (T.stagger && !e.isBoss) e.stagger = Math.max(e.stagger || 0, T.stagger * (e.champion ? 0.5 : 1)); if (T.dmg) wound(b, e, T.dmg, 'physical'); } game.events.emit('base:toll', { pos: b.at, tier: b.tier }); return true; },
    lantern(b, T) {
      let used = false; for (const o of base.buildings.built) if (!o.ruined && o.e && o !== b && o.e.hp < o.e.maxHp && o.at.distanceTo(b.at) < T.range) { o.e.hp = Math.min(o.e.maxHp, o.e.hp + T.heal); used = true; if (b.n % 2) { top(b, A); chest(o.e, B); B.y = o.at.y + 1; fx().beam(A, B, { color: 'safe', width: 0.05, life: 0.35, sag: 0.8 }); } }
      const h = base.heart.e; if (h && h.hp < h.maxHp && h.pos.distanceTo(b.at) < T.range) { h.hp = Math.min(h.maxHp, h.hp + T.heal * 0.25); used = true; }
      for (const p of game.players) { if (p.pos.distanceTo(b.at) > T.range) { p.lit = 0; continue; } if (p.downed) { if (T.revive) { p.lit = (p.lit || 0) + T.rate; fx().burst('heal', p.pos, { count: 0.5 }); if (p.lit >= 4) { p.lit = 0; base.lift(p, 0.4); } } } else if (p.hp < p.maxHp) { p.hp = Math.min(p.maxHp, p.hp + T.heal * 0.6); fx().burst('heal', A.copy(p.pos).setY(p.pos.y + 0.6), { count: 0.2 }); used = true; } } return used;
    },
  };
  function cast(b, T, e, k = 1) { top(b, A, 0.8); D.set(e.pos.x - A.x, e.pos.y + e.height * 0.5 - A.y, e.pos.z - A.z).setLength(T.range + 1); B.copy(A).add(D); fx().beam(A, B, { color: 'glasswright', width: 0.16 + b.tier * 0.05, jitter: 0, life: 0.3 }); fx().burst('glass', A, { count: 0.4 }); let left = T.pierce; const l2 = D.lengthSq(); for (const q of [...game.enemies.live]) { if (!q.alive || !left) continue; const t = Math.max(0, Math.min(1, ((q.pos.x - A.x) * D.x + (q.pos.z - A.z) * D.z) / l2)), d = Math.hypot(A.x + D.x * t - q.pos.x, A.z + D.z * t - q.pos.z); if (d > q.radius + 0.7) continue; left--; chest(q, V3); fx().burst('glass', V3, { count: 0.4 }); wound(b, q, T.dmg * k, 'glass'); } }
  const V3 = new THREE.Vector3(), burning = [];
  return {
    hounds,
    // Mirror Totems turn projectiles back. The reflected shot counts as the players'.
    gained(b) { if (b.type === 'mirror') { const owner = { team: 'player', pos: b.at, kind: 'mirror' }, r = () => 1.6 + b.tier * 0.5, sh = { owner, block: (prev, pos, p) => { if (p.team !== 'enemy' || !b.ready || b.ruined || base.power < 0.5) return; if (Math.hypot(pos.x - b.at.x, pos.z - b.at.z) > r() || pos.y > b.at.y + 5) return; b.fire = 1; fx().burst('glass', pos, { count: 0.8 }); fx().burst('parry', pos, { count: 0.3 }); return 'reflect'; } }; shields.set(b, sh); S()?.add(sh); } },
    lost(b) { if (shields.has(b)) { S()?.delete(shields.get(b)); shields.delete(b); } hounds.drop(b); },
    update(dt, power) {
      for (let i = burning.length - 1; i >= 0; i--) { const f = burning[i]; f.left -= dt; f.tick -= dt; if (f.left <= 0 || !f.e.alive) { burning.splice(i, 1); continue; } if (f.tick <= 0) { f.tick = 0.5; chest(f.e, A); fx().burst('ember', A, { color: 'sun', count: 0.25 }); wound(f.b, f.e, f.dps * 0.5, 'physical'); } }
      for (const b of base.buildings.built) {
        if (b.ruined || !b.ready) continue; const T = base.buildings.tierOf(b); if (T.gate) { let near = false; for (const p of game.players) if (Math.hypot(p.pos.x - b.at.x, p.pos.z - b.at.z) < 3.4) near = true; for (const e of game.enemies.live) if (e.alive && Math.hypot(e.pos.x - b.at.x, e.pos.z - b.at.z) < 5) near = false; b.open = damp(b.open, near ? 1 : 0, near ? 5 : 9, dt); } else b.open *= Math.exp(-(b.open > 0.02 ? 0.55 : 9) * dt); if (T.regen && base.raid.active) b.e.hp = Math.min(b.e.maxHp, b.e.hp + T.regen * dt);
        if (b.type === 'kennel') continue; const f = ACT[b.type]; if (!f || power < 0.5) continue; b.cd -= dt; if (b.cd > 0 || (!base.raid.active && b.type !== 'lantern')) continue; b.n++; if (f(b, T)) { b.fire = 1; b.cd = T.rate; } else b.cd = b.type === 'lantern' ? 1 : 0.2;
      }
      hounds.update(dt, power);
    },
    unload() { shields.clear(); burning.length = 0; hounds.unload(); },
  };
}
