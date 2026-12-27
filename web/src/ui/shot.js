// The live shot behind the title, class select and pause: one camera, one full-screen view, heroes close.
// Every hero is built ahead of time, so changing class only swaps which one is seen.
import { damp, ease } from '../core/art.js';
const LENS = 30, SHOW = [['idle', 3.2], ['attack1', 0.44], ['attack2', 0.42], ['attack3', 0.66], ['idle', 3.6], ['heavy', 0.9]], ACT = [['cast1', 0.75], ['attack3', 0.66]];
export function createShot(S) {
  const { game } = S, T = game.THREE, V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), cam = new T.PerspectiveCamera(LENS, 16 / 9, 0.1, 900), pos = V(), look = V(), to = V(), at = V(), side = V(), full = [{ camera: cam, player: 0, rect: { x: 0, y: 0, w: 1, h: 1 } }], normal = game.cameras.views;
  const cast = {}, slots = [0, 1].map((i) => ({ id: '', slide: 1, dir: 1, yaw: Math.PI, seq: i * 2, list: SHOW, k: 0, fake: null })); let mode = '', time = 0, next = 0, who = 0, glow = 0, lens = LENS, wait = 0, front = false, built = false, apart = 0.7;
  game.cameras.views = () => (mode ? full : normal());
  const spot = (i) => { const s = game.world.level.spawns[0]; return side.set((i ? 1 : -1) * apart, 0, s.z + 10); };
  function make(id) {
    if (cast[id]) return cast[id]; const m = game.characters.build(id, 1); m.group.visible = false; m.group.position.copy(spot(0)); m.group.position.y = game.world.heightAt(side.x, side.z); game.scene.add(m.group); cast[id] = m; return m;
  }
  function wear(i, id, dir = 0) {
    const s = slots[i]; if (s.id === id) return; if (cast[s.id]) cast[s.id].group.visible = false; make(id).group.visible = true; s.id = id; s.dir = dir; s.slide = dir ? 0 : 1; s.fake ||= Object.assign(Object.create(game.players[i]), { pos: V(), vel: V(), yaw: Math.PI, state: 'idle', stateTime: 0, grounded: true, downed: false, fighting: false }); s.fake.classId = id; if (dir) play(i, 'cast1');
  }
  const play = (i, state) => { const s = slots[i]; s.list = ACT; s.k = state === 'cast1' ? 0 : 1; s.fake.state = state; s.fake.stateTime = 0; };
  function heroes(dt) {
    apart = damp(apart, mode === 'select' ? 1.22 : 0.7, 4, dt);
    for (const m of game.characters.models) m.group.visible = false; // the real ones wait until the journey begins
    for (let i = 0; i < 2; i++) {
      const s = slots[i], m = cast[s.id]; if (!m) continue; const p = s.fake; p.stateTime += dt; if (p.stateTime > s.list[s.k][1]) { if (s.list === ACT) { s.list = SHOW; s.k = 0; } else s.k = mode === 'title' ? 0 : (s.k + 1) % SHOW.length; p.state = s.list[s.k][0]; p.stateTime = 0; }
      if (mode === 'select') s.yaw = damp(s.yaw, (i ? -0.32 : 0.32) + s.turn, 5, dt); else s.yaw = damp(s.yaw, Math.PI + (i ? 0.3 : -0.22), 5, dt); s.slide = Math.min(1, s.slide + dt / 0.28); spot(i); const k = 1 - ease.out(s.slide); p.pos.set(side.x + s.dir * k * 0.7, 0, side.z - k * 0.4); p.pos.y = game.world.heightAt(p.pos.x, p.pos.z); p.yaw = s.yaw; m.group.position.copy(p.pos); m.group.rotation.y = s.yaw; m.pose(p.state, p.stateTime, p);
    }
    if ((wait -= dt) <= 0 && !built) { wait = 0.35; const id = Object.keys(game.characters.CLASSES).find((k) => !cast[k]); if (id) make(id); else built = true; } // the rest arrive one at a time
    if (glow > 0) { glow -= dt; game.combat.fx?.update?.(dt); }
  }
  function goal(dt) {
    time += dt; const sway = Math.sin(time * 0.21), breathe = Math.sin(time * 0.33);
    if (mode === 'pause') { const p = game.players[who], a = p.yaw + (front ? 0.42 : 2.62) + sway * 0.16; at.copy(p.pos); at.y += 1.2; to.set(p.pos.x + Math.sin(a) * 4.3, p.pos.y + 1.35 + breathe * 0.08, p.pos.z + Math.cos(a) * 4.3); const free = game.world.clear?.(at, to) ?? 1; if (free < 1) to.sub(at).multiplyScalar(Math.max(0.35, free)).add(at); to.y = Math.max(to.y, game.world.heightAt(to.x, to.z) + 0.35); side.set(Math.cos(a), 0, -Math.sin(a)).multiplyScalar(-0.85); at.add(side); return LENS; }
    spot(0); const z = side.z, y = game.world.heightAt(0, z);
    if (mode === 'select') { to.set(sway * 0.16, y + 1.12 + breathe * 0.04, z + 5.5); at.set(0, y + 0.7, z); return LENS; }
    to.set(-0.7 + sway * 0.3, y + 0.92 + breathe * 0.05, z + 5.1); at.set(-1.26 + sway * 0.12, y + 1.28, z); return 33;
  }
  return {
    get mode() { return mode; }, play, slots,
    set(m, player = 0, face = false) { front = face; const was = mode; if (m === 'pause' && was === 'pause' && player !== who) { who = player; return; } mode = m; who = player; if (!m) return; if (m !== 'pause') { const c = game.save.data.classes; wear(0, c[0]); wear(1, c[1]); slots.forEach((s) => (s.turn = 0)); } if (!was) apart = m === 'select' ? 1.22 : 0.7; if (!was || m === 'pause') { lens = goal(0); pos.copy(to); look.copy(at); } },
    wear, turn(i, a) { slots[i].turn += a; }, flash(i) { const fx = game.combat.fx, p = slots[i].fake; if (!fx) return; fx.ring(p.pos, { kind: 'glyph', color: p.classId, radius: 1.7, life: 1.3 }); fx.burst('aura', p.pos, { color: p.classId, count: 3 }); glow = 1.8; },
    update(dt) { if (!mode) return; if (mode !== 'pause') heroes(dt); const f = goal(dt), k = 3.4; pos.set(damp(pos.x, to.x, k, dt), damp(pos.y, to.y, k, dt), damp(pos.z, to.z, k, dt)); look.set(damp(look.x, at.x, k, dt), damp(look.y, at.y, k, dt), damp(look.z, at.z, k, dt)); lens = damp(lens, f, k, dt); cam.fov = lens; cam.position.copy(pos); cam.lookAt(look); },
    // Hands the scene back. The chosen classes are put on here, behind the loading screen.
    clear() { const heroesOut = mode && mode !== 'pause'; mode = ''; if (!heroesOut && !Object.keys(cast).length) return; for (const k in cast) { game.scene.remove(cast[k].group); cast[k].dispose(); delete cast[k]; } slots.forEach((s) => { s.id = ''; }); built = false; game.combat.fx?.clear?.(); if (game.players.some((p, i) => p.classId !== game.save.data.classes[i])) game.characters.refresh(); for (const m of game.characters.models) m.group.visible = true; },
  };
}
