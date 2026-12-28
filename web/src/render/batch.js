// Draws the world's repeated things (trees, stones, plants) one by one instead of cell by cell. For each picture it picks, per tree and
// per stone, full detail, light detail or nothing, and joins every cell that shares a shape into one draw call. The level builder's own
// meshes are left untouched and simply not drawn. Needs nothing from job 2.
import * as THREE from 'three';
const PASSES = 4; // player 1, player 2, shadow, mirror
const m = new THREE.Matrix4(), s = new THREE.Vector3(), p = new THREE.Vector3(), sphere = new THREE.Sphere(), frustum = new THREE.Frustum(), pv = new THREE.Matrix4();

// Leaf cards cannot be simplified by joining points. Far away, fewer and larger cards give the same crown.
function thinCards(g, keepEvery) {
  const idx = g.index, n = g.attributes.position.count, up = new Int32Array(n).map((_, i) => i), find = (a) => { while (up[a] !== a) a = up[a] = up[up[a]]; return a; };
  for (let i = 0; i < idx.count; i += 3) { const a = find(idx.getX(i)); up[find(idx.getX(i + 1))] = a; up[find(idx.getX(i + 2))] = a; }
  const order = new Map(), sum = new Map(), P = g.attributes.position; for (let i = 0; i < n; i++) { const r = find(i); if (!order.has(r)) { order.set(r, order.size); sum.set(r, [0, 0, 0, 0]); } const q = sum.get(r); q[0] += P.getX(i); q[1] += P.getY(i); q[2] += P.getZ(i); q[3]++; }
  const kept = (i) => order.get(find(i)) % keepEvery === 0, grow = Math.sqrt(keepEvery) * 0.98, pos = new Float32Array(n * 3); for (let i = 0; i < n; i++) { const q = sum.get(find(i)), k = kept(i) ? grow : 1; pos[i * 3] = q[0] / q[3] + (P.getX(i) - q[0] / q[3]) * k; pos[i * 3 + 1] = q[1] / q[3] + (P.getY(i) - q[1] / q[3]) * k; pos[i * 3 + 2] = q[2] / q[3] + (P.getZ(i) - q[2] / q[3]) * k; }
  const out = []; for (let i = 0; i < idx.count; i += 3) if (kept(idx.getX(i))) out.push(idx.getX(i), idx.getX(i + 1), idx.getX(i + 2)); const l = new THREE.BufferGeometry(); for (const k in g.attributes) if (k !== 'position') l.setAttribute(k, g.attributes[k]); l.setAttribute('position', new THREE.BufferAttribute(pos, 3)); l.setIndex(n > 65535 ? new THREE.BufferAttribute(new Uint32Array(out), 1) : new THREE.BufferAttribute(new Uint16Array(out), 1)); l.boundingSphere = g.boundingSphere; return l;
}

export function createBatch(game, lod) {
  const root = new THREE.Group(), passes = Array.from({ length: PASSES }, () => { const g = new THREE.Group(); g.visible = false; g.matrixAutoUpdate = false; root.add(g); return g; }), own = []; root.name = 'batches'; root.userData.batched = true; game.scene.add(root); let groups = [], hidden = [], ready = false;
  const api = { on: true, get count() { return groups.length; } };
  function build() {
    ready = true; const by = new Map();
    for (const o of game.world.root.children) {
      if (!o.isInstancedMesh || o.matrixAutoUpdate || o.isSkinnedMesh || o.morphTexture || Array.isArray(o.material) || o.count < 1 || o.userData.moves || o.instanceMatrix.usage !== THREE.StaticDrawUsage) continue; const g = o.geometry, t = (g.index ? g.index.count : g.attributes.position.count) / 3; if (t * o.count < 400 || t < 12) continue;
      let inst = false; for (const k in g.attributes) if (g.attributes[k].isInstancedBufferAttribute) inst = true; if (inst) continue;
      const k = [g.id, o.material.id, o.castShadow, o.receiveShadow, o.layers.mask, o.renderOrder, !!o.instanceColor, o.customDepthMaterial?.id || 0].join(); let e = by.get(k); if (!e) by.set(k, (e = { g, t, o, cells: [], n: 0 })); e.cells.push(o); e.n += o.count;
    }
    for (const e of by.values()) {
      const { g, o } = e, cards = !!g.attributes.sway && g.index, sizes = []; if (!g.boundingSphere) g.computeBoundingSphere(); e.data = new Float32Array(e.n * 16); e.col = o.instanceColor ? new Float32Array(e.n * 3) : null; e.at = new Float32Array(e.n * 4); e.cell = new Uint16Array(e.n); let w = 0, big = 0;
      e.cells.forEach((c, ci) => { c.updateWorldMatrix(true, false); for (let i = 0; i < c.count; i++, w++) { c.getMatrixAt(i, m); m.premultiply(c.matrixWorld); m.toArray(e.data, w * 16); if (e.col) { e.col[w * 3] = c.instanceColor.getX(i); e.col[w * 3 + 1] = c.instanceColor.getY(i); e.col[w * 3 + 2] = c.instanceColor.getZ(i); } s.setFromMatrixScale(m); const k = Math.max(s.x, s.y, s.z); big = Math.max(big, k); p.copy(g.boundingSphere.center).applyMatrix4(m); e.at[w * 4] = p.x; e.at[w * 4 + 1] = p.y; e.at[w * 4 + 2] = p.z; e.at[w * 4 + 3] = g.boundingSphere.radius * k; e.cell[w] = ci; } });
      // detail levels: geometry and the size of the change in metres
      e.levels = [[g, 0]]; if (cards && e.t >= 40) { const a = thinCards(g, 2), b = thinCards(g, 4); own.push(a, b); e.levels.push([a, 0.19], [b, 0.42]); } else if (!cards && e.t >= 60) { let last = e.t; for (const [i, size] of [[2, 0.035], [4, 0.18]]) { const l = lod.level(g, i, big), n = l.index.count / 3; if (n < last * 0.8) { e.levels.push([l, size]); last = n; } } }
      e.proxies = passes.map((group) => e.levels.map(([geo]) => { const x = new THREE.InstancedMesh(geo, o.material, 1); x.instanceMatrix = new THREE.InstancedBufferAttribute(new Float32Array(e.n * 16), 16); x.instanceMatrix.setUsage(THREE.DynamicDrawUsage); if (e.col) { x.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(e.n * 3), 3); x.instanceColor.setUsage(THREE.DynamicDrawUsage); } x.count = 0; x.name = o.name; x.frustumCulled = false; x.matrixAutoUpdate = false; x.castShadow = o.castShadow; x.receiveShadow = o.receiveShadow; x.layers.mask = o.layers.mask; x.renderOrder = o.renderOrder; if (o.customDepthMaterial) x.customDepthMaterial = o.customDepthMaterial; group.add(x); return x; })); groups.push(e);
    }
  }
  // camera: whose view decides what is seen, or null for the shadow map, which takes everything within `reach` of the centre.
  api.use = (pass, camera, eye, px, slack, minSize, reach, eye2 = null, sees = null) => {
    if (!api.on) return; if (!ready) build(); if (camera && !sees) frustum.setFromProjectionMatrix(pv.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse)); passes[pass].visible = true;
    for (const e of groups) { const X = e.proxies[pass], L = e.levels.length; for (let k = 0; k < L; k++) X[k].count = 0; const show = (e.o.castShadow || camera) && (pass !== 3 || e.o.layers.mask & 1); let any = false; for (const c of e.cells) { if (c.visible) any = true; }
      if (show && any) for (let i = 0; i < e.n; i++) { if (!e.cells[e.cell[i]].visible) continue; const a = e.at, x = a[i * 4], y = a[i * 4 + 1], z = a[i * 4 + 2], r = a[i * 4 + 3], d1 = Math.sqrt((x - eye.x) ** 2 + (y - eye.y) ** 2 + (z - eye.z) ** 2), d = eye2 ? Math.min(d1, Math.sqrt((x - eye2.x) ** 2 + (y - eye2.y) ** 2 + (z - eye2.z) ** 2)) : d1; if (reach && d - r > reach) continue; if (d > r && r / d < minSize) continue; if (camera) { sphere.center.set(x, y, z); sphere.radius = r + 0.4; if (sees ? !sees(sphere) : !frustum.intersectsSphere(sphere)) continue; }
        const allow = camera ? Math.max(0.5, d - r) * px * slack : 0.11; let k = L - 1; while (k > 0 && e.levels[k][1] > allow) k--; const q = X[k], n = q.count++, D = q.instanceMatrix.array; for (let j = 0; j < 16; j++) D[n * 16 + j] = e.data[i * 16 + j]; if (e.col) { const C = q.instanceColor.array; C[n * 3] = e.col[i * 3]; C[n * 3 + 1] = e.col[i * 3 + 1]; C[n * 3 + 2] = e.col[i * 3 + 2]; } }
      for (let k = 0; k < L; k++) { const q = X[k]; q.visible = q.count > 0; if (!q.count) continue; q.instanceMatrix.clearUpdateRanges(); q.instanceMatrix.addUpdateRange(0, q.count * 16); q.instanceMatrix.needsUpdate = true; if (q.instanceColor) { q.instanceColor.clearUpdateRanges(); q.instanceColor.addUpdateRange(0, q.count * 3); q.instanceColor.needsUpdate = true; } }
      for (const c of e.cells) if (c.visible) { c.visible = false; hidden.push(c); } }
  };
  api.ready = () => { if (api.on && !ready) build(); };
  api.back = () => { for (const c of hidden) c.visible = true; hidden.length = 0; for (const g of passes) g.visible = false; };
  api.forget = () => { api.back(); for (const e of groups) for (const X of e.proxies) for (const q of X) q.dispose(); for (const g of passes) g.clear(); for (const g of own) g.dispose(); own.length = 0; groups = []; ready = false; };
  return api;
}
