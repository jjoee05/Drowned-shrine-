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

const m1 = new THREE.Matrix4(), m2 = new THREE.Matrix4(), X = v(0, 0, 0), Y = v(0, 0, 0), Z = v(0, 0, 0), E = new THREE.Euler(0, 0, 0, 'YXZ');
// Orthonormal basis with y along `a` and z leaning toward `b`.
function basis(m, a, b) { Y.copy(a).normalize(); Z.copy(b).addScaledVector(Y, -b.dot(Y)); if (Z.lengthSq() < 1e-8) Z.set(Y.y, -Y.x, 0.01).addScaledVector(Y, -0.01 * Y.z); Z.normalize(); X.crossVectors(Y, Z); return m.makeBasis(X, Y, Z); }
const euler = (q, yaw, pitch, roll) => q.setFromEuler(E.set(pitch, yaw, roll));

export function createRig(J, { lefty = false } = {}) {
  const pos = [], quat = [], rest = BONES.map((n) => J[n].clone()), inv = [], warn = v(0, 0, 0);
  for (let i = 0; i < NB; i++) { pos.push(rest[i].clone()); quat.push(new THREE.Quaternion()); }
  // Rotation that carries a rest direction pair onto a current one.
  const inverse = (n, a, b) => (inv[B[n]] = basis(new THREE.Matrix4(), a, b).clone().transpose());
  const down = v(0, -1, 0), fwd = v(0, 0, 1), back = v(0, 0, -1), sub = (a, b) => v(0, 0, 0).subVectors(J[a], J[b]);
  for (const n of ['L', 'R']) { inverse('arm' + n, sub('fore' + n, 'arm' + n), back); inverse('fore' + n, sub('hand' + n, 'fore' + n), back); inverse('hand' + n, sub('fing' + n, 'hand' + n), fwd); inverse('thigh' + n, sub('shin' + n, 'thigh' + n), fwd); inverse('shin' + n, sub('foot' + n, 'shin' + n), fwd); }
  const aim = (n, a, b) => { basis(m1, a, b).multiply(inv[B[n]]); quat[B[n]].setFromRotationMatrix(m1); };
  const len = {}; for (const n of ['L', 'R']) { len['a' + n] = J['arm' + n].distanceTo(J['fore' + n]); len['b' + n] = J['fore' + n].distanceTo(J['hand' + n]); len['c' + n] = J['thigh' + n].distanceTo(J['shin' + n]); len['d' + n] = J['shin' + n].distanceTo(J['foot' + n]); }
  const child = (c, p) => { const i = B[c], k = B[p]; pos[i].subVectors(rest[i], rest[k]).applyQuaternion(quat[k]).add(pos[k]); };
  const d1 = v(0, 0, 0), d2 = v(0, 0, 0), mid = v(0, 0, 0), pole = v(0, 0, 0), t1 = v(0, 0, 0), t2 = v(0, 0, 0), shaft = v(0, 0, 0), side = v(0, 0, 0), grip = v(0, 0, 0), off = v(0, 0, 0), tq = new THREE.Quaternion(), tq2 = new THREE.Quaternion(), mq = new THREE.Quaternion();
  // a -> b -> c with fixed lengths. `end` is pulled into reach. Writes the middle joint.
  function twoBone(a, end, l1, l2, polev, out) {
    d1.subVectors(end, a); let d = d1.length() || 1e-4; const max = (l1 + l2) * 0.996, min = Math.abs(l1 - l2) + 0.03; if (d > max) { end.copy(a).addScaledVector(d1, max / d); d1.multiplyScalar(max / d); d = max; } else if (d < min) { d1.multiplyScalar(min / d); end.copy(a).add(d1); d = min; }
    d1.divideScalar(d); const c = (l1 * l1 + d * d - l2 * l2) / (2 * d), h = Math.sqrt(Math.max(0, l1 * l1 - c * c)); d2.copy(polev).addScaledVector(d1, -polev.dot(d1)).normalize(); return out.copy(a).addScaledVector(d1, c).addScaledVector(d2, h);
  }
  function direction(out, yaw, pitch) { const c = Math.cos(pitch); return out.set(Math.sin(yaw) * c, Math.sin(pitch), Math.cos(yaw) * c); }
  // A closed fist round a shaft: the thumb points to the tip, the knuckles follow the forearm as far as they can.
  function fist(n, wrist, dir) { t1.subVectors(wrist, pos[B['fore' + n]]).normalize(); t2.copy(t1).addScaledVector(dir, -t1.dot(dir)); t2.y -= 0.16; t2.addScaledVector(dir, -t2.dot(dir)).normalize(); aim('hand' + n, t2, dir); }
  const PALM = 0.078 * J.k;
  function arm(n, target, elbow, held, dir, bend, twist, curl) { // target is the palm when `held`, otherwise the wrist
    const s = n === 'L' ? 1 : -1, ai = B['arm' + n], fi = B['fore' + n], hi = B['hand' + n], ci = B['clav' + n];
    // Collarbones lift and reach with the hand.
    child('clav' + n, 'chest'); t1.copy(rest[ai]).sub(rest[ci]).applyQuaternion(quat[B.chest]).add(pos[ci]); t2.subVectors(target, t1); tq.copy(quat[B.chest]).invert(); t2.applyQuaternion(tq);
    const up = THREE.MathUtils.clamp(t2.y * 0.55 + 0.03, -0.08, 0.5), forth = THREE.MathUtils.clamp(t2.z * 0.45, -0.2, 0.32); quat[ci].copy(quat[B.chest]).multiply(euler(tq2, -s * forth, 0, s * up)); child('arm' + n, 'clav' + n);
    pole.set(s * (0.42 + elbow * 0.7), -0.72 + elbow * 0.75, -0.5).applyQuaternion(quat[B.chest]);
    const wrist = pos[hi]; wrist.copy(target);
    if (held) { // the palm sits one hand's length past the wrist, so step back along the knuckles; twice is enough to settle
      for (let i = 0; i < 2; i++) { twoBone(pos[ai], wrist, len['a' + n], len['b' + n], pole, pos[fi]); fist(n, wrist, dir); t1.subVectors(J['fing' + n], J['hand' + n]).normalize().multiplyScalar(PALM).applyQuaternion(quat[hi]); wrist.copy(target).sub(t1); }
    }
    twoBone(pos[ai], wrist, len['a' + n], len['b' + n], pole, pos[fi]);
    d1.subVectors(pos[fi], pos[ai]); t1.subVectors(wrist, pos[fi]); // bend direction of the elbow is the shared second axis
    t2.copy(d1).normalize().sub(mid.copy(t1).normalize()); if (t2.lengthSq() < 1e-4) t2.copy(pole); aim('arm' + n, d1, t2); d1.subVectors(pos[fi], pos[ai]); aim('fore' + n, t1.subVectors(wrist, pos[fi]), t2);
    if (held) fist(n, wrist, dir); else { quat[hi].copy(quat[fi]); t1.subVectors(rest[hi], rest[fi]).normalize(); quat[hi].multiply(tq.setFromAxisAngle(t1, twist * s)); t1.set(0, 0, 1); quat[hi].multiply(tq.setFromAxisAngle(t1, bend * s)); }
    // Half of the wrist's twist belongs to the forearm.
    t1.subVectors(rest[hi], rest[fi]).normalize(); tq.copy(quat[fi]).invert().multiply(quat[hi]); const w = t1.x * tq.x + t1.y * tq.y + t1.z * tq.z; let a = 2 * Math.atan2(w, tq.w); if (a > Math.PI) a -= Math.PI * 2; if (a < -Math.PI) a += Math.PI * 2; quat[fi].multiply(tq2.setFromAxisAngle(t1, a * 0.5));
    child('fing' + n, 'hand' + n); quat[B['fing' + n]].copy(quat[hi]).multiply(tq.setFromAxisAngle(fwd, -s * curl));
  }
  function leg(n, x, y, z, yaw, pitch, knee) {
    const f = pos[B['foot' + n]], s = n === 'L' ? 1 : -1; child('thigh' + n, 'hips'); f.set(x, y + rest[B['foot' + n]].y, z);
    // Lifting the heel turns the foot about the ball, not about the ankle.
    euler(quat[B['foot' + n]], yaw, pitch, 0); if (pitch > 0) { t1.subVectors(rest[B['toe' + n]], rest[B['foot' + n]]); t2.copy(t1); E.set(0, yaw, 0); t1.applyEuler(E); t2.applyQuaternion(quat[B['foot' + n]]); f.add(t1).sub(t2); }
    pole.set(Math.sin(yaw + s * 0.12) + s * knee, 0.1, Math.cos(yaw)); twoBone(pos[B['thigh' + n]], f, len['c' + n], len['d' + n], pole, pos[B['shin' + n]]); t2.copy(d2);
    aim('thigh' + n, t1.subVectors(pos[B['shin' + n]], pos[B['thigh' + n]]), t2); aim('shin' + n, t1.subVectors(f, pos[B['shin' + n]]), t2); child('toe' + n, 'foot' + n);
    euler(quat[B['toe' + n]], yaw, pitch > 0 ? pitch * 0.12 : pitch, 0);
  }
  const M = lefty ? 'L' : 'R', O = lefty ? 'R' : 'L';
  function solve(P) {
    pos[0].set(rest[0].x + P.hx, rest[0].y + P.hy, rest[0].z + P.hz); euler(quat[0], P.hyaw, P.hpitch, P.hroll); euler(quat[B.chest], P.cyaw, P.cpitch, P.croll); euler(quat[B.head], P.nyaw, P.npitch, P.nroll);
    quat[B.spine].slerpQuaternions(quat[0], quat[B.chest], 0.5); quat[B.neck].slerpQuaternions(quat[B.chest], quat[B.head], 0.45); child('spine', 'hips'); child('chest', 'spine'); child('neck', 'chest'); child('head', 'neck');
    leg('L', P.lfx, P.lfy, P.lfz, P.lfyaw, P.lfpitch, P.knee); leg('R', P.rfx, P.rfy, P.rfz, P.rfyaw, P.rfpitch, P.knee);
    // Hands ride with the hips and lean a little with the chest.
    t1.set(P.hx, P.hy, P.hz); direction(shaft, P.wyaw, P.wpitch); grip.set(P.wx, P.wy, P.wz).add(t1); off.set(P.ox, P.oy, P.oz).add(t1);
    if (P.mon > 0.5) arm(M, grip, P.mel, true, shaft, 0, 0, P.mcurl); else arm(M, grip, P.mel, false, shaft, P.mbend, P.mtwist, P.mcurl);
    // The weapon goes where the hand really is, then the second hand finds the shaft.
    const mi = B.main; pos[mi].subVectors(J['fing' + M], J['hand' + M]).normalize().multiplyScalar(PALM).applyQuaternion(quat[B['hand' + M]]).add(pos[B['hand' + M]]);
    side.set(Math.cos(P.wyaw), 0, -Math.sin(P.wyaw)); Z.crossVectors(side, shaft); m2.makeBasis(side, shaft, Z); quat[mi].setFromRotationMatrix(m2).multiply(tq.setFromAxisAngle(t1.set(0, 1, 0), P.wroll)); mq.copy(quat[mi]);
    if (P.oon > 0.01) { t1.copy(pos[mi]).addScaledVector(shaft, P.ogrip); off.lerp(t1, P.oon); arm(O, off, P.oel, P.oon > 0.5, shaft, P.obend, P.otwist, P.ocurl + 0.6 * P.oon); }
    else if (P.ohold > 0.5) { direction(warn, P.oyaw, P.opitch); arm(O, off, P.oel, true, warn, 0, 0, P.ocurl); } else arm(O, off, P.oel, false, shaft, P.obend, P.otwist, P.ocurl);
    const oi = B.off; pos[oi].subVectors(J['fing' + O], J['hand' + O]).normalize().multiplyScalar(PALM).applyQuaternion(quat[B['hand' + O]]).add(pos[B['hand' + O]]);
    direction(warn, P.oyaw, P.opitch); side.set(Math.cos(P.oyaw), 0, -Math.sin(P.oyaw)); Z.crossVectors(side, warn); m2.makeBasis(side, warn, Z); quat[oi].setFromRotationMatrix(m2).multiply(tq.setFromAxisAngle(t1.set(0, 1, 0), P.oroll)); quat[mi].copy(mq);
  }
  return { J, pos, quat, rest, solve, lefty };
}
