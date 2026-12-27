// One mesh per surface for everything at home: the Heart's ring, the bell tree, garden walls, every building and every part of them that moves.
// Each vertex knows its owner, and each owner has a matrix in a small texture, so a hundred moving things cost no extra draw calls.
import * as THREE from 'three';
import { lighter } from '../core/lod.js';
// Two index lists over the same points: `near` with only what the eye would miss taken out, `far` for anything more than about 15 m from both players.
const lists = new WeakMap(), FAR = 15, KEEP = { stone: [0.72, 0.24], bark: [0.7, 0.24], wood: [1, 0.4], brass: [0.6, 0.2], bone: [0.6, 0.3], glow: [0.65, 0.3], ice: [1, 0.6] };
function details(kind, g) {
  if (lists.has(g)) return lists.get(g); const full = g.index.array, k = KEEP[kind], cut = (r, error) => { try { const l = lighter(g, r, { error }), a = l.index.array; return a.length ? Uint32Array.from(a) : full; } catch { return full; } }; let near = full, far = full;
  if (kind === 'leaf') { const keep = []; for (let i = 0; i + 11 < full.length; i += 12) if ((i / 12) % 5 < 3) keep.push(full[i], full[i + 1], full[i + 5], full[i], full[i + 10], full[i + 11]); far = Uint32Array.from(keep); } else if (k && full.length > 90) { near = k[0] < 1 && !g.userData.whole ? cut(k[0], 0.012) : full; far = g.userData.whole ? near : cut(k[1], 0.06); if (far.length > near.length) far = near; }
  const out = [near, far]; lists.set(g, out); return out;
}
const MAX = 256, CASTS = new Set(['stone', 'wood']), V = new THREE.Vector3(), N = new THREE.Matrix3(), I4 = new THREE.Matrix4(), EVERYWHERE = new THREE.Sphere(new THREE.Vector3(), 90);
const HEAD = 'attribute float owner; uniform highp sampler2D uOwn; mat4 ownM(){ int o = int(owner + .5); return mat4(texelFetch(uOwn, ivec2(0, o), 0), texelFetch(uOwn, ivec2(1, o), 0), texelFetch(uOwn, ivec2(2, o), 0), texelFetch(uOwn, ivec2(3, o), 0)); }\n';
// Anything of ours that ends up against the lens melts away, so a wall never fills half the screen.
// The same goes for whatever stands between the camera and its player: a soft round window opens in it.
const WHO = 'varying vec3 vWho; uniform vec3 uWho[2];\n', LENS = '{ vec3 f = -vViewPosition; float q = length(f), t = dot(f, vWho) / max(dot(vWho, vWho), .01), d = length(f - vWho * t) / mix(.5, 1.15, clamp(t, 0., 1.)), keep = smoothstep(.75, 1.7, q); if (t > 0. && t < .86) keep = min(keep, smoothstep(.62, 1., d)); if (keep < 1. && fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(.06711056, .00583715)))) > keep) discard; }';
export function createBatch(game, root, surfaces) {
  const lots = new Map(), data = new Float32Array(MAX * 16), tex = new THREE.DataTexture(data, 4, MAX, THREE.RGBAFormat, THREE.FloatType), own = { value: tex }, who = { value: [new THREE.Vector3(), new THREE.Vector3()] }, taken = new Uint8Array(MAX); for (let i = 0; i < MAX; i++) I4.toArray(data, i * 16); tex.needsUpdate = true; taken[0] = 1;
  // Works after the shared material's own vertex code, so patterns stay glued to the thing that moves.
  function moving(mat, id) { const before = mat.onBeforeCompile, key = mat.customProgramCacheKey?.bind(mat); mat.onBeforeCompile = (s, r) => { before?.call(mat, s, r); s.uniforms.uOwn = own; if (id !== 'depth') s.uniforms.uWho = who; if (id !== 'depth') s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vWho;').replace('#include <clipping_planes_fragment>', '#include <clipping_planes_fragment>\n' + LENS); s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\n' + HEAD + (id === 'depth' ? '' : WHO)).replace('#include <beginnormal_vertex>', '#include <beginnormal_vertex>\nobjectNormal = mat3(ownM()) * objectNormal;').replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed = (ownM() * vec4(transformed, 1.)).xyz;' + (id === 'depth' ? '' : '\n{ vec3 a = (viewMatrix * vec4(uWho[0], 1.)).xyz, b = (viewMatrix * vec4(uWho[1], 1.)).xyz; vWho = dot(a, a) < dot(b, b) ? a : b; }')); }; mat.customProgramCacheKey = () => (key ? key() : '') + 'own' + id; return mat; }
  const depth = moving(new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking }), 'depth');
  // One mesh per surface and no more: on the console each draw call costs far more than the triangles that splitting would save.
  function lot(key, nv, ni) {
    const k = key; let L = lots.get(key); if (L && L.v + nv <= L.capV && L.i + ni <= L.capI) return L; if (L) tidy(key, L); if (L && L.v + nv <= L.capV && L.i + ni <= L.capI) return L;
    const capV = Math.max(L ? L.capV * 2 : 1024, (L?.v || 0) + nv + 512), capI = Math.max(L ? L.capI * 2 : 3072, (L?.i || 0) + ni + 1536), g = new THREE.BufferGeometry(), A = (n, size) => new THREE.BufferAttribute(new Float32Array(n * size), size), a = { position: A(capV, 3), normal: A(capV, 3), color: A(capV, 3), owner: A(capV, 1) }; for (const n in a) g.setAttribute(n, a[n]); g.setIndex(new THREE.BufferAttribute(new Uint32Array(capI), 1));
    if (!L) { L = { v: 0, i: 0, parts: [], mesh: null }; lots.set(key, L); L.mesh = new THREE.Mesh(g, moving(surfaces.own(k), k)); L.mesh.name = 'base-' + k; L.mesh.castShadow = CASTS.has(k); L.mesh.customDepthMaterial = depth; L.mesh.receiveShadow = !surfaces.isGlow(k); L.mesh.frustumCulled = false; { const own = L; L.mesh.onBeforeRender = () => { own.full = false; }; } L.mesh.matrixAutoUpdate = false; if (k !== 'glow') game.render.noReflect?.(L.mesh); root.add(L.mesh); }
    else { const old = L.mesh.geometry; for (const n in a) a[n].array.set(old.attributes[n].array.subarray(0, L.v * a[n].itemSize)); g.index.array.set(old.index.array.subarray(0, L.i)); old.dispose(); L.mesh.geometry = g; } g.boundingSphere = EVERYWHERE; g.userData.noLod = true; L.capV = capV; L.capI = capI; L.full = true; return L;
  }
  // Writes the index again from the lists each part should show now. Small, and only when something changed.
  function reindex(L) { const g = L.mesh.geometry, idx = g.index.array; let i = 0; for (const p of L.parts) { const a = p.lists[p.level]; for (let q = 0; q < a.length; q++) idx[i + q] = a[q] + p.v; p.i = i; p.ni = a.length; i += a.length; } L.i = i; g.index.clearUpdateRanges(); g.index.addUpdateRange(0, i); if (L.full) g.index.clearUpdateRanges(); g.index.needsUpdate = true; g.setDrawRange(0, i); L.dirty = false; }
  // Closes the gaps left by things that were taken away.
  function tidy(k, L) { const at = L.mesh.geometry.attributes; let v = 0; for (const p of L.parts) { if (p.v !== v) for (const n in at) { const s = at[n].itemSize; at[n].array.copyWithin(v * s, p.v * s, (p.v + p.nv) * s); } p.v = v; v += p.nv; } L.v = v; L.full = true; for (const n in at) { at[n].clearUpdateRanges(); at[n].needsUpdate = true; } reindex(L); }
  const things = []; let turn = 0;
  const level = (q) => { const [a, b] = game.players, d = Math.min(Math.hypot(a.pos.x - q.x, a.pos.z - q.z), Math.hypot(b.pos.x - q.x, b.pos.z - q.z)); return d > FAR + (q.level ? -1 : 1) ? 1 : 0; };
  return {
    lots, warm(baked) { for (const k in baked) details(k, baked[k]); },
    // A slot for something that moves. free() gives it back.
    owner() { let i = 1; while (i < MAX - 1 && taken[i]) i++; taken[i] = 1; I4.toArray(data, i * 16); tex.needsUpdate = true; return i; },
    free(i) { if (i) taken[i] = 0; }, set(i, m) { m.toArray(data, i * 16); tex.needsUpdate = true; }, hide(i) { data.fill(0, i * 16, i * 16 + 16); tex.needsUpdate = true; },
    // baked: { surface: geometry }, placed by matrix. Returns a handle for remove(). The geometry is copied, so it can be reused.
    add(baked, matrix, owner = 0, at = null) {
      const h = [], e = matrix.elements, px = at ? at.x : e[12], pz = at ? at.z : e[14], thing = { x: px, z: pz, level: 0, h }; thing.level = level(thing); h.thing = thing; N.getNormalMatrix(matrix);
      for (const kind in baked) {
        const g = baked[kind], k = kind, p = g.attributes.position, n = g.attributes.normal, c = g.attributes.color, two = details(kind, g), L = lot(k, p.count, g.index.count), to = L.mesh.geometry.attributes, idx = L.mesh.geometry.index, a = two[thing.level];
        for (let i = 0; i < p.count; i++) { const o = (L.v + i) * 3; V.fromBufferAttribute(p, i).applyMatrix4(matrix); V.toArray(to.position.array, o); V.fromBufferAttribute(n, i).applyMatrix3(N).normalize(); V.toArray(to.normal.array, o); to.owner.array[L.v + i] = owner; } to.color.array.set(c.array.subarray(0, p.count * 3), L.v * 3); for (let i = 0; i < a.length; i++) idx.array[L.i + i] = a[i] + L.v;
        for (const [b, s, e] of [[to.position, L.v * 3, p.count * 3], [to.normal, L.v * 3, p.count * 3], [to.color, L.v * 3, p.count * 3], [to.owner, L.v, p.count], [idx, L.i, a.length]]) { if (!L.full) b.addUpdateRange(s, e); b.needsUpdate = true; }
        const part = { k, v: L.v, nv: p.count, i: L.i, ni: a.length, lists: two, level: thing.level }; L.parts.push(part); L.v += p.count; L.i += a.length; L.mesh.geometry.setDrawRange(0, L.i); h.push(part);
      } things.push(thing); return h;
    },
    // Looks at a few things each frame and changes their detail as players come and go. At most one surface is written per frame.
    update() { game.players.forEach((p, i) => { who.value[i].copy(p.pos).y += 1.25; }); for (let n = 0; n < 12 && things.length; n++) { const q = things[turn = (turn + 1) % things.length], l = level(q); if (l === q.level) continue; q.level = l; for (const p of q.h) { p.level = l; const L = lots.get(p.k); if (L && p.lists[0] !== p.lists[1]) L.dirty = true; } } for (const L of lots.values()) if (L.dirty) { reindex(L); break; } },
    // A thing that has finished moving gives its slot back and stays where it is. Nothing is rebuilt.
    settle(h) { for (const part of h) { const L = lots.get(part.k), o = L.mesh.geometry.attributes.owner; o.array.fill(0, part.v, part.v + part.nv); if (!L.full) o.addUpdateRange(part.v, part.nv); o.needsUpdate = true; } },
    remove(h) { if (!h) return; if (h.thing) things.splice(things.indexOf(h.thing), 1); const touched = new Set(); for (const part of h) { const L = lots.get(part.k), i = L.parts.indexOf(part); if (i >= 0) { L.parts.splice(i, 1); touched.add(part.k); } } for (const k of touched) tidy(k, lots.get(k)); },
    // Takes many things away with a single tidy.
    removeAll(list) { const touched = new Set(), gone = new Set(list.flat()); for (const h of list) if (h.thing) things.splice(things.indexOf(h.thing), 1); for (const [k, L] of lots) { const n = L.parts.length; L.parts = L.parts.filter((p) => !gone.has(p)); if (L.parts.length !== n) touched.add(k); } for (const k of touched) tidy(k, lots.get(k)); },
    dispose() { for (const L of lots.values()) { root.remove(L.mesh); L.mesh.geometry.dispose(); L.mesh.material.dispose(); } lots.clear(); tex.dispose(); depth.dispose(); },
  };
}
