// Talks to job 4's effects and projectiles when they are there, and stays quiet or uses a small stand-in when they are not.
import * as THREE from 'three';
import { PALETTE } from '../../core/art.js';
export function createLinks(game, marks) {
  const own = [], v = new THREE.Vector3();
  const fx = new Proxy({}, { get: (_, k) => (...a) => game.combat?.fx?.[k]?.(...a) });
  const L = {
    fx, timers: [],
    after(sec, fn) { L.timers.push({ left: sec, fn }); },
    slow(scale, sec) { game.combat?.time?.slow(scale, sec); },
    // Same options as game.combat.projectiles.fire, so parries, mirrors and frozen waves work on every shot.
    shoot(o) {
      const all = { team: 'enemy', color: 'danger', burst: 'ember', type: 'physical', parryable: true, radius: 0.4, life: 5, ...o }; const real = game.combat?.projectiles;
      if (real) { const p = real.fire(all); p.glow = o.glow ?? 0.5; return p; }
      const p = { ...all, pos: o.pos.clone(), vel: o.vel.clone(), glow: o.glow ?? 0.5 }; own.push(p); return p;
    },
    update(dt) {
      for (let i = L.timers.length - 1; i >= 0; i--) { const t = L.timers[i]; t.left -= dt; if (t.left <= 0) { L.timers.splice(i, 1); t.fn(); } }
      for (let i = own.length - 1; i >= 0; i--) {
        const p = own[i]; p.life -= dt; p.vel.y -= (p.gravity || 0) * dt; if (p.target?.alive && p.turn) { const s = p.vel.length(); v.copy(p.target.pos); v.y += 1; v.sub(p.pos).setLength(s); p.vel.lerp(v, 1 - Math.exp(-p.turn * dt)).setLength(s); } p.pos.addScaledVector(p.vel, dt);
        let end = p.life <= 0 || p.pos.y < game.world.heightAt(p.pos.x, p.pos.z);
        for (const e of game.entities.list) { if (end) break; if (!e.alive || e.team === p.team || Math.hypot(e.pos.x - p.pos.x, e.pos.z - p.pos.z) > p.radius + e.radius || Math.abs(e.pos.y + e.height / 2 - p.pos.y) > e.height / 2 + 0.6) continue; const r = game.entities.damage(e, { amount: p.amount, source: p.source, type: p.type, knock: p.knock ?? 2, parryable: true, projectile: p }); if (r === 'parry') { p.team = 'player'; p.source = e; p.vel.multiplyScalar(-1.25); p.life = 2; p.target = null; } else if (r !== 'miss') end = true; }
        if (end) own.splice(i, 1);
      }
      for (const p of own) glow(p); if (game.combat?.projectiles) for (const p of game.combat.projectiles.live) if (p.glow) glow(p);
    },
    clear() { own.length = 0; L.timers.length = 0; },
  };
  const glow = (p) => marks.dot(p.pos, p.glow * 2, p.team === 'enemy' ? PALETTE.danger : PALETTE.safe, 2.4);
  return L;
}
