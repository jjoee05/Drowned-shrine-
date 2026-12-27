// How a body takes a blow. Three things every enemy shares:
//   take()  twists it away from the hit on springs, head whipping after, with a short freeze on contact
//   fling() a heavy blow lifts it off its feet. It lands, lies there, and gets up, unless it is dead
//   step()  runs both each frame, on top of whatever pose is playing
import { ease } from '../../core/art.js';
const BODY = [['hips', 0.35], ['hip', 0.3], ['chest', 0.75], ['body', 0.8]], HEAD = ['neck', 'head'], K = 170, D = 13;
const clamp = (v, m) => Math.max(-m, Math.min(m, v));
// Where the blow came from, in the enemy's own frame: z -1 is a hit to the face, 1 a hit to the back.
export function direction(e, h) { const s = h.source?.pos, i = e.jolt; let x = e.pos.x - (s?.x ?? e.pos.x - Math.sin(e.yaw)), z = e.pos.z - (s?.z ?? e.pos.z - Math.cos(e.yaw)); const d = Math.hypot(x, z) || 1; x /= d; z /= d; const c = Math.cos(e.yaw), n = Math.sin(e.yaw); i.wx = x; i.wz = z; i.lz = x * n + z * c; i.lx = x * c - z * n; }
export const jolt = () => ({ x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, lx: 0, lz: -1, wx: 0, wz: 1, side: 1, still: 0, bones: null });
export function take(e, h, give = 1) {
  const i = e.jolt, w = Math.min(3, h.weight ?? 1), v = (4.6 + w * 2.7) * give; i.side = -i.side; i.vx = clamp(i.vx + i.lz * v, 17); i.vz = clamp(i.vz - i.lx * v, 14); i.vy = clamp(i.vy + i.side * v * 0.85, 14); i.still = Math.max(i.still, Math.min(0.11, 0.025 + w * 0.026));
}
export function fling(e, h, dead) {
  if (e.flung) { e.flung.dead ||= dead; if (dead && e.flung.up) { e.flung.up = 0; e.flung.t = Math.min(e.flung.t, 0.5); } return; }
  const w = Math.min(3, h?.weight ?? 1), i = e.jolt; e.flung = { t: 0, y: 0, v: dead ? 1.6 + w * 0.7 : 2 + w * 0.6, dead: !!dead, landed: 0, tip: 0, up: 0, front: i.lz > 0.35 ? 1 : -1, side: i.lx >= 0 ? -1 : 1 }; const k = dead ? 2.6 + w * 1.5 : 4 + w * 1.3; e.kx = i.wx * k; e.kz = i.wz * k;
}
// Runs for every enemy every frame, so it makes no memory: no lists, no joined names.
export function springs(i, dt) {
  const q = Math.min(dt, 0.05) / 2; let x = i.x, y = i.y, z = i.z, vx = i.vx, vy = i.vy, vz = i.vz; if (x * x + y * y + z * z + vx * vx + vy * vy + vz * vz < 1e-9) return;
  for (let n = 0; n < 2; n++) { vx += (-x * K - vx * D) * q; x += vx * q; vy += (-y * K - vy * D) * q; y += vy * q; vz += (-z * K - vz * D) * q; z += vz * q; }
  i.x = x; i.y = y; i.z = z; i.vx = vx; i.vy = vy; i.vz = vz;
}
// Returns true while the body is not its own: frozen, in the air or on the ground.
export function step(e, dt, kit) {
  const i = e.jolt, A = e.anim; if (!i.bones) { const own = BODY.filter(([b]) => A.has(b)); i.bones = { body: own.map((q) => q[0]), give: own.map((q) => q[1]), head: HEAD.filter((b) => A.has(b)) }; }
  springs(i, dt);
  const L = i.bones; for (let n = 0; n < L.body.length; n++) { const m = L.give[n]; A.add(L.body[n], i.x * m, i.y * m, i.z * m); } for (let n = 0; n < L.head.length; n++) A.add(L.head[n], i.x * 0.45 - i.vx * 0.022, i.y * 0.4 - i.vy * 0.02, i.z * 0.4 - i.vz * 0.02);
  const f = e.flung; if (!f) return false; const T = e.def.topple; f.t += dt; f.v -= 15 * dt; f.y += f.v * dt;
  if (f.y <= 0) { f.y = 0; if (f.v < -0.5) { const hard = -f.v; if (!f.landed) { f.landed = f.t; kit.fx.burst('dust', e.pos, { scale: 0.8 + e.radius, count: 0.7 + hard * 0.12 }); kit.game.events.emit('enemies:land', { enemy: e, hard }); for (const p of kit.game.players) if (Math.hypot(p.pos.x - e.pos.x, p.pos.z - e.pos.z) < 5) kit.game.cameras.shake(p.index, 0.05 + e.radius * 0.1); } f.v = hard > 2.4 ? hard * 0.24 : 0; } else f.v = 0; }
  if (f.landed && !f.dead && f.t > f.landed + 0.75 && !f.up) { f.up = f.t; A.to(e.def.poses.crouch || e.def.poses.bow || e.def.poses.coil || null, 0.3); }
  f.tip = f.up ? 1 - ease.inOut(Math.min(1, (f.t - f.up) / 0.5)) : ease.out(Math.min(1, f.t / 0.36)); const sink = f.tip * (e.def.thick ?? 0.17); A.off[1] += f.y / (e.mesh.scale.y || 1) + sink;
  if (T === 'side') A.add('root', 0, 0, f.side * 1.42 * f.tip); else if (T) A.add('root', f.front * 1.4 * f.tip, 0, f.side * 0.12 * f.tip);
  if (f.up && f.t > f.up + 0.5) { e.flung = null; A.to(null, 0.3); return false; } return true;
}
