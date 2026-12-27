// Every flying thing, from either side. Enemies should use game.combat.projectiles.fire() too, so parries, mirrors and waves work on them.
import * as THREE from 'three';
export function createProjectiles(game, fx) {
  const live = [], shields = new Set(), mid = new THREE.Vector3(), prev = new THREE.Vector3(), want = new THREE.Vector3();
  // o: { pos, vel, team ('player'|'enemy'), source, amount, type, knock, radius, life, color, width, burst, target, turn, gravity, onHit(entity), parryable }
  function fire(o) {
    const p = { radius: 0.35, life: 3, amount: 10, type: 'physical', knock: 2, color: 0xffffff, burst: 'spark', turn: 0, gravity: 0, ...o, pos: o.pos.clone(), vel: o.vel.clone(), seen: new Set(), tick: 0 };
    p.trail = fx.trail(p.pos, { color: p.color, width: p.width ?? 0.16, life: p.tail ?? 0.18, gain: 2 }); live.push(p); return p;
  }
  function flip(p, by) { p.team = by.team; p.source = by; p.vel.multiplyScalar(-1.25); p.amount *= 1.5; p.life = Math.max(p.life, 2); p.seen.clear(); p.target = null; }
  function end(p, hit) { p.trail.stop(); if (hit) fx.burst(p.burst, p.pos, { color: p.color, dir: want.copy(p.vel).normalize() }); live.splice(live.indexOf(p), 1); }
  function update(dt) {
    for (let i = live.length - 1; i >= 0; i--) {
      const p = live[i]; p.life -= dt; if (p.life <= 0) { end(p); continue; }
      if (p.target?.alive && p.turn) { const sp = p.vel.length(); want.copy(p.target.pos); want.y += p.target.height * 0.55; want.sub(p.pos).setLength(sp); p.vel.lerp(want, 1 - Math.exp(-p.turn * dt)).setLength(sp); }
      p.vel.y -= p.gravity * dt; prev.copy(p.pos); p.pos.addScaledVector(p.vel, dt); p.tick -= dt;
      if (p.tick <= 0) { p.tick = 0.05; fx.burst('aura', p.pos, { color: p.color, scale: 0.8 }); }
      let gone = false; for (const s of shields) { const r = s.block(prev, p.pos, p); if (r === 'reflect') { flip(p, s.owner); break; } if (r === 'stop') { gone = true; break; } }
      if (gone || p.pos.y < game.world.heightAt(p.pos.x, p.pos.z)) { end(p, true); continue; }
      for (const e of game.entities.list) {
        if (!e.alive || e.team === p.team || (p.team === 'player' && e.team === 'build') || p.seen.has(e)) continue;
        mid.lerpVectors(prev, p.pos, 0.5); const reach = p.radius + e.radius + p.vel.length() * dt * 0.5;
        if (Math.hypot(e.pos.x - mid.x, e.pos.z - mid.z) > reach || mid.y < e.pos.y - 0.4 || mid.y > e.pos.y + e.height + 0.6) continue;
        const r = game.entities.damage(e, { amount: p.amount, source: p.source, type: p.type, knock: p.knock, parryable: p.parryable ?? true, projectile: p });
        if (r === 'parry') { flip(p, e); break; } if (r === 'miss') continue;
        p.onHit?.(e); p.seen.add(e); if (!p.pierce) { end(p, true); break; }
      }
    }
  }
  return { fire, live, shields, update, clear() { for (const p of [...live]) end(p); shields.clear(); } };
}
