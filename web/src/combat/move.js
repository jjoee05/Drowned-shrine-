// Walking, jumping, dodging and standing on things. Feel comes from the numbers at the top.
import { clamp, turn } from './util.js';
const RUN = 6.5, ACCEL = 62, BRAKE = 48, AIR = 20, TURN = 15, JUMP = 8.6, UP = 21, DOWN = 32, COYOTE = 0.12, BUFFER = 0.15;
const MAKERS = ['puzzles', 'enemies', 'base']; // modules that can offer a floor
export const DODGE = { time: 0.44, safe: 0.3, speed: 15.5, cost: 24 };
export function createMove(game, fx, floors) {
  // The highest thing the player could be standing on: land, puzzle platforms, or a frozen wave.
  function floorAt(p) { const y = p.pos.y; let g = game.world.heightAt(p.pos.x, p.pos.z); for (let i = 0; i < 3; i++) { const f = game[MAKERS[i]]?.floorAt?.(p.pos.x, p.pos.z); if (f != null && f > g && y >= f - 0.6) g = f; } for (const w of floors) { const h = w.floor(p.pos.x, p.pos.z); if (h != null && h > g && y >= h - 0.6) g = h; } return g; }
  // Stick direction in world space, following the camera. Written into p.wish.
  function read(p, inp) { const yaw = game.cameras.rigs[p.index].yaw, x = -Math.sin(yaw), z = -Math.cos(yaw), w = p.wish; w.x = x * inp.move.y - z * inp.move.x; w.z = z * inp.move.y + x * inp.move.x; w.len = Math.min(1, Math.hypot(w.x, w.z)); w.yaw = Math.atan2(w.x, w.z); }
  // control 0..1: how much say the stick has right now.
  function steer(p, dt, control = 1, top = RUN) {
    top *= 1 - 0.09 * (1 - Math.cos(p.wish.yaw - game.cameras.rigs[p.index].yaw - Math.PI)); // sideways a little slower, backwards 18% slower
    const w = p.wish, tx = w.x * top, tz = w.z * top, dx = tx - p.vel.x, dz = tz - p.vel.z, d = Math.hypot(dx, dz); if (control > 0) p.yaw = turn(p.yaw, game.cameras.rigs[p.index].yaw + Math.PI, TURN * control * dt); // the character always faces the way its camera faces
    const rate = (p.grounded ? (w.len > 0.1 ? ACCEL : BRAKE) : AIR) * control * dt; if (d > 1e-4) { const k = Math.min(1, rate / d); p.vel.x += dx * k; p.vel.z += dz * k; }
  }
  function brake(p, dt, rate = BRAKE) { const v = Math.hypot(p.vel.x, p.vel.z); if (v > 0) { const k = Math.max(0, v - rate * dt) / v; p.vel.x *= k; p.vel.z *= k; } }
  function jump(p, inp, dt, allowed) {
    p.air = p.grounded ? 0 : p.air + dt; p.wantJump = inp.jump.pressed ? BUFFER : Math.max(0, p.wantJump - dt);
    if (allowed && p.wantJump > 0 && p.air < COYOTE && p.vel.y <= 0.1) { p.wantJump = 0; p.air = 1; p.vel.y = JUMP; p.grounded = false; p.jumping = true; fx.burst('dust', p.pos, { count: 0.7 }); return true; }
    if (p.jumping && !inp.jump.down && p.vel.y > 3.5) { p.vel.y = 3.5; p.jumping = false; } // a tap is a hop, a hold is a leap
    return false;
  }
  function dodge(p) { if (p.wish.len > 0.1) p.yaw = p.wish.yaw; p.stamina -= DODGE.cost; p.invuln = Math.max(p.invuln, DODGE.safe); p.parrying = 0; p.dodgeYaw = p.yaw; fx.burst('dust', p.pos, { count: 1.2 }); }
  function dodging(p) { const t = clamp(p.stateTime / DODGE.time, 0, 1), s = DODGE.speed * (1 - t) ** 1.4; p.vel.x = Math.sin(p.dodgeYaw) * s; p.vel.z = Math.cos(p.dodgeYaw) * s; }
  // Applies velocity, gravity, walls and ground. Returns landing speed, or 0.
  function settle(p, dt) {
    p.vel.y -= (p.vel.y > 0 ? UP : DOWN) * dt; if (p.vel.y < -30) p.vel.y = -30;
    p.pos.x += p.vel.x * dt; p.pos.y += p.vel.y * dt; p.pos.z += p.vel.z * dt; game.world.collide(p.pos, p.radius); for (const w of floors) w.push?.(p);
    const g = floorAt(p); let hard = 0;
    if (p.pos.y <= g || (p.grounded && p.vel.y <= 0 && p.pos.y < g + 0.45)) { if (!p.grounded) { hard = -p.vel.y; if (hard > 5) fx.burst('dust', p.pos, { count: hard / 9 }); } p.pos.y = g; p.vel.y = 0; p.grounded = true; p.jumping = false; } else p.grounded = false;
    return hard;
  }
  return { RUN, floorAt, read, steer, brake, jump, dodge, dodging, settle };
}
