// Signature moment. Everyone who falls in a raid leaves a seed of light where they fell. At dawn a wave runs out from the Heart and each seed opens
// into a pale flower. Seeds from far down the paths drift home first, so the flowers gather where you can see them. They stay for good, so the meadow around the shrine slowly becomes a map of every night the two of you survived.
import * as THREE from 'three';
import { ease, rng } from '../core/art.js';
import { TAU } from './kit.js';
import { instanced } from './pools.js';
export const MAX = 260, WAVE = 13; // flowers kept, metres per second
const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(0, 0, 0, 'YXZ'), V = new THREE.Vector3(), S = new THREE.Vector3();
// One flower: two leaves, a stem and nine petals, coloured by hand so it is a single small shape.
function bloomShape() {
  const v = [], c = [], tri = (p, q, r, k) => { v.push(...p, ...q, ...r); for (const y of [p, q, r]) c.push(...(k(y))); }, green = () => [0.16, 0.3, 0.12], white = (p) => { const r = Math.min(1, Math.hypot(p[0], p[2]) * 7); return [0.72 + r * 0.3, 1.0, 0.92 + r * 0.05]; }, top = 0.32;
  for (const a of [0, 1.57]) { const x = Math.cos(a) * 0.012, z = Math.sin(a) * 0.012; tri([-x, 0, -z], [x, 0, z], [x * 0.7, top, z * 0.7], green); tri([-x, 0, -z], [x * 0.7, top, z * 0.7], [-x * 0.7, top, -z * 0.7], green); } for (const a of [0.6, 3.5]) { const s = Math.sin(a), k = Math.cos(a); tri([0, 0.02, 0], [s * 0.1 + k * 0.03, 0.09, k * 0.1 - s * 0.03], [s * 0.2, 0.07, k * 0.2], green); tri([0, 0.02, 0], [s * 0.2, 0.07, k * 0.2], [s * 0.1 - k * 0.03, 0.09, k * 0.1 + s * 0.03], green); }
  for (let i = 0; i < 9; i++) { const inner = i > 5, a = inner ? (i - 6) / 3 * TAU + 0.5 : i / 6 * TAU, l = inner ? 0.1 : 0.17, up = inner ? 1.05 : 0.4, w = inner ? 0.035 : 0.052, s = Math.sin(a), k = Math.cos(a), at = (r, side, h) => [s * r + k * side, top + h, k * r - s * side], tip = at(l * Math.cos(up), 0, l * Math.sin(up)), m = l * 0.55 * Math.cos(up), h = l * 0.5 * Math.sin(up); tri([0, top, 0], at(m, w, h), tip, white); tri([0, top, 0], tip, at(m, -w, h), white); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.computeVertexNormals(); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.setIndex([...Array(v.length / 3).keys()]); return g;
}
export function createMemorial(game, base) {
  let draw = null, list = [], seeds = [], bloom = -1; const D = () => game.save.data;
  const put = (f, k) => { const y = game.world.heightAt(f.x, f.z); E.set(Math.sin(f.a * 3) * 0.16, f.a, Math.cos(f.a * 5) * 0.16); draw.set(f.i, M.compose(V.set(f.x, y - 0.02, f.z), Q.setFromEuler(E), S.set(f.s * k, f.s * ease.back(Math.min(1, k)), f.s * k))); };
  const flower = (x, z, i) => { const r = rng(Math.round(x * 71 + z * 193) + i); return { x, z, i, a: r() * TAU, s: 1.25 + r() * 0.8, at: 0, up: 1 }; };
  return {
    get seeds() { return seeds.length; }, get count() { return list.length; }, WAVE,
    load() { draw = instanced({ petal: bloomShape() }, base.surfaces, MAX, base.root); for (const m of draw.list) game.render.noReflect?.(m); list = (D().flowers || []).slice(-MAX).map(([x, z], i) => flower(x / 10, z / 10, i)); for (const f of list) put(f, 1); seeds = []; bloom = -1; },
    unload() { draw?.dispose(); draw = null; list = []; seeds = []; bloom = -1; },
    fell(pos) { if (seeds.length > 59) return; const c = base.heart.e.pos, a = Math.atan2(pos.x - c.x, pos.z - c.z), d = Math.hypot(pos.x - c.x, pos.z - c.z), s = { x: pos.x, z: pos.z, hx: pos.x, hz: pos.z, t: Math.random() * 3 }; if (d > 17 || d < 5) { for (let i = 0; i < 12; i++) { const b = a + (Math.random() - 0.5) * 1.5, r = 5.5 + Math.random() * 11.5; s.hx = c.x + Math.sin(b) * r; s.hz = c.z + Math.cos(b) * r; if (!game.world.level.buildNodes.some((n) => Math.hypot(n.x - s.hx, n.z - s.hz) < 2)) break; } } seeds.push(s); },
    dawn() { const c = base.heart.e.pos; for (const s of seeds) { s.x = s.hx; s.z = s.hz; } D().flowers = [...(D().flowers || []), ...seeds.map((s) => [Math.round(s.x * 10), Math.round(s.z * 10)])].slice(-MAX); for (const s of seeds) { s.x = s.hx; s.z = s.hz; const f = flower(s.x, s.z, list.length % MAX); f.at = Math.hypot(s.x - c.x, s.z - c.z) / WAVE; f.up = 0; if (list.length < MAX) list.push(f); else list[f.i] = f; } bloom = 0; seeds = []; },
    update(dt) {
      if (!draw) return; for (const s of seeds) { const dx = s.hx - s.x, dz = s.hz - s.z, l = Math.hypot(dx, dz); if (l > 0.1) { const v = Math.min(l, 2.4 * dt); s.x += dx / l * v; s.z += dz / l * v; } if ((s.t -= dt) < 0) { s.t = 1.6 + Math.random(); game.combat.fx.burst('aura', V.set(s.x, game.world.heightAt(s.x, s.z) + 0.1, s.z), { color: 'safe' }); } }
      if (bloom < 0) return; bloom += dt; let busy = false; for (const f of list) if (f.up < 1) { busy = true; if (bloom < f.at) continue; if (!f.up) game.combat.fx.burst('heal', V.set(f.x, game.world.heightAt(f.x, f.z) + 0.3, f.z), { count: 0.35, scale: 0.7 }); f.up = Math.min(1, f.up + dt * 0.9); put(f, f.up); } if (!busy) bloom = -1;
    },
  };
}
