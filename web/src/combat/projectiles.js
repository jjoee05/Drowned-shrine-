// Every flying thing, from either side. Enemies should use game.combat.projectiles.fire() too, so parries, mirrors and waves work on them.
import * as THREE from 'three';
export function createProjectiles(game, fx, hooks) {
  const live = [], shields = new Set(), mid = new THREE.Vector3(), prev = new THREE.Vector3(), want = new THREE.Vector3();
  // o: { pos, vel, team ('player'|'enemy'), source, amount, type, knock, radius, life, color, width, burst, target, turn, gravity, onHit(entity), parryable }
  function fire(o) {
    const p = { radius: 0.35, life: 3, amount: 10, type: 'physical', knock: 2, color: 'parry', burst: 'spark', turn: 0, gravity: 0, ...o, pos: o.pos.clone(), vel: o.vel.clone(), seen: new Set(), tick: 0 };
    p.trail = fx.trail(p.pos, { color: p.color, width: p.width ?? 0.16, life: p.tail ?? 0.18, gain: 2 }); live.push(p); return p;
  }
  // Throws something heavy in an arc so that it lands on 'to' after 'time' seconds. blast: { radius, amount, soak, guard, knock }.
  // The Moon Cannon's shell: lob({ from, to, time: 1.1, source, size: 1, blast: { radius: 4, amount: 60, soak: 5 } })
  function lob(o) {
    const T = o.time ?? 1.1, G = o.gravity ?? 16, vel = new THREE.Vector3((o.to.x - o.from.x) / T, (o.to.y - o.from.y) / T + 0.5 * G * T, (o.to.z - o.from.z) / T), size = o.size ?? 1;
    const p = fire({ pos: o.from, vel, team: o.team ?? 'player', source: o.source, amount: 0, gravity: G, life: T + 1.5, radius: 0.3, color: o.color ?? 'safe', width: 0.34 * size, tail: 0.42, parryable: false, shell: true, blast: { radius: 4, amount: 60, knock: 9, ...o.blast }, size, onLand: o.onLand }); fx.muzzle(o.from, vel, size); return p;
  }
  function explode(p) {
    const b = p.blast, at = mid.copy(p.pos); at.y = Math.max(at.y, game.world.heightAt(at.x, at.z)); fx.blast(at, b.radius, p.size);
    for (const e of game.entities.near(at, b.radius, p.team === 'player' ? 'enemy' : 'player')) { const d = Math.hypot(e.pos.x - at.x, e.pos.z - at.z), k = 1 - 0.55 * Math.min(1, d / b.radius); if (p.source?.kind === 'player') hooks.strike(e, p.source, b.amount * k, 'tide', { knock: b.knock * k, weight: 2.4, burst: 'tide', guard: b.guard ?? 30, from: at }); else game.entities.damage(e, { amount: b.amount * k, source: p.source, type: 'tide', knock: b.knock * k, weight: 2.4, parryable: false }); if (b.soak && e.alive && e.team === 'enemy') hooks.status.soak(e, b.soak); if (e.alive && !e.isBoss && p.team === 'player') e.stagger = Math.max(e.stagger || 0, 0.9 * k); }
    for (const q of game.players) { const near = 1 - Math.hypot(q.pos.x - at.x, q.pos.z - at.z) / 34; if (near > 0) { game.cameras.shake(q.index, near * 0.7); game.input.rumble(q.index, near * 0.9, 220); } } p.onLand?.(at); game.events.emit('combat:blast', { x: at.x, z: at.z, radius: b.radius });
  }
  function flip(p, by) { p.team = by.team; p.source = by; p.vel.multiplyScalar(-1.25); p.amount *= 1.5; p.life = Math.max(p.life, 2); p.seen.clear(); p.target = null; hooks.refract(p, by); }
  function end(p, hit) { p.trail.stop(); if (p.blast && hit) { live.splice(live.indexOf(p), 1); explode(p); return; } if (hit) fx.burst(p.burst, p.pos, { color: p.color, dir: want.copy(p.vel).normalize() }); live.splice(live.indexOf(p), 1); }
  function update(dt) {
    for (let i = live.length - 1; i >= 0; i--) {
      const p = live[i]; p.life -= dt; if (p.life <= 0) { end(p); continue; }
      if (p.target?.alive && p.turn) { const sp = p.vel.length(); want.copy(p.target.pos); want.y += p.target.height * 0.55; want.sub(p.pos).setLength(sp); p.vel.lerp(want, 1 - Math.exp(-p.turn * dt)).setLength(sp); }
      p.vel.y -= p.gravity * dt; prev.copy(p.pos); p.pos.addScaledVector(p.vel, dt); p.tick -= dt;
      if (p.tick <= 0) { p.tick = 0.05; fx.burst('aura', p.pos, { color: p.color, scale: p.shell ? 2.4 : 0.8, count: p.shell ? 3 : 1 }); }
      let gone = false; for (const s of shields) { const r = s.block(prev, p.pos, p); if (r === 'reflect') { flip(p, s.owner); break; } if (r === 'stop') { gone = true; break; } }
      if (gone || p.pos.y < game.world.heightAt(p.pos.x, p.pos.z)) { end(p, true); continue; }
      for (const e of game.entities.list) {
        if (p.shell && p.vel.y > 0) break; // a rising shell passes over heads
        if (!e.alive || e.team === p.team || (p.team === 'player' && e.team === 'build') || p.seen.has(e)) continue;
        mid.lerpVectors(prev, p.pos, 0.5); const reach = p.radius + e.radius + p.vel.length() * dt * 0.5;
        if (Math.hypot(e.pos.x - mid.x, e.pos.z - mid.z) > reach || mid.y < e.pos.y - 0.4 || mid.y > e.pos.y + e.height + 0.6) continue;
        if (p.blast) { end(p, true); break; }
        const r = p.team === 'player' && p.source?.kind === 'player' ? hooks.strike(e, p.source, p.amount, p.type, { knock: p.knock, weight: p.weight ?? 1.1, burst: p.burst, guard: p.guard, from: p.pos, arrow: true }) : game.entities.damage(e, { amount: p.amount, source: p.source, type: p.type, knock: p.knock, parryable: p.parryable ?? true, projectile: p });
        if (r === 'parry') { flip(p, e); break; } if (r === 'miss') continue;
        p.onHit?.(e); p.seen.add(e); if (!p.pierce) { end(p, true); break; }
      }
    }
  }
  return { fire, lob, live, shields, update, clear() { for (const p of [...live]) end(p); shields.clear(); } };
}
