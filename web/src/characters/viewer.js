// Turntable for all four classes, under the game's real light. Open /src/characters/viewer.html
// Keys: 1 to 9 states, T outfit tier, M mood, space stops the turning. shoot.mjs drives the same page through window.V.
import * as THREE from 'three';
import { create as createRender } from '../render/index.js';
import { create as createCharacters } from './index.js';
const ids = ['stormbinder', 'bonesinger', 'glasswright', 'tidecaller'], q = new URLSearchParams(location.search);
const player = (i) => ({ index: i, kind: 'player', classId: ids[i], pos: new THREE.Vector3(), vel: new THREE.Vector3(), yaw: 0, grounded: true, state: 'idle', stateTime: 0, hp: 100, maxHp: 100 });
const game = { THREE, scene: new THREE.Scene(), time: 0, dt: 0, test: q.has('test'), canvas: document.getElementById('view'), players: [player(0), player(1)], events: { on() {}, emit() {} }, entities: { nearest: () => null, near: () => [] }, save: { data: { classes: ids.slice(0, 2), upgrades: [{}, {}] } }, world: { level: { kind: 'level', name: 'turntable' }, root: new THREE.Group(), colliders: [], waterLevel: -5, wind: { x: 0.6, z: 0.35, gust: 0.2 }, heightAt: (x, z) => (window.V?.slope ? x * 0.35 * window.V.slope : 0), collide() {} } };
game.scene.add(game.world.root); game.render = createRender(game); game.render.load('turntable');
const floor = new THREE.Mesh(new THREE.PlaneGeometry(400, 400, 1, 1).rotateX(-Math.PI / 2), game.render.material('ground')); floor.receiveShadow = true; game.scene.add(floor);
const chars = createCharacters(game); chars.models.forEach((m) => game.scene.remove(m.group));
const V = (window.V = { THREE, game, ids, cast: [], slope: 0, cams: [],
  // list: [{ id, tier, state, t, x, yaw, speed, fighting, bow }]
  stage(list) { for (const c of V.cast) { game.scene.remove(c.m.group); c.m.dispose(); } V.cast = list.map((o, i) => { const m = chars.build(o.id, o.tier || 1), p = player(0); Object.assign(p, { classId: o.id, state: 'idle', ...o }); m.player = p; p.pos.set(o.x ?? i * 6, 0, 0); p.yaw = o.yaw || 0; m.group.position.copy(p.pos); m.group.rotation.y = p.yaw; game.scene.add(m.group); return { o, m, p }; }); },
  step(dt, each) { game.time += dt; game.dt = dt; for (const c of V.cast) { const { p, m, o } = c; if (p.speed) { p.pos.x += Math.sin(p.yaw) * p.speed * dt; p.pos.z += Math.cos(p.yaw) * p.speed * dt; p.vel.set(Math.sin(p.yaw) * p.speed, 0, Math.cos(p.yaw) * p.speed); } p.stateTime += dt; each?.(c); p.pos.y = p.grounded === false ? p.pos.y : game.world.heightAt(p.pos.x, p.pos.z); m.group.position.copy(p.pos); m.group.rotation.y = p.yaw; m.pose(p.state, p.stateTime, p); } },
  // One view per camera: { who, yaw (0 is face on), pitch, dist, look (height), fov }
  draw(cams, cols = cams.length) { const rows = Math.ceil(cams.length / cols); V.cams.length = cams.length; const views = cams.map((c, i) => { const cam = (V.cams[i] ||= new THREE.PerspectiveCamera(58, 1, 0.1, 900)), k = V.cast[c.who ?? i], a = (c.yaw || 0) + k.p.yaw, d = c.dist || 3.4, e = c.pitch ?? 0.12; cam.fov = c.fov || 40; cam.position.set(k.p.pos.x + Math.sin(a) * Math.cos(e) * d, k.p.pos.y + (c.look ?? 1) + Math.sin(e) * d, k.p.pos.z + Math.cos(a) * Math.cos(e) * d); cam.lookAt(k.p.pos.x, k.p.pos.y + (c.look ?? 1), k.p.pos.z); return { camera: cam, player: i % 2, at: k.p.pos, rect: { x: (i % cols) / cols, y: Math.floor(i / cols) / rows, w: 1 / cols, h: 1 / rows } }; }); for (let i = 0; i < views.length; i += 2) { const two = views.slice(i, i + 2); two.forEach((v, n) => game.players[n].pos.copy(v.at)); if (two.length < 2) game.players[1].pos.copy(two[0].at); game.render.frame(two, i ? 0 : 1 / 30); } return game.render.stats(); },
});
document.getElementById('bar').textContent = '1 idle  2 run  3 to 5 combo  6 heavy  7 cast  8 ultimate  9 dodge  0 downed   T tier   M mood   space stops the turning'; if (q.has('test')) document.getElementById('bar').remove();
if (!q.has('test')) {
  const states = { 1: 'idle', 2: 'run', 3: 'attack1', 4: 'attack2', 5: 'attack3', 6: 'heavy', 7: 'cast1', 8: 'ultimate', 9: 'dodge', 0: 'downed' }, len = { attack1: 0.6, attack2: 0.6, attack3: 0.9, heavy: 1.2, cast1: 0.8, ultimate: 1.4, dodge: 0.6 }, moods = ['day', 'dusk', 'night', 'cave', 'boss']; let tier = 1, spin = 0, turning = true, mood = 0, state = 'idle', last = performance.now();
  const fill = () => V.stage(ids.map((id, i) => ({ id, tier, x: i * 8, state, speed: state === 'run' ? 6.5 : 0, stateTime: 0 }))); fill();
  addEventListener('keydown', (e) => { if (states[e.key]) { state = states[e.key]; for (const c of V.cast) { c.p.state = state; c.p.stateTime = 0; c.p.speed = state === 'run' ? 6.5 : 0; } } if (e.key === 't') { tier = tier % 3 + 1; fill(); } if (e.key === 'm') game.render.setMood(moods[(mood = (mood + 1) % 5)]); if (e.key === ' ') turning = !turning; });
  const loop = (now) => { const dt = Math.min(0.05, (now - last) / 1000); last = now; if (turning) spin += dt * 0.6; V.step(dt, (c) => { if (len[state] && c.p.stateTime > len[state]) c.p.stateTime = 0; }); V.draw(ids.map((_, i) => ({ who: i, yaw: spin, dist: 4.6 }))); requestAnimationFrame(loop); }; requestAnimationFrame(loop);
}
window.ready = true;
