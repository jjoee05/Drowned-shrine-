// Signature moment. Everyone who falls in a raid leaves a seed of light where they fell. At dawn a wave runs out from the Heart and each seed opens
// into a pale flower. Seeds from far down the paths drift home first, so the flowers gather where you can see them. They stay for good, so the meadow around the shrine slowly becomes a map of every night the two of you survived.
import * as THREE from 'three';
import { ease, rng } from '../core/art.js';
import { TAU } from './kit.js';
import { instanced } from './pools.js';
export const MAX = 180, WAVE = 13; // flowers kept, metres per second
const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(0, 0, 0, 'YXZ'), V = new THREE.Vector3(), S = new THREE.Vector3();
// One flower: a thin stem, two leaves, six cupped petals that bend twice, and a small bright heart. Coloured by hand so it is a single small shape.
function bloomShape() {
  const v = [], c = [], top = 0.3, mix = (p, q, t) => p.map((x, i) => x + (q[i] - x) * t), stemC = [0.1, 0.2, 0.08], leafC = [0.16, 0.3, 0.1], base = [0.2, 0.55, 0.5], mid = [0.62, 0.74, 0.86], tip = [0.86, 0.86, 0.92], gold = [1, 0.72, 0.3], tri = (p, q, r, cp, cq, cr) => { v.push(...p, ...q, ...r); c.push(...cp, ...cq, ...cr); };
  for (const a of [0, 1.57]) { const x = Math.cos(a) * 0.009, z = Math.sin(a) * 0.009; tri([-x, 0, -z], [x, 0, z], [0, top, 0], stemC, stemC, leafC); }
  for (const a of [0.6, 3.5]) { const s = Math.sin(a), k = Math.cos(a), m1 = [s * 0.09 + k * 0.022, 0.085, k * 0.09 - s * 0.022], m2 = [s * 0.09 - k * 0.022, 0.085, k * 0.09 + s * 0.022], e = [s * 0.19, 0.05, k * 0.19]; tri([0, 0.015, 0], m1, m2, stemC, leafC, leafC); tri(m1, e, m2, leafC, leafC, leafC); }
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + (i % 2) * 0.12, s = Math.sin(a), k = Math.cos(a), lift = i % 2 ? 0.035 : 0, at = (r, side, h) => [s * r + k * side, top + h + lift, k * r - s * side], o = [0, top - 0.012, 0], l1 = at(0.05, 0.03, 0.035), r1 = at(0.05, -0.03, 0.035), l2 = at(0.1, 0.026, 0.05), r2 = at(0.1, -0.026, 0.05), e = at(0.142, 0, 0.034), cm = mix(base, mid, 0.75); tri(o, l1, r1, base, cm, cm); tri(l1, l2, r1, cm, mid, cm); tri(r1, l2, r2, cm, mid, mid); tri(l2, e, r2, mid, tip, mid); }
  for (let i = 0; i < 3; i++) { const a = i / 3 * TAU, b = a + TAU / 3, r = 0.016, h = top + 0.05; tri([Math.sin(a) * r, h - 0.03, Math.cos(a) * r], [Math.sin(b) * r, h - 0.03, Math.cos(b) * r], [0, h, 0], gold, gold, gold); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.computeVertexNormals(); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.setIndex([...Array(v.length / 3).keys()]); return g;
}
export function createMemorial(game, base) {
  let draw = null, list = [], seeds = [], bloom = -1; const D = () => game.save.data;
  const put = (f, k) => { const y = game.world.heightAt(f.x, f.z); E.set(Math.sin(f.a * 3) * 0.16, f.a, Math.cos(f.a * 5) * 0.16); draw.set(f.i, M.compose(V.set(f.x, y - 0.02, f.z), Q.setFromEuler(E), S.set(f.s * k, f.s * ease.back(Math.min(1, k)), f.s * k))); };
  // Flowers need soil. Anything that would open on paving moves to the nearest earth.
  const soil = (x, z) => { const G = game.world.groundInfo; if (!G) return true; const q = G(x, z); return !base.fort.taken(x, z, 0.4) && q.path < 0.12 && !(q.depth > 0) && !game.world.level.buildNodes.some((n) => Math.hypot(n.x - x, n.z - z) < 1.9); };
  const flower = (x, z, i) => { const r = rng(Math.round(x * 71 + z * 193) + i); if (!soil(x, z)) for (let k = 1; k < 260; k++) { const a = k * 2.4, d = Math.sqrt(k) * 0.75, u = x + Math.cos(a) * d, w = z + Math.sin(a) * d; if (soil(u, w)) { x = u; z = w; break; } } return { x, z, i, a: r() * TAU, s: 1.1 + r() * 0.75, at: 0, up: 1 }; };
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
