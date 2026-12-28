// Combat: the player state machine, and the glue between movement, melee, spells and effects. See README.md.
import * as THREE from 'three';
import { BLOCK, createBlock } from './block.js'; import { createFx } from './fx/index.js'; import { createTime } from './time.js'; import { createStatus } from './status.js'; import { createProjectiles } from './projectiles.js';
import { createMove, DODGE } from './move.js'; import { createMelee } from './melee.js'; import { createSpells } from './spells/index.js'; import { WEAPONS } from './weapons.js';
import { createStage } from './stage.js';
import { createPerks } from './perks.js';
import { createArts, FLOW } from './arts.js';
import { createSlip } from './slip.js';
import { createWarm } from './warm.js';
import { LESSONS } from './lessons.js';
import { UPGRADES, createUpgrades } from './upgrades.js';
import { tint } from './colors.js';
import { clamp, turn, yawTo } from './util.js';
const BUFFER = 0.15, TAPE = 3, V = new THREE.Vector3(), D = new THREE.Vector3();
const FREE = new Set(['idle', 'run', 'jump', 'fall', 'land', 'revive', 'interact', 'build']), SWING = new Set(['attack1', 'attack2', 'attack3', 'heavy']), CAST = new Set(['cast1', 'cast2', 'ultimate']);

export function create(game) {
  const setState = (p, s) => { if (p.state !== s) { p.state = s; p.stateTime = 0; } };
  const fx = createFx(game), time = createTime(game), status = createStatus(game, fx), projectiles = createProjectiles(game, fx, { status, strike: (...a) => strike(...a), refract: (...a) => S.perks.refract(...a) }), floors = new Set(), move = createMove(game, fx, floors);

  // Every hit a player lands comes through here, so weight, colour and rewards stay consistent.
  function strike(e, p, amount, type, o = {}) {
    if (!e?.alive) return 'miss'; const w = o.weight ?? 1; if (status.marked(e)) amount *= 1.25; amount *= (o.melee ? p.mod('melee') : p.mod('spell')) * (1 + arts.level(p) * 0.08); if (arts.isOpen(e) && !o.noGuard) amount *= 1.3;
    const r = game.entities.damage(e, { amount, source: o.from ? { ...SRC, pos: o.from, player: p } : p, type, knock: o.knock ?? 2, parryable: false, weight: w, melee: !!o.melee }); if (r === 'miss') return r; if (!o.noGuard) arts.guard(e, o.guard ?? w * 5); arts.flow(p, o.tag);
    if (!o.melee && w >= 0.8 && !o.quiet) arts.landed(p, amount * (p.classId === 'bonesinger' ? 0.9 : 0.4)); if (!(p.ultLock > 0)) p.ult = Math.min(p.maxUlt, p.ult + amount * 0.17 * p.mod('ult') * (1 + arts.level(p) * 0.12)); if (o.quiet) return r;
    V.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z); D.set(V.x - p.pos.x, 0.3, V.z - p.pos.z).normalize(); V.addScaledVector(D, -e.radius * 0.85);
    if (o.melee) { // one clear event, exactly where steel meets body: a spark, a splash of their own light, and everything stops for a breath
      if (!o.ghost && p.tip && Math.abs(p.tip.y - V.y) < 1.2) V.y += (clamp(p.tip.y, e.pos.y + 0.3, e.pos.y + e.height * 0.95) - V.y) * 0.7; const heavy = w > 2, side = (o.side || 0) * (heavy ? 0.4 : 1); D.set(D.x + Math.cos(p.yaw) * side, 0.25, D.z - Math.sin(p.yaw) * side).normalize();
      fx.burst(heavy ? 'crush' : 'cut', V, { dir: D, scale: 0.85 + w * 0.13 }); fx.burst(o.burst || 'spark', V, { dir: D, count: heavy ? 0.7 : 0.3, scale: 0.8 }); fx.flash(V, { color: p.classId, power: 14 + w * 12, range: 5 + w, life: 0.16, up: 0 });
      if (!o.ghost) { const stop = 0.045 + w * 0.022; p.freeze = Math.max(p.freeze, stop); e.freeze = Math.max(e.freeze || 0, stop + 0.015); stage.nudge(p.index, D, 0.9 + w * 1.1); game.cameras.shake(p.index, 0.06 + w * 0.07); game.input.rumble(p.index, clamp(0.25 + w * 0.25, 0, 1), 50 + w * 50); }
    } else { fx.burst(o.burst || (type === 'storm' ? 'storm' : 'spark'), V, { dir: D, count: 0.4 + w * 0.35 }); if (w >= 1) fx.burst(w > 2 ? 'heavy' : 'spark', V, { dir: D, scale: 0.85 }); if (w > 1.5) { game.cameras.shake(p.index, w * 0.07); e.freeze = Math.max(e.freeze || 0, 0.05); } }
    if (r === 'kill') { release(e, p); perks.kill(p, e, o.tag); if (e.isBoss) time.slow(0.15, 1.6); }
    return r;
  }
  // What the drowned leave behind is trapped light: ember that heals to teal in the air and comes home to whoever freed it.
  function release(e, p) {
    const n = e.isBoss ? 14 : 3; fx.burst('death', V, { scale: Math.min(2.4, e.height / 1.8) });
    for (let i = 0; i < n; i++) { const pos = V.clone(), a = i / n * 6.283 + e.id, v = new THREE.Vector3(Math.cos(a) * 3.2, 3.5 + (i % 3), Math.sin(a) * 3.2), to = i % 2 && !game.players[1 - p.index].downed && e.isBoss ? game.players[1 - p.index] : p; let age = -i * 0.03, trail = null, done = false;
      S.actors.add({ update(dt) { age += dt; if (age < 0) return false; trail ||= fx.trail(pos, { color: 'danger', width: 0.1, life: 0.3, gain: 1.6 }); const k = clamp((age - 0.35) / 0.5, 0, 1); trail.color('danger', 'safe', k); D.set(to.pos.x, to.pos.y + 1.1, to.pos.z).sub(pos); const d = D.length(); if (k > 0) v.lerp(D.setLength(9 + age * 9), 1 - Math.exp(-7 * k * dt)); else v.y -= 7 * dt; pos.addScaledVector(v, dt); if (k > 0.3 && d < 0.8) { done = true; fx.burst('heal', pos, { count: 0.22 }); return true; } return age > 3; }, dispose() { trail?.stop(); } }); }
  }
  const SRC = { team: 'player' };
  const S = { facing: (p) => game.cameras.rigs[p.index].yaw + Math.PI, /* where the player is looking is where everything goes */ floorAt: move.floorAt, game, fx, time, status, projectiles, strike, floors, tint }, stage = (S.stage = createStage(S)), block = (S.block = createBlock(S)), perks = (S.perks = createPerks(S)), arts = (S.arts = createArts(S)), melee = createMelee(S), spells = createSpells(game, S); S.melee = melee; S.slip = createSlip(S);

  createUpgrades(game);
  for (const p of game.players) {
    Object.assign(p, { cool: { spell1: 0, spell2: 0 }, coolMax: { spell1: 1, spell2: 1 }, wish: { x: 0, z: 0, len: 0, yaw: 0 }, ult: 0, maxUlt: 100, freeze: 0, riposte: 0, air: 0, wantJump: 0, jumping: false, want: null, wantLeft: 0, combo: 0, comboNext: 'attack1', lights: 0, charge: 0, move: null, finishing: null, struck: 0, tape: [], rod: null, bow: 0, auraIn: 0 });
    p.onDeath = () => { p.alive = true; p.hp = 1; p.invuln = 9999; p.downed = true; p.reviving = 0; p.freeze = 0; p.vel.set(0, 0, 0); setState(p, 'downed'); game.events.emit('downed', { player: p }); };
  }
  game.events.on('hit', ({ target, hit }) => {
    if (target.kind !== 'player') return; spells.playerHit(target, hit); if (hit.blocked) { if (hit.source?.pos) { D.subVectors(target.pos, hit.source.pos).setY(0).normalize().multiplyScalar((hit.knock || 1) * 1.6); target.vel.x += D.x; target.vel.z += D.z; } return; } game.input.rumble(target.index, 0.8, 180); game.cameras.shake(target.index, 0.6); target.invuln = 0.5; if (target.hp <= 0) return; arts.hurt(target, hit.amount); perks.answer(target, hit.source, 12); target.finishing = null;
    V.copy(target.pos).y += 1.1; fx.burst('ember', V, { count: 0.8 }); if (((target.state === 'heavy' && target.stateTime > 0.12) || CAST.has(target.state)) && hit.amount < 30) return; /* you hurt, but you finish what you started */ setState(target, 'idle'); setState(target, 'hurt'); target.want = null; target.bow = 0;
    if (hit.source?.pos) { D.subVectors(target.pos, hit.source.pos).setY(0).normalize().multiplyScalar((hit.knock || 2) * 1.6); target.vel.x = D.x; target.vel.z = D.z; }
  });

  // Combo names. The interface can take this over by setting game.ui.showsCombos = true.
  game.events.on('spell:combo', ({ name }) => { if (!game.ui?.showsCombos) game.ui?.say?.(name, 1.5); });

  const PRIORITY = ['dodge', 'parry', 'ultimate', 'spell1', 'spell2', 'heavy', 'attack'];
  // Remembers a press for 0.15 s, so a button pushed a moment early still counts.
  function listen(p, inp, dt) { p.wantLeft -= dt; if (p.wantLeft <= 0) p.want = null; for (const b of PRIORITY) if (inp[b].pressed) { p.want = b; p.wantLeft = BUFFER; break; } }
  function act(p, inp) {
    const w = p.want; if (!w) return false; let ok = false;
    const m = WEAPONS[p.classId].moves;
    if (w === 'dodge') { if (p.stamina >= DODGE.cost) { move.dodge(p); p.state = ''; setState(p, 'dodge'); S.slip.start(p); perks.dodge(p); ok = true; } }
    else if (w === 'parry') { if (block.ready(p)) { p.state = ''; setState(p, 'parry'); block.raise(p); ok = true; } }
    else if (w === 'heavy' && p.grounded && (p.finishing = arts.openFoe(p, 4.6))) { ok = melee.start(p, 'finish', setState); if (ok) { p.aimAt = p.finishing; p.invuln = Math.max(p.invuln, 1); } }
    else if (w === 'heavy' && !p.grounded && p.pos.y - move.floorAt(p) > 0.7) { ok = melee.start(p, 'plunge', setState); if (ok) p.vel.y = Math.max(p.vel.y, 3); }
    else if (w === 'heavy' && p.combo > 0 && p.lights > 0) { ok = melee.start(p, 'heavy' + p.lights, setState); if (ok) { p.lights = 0; p.combo = 0; } }
    else if (w === 'heavy') { if (p.classId === 'bonesinger' && p.stamina > 8) { p.bow = p.swift > 0 ? 0.86 : 0.001; p.swift = 0; p.state = ''; setState(p, 'heavy'); ok = true; } else ok = melee.start(p, 'heavy', setState); }
    else if (w === 'attack' && p.state === 'dodge') { ok = melee.start(p, 'dash', setState); if (ok) { p.comboNext = 'attack2'; p.lights = 1; } }
    else if (w === 'attack') { const next = p.combo > 0 ? p.comboNext : 'attack1'; ok = melee.start(p, next, setState); if (ok) { p.comboNext = melee.NEXT[next]; p.lights = +next.slice(-1); } }
    else ok = spells.start(p, w, setState);
    if (ok) p.want = null; return ok;
  }
  function draw(p, inp, dt) { // the Bonesinger's bow
    p.bow += dt; const c = clamp((p.bow - 0.2) / 0.65, 0, 1), yaw = yawTo(p.pos, p.sight.pos); p.aiming = p.bow > 0.12; p.drawn = c; p.yaw = turn(p.yaw, yaw, 16 * dt); /* everything goes where the crosshair points */ p.stateTime = Math.min(p.stateTime, 0.3); move.steer(p, dt, 0, 0); p.vel.x = p.wish.x * 2.4; p.vel.z = p.wish.z * 2.4;
    if (c > 0 && (p.auraIn -= dt) <= 0) { p.auraIn = 0.05; fx.burst('aura', S.hand(p, V), { color: 'bonesinger', count: 1 + c * 2, scale: 0.7 }); }
    if (inp.heavy.down) return; if (p.bow < 0.22) { p.bow = 0; melee.start(p, 'heavy', setState); return; } p.stamina = Math.max(0, p.stamina - 12); spells.SETS.bonesinger.arrow(p, p.yaw, c); p.bow = 0; setState(p, 'idle');
  }
  // Holding heavy charges it. A plunge hangs, then drops, and only lands when you do.
  function hold(p, inp, m, dt) {
    if (m.label === 'plunge') { if (!p.struck && !p.grounded) { p.stateTime = Math.min(p.stateTime, 0.3); if (p.stateTime > 0.16) p.vel.y = Math.min(p.vel.y, -23); } else if (!p.struck) p.stateTime = Math.max(p.stateTime, m.at); return; }
    if (p.state !== 'heavy' || m.label === 'finish' || p.struck || p.classId === 'bonesinger' || !inp.heavy.down || p.stateTime < 0.3 || p.charge >= 1) return; p.stateTime = 0.3; const was = p.charge; p.charge = Math.min(1, p.charge + dt / 0.85); p.yaw = turn(p.yaw, p.aimAt?.alive ? yawTo(p.pos, p.aimAt.pos) : S.facing(p), 6 * dt);
    if ((p.chargeIn = (p.chargeIn || 0) - dt) <= 0) { p.chargeIn = 0.07; fx.gather(p, p.classId, 4 + p.charge * 6, 0.24, 0.35 + p.charge * 0.55); } if (p.charge >= 1 && was < 1) { V.copy(p.pos).y += 1.3; fx.burst('parry', V, { color: p.classId, count: 0.5 }); fx.ring(p.pos, { color: p.classId, radius: 2.2, life: 0.4 }); game.input.rumble(p.index, 0.5, 120); }
  }
  function record(p) { const m = SWING.has(p.state) && !p.bow && p.struck && p.tapeHit !== p.stateId ? melee.moveOf(p) : null; if (m) p.tapeHit = p.stateId; p.tape.push({ t: game.time, x: p.pos.x, y: p.pos.y, z: p.pos.z, yaw: p.yaw, state: p.state, st: p.stateTime, hit: m }); while (p.tape.length && game.time - p.tape[0].t > TAPE) p.tape.shift(); }

  function player(p, dt) {
    const inp = game.input.players[p.index], mate = game.players[1 - p.index];
    if (p.downed) { move.brake(p, dt); move.settle(p, dt); p.stateTime += dt; const near = !mate.downed && mate.pos.distanceTo(p.pos) < 2.2 && game.input.players[mate.index].interact.down; if (near) { p.reviving += dt / 2 * (mate.has('lifeline') ? 2 : 1); if ((p.auraIn -= dt) <= 0) { p.auraIn = 0.1; fx.burst('heal', V.copy(p.pos).setY(p.pos.y + 0.3), { count: 0.2 }); } if (p.reviving >= 1) { p.downed = false; p.hp = p.maxHp * 0.4; p.invuln = 1.5; setState(p, 'idle'); V.copy(p.pos).y += 0.8; fx.burst('heal', V, { count: 2 }); fx.ring(p.pos, { color: 'safe', radius: 4, life: 0.6 }); game.events.emit('revived', { player: p }); } } else p.reviving = Math.max(0, p.reviving - dt); return; }
    listen(p, inp, dt); block.tick(p, dt); move.read(p, inp); arts.player(p, dt); if (p.freeze > 0) { p.freeze -= dt; return; } // hit-stop: only the one who swung stops, never their partner
    p.stateTime += dt; p.combo -= dt; p.riposte = Math.max(0, p.riposte - dt); p.stamina = Math.min(p.maxStamina, p.stamina + (p.blocking || p.guardRest > 0 ? 0 : SWING.has(p.state) || p.state === 'dodge' ? 8 : 34) * dt); p.mana = Math.min(p.maxMana, p.mana + 6.5 * p.mod('mana') * dt);
    let free = false, control = 1; const st = p.state, t = p.stateTime;
    if (p.bow) draw(p, inp, dt);
    else if (SWING.has(st)) { const m = melee.moveOf(p); control = 0; p.combo = 0.45; hold(p, inp, m, dt); const over = melee.swing(p, dt, move); if (over) { free = true; p.move = null; } else if (st === 'heavy') { if (p.want) p.wantLeft = Math.max(p.wantLeft, 0.06); /* a heavy is a promise: nothing cancels it, but what you press during it comes next */ } else if (p.want === 'dodge' && (t < m.at * 0.6 || p.struck)) act(p, inp); else if (p.struck && t > m.at + 0.12) act(p, inp); }
    else if (CAST.has(st)) { control = 0.25; if (spells.run(p)) free = true; else if (p.want) p.wantLeft = Math.max(p.wantLeft, 0.06); }
    else if (st === 'dodge') { control = 0; move.dodging(p); if (t >= DODGE.time) free = true; else if (t > 0.2 && p.want !== 'dodge') act(p, inp); }
    else if (st === 'parry') { control = 0.9; p.stateTime = Math.min(p.stateTime, 0.19); if (!block.hold(p, dt)) { p.state = ''; setState(p, 'hurt'); } else if (p.want && p.want !== 'parry') { if (act(p, inp)) block.lower(p); } else if (!inp.parry.down || !p.blocking) { block.lower(p); free = true; } }
    else if (st === 'hurt') { control = 0.1; if (p.reel > 0) { p.reel -= dt; p.stateTime = Math.min(p.stateTime, 0.16); } else if (t >= 0.3) free = true; else if (t > 0.18 && p.want === 'dodge') act(p, inp); }
    else free = true;
    if (free && !FREE.has(p.state)) setState(p, 'idle');
    if (free) { if (mate.downed && inp.interact.down && mate.pos.distanceTo(p.pos) < 2.2) { setState(p, 'revive'); move.brake(p, dt); move.settle(p, dt); return; }
      if (inp.parry.down && !p.blocking && !p.want && block.ready(p) && p.stamina > 30) { p.want = 'parry'; p.wantLeft = 0.05; } if (act(p, inp)) control = 0; else if ((p.state === 'interact' || p.state === 'build') && t < 0.4) control = 0.2; }
    if (!p.bow) { if (FREE.has(p.state) || free) move.steer(p, dt, control); else if (control) move.steer(p, dt, control, move.RUN * (p.blocking ? BLOCK.walk : 0.5)); }
    const leapt = move.jump(p, inp, dt, FREE.has(p.state) || (p.state === 'dodge' && p.stateTime > 0.3)), hard = move.settle(p, dt); if (leapt) setState(p, 'jump');
    if (p.state === 'ultimate') { // the power lifts them off the ground, and drops them when it is spent
      const sp = p.spell, at = sp?.at || 0.45, end = sp?.end || 0.9, u = p.stateTime, up = clamp((u - 0.06) / (at * 0.85), 0, 1), down = clamp((u - at - 0.1) / Math.max(0.1, end - at - 0.14), 0, 1), h = (p.classId === 'bonesinger' ? 0.55 : 0.95) * (1 - (1 - up) ** 3) * (1 - down * down * down); p.pos.y = move.floorAt(p) + h; p.vel.y = 0; p.grounded = h < 0.02; if (h > 0.05) p.lifted = true; else if (p.lifted && u > at) { p.lifted = false; if (p.classId === 'tidecaller') S.blows.splash(p.pos, 0.8, { jet: 0 }); else fx.shape('crown', p.pos, { style: 'shadow', color: 'stone', radius: 1.5, height: 0.7, life: 0.55, from: 0.3 }); if (p.classId !== 'tidecaller') fx.burst('dust', p.pos, { count: 1.8 }); game.cameras.shake(p.index, 0.25); } } else p.lifted = false;
    if (free && !leapt && !SWING.has(p.state) && !CAST.has(p.state) && p.state !== 'dodge' && p.state !== 'parry' && !p.bow && !((p.state === 'interact' || p.state === 'build') && t < 0.4) || (FREE.has(p.state) && !leapt && !p.bow)) {
      if (!p.grounded) setState(p, p.vel.y > 0 && p.air > 0 ? 'jump' : p.air > COYOTE_POSE ? 'fall' : p.state); else if (hard > 7) setState(p, 'land'); else if (!(p.state === 'land' && p.stateTime < 0.14 && p.wish.len < 0.1) && !((p.state === 'interact' || p.state === 'build') && p.stateTime < 0.4)) setState(p, p.wish.len > 0.1 ? 'run' : 'idle');
    }
  }
  const COYOTE_POSE = 0.1;
  // Where the free hand and the weapon tip really are, from the character on screen.
  function reach(p) { const s = game.characters?.models?.[p.index]?.sockets; if (!s?.hand) { p.palm = p.tip = null; return; } p.palmAt ||= new THREE.Vector3(); p.tipAt ||= new THREE.Vector3(); p.palm = s.hand.getWorldPosition(p.palmAt); p.tip = s.weapon ? s.weapon.getWorldPosition(p.tipAt) : p.palm; if (p.palm.distanceToSquared(p.pos) > 16) p.palm = p.tip = null; }
  // Two people cannot stand in one place. Each gives way by half, gently, unless something has hold of them.
  function apart(dt) {
    const [a, b] = game.players, held = (p, i) => p.lifted || p.manning || p.state === 'ultimate' || p.state === 'revive' || game.puzzles?.engine?.holds?.(i); if (a.downed || b.downed || held(a, 0) || held(b, 1) || Math.abs(a.pos.y - b.pos.y) > 1.3) return;
    let x = b.pos.x - a.pos.x, z = b.pos.z - a.pos.z, d = Math.hypot(x, z); if (d >= 0.95) return; if (d < 0.02) { x = Math.cos(a.yaw); z = -Math.sin(a.yaw); d = 1; } const k = (0.95 - Math.min(d, 0.95)) * 0.5 * (1 - Math.exp(-16 * dt)) / d;
    a.pos.x -= x * k; a.pos.z -= z * k; b.pos.x += x * k; b.pos.z += z * k; game.world.collide(a.pos, a.radius); game.world.collide(b.pos, b.radius);
  }
  function update(dt) {
    time.update(dt); status.update(dt); arts.update(dt); perks.update(dt);
    for (const p of game.players) { p.aiming = false; if (p.bow || p.fighting || !p.sight) S.look(p); if (p.ultLock > 0) { p.ultLock -= dt; p.ult = 0; } reach(p); const was = p.state, wt = p.stateTime; player(p, dt); if (p.state !== was || p.stateTime < wt) p.stateId = (p.stateId || 0) + 1; if (p.ult >= p.maxUlt && !p.downed && (p.auraIn -= dt) <= 0) { p.auraIn = 0.06; fx.burst('aura', p.pos, { color: WEAPONS[p.classId].color, count: 1 }); } if (p.classId === 'glasswright') record(p); else p.tape.length = 0; }
    apart(dt);
    for (const p of game.players) if (!p.downed && (p.weave > 0 || arts.level(p) === 3) && (p.weaveIn = (p.weaveIn || 0) - dt) <= 0) { p.weaveIn = p.weave > 0 ? 0.05 : 0.11; fx.burst('aura', S.hand(p, V), { color: p.classId, count: 1, scale: p.weave > 0 ? 1.4 : 0.9 }); }
    spells.update(dt); projectiles.update(dt); fx.update(dt);
  }
  const warm = createWarm(S);
  function reset() { block.clear(); stage.clear(); spells.clear(); projectiles.clear(); time.clear(); fx.clear(); for (const p of game.players) { Object.assign(p, { cool: { spell1: 0, spell2: 0 }, coolMax: { spell1: 1, spell2: 1 }, invuln: 0, parrying: 0, freeze: 0, riposte: 0, bow: 0, want: null, rod: null, combo: 0, lights: 0, charge: 0, move: null, finishing: null, reviving: 0 }); arts.reset(p); p.tape.length = 0; setState(p, 'idle'); } }
  fx.pace = time.pace;
  return { cues: true, update: warm.wrap(update), setState, fx, time, status, projectiles, strike, WEAPONS, SPELLS: spells.SETS, WOVEN: spells.WOVEN, FLOW, LESSONS, arts, stage, combo: S.combo, UPGRADES, unload: reset, load() { reset(); warm.start(); } };
}
