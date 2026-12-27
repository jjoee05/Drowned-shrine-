// One mesh per surface for everything at home: the Heart's ring, the bell tree, garden walls, every building and every part of them that moves.
// Each vertex knows its owner, and each owner has a matrix in a small texture, so a hundred moving things cost no extra draw calls.
import * as THREE from 'three';
const MAX = 256, CASTS = new Set(['stone', 'bark']), V = new THREE.Vector3(), N = new THREE.Matrix3(), I4 = new THREE.Matrix4();
const HEAD = 'attribute float owner; uniform highp sampler2D uOwn; mat4 ownM(){ int o = int(owner + .5); return mat4(texelFetch(uOwn, ivec2(0, o), 0), texelFetch(uOwn, ivec2(1, o), 0), texelFetch(uOwn, ivec2(2, o), 0), texelFetch(uOwn, ivec2(3, o), 0)); }\n';
export function createBatch(game, root, surfaces) {
  const lots = new Map(), data = new Float32Array(MAX * 16), tex = new THREE.DataTexture(data, 4, MAX, THREE.RGBAFormat, THREE.FloatType), own = { value: tex }, taken = new Uint8Array(MAX); for (let i = 0; i < MAX; i++) I4.toArray(data, i * 16); tex.needsUpdate = true; taken[0] = 1;
  // Works after the shared material's own vertex code, so patterns stay glued to the thing that moves.
  function moving(mat, id) { const before = mat.onBeforeCompile, key = mat.customProgramCacheKey?.bind(mat); mat.onBeforeCompile = (s, r) => { before?.call(mat, s, r); s.uniforms.uOwn = own; s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\n' + HEAD).replace('#include <beginnormal_vertex>', '#include <beginnormal_vertex>\nobjectNormal = mat3(ownM()) * objectNormal;').replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed = (ownM() * vec4(transformed, 1.)).xyz;'); }; mat.customProgramCacheKey = () => (key ? key() : '') + 'own' + id; return mat; }
  const depth = moving(new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking }), 'depth');
  // Stone and bark also cast shadows, so they are split by area: the middle and four quarters. Each view then skips what is behind it.
  const areaOf = (x, z) => (Math.hypot(x, z) < 7 ? 0 : 1 + (x < 0) + 2 * (z < 0));
  function lot(key, nv, ni) {
    const k = key.replace(/\d/, ''), area = key === k ? -1 : +key.at(-1); let L = lots.get(key); if (L && L.v + nv <= L.capV && L.i + ni <= L.capI) return L; if (L) tidy(key, L); if (L && L.v + nv <= L.capV && L.i + ni <= L.capI) return L;
    const capV = Math.max(L ? L.capV * 2 : 1024, (L?.v || 0) + nv + 512), capI = Math.max(L ? L.capI * 2 : 3072, (L?.i || 0) + ni + 1536), g = new THREE.BufferGeometry(), A = (n, size) => new THREE.BufferAttribute(new Float32Array(n * size), size), a = { position: A(capV, 3), normal: A(capV, 3), color: A(capV, 3), owner: A(capV, 1) }; for (const n in a) g.setAttribute(n, a[n]); g.setIndex(new THREE.BufferAttribute(new Uint32Array(capI), 1));
    if (!L) { L = { v: 0, i: 0, parts: [], mesh: null }; lots.set(key, L); L.mesh = new THREE.Mesh(g, moving(surfaces.own(k), k)); L.mesh.name = 'base-' + k; L.mesh.castShadow = CASTS.has(k); L.mesh.customDepthMaterial = depth; L.mesh.receiveShadow = !surfaces.isGlow(k); L.mesh.frustumCulled = area >= 0; { const own = L; L.mesh.onBeforeRender = () => { own.full = false; }; } L.mesh.matrixAutoUpdate = false; if (key !== 'stone0' && k !== 'glow') game.render.noReflect?.(L.mesh); root.add(L.mesh); }
    else { const old = L.mesh.geometry; for (const n in a) a[n].array.set(old.attributes[n].array.subarray(0, L.v * a[n].itemSize)); g.index.array.set(old.index.array.subarray(0, L.i)); old.dispose(); L.mesh.geometry = g; } L.box ||= new THREE.Box3(); g.boundingSphere = L.ball ||= new THREE.Sphere(); g.userData.noLod = true; L.capV = capV; L.capI = capI; L.full = true; return L;
  }
  // Closes the gaps left by things that were taken away.
  function tidy(k, L) { const g = L.mesh.geometry, at = g.attributes, idx = g.index.array; let v = 0, i = 0; for (const p of L.parts) { if (p.v !== v || p.i !== i) { for (const n in at) { const s = at[n].itemSize; at[n].array.copyWithin(v * s, p.v * s, (p.v + p.nv) * s); } const d = v - p.v; for (let q = 0; q < p.ni; q++) idx[i + q] = idx[p.i + q] + d; } p.v = v; p.i = i; v += p.nv; i += p.ni; } L.v = v; L.i = i; L.full = true; for (const n in at) at[n].clearUpdateRanges(); g.index.clearUpdateRanges(); for (const n in at) at[n].needsUpdate = true; g.index.needsUpdate = true; g.setDrawRange(0, i); }
  return {
    lots,
    // A slot for something that moves. free() gives it back.
    owner() { let i = 1; while (i < MAX - 1 && taken[i]) i++; taken[i] = 1; I4.toArray(data, i * 16); tex.needsUpdate = true; return i; },
    free(i) { if (i) taken[i] = 0; }, set(i, m) { m.toArray(data, i * 16); tex.needsUpdate = true; }, hide(i) { data.fill(0, i * 16, i * 16 + 16); tex.needsUpdate = true; },
    // baked: { surface: geometry }, placed by matrix. Returns a handle for remove(). The geometry is copied, so it can be reused.
    add(baked, matrix, owner = 0, at = null) {
      const h = [], e = matrix.elements, area = at ? areaOf(at.x, at.z) : areaOf(e[12], e[14]); N.getNormalMatrix(matrix); for (const kind in baked) { const g = baked[kind], k = CASTS.has(kind) ? kind + area : kind, p = g.attributes.position, n = g.attributes.normal, c = g.attributes.color, x = g.index, L = lot(k, p.count, x.count), to = L.mesh.geometry.attributes, idx = L.mesh.geometry.index; for (let i = 0; i < p.count; i++) { const o = (L.v + i) * 3; V.fromBufferAttribute(p, i).applyMatrix4(matrix); V.toArray(to.position.array, o); V.fromBufferAttribute(n, i).applyMatrix3(N).normalize(); V.toArray(to.normal.array, o); to.owner.array[L.v + i] = owner; } to.color.array.set(c.array.subarray(0, p.count * 3), L.v * 3); for (let i = 0; i < x.count; i++) idx.array[L.i + i] = x.array[i] + L.v;
        L.box.expandByPoint(V.set((at ? at.x : e[12]) - 2, 0, (at ? at.z : e[14]) - 2)); L.box.expandByPoint(V.set(V.x + 4, 5, V.z + 4)); L.box.getBoundingSphere(L.ball);
        const part = { k, v: L.v, nv: p.count, i: L.i, ni: x.count }; for (const [a, s, e] of [[to.position, L.v * 3, p.count * 3], [to.normal, L.v * 3, p.count * 3], [to.color, L.v * 3, p.count * 3], [to.owner, L.v, p.count], [idx, L.i, x.count]]) { if (!L.full) a.addUpdateRange(s, e); a.needsUpdate = true; } L.parts.push(part); L.v += p.count; L.i += x.count; L.mesh.geometry.setDrawRange(0, L.i); h.push(part); } return h; },
    remove(h) { if (!h) return; const touched = new Set(); for (const part of h) { const L = lots.get(part.k), i = L.parts.indexOf(part); if (i >= 0) { L.parts.splice(i, 1); touched.add(part.k); } } for (const k of touched) tidy(k, lots.get(k)); },
    dispose() { for (const L of lots.values()) { root.remove(L.mesh); L.mesh.geometry.dispose(); L.mesh.material.dispose(); } lots.clear(); tex.dispose(); depth.dispose(); },
  };
}
