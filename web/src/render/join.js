// One draw for many fixed pieces. Ruins and ground arrive cut into chunks that share a surface; each chunk used to be its own draw, and
// draws are what the console's processor runs out of. Here every family becomes one mesh with one set of buffers. Unseen chunks are still
// left out and far ones still drawn light: the list of ranges is chosen per picture and handed over in one call (WEBGL_multi_draw).
import * as THREE from 'three';
const FAMILY = /^(ruin-|terrain$|slabs$|caster$)/, LEVELS = [2, 3, 4], CELL = [0.035, 0.08, 0.18], SHADOW_ONLY = 29;
export function createJoin(game, renderer, lod, pair, off) {
  const gl = renderer.getContext(), ext = gl.getExtension('WEBGL_multi_draw'), made = [], frustum = new THREE.Frustum(), pm = new THREE.Matrix4(), eyes = [new THREE.Vector3(), new THREE.Vector3()]; let now = null;
  if (!off) { const plain = gl.drawElements.bind(gl); gl.drawElements = (mode, count, type, start) => {
    if (!now) return plain(mode, count, type, start); const n = now.n, C = now.counts, S = now.starts; if (!n) return;
    if (ext) ext.multiDrawElementsWEBGL(mode, C, 0, type, S, 0, n); else for (let i = 0; i < n; i++) plain(mode, C[i], type, S[i]);
  }; }
  function choose(J, camera, two) { // which chunks, and how light
    const L = lod.now, sees = two ? null : frustum.setFromProjectionMatrix(pm.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse)); let n = 0; const P = J.parts;
    for (let i = 0; i < P.length; i++) {
      const p = P[i]; if (!p.o.visible || (two ? !pair.sees(p.ball) : !sees.intersectsSphere(p.ball))) continue; if (p.top < L.floor) continue;
      let near = p.ball.center.distanceTo(L.a); if (L.b) near = Math.min(near, p.ball.center.distanceTo(L.b)); near = Math.max(0.6, near - p.ball.radius); if (L.skip && p.ball.radius < 20 && p.ball.radius / (near + p.ball.radius) < L.skip) continue;
      const want = L.fixed ? Math.max(L.fixed, near * L.px) : near * L.px * L.slack; let k = 0; while (k < CELL.length && CELL[k] <= want) k++;
      J.counts[n] = p.count[k]; J.starts[n] = p.start[k]; if (J.counts[n]) n++;
    } J.n = n; now = J;
  }
  const done = (r) => { if (!now) return; let real = 0; for (let i = 0; i < now.n; i++) real += now.counts[i]; r.info.render.triangles -= (now.geometry.index.count - real) / 3; if (!now.n) r.info.render.calls--; now = null; }; // honest numbers for the meter
  return {
    get made() { return made.length; },
    build(root) {
      this.clear(); if (off) return; const by = new Map();
      root.updateMatrixWorld(); root.traverse((o) => {
        const g = o.geometry; if (!o.isMesh || o.isInstancedMesh || o.isSkinnedMesh || !FAMILY.test(o.name) || Array.isArray(o.material) || o.material.transparent || !g.index || g.groups.length || o.userData.moves || o.children.length || g.drawRange.count !== Infinity) return;
        const e = o.matrixWorld.elements; for (let i = 0; i < 16; i++) if (Math.abs(e[i] - (i % 5 === 0 ? 1 : 0)) > 1e-6) return;
        const k = [o.material.uuid, o.castShadow, o.receiveShadow, o.layers.mask, o.renderOrder, o.customDepthMaterial?.uuid, ...Object.entries(g.attributes).map(([n, a]) => n + a.itemSize + a.array.constructor.name + a.normalized)].join(); if (!by.has(k)) by.set(k, []); by.get(k).push(o);
      });
      for (const list of by.values()) {
        if (list.length < 2) continue; const first = list[0], G = new THREE.BufferGeometry(), names = Object.keys(first.geometry.attributes); let verts = 0, tris = 0; const parts = [];
        for (const o of list) { const g = o.geometry, forms = [g]; for (const i of LEVELS) forms.push(lod.level(g, i, 1)); for (let i = 1; i < forms.length; i++) if (forms[i].index.count > forms[i - 1].index.count) forms[i] = forms[i - 1]; parts.push({ o, forms, base: verts, start: [], count: [] }); verts += g.attributes.position.count; const seen = new Set(); for (const f of forms) if (!seen.has(f)) { seen.add(f); tris += f.index.count; } }
        for (const n of names) { const a = first.geometry.attributes[n], out = new a.array.constructor(verts * a.itemSize); for (const p of parts) out.set(p.o.geometry.attributes[n].array.subarray(0, p.o.geometry.attributes.position.count * a.itemSize), p.base * a.itemSize); G.setAttribute(n, new THREE.BufferAttribute(out, a.itemSize, a.normalized)); }
        const big = verts > 65535, idx = new (big ? Uint32Array : Uint16Array)(tris), bytes = big ? 4 : 2; let at = 0;
        for (const p of parts) { const done = new Map(); for (const f of p.forms) { if (!done.has(f)) { done.set(f, at); const A = f.index.array, c = f.index.count; for (let i = 0; i < c; i++) idx[at + i] = A[i] + p.base; at += c; } p.start.push(done.get(f) * bytes); p.count.push(f.index.count); }
          const g = p.o.geometry; if (!g.boundingSphere) g.computeBoundingSphere(); if (!g.boundingBox) g.computeBoundingBox(); p.ball = g.boundingSphere.clone(); p.top = g.boundingBox.max.y; p.forms = null; }
        G.setIndex(new THREE.BufferAttribute(idx, 1)); G.userData.noLod = true; G.boundingSphere = new THREE.Sphere(new THREE.Vector3(), 1e5);
        const J = new THREE.Mesh(G, first.material); J.name = 'joined-' + first.name; J.castShadow = first.castShadow; J.receiveShadow = first.receiveShadow; J.layers.mask = first.layers.mask; J.renderOrder = first.renderOrder; J.frustumCulled = J.matrixAutoUpdate = false; if (first.customDepthMaterial) J.customDepthMaterial = first.customDepthMaterial;
        Object.assign(J, { parts, n: 0, counts: new Int32Array(parts.length), starts: new Int32Array(parts.length) }); J.onBeforeRender = (r, s, camera) => choose(J, camera, pair.on); J.onBeforeRender.paired = true; J.onAfterRender = done; J.onBeforeShadow = (r, o, c, shadowCamera) => choose(J, shadowCamera, false); J.onAfterShadow = done;
        for (const o of list) { o.userData.layersWere = o.layers.mask; o.layers.mask = 0; o.userData.batched = true; } root.add(J); made.push(J);
      }
      // Things that only cast shadows are kept out of the picture itself.
      root.traverse((o) => { const m = o.material; if (o.isMesh && o.castShadow && m && !Array.isArray(m) && m.colorWrite === false && m.depthWrite === false && o.layers.mask) o.layers.set(SHADOW_ONLY); });
    },
    clear() { for (const J of made) { J.removeFromParent(); J.geometry.dispose(); for (const p of J.parts) if (p.o.userData.layersWere !== undefined) { p.o.layers.mask = p.o.userData.layersWere; p.o.userData.batched = false; } } made.length = 0; },
  };
}
