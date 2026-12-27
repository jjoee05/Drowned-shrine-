// Enemies and bosses. Contract: spawn, live, allClear, TYPES. See README.md in this folder for types, events and how to add a boss.
import * as THREE from 'three';
import { createMarks } from './kit/marks.js'; import { createLinks } from './kit/links.js'; import { createBrain } from './mob.js'; import { createRoam, ROAM } from './roam.js';
import { PALETTE } from '../core/art.js'; import { blueprint, instance, choose } from './kit/rigger.js'; import { skin, hero } from './kit/skin.js'; import { animator } from './kit/animator.js'; import { jolt, direction, take, fling, step as impact } from './kit/impact.js';
import husk from './types/husk.js'; import lanternfox from './types/lanternfox.js'; import bogknight, { shieldbearer } from './types/bogknight.js'; import mirecaller from './types/mirecaller.js'; import wisp from './types/wisp.js'; import brasshound, { runner } from './types/brasshound.js'; import siege from './types/siege.js';
import { VAEL } from './vael/index.js';
const TYPES = { husk, lanternfox, bogknight, mirecaller, wisp, brasshound, siege, giant: siege, shieldbearer, runner, 'boss-stag': VAEL };

export function create(game) {
  const live = [], blues = {}, spare = {}, fading = []; let encounters = [];
  const marks = createMarks(game), links = createLinks(game, marks); for (const m of marks.meshes) game.scene.add(m);
  const kit = { ember: PALETTE.danger, game, live, marks, links, fx: links.fx, after: links.after, shoot: links.shoot, crowd: (p) => { let n = 0; for (const e of live) if (e.slot === p) n++; return n; } };
  Object.assign(kit, createBrain(game, kit)); const tasks = []; if (game.test) window.__kit = kit; kit.run = (fn) => tasks.push(fn()); // side scripts that outlive an attack

  function blue(type) { if (blues[type]) return blues[type]; return (blues[type] = blueprint(TYPES[type].build)); }
  function body(type) {
    const old = spare[type]?.pop(); if (old) { old.mat.userData.u.uGone.value = 0; old.mesh.castShadow = true; const fresh = TYPES[type].skin; old.mat.userData.u.uRim.value.copy(PALETTE.moon).multiplyScalar(fresh.rimGain ?? 0.1); old.mat.userData.u.uGain.value = fresh.gain ?? old.gain; return old; }
    const mat = skin(TYPES[type].skin), m = instance(blue(type), mat); return { mesh: m.mesh, mat, anim: animator(m), type, gain: mat.userData.u.uGain.value };
  }
  // Job 7 pays essence and scrap from the core `death` event. Each enemy carries `reward`.
  // opts: path (makes a raider), power (scales health and damage), elite (a mini-boss), quiet (no rise from the ground).
  function spawn(type, x, z, opts = {}) {
    if (!TYPES[type]) type = 'husk'; const D = TYPES[type]; if (D.boss) return D.spawn(game, kit, x, z, opts, { register });
    const b = body(type), big = opts.elite || opts.champion, size = (opts.scale || (big ? 1.4 : 1)) * (0.94 + Math.random() * 0.12), power = opts.power ?? 1, hp = D.hp * power * (big ? 5 : 1);
    const e = game.entities.add({ team: 'enemy', kind: type, isBoss: false, elite: !!big, big: size > 1.25 ? size : 1, champion: !!opts.champion, name: opts.name || D.name, reward: { essence: D.essence * (big ? 4 : 1), scrap: D.scrap * (big ? 4 : 1) }, hp, maxHp: hp, radius: D.radius * size, height: D.height * size, def: D, T: D, power: (0.6 + power * 0.4) * (big ? 1.3 : 1), mesh: b.mesh, mat: b.mat, anim: b.anim, gain: b.gain, stagger: 0, path: opts.path || null, leg: 0, age: 0, rise: opts.quiet ? 0.01 : 0.9, cd: 0.6 + Math.random(), hurt: 0, poise: 0, kx: 0, kz: 0, vx: 0, vz: 0, side: Math.random() < 0.5 ? -1 : 1, jolt: jolt(), flung: null, act: null, slot: null, target: null, reeling: false, fury: 1, dist: 99 });
    e.pos.set(x, game.world.heightAt(x, z), z); e.invuln = opts.quiet ? 0 : 0.5; if (big) { e.mat.userData.u.uGain.value *= 1.5; e.mat.userData.u.uRim.value.copy(PALETTE.danger).multiplyScalar(0.35); }
    const dark = e.path ? 1 : game.world.level?.mood === 'cave' ? 0.7 : 0; if (dark) { const u = e.mat.userData.u; u.uGain.value *= 1 + dark * 0.8; u.uRim.value.copy(PALETTE.danger).multiplyScalar(dark * (big ? 0.95 : 0.72)); } // in the dark an ember edge keeps every body readable at 25 m

    e.yaw = e.path?.[1] ? Math.atan2(e.path[1].x - x, e.path[1].z - z) : Math.atan2(game.players[0].pos.x - x, game.players[0].pos.z - z); e.mesh.scale.setScalar(size); e.mesh.userData.waterline = game.world.waterLevel ?? -1e3; e.mesh.position.copy(e.pos); e.anim.to(null, 0.001); e.anim.sway.lx = x; e.anim.sway.lz = z; e.anim.sway.ly = e.yaw; D.init?.(e, kit);
    e.onHit = (h) => {
      direction(e, h); const heavyBlow = (h.weight ?? 0) >= 2.4 || h.knock >= 8, give = D.heavy ? (big ? 0.35 : 0.5) : big ? 0.6 : 1; if (h.type !== 'tick') take(e, h, give);
      e.hurt = 1; e.poise += h.amount * (h.weight ? 0.7 + h.weight * 0.3 : 1); D.onHit?.(e, h, kit); e.before = e.hp; if (h.source?.team === 'player') { const p = h.source.player || h.source; if (p.kind === 'player' && !p.downed && !e.path) e.target = p; }
      if (h.knock && h.source?.pos && !(D.heavy && e.poise < D.poise)) { const dx = e.pos.x - h.source.pos.x, dz = e.pos.z - h.source.pos.z, d = Math.hypot(dx, dz) || 1, k = h.knock * (e.elite ? 0.4 : 1.4); e.kx += dx / d * k; e.kz += dz / d * k; }
      if (heavyBlow && D.topple && !D.heavy && !big && !e.flung && e.age > e.rise && e.hp > 0) { drop(e); fling(e, h, false); e.poise = 0; e.anim.to(D.poses.limp || D.poses.reel, 0.16); return; }
      if (e.age < (e.firm || 0)) e.poise = 0; else if (e.poise > D.poise * (e.roam ? 16 : e.elite ? 3 : 1) && !(e.stagger > 0)) { e.poise = 0; if (big) e.firm = e.age + 5; e.stagger = D.flinch ?? 0.45; }
    };
    e.onDeath = (h) => { live.splice(live.indexOf(e), 1); marks.cancel(e.markId); D.stop?.(e, kit); D.onDeath?.(e, kit); e.act = null; e.slot = null; game.entities.remove(e); e.gone = 0; if (D.topple) { fling(e, h, true); e.anim.to(D.poses.limp || D.poses.reel, 0.2); } else e.anim.to(D.poses.fall || D.poses.reel, 0.55); e.elite && game.events.emit('enemies:champion', { enemy: e, down: true }); fading.push(e); };
    live.push(e); game.scene.add(e.mesh); if (!opts.quiet) kit.fx.burst('dust', e.pos, { scale: 1.4, count: 1.6 }); return e;
  }
  game.events.on('death', ({ target }) => { if (target.roam) { keep('roam'); roam.over(); } });
  function drop(e) { e.act = null; e.slot = null; e.reeling = false; e.stagger = 0; e.down2 = true; marks.cancel(e.markId); e.markId = null; e.def.stop?.(e, kit); }
  // A blocked star rings the attacker's arm: ordinary enemies lurch and leave an opening, a god's guard cracks a little.
  game.events.on('block', ({ target, hit }) => { const e = hit?.source; if (!e?.alive || e.team !== 'enemy' || hit.projectile || e.isBoss || hit.parryable === false || !e.jolt) return; direction(e, { source: target }); take(e, { weight: 1 }, e.def.heavy || e.elite ? 0.4 : 0.8); if (!e.elite) { drop(e); e.stagger = 0.25; } }); // blocking is plain defence: the blow rebounds, nothing more

  const register = (e) => { live.push(e); return () => { const i = live.indexOf(e); if (i >= 0) live.splice(i, 1); }; };
  function wave(enc) { const w = enc.waves[enc.at], total = w.reduce((s, g) => s + g.n, 0); let k = 0; const turn = Math.random() * 6; for (const g of w) for (let i = 0; i < g.n; i++, k++) { const a = turn + (k / total) * 6.283, r = total > 1 ? Math.min(enc.r * 0.55, 4 + total * 0.35) : 0; enc.alive.push(spawn(g.type, enc.x + Math.cos(a) * r, enc.z + Math.sin(a) * r, { elite: g.elite, power: g.power })); } }
  function update(dt) {
    if (warming && --warming === 0) cool(); marks.begin();
    for (const enc of encounters) {
      if (enc.done) continue;
      if (!enc.on) { if (enc.after && game.puzzles.live.filter((p) => p.solved).length < enc.after) continue; if (game.players.some((p) => !p.downed && Math.hypot(p.pos.x - enc.x, p.pos.z - enc.z) < enc.r)) { enc.on = true; wave(enc); } continue; }
      if (enc.alive.every((e) => !e.alive)) { enc.alive = []; enc.gap = (enc.gap ?? 0.8) - dt; if (enc.gap > 0 && enc.at + 1 < enc.waves.length) continue; enc.gap = 0.8; if (++enc.at < enc.waves.length) wave(enc); else { enc.done = true; game.events.emit('encounter:clear', { id: enc.id }); } }
    }
    roam.update(dt);
    now.length = 0; for (const e of live) now.push(e); for (const e of now) if (e.alive) (e.def.boss ? e.def.update : kit.update)(e, dt, kit);
    for (let i = fading.length - 1; i >= 0; i--) { // the fall first, with weight; then stillness; then the light leaves
      const e = fading[i], u = e.mat.userData.u; e.gone += dt; kit.push(e, e.kx * dt, e.kz * dt); const k = Math.exp(-5 * dt); e.kx *= k; e.kz *= k; e.pos.y += (game.world.heightAt(e.pos.x, e.pos.z) - e.pos.y) * Math.min(1, dt * 14); e.hurt = Math.max(0, e.hurt - dt * 5); e.anim.begin(dt); impact(e, dt, kit); e.anim.end(dt); e.mesh.position.copy(e.pos);
      u.uHit.value = e.hurt * 1.4; const q = Math.max(0, (e.gone - 1.25) / 1.1); u.uPulse.value = Math.max(0, 1 - e.gone * 0.9) + q * 1.6; u.uGone.value = q; if (q > 0) e.mesh.castShadow = false; if (e.gone > 2.35) { e.flung = null; game.scene.remove(e.mesh); fading.splice(i, 1); (spare[e.kind] ||= []).push({ mesh: e.mesh, mat: e.mat, anim: e.anim, type: e.kind, gain: e.gain }); }
    }
    for (let i = tasks.length - 1; i >= 0; i--) { const t = tasks[i]; if (t && t.next(dt).done) { const j = tasks.indexOf(t); if (j >= 0) tasks.splice(j, 1); } }
    for (let i = 0; i < 2; i++) eyes[i] = game.cameras.rigs[i].camera; hero(game); for (const e of live) choose(e.mesh, eyes); for (const e of fading) choose(e.mesh, eyes);
    for (const e of live) if (!e.def.boss) e.before = e.hp;
    links.update(dt); marks.end(dt);
  }
  // Builds every creature this level can call on and draws each once, far below the ground, so nothing is made or compiled in the middle of a fight.
  // Fights already won stay won until the level is finished, through a fall, a trip home or a restart of the game.
  // The list is saved with the game beside job 5's puzzles, save.data.progress[level].fights, so quitting halfway loses nothing. The boss is always fought whole.
  const won = { scene: null, ids: new Set() }, saved = (id) => { const f = game.save?.data.progress?.[id]?.fights; return Array.isArray(f) ? f : []; };
  function keep(id) { if (won.ids.has(id)) return; won.ids.add(id); if (!game.save || !won.scene || game.world.level?.kind !== 'level') return; const all = (game.save.data.progress ||= {}); (all[won.scene] ||= {}).fights = [...won.ids]; game.save.write(); }
  game.events.on('encounter:clear', ({ id }) => keep(id)); game.events.on('level:complete', ({ sceneId } = {}) => { won.ids.clear(); const all = game.save?.data.progress, at = sceneId || won.scene; if (all?.[at]) delete all[at].fights; });
  const eyes = [], now = []; // now: a copy to walk through, because an update may remove someone
  let warming = 0; const warm = [];
  const roam = createRoam(game, kit, spawn);
  function prepare() {
    const L = game.world.level, types = new Set(L.kind === 'home' ? ['husk', 'lanternfox', 'bogknight', 'mirecaller', 'wisp', 'brasshound', 'siege', 'shieldbearer', 'runner'] : ['husk']); for (const e of L.encounters) for (const w of e.waves) for (const g of w) types.add(TYPES[g.type] ? g.type : 'husk');
    const bodies = [...types], great = ROAM[won.scene]; if (great) bodies.push(great.type, great.type); // the great creature, and one more body for the hound's echo, so nothing is built in the middle of a fight
    for (const t of bodies) { const D = TYPES[t]; if (D.boss) { warm.push(D.prepare(game)); continue; } const b = body(t); warm.push(b.mesh); (spare[t] ||= []).push({ ...b, type: t }); } for (const m of warm) { m.position.set(game.players[0].pos.x, -80, game.players[0].pos.z); m.traverse((o) => { o.frustumCulled = false; }); game.scene.add(m); } warming = 4;
  }
  function cool() { for (const m of warm) { m.traverse((o) => { o.frustumCulled = true; }); if (!live.some((e) => e.mesh === m)) game.scene.remove(m); } warm.length = 0; warming = 0; }
  function unload() {
    cool(); roam.clear();
    for (const e of [...live, ...fading]) { game.scene.remove(e.mesh); e.dispose?.(); if (!e.def.boss) (spare[e.kind] ||= []).push({ mesh: e.mesh, mat: e.mat, anim: e.anim, type: e.kind, gain: e.gain }); }
    if (kit.boss) { if (kit.boss.dying) kit.boss.dispose(); kit.boss = null; } TYPES['boss-stag'].cleanup(); live.length = fading.length = tasks.length = 0; encounters = []; links.clear(); marks.clear();
    for (const k in spare) { for (const b of spare[k]) { b.mat.dispose(); b.mesh.skeleton.dispose(); } delete spare[k]; } for (const k in blues) { blues[k].geometry.dispose(); delete blues[k]; }
  }
  return { floorAt: (x, z) => kit.boss?.seals?.floorAt(x, z) ?? null, // height of something to stand on, or null
    get losses() { return TYPES['boss-stag'].memory.losses; }, // tries lost to the current boss, for the quiet offer of help after five
    get roaming() { return roam.creature; }, // the level's great creature: { name, roam: { awake } }
    TYPES, spawn, live, update, unload, marks, allClear: () => encounters.every((e) => e.done), left: () => encounters.filter((e) => !e.done).map((e) => ({ id: e.id, x: e.x, z: e.z, r: e.r, on: e.on })), // fights still to win, for the map and the closed gate
   
    load(id) { if (won.scene !== id) { won.scene = id; won.ids = new Set(saved(id)); } encounters = game.world.level.encounters.map((e) => ({ ...e, at: 0, alive: [], on: false, done: won.ids.has(e.id) })); prepare(); roam.load(id, won.ids.has('roam')); } };
}
