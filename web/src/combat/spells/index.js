// Casting, targeting and the list of living spell effects. Each class file returns { spell1, spell2, ultimate }.
// A spell is { name, cost, at (seconds until it fires), end, range, cast(player, yaw, target), single?, free?(player) }.
import * as THREE from 'three';
import { flat, wrap, yawTo } from '../util.js';
import { createBlows } from './blows.js';
import { createWoven } from './woven.js';
import { createCombos } from '../combos.js';
import { storm } from './storm.js'; import { bone } from './bone.js'; import { glass } from './glass.js'; import { tide } from './tide.js';
export function createSpells(game, S) {
  const live = [], hits = new Set(); S.kaleidos = new Set(); S.things = { all: new Set(), add(t) { this.all.add(t); return t; }, delete(t) { this.all.delete(t); }, only(kind, owner) { for (const t of this.all) if (t.kind === kind && t.owner === owner) t.over = true; }, /* one of a thing at a time: calling a new one lets the old one go */ find(kind, pos, r, not) { for (const t of this.all) if (t.kind === kind && t.owner !== not && flat(t.pos, pos) < r) return t; return null; } }; S.combo = createCombos(game, S); const hooks = S;
  S.blows = createBlows(S);
  S.actors = { add(a) { live.push(a); return a; } };
  S.hand = (p, out) => p.palm ? out.copy(p.palm) : out.set(p.pos.x + Math.sin(p.yaw) * 0.6, p.pos.y + 1.35, p.pos.z + Math.cos(p.yaw) * 0.6);
  S.ahead = (p, yaw, d) => { const v = new THREE.Vector3(p.pos.x + Math.sin(yaw) * d, 0, p.pos.z + Math.cos(yaw) * d); v.y = game.world.heightAt(v.x, v.z); return v; };
  // Closest foe to straight ahead within a cone. Used by spells and the bow.
  // What the crosshair in the middle of this player's view points at: p.sight = { foe, pos }. A little generous round enemies.
  const ray = new THREE.Vector3(), eye = new THREE.Vector3(), M = new THREE.Vector3(); S.look = (p, range = 46) => {
    const s = (p.sight ||= { foe: null, pos: new THREE.Vector3() }), cam = game.cameras.rigs[p.index].camera; eye.copy(cam.position); cam.getWorldDirection(ray); const past = Math.max(0, (p.pos.x - eye.x) * ray.x + (p.pos.z - eye.z) * ray.z); s.foe = null; let far = range + past;
    for (let t = past + 1; t < far; t += t < 14 ? 0.5 : 1.2) if (eye.y + ray.y * t < game.world.heightAt(eye.x + ray.x * t, eye.z + ray.z * t)) { far = t; break; }
    let best = far + 1.5; const list = game.entities.list; for (let i = 0; i < list.length; i++) { const e = list[i]; if (e.team !== 'enemy' || !e.alive) continue; M.set(e.pos.x - eye.x, 0, e.pos.z - eye.z); const flatLen = Math.hypot(ray.x, ray.z) || 1e-4, t = (M.x * ray.x + M.z * ray.z) / (flatLen * flatLen); if (t < past + 0.4 || t - e.radius > best) continue;
      const side = Math.abs(M.x * ray.z - M.z * ray.x) / flatLen, y = eye.y + ray.y * t - e.pos.y; if (side > e.radius + 0.25 + t * 0.012 || y < -0.5 || y > e.height + 0.4) continue; best = t - e.radius; s.foe = e; s.pos.set(e.pos.x, e.pos.y + Math.max(e.height * 0.2, Math.min(e.height * 0.92, y)), e.pos.z); }
    if (!s.foe) s.pos.copy(eye).addScaledVector(ray, far); return s;
  };
  S.aim = (p, yaw, range, cone = 0.9) => { let best = null, score = Infinity; for (const e of game.entities.near(p.pos, range, 'enemy')) { const off = Math.abs(wrap(yawTo(p.pos, e.pos) - yaw)); if (off > cone) continue; const s = flat(p.pos, e.pos) + off * 12; if (s < score) { score = s; best = e; } } return best; };
  S.markedFoe = (pos, range) => game.entities.near(pos, range, 'enemy').find((e) => S.status.marked(e)) || null;
  S.bestFoe = (pos, range) => S.markedFoe(pos, range) || game.entities.nearest(pos, range, 'enemy');
  S.onPlayerHit = (fn) => { hits.add(fn); return () => hits.delete(fn); };
  // Seconds each ultimate goes on hitting. Until it is over nothing refills the meter, or it would pay for the next one by itself.
  const LASTS = { stormbinder: 8, bonesinger: 5, glasswright: 10, tidecaller: 9 };
  const SETS = { stormbinder: storm(hooks), bonesinger: bone(hooks), glasswright: glass(hooks), tidecaller: tide(hooks) }, STATE = { spell1: 'cast1', spell2: 'cast2', ultimate: 'ultimate' }, WOVEN = createWoven(S), SLOT = { cast1: 'spell1', cast2: 'spell2', ultimate: 'ultimate' };
  // Every ability needs a moment to come back. Fighting well brings it back sooner: see S.hasten.
  for (const c in SETS) for (const slot of ['spell1', 'spell2']) { const a = SETS[c][slot], b = WOVEN[c][slot]; b.cooldown = a.cooldown; a.cooldownLeft = b.cooldownLeft = (p) => (a.free?.(p) ? 0 : p.cool?.[slot] || 0); }
  S.hasten = (p, sec) => { if (!p.cool) return; for (const k of ['spell1', 'spell2']) if (p.cool[k] > 0 && (p.cool[k] = Math.max(0, p.cool[k] - sec)) === 0) ready(p, k); };
  const ready = (p, slot) => { S.fx.ring(p.pos, { color: p.classId, radius: 1.3, life: 0.35, gain: 0.7 }); game.events.emit('spell:ready', { player: p, slot }); };
  function start(p, slot, setState) {
    const woven = p.weave > 0 && slot !== 'ultimate' && !(p.rod && slot === 'spell2'), sp = (woven ? WOVEN : SETS)[p.classId][slot], free = sp.free?.(p), cost = Math.round((sp.cost || 0) * p.mod('cost')); if (slot === 'ultimate') { if (p.ult < p.maxUlt) return false; p.ult = 0; p.ultLock = LASTS[p.classId] * (p.classId === 'bonesinger' ? 1 : p.mod('ultTime')) + 1.5; S.time.slow(0.3, 0.5); S.stage.ultimate(p); S.stage.cue('ultimate.' + p.classId, p.pos, p); if (p.classId === 'stormbinder') S.time.after(0.13, () => S.stage.cue('skytear', p.pos, p)); p.invuln = Math.max(p.invuln, 1.1); game.cameras.shake(p.index, 0.3); } else if (!free) { if (p.cool[slot] > 0 || p.mana < cost) { S.fx.burst('dust', p.pos, { count: 0.3 }); return false; } p.mana -= cost; p.cool[slot] = p.coolMax[slot] = SETS[p.classId][slot].cooldown || 6; }
    p.spell = sp; if (woven) { p.weave = 0; game.events.emit('combat:woven', { player: p, name: sp.name }); game.events.emit('spell:combo', { id: 'woven', name: sp.name, players: [p.index] }); S.fx.ring(p.pos, { kind: 'glyph', color: p.classId, radius: 2, life: 0.8, gain: 1.2 }); }
    S.fx.gather(p, p.classId, slot === 'ultimate' ? 46 : woven ? 26 : 14, sp.at); p.state = ''; setState(p, STATE[slot]); p.struck = 0; const look = S.facing(p);
    const seen = S.look(p).foe; p.castAt = sp.range ? (seen?.alive && flat(p.pos, seen.pos) < sp.range + 4 ? seen : null) || S.aim(p, look, sp.range, 0.6) || S.aim(p, look, sp.range, 1.3) : null; p.castYaw = p.castAt ? yawTo(p.pos, p.castAt.pos) : look; p.yaw = p.castYaw; return true;
  }
  function run(p) {
    const slot = SLOT[p.state], sp = p.spell || SETS[p.classId][slot]; if (p.stateTime >= sp.at && !p.struck) { p.struck = 1; const e = p.castAt?.alive ? p.castAt : null; const lifted = p.pos.y; if (slot === 'ultimate') p.pos.y = S.floorAt(p); sp.cast(p, p.castYaw, e); if (slot === 'ultimate') p.pos.y = lifted; if (!sp.single && slot !== 'ultimate') { p.vel.x -= Math.sin(p.castYaw) * 3.4; p.vel.z -= Math.cos(p.castYaw) * 3.4; } /* it kicks */ p.touch = 6; p.touchHits = 3; S.perks.cast(p); S.arts.flow(p, sp.name); game.events.emit('spell', { player: p, slot: slot === 'ultimate' ? 3 : +slot.slice(-1), name: sp.name });
      if (!sp.single && slot !== 'ultimate' && [...S.kaleidos].some((k) => flat(k.pos, p.pos) < k.r)) for (const a of [-0.7, 0.7]) S.time.after(0.12, () => { S.fx.burst('glass', S.hand(p, new THREE.Vector3()), { count: 0.6 }); sp.cast(p, p.castYaw + a, S.aim(p, p.castYaw + a, sp.range || 0, 0.7) || e); }); }
    return p.stateTime >= sp.end;
  }
  return { SETS, WOVEN, start, run, live, playerHit(t, h) { for (const f of [...hits]) f(t, h); },
    update(dt) { S.combo.update(dt); for (const p of game.players) for (const k of ['spell1', 'spell2']) if (p.cool[k] > 0 && (p.cool[k] -= dt) <= 0) { p.cool[k] = 0; ready(p, k); } for (let i = live.length - 1; i >= 0; i--) { const a = live[i]; if (a.update(dt)) { live.splice(i, 1); a.dispose?.(); } } },
    clear() { for (const a of live.splice(0)) a.dispose?.(); hits.clear(); S.kaleidos.clear(); S.things.all.clear(); S.floors.clear(); S.combo.clear(); } };
}
