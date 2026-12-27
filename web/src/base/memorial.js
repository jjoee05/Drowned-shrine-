// Signature moment. Everyone who falls in a raid leaves a seed of light where they fell. At dawn a wave runs out from the Heart and each seed opens
// into a pale flower. Seeds from far down the paths drift home first, so the flowers gather where you can see them. They stay for good, so the meadow around the shrine slowly becomes a map of every night the two of you survived.
import * as THREE from 'three';
import { ease, rng } from '../core/art.js';
import { bake, sweep, gem, move, TAU, leaves } from './kit.js';
import { instanced } from './pools.js';
export const MAX = 320, WAVE = 13; // flowers kept, metres per second
const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(0, 0, 0, 'YXZ'), V = new THREE.Vector3(), S = new THREE.Vector3();
function petals() { const v = [], n = 6; for (let ring = 0; ring < 2; ring++) for (let i = 0; i < n; i++) { const a = (i + ring * 0.5) / n * TAU, l = 0.17 - ring * 0.04, w = 0.055, up = 0.35 + ring * 0.6, c = Math.cos(a), s = Math.sin(a), pt = (r, side, h) => [c * r - s * side, h, s * r + c * side], b = pt(0.015, 0, 0), t = pt(l * Math.cos(up), 0, l * Math.sin(up) + 0.01), L = pt(l * 0.55, w, l * 0.5 * Math.sin(up) - 0.004), R = pt(l * 0.55, -w, l * 0.5 * Math.sin(up) - 0.004), m = pt(l * 0.5, 0, l * 0.42 * Math.sin(up) - 0.02); v.push(...b, ...L, ...m, ...m, ...L, ...t, ...b, ...m, ...R, ...m, ...t, ...R); } const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.computeVertexNormals(); return g; }
export function createMemorial(game, base) {
  let draw = null, list = [], seeds = [], bloom = -1; const D = () => game.save.data;
  const put = (f, k) => { const y = game.world.heightAt(f.x, f.z); E.set(Math.sin(f.a * 3) * 0.16, f.a, Math.cos(f.a * 5) * 0.16); draw.set(f.i, M.compose(V.set(f.x, y - 0.02, f.z), Q.setFromEuler(E), S.set(f.s * k, f.s * ease.back(Math.min(1, k)), f.s * k))); };
  const flower = (x, z, i) => { const r = rng(Math.round(x * 71 + z * 193) + i); return { x, z, i, a: r() * TAU, s: 1.25 + r() * 0.8, at: 0, up: 1 }; };
  return {
    get seeds() { return seeds.length; }, get count() { return list.length; }, WAVE,
    load() { const p = []; p.push({ kind: 'leaf', geo: sweep([[0, 0, 0], [0.02, 0.14, 0.01], [-0.01, 0.3, 0]], 0.012, { sides: 4, seg: 3 }) }, { kind: 'leaf', geo: move(leaves(4, 0.03, 0.17, 4, 0.1), 0, 0.03, 0) }, { kind: 'bone', geo: move(petals(), -0.01, 0.3, 0, 0.18) }, { kind: 'seam', geo: move(gem(0.05, 0.02, 3), -0.01, 0.31, 0) }); draw = instanced(bake(p, { shade: 0 }), base.surfaces, MAX, base.root, false); for (const m of draw.list) m.castShadow = false; list = (D().flowers || []).slice(-MAX).map(([x, z], i) => flower(x / 10, z / 10, i)); for (const f of list) put(f, 1); seeds = []; bloom = -1; },
    unload() { draw?.dispose(); draw = null; list = []; seeds = []; bloom = -1; },
    fell(pos) { if (seeds.length > 59) return; const c = base.heart.e.pos, a = Math.atan2(pos.x - c.x, pos.z - c.z), d = Math.hypot(pos.x - c.x, pos.z - c.z), s = { x: pos.x, z: pos.z, hx: pos.x, hz: pos.z, t: Math.random() * 3 }; if (d > 17 || d < 5) { for (let i = 0; i < 12; i++) { const b = a + (Math.random() - 0.5) * 1.5, r = 5.5 + Math.random() * 11.5; s.hx = c.x + Math.sin(b) * r; s.hz = c.z + Math.cos(b) * r; if (!game.world.level.buildNodes.some((n) => Math.hypot(n.x - s.hx, n.z - s.hz) < 2)) break; } } seeds.push(s); },
    dawn() { const c = base.heart.e.pos; for (const s of seeds) { s.x = s.hx; s.z = s.hz; } D().flowers = [...(D().flowers || []), ...seeds.map((s) => [Math.round(s.x * 10), Math.round(s.z * 10)])].slice(-MAX); for (const s of seeds) { s.x = s.hx; s.z = s.hz; const f = flower(s.x, s.z, list.length % MAX); f.at = Math.hypot(s.x - c.x, s.z - c.z) / WAVE; f.up = 0; if (list.length < MAX) list.push(f); else list[f.i] = f; } bloom = 0; seeds = []; },
    update(dt) {
      if (!draw) return; for (const s of seeds) { const dx = s.hx - s.x, dz = s.hz - s.z, l = Math.hypot(dx, dz); if (l > 0.1) { const v = Math.min(l, 2.4 * dt); s.x += dx / l * v; s.z += dz / l * v; } if ((s.t -= dt) < 0) { s.t = 1.6 + Math.random(); game.combat.fx.burst('aura', V.set(s.x, game.world.heightAt(s.x, s.z) + 0.1, s.z), { color: 'safe' }); } }
      if (bloom < 0) return; bloom += dt; let busy = false; for (const f of list) if (f.up < 1) { busy = true; if (bloom < f.at) continue; if (!f.up) game.combat.fx.burst('heal', V.set(f.x, game.world.heightAt(f.x, f.z) + 0.3, f.z), { count: 0.35, scale: 0.7 }); f.up = Math.min(1, f.up + dt * 0.9); put(f, f.up); } if (!busy) bloom = -1;
    },
  };
}
