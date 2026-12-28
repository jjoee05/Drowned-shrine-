// Holding block. No timing to learn: face it, hold the button, and most of the hit stops there. It eats stamina the whole time it is up, more with every hit, and an empty bar breaks it open and keeps it down for a while.
import * as THREE from 'three';
import { wrap, yawTo } from './util.js';
export const BLOCK = { keep: 0.2, heavyKeep: 0.45, arc: 1.75, cost: 0.95, min: 18, raise: 7, drain: 23, rest: 0.7, wait: 0.35, broken: 3, walk: 0.42, reel: 0.85 }; // keep: share of the damage that still gets through. heavyKeep: from ember marks and charges, which always break the guard: dodge those. drain: stamina a second while held (a full bar lasts about 4 s). rest: how long stamina stays still after lowering it. wait, broken: seconds before it can go up again
const STYLE = { stormbinder: 'light', bonesinger: 'shadow', glasswright: 'glass', tidecaller: 'water' };
export function createBlock(S) {
  const { game, fx } = S, wards = [null, null], at = [new THREE.Vector3(), new THREE.Vector3()], V = new THREE.Vector3(), F = new THREE.Vector3();
  const place = (p) => at[p.index].set(p.pos.x + Math.sin(p.yaw) * 0.42, p.pos.y + 1.12, p.pos.z + Math.cos(p.yaw) * 0.42);
  function lower(p) { if (!p.blocking) return; p.blocking = false; p.guardRest = BLOCK.rest; p.guardWait = Math.max(p.guardWait || 0, BLOCK.wait); wards[p.index]?.end(0.14); wards[p.index] = null; }
  function crack(p, hit) { lower(p); p.guardWait = BLOCK.broken; p.reel = hit ? BLOCK.reel : BLOCK.reel * 0.6; V.copy(at[p.index]); F.set(Math.sin(p.yaw), 0.35, Math.cos(p.yaw)); fx.shape('dome', V, { style: STYLE[p.classId], color: p.classId, radius: 1.55, height: 0.9, pitch: Math.PI / 2, yaw: p.yaw, life: 0.35, from: 0.62, clear: 0.8 }); fx.burst('glass', V, { color: p.classId, dir: F, count: 1.3, scale: 0.9 }); fx.burst('crush', V, { color: p.classId, dir: F, count: 0.6, scale: 0.8 }); fx.flash(V, { color: p.classId, power: 34, range: 7, life: 0.3, up: 0 }); game.events.emit('block:break', { target: p, hit }); }
  return {
    ready: (p) => !(p.guardWait > 0) && p.stamina > BLOCK.min,
    tick(p, dt) { if (p.guardWait > 0) p.guardWait -= dt; if (p.guardRest > 0) p.guardRest -= dt; },
    raise(p) { p.blocking = true; p.reel = 0; p.stamina -= BLOCK.raise; wards[p.index]?.end(0.05); wards[p.index] = fx.shape('dome', place(p), { style: STYLE[p.classId], color: p.classId, radius: 1.02, height: 0.5, pitch: Math.PI / 2, yaw: p.yaw, life: 1, from: 0.7, spin: 1.1, clear: 1, follow: at[p.index] }); fx.gather(p, p.classId, 6, 0.12, 0.2); },
    lower,
    // Every frame while held: the ward stays in front of you, and gutters like a candle when it is nearly spent. False when it has just given out.
    hold(p, dt) {
      if (!p.blocking) return true; p.stamina = Math.max(0, p.stamina - BLOCK.drain / p.mod('parry') * dt); place(p); const low = Math.max(0, 1 - p.stamina / 35);
      wards[p.index]?.pin(0.2 + Math.sin(game.time * (3 + low * 26)) * (0.02 + low * 0.1) + low * 0.16, p.yaw); if (p.stamina > 0) return true; crack(p, null); return false;
    },
    // Called before damage is dealt. Returns the softened hit, or null when the block does not count.
    take(p, hit) {
      if (!p.blocking || p.downed || p.invuln > 0) return null; const from = hit.source?.pos || hit.projectile?.pos; if (from && Math.abs(wrap(yawTo(p.pos, from) - p.yaw)) > BLOCK.arc) return null;
      const big = hit.parryable === false && !hit.projectile, cost = Math.max(6, hit.amount * BLOCK.cost * (big ? 1.3 : 1) / p.mod('parry')), held = !big && p.stamina >= cost; p.stamina = Math.max(0, p.stamina - cost);
      place(p); V.copy(at[p.index]); V.x += Math.sin(p.yaw) * 0.45; V.z += Math.cos(p.yaw) * 0.45; game.cameras.shake(p.index, held ? 0.22 : 0.6); game.input.rumble(p.index, held ? 0.55 : 1, held ? 90 : 260); fx.flash(V, { color: p.classId, power: held ? 26 : 50, range: 7, life: 0.25, up: 0 });
      if (held) { fx.burst('spark', V, { count: 0.9 }); fx.shape('dome', at[p.index], { style: 'glass', color: p.classId, radius: 1.35, height: 0.6, pitch: Math.PI / 2, yaw: p.yaw, life: 0.3, from: 0.6, gain: 1.3, clear: 0.6 }); p.freeze = Math.max(p.freeze, 0.045); game.events.emit('block', { target: p, hit, cost }); }
      else crack(p, hit);
      return { ...hit, amount: hit.amount * (big ? BLOCK.heavyKeep : BLOCK.keep) * (held ? 1 : 1.6), knock: (hit.knock || 0) * 0.35, parryable: false, blocked: held };
    },
    clear() { for (const p of game.players) { lower(p); p.guardWait = p.guardRest = 0; } },
  };
}
