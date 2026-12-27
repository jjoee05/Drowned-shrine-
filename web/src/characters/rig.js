// The shared skeleton: 25 bones, solved in character space (feet at 0, facing +z, so the character's left is +x).
// A pose is a flat list of numbers (see pose.js): where the hips, chest, head, feet, hands and weapon are. Legs and arms follow by two-bone IK.
import * as THREE from 'three';
export const BONES = ['hips', 'spine', 'chest', 'neck', 'head', 'clavL', 'armL', 'foreL', 'handL', 'fingL', 'clavR', 'armR', 'foreR', 'handR', 'fingR', 'thighL', 'shinL', 'footL', 'toeL', 'thighR', 'shinR', 'footR', 'toeR', 'main', 'off'];
export const B = Object.fromEntries(BONES.map((n, i) => [n, i]));
export const NB = BONES.length;
const v = (x, y, z) => new THREE.Vector3(x, y, z), S = Math.SQRT1_2;

// Rest joints for a body of the given proportions. The arms rest 45 degrees out from the body, thumbs forward.
export function joints({ height = 1.8, shoulder = 0.178, hip = 0.092, arm = 1, leg = 1 } = {}) {
  const k = height / 1.8, J = {}, y = (n) => n * k, hipY = 0.93 * leg, lift = hipY - 0.93;
  J.hips = v(0, y(0.965 + lift), 0); J.spine = v(0, y(1.07 + lift), 0.004); J.chest = v(0, y(1.215 + lift), 0.002); J.neck = v(0, y(1.475 + lift), -0.016); J.head = v(0, y(1.565 + lift), 0.004);
  for (const [s, n] of [[1, 'L'], [-1, 'R']]) {
    J['clav' + n] = v(s * 0.03, y(1.43 + lift), -0.004); const sh = (J['arm' + n] = v(s * shoulder * k, y(1.418 + lift), -0.012)), d = v(s * S, -S, 0);
    const el = (J['fore' + n] = sh.clone().addScaledVector(d, y(0.283 * arm))); el.z -= 0.012; const wr = (J['hand' + n] = sh.clone().addScaledVector(d, y(0.283 * arm + 0.252 * arm))); wr.z += 0.004; J['fing' + n] = wr.clone().addScaledVector(d, y(0.088));
    J['thigh' + n] = v(s * hip * k, y(0.93 + lift), 0); J['shin' + n] = v(s * hip * k * 0.98, y(0.5 * leg), 0.012); J['foot' + n] = v(s * hip * k * 0.98, y(0.09), -0.018); J['toe' + n] = v(s * hip * k * 1.08, y(0.028), 0.115);
  }
  J.main = J.handR.clone().addScaledVector(v(-S, -S, 0), y(0.075)); J.off = J.handL.clone().addScaledVector(v(S, -S, 0), y(0.075));
  J.k = k; return J;
}

const m1 = new THREE.Matrix4(), m2 = new THREE.Matrix4(), X = v(0, 0, 0), Y = v(0, 0, 0), Z = v(0, 0, 0);
// Orthonormal basis with y along `a` and z leaning toward `b`.
function basis(m, a, b) { Y.copy(a).normalize(); Z.copy(b).addScaledVector(Y, -b.dot(Y)); if (Z.lengthSq() < 1e-8) Z.set(Y.y, -Y.x, 0.01).addScaledVector(Y, -0.01 * Y.z); Z.normalize(); X.crossVectors(Y, Z); return m.makeBasis(X, Y, Z); }
// W carries the numbers: yaw, pitch, roll for euler(); an angle for about(). Handing numbers over one by one would leave a box behind for each.
const W = new Float64Array(3);
function euler(q) { const y = W[0] / 2, x = W[1] / 2, z = W[2] / 2, a = Math.cos(x), b = Math.cos(y), c = Math.cos(z), d = Math.sin(x), e = Math.sin(y), f = Math.sin(z); q._x = d * b * c + a * e * f; q._y = a * e * c - d * b * f; q._z = a * b * f - d * e * c; q._w = a * b * c + d * e * f; return q; }
function about(q, axis) { const h = W[0] / 2, k = Math.sin(h); q._x = axis.x * k; q._y = axis.y * k; q._z = axis.z * k; q._w = Math.cos(h); return q; }

export function createRig(J, { lefty = false } = {}) {
  const pos = [], quat = [], rest = BONES.map((n) => J[n].clone()), inv = [], warn = v(0, 0, 0);
  for (let i = 0; i < NB; i++) { pos.push(rest[i].clone()); quat.push(new THREE.Quaternion()); }
  // Rotation that carries a rest direction pair onto a current one.
  const inverse = (n, a, b) => (inv[B[n]] = basis(new THREE.Matrix4(), a, b).clone().transpose());
  const up1 = v(0, 1, 0), down = v(0, -1, 0), fwd = v(0, 0, 1), back = v(0, 0, -1), sub = (a, b) => v(0, 0, 0).subVectors(J[a], J[b]);
  for (const n of ['L', 'R']) { inverse('arm' + n, sub('fore' + n, 'arm' + n), back); inverse('fore' + n, sub('hand' + n, 'fore' + n), back); inverse('hand' + n, sub('fing' + n, 'hand' + n), fwd); inverse('thigh' + n, sub('shin' + n, 'thigh' + n), fwd); inverse('shin' + n, sub('foot' + n, 'shin' + n), fwd); }
  const aim = (i, a, b) => { basis(m1, a, b).multiply(inv[i]); quat[i].setFromRotationMatrix(m1); };
  const len = {}; for (const n of ['L', 'R']) { len['a' + n] = J['arm' + n].distanceTo(J['fore' + n]); len['b' + n] = J['fore' + n].distanceTo(J['hand' + n]); len['c' + n] = J['thigh' + n].distanceTo(J['shin' + n]); len['d' + n] = J['shin' + n].distanceTo(J['foot' + n]); }
  const child = (i, k) => { pos[i].subVectors(rest[i], rest[k]).applyQuaternion(quat[k]).add(pos[k]); };
  const d1 = v(0, 0, 0), d2 = v(0, 0, 0), mid = v(0, 0, 0), pole = v(0, 0, 0), t1 = v(0, 0, 0), t2 = v(0, 0, 0), shaft = v(0, 0, 0), side = v(0, 0, 0), grip = v(0, 0, 0), off = v(0, 0, 0), tq = new THREE.Quaternion(), tq2 = new THREE.Quaternion(), mq = new THREE.Quaternion();
  // Everything below runs every frame and must leave nothing behind for the memory cleaner: bones by number, never by a joined name, and numbers handed over in V.
  const side2 = (n) => ({ s: n === 'L' ? 1 : -1, clav: B['clav' + n], arm: B['arm' + n], fore: B['fore' + n], hand: B['hand' + n], fing: B['fing' + n], thigh: B['thigh' + n], shin: B['shin' + n], foot: B['foot' + n], toe: B['toe' + n], palm: v(0, 0, 0).subVectors(J['fing' + n], J['hand' + n]).normalize().multiplyScalar(0.078 * J.k), a: len['a' + n], b: len['b' + n], c: len['c' + n], d: len['d' + n] }), LEFT = side2('L'), RIGHT = side2('R'), V = new Float64Array(6);
  // a -> b -> c with fixed lengths. `end` is pulled into reach. Writes the middle joint.
  function twoBone(a, end, D, limb, polev, out) {
    const l1 = limb ? D.c : D.a, l2 = limb ? D.d : D.b;     d1.subVectors(end, a); let d = d1.length() || 1e-4; const max = (l1 + l2) * 0.996, min = Math.abs(l1 - l2) + 0.03; if (d > max) { end.copy(a).addScaledVector(d1, max / d); d1.multiplyScalar(max / d); d = max; } else if (d < min) { d1.multiplyScalar(min / d); end.copy(a).add(d1); d = min; }
    d1.divideScalar(d); const c = (l1 * l1 + d * d - l2 * l2) / (2 * d), h = Math.sqrt(Math.max(0, l1 * l1 - c * c)); d2.copy(polev).addScaledVector(d1, -polev.dot(d1)).normalize(); return out.copy(a).addScaledVector(d1, c).addScaledVector(d2, h);
  }
  function direction(out) { const yaw = W[0], pitch = W[1], c = Math.cos(pitch); return out.set(Math.sin(yaw) * c, Math.sin(pitch), Math.cos(yaw) * c); }
  // A closed fist round a shaft: the thumb points to the tip, the knuckles follow the forearm as far as they can.
  function fist(D, wrist, dir) { t1.subVectors(wrist, pos[D.fore]).normalize(); t2.copy(t1).addScaledVector(dir, -t1.dot(dir)); t2.y -= 0.16; t2.addScaledVector(dir, -t2.dot(dir)).normalize(); aim(D.hand, t2, dir); }
  // V: elbow, bend, twist, curl.
  function arm(D, target, held, dir) { // target is the palm when `held`, otherwise the wrist
    const elbow = V[0], bend = V[1], twist = V[2], curl = V[3], s = D.s, ai = D.arm, fi = D.fore, hi = D.hand, ci = D.clav;
    // Collarbones lift and reach with the hand.
    child(ci, B.chest); t1.copy(rest[ai]).sub(rest[ci]).applyQuaternion(quat[B.chest]).add(pos[ci]); t2.subVectors(target, t1); tq.copy(quat[B.chest]).invert(); t2.applyQuaternion(tq);
    const up = Math.min(0.5, Math.max(-0.08, t2.y * 0.55 + 0.03)), forth = Math.min(0.32, Math.max(-0.2, t2.z * 0.45)); W[0] = -s * forth; W[1] = 0; W[2] = s * up; quat[ci].copy(quat[B.chest]).multiply(euler(tq2)); child(ai, ci);
    pole.set(s * (0.42 + elbow * 0.7), -0.72 + elbow * 0.75, -0.5).applyQuaternion(quat[B.chest]);
    const wrist = pos[hi]; wrist.copy(target);
    if (held) { // the palm sits one hand's length past the wrist, so step back along the knuckles; twice is enough to settle
      for (let i = 0; i < 2; i++) { twoBone(pos[ai], wrist, D, false, pole, pos[fi]); fist(D, wrist, dir); t1.copy(D.palm).applyQuaternion(quat[hi]); wrist.copy(target).sub(t1); }
    }
    twoBone(pos[ai], wrist, D, false, pole, pos[fi]);
    d1.subVectors(pos[fi], pos[ai]); t1.subVectors(wrist, pos[fi]); // bend direction of the elbow is the shared second axis
    t2.copy(d1).normalize().sub(mid.copy(t1).normalize()); if (t2.lengthSq() < 1e-4) t2.copy(pole); aim(ai, d1, t2); d1.subVectors(pos[fi], pos[ai]); aim(fi, t1.subVectors(wrist, pos[fi]), t2);
    if (held) fist(D, wrist, dir); else { quat[hi].copy(quat[fi]); t1.subVectors(rest[hi], rest[fi]).normalize(); W[0] = twist * s; quat[hi].multiply(about(tq, t1)); W[0] = bend * s; quat[hi].multiply(about(tq, fwd)); }
    // Half of the wrist's twist belongs to the forearm.
    t1.subVectors(rest[hi], rest[fi]).normalize(); tq.copy(quat[fi]).invert().multiply(quat[hi]); const w = t1.x * tq.x + t1.y * tq.y + t1.z * tq.z; let a = 2 * Math.atan2(w, tq.w); if (a > Math.PI) a -= Math.PI * 2; if (a < -Math.PI) a += Math.PI * 2; W[0] = a * 0.5; quat[fi].multiply(about(tq2, t1));
    child(D.fing, hi); W[0] = -s * curl; quat[D.fing].copy(quat[hi]).multiply(about(tq, fwd));
  }
  // V: x, y, z, yaw, pitch, knee.
  function leg(D) {
    const x = V[0], y = V[1], z = V[2], yaw = V[3], pitch = V[4], knee = V[5], fo = D.foot, f = pos[fo], s = D.s; child(D.thigh, B.hips); f.set(x, y + rest[fo].y, z);
    // Lifting the heel turns the foot about the ball, not about the ankle.
    W[0] = yaw; W[1] = pitch; W[2] = 0; euler(quat[fo]); if (pitch > 0) { t1.subVectors(rest[D.toe], rest[fo]); t2.copy(t1); W[1] = 0; t1.applyQuaternion(euler(tq)); t2.applyQuaternion(quat[fo]); f.add(t1).sub(t2); }
    pole.set(Math.sin(yaw + s * 0.12) + s * knee, 0.1, Math.cos(yaw)); twoBone(pos[D.thigh], f, D, true, pole, pos[D.shin]); t2.copy(d2);
    aim(D.thigh, t1.subVectors(pos[D.shin], pos[D.thigh]), t2); aim(D.shin, t1.subVectors(f, pos[D.shin]), t2); child(D.toe, fo);
    W[0] = yaw; W[1] = pitch > 0 ? pitch * 0.12 : pitch; euler(quat[D.toe]);
  }
  const M = lefty ? LEFT : RIGHT, O = lefty ? RIGHT : LEFT;
  function solve(P) {
    pos[0].set(rest[0].x + P.hx, rest[0].y + P.hy, rest[0].z + P.hz); W[0] = P.hyaw; W[1] = P.hpitch; W[2] = P.hroll; euler(quat[0]); W[0] = P.cyaw; W[1] = P.cpitch; W[2] = P.croll; euler(quat[B.chest]); W[0] = P.nyaw; W[1] = P.npitch; W[2] = P.nroll; euler(quat[B.head]);
    quat[B.spine].slerpQuaternions(quat[0], quat[B.chest], 0.5); quat[B.neck].slerpQuaternions(quat[B.chest], quat[B.head], 0.45); child(B.spine, B.hips); child(B.chest, B.spine); child(B.neck, B.chest); child(B.head, B.neck);
    V[0] = P.lfx; V[1] = P.lfy; V[2] = P.lfz; V[3] = P.lfyaw; V[4] = P.lfpitch; V[5] = P.knee; leg(LEFT); V[0] = P.rfx; V[1] = P.rfy; V[2] = P.rfz; V[3] = P.rfyaw; V[4] = P.rfpitch; leg(RIGHT);
    // Hands ride with the hips and lean a little with the chest.
    t1.set(P.hx, P.hy, P.hz); W[0] = P.wyaw; W[1] = P.wpitch; direction(shaft); grip.set(P.wx, P.wy, P.wz).add(t1); off.set(P.ox, P.oy, P.oz).add(t1);
    V[0] = P.mel; V[1] = P.mbend; V[2] = P.mtwist; V[3] = P.mcurl; arm(M, grip, P.mon > 0.5, shaft);
    // The weapon goes where the hand really is, then the second hand finds the shaft.
    const mi = B.main; pos[mi].copy(M.palm).applyQuaternion(quat[M.hand]).add(pos[M.hand]);
    side.set(Math.cos(P.wyaw), 0, -Math.sin(P.wyaw)); Z.crossVectors(side, shaft); m2.makeBasis(side, shaft, Z); W[0] = P.wroll; quat[mi].setFromRotationMatrix(m2).multiply(about(tq, up1)); mq.copy(quat[mi]);
    V[0] = P.oel; V[1] = P.obend; V[2] = P.otwist; V[3] = P.ocurl;
    if (P.oon > 0.01) { t1.copy(pos[mi]).addScaledVector(shaft, P.ogrip); off.lerp(t1, P.oon); V[3] += 0.6 * P.oon; arm(O, off, P.oon > 0.5, shaft); }
    else if (P.ohold > 0.5) { W[0] = P.oyaw; W[1] = P.opitch; direction(warn); arm(O, off, true, warn); } else arm(O, off, false, shaft);
    const oi = B.off; pos[oi].copy(O.palm).applyQuaternion(quat[O.hand]).add(pos[O.hand]);
    W[0] = P.oyaw; W[1] = P.opitch; direction(warn); side.set(Math.cos(P.oyaw), 0, -Math.sin(P.oyaw)); Z.crossVectors(side, warn); m2.makeBasis(side, warn, Z); W[0] = P.oroll; quat[oi].setFromRotationMatrix(m2).multiply(about(tq, up1)); quat[mi].copy(mq);
  }
  return { J, pos, quat, rest, solve, lefty };
}
