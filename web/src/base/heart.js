// The Heart and what stands around it: the ring that grows back in five stages, the Night Bell, the building rings and the path lanterns.
import * as THREE from 'three';
import { damp, ease, rng } from '../core/art.js';
import { SHRINE, stageOf } from './data.js';
import { arc, block, sweep, taper, spun, sprigs, turned, rock, gem, leaves, move, slab, bake, TAU } from './kit.js';
const P = (kind, geo) => ({ kind, geo }), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(0, 0, 0, 'YXZ'), V = new THREE.Vector3(), S = new THREE.Vector3(), N = new THREE.Vector3(), UP = new THREE.Vector3(0, 1, 0);
const CY = 2.75, R = 2.35; // height of the Heart, size of the ring

function ringModel(st, nights) {
  const k = rng(5), still = [], span = [[0.3, 0.665], [0.25, 0.79], [0.0, 1], [0, 1], [0, 1]][st - 1];
  still.push(P('stone', spun([[2.15, -0.5], [2.18, 0.12], [2.08, 0.2], [1.72, 0.22], [1.7, 0.4], [1.6, 0.48], [1.15, 0.5], [1.1, 0.7], [1.0, 0.78]], 22, 0.05, 3)));
  still.push(P('stone', move(arc(R, 0.52, 0.72, { from: span[0], len: span[1], seg: 46, bevel: 0.09, worn: 0.055, seed: 9 }), 0, CY, 0)));
  // Machine work under the stone: a brass lining, and a seam of light that lengthens with the ring.
  still.push(P('brass', move(arc(R - 0.31, 0.09, 0.42, { from: span[0] + 0.02, len: span[1] >= 1 ? 1 : span[1] - 0.05, seg: 46, bevel: 0.02, worn: 0 }), 0, CY, 0))); for (const z of [0.355, -0.355]) still.push(P('seam', move(arc(R - 0.02, 0.05, 0.035, { from: span[0] + 0.05, len: span[1] >= 1 ? 1 : span[1] - 0.12, seg: 46, bevel: 0.01, worn: 0 }), 0, CY, z)));
  for (let i = 0; i < 10; i++) { const a = span[0] + 0.03 + i / 10 * (span[1] - 0.04), t = a * TAU; if (a > 0.7 && a < 0.8) continue; still.push(P('dark', move(block(0.62, 0.2, 0.82, { bevel: 0.05, seed: i }), Math.cos(t) * R, CY + Math.sin(t) * R - 0.1, 0, 0, 0, t))); }
  if (st < 3) { still.push(P('stone', move(arc(R, 0.5, 0.7, { from: 0.05, len: 0.13, seg: 46, bevel: 0.09, worn: 0.06, seed: 12 }), 1.1, -0.55, 1.35, Math.PI / 2 - 0.12, 0.6)), P('dark', move(rock(0.42, 31, 0.7, 2), 3.2, 0.12, 1.1)), P('dark', move(rock(0.3, 32, 0.7), 2.7, 0.08, 2.1))); }
  // Roots cradle the Heart. Each stage they climb higher and carry more leaf.
  const climb = [0.62, 0.8, 0.95, 1, 1][st - 1]; for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.35, s = Math.sin(a), c = Math.cos(a), h = CY * climb; still.push(P('bark', sweep([[s * 2.5, -0.15, c * 1.9], [s * 1.75, 0.55, c * 1.3], [s * 0.95, 0.98, c * 0.8], [s * 0.85, h * 0.62, c * 0.75], [s * 0.62 + c * 0.25, h * 0.86, c * 0.55 - s * 0.25]], taper(0.17, 0.022, 0.7), { sides: 7, seg: 18, worn: 0.022, seed: i }))); }
  // Two great roots wind up the ring. Where the stone is missing they carry the circle on, so the broken shape is still whole to the eye.
  const wind = (a0, a1, r0, turns, dir, seed, green = 0) => { const line = Array.from({ length: 13 }, (_, i) => { const t = i / 12, a = (a0 + (a1 - a0) * t) * TAU, w = t * turns * TAU, q = R + 0.06 + Math.cos(w) * 0.42 * (1 - t * 0.55); return [Math.cos(a) * q, Math.max(-0.2, CY + Math.sin(a) * q), Math.sin(w) * 0.5 * dir * (1 - t * 0.5)]; }); still.push(P('bark', sweep(line, taper(r0, 0.03, 0.8), { sides: 7, seg: 34, worn: 0.02, seed }))); if (green) still.push(...sprigs(line, green, { seed: seed * 7, from: 0.42, len: 0.55, leaf: 0.15, hang: 0.75, pairs: 4 })); }; wind(-0.17, 0.27, 0.2, 1.6, 1, 7, 15 + st * 2); wind(-0.15, st < 3 ? 0.2 : 0.3, 0.12, 2.1, -1, 9, 7); wind(0.67, 0.36, 0.17, 1.5, 1, 11, 6 + st * 2);
  if (st > 1) for (let i = 0; i < st * 3; i++) { const a = (0.1 + k() * 0.32) * TAU; still.push(P('blossom', move(leaves(7, 0.08, 0.22, 760 + i, -0.2), Math.cos(a) * (R + 0.25), CY + Math.sin(a) * (R + 0.2), 0.42, 0.7))); }
  for (let i = 0; i < Math.min(9, nights); i++) { const a = -0.95 + i * 0.24, x = Math.sin(a) * 1.9, z = Math.cos(a) * 1.9; still.push(P('blossom', move(spun([[0.07, 0], [0.075, 0.05], [0.055, 0.08], [0.05, 0.16 + (i % 3) * 0.06]], 7, 0.004), x, 0.2, z)), P('warm', move(gem(0.13, 0.032, i, 0.35), x, 0.37 + (i % 3) * 0.06, z))); }
  if (st > 3) for (let i = 0; i < 5; i++) { const a = (i + 0.5) / 5 * TAU + 0.31, x = Math.sin(a) * 5.6, z = Math.cos(a) * 5.6; still.push(P('stone', move(block(0.85, 2.9 + (i % 2) * 0.6, 0.5, { taper: 0.62, seed: 80 + i, bevel: 0.08, worn: 0.06, lean: [0.12, 0.1] }), x, -0.2, z, 0, a)), P('seam', move(block(0.05, 1.5, 0.04, { bevel: 0.01, worn: 0 }), x - Math.sin(a) * 0.25, 0.5, z - Math.cos(a) * 0.25, 0, a))); }
  if (st > 4) { for (const s of [-1, 1]) for (let i = 0; i < 4; i++) { const e = [s * (1.2 + i * 0.75), 6.4 + (i % 2) * 0.7, -0.9 + i * 0.6]; still.push(P('bark', sweep([[s * 1.9, 3.7, -0.3], [s * 1.7, 4.9, -0.4], [s * (1.3 + i * 0.4), 5.8, -0.5 + i * 0.3], e], taper(0.15, 0.03), { sides: 6, seg: 10, worn: 0.02 }))); for (let j = 0; j < 4; j++) still.push(P(j % 2 ? 'blossom' : 'golden', move(leaves(46, 0.95, 0.24, 900 + i * 7 + j, 0.4), e[0] + (k() - 0.5) * 1.1, e[1] + (k() - 0.3) * 0.7, e[2] + (k() - 0.5) * 1.1))); } }
  return still;
}
// Worn paving that sinks into the grass around the dais.
function paving(h) { const k = rng(17), out = []; for (let ring = 0; ring < 4; ring++) { const r = 2.7 + ring * 0.86; let a = k(); while (a < TAU + 0.2) { const w = (0.55 + k() * 0.95) / r, gone = 0.1 + ring * 0.2; if (k() > gone) { const m = a + w / 2, q = r + (k() - 0.5) * 0.22, x = Math.sin(m) * q, z = Math.cos(m) * q; out.push(P(k() < 0.3 ? 'slabDark' : 'slab', move(block(w * r * 0.94, 0.34, 0.6 + k() * 0.24, { bevel: 0.06, seed: out.length, worn: 0.085, tw: (k() - 0.5) * 0.2 }), x, h(x, z) - 0.25 - k() * 0.05 - ring * 0.008, z, (k() - 0.5) * 0.12, m + (k() - 0.5) * 0.22, (k() - 0.5) * 0.12))); } a += w + 0.03 + k() * 0.09; } } return out; }
function bellTree() {
  const still = [P('stone', move(rock(0.75, 51, 0.5, 2), -1.5, 0, 0)), P('dark', move(rock(0.5, 52, 0.55, 2), -0.95, 0, 0.55)), P('stone', move(rock(0.42, 53, 0.6), -2.05, 0, 0.5))]; const main = [[-1.65, -0.3, 0], [-1.95, 1.3, 0.05], [-1.6, 2.7, 0.1], [-0.6, 3.55, 0], [0.45, 3.4, 0], [1.2, 3.65, 0.1]];
  still.push(P('bark', sweep(main, taper(0.36, 0.06, 0.8), { sides: 9, seg: 26, worn: 0.045 })), P('bark', sweep([[-1.75, 2.1, 0.05], [-2.5, 2.9, 0.2], [-2.7, 3.7, 0.1]], taper(0.14, 0.03), { sides: 6, seg: 9, worn: 0.02 })), P('bark', sweep([[-1.2, -0.2, 0.5], [-1.45, 0.8, 0.36], [-1.95, 1.7, 0.22], [-1.6, 2.5, -0.2]], taper(0.13, 0.05), { sides: 6, seg: 10, worn: 0.03 })));
  still.push(...sprigs(main, 26, { seed: 61, from: 0.46, len: 0.95, leaf: 0.19, pairs: 6 }), ...sprigs([[-1.75, 2.1, 0.05], [-2.5, 2.9, 0.2], [-2.7, 3.7, 0.1]], 11, { seed: 63, from: 0.45, len: 0.8, leaf: 0.18, pairs: 5 })); still.push(P('brass', move(arc(0.24, 0.07, 0.1, { len: 1, seg: 16, bevel: 0.015, worn: 0 }), 0, 3.36, 0, 0, Math.PI / 2)));
  const r = 0.82, bell = [P('brass', move(turned([[0.001, 0], [r * 0.2, -0.01], [r * 0.48, -r * 0.16], [r * 0.6, -r * 0.6], [r * 0.66, -r * 1.2], [r * 0.84, -r * 1.62], [r * 0.98, -r * 1.78], [r * 0.97, -r * 1.84], [r * 0.86, -r * 1.8], [r * 0.56, -r * 1.2], [r * 0.48, -r * 0.5], [0.001, -r * 0.3]], 28), 0, -0.22, 0)), ...[0.62, 1.06, 1.5].map((y, i) => P('brass', move(arc(r * [0.61, 0.66, 0.8][i], 0.05, 0.06, { len: 1, seg: 30, bevel: 0.012, worn: 0 }), 0, -0.22 - r * y, 0, Math.PI / 2))), P('brass', move(arc(r * 0.705, 0.03, 0.05, { len: 1, seg: 30, bevel: 0.008, worn: 0 }), 0, -0.22 - r * 1.3, 0, Math.PI / 2)), P('brass', move(gem(0.75, 0.13, 3, 0.2), 0, -0.22 - r * 2.05, 0)), P('brass', sweep([[0, 0.08, 0], [0, -0.25, 0]], 0.04, { sides: 6, seg: 2 }))]; return { still, bell };
}

export function createHeart(game, base) {
  let movers = [], group = null, core = null, shell = null, hoops = [], bell = null, ringNodes = [], beatK = 0, swing = 0, swingV = 0, warned = new Set(), stage = 1, hurtK = 0, last = 0; // last: the Heart's strength before the blow now landing
  
  const fx = () => game.combat.fx;
  // Something that moves: an Object3D to steer it by, drawn from the shared batch.
  const mover = (pieces, parent) => { const o = new THREE.Object3D(), b = bake(pieces, { shade: 0 }); o.slot = base.batch.owner(); base.batch.add(b, M.identity(), o.slot); for (const k in b) b[k].dispose(); parent.add(o); movers.push(o); return o; };
  const seat = (x, z, yaw, tilt = true, dy = 0) => { const h = game.world.heightAt, y = h(x, z); if (tilt) { N.set(h(x - 0.6, z) - h(x + 0.6, z), 1.2, h(x, z - 0.6) - h(x, z + 0.6)).normalize(); Q.setFromUnitVectors(UP, N).multiply(new THREE.Quaternion().setFromAxisAngle(UP, yaw)); } else Q.setFromAxisAngle(UP, yaw); return M.compose(V.set(x, y + dy, z), Q, S.setScalar(1)); };
  // Still things go into the shared batch.
  const fix = (pieces, x, y, z, yaw = 0, shade = 0.6) => { const b = bake(pieces, { shade }); base.batch.add(b, M.compose(V.set(x, y, z), Q.setFromAxisAngle(UP, yaw), S.setScalar(1))); for (const k in b) b[k].dispose(); };
  const api = {
    e: null, point: new THREE.Vector3(), get stage() { return stage; }, get bell() { return bell; },
    beat(k) { beatK = Math.max(beatK, k); }, toll(v = 5) { swingV += v; }, warn(paths) { warned = new Set(paths); lampSet(); },
    load(L) {
      group = new THREE.Group(); base.root.add(group); stage = stageOf(game.save.data); const y = game.world.heightAt(L.shrine.x, L.shrine.z), h0 = SHRINE.hp[stage - 1], h = game.world.heightAt;
      const shrine = new THREE.Group(); shrine.position.set(L.shrine.x, y, L.shrine.z); group.add(shrine); fix(ringModel(stage, game.save.data.raidsWon), L.shrine.x, y, L.shrine.z); if (!game.world.groundInfo) fix(paving((x, z) => h(x + L.shrine.x, z + L.shrine.z)), L.shrine.x, 0, L.shrine.z, 0, 0);
      core = mover([P('heart', move(gem(1.0, 0.24, 4, 0.42, 7), 0, -0.5, 0))], shrine); shell = mover([P('ice', move(gem(1.7 + stage * 0.08, 0.46 + stage * 0.02, 4, 0.42, 7), 0, -0.86, 0)), ...Array.from({ length: 2 + stage * 2 }, (_, i) => P('ice', move(gem(0.24 + (i % 3) * 0.07, 0.06, 70 + i), Math.sin(i * 2.4) * (0.72 + (i % 2) * 0.14), (i % 4) * 0.3 - 0.6, Math.cos(i * 2.4) * (0.72 + (i % 2) * 0.14))))], shrine); api.point.set(L.shrine.x, y + CY, L.shrine.z);
      hoops = [0, 1, 2].slice(0, stage < 3 ? 1 : stage < 5 ? 2 : 3).map((i) => { const g = mover([P('brass', arc(1.62 - i * 0.26, 0.075, 0.12, { from: 0.1 + i * 0.3, len: stage < 3 ? 0.3 + stage * 0.14 : 0.86, seg: 40, bevel: 0.018, worn: 0 }))], shrine); g.position.y = CY; return g; });
      api.e = game.entities.add({ team: 'build', kind: 'shrine', name: 'The Heart', hp: h0, maxHp: h0, radius: 1.5, height: 5 }); api.e.pos.set(L.shrine.x, y, L.shrine.z); last = h0; api.e.onHit = (hit) => { const rest = base.ward.absorb(hit.amount); if (rest < hit.amount) api.e.hp = Math.max(0, last - rest); last = api.e.hp; if (rest <= 0) return; hurtK = 1; const k = api.e.hp / api.e.maxHp; fx().burst('spark', api.point, { color: 'safe', count: 1 }); fx().ring(api.e.pos, { color: 'danger', radius: 3.4, life: 0.4 }); game.players.forEach((p) => game.cameras.shake(p.index, 0.12)); game.events.emit('base:heart', { hp: k, hit }); }; api.e.onDeath = () => base.raid.lose();
      game.world.colliders.push({ x: L.shrine.x, z: L.shrine.z, r: 1.75 }); if (stage > 3) for (let i = 0; i < 5; i++) { const a = (i + 0.5) / 5 * TAU + 0.31; game.world.colliders.push({ x: L.shrine.x + Math.sin(a) * 5.6, z: L.shrine.z + Math.cos(a) * 5.6, r: 0.5 }); }
      const bt = bellTree(), by = h(L.bell.x, L.bell.z), bg = new THREE.Group(); bg.position.set(L.bell.x, by, L.bell.z); bg.rotation.y = Math.atan2(L.spawns[0].x + 2 - L.bell.x, L.spawns[0].z - L.bell.z); fix(bt.still, L.bell.x, by, L.bell.z, bg.rotation.y); bell = mover(bt.bell, bg); bell.position.set(0, 3.2, 0); group.add(bg); { const c = Math.cos(bg.rotation.y), s = Math.sin(bg.rotation.y); game.world.colliders.push({ x: L.bell.x - 1.6 * c, z: L.bell.z + 1.6 * s, r: 0.6 }); }
      ringNodes = []; warned.clear(); lampSet();
    },
    unload() { if (group) base.root.remove(group); group = core = shell = bell = null; api.e = null; movers = []; hoops = []; ringNodes = []; warned.clear(); roads = null; },
    update(dt, power) {
      if (!group) return; last = api.e.hp; const t = game.time, hp = api.e.hp / api.e.maxHp; beatK = damp(beatK, 0, 1.6, dt); hurtK = damp(hurtK, 0, 5, dt);
      // Its pulse quickens as it weakens.
      const rate = 1.1 + (1 - hp) * 3.2, pulse = Math.max(0, Math.sin(t * rate * 2)) ** 6 * 0.09, s = 1 + pulse + beatK * 0.7; core.position.set(Math.sin(t * 47) * 0.05 * hurtK, CY + Math.sin(t * 0.8) * 0.09, 0); shell.position.copy(core.position); core.scale.setScalar(s * (0.7 + 0.3 * hp) * (0.35 + 0.65 * power)); core.rotation.y = t * 0.4; shell.rotation.y = -t * 0.17; shell.scale.setScalar(1 + beatK * 0.22 + pulse * 0.4);
      hoops.forEach((g, i) => { if (stage < 3) g.rotation.set(0.25 + Math.sin(t * 0.5) * 0.05, 0.3, 0.4 + Math.sin(t * 0.37) * 0.08); else g.rotation.set(Math.sin(t * 0.23 + i * 2) * 0.7, t * (0.3 + i * 0.12) * (i % 2 ? -1 : 1) + beatK * 2, i * 1.1); });
      swingV += (-swing * 14 - swingV * 0.55) * dt; swing += swingV * dt; bell.rotation.x = Math.max(-0.8, Math.min(0.8, swing)) + Math.sin(t * 0.9) * 0.015;
      const p0 = game.players[0].pos, p1 = game.players[1].pos; for (const r of ringNodes) { const b = base.buildings.at(r.n), near = Math.min(Math.hypot(p0.x - r.n.x, p0.z - r.n.z), Math.hypot(p1.x - r.n.x, p1.z - r.n.z)), want = b ? 0 : near < 2.9 ? 1.08 : near < 9 ? 1 : 0.94, was = r.k ?? want; r.k = damp(was, want, 6, dt); const v = Math.round(r.k * 200); if (v === r.on) continue; r.on = v; if (r.k < 0.02) { base.batch.hide(r.i); continue; } seat(r.n.x, r.n.z, r.turn); M.scale(S.setScalar(r.k)); base.batch.set(r.i, M); }
      for (const o of movers) { o.updateWorldMatrix(true, false); base.batch.set(o.slot, o.matrixWorld); }
    },
  };
  // The lanterns beside each road belong to the world. Each one is matched to the nearest path once.
  let roads = null;
  function road(q) { let best = -1, d = 9; const L = game.world.level; L.raidPaths.forEach((p, k) => { for (let i = 1; i < p.length - 1; i++) { const a = p[i - 1], b = p[i], dx = b.x - a.x, dz = b.z - a.z, t = Math.max(0, Math.min(1, ((q.x - a.x) * dx + (q.z - a.z) * dz) / (dx * dx + dz * dz || 1))), l = Math.hypot(a.x + dx * t - q.x, a.z + dz * t - q.z); if (l < d) { d = l; best = k; } } }); return best; }
  function lampSet() { const W = game.world.lanterns; if (W) { if (!roads || roads.of !== W) { roads = W.map(road); roads.of = W; } W.forEach((q, i) => { const on = warned.has(roads[i]) || (warned.has(3) && Math.hypot(q.x - 33, q.z - 18) < 16); if (on !== !!q.lit7) { q.lit7 = on; q.warn?.(on ? 1 : 0); } }); }  }
  return api;
}
