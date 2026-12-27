// Builds one skinned mesh out of tubes, blobs and curved sheets, so each creature costs a single draw call.
// Positions are in model space: y up, +z forward, feet at 0. Every bone rests with no rotation, so poses are plain angles.
import * as THREE from 'three';
import { noise } from '../../core/art.js';
const V = (a) => new THREE.Vector3(a[0], a[1], a[2]);
const lerp = (a, b, t) => a + (b - a) * t;

// q scales the detail: 1 is as written. Below 0.5 the smallest pieces are left out, for shadows, mirrors and distance.
export function rigger(q = 1) {
  const few = (n, least) => Math.max(least, Math.round(n * q)), tiny = q < 0.5;
  const bones = [], at = {}, pos = [], col = [], mat = [], si = [], sw = [], idx = [];
  function bone(name, parent, x, y, z) { at[name] = bones.length; bones.push({ name, parent: parent ? at[parent] : -1, p: new THREE.Vector3(x, y, z) }); }
  const c3 = (c) => c || { r: 1, g: 1, b: 1 };
  // m = [roughness, metalness, glow]. glow 0 is none, about 0.3 is thin cracks, 1 is solid light.
  function vert(p, b0, b1, w, c, m) { pos.push(p.x, p.y, p.z); col.push(c.r, c.g, c.b); mat.push(m[0], m[1], m[2] || 0); si.push(at[b0] ?? 0, at[b1] ?? 0, 0, 0); sw.push(1 - w, w, 0, 0); return pos.length / 3 - 1; }
  const mix = (a, b, t, out) => { out.r = lerp(a.r, b.r, t); out.g = lerp(a.g, b.g, t); out.b = lerp(a.b, b.b, t); return out; };

  // o.axis keeps every cross-section level, for walls and drums.
  // pts: [x, y, z, radius, bone, radiusUp?]. The bone changes smoothly from point to point.
  function tube(pts, o = {}) {
    const thin = tiny && pts.every((k) => k[3] < 0.03); if (thin || (tiny && o.small)) return; const sides = few(o.sides || 10, tiny ? 3 : 4), sub = o.closed ? 1 : few(o.sub ?? 3, 1), closed = !!o.closed, m = o.m || [0.85, 0, 0], ca = c3(o.col), cb = o.col2 || ca, tmp = {};
    const curve = new THREE.CatmullRomCurve3(pts.map(V), closed, 'centripetal'), n = (pts.length - (closed ? 0 : 1)) * sub, rows = [];
    const T = new THREE.Vector3(), N = V(o.up || [0, 1, 0]), B = new THREE.Vector3(), P = new THREE.Vector3(), q = new THREE.Vector3();
    for (let i = 0; i <= n; i++) {
      const f = i / sub, k = Math.min(Math.floor(f), pts.length - (closed ? 1 : 2)), t = f - k, a = pts[k], b = pts[(k + 1) % pts.length], u = i / n, s = t * t * (3 - 2 * t);
      curve.getPoint(u, P); if (!closed) { const kk = k / (pts.length - 1), k1 = (k + 1) / (pts.length - 1); curve.getPoint(lerp(kk, k1, t), P); }
      curve.getTangent(Math.min(0.9999, Math.max(0.0001, u)), T); if (o.axis) { T.set(...o.axis); P.set(lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)); } N.addScaledVector(T, -N.dot(T)); if (N.lengthSq() < 1e-6) N.set(0, 0, 1).addScaledVector(T, -T.z); N.normalize(); B.crossVectors(T, N);
      const rx = lerp(a[3], b[3], s), ry = lerp(a[5] ?? a[3], b[5] ?? b[3], s), row = [];
      for (let j = 0; j < sides; j++) {
        const an = (j / sides) * 6.28318, g = o.noise ? 1 + (noise(P.x * 3 + Math.cos(an) * 1.7 + 40, P.y * 3 + Math.sin(an) * 1.7 + P.z * 3 + 40, o.seed || 1) - 0.5) * 2 * o.noise : 1, ridge = o.ridge ? 1 + o.ridge * Math.cos(an * (o.ridges || 5)) : 1;
        q.copy(P).addScaledVector(B, Math.cos(an) * rx * g * ridge).addScaledVector(N, Math.sin(an) * ry * g * ridge);
        const lift = Math.max(0, Math.min(1, ((Math.sin(an) + 1) / 2 - 0.08) / 0.4)), top = lift * lift * (3 - 2 * lift); row.push(vert(q, a[4], b[4], a[4] === b[4] ? 0 : s, mix(cb, ca, o.along ? 1 - u : top, tmp), m));
      }
      rows.push(row);
    }
    for (let i = 0; i < n; i++) for (let j = 0; j < sides; j++) { const a = rows[i][j], b = rows[i][(j + 1) % sides], c = rows[i + 1][j], d = rows[i + 1][(j + 1) % sides]; idx.push(a, c, b, b, c, d); }
    if (!closed) for (const [row, k, flip] of [[rows[0], 0, 1], [rows[n], pts.length - 1, 0]]) { const e = pts[k], c = vert(P.set(e[0], e[1], e[2]), e[4], e[4], 0, k ? cb : ca, m); for (let j = 0; j < sides; j++) { const a = row[j], b = row[(j + 1) % sides]; flip ? idx.push(c, a, b) : idx.push(c, b, a); } }
  }
  const spike = (a, b, r, bn, o = {}) => { const mx = [lerp(a[0], b[0], 0.55) + (o.bend?.[0] || 0), lerp(a[1], b[1], 0.55) + (o.bend?.[1] || 0), lerp(a[2], b[2], 0.55) + (o.bend?.[2] || 0)]; tube([[...a, r, bn], [...mx, r * 0.62, bn], [...b, r * 0.08, bn]], { sides: 6, sub: 2, along: true, ...o }); };

  // A curved surface with thickness. fn(u, v) returns [x, y, z].
  function sheet(nu, nv, fn, o = {}) {
    if (tiny && o.small) return;
    nu = few(nu, o.wrapU ? 5 : 2); nv = few(nv, 2);
    const m = o.m || [0.8, 0, 0], ca = c3(o.col), cb = o.col2 || ca, tmp = {}, th = o.thick ?? 0.03, P = [], N = [], a = new THREE.Vector3(), b = new THREE.Vector3(), wrapU = !!o.wrapU;
    for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) { const u = i / nu, v = j / nv, p = V(fn(u, v)), e = 0.002; a.copy(V(fn(Math.min(1, u + e), v))).sub(V(fn(Math.max(0, u - e), v))); b.copy(V(fn(u, Math.min(1, v + e)))).sub(V(fn(u, Math.max(0, v - e)))); P.push(p); N.push(new THREE.Vector3().crossVectors(a, b).normalize()); }
    const bn = (u, v) => (typeof o.bone === 'function' ? o.bone(u, v) : [o.bone, o.bone, 0]), W = nv + 1, lay = [];
    for (const side of [0, 1]) { const L = []; for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) { const k = i * W + j, u = i / nu, v = j / nv, edge = !wrapU && (i === 0 || i === nu) || j === 0 || j === nv, d = side ? -th * (edge ? 0.55 : 1) : (edge ? -th * 0.45 : 0), [x, y, w] = bn(u, v); L.push(vert(a.copy(P[k]).addScaledVector(N[k], d), x, y, w, mix(ca, cb, o.shade ? o.shade(u, v) : v, tmp), o.edgeM && edge ? o.edgeM : m)); } lay.push(L); }
    const q = (L, i, j, f) => { const A = L[i * W + j], B = L[(i + 1) * W + j], C = L[i * W + j + 1], D = L[(i + 1) * W + j + 1]; f ? idx.push(A, C, B, B, C, D) : idx.push(A, B, C, B, D, C); };
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { q(lay[0], i, j, 0); q(lay[1], i, j, 1); }
    const rim = (k0, k1, f) => { const A = lay[0][k0], B = lay[0][k1], C = lay[1][k0], D = lay[1][k1]; f ? idx.push(A, B, C, B, D, C) : idx.push(A, C, B, B, C, D); };
    for (let i = 0; i < nu; i++) { rim(i * W, (i + 1) * W, 0); rim(i * W + nv, (i + 1) * W + nv, 1); } if (!wrapU) for (let j = 0; j < nv; j++) { rim(j, j + 1, 1); rim(nu * W + j, nu * W + j + 1, 0); }
  }
  // A rounded lump: skull, joint, stone. warp(p) may move each unit-sphere point.
  function blob(c, r, bn, o = {}) {
    if (tiny && r[0] < 0.045 && r[2] < 0.06 && !(o.m?.[2] > 0.95)) return; const nu = few(o.nu || 14, 5), nv = few(o.nv || 9, 3), m = o.m || [0.85, 0, 0], ca = c3(o.col), cb = o.col2 || ca, tmp = {}, p = new THREE.Vector3(), rot = o.rot ? new THREE.Euler(...o.rot) : null, g = [];
    for (let i = 0; i <= nv; i++) { const row = []; for (let j = 0; j < nu; j++) { const th = (i / nv) * Math.PI, ph = (j / nu) * 6.28318; p.set(Math.sin(th) * Math.sin(ph), Math.cos(th), Math.sin(th) * Math.cos(ph)); const top = (p.y + 1) / 2, k = o.noise ? 1 + (noise(p.x * 2 + 9, p.y * 2 + p.z * 2 + 9, o.seed || 3) - 0.5) * 2 * o.noise : 1; const tone = o.warp?.(p); p.set(p.x * r[0] * k, p.y * r[1] * k, p.z * r[2] * k); if (rot) p.applyEuler(rot); p.x += c[0]; p.y += c[1]; p.z += c[2]; row.push(vert(p, bn, bn, 0, mix(cb, ca, typeof tone === 'number' ? tone : top, tmp), m)); } g.push(row); }
    for (let i = 0; i < nv; i++) for (let j = 0; j < nu; j++) { const a = g[i][j], b = g[i + 1][j], d = g[i][(j + 1) % nu], e = g[i + 1][(j + 1) % nu]; idx.push(a, b, d, b, e, d); }
  }
  // An arc of a circle, for machine parts. rot turns the whole ring.
  function ring(c, R, r, bn, o = {}) {
    const n = few(o.n || 24, 7), a0 = o.from || 0, a1 = o.to ?? 6.28318, E = new THREE.Euler(...(o.rot || [0, 0, 0])), pts = [], p = new THREE.Vector3(), full = a1 - a0 > 6.28;
    for (let i = 0; i < (full ? n : n + 1); i++) { const a = a0 + (a1 - a0) * (i / n); p.set(Math.cos(a) * R, Math.sin(a) * R, 0).applyEuler(E); pts.push([p.x + c[0], p.y + c[1], p.z + c[2], r, bn, o.ry ?? r]); }
    p.set(0, 0, 1).applyEuler(E); tube(pts, { sides: 6, sub: 1, closed: full, up: [p.x, p.y, p.z], ...o });
  }
  function geometry() {
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals();
    g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); g.setAttribute('aMat', new THREE.Float32BufferAttribute(mat, 3)); g.setAttribute('aRest', new THREE.Float32BufferAttribute(pos.slice(), 3));
    g.setAttribute('skinIndex', new THREE.Uint8BufferAttribute(si, 4)); g.setAttribute('skinWeight', new THREE.Float32BufferAttribute(sw, 4)); g.computeBoundingSphere(); return g;
  }
  return { bone, tube, spike, sheet, blob, ring, geometry, bones, at, count: () => idx.length / 3 };
}

// Two versions of one creature in the same buffers. ranges.full and ranges.light say which part of the index draws each.
export function blueprint(build, full = 1, light = 0.34) {
  const A = rigger(full), B = rigger(light); build(A); build(B); const g = join(A.geometry(), B.geometry()); return { geometry: g, bones: A.bones, at: A.at };
}
export function join(a, b) {
  const out = new THREE.BufferGeometry(), n = a.attributes.position.count, na = a.index.count, nb = b.index.count; for (const k in a.attributes) { const x = a.attributes[k], y = b.attributes[k], arr = new x.array.constructor(x.array.length + y.array.length); arr.set(x.array); arr.set(y.array, x.array.length); out.setAttribute(k, new THREE.BufferAttribute(arr, x.itemSize)); }
  const idx = new (n + b.attributes.position.count > 65535 ? Uint32Array : Uint16Array)(na + nb); idx.set(a.index.array); for (let i = 0; i < nb; i++) idx[na + i] = b.index.array[i] + n; out.setIndex(new THREE.BufferAttribute(idx, 1)); out.boundingSphere = a.boundingSphere.clone(); out.userData.noLod = true; out.userData.ranges = { full: [0, na], light: [na, nb] }; a.dispose(); b.dispose(); return out;
}
const eye = new THREE.Vector3();
// Called once a frame with the players' cameras: a creature is drawn in full when either camera is near, so one draw can serve both views.
export function choose(mesh, cams) { let d = 1e9; const p = mesh.position; for (const c of cams) { eye.setFromMatrixPosition(c.matrixWorld); d = Math.min(d, eye.distanceTo(p)); } mesh.userData.close = d; }
// Chooses the version just before each draw: full only for a player's own camera within `near` metres. Costs no extra draw calls.
export function levels(mesh, near) {
  const g = mesh.geometry, R = g.userData.ranges, set = (r) => g.setDrawRange(r[0], r[1]); mesh.userData.near = near;
  mesh.onBeforeRender = (r, scene, cam) => { const top = mesh.userData.lead || mesh; set(cam.matrixWorld.elements[13] > (top.userData.waterline ?? -1e3) && (top.userData.close ?? 0) < mesh.userData.near ? R.full : R.light); }; mesh.onBeforeShadow = () => set(R.light); mesh.onAfterShadow = () => set(R.full);
}

// A fresh skeleton and mesh over shared geometry.
export function instance(blue, material) {
  const list = blue.bones.map((b) => { const o = new THREE.Bone(); o.name = b.name; return o; });
  blue.bones.forEach((b, i) => { if (b.parent >= 0) { list[b.parent].add(list[i]); list[i].position.copy(b.p).sub(blue.bones[b.parent].p); } else list[i].position.copy(b.p); });
  const mesh = new THREE.SkinnedMesh(blue.geometry, material); mesh.add(list[0]); mesh.updateMatrixWorld(true); mesh.bind(new THREE.Skeleton(list)); mesh.castShadow = true; mesh.receiveShadow = true; mesh.frustumCulled = true; if (blue.geometry.userData.ranges) levels(mesh, blue.near ?? 14);
  mesh.boundingSphere = blue.geometry.boundingSphere.clone(); mesh.boundingSphere.radius *= 1.35; // three would otherwise recompute this from every vertex
  return { mesh, bones: list, at: blue.at, rest: list.map((b) => b.position.clone()) };
}
