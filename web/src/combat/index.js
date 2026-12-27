// Combat: the player state machine, and the glue between movement, melee, spells and effects. See README.md.
import * as THREE from 'three';
import { createFx } from './fx/index.js'; import { createTime } from './time.js'; import { createStatus } from './status.js'; import { createProjectiles } from './projectiles.js';
import { createMove, DODGE } from './move.js'; import { createMelee } from './melee.js'; import { createSpells } from './spells/index.js'; import { WEAPONS } from './weapons.js';
import { UPGRADES, createUpgrades } from './upgrades.js';
import { clamp, turn, yawTo } from './util.js';
const BUFFER = 0.15, PARRY = { window: 0.2, end: 0.42 }, TAPE = 3, V = new THREE.Vector3(), D = new THREE.Vector3();
const FREE = new Set(['idle', 'run', 'jump', 'fall', 'land', 'revive', 'interact', 'build']), SWING = new Set(['attack1', 'attack2', 'attack3', 'heavy']), CAST = new Set(['cast1', 'cast2', 'ultimate']);

export function create(game) {
  const setState = (p, s) => { if (p.state !== s) { p.state = s; p.stateTime = 0; } };
  const fx = createFx(game), time = createTime(game), status = createStatus(game, fx), projectiles = createProjectiles(game, fx), floors = new Set(), move = createMove(game, fx, floors);

  // Every hit a player lands comes through here, so weight, colour and rewards stay consistent.
  function strike(e, p, amount, type, o = {}) {
    if (!e?.alive) return 'miss'; const w = o.weight ?? 1; if (status.marked(e)) amount *= 1.25; amount *= o.melee ? p.mod('melee') : p.mod('spell');
    const r = game.entities.damage(e, { amount, source: o.from ? { ...SRC, pos: o.from, player: p } : p, type, knock: o.knock ?? 2, parryable: false, weight: w }); if (r === 'miss') return r;
    p.ult = Math.min(p.maxUlt, p.ult + amount * 0.16 * p.mod('ult')); if (o.quiet) return r;
    V.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z); D.set(V.x - p.pos.x, 0.3, V.z - p.pos.z).normalize(); V.addScaledVector(D, -e.radius * 0.7); fx.burst(o.burst || (type === 'storm' ? 'storm' : 'spark'), V, { dir: D, count: 0.5 + w * 0.4 }); if (w >= 1) fx.burst(w > 2 ? 'heavy' : 'spark', V, { dir: D });
    if (o.melee && !o.ghost) { p.freeze = Math.max(p.freeze, 0.03 + w * 0.028); game.cameras.shake(p.index, 0.1 + w * 0.1); game.input.rumble(p.index, clamp(0.2 + w * 0.22, 0, 1), 50 + w * 45); } else if (w > 1.5) game.cameras.shake(p.index, w * 0.07);
    if (r === 'kill') { fx.burst('death', V, { scale: Math.min(2.4, e.height / 1.8) }); if (e.isBoss) time.slow(0.15, 1.6); }
    return r;
  }
  const SRC = { team: 'player' };
  const S = { game, fx, time, status, projectiles, strike, floors }, melee = createMelee(S), spells = createSpells(game, S); S.melee = melee;

  createUpgrades(game);
  for (const p of game.players) {
    Object.assign(p, { wish: { x: 0, z: 0, len: 0, yaw: 0 }, ult: 0, maxUlt: 100, freeze: 0, riposte: 0, air: 0, wantJump: 0, jumping: false, want: null, wantLeft: 0, combo: 0, comboNext: 'attack1', struck: 0, tape: [], rod: null, bow: 0, auraIn: 0 });
    p.onDeath = () => { p.alive = true; p.hp = 1; p.invuln = 9999; p.downed = true; p.reviving = 0; p.freeze = 0; p.vel.set(0, 0, 0); setState(p, 'downed'); game.events.emit('downed', { player: p }); };
  }
  game.events.on('parry', ({ target, hit }) => {
    const s = hit.source; V.set(target.pos.x + Math.sin(target.yaw) * 0.6, target.pos.y + 1.3, target.pos.z + Math.cos(target.yaw) * 0.6); fx.burst('parry', V); fx.ring(target.pos, { color: 'parry', radius: 3, life: 0.35, gain: 1.4 });
    if (s?.team === 'enemy' && !hit.projectile) { s.stagger = Math.max(s.stagger || 0, s.isBoss ? 0.9 : 1.6); if (target.kind === 'player') target.yaw = yawTo(target.pos, s.pos); }
    if (target.kind !== 'player') return; time.slow(0.25, 0.16); target.invuln = Math.max(target.invuln, 0.35); target.riposte = 1.3; target.mana = Math.min(target.maxMana, target.mana + 20); target.stamina = Math.min(target.maxStamina, target.stamina + 20); target.ult = Math.min(target.maxUlt, target.ult + 6); target.parried = true; game.cameras.shake(target.index, 0.45); game.input.rumble(target.index, 1, 110);
  });
  game.events.on('hit', ({ target, hit }) => {
    if (target.kind !== 'player') return; spells.playerHit(target, hit); game.input.rumble(target.index, 0.8, 180); game.cameras.shake(target.index, 0.6); target.invuln = 0.5; if (target.hp <= 0) return;
    V.copy(target.pos).y += 1.1; fx.burst('ember', V, { count: 0.8 }); setState(target, 'idle'); setState(target, 'hurt'); target.want = null; target.bow = 0;
    if (hit.source?.pos) { D.subVectors(target.pos, hit.source.pos).setY(0).normalize().multiplyScalar((hit.knock || 2) * 1.6); target.vel.x = D.x; target.vel.z = D.z; }
  });

  const PRIORITY = ['dodge', 'parry', 'ultimate', 'spell1', 'spell2', 'heavy', 'attack'];
  // Remembers a press for 0.15 s, so a button pushed a moment early still counts.
  function listen(p, inp, dt) { p.wantLeft -= dt; if (p.wantLeft <= 0) p.want = null; for (const b of PRIORITY) if (inp[b].pressed) { p.want = b; p.wantLeft = BUFFER; break; } }
  function act(p, inp) {
    const w = p.want; if (!w) return false; let ok = false;
    if (w === 'dodge') { if (p.stamina >= DODGE.cost) { move.dodge(p); p.state = ''; setState(p, 'dodge'); ok = true; } }
    else if (w === 'parry') { p.parrying = PARRY.window * p.mod('parry'); p.parried = false; p.state = ''; setState(p, 'parry'); ok = true; }
    else if (w === 'heavy') { if (p.classId === 'bonesinger' && p.stamina > 8) { p.bow = 0.001; p.state = ''; setState(p, 'heavy'); ok = true; } else ok = melee.start(p, 'heavy', setState); }
    else if (w === 'attack') { ok = melee.start(p, p.combo > 0 ? p.comboNext : 'attack1', setState); if (ok) p.comboNext = melee.NEXT[p.state]; }
    else ok = spells.start(p, w, setState);
    if (ok) p.want = null; return ok;
  }
  function draw(p, inp, dt) { // the Bonesinger's bow
    p.bow += dt; const c = clamp((p.bow - 0.2) / 0.65, 0, 1), yaw = game.cameras.rigs[p.index].yaw + Math.PI, foe = S.aim(p, yaw, 32, 0.22); p.yaw = turn(p.yaw, foe ? yawTo(p.pos, foe.pos) : yaw, 14 * dt); p.stateTime = Math.min(p.stateTime, 0.3); move.steer(p, dt, 0, 0); p.vel.x = p.wish.x * 2.4; p.vel.z = p.wish.z * 2.4;
    if (c > 0 && (p.auraIn -= dt) <= 0) { p.auraIn = 0.05; fx.burst('aura', S.hand(p, V), { color: 'bonesinger', count: 1 + c * 2, scale: 0.7 }); }
    if (inp.heavy.down) return; if (p.bow < 0.22) { p.bow = 0; melee.start(p, 'heavy', setState); return; } p.stamina = Math.max(0, p.stamina - 12); spells.SETS.bonesinger.arrow(p, p.yaw, c); p.bow = 0; setState(p, 'idle');
  }
  function record(p) { const m = SWING.has(p.state) && !p.bow && p.struck && p.tapeHit !== p.stateId ? melee.moveOf(p) : null; if (m) p.tapeHit = p.stateId; p.tape.push({ t: game.time, x: p.pos.x, y: p.pos.y, z: p.pos.z, yaw: p.yaw, state: p.state, st: p.stateTime, hit: m }); while (p.tape.length && game.time - p.tape[0].t > TAPE) p.tape.shift(); }

  function player(p, dt) {
    const inp = game.input.players[p.index], mate = game.players[1 - p.index];
    if (p.downed) { move.brake(p, dt); move.settle(p, dt); p.stateTime += dt; const near = !mate.downed && mate.pos.distanceTo(p.pos) < 2.2 && game.input.players[mate.index].interact.down; if (near) { p.reviving += dt / 2; if ((p.auraIn -= dt) <= 0) { p.auraIn = 0.1; fx.burst('heal', V.copy(p.pos).setY(p.pos.y + 0.3), { count: 0.2 }); } if (p.reviving >= 1) { p.downed = false; p.hp = p.maxHp * 0.4; p.invuln = 1.5; setState(p, 'idle'); V.copy(p.pos).y += 0.8; fx.burst('heal', V, { count: 2 }); fx.ring(p.pos, { color: 'safe', radius: 4, life: 0.6 }); game.events.emit('revived', { player: p }); } } else p.reviving = Math.max(0, p.reviving - dt); return; }
    listen(p, inp, dt); move.read(p, inp); if (p.freeze > 0) { p.freeze -= dt; return; } // hit-stop: only the one who swung stops, never their partner
    p.stateTime += dt; p.combo -= dt; p.riposte = Math.max(0, p.riposte - dt); p.stamina = Math.min(p.maxStamina, p.stamina + (SWING.has(p.state) || p.state === 'dodge' ? 8 : 34) * dt); p.mana = Math.min(p.maxMana, p.mana + 5 * p.mod('mana') * dt);
    let free = false, control = 1; const st = p.state, t = p.stateTime;
    if (p.bow) draw(p, inp, dt);
    else if (SWING.has(st)) { const m = melee.moveOf(p); control = 0; p.combo = 0.45; const over = melee.swing(p, dt, move); if (over) free = true; else if (p.want === 'dodge' && (t < m.at * 0.6 || p.struck)) act(p, inp); else if (p.struck && t > m.at + (st === 'heavy' ? 0.22 : 0.12)) act(p, inp); }
    else if (CAST.has(st)) { control = 0.25; if (spells.run(p)) free = true; else if (p.want === 'dodge' && p.struck) act(p, inp); }
    else if (st === 'dodge') { control = 0; move.dodging(p); if (t >= DODGE.time) free = true; else if (t > 0.26 && p.want !== 'dodge') act(p, inp); }
    else if (st === 'parry') { control = 0.15; if (t >= PARRY.end) free = true; else if (p.parried) act(p, inp); }
    else if (st === 'hurt') { control = 0.1; if (t >= 0.3) free = true; else if (t > 0.18 && p.want === 'dodge') act(p, inp); }
    else free = true;
    if (free && !FREE.has(p.state)) setState(p, 'idle');
    if (free) { if (mate.downed && inp.interact.down && mate.pos.distanceTo(p.pos) < 2.2) { setState(p, 'revive'); move.brake(p, dt); move.settle(p, dt); return; }
      if (act(p, inp)) control = 0; else if ((p.state === 'interact' || p.state === 'build') && t < 0.4) control = 0.2; }
    if (!p.bow) { if (FREE.has(p.state) || free) move.steer(p, dt, control); else if (control) move.steer(p, dt, control, move.RUN * 0.5); }
    const leapt = move.jump(p, inp, dt, FREE.has(p.state) || (p.state === 'dodge' && p.stateTime > 0.3)), hard = move.settle(p, dt); if (leapt) setState(p, 'jump');
    if (free && !leapt && !SWING.has(p.state) && !CAST.has(p.state) && p.state !== 'dodge' && p.state !== 'parry' && !p.bow && !((p.state === 'interact' || p.state === 'build') && t < 0.4) || (FREE.has(p.state) && !leapt && !p.bow)) {
      if (!p.grounded) setState(p, p.vel.y > 0 && p.air > 0 ? 'jump' : p.air > COYOTE_POSE ? 'fall' : p.state); else if (hard > 7) setState(p, 'land'); else if (!(p.state === 'land' && p.stateTime < 0.14 && p.wish.len < 0.1) && !((p.state === 'interact' || p.state === 'build') && p.stateTime < 0.4)) setState(p, p.wish.len > 0.1 ? 'run' : 'idle');
    }
  }
  const COYOTE_POSE = 0.1;
  function update(dt) {
    time.update(dt); status.update(dt);
    for (const p of game.players) { const was = p.state, wt = p.stateTime; player(p, dt); if (p.state !== was || p.stateTime < wt) p.stateId = (p.stateId || 0) + 1; if (p.ult >= p.maxUlt && !p.downed && (p.auraIn -= dt) <= 0) { p.auraIn = 0.06; fx.burst('aura', p.pos, { color: WEAPONS[p.classId].color, count: 1 }); } if (p.classId === 'glasswright') record(p); else p.tape.length = 0; }
    spells.update(dt); projectiles.update(dt); fx.update(dt);
  }
  function reset() { spells.clear(); projectiles.clear(); time.clear(); fx.clear(); for (const p of game.players) { Object.assign(p, { invuln: 0, parrying: 0, freeze: 0, riposte: 0, bow: 0, want: null, rod: null, combo: 0, reviving: 0 }); p.tape.length = 0; setState(p, 'idle'); } }
  return { update, setState, fx, time, status, projectiles, strike, WEAPONS, SPELLS: spells.SETS, UPGRADES, unload: reset, load: reset };
}
