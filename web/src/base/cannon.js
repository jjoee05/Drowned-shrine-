// The Moon Cannon: fires by itself at the thickest crowd, or by hand when a player climbs on. Also the shells, from any cannon.
import * as THREE from 'three';
import { damp, PALETTE, GLOW } from '../core/art.js';
import { BUILDINGS } from './data.js';
import { BARREL } from './models.js';
import { bake, gem } from './kit.js';
const G = 15, MAX_SHELLS = 12, MANNED = { rate: 0.5, dmg: 1.95 }, UP = new THREE.Vector3(0, 1, 0), A = new THREE.Vector3(), B = new THREE.Vector3(), C = new THREE.Vector3(), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), S = new THREE.Vector3(), SEG = 36, BUTTONS = ['jump', 'dodge', 'attack', 'heavy', 'interact', 'parry', 'spell1', 'spell2', 'ultimate', 'build', 'prev', 'next'];
export function createCannons(game, base) {
  const shells = [], crews = [null, null], raw = [0, 1].map(() => ({ x: 0, y: 0, lx: 0, ly: 0, fire: false, off: false })), marks = [null, null], fx = () => game.combat.fx, T = (b) => base.buildings.tierOf(b); let slots = [];
  const top = (x, z) => Math.max(game.world.heightAt(x, z), game.world.waterLevel ?? -99); // shells burst on water, not on the lake bed
  // While someone is on a cannon, their buttons belong to it. This sits right behind the real input, so combat never sees them.
  // `held` is our own memory of each button: only a fresh press counts, and whatever was down when climbing on or off is ignored until it is let go.
  const held = [new Set(), new Set()], mute = [new Set(), new Set()], update0 = game.input.update;
  game.input.update = (...a) => { update0(...a); for (let i = 0; i < 2; i++) { const c = crews[i], p = game.input.players[i], r = raw[i], H = held[i], Q0 = mute[i]; if (!c && !Q0.size) continue; if (c) { r.x = p.move.x; r.y = p.move.y; r.lx = p.look.x; r.ly = p.look.y; p.move.x = p.move.y = p.look.x = p.look.y = 0; }
    for (const b of BUTTONS) { const down = p[b].down, fresh = down && !H.has(b); if (down) H.add(b); else { H.delete(b); Q0.delete(b); } if (c && fresh && !Q0.has(b)) { if (b === 'heavy' || b === 'attack') r.fire = true; else if (b === 'dodge' || b === 'jump' || b === 'interact') r.off = true; } if (c || Q0.has(b)) p[b].down = p[b].pressed = p[b].released = false; } } };
  const hush = (i) => { for (const b of BUTTONS) { held[i].add(b); mute[i].add(b); } };

  const length = (b) => BARREL.len[b.tier === 3 && b.form === 'b' ? 'b' : b.tier];
  function muzzle(b, out) { const y = b.yaw + b.aimNow, c = Math.cos(b.pitch), L = length(b) - b.kick * 0.55; return out.set(b.at.x + Math.sin(y) * c * L, b.at.y + BARREL.y + Math.sin(b.pitch) * L, b.at.z + Math.cos(y) * c * L); }
  const flight = (d) => 0.62 + d / 25;
  // The tilt that sends a shell from the muzzle to a point d metres away. High enough to pass over allies and rises in the ground.
  const tilt = (d, dy) => { const t = flight(d); return Math.atan2((dy + 0.5 * G * t * t) / t, d / t); };
  function clear(b, x, z) { const d = Math.hypot(x - b.at.x, z - b.at.z), t = flight(d), y0 = b.at.y + BARREL.y + 1, y1 = top(x, z), vy = (y1 - y0 + 0.5 * G * t * t) / t; for (let i = 1; i < 8; i++) { const k = i / 8, s = k * t; if (y0 + vy * s - 0.5 * G * s * s < top(b.at.x + (x - b.at.x) * k, b.at.z + (z - b.at.z) * k) + 0.3) return false; } return true; }
  function shoot(b, x, z, manned) {
    const S0 = T(b), n = S0.shells; muzzle(b, A); const yaw = b.yaw + b.aimNow;
    for (let i = 0; i < n; i++) { if (shells.length >= MAX_SHELLS) break; const a = n > 1 ? i / n * 6.283 + yaw : 0, r = n > 1 ? S0.blast * 0.72 : 0, tx = x + Math.sin(a) * r, tz = z + Math.cos(a) * r, t = flight(Math.hypot(tx - A.x, tz - A.z)) + i * 0.11, y1 = top(tx, tz); const s = { b, pos: A.clone(), vx: (tx - A.x) / t, vz: (tz - A.z) / t, vy: (y1 - A.y + 0.5 * G * t * t) / t, left: t, x: tx, y: y1, z: tz, tick: 0, slot: slots.find((q) => !shells.some((o) => o.slot === q)), size: b.form === 'b' && b.tier === 3 ? 1.7 : n > 1 ? 0.8 : 1.1, S: S0, amount: S0.dmg * (manned ? MANNED.dmg : 1), by: manned || null }; s.trail = fx().trail(s.pos, { color: 'safe', width: 0.34 * s.size, life: 0.55, gain: 1.6 }); shells.push(s); fx().ring({ x: tx, y: y1, z: tz }, { kind: 'glyph', color: 'safe', radius: S0.blast * 0.8, life: t, gain: 0.7 }); }
    b.kickV = 9; b.fire = 1; b.push.x -= Math.sin(yaw) * 1.5; b.push.z -= Math.cos(yaw) * 1.5; C.set(Math.sin(yaw) * Math.cos(b.pitch), Math.sin(b.pitch), Math.cos(yaw) * Math.cos(b.pitch)); if (fx().muzzle) fx().muzzle(A, C.multiplyScalar(18), b.form === 'b' ? 1.5 : 1.1); else fx().burst('heavy', A, { color: 'safe', dir: C, scale: 1.2 }); if (manned) manned.recoil = 1; fx().burst('dust', B.copy(b.at).setY(b.at.y + 0.4), { count: 2.2, spread: 1.3 }); fx().pierce(A, yaw, { color: 'safe', radius: 1.7, life: 0.3 }); fx().light(b.at, { color: 'safe', radius: 9, life: 0.5 }); base.buildings.shake(b.at, manned ? 0.7 : 0.4); game.events.emit('base:cannon:fire', { pos: A.clone(), building: b, manned: !!manned });
  }
  function land(s) {
    s.trail.stop(); base.batch.hide(s.slot); A.set(s.x, s.y + 0.3, s.z); const S0 = s.S, R = S0.blast, src = { ...SRC, pos: A.clone(), player: s.by, building: s.b };
    if (fx().blast) fx().blast(A, R, s.size); fx().burst('tide', A, { count: fx().blast ? 1.4 : 3.2, scale: 1.9 * s.size, color: 'safe', spread: R * 0.3 }); fx().burst('heavy', A, { color: 'safe', count: 1.4, scale: 1.3 * s.size }); fx().burst('dust', A, { count: 2.4, scale: 1.5, spread: R * 0.5 }); fx().ring(A, { color: 'safe', radius: R * 1.35, life: 0.5, gain: 1.4 }); fx().ring(A, { color: 'foam', radius: R * 1.9, life: 0.9, gain: 0.5, delay: 0.06 }); fx().ring(A, { kind: 'scorch', radius: R * 0.75, life: 4 }); fx().light(A, { color: 'safe', radius: R * 3, life: 0.6 }); game.render.ripple?.(s.x, s.z, 1.4);
    // A wall of water thrown straight up, thinning into spray.
    for (let i = 0; i < 7; i++) { const a = i / 7 * 6.283, r = i ? R * 0.42 : 0, h = (i ? 3.1 : 5.6) * (0.7 + s.size * 0.35); B.set(s.x + Math.sin(a) * r, s.y, s.z + Math.cos(a) * r); C.set(B.x + Math.sin(a) * 1.3, B.y + h, B.z + Math.cos(a) * 1.3); fx().beam(B, C, { color: i ? 'foam' : 'safe', width: i ? 0.42 : 0.9 * s.size, life: i ? 0.42 : 0.26, solid: i ? 0.7 : 0, gain: 1.2 }); }
    game.players.forEach((p) => { const d = Math.hypot(p.pos.x - s.x, p.pos.z - s.z), k = Math.max(0, 1 - d / 26); if (k) { game.cameras.shake(p.index, 0.75 * k); game.input.rumble(p.index, 0.9 * k, 180); } }); let hit = 0;
    for (const e of [...game.enemies.live]) { if (!e.alive) continue; const d = Math.hypot(e.pos.x - s.x, e.pos.z - s.z) - e.radius; if (d > R) continue; hit++; const k = 1 - 0.45 * Math.max(0, d) / R; if (S0.soak) game.combat.status.soak(e, 5); if (!e.isBoss) e.stagger = Math.max(e.stagger || 0, e.champion ? 0.35 : 0.8); game.entities.damage(e, { amount: s.amount * k * (S0.pierce && (e.champion || e.elite || e.kind === 'siege') ? S0.pierce : 1) * base.relics.mod('defence'), source: src, type: 'tide', knock: 7 * k, weight: 2.6, parryable: false }); }
    game.events.emit('base:cannon:hit', { pos: A.clone(), hits: hit, building: s.b });
  }
  const SRC = { team: 'player', kind: 'cannon' };
  // The spot where one shell would touch most raiders, led by how fast they are walking.
  function crowd(b, S0) { let best = null, top = 0; for (const e of game.enemies.live) { if (!e.alive) continue; const d = Math.hypot(e.pos.x - b.at.x, e.pos.z - b.at.z); if (d < BUILDINGS.cannon.near || d > S0.range) continue; let v = e.champion ? 4 : e.maxHp > 300 ? 3 : 1; for (const o of game.enemies.live) if (o !== e && o.alive && Math.hypot(o.pos.x - e.pos.x, o.pos.z - e.pos.z) < S0.blast) v += 1; if (v > top) { top = v; best = e; } } return best; }
  function lead(e, b, out) { const t = flight(Math.hypot(e.pos.x - b.at.x, e.pos.z - b.at.z)), v = e.walk || out; out.set(e.pos.x + (e.walk ? v.x : 0) * t, 0, e.pos.z + (e.walk ? v.z : 0) * t); const d = Math.hypot(out.x - b.at.x, out.z - b.at.z); return d > BUILDINGS.cannon.near * 0.8 && clear(b, out.x, out.z); }
  function track(dt) { for (const e of game.enemies.live) { const w = (e.walk ||= new THREE.Vector3()), l = (e.walkAt ||= e.pos.clone()); if (dt > 0) { w.x = damp(w.x, (e.pos.x - l.x) / dt, 5, dt); w.z = damp(w.z, (e.pos.z - l.z) / dt, 5, dt); } l.copy(e.pos); } }
  function aimAt(b, x, z) { const d = Math.max(1, Math.hypot(x - b.at.x, z - b.at.z)); b.aim = Math.atan2(x - b.at.x, z - b.at.z) - b.yaw; b.want = tilt(Math.max(2, d - length(b) * 0.8), top(x, z) - b.at.y - BARREL.y - 1); }

  // ---- by hand
  function climb(i, b) { if (crews[i] || crews.some((c) => c?.b === b) || !b.ready || b.ruined) return false; const p = game.players[i], yaw = b.yaw + b.aimNow; crews[i] = { b, yaw, dist: 13, t: 0, hold: false }; raw[i].fire = raw[i].off = false; hush(i); p.manning = b; p.vel.set(0, 0, 0); const rig = game.cameras.rigs[i]; crews[i].cam = rig.override = (cam, dt) => view(i, cam, dt); game.events.emit('base:manned', { player: p, building: b, on: true }); game.input.rumble(i, 0.4, 90); return true; }
  function leave(i, thrown) { const c = crews[i]; if (!c) return; crews[i] = null; hush(i); const p = game.players[i], rig = game.cameras.rigs[i]; p.manning = null; p.recoil = 0; if (rig.override === c.cam) rig.override = null; rig.yaw = c.yaw + Math.PI; const a = c.yaw + Math.PI; p.pos.set(c.b.at.x + Math.sin(a) * 2.5, 0, c.b.at.z + Math.cos(a) * 2.5); game.world.collide(p.pos, p.radius); p.pos.y = top(p.pos.x, p.pos.z); p.vel.set(Math.sin(a) * (thrown ? 5 : 2), thrown ? 3 : 0, Math.cos(a) * (thrown ? 5 : 2)); if (!p.downed && !thrown) game.combat.setState(p, 'idle'); if (marks[i]) marks[i].visible = false; game.events.emit('base:manned', { player: p, building: c.b, on: false }); }
  // Over the gunner's shoulder and well above the barrel, looking at where the shell will land, so the whole arc is in view.
  function view(i, cam, dt) {
    const c = crews[i]; if (!c) return; const y = c.b.yaw + c.b.aimNow, k = c.b.kick * 0.6, back = 5.4 + k + (c.dist - 13) * 0.05, side = 2.5, rig = game.cameras.rigs[i]; A.set(c.b.at.x - Math.sin(y) * back + Math.cos(y) * side, c.b.at.y + 5.7 + k * 0.4, c.b.at.z - Math.cos(y) * back - Math.sin(y) * side); A.y = Math.max(A.y, top(A.x, A.z) + 0.8);
    cam.position.lerp(A, 1 - Math.exp(-9 * dt)); rig.shake = Math.max(0, rig.shake - dt * 2); if (rig.shake > 0) { const s = rig.shake * rig.shake * 0.35; cam.position.x += (Math.random() - 0.5) * s; cam.position.y += (Math.random() - 0.5) * s; }
    B.set(c.b.at.x + Math.sin(c.yaw) * c.dist * 0.92, c.b.at.y + 1.4, c.b.at.z + Math.cos(c.yaw) * c.dist * 0.92); (c.look ||= B.clone()).lerp(B, 1 - Math.exp(-8 * dt)); cam.lookAt(c.look);
  }
  function man(i, dt) {
    const c = crews[i], b = c.b, p = game.players[i], r = raw[i], S0 = T(b); c.t += dt; if (p.downed || b.ruined || b.gone || !b.ready || r.off) { r.off = false; leave(i); return; }
    const sx = Math.max(-1, Math.min(1, r.x + r.lx)), sy = Math.max(-1, Math.min(1, r.y + r.ly)); c.vx = damp(c.vx || 0, sx, 9, dt); c.vy = damp(c.vy || 0, sy, 9, dt); c.yaw -= c.vx * 1.35 * dt * (1.25 - c.dist / 40); c.dist = Math.max(BUILDINGS.cannon.near, Math.min(S0.range + 2, c.dist + c.vy * 13 * dt)); const x = b.at.x + Math.sin(c.yaw) * c.dist, z = b.at.z + Math.cos(c.yaw) * c.dist; c.x = x; c.z = z; aimAt(b, x, z);
    const y = b.yaw + b.aimNow; const back = 1.72 + b.kick * 0.2; p.pos.set(b.at.x - Math.sin(y) * back, b.at.y + 0.46, b.at.z - Math.cos(y) * back); p.vel.set(0, 0, 0); p.yaw = y; p.grounded = true; p.state = 'cannon'; p.stateTime = c.t; p.recoil = damp(p.recoil || 0, 0, 6, dt);
    const off = Math.abs(Math.atan2(Math.sin(b.aim - b.aimNow), Math.cos(b.aim - b.aimNow))); if (r.fire) { if (b.cd <= 0 && off < 0.2) { b.cd = S0.rate * MANNED.rate; b.charged = false; shoot(b, x, z, p); r.fire = false; } else if ((c.late = (c.late || 0) + dt) > 0.35) { r.fire = false; c.late = 0; } } else c.late = 0; mark(i, x, z, S0.blast, 1 - Math.max(0, b.cd) / (S0.rate * MANNED.rate));
  }
  // Where it will land: a ring on the ground, brighter part showing how far it has reloaded.
  function mark(i, x, z, R, full) {
    let m = marks[i]; if (!m) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(SEG * 12), 3)); g.setAttribute('color', new THREE.BufferAttribute(new Float32Array(SEG * 12), 3)); const idx = []; for (let k = 0; k < SEG; k++) { const a = k * 4; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); } g.setIndex(idx); g.userData.noLod = true; m = marks[i] = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ vertexColors: true, transparent: true, opacity: 0.9, depthWrite: false, depthTest: false, side: THREE.DoubleSide })); m.frustumCulled = false; m.renderOrder = 6; base.root.add(m); }
    m.visible = true; const c0 = crews[i]?.dist || 13, p = m.geometry.attributes.position, q = m.geometry.attributes.color, s = PALETTE.safe, ready = full >= 1; for (let k = 0; k < SEG; k++) { const on = k / SEG < full, l = (on ? GLOW.magic : 0.4) * (ready ? 1.15 + Math.sin(game.time * 9) * 0.2 : 1), w = (on ? 0.24 : 0.12) * (0.7 + c0 * 0.03); for (let e = 0; e < 2; e++) { const a = (k + e * 0.86) / SEG * 6.2832, sn = Math.sin(a), cs = Math.cos(a); for (let h = 0; h < 2; h++) { const r = R - h * w, j = k * 4 + e * 2 + h; p.setXYZ(j, x + sn * r, top(x + sn * r, z + cs * r) + 0.12, z + cs * r); q.setXYZ(j, s.r * l, s.g * l, s.b * l); } } } p.needsUpdate = q.needsUpdate = true;
  }
  game.events.on('hit', ({ target, hit }) => { if (target.kind === 'player' && crews[target.index] && hit.amount >= 12) leave(target.index, true); }); game.events.on('downed', ({ player }) => leave(player.index)); game.events.on('pause', ({ paused }) => { if (paused) { leave(0); leave(1); } }); for (const e of ['raid:won', 'raid:lost', 'scene:leave']) game.events.on(e, () => { leave(0); leave(1); });

  return {
    crews, shells, climb, leave,
    info(i) { const c = crews[i]; if (!c) return null; const S0 = T(c.b); return { building: c.b, form: c.b.form || null, reload: 1 - Math.max(0, c.b.cd) / (S0.rate * MANNED.rate), power: c.b.e.hp / c.b.e.maxHp, target: { x: c.x, y: top(c.x, c.z), z: c.z }, radius: S0.blast, range: S0.range, dist: c.dist }; },
    load() { const g = { glow: null }, b = bake([{ kind: 'heart', geo: gem(0.62, 0.27, 5, 0.5, 7).translate(0, -0.31, 0) }], { shade: 0 }); slots = Array.from({ length: MAX_SHELLS }, () => { const o = base.batch.owner(); base.batch.add(b, M.identity(), o); base.batch.hide(o); return o; }); for (const k in b) b[k].dispose(); for (let i = 0; i < 2; i++) { mark(i, 0, 0, 3, 1); marks[i].visible = false; } },
    unload() { leave(0); leave(1); for (const s of shells) s.trail.stop(); shells.length = 0; slots = []; for (let i = 0; i < 2; i++) if (marks[i]) { marks[i].geometry.dispose(); marks[i].material.dispose(); marks[i] = null; } },
    update(dt, power) {
      for (let i = 0; i < 2; i++) { const c = crews[i]; if (c && (c.b.ruined || c.b.gone || !c.b.ready || game.players[i].downed)) leave(i, true); }
      let any = shells.length > 0; for (const b of base.buildings.built) if (b.type === 'cannon' && b.ready && !b.ruined) { any = true; break; } if (!any) return; if (base.raid.active) track(dt);
      for (let i = shells.length - 1; i >= 0; i--) { const s = shells[i]; s.left -= dt; s.vy -= G * dt; s.pos.x += s.vx * dt; s.pos.y += s.vy * dt; s.pos.z += s.vz * dt; if (s.left <= 0) { shells.splice(i, 1); land(s); continue; } base.batch.set(s.slot, M.compose(s.pos, Q.setFromAxisAngle(UP, s.left * 7), S.setScalar(s.size))); if ((s.tick -= dt) < 0) { s.tick = 0.05; fx().burst('aura', s.pos, { color: 'safe', scale: 1.5 * s.size, count: 2 }); } }
      for (const b of base.buildings.built) {
        if (b.type !== 'cannon' || !b.ready || b.ruined) continue; const S0 = T(b), hand = crews.findIndex((c) => c?.b === b); if (power > 0.5) b.cd -= dt; b.pitch = damp(b.pitch, b.want ?? 0.35, 6, dt);
        // The glow gathers in the barrel for the last second before it can fire.
        if (b.cd < 0.9 && !b.charged && (hand >= 0 || (base.raid.active && b.foe?.alive))) { b.charged = true; muzzle(b, A); game.events.emit('base:cannon:charge', { pos: A.clone(), building: b }); } if (b.charged && b.cd > 0 && (b.puff = (b.puff || 0) - dt) < 0) { b.puff = 0.08; fx().burst('aura', muzzle(b, A), { color: 'safe', count: 2 }); }
        if (hand >= 0) { man(hand, dt); continue; } if (!base.raid.active || power < 0.5) { b.want = 0.35; b.foe = null; continue; }
        if (!b.foe?.alive || (b.look = (b.look || 0) - dt) < 0) { b.look = 0.4; b.foe = crowd(b, S0); } if (!b.foe) { b.charged = false; continue; } if (!lead(b.foe, b, C)) continue; aimAt(b, C.x, C.z); const off = Math.abs(Math.atan2(Math.sin(b.aim - b.aimNow), Math.cos(b.aim - b.aimNow))); if (b.cd <= 0 && off < 0.12 && b.charged) { b.cd = S0.rate; b.charged = false; shoot(b, C.x, C.z, null); }
      }
    },
  };
}
