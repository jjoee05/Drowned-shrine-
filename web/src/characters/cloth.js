// Cloth and hair. A sheet is a grid of particles that also act as bones, so the drawn mesh can be as fine as it likes.
// Each particle is pulled softly toward where the body would carry it, which keeps the designed shape at any frame rate.
import * as THREE from 'three';
import { B } from './rig.js';
const X = new THREE.Vector3(), Y = new THREE.Vector3(), Z = new THREE.Vector3(), RX = new THREE.Vector3(), M = new THREE.Matrix4(), ONE = new THREE.Vector3(1, 1, 1);

// spec: { name, cols, rows, closed, rest(u, v) -> [x, y, z], bones(u, v) -> [[bone, weight], ...], shape: pull per second at the top and bottom,
//   gravity, drag, wind, wave (float like seaweed), pins: rows fixed to the body, carry: 0..1 how much air moves along with the body, shell: true for a skirt, which legs push outward and can never cross ('back': only behind; list the legs first in hits), hits: names of colliders }
export function createSheet(spec, rig) {
  const { cols, rows, closed = false } = spec, n = cols * rows, F = () => new Float32Array(n * 3), p = F(), vel = F(), prev = F(), rest = F(), goal = F(), pins = spec.pins ?? 1;
  const U = (i) => (closed ? i / cols : cols > 1 ? i / (cols - 1) : 0.5), T = (j) => j / (rows - 1), at = (i, j) => (j * cols + i) * 3, wrap = (i) => (closed ? (i + cols) % cols : Math.max(0, Math.min(cols - 1, i))), follow = [];
  for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { rest.set(spec.rest(U(i), T(j)), at(i, j)); follow.push(spec.bones(U(i), T(j)).map(([b, w]) => [b, w])); }
  const links = []; const link = (a, b, k) => { const x = rest[a] - rest[b], y = rest[a + 1] - rest[b + 1], z = rest[a + 2] - rest[b + 2]; links.push(a, b, Math.hypot(x, y, z), k); };
  for (let j = 1; j < rows; j++) for (let i = 0; i < cols; i++) { link(at(i, j - 1), at(i, j), 1); if (cols > 1) { if (closed || i < cols - 1) { link(at(i, j), at(wrap(i + 1), j), 0.6); link(at(i, j - 1), at(wrap(i + 1), j), 0.25); } if (closed || i > 0) link(at(i, j - 1), at(wrap(i - 1), j), 0.25); } }
  const L = new Float32Array(links), nl = L.length / 4;
  // Frame at a grid point: y runs down the sheet, x across it.
  function frame(src, i, j, ref, out) {
    const a = at(i, Math.max(0, j - 1)), b = at(i, Math.min(rows - 1, j + 1)), c = at(i, j); Y.set(src[b] - src[a], src[b + 1] - src[a + 1], src[b + 2] - src[a + 2]).normalize();
    if (cols > 1) { const l = at(wrap(i - 1), j), r = at(wrap(i + 1), j); X.set(src[r] - src[l], src[r + 1] - src[l + 1], src[r + 2] - src[l + 2]); } else X.copy(ref);
    X.addScaledVector(Y, -X.dot(Y)); if (X.lengthSq() < 1e-7) X.set(1, 0, 0).addScaledVector(Y, -Y.x); X.normalize(); Z.crossVectors(X, Y); return out.makeBasis(X, Y, Z).setPosition(src[c], src[c + 1], src[c + 2]);
  }
  const refRest = new THREE.Vector3(...(spec.across || [1, 0, 0])), refBone = follow[0][0][0], inv = []; for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) inv.push(frame(rest, i, j, refRest, new THREE.Matrix4()).clone().invert());
  let first = true; const local = F();
  const shell = spec.shell, SN = shell && new Float32Array(n * 2), carry = spec.carry || 0; if (shell) for (let k = 0; k < n; k++) { const l = Math.hypot(rest[k * 3], rest[k * 3 + 2]) || 1; SN[k * 2] = rest[k * 3] / l; SN[k * 2 + 1] = rest[k * 3 + 2] / l; if (shell === 'back' && SN[k * 2 + 1] > -0.25) SN[k * 2] = SN[k * 2 + 1] = 0; } const legN = (spec.hits || []).filter((h) => /thigh|shin|foot/.test(h[0])).length * 9; let wasX = 0, wasZ = 0;
  // A skirt over a skirt: each particle remembers the point of the lower sheet beneath it and never sinks through.
  const over = spec.over, OI = over && new Int32Array(n * 4).fill(-1), OW = over && new Float32Array(n * 4), ON = over && new Float32Array(n * 3); let below = null;
  function layer(sheet) { below = sheet; for (let k = 0; k < n; k++) { const j = Math.floor(k / cols), u = U(k - j * cols), v = T(j), [a, b] = over.at(u, v); sheet.weights(a, b).forEach(([q, w], e) => { OI[k * 4 + e] = q * 3; OW[k * 4 + e] = w; }); const l = Math.hypot(rest[k * 3], rest[k * 3 + 2]) || 1; ON[k * 3] = rest[k * 3] / l; ON[k * 3 + 1] = rest[k * 3 + 2] / l; ON[k * 3 + 2] = over.gap(v); } }
  function lift(s, c) { const b = below.points; for (let k = pins * cols; k < n; k++) { const o = k * 3; let x = 0, z = 0; for (let e = 0; e < 4; e++) { const q = OI[k * 4 + e]; if (q < 0) break; x += b[q] * OW[k * 4 + e]; z += b[q + 2] * OW[k * 4 + e]; } const nx = ON[o] * c + ON[o + 1] * s, nz = ON[o + 1] * c - ON[o] * s, d = ON[o + 2] - (p[o] - x) * nx - (p[o + 2] - z) * nz; if (d > 0) { const m = Math.min(d, 0.3); p[o] += nx * m; p[o + 2] += nz * m; } } }
  const colliders = (spec.hits || []).map((h) => ({ a: B[h[0]], b: B[h[1]], ra: h[2], rb: h[3] ?? h[2] })), nc = colliders.length * 9, K = new Float32Array(nc);
  // body: { x, y, z, sin, cos } of the character's root. Particles live in the world so that they lag behind naturally.
  const used = [...new Set(follow.flat().map((f) => f[0]))], R = new Float32Array(used.length * 12), idx = follow.map((l) => l.map(([b, w]) => [used.indexOf(b) * 12, w])), FI = new Int32Array(n * 3).fill(-1), FW = new Float32Array(n * 3); idx.forEach((l, k) => l.forEach(([b, w], e) => { FI[k * 3 + e] = b; FW[k * 3 + e] = w; }));
  function step(dt, body, wind, time, floor, energy) {
    const { x, y, z, s, c } = body;
    for (let e = 0; e < used.length; e++) { const i = used[e], a = rig.rest[i]; M.compose(rig.pos[i], rig.quat[i], ONE); const m = M.elements, q = e * 12; for (let r = 0; r < 3; r++) { R[q + r * 4] = m[r]; R[q + r * 4 + 1] = m[4 + r]; R[q + r * 4 + 2] = m[8 + r]; R[q + r * 4 + 3] = m[12 + r] - m[r] * a.x - m[4 + r] * a.y - m[8 + r] * a.z; } }
    for (let k = 0; k < n; k++) { // where the body wants each particle, in world space
      const o = k * 3, rx = rest[o], ry = rest[o + 1], rz = rest[o + 2]; let gx = 0, gy = 0, gz = 0;
      for (let e = 0; e < 3; e++) { const q = FI[o + e], w = FW[o + e]; if (q < 0) break; gx += w * (R[q] * rx + R[q + 1] * ry + R[q + 2] * rz + R[q + 3]); gy += w * (R[q + 4] * rx + R[q + 5] * ry + R[q + 6] * rz + R[q + 7]); gz += w * (R[q + 8] * rx + R[q + 9] * ry + R[q + 10] * rz + R[q + 11]); }
      goal[o] = x + gx * c + gz * s; goal[o + 1] = y + gy; goal[o + 2] = z - gx * s + gz * c;
    }
    for (let i = 0; i < colliders.length; i++) { const q = colliders[i], a = rig.pos[q.a], b = rig.pos[q.b], e = i * 9; K[e] = x + a.x * c + a.z * s; K[e + 1] = y + a.y; K[e + 2] = z - a.x * s + a.z * c; K[e + 3] = x + b.x * c + b.z * s - K[e]; K[e + 4] = y + b.y - K[e + 1]; K[e + 5] = z - b.x * s + b.z * c - K[e + 2]; K[e + 6] = 1 / (K[e + 3] ** 2 + K[e + 4] ** 2 + K[e + 5] ** 2 + 1e-6); K[e + 7] = q.ra; K[e + 8] = q.rb - q.ra; }
    if (first || Math.hypot(p[0] - goal[0], p[1] - goal[1], p[2] - goal[2]) > 1.6) { p.set(goal); vel.fill(0); first = false; wasX = x; wasZ = z; }
    if (dt <= 0) return write(body);
    const sub = Math.min(4, Math.max(1, Math.ceil(dt * 62))), h = dt / sub, g = spec.gravity ?? 9.8, windy = spec.wind ?? 1, drag = Math.exp(-(spec.drag ?? 1.6) * h), wave = spec.wave || 0, s0 = spec.shape[0], s1 = spec.shape[1];
    const air = carry * (1 - drag) / dt, airX = (x - wasX) * air, airZ = (z - wasZ) * air; wasX = x; wasZ = z;
    // Everything pinned moves in steps between last frame and this one, so fast turns do not tear.
    for (let q = 1; q <= sub; q++) {
      const f = 1 / (sub - q + 1), tm = time - dt + q * h;
      for (let k = 0; k < n; k++) {
        const o = k * 3, j = Math.floor(k / cols), i = k - j * cols; if (j < pins) { p[o] += (goal[o] - p[o]) * f; p[o + 1] += (goal[o + 1] - p[o + 1]) * f; p[o + 2] += (goal[o + 2] - p[o + 2]) * f; continue; }
        const v = j / (rows - 1), pull = s0 + (s1 - s0) * v, flut = Math.sin(tm * 5.3 + i * 1.3 - j * 1.1) * 0.6 + Math.sin(tm * 9.1 - i * 0.7 - j * 1.7) * 0.4, gust = 0.6 + wind.gust;
        let ax = (goal[o] - p[o]) * pull + wind.x * (gust + flut * 0.55) * 5 * v * windy, ay = (goal[o + 1] - p[o + 1]) * pull - g + flut * 1.2 * v * windy, az = (goal[o + 2] - p[o + 2]) * pull + wind.z * (gust + flut * 0.55) * 5 * v * windy;
        if (wave) { const ph = tm * 1.5 - v * 3.4 + i * (spec.phase ?? 0.55); ax += (Math.sin(ph) * c + Math.cos(ph * 0.8) * s * 0.6) * wave * v; ay += Math.cos(ph * 0.9 + 1) * wave * 0.8 * v; az += (Math.cos(ph * 0.8) * c * 0.6 - Math.sin(ph) * s) * wave * v; }
        if (energy) ay += energy * 16 * v * (0.7 + 0.5 * flut);
        vel[o] = (vel[o] + ax * h) * drag + airX; vel[o + 1] = (vel[o + 1] + ay * h) * drag; vel[o + 2] = (vel[o + 2] + az * h) * drag + airZ;
        const sp = vel[o] * vel[o] + vel[o + 1] * vel[o + 1] + vel[o + 2] * vel[o + 2]; if (sp > 256) { const m = 16 / Math.sqrt(sp); vel[o] *= m; vel[o + 1] *= m; vel[o + 2] *= m; }
        prev[o] = p[o]; prev[o + 1] = p[o + 1]; prev[o + 2] = p[o + 2]; p[o] += vel[o] * h; p[o + 1] += vel[o + 1] * h; p[o + 2] += vel[o + 2] * h;
      }
      for (let it = 0; it < 3; it++) {
        for (let k = 0; k < nl; k++) { const a = L[k * 4], b = L[k * 4 + 1], dx = p[b] - p[a], dy = p[b + 1] - p[a + 1], dz = p[b + 2] - p[a + 2], d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1e-5, pa = a < pins * cols * 3, pb = b < pins * cols * 3; if (pa && pb) continue;
          const e = (d - L[k * 4 + 2]) / d * L[k * 4 + 3], wa = pa ? 0 : pb ? 1 : 0.5, wb = pb ? 0 : pa ? 1 : 0.5; p[a] += dx * e * wa; p[a + 1] += dy * e * wa; p[a + 2] += dz * e * wa; p[b] -= dx * e * wb; p[b + 1] -= dy * e * wb; p[b + 2] -= dz * e * wb; }
        if (it < 2) continue;
        for (let k = pins * cols; k < n; k++) { const o = k * 3;
          for (let q = 0; q < nc; q += 9) { const ax = K[q], ay = K[q + 1], az = K[q + 2], ex = K[q + 3], ey = K[q + 4], ez = K[q + 5]; let t = ((p[o] - ax) * ex + (p[o + 1] - ay) * ey + (p[o + 2] - az) * ez) * K[q + 6]; t = t < 0 ? 0 : t > 1 ? 1 : t; const dx = p[o] - ax - ex * t, dy = p[o + 1] - ay - ey * t, dz = p[o + 2] - az - ez * t, r = K[q + 7] + K[q + 8] * t, d2 = dx * dx + dy * dy + dz * dz; if (shell && q < legN && (SN[k * 2] || SN[k * 2 + 1])) { const nx = SN[k * 2] * c + SN[k * 2 + 1] * s, nz = SN[k * 2 + 1] * c - SN[k * 2] * s, dn = dx * nx + dz * nz, side = r * r - (d2 - dn * dn); if (side > 0 && dn > -0.6) { const m = Math.sqrt(side) - dn; if (m > 0) { p[o] += nx * m; p[o + 2] += nz * m; } } } else if (d2 < r * r && d2 > 1e-8) { const m = r / Math.sqrt(d2) - 1; p[o] += dx * m; p[o + 1] += dy * m; p[o + 2] += dz * m; } }
          if (p[o + 1] < floor + 0.025) p[o + 1] = floor + 0.025; }
      }
      for (let k = pins * cols; k < n; k++) { const o = k * 3; vel[o] = (p[o] - prev[o]) / h; vel[o + 1] = (p[o + 1] - prev[o + 1]) / h; vel[o + 2] = (p[o + 2] - prev[o + 2]) / h; }
    }
    if (below) lift(s, c);
    write(body);
  }
  function write({ x, y, z, s, c }) { for (let k = 0; k < n; k++) { const o = k * 3, dx = p[o] - x, dz = p[o + 2] - z; local[o] = dx * c - dz * s; local[o + 1] = p[o + 1] - y; local[o + 2] = dx * s + dz * c; } }
  function matrices(arr, start) { RX.copy(refRest).applyQuaternion(rig.quat[refBone]); let k = 0; for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++, k++) frame(local, i, j, RX, M).multiply(inv[k]).toArray(arr, (start + k) * 16); }
  // Up to four [particle, weight] pairs for a point on the sheet.
  function weights(u, v, out = []) { out.length = 0; const a = closed ? ((u % 1) + 1) % 1 * cols : Math.max(0, Math.min(1, u)) * (cols - 1), b = Math.max(0, Math.min(1, v)) * (rows - 1), i = Math.min(Math.floor(a), closed ? cols - 1 : Math.max(0, cols - 2)), j = Math.min(Math.floor(b), rows - 2), fu = a - i, fv = b - j; for (const [di, dj, w] of [[0, 0, (1 - fu) * (1 - fv)], [1, 0, fu * (1 - fv)], [0, 1, (1 - fu) * fv], [1, 1, fu * fv]]) if (w > 1e-4) out.push([(j + dj) * cols + wrap(i + di), w]); return out; }
  return { spec, points: p, layer, count: n, step, matrices, weights, shift(dx, dy, dz) { for (let k = 0; k < n; k++) { p[k * 3] += dx; p[k * 3 + 1] += dy; p[k * 3 + 2] += dz; } }, reset() { first = true; } };
}
