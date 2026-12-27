// Cloth and hair that cannot fail. Nothing here is simulated point by point: every frame each sheet is laid out afresh from the pose,
// row by row from where it is sewn on. Three things shape it, in this order:
//   1. the body carries it (the designed shape, moved by the bones it hangs on),
//   2. it leans: speed, turning, wind and gravity tilt each row by a limited angle, softened by one spring per row, so it trails and settles,
//   3. the body pushes it out, at once, and lets it back slowly: each point has an outward direction and must stay beyond everything the body has on that side.
// Step 3 comes last and is exact, so legs, arms and trunk stay covered at any frame rate, and a jump in place or time cannot tear it.
import * as THREE from 'three';
import { B } from './rig.js';
const sin = Math.sin, sqrt = Math.sqrt, abs = Math.abs;

/* spec: { name, cols, rows, closed, rest(u, v) -> [x, y, z], bones(u, v) -> [[bone, weight], ...] (up to 3), pins: rows fixed to the body,
   frame: the bone whose space it lives in, axis: [from, to] bones that it wraps round or hangs along (default straight down),
   lean: how far speed and wind tilt it, max: steepest tilt (tangent), hang: 0..1 how much gravity straightens it when the body bends, hold: 0..1 pull back to the designed shape,
   quick: spring speed at the top and bottom, wind, wave (floats like seaweed), phase, lift (power raises it), rope: hangs freely from a held thing,
   hits: [bone, bone, radius, radius, below] body parts it covers; below: how steeply it falls back in beneath them, part: smallest angle from the front at which the outward direction is taken, so an open front slides aside,
   solids: body parts that push it from outside, over: { spec, at, gap } the sheet it lies on } */
export function createSheet(spec, rig) {
  const { cols, rows, closed = false } = spec, n = cols * rows, F = (k = 3) => new Float32Array(n * k), rest = F(), p = F(), out = F(), N = F(), E = new Float32Array(n), pins = spec.pins ?? 1, frameBone = B[spec.frame || 'hips'];
  const U = (i) => (closed ? i / cols : cols > 1 ? i / (cols - 1) : 0.5), V = (j) => j / (rows - 1), wrap = (i) => (closed ? (i + cols) % cols : Math.max(0, Math.min(cols - 1, i))), at = (i, j) => (j * cols + i) * 3, follow = [];
  for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { rest.set(spec.rest(U(i), V(j)), at(i, j)); follow.push(spec.bones(U(i), V(j)).filter((q) => q[1] > 1e-4).flatMap(([b, w]) => (b === B.hips && !j ? [[b, w * 0.2], [B.spine, w * 0.8]] : [[b, w]]))); } // the waist bends with the back
  const used = [...new Set(follow.flat().map((f) => f[0]))], nb = used.length, R = new Float32Array(nb * 12), FI = new Int32Array(n * 3).fill(-1), FW = F(); follow.forEach((l, k) => l.forEach(([b, w], e) => { FI[k * 3 + e] = used.indexOf(b) * 12; FW[k * 3 + e] = w; }));
  // The line it hangs along, and for each point the way out from that line.
  const f0 = rig.rest[frameBone], ax = new THREE.Vector3(0, -1, 0), o0 = new THREE.Vector3(0, f0.y, 0); if (spec.axis) { o0.copy(rig.rest[B[spec.axis[0]]]); ax.copy(rig.rest[B[spec.axis[1]]]).sub(o0).normalize(); }
  const AX = ax.x, AY = ax.y, AZ = ax.z, t = new THREE.Vector3(), reach = new Float32Array(n), len = new Float32Array(n), amp = new Float32Array(rows), sag = new Float32Array(rows);
  for (let k = 0; k < n; k++) { const o = k * 3; t.set(rest[o], rest[o + 1], rest[o + 2]).sub(o0); t.addScaledVector(ax, -t.dot(ax)); reach[k] = t.length(); if (spec.part) { const a = Math.atan2(t.x, t.z), b = Math.sign(a || 1) * Math.max(abs(a), spec.part); t.set(sin(b), 0, Math.cos(b)); } t.normalize(); N[o] = t.x; N[o + 1] = t.y; N[o + 2] = t.z; if (k >= cols) len[k] = Math.hypot(rest[o] - rest[o - cols * 3], rest[o + 1] - rest[o + 1 - cols * 3], rest[o + 2] - rest[o + 2 - cols * 3]); }
  const soft = (x) => x * x * (3 - 2 * x); for (let j = 0; j < rows; j++) { amp[j] = (spec.lean ?? 1) * Math.min(1, 0.25 + V(j) * 1.1); sag[j] = (spec.hang ?? 0.6) * (spec.rope ? soft(Math.min(1, V(j) * 3)) : Math.min(1, 0.4 + V(j))); }
  // Body parts it covers, as balls close enough together to read as limbs.
  const balls = []; for (const [a, b, ra, rb = ra, below = 0.3] of spec.hits || []) { const l = rig.rest[B[a]].distanceTo(rig.rest[B[b]]), c = a === b ? 1 : Math.max(2, Math.ceil(l / 0.13) + 1); for (let i = 0; i < c; i++) { const q = c > 1 ? i / (c - 1) : 0; balls.push([B[a], B[b], q, ra + (rb - ra) * q, below]); } }
  const nh = balls.length, HA = Int32Array.from(balls, (q) => q[0]), HB = Int32Array.from(balls, (q) => q[1]), HT = Float32Array.from(balls, (q) => q[2]), HR = Float32Array.from(balls, (q) => q[3]), HD = Float32Array.from(balls, (q) => q[4]), C = new Float32Array(nh * 4);
  const solids = (spec.solids || []).map(([a, b, ra, rb = ra]) => [B[a], B[b], ra, rb]), ns = solids.length, K = new Float32Array(ns * 9);
  // Frames: y runs down the sheet, x across it. The inverse resting frame turns a moved frame into a bone matrix.
  const ref = new THREE.Vector3(...(spec.across || [1, 0, 0])), inv = new Float32Array(n * 12), J = new Float32Array(12);
  const LI = new Int32Array(n * 4); for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { const k = (j * cols + i) * 4; LI[k] = at(i, Math.max(0, j - 1)); LI[k + 1] = at(i, Math.min(rows - 1, j + 1)); LI[k + 2] = at(wrap(i - 1), j); LI[k + 3] = at(wrap(i + 1), j); }
  function frame(S, k, rx, ry, rz) {
    const q = k * 4, a = LI[q], b = LI[q + 1], l = LI[q + 2], r = LI[q + 3]; let yx = S[b] - S[a], yy = S[b + 1] - S[a + 1], yz = S[b + 2] - S[a + 2], d = 1 / (sqrt(yx * yx + yy * yy + yz * yz) || 1); yx *= d; yy *= d; yz *= d;
    let x = rx, y = ry, z = rz; if (cols > 1) { x = S[r] - S[l]; y = S[r + 1] - S[l + 1]; z = S[r + 2] - S[l + 2]; } d = x * yx + y * yy + z * yz; x -= yx * d; y -= yy * d; z -= yz * d; d = x * x + y * y + z * z; if (d < 1e-8) { x = 1 - yx * yx; y = -yy * yx; z = -yz * yx; d = x * x + y * y + z * z; if (d < 1e-8) { x = 0; y = 0; z = 1; d = 1; } } d = 1 / sqrt(d); x *= d; y *= d; z *= d;
    J[0] = x; J[1] = y; J[2] = z; J[3] = yx; J[4] = yy; J[5] = yz; J[6] = y * yz - z * yy; J[7] = z * yx - x * yz; J[8] = x * yy - y * yx;
  }
  for (let k = 0; k < n; k++) { frame(rest, k, ref.x, ref.y, ref.z); const x = rest[k * 3], y = rest[k * 3 + 1], z = rest[k * 3 + 2], q = k * 12; for (let c = 0; c < 3; c++) { inv[q + c] = J[c * 3]; inv[q + 3 + c] = J[c * 3 + 1]; inv[q + 6 + c] = J[c * 3 + 2]; inv[q + 9 + c] = -(J[c * 3] * x + J[c * 3 + 1] * y + J[c * 3 + 2] * z); } }
  // A sheet over a sheet: each point remembers the place beneath it.
  const over = spec.over, OI = over && new Int32Array(n * 4).fill(-1), OW = over && F(4), gap = over && new Float32Array(n); let below = null;
  function layer(sheet) { below = sheet; for (let k = 0; k < n; k++) { const j = Math.floor(k / cols), [a, b] = over.at(U(k - j * cols), V(j)); gap[k] = over.gap(V(j)); sheet.weights(a, b).forEach(([q, w], e) => { OI[k * 4 + e] = q * 3; OW[k * 4 + e] = w; }); } }

  // One spring per row and channel: lean along x, y, z in the world, and turning.
  const X = new Float32Array(rows * 4), XV = new Float32Array(rows * 4), T4 = new Float32Array(4), pull = new Float32Array(3); let first = true, px = 0, py = 0, pz = 0, ps = 0, pc = 1;
  const q0 = spec.quick?.[0] ?? 14, q1 = spec.quick?.[1] ?? 7, most = spec.max ?? 0.6, windy = spec.wind ?? 1, wave = spec.wave || 0, phase = spec.phase ?? 0.55, hold = spec.hold ?? 0.2, flutter = spec.flutter ?? 0.05, billow = spec.billow ?? 0.06;
  // body: { x, y, z, s, c } of the character's root, skin: the finished bone matrices of the skeleton.
  function step(dt, body, wind, time, floor, energy, skin) {
    const { x: bx, y: by, z: bz, s, c } = body, fp = rig.pos[frameBone], fq = rig.quat[frameBone], ox = fp.x, oy = fp.y, oz = fp.z, qx = fq.x, qy = fq.y, qz = fq.z, qw = fq.w;
    const r0 = 1 - 2 * (qy * qy + qz * qz), r1 = 2 * (qx * qy - qz * qw), r2 = 2 * (qx * qz + qy * qw), r3 = 2 * (qx * qy + qz * qw), r4 = 1 - 2 * (qx * qx + qz * qz), r5 = 2 * (qy * qz - qx * qw), r6 = 2 * (qx * qz - qy * qw), r7 = 2 * (qy * qz + qx * qw), r8 = 1 - 2 * (qx * qx + qy * qy);
    // How the frame moves through the world.
    const wx = bx + ox * c + oz * s, wy = by + oy, wz = bz - ox * s + oz * c; if (first) { px = wx; py = wy; pz = wz; ps = s; pc = c; X.fill(0); XV.fill(0); E.fill(0); first = false; }
    if (dt > 0) {
      let vx = (wx - px) / dt, vy = (wy - py) / dt, vz = (wz - pz) / dt, w = (s * pc - c * ps) / dt; const v2 = vx * vx + vy * vy + vz * vz; if (v2 > 900) vx = vy = vz = 0; else if (v2 > 100) { const m = 10 / sqrt(v2); vx *= m; vy *= m; vz *= m; } w = w > 9 ? 9 : w < -9 ? -9 : w; px = wx; py = wy; pz = wz; ps = s; pc = c;
      const g = (0.10 + wind.gust * 0.12) * windy; T4[0] = wind.x * g - vx * 0.085; T4[1] = -vy * 0.085; T4[2] = wind.z * g - vz * 0.085; T4[3] = w; const m = sqrt(T4[0] * T4[0] + T4[2] * T4[2]); if (m > most) { T4[0] *= most / m; T4[2] *= most / m; } if (T4[1] > most) T4[1] = most; else if (T4[1] < -most) T4[1] = -most;
      for (let j = 0; j < rows; j++) { const f = q0 + (q1 - q0) * j / (rows - 1), k = f * f, d = 1 / (1 + dt * 1.5 * f + dt * dt * k); for (let e = 0; e < 4; e++) { const o = j * 4 + e; XV[o] = (XV[o] + dt * k * (T4[e] - X[o])) * d; X[o] += dt * XV[o]; } }
    }
    // Bones, seen from the frame.
    for (let e = 0; e < nb; e++) { const m = used[e] * 16, q = e * 12; for (let k = 0; k < 4; k++) { let a = skin[m + k * 4], b = skin[m + k * 4 + 1], d = skin[m + k * 4 + 2]; if (k === 3) { a -= ox; b -= oy; d -= oz; } R[q + k] = r0 * a + r3 * b + r6 * d; R[q + 4 + k] = r1 * a + r4 * b + r7 * d; R[q + 8 + k] = r2 * a + r5 * b + r8 * d; } }
    for (let i = 0; i < nh; i++) { const a = rig.pos[HA[i]], b = rig.pos[HB[i]], q = HT[i], x = a.x + (b.x - a.x) * q - ox, y = a.y + (b.y - a.y) * q - oy, z = a.z + (b.z - a.z) * q - oz, o = i * 4, X0 = r0 * x + r3 * y + r6 * z, Y0 = r1 * x + r4 * y + r7 * z, Z0 = r2 * x + r5 * y + r8 * z; C[o] = X0; C[o + 1] = Y0; C[o + 2] = Z0; C[o + 3] = X0 * AX + Y0 * AY + Z0 * AZ; }
    for (let i = 0; i < ns; i++) { const h = solids[i], a = rig.pos[h[0]], b = rig.pos[h[1]], o = i * 9, x = a.x - ox, y = a.y - oy, z = a.z - oz, u = b.x - a.x, v = b.y - a.y, w = b.z - a.z; K[o] = r0 * x + r3 * y + r6 * z; K[o + 1] = r1 * x + r4 * y + r7 * z; K[o + 2] = r2 * x + r5 * y + r8 * z; K[o + 3] = r0 * u + r3 * v + r6 * w; K[o + 4] = r1 * u + r4 * v + r7 * w; K[o + 5] = r2 * u + r5 * v + r8 * w; K[o + 6] = 1 / (u * u + v * v + w * w + 1e-6); K[o + 7] = h[2]; K[o + 8] = h[3] - h[2]; }
    // The world's down, seen from the frame, against the frame's own.
    const dx = -r3, dy = -r4, dz = -r5, rope = !!spec.rope, W3 = cols * 3, lift = energy * 0.5, B9 = below?.points, ease = Math.exp(-dt * (spec.settle ?? 6));
    for (let j = 0; j < rows; j++) {
      const A = amp[j], G = sag[j], o4 = j * 4, lx = X[o4] * c - X[o4 + 2] * s, ly = X[o4 + 1], lz = X[o4] * s + X[o4 + 2] * c, turn = X[o4 + 3], stir = flutter * (0.4 + 2 * (abs(lx) + abs(lz))) * A;
      let gx = (r0 * lx + r3 * ly + r6 * lz) * A, gy = (r1 * lx + r4 * ly + r7 * lz) * A, gz = (r2 * lx + r5 * ly + r8 * lz) * A; if (rope) { gx += dx * G; gy += dy * G; gz += dz * G; } else { gx += dx * G; gy += (dy + 1) * G; gz += dz * G; }
      const puff = (abs(turn) * 0.035 + (ly > 0 ? ly * 0.9 : 0) + lift) * A + billow * (energy > 0 ? energy : 0), keep = rope ? 1 - G : 1;
      for (let i = 0; i < cols; i++) {
        const k = j * cols + i, o = k * 3, rx = rest[o], ry = rest[o + 1], rz = rest[o + 2]; let x = 0, y = 0, z = 0;
        for (let e = 0; e < 3; e++) { const q = FI[o + e]; if (q < 0) break; const w = FW[o + e]; x += w * (R[q] * rx + R[q + 1] * ry + R[q + 2] * rz + R[q + 3]); y += w * (R[q + 4] * rx + R[q + 5] * ry + R[q + 6] * rz + R[q + 7]); z += w * (R[q + 8] * rx + R[q + 9] * ry + R[q + 10] * rz + R[q + 11]); }
        out[o] = x; out[o + 1] = y; out[o + 2] = z; if (j < pins || j === 0) { p[o] = x; p[o + 1] = y; p[o + 2] = z; continue; }
        const nx = N[o], ny = N[o + 1], nz = N[o + 2], u = o - W3, L = len[k]; let ex = x - out[u], ey = y - out[u + 1], ez = z - out[u + 2], d = keep / (sqrt(ex * ex + ey * ey + ez * ez) || 1);
        const fl = stir * (sin(time * 5.3 + i * 1.3 - j * 1.1) * 0.6 + sin(time * 8.3 - i * 0.7 - j * 1.5) * 0.4), tn = -turn * 0.085 * 0.3 * A, side = fl + puff; let wa = 0, wb = 0; if (wave) { const ph = time * 1.5 - j / (rows - 1) * 3.4 + i * phase; wa = sin(ph) * wave * A; wb = Math.cos(ph * 0.8) * wave * 0.6 * A; }
        // Across the sheet is out x axis.
        const cx = ny * AZ - nz * AY, cy = nz * AX - nx * AZ, cz = nx * AY - ny * AX, ta = wa - tn; ex = ex * d + gx + nx * (side + wb) + cx * ta; ey = ey * d + gy + ny * (side + wb) + cy * ta; ez = ez * d + gz + nz * (side + wb) + cz * ta; d = L / (sqrt(ex * ex + ey * ey + ez * ez) || 1);
        const ux = p[u], uy = p[u + 1], uz = p[u + 2]; ex = ux + ex * d; ey = uy + ey * d; ez = uz + ez * d; ex += (x - ex) * hold; ey += (y - ey) * hold; ez += (z - ez) * hold;
        for (let q = 0; q < ns * 9; q += 9) { const ax = ex - K[q], ay = ey - K[q + 1], az = ez - K[q + 2]; let h = (ax * K[q + 3] + ay * K[q + 4] + az * K[q + 5]) * K[q + 6]; h = h < 0 ? 0 : h > 1 ? 1 : h; const mx = ax - K[q + 3] * h, my = ay - K[q + 4] * h, mz = az - K[q + 5] * h, r = K[q + 7] + K[q + 8] * h, d2 = mx * mx + my * my + mz * mz; if (d2 < r * r && d2 > 1e-7) { const m = r / sqrt(d2) - 1; ex += mx * m; ey += my * m; ez += mz * m; } }
        // Out beyond the body: never nearer than the furthest thing on this side, sloping back in above and below it.
        for (let pass = 0; pass < 2; pass++) {
          const h = ex * AX + ey * AY + ez * AZ, own = ex * nx + ey * ny + ez * nz; let far = pass ? own : own + E[k] * ease;
          for (let q = 0, w = 0; q < nh; q++, w += 4) { const r = HR[q]; let a = C[w] * nx + C[w + 1] * ny + C[w + 2] * nz + r; if (a <= far) continue; let e = h - C[w + 3], m = 2; if (e > 0) m = HD[q]; else e = -e; const z0 = m * r; a -= e < z0 ? e * e / (2 * r) : m * e - z0 * m / 2; if (a > far) far = a; }
          if (B9) { let a = 0, b = 0, e2 = 0; for (let e = k * 4, m = e + 4; e < m; e++) { const q = OI[e]; if (q < 0) break; const w = OW[e]; a += B9[q] * w; b += B9[q + 1] * w; e2 += B9[q + 2] * w; } a -= ox; b -= oy; e2 -= oz; const on = (r0 * a + r3 * b + r6 * e2) * nx + (r1 * a + r4 * b + r7 * e2) * ny + (r2 * a + r5 * b + r8 * e2) * nz + gap[k]; if (on > far) far = on; }
          const m = far - own; if (!pass) E[k] = m; if (m <= 1e-4) break; ex += nx * m; ey += ny * m; ez += nz * m;
          // Pushed out, it rides up: the length down the cloth stays the same.
          const tx = ex - ux, ty = ey - uy, tz = ez - uz, dn = tx * AX + ty * AY + tz * AZ, l2 = tx * tx + ty * ty + tz * tz, L2 = L * L * 1.1; if (pass || l2 <= L2 || dn <= 0) break; const fl2 = l2 - dn * dn, want = fl2 < L2 ? sqrt(L2 - fl2) : 0, up = want - dn; ex += AX * up; ey += AY * up; ez += AZ * up;
        }
        p[o] = ex; p[o + 1] = ey; p[o + 2] = ez;
      }
    }
    for (let k = 0; k < n * 3; k += 3) { const x = p[k], y = p[k + 1], z = p[k + 2]; out[k] = r0 * x + r1 * y + r2 * z + ox; const h = r3 * x + r4 * y + r5 * z + oy; out[k + 1] = h < floor && k >= pins * W3 ? floor : h; out[k + 2] = r6 * x + r7 * y + r8 * z + oz; }
  }
  function matrices(arr, start) {
    t.copy(ref).applyQuaternion(rig.quat[follow[0][0][0]]); const rx = t.x, ry = t.y, rz = t.z;
    for (let k = 0, o = start * 16, q = 0; k < n; k++, o += 16, q += 12) { frame(out, k, rx, ry, rz); const a = J[0], b = J[1], c = J[2], d = J[3], e = J[4], f = J[5], g = J[6], h = J[7], i = J[8];
      for (let m = 0; m < 4; m++) { const x = inv[q + m * 3], y = inv[q + m * 3 + 1], z = inv[q + m * 3 + 2], w = o + m * 4; arr[w] = a * x + d * y + g * z; arr[w + 1] = b * x + e * y + h * z; arr[w + 2] = c * x + f * y + i * z; } arr[o + 12] += out[k * 3]; arr[o + 13] += out[k * 3 + 1]; arr[o + 14] += out[k * 3 + 2]; arr[o + 3] = arr[o + 7] = arr[o + 11] = 0; arr[o + 15] = 1; }
  }
  // Up to four [point, weight] pairs for a place on the sheet.
  function weights(u, v, list = []) { list.length = 0; const a = closed ? ((u % 1) + 1) % 1 * cols : Math.max(0, Math.min(1, u)) * (cols - 1), b = Math.max(0, Math.min(1, v)) * (rows - 1), i = Math.min(Math.floor(a), closed ? cols - 1 : Math.max(0, cols - 2)), j = Math.min(Math.floor(b), rows - 2), fu = a - i, fv = b - j; for (const [di, dj, w] of [[0, 0, (1 - fu) * (1 - fv)], [1, 0, fu * (1 - fv)], [0, 1, (1 - fu) * fv], [1, 1, fu * fv]]) if (w > 1e-4) list.push([(j + dj) * cols + wrap(i + di), w]); return list; }
  return { about: (start) => ({ start, count: n, rest, name: spec.name, bone: frameBone, fixed: Math.max(1, pins) * cols }), spec, points: out, layer, count: n, step, matrices, weights, reset() { first = true; } };
}
