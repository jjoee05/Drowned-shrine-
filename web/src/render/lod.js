// Lighter versions of heavy meshes, made automatically for every module. A light version keeps the same points and only draws fewer
// triangles: points that fall in the same small cell are joined. It is used where the difference is about two pixels, and in shadows
// and mirrors, so nobody should be able to see it. Works on skinned bodies and instanced props too.
import * as THREE from 'three';
const CELLS = [0.008, 0.016, 0.035, 0.08, 0.18, 0.4, 1.3, 2.7], MIN = 600, HIDDEN_FX = /^(fx|sky|water|grass)/;
const v = new THREE.Vector3(), M = new Float64Array(2); // M: radius and scale of what was measured last, kept here so that nothing is made per frame

function analyse(g, keepEdges) { // join points at the same place, and find open edges, which must not move or neighbours would show gaps
  const p = g.attributes.position, n = p.count, idx = g.index, m = idx ? idx.count : n, weld = new Int32Array(n), map = new Map(), Q = 5000;
  for (let i = 0; i < n; i++) { const k = Math.round(p.getX(i) * Q) * 73856093 ^ Math.round(p.getY(i) * Q) * 19349663 ^ Math.round(p.getZ(i) * Q) * 83492791; let j = map.get(k); if (j === undefined) map.set(k, (j = i)); else if (Math.abs(p.getX(i) - p.getX(j)) + Math.abs(p.getY(i) - p.getY(j)) + Math.abs(p.getZ(i) - p.getZ(j)) > 1e-3) j = i; weld[i] = j; }
  const lock = new Uint8Array(n), at = idx ? (i) => idx.getX(i) : (i) => i; if (!keepEdges) return { weld, lock, at, m };
  const edge = new Map(); for (let t = 0; t < m; t += 3) for (let e = 0; e < 3; e++) { const a = weld[at(t + e)], b = weld[at(t + (e + 1) % 3)], k = a < b ? a * n + b : b * n + a; edge.set(k, (edge.get(k) || 0) + 1); }
  for (const [k, c] of edge) if (c === 1) { lock[Math.floor(k / n)] = 1; lock[k % n] = 1; } return { weld, lock, at, m };
}
function reduce(g, info, cell) {
  const p = g.attributes.position, nr = g.attributes.normal, n = p.count, { weld, lock, at, m } = info, cells = new Map(), home = new Int32Array(n), reps = new Map(), best = new Map(), rep = new Int32Array(n);
  for (let i = 0; i < n; i++) { const w = weld[i]; if (lock[w]) { home[i] = w; continue; } const k = (Math.floor(p.getX(w) / cell) + 4096) * 67108864 + (Math.floor(p.getY(w) / cell) + 4096) * 8192 + Math.floor(p.getZ(w) / cell) + 4096; let a = cells.get(k); if (a === undefined) cells.set(k, (a = w)); home[i] = a; }
  for (let i = 0; i < n; i++) { const a = home[i]; let f = 0; if (nr) { const x = nr.getX(i), y = nr.getY(i), z = nr.getZ(i), ax = Math.abs(x), ay = Math.abs(y), az = Math.abs(z); f = ax > ay && ax > az ? (x > 0 ? 0 : 1) : ay > az ? (y > 0 ? 2 : 3) : z > 0 ? 4 : 5; } const k = a * 6 + f, d = (p.getX(i) - p.getX(a)) ** 2 + (p.getY(i) - p.getY(a)) ** 2 + (p.getZ(i) - p.getZ(a)) ** 2, b = best.get(k); if (b === undefined || d < b) { best.set(k, d); reps.set(k, i); } rep[i] = k; }
  const out = [], groups = [], src = g.groups.length ? g.groups : [{ start: 0, count: m, materialIndex: 0 }];
  for (const q of src) { const s = out.length, end = Math.min(m, q.start + q.count); for (let t = q.start; t < end; t += 3) { const a = at(t), b = at(t + 1), c = at(t + 2); if (home[a] === home[b] || home[b] === home[c] || home[a] === home[c]) continue; out.push(reps.get(rep[a]), reps.get(rep[b]), reps.get(rep[c])); } groups.push([s, out.length - s, q.materialIndex]); }
  const l = new THREE.BufferGeometry(); for (const k in g.attributes) l.setAttribute(k, g.attributes[k]); for (const k in g.morphAttributes) l.morphAttributes[k] = g.morphAttributes[k]; l.morphTargetsRelative = g.morphTargetsRelative;
  l.setIndex(new THREE.BufferAttribute(n > 65535 ? new Uint32Array(out) : new Uint16Array(out), 1)); if (g.groups.length) for (const q of groups) l.addGroup(...q); l.boundingSphere = g.boundingSphere; l.boundingBox = g.boundingBox; l.userData.lod = true; return l;
}

// The landscape's own tiles: large, unnamed, and shaped only by position and slope.
const isGround = (o) => !o.name && !o.isInstancedMesh && !o.isSkinnedMesh && o.geometry.boundingSphere?.radius > 12 && !o.geometry.attributes.uv && !o.geometry.attributes.color;

export function createLod(game) {
  const known = new WeakMap(), queue = [], list = [], swapped = [], were = [], off = []; let stamp = -999, tick = 0; const api = { on: true, built: 0, ms: 0, now: { a: new THREE.Vector3(), b: null, px: 0, slack: 1, fixed: 0, skip: 0, floor: -1e9 } }, second = new THREE.Vector3();
  const tris = (g) => (g.index ? g.index.count : g.attributes.position?.count || 0) / 3;
  function entry(g) { // levels are made on demand, biggest saving first, a little each frame
    let e = known.get(g); if (e) return e; e = { g, info: null, levels: new Array(CELLS.length).fill(null), asked: 0, dead: tris(g) < MIN || !g.attributes.position || g.userData.noLod || g.userData.lod || g.drawRange.count !== Infinity || g.isInstancedBufferGeometry };
    known.set(g, e); if (!e.dead) g.addEventListener('dispose', () => { for (const l of e.levels) if (l && l !== g) l.dispose(); e.dead = true; }); return e;
  }
  // Only large pieces of ground meet edge to edge, so only they keep their edges fixed.
  function build(e, i, scale) { const t = performance.now(); e.info ||= analyse(e.g, e.ground); const l = reduce(e.g, e.info, CELLS[i] / scale); let prev = e.g; for (let k = i - 1; k >= 0; k--) if (e.levels[k]) { prev = e.levels[k]; break; } if (tris(l) > tris(prev) * 0.85) { l.dispose(); e.levels[i] = prev; } else e.levels[i] = l; api.built++; api.ms += performance.now() - t; }
  const scaleOf = (o) => { const m = o.matrixWorld.elements; return Math.max(1e-3, Math.hypot(m[0], m[1], m[2]), Math.hypot(m[4], m[5], m[6]), Math.hypot(m[8], m[9], m[10])); };
  function refresh() {
    list.length = 0; const visit = (o, transparent) => { if (o.userData.batched) return; if (o.isMesh && o.geometry?.attributes?.position) { const g = o.geometry.userData.lod ? null : o.geometry; if (g) { if (!o.isSkinnedMesh && !o.isInstancedMesh && !g.boundingSphere) g.computeBoundingSphere(); if (o.isInstancedMesh && !o.boundingSphere) o.computeBoundingSphere(); list.push(o); } } const c = o.children; for (let i = 0; i < c.length; i++) visit(c[i]); }; visit(game.scene);
  }
  function measure(o, eye) { // distance to the nearest side, and size
    const b = o.isInstancedMesh ? o.boundingSphere : o.isSkinnedMesh ? null : o.geometry.boundingSphere, s = scaleOf(o); if (!b) { v.setFromMatrixPosition(o.matrixWorld); M[0] = 1.6; } else { v.copy(b.center).applyMatrix4(o.matrixWorld); M[0] = b.radius * s; } M[1] = o.isSkinnedMesh ? 1 : s; return Math.max(0.6, v.distanceTo(eye) - M[0]);
  }
  // Puts light versions in place. eyes: one viewer, or both when they are drawn together. Large pieces of ground bend gently, so a joined cell there changes the shape by far less than its size: they allow 14 times more.
  // floor: anything wholly below this height is left out (what the water hides). px: metres one pixel covers at one metre. slack: pixels of difference allowed. fixed: one cell size for all (shadows).
  api.use = (eyes, px, slack, fixed = 0, skip = 0, floor = -1e9) => {
    { const N = api.now, one = eyes.isVector3 ? eyes : eyes[0], two = eyes.isVector3 ? null : eyes[1]; N.a.copy(one); N.b = two ? second.copy(two) : null; N.px = px; N.slack = slack; N.fixed = fixed; N.skip = skip; N.floor = floor; } // for join.js
    if (!api.on) return; if (++tick - stamp > 40) { stamp = tick; refresh(); }
    for (let n = 0; n < list.length; n++) { const o = list[n]; if (!o.visible) continue; let near = measure(o, eyes.isVector3 ? eyes : eyes[0]); if (!eyes.isVector3 && eyes[1]) { near = Math.min(near, Math.max(0.6, v.distanceTo(eyes[1]) - M[0])); }
      if (skip && o.frustumCulled && M[0] < 20 && M[0] / (near + M[0]) < skip) { o.visible = false; off.push(o); continue; }
      if (floor > -1e8 && !o.isSkinnedMesh && !o.isInstancedMesh && o.frustumCulled && v.y + M[0] > floor) { const g = o.geometry; if (!g.boundingBox) g.computeBoundingBox(); if (o.matrixWorld.elements[5] > 0.99 && o.matrixWorld.elements[13] + g.boundingBox.max.y * M[1] < floor) { o.visible = false; off.push(o); continue; } }
      const e = entry(o.geometry); if (e.dead || HIDDEN_FX.test(o.name)) continue; const want = fixed ? Math.max(fixed, near * px)  : near * px * (o.isSkinnedMesh ? (skip < 0.01 ? 1.15 : slack * 2.2) : isGround(o) ? slack * 14 : slack); let i = -1; while (i + 1 < CELLS.length && CELLS[i + 1] <= want) i++; if (i < 0) continue;
      if (!e.levels[i]) { if (!(e.asked & (1 << i))) { e.asked |= 1 << i; queue.push([e, i, M[1]]); e.ground = isGround(o); } while (i >= 0 && !e.levels[i]) i--; if (i < 0) continue; }
      if (e.levels[i] !== o.geometry) { swapped.push(o); were.push(o.geometry); o.geometry = e.levels[i]; } }
  };
  api.back = () => { for (let i = 0; i < swapped.length; i++) swapped[i].geometry = were[i]; swapped.length = were.length = 0; for (let i = 0; i < off.length; i++) off[i].visible = true; off.length = 0; };
  api.work = (budget) => { const t = performance.now(); while (queue.length && performance.now() - t < budget) { const [e, i, s] = queue.shift(); if (!e.dead) build(e, i, s); } };
  // A light version right now, for the batcher.
  api.level = (g, i, scale) => { const e = entry(g); if (e.dead) return g; if (!e.levels[i]) build(e, i, scale); return e.levels[i]; };
  api.forget = () => { stamp = -999; list.length = queue.length = 0; };
  api.pending = () => queue.length;
  return api;
}
