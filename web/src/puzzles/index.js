// Puzzles (job 5). A type is (game, spec, root) => { solved, hint, update(dt), solve(run, put), floorAt?, dispose? }. See README.md.
import * as THREE from 'three';
import { damp } from '../core/art.js';
import { VIEWS } from '../core/cameras.js';
import { createMeet } from './meet.js';
import { createSeals } from './seals.js';
import bells from './types/bells.js';
import clock from './types/clock.js';
import duet from './types/duet.js';
import glyphs from './types/glyphs.js';
import loom from './types/loom.js';
import moons from './types/moons.js';
import rootwire from './types/rootwire.js';
import shadow from './types/shadow.js';
import unwatched from './types/unwatched.js';
import water from './types/water.js';
import engine from './types/engine.js';
import plates from './types/plates.js';
const types = { plates, bells, clock, duet, glyphs, loom, moons, rootwire, shadow, unwatched, water, engine };
// One great machine per level, beside the route. It lights no seal and blocks nothing, so the levels need not know about it.
const ENGINES = { 'r1-l1': { x: 24, z: -36, yaw: 0.6 }, 'r1-l2': { x: 52, z: 3, yaw: -0.5 }, 'r1-l3': { x: 0, z: -7, yaw: 0 } };
export function create(game) {
  let live = [], every = []; const root = new THREE.Group(); root.name = 'puzzles'; game.scene.add(root); const seals = createSeals(game, game.scene), meet = createMeet(game);
  // puzzle:progress says how many stages are finished: { id, stage, of }. stage equals of when it is solved.
  const report = (p) => { const of = p.of || 3, n = p.solved ? of : Math.min(p.stage || 0, of - 1); if (n > p.told) { p.told = n; if (p.kit) p.kit.idle = 0; game.events.emit('puzzle:progress', { id: p.spec.id, stage: n, of }); } };
  // Mirrors redraw everything, so only the big shapes a puzzle marks with `mirror` are reflected. The rest would cost a hundred draw calls for detail nobody sees.
  // From far off only the big shapes are drawn: the console is limited by how many things we draw, not by how large they are.
  // Flat pads and small things cast no shadow: nobody would miss it, and each one is another draw in the shadow pass.
  const SIZE = new THREE.Vector3(), DETAIL = 34, quiet = (g, type) => { g.traverse((o) => { if (!o.isMesh) return; o.name ||= 'puzzle-' + type; if (!o.castShadow) return; const b = o.geometry.boundingBox || (o.geometry.computeBoundingBox(), o.geometry.boundingBox); if (b.max.y - b.min.y < 0.5 || b.getSize(SIZE).length() < 1.1) o.castShadow = false; }); game.render.noReflect?.(g); g.traverse((o) => { if (o.userData.mirror) o.layers.set(0); }); g.userData.small = []; g.traverse((o) => { if (o.isMesh && !o.castShadow && !o.userData.mirror) g.userData.small.push([o, o.layers.mask]); }); g.userData.far = false; };
  // When both players fall the level loads again. What they have already solved stays solved, until they finish the level.
  const kept = new Set(); let place = null, again = [];
  // The same list is saved with the game, so quitting halfway through a level loses nothing: save.data.progress[level].puzzles, cleared when the level is finished.
  const saved = (id) => game.save?.data.progress?.[id]?.puzzles || [], store = () => { if (!game.save || !place) return; const all = (game.save.data.progress ||= {}); (all[place] ||= {}).puzzles = [...kept]; game.save.write(); };
  game.events.on('level:complete', ({ sceneId } = {}) => { kept.clear(); const all = game.save?.data.progress; if (all) delete all[sceneId || place]; });
  // Some puzzles need to be seen whole. While a player is inside one the camera eases back, and returns to the view they chose when they leave.
  const WIDE = { bells: 5, clock: 6.2, duet: 5.2, rootwire: 5.6, shadow: 4.8, water: 4.8, loom: 5, moons: 4.6, glyphs: 4.8, engine: 6.4 }, eased = [false, false];
  const frame = (dt) => { for (let i = 0; i < 2; i++) { const r = game.cameras.rigs[i], q = game.players[i].pos, own = VIEWS?.[r.view | 0]?.dist ?? 3.6; let to = own; for (const p of every) if (!p.solved && (q.x - p.spec.x) ** 2 + (q.z - p.spec.z) ** 2 < 196) to = p.holds?.(i) ? 2.75 : Math.max(own, WIDE[p.spec.type] || 0); if (to === own && !eased[i]) continue; eased[i] = to !== own || Math.abs(r.dist - own) > 0.02; r.dist = eased[i] ? damp(r.dist, to, 2.2, dt) : own; } };
  return {
    // For the interface: what player i can do here now, { b: button, t: text, s?: small text, plain? }, or null.
    action(i) { for (const p of every) { const a = !p.solved && p.kit?.act[i]; if (a) return a; } return null; },
    types, get live() { return live; }, get engine() { return every.find((p) => p.spec.type === 'engine') || null; }, allSolved: () => live.every((p) => p.solved),
    // World height of anything puzzles let you stand on here, or null.
    floorAt(x, z) { let best = null; for (const p of every) { if (!p.floorAt) continue; const s = p.spec, dx = x - s.x, dz = z - s.z; if (dx * dx + dz * dz > 225) continue; const c = Math.cos(s.yaw || 0), k = Math.sin(s.yaw || 0), h = p.floorAt(dx * c - dz * k, dx * k + dz * c); if (h != null) { const y = p.base + h; if (best == null || y > best) best = y; } } return best; },
    load(sceneId) { seals.reset(); meet.enter(sceneId); if (sceneId !== place) { kept.clear(); place = sceneId; for (const id of saved(sceneId)) kept.add(id); } again = []; const E = ENGINES[sceneId]; every = [...game.world.level.puzzles, ...(E ? [{ id: sceneId + '-engine', type: 'engine', level: sceneId, ...E }] : [])].map((spec) => { const g = new THREE.Group(); g.position.set(spec.x, game.world.heightAt(spec.x, spec.z), spec.z); g.rotation.y = spec.yaw || 0; root.add(g); const p = (types[spec.type] || types.plates)(game, spec, g); p.spec = spec; p.base = g.position.y; p.group = g; p.told = 0; quiet(g, spec.type); if (kept.has(spec.id)) { p.skip?.(); if (p.solved) { p.told = p.of || 3; again.push(p); } } return p; }); live = every.filter((p) => p.spec.type !== 'engine'); },
    unload() { seals.clear(); for (const p of every) p.dispose?.(); live = every = []; root.clear(); },
    // Puzzles far from both players rest and are not drawn.
    update(dt) { frame(dt); meet.update(dt, every); seals.update(dt); if (again.length) { const all = again; again = []; all.filter((p) => live.includes(p)).forEach((p, i) => { game.world.heal?.(p.spec.x, p.spec.z, 16); game.events.emit('puzzle:progress', { id: p.spec.id, stage: p.of || 3, of: p.of || 3, kept: true }); game.events.emit('puzzles:seal', { id: p.spec.id, index: i, of: live.length, kept: true, pos: new THREE.Vector3(game.world.level.exit?.x || 0, 0, game.world.level.exit?.z || 0) }); }); } for (const p of every) { let d = 1e9; const reach = p.spec.type === 'engine' ? 130 : 75; for (const q of game.players) d = Math.min(d, Math.hypot(q.pos.x - p.spec.x, q.pos.z - p.spec.z)); p.group.visible = d < reach; const far = d > DETAIL + (p.group.userData.far ? 0 : 3); if (far !== p.group.userData.far) { p.group.userData.far = far; for (const [o, m] of p.group.userData.small) o.layers.mask = far ? 0 : m; } if (d >= reach) continue; const was = p.solved; p.update(dt); report(p); if (!was && p.solved) { kept.add(p.spec.id); store(); if (!live.includes(p)) continue; game.events.emit('puzzle:solved', { id: p.spec.id }); game.world.heal?.(p.spec.x, p.spec.z, 16); seals.send(p.group.position, p.spec.id, live.filter((q) => q.solved).length - 1, live.length); } } },
  };
}
