// One character: skeleton, cloth, outfit and weapon, turned into two or three draw calls. See README.md.
import * as THREE from 'three';
import { B, NB, createRig, joints } from './rig.js';
import { blank, copy, mix, set } from './pose.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { breathe, clamp, damp, shared } from './moves.js';
import { STYLES, evade } from './styles.js';
import { NOW, createSheet } from './cloth.js';
import { createGait } from './feet.js';
import { Sculpt } from './sculpt.js';
import { kit } from './body.js';
import { createSurface } from './surface.js';
import { dressUp, sew, wearKey } from './wardrobe/wear.js';
import { lighter, lodReady } from '../core/lod.js';
import * as stormbinder from './outfits/stormbinder.js'; import * as bonesinger from './outfits/bonesinger.js'; import * as glasswright from './outfits/glasswright.js'; import * as tidecaller from './outfits/tidecaller.js';
// The simplifier is a small compiled module. If the console refuses it or is slow to wake it, the game must still start: bodies then use their hand-made light half.
const simple = await Promise.race([Promise.resolve(lodReady).then(() => true, () => false), new Promise((r) => setTimeout(r, 1500, false))]);
const TURNS = ['spin', 'hyaw', 'hpitch', 'hroll', 'cyaw', 'cpitch', 'croll', 'nyaw', 'npitch', 'nroll', 'lfyaw', 'lfpitch', 'rfyaw', 'rfpitch', 'wyaw', 'oyaw'], OUTFITS = { stormbinder, bonesinger, glasswright, tidecaller }, cache = new Map(), TAU = Math.PI * 2, still = { x: 0, z: 0, gust: 0 };

// A skeleton whose matrices are written directly, in the character's own space.
class Bones extends THREE.Skeleton { constructor(n) { super(Array.from({ length: n }, () => new THREE.Bone()), Array.from({ length: n }, () => new THREE.Matrix4())); this.computeBoneTexture(); } update() { if (this.fresh) { this.boneTexture.needsUpdate = true; this.fresh = false; } } }

function plan(classId, tier, wear) { // the drawn shape is shared by everyone wearing it
  const key = classId + tier + wearKey(wear); if (cache.has(key)) { const p = cache.get(key); cache.delete(key); cache.set(key, p); return p; } tidy(); const O = OUTFITS[classId], J = joints(O.proportions), lefty = !!STYLES[classId].float, probe = createRig(J, { lefty });
  // Everything is built twice, full and light, into one buffer. Shadows, mirrors and far-off partners draw the light half.
  function sculpt(detail) { const S = new Sculpt(classId.length * 7 + tier, detail), specs = [], cast = [], made = dressUp({ S, J, K: kit(S, J), tier, cloth: sew(S, specs, (spec) => S.sheet(createSheet(spec, probe))) }, OUTFITS, classId, wear, cast), arm = (f) => { if (!f) return null; const W = new Sculpt(3, detail < 0.6 ? detail : 1); const ends = f(W, tier); return { g: W.finish({ occlude: false }), ends }; }; return { S, specs, cast, g: S.finish(), w: arm(made.weapon), o: arm(made.offhand) }; }
  const hi = sculpt(0.72), lo = sculpt(0.33), S = hi.S, specs = hi.specs, pair = (a, b) => { if (!a) return null; // four index lists over one set of points: full, light, for a partner close by, and for shadows and mirrors
    const mid = simple ? lighter(a, 0.5, { error: 0.012 }) : a, thin = simple ? lighter(b, 0.5, { error: 0.03, sloppy: true }) : b, na = a.attributes.position.count, lists = [[a, 0], [b, na], [mid, 0], [thin, na]], g = mergeGeometries([a, b]), all = []; g.lod = []; for (const [q, off] of lists) { g.lod.push(all.length, q.index.count); for (const i of q.index.array) all.push(i + off); }
    g.setIndex(all); g.userData.noLod = true; g.free = g.dispose; g.dispose = () => {}; return g; }, body = pair(hi.g, lo.g), weapon = pair(hi.w.g, lo.w.g), off = hi.o && pair(hi.o.g, lo.o.g), ends = hi.w.ends || {};
  for (const [g, slot] of [[weapon, 0], [off, 1]]) if (g) g.attributes.skinIndex.array.fill(S.bones + slot);
  const out = { J, lefty, specs, starts: S.sheets.map((s) => s.start), bones: S.bones + 2, props: S.props || [], cast: hi.cast, users: 0, panels: S.parts.filter((q) => q.sheet), body, weapon, off, ends }; cache.set(key, out); return out;
}

// Picks one of the four lists just before each draw. Mirrors do not see layer 1, which is how they are told apart from the players' cameras.
const eye = new THREE.Vector3(), seen = new THREE.Vector3(), NEAR = 9.5, CLOSE = 5;
const half = (g, i) => g.setDrawRange(g.lod[i * 2], g.lod[i * 2 + 1]);
// both(): the two cameras, once one drawing serves both views (render.multiview).
function lod(mesh, own, both) { const g = mesh.geometry; mesh.onBeforeRender = (r, s, cam) => { eye.setFromMatrixPosition(cam.matrixWorld); seen.setFromMatrixPosition(mesh.matrixWorld); if (!(cam.layers.mask & 2)) return half(g, 3); let d = eye.distanceTo(seen); if (both()) { for (const c of both()) d = Math.min(d, eye.setFromMatrixPosition(c.camera.matrixWorld).distanceTo(seen)); return half(g, d < NEAR ? 0 : 1); } half(g, own(cam) ? (d < NEAR ? 0 : 1) : d < CLOSE ? 2 : 1); }; mesh.onBeforeShadow = () => half(g, 3); return mesh; }

// Shapes one outfit ahead of time, so that putting it on during play costs almost nothing.
export const prepare = (classId, tier, wear) => { plan(classId, tier, wear); };
// While someone tries on clothes many shapes are made. Only the last few that nobody wears are kept.
function tidy() { let idle = [...cache].filter(([, p]) => !p.users); while (idle.length > 6) { const [key, p] = idle.shift(); cache.delete(key); for (const g of [p.body, p.weapon, p.off]) if (g) g.free(); } }

export function createModel(game, classId, tier = 1, wear = null) {
  const p0 = plan(classId, tier, wear), { J } = p0, style = STYLES[classId], rig = createRig(J, { lefty: p0.lefty }), group = new THREE.Group(), turnNode = new THREE.Group(), mat = createSurface(game, classId, tier), skel = new Bones(p0.bones);
  const body = new THREE.SkinnedMesh(p0.body, mat); body.bindMode = THREE.DetachedBindMode; body.bind(skel, new THREE.Matrix4()); body.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, 1.1, 0), 2.2); body.castShadow = body.receiveShadow = true; body.name = 'body'; const own = (cam) => !m.player || !game.cameras || game.cameras.rigs[m.player.index]?.camera === cam; const both = () => (game.render.multiview ? game.cameras?.rigs : null); lod(body, own, both);
  const socket = (n) => { const o = new THREE.Object3D(); o.name = n; turnNode.add(o); return o; }, mainNode = socket('main'), offNode = socket('off'), sockets = { weapon: new THREE.Object3D(), hand: socket('hand'), chest: socket('chest'), head: socket('head'), grip: mainNode, offhand: offNode };
  // Weapons are their own meshes on the last two bones, so everything shares one shader.
  const hold = (geo, slot) => { const o = new THREE.SkinnedMesh(geo, mat); o.bindMode = THREE.DetachedBindMode; o.bind(skel, new THREE.Matrix4()); o.boundingSphere = body.boundingSphere; o.castShadow = o.receiveShadow = true; o.name = slot ? 'offhand' : 'weapon'; turnNode.add(o); return lod(o, own, both); }, wb = p0.bones - 2, weapon = hold(p0.weapon, 0), offMesh = p0.off ? hold(p0.off, 1) : null;
  sockets.weapon.position.y = p0.ends.tip || 1; mainNode.add(sockets.weapon);
  turnNode.add(body); group.add(turnNode);
  const cloths = p0.specs.map((s, i) => ({ sheet: createSheet(s, rig), start: p0.starts[i] })), P = blank(), shown = blank(), from = blank(), stand = set(blank(), style.stance), guard = set(blank(), { ...style.stance, ...style.guard }), base = blank(), joy = blank();
  for (const c of cloths) if (c.sheet.spec.over) c.sheet.layer(cloths.find((q) => q.sheet.spec === c.sheet.spec.over.spec).sheet);
  const cape = (c) => !!c.sheet.spec.above, laid = [...cloths.filter((c) => !cape(c)), ...cloths.filter(cape)]; for (const c of cloths) if (cape(c)) c.sheet.cover(cloths.filter((q) => !cape(q) && (q.sheet.spec.frame || 'hips') === 'hips').map((q) => q.sheet)); // what lies on top is laid last
  const m = { group, rig, body, weapon, sockets, material: mat, classId, tier, time: Math.random() * 40, speed: 0, phase: 0, bond: 0, bondTo: 0, look: 0, cheer: 0, strideLen: 3, fall: 0, power: 0, guard: 0, gait: createGait(), dodgeWay: 0, vec: new THREE.Vector3(), quat: new THREE.Quaternion(), euler: new THREE.Euler(), parts: p0 };
  const M = new THREE.Matrix4(), M2 = new THREE.Matrix4(), one = new THREE.Vector3(1, 1, 1), scale = new THREE.Vector3(), root = { x: 0, y: 0, z: 0, s: 0, c: 1 };
  m.setProp = (q, pos, quat, k) => { M.compose(pos, quat, scale.setScalar(k)); M2.makeTranslation(-q.rest.x, -q.rest.y, -q.rest.z); M.multiply(M2).toArray(skel.boneMatrices, q.bone * 16); };
  // Stretches a thin rod between two points: bowstrings and arrows. Its rest shape is 1 cm long, up from its own origin.
  m.setBar = (q, a, b, thick) => { eye.subVectors(b, a); const l = eye.length() || 1e-4; m.quat.setFromUnitVectors(seen.set(0, 1, 0), eye.divideScalar(l)); M.compose(a, m.quat, scale.set(thick, l * 100, thick)); M2.makeTranslation(-q.rest.x, -q.rest.y, -q.rest.z); M.multiply(M2).toArray(skel.boneMatrices, q.bone * 16); };
  let last = 'idle'; const Z = Float64Array.of(NaN, 0, 1, 0.1, 0, NaN, 0); // time last seen, state time, fade, length of fade, lean, yaw last seen, drop of the hips. Kept in one row so that writing them leaves nothing behind.
  const slope = { l: 0, r: 0, lp: 0, rp: 0 }, old = { x: 0, z: 0 };

  function choose(state, t, p) {
    weapon.visible = state !== 'cannon'; if (offMesh) offMesh.visible = weapon.visible;
    copy(base, stand); if (m.guard > 0.001) mix(base, stand, guard, m.guard); copy(P, base); const swing = state === 'attack' ? 'attack1' : state === 'cast' ? 'cast1' : state === 'heavy' && p?.move?.label === 'sweep' ? 'sweep' : state;
    if (p?.bow > 0 && style.bow) { style.bow(P, clamp((p.bow - 0.2) / 0.65, 0, 1)); m.drawn = clamp(p.bow / 0.25, 0, 1); return; }
    if (style[swing] && /attack|heavy|sweep|parry|cast|ultimate/.test(swing)) { copy(P, guard); style[swing](P, t, guard, m); m.guard = 1; if (m.float > 0.01) { const k = m.float; P.lfy += 0.1 * k; P.rfy += 0.2 * k; P.lfz += (0.02 - P.lfz) * k; P.rfz += (-0.24 - P.rfz) * k; P.lfpitch += (1.05 - P.lfpitch) * k; P.rfpitch += (1.25 - P.rfpitch) * k; } return; }
    if (state === 'dodge') return evade(P, t, style, m); if (shared(P, state, t, m, style, p)) return; const calm = 1 - m.guard * 0.6; if (m.guard < 0.9) style.idle(P, m.time, m); if (m.guard > 0.001) mix(P, P, guard, m.guard); breathe(P, m.time, calm * 1.1, style.stride * 9);
    // Beside their partner they turn to each other and the light in their clothes wakes. A shared success lifts the weapon to the sky.
    if (m.bond > 0.01) { const k = m.bond * calm * (0.55 + 0.45 * Math.sin(m.time * 0.5)); P.nyaw += (clamp(m.look, -1.1, 1.1) - P.nyaw) * k * 0.8; P.cyaw += clamp(m.look, -1, 1) * 0.16 * k; P.power = Math.max(P.power, m.bond * (0.2 + 0.08 * Math.sin(game.time * 1.9))); }
    // Further apart they still keep an eye on each other: a glance every ten seconds or so, chest following the head.
    else if (m.apart > 0 && calm > 0.8) { const w = Math.sin(m.time * 0.62 + style.stride * 5), k = clamp(w * 5 - 3.6, 0, 1), e = k * k * (3 - 2 * k); P.nyaw += (clamp(m.look, -1.2, 1.2) - P.nyaw) * e * 0.85; P.cyaw += clamp(m.look, -1, 1) * 0.22 * e; P.hyaw += clamp(m.look, -1, 1) * 0.08 * e; }
    if (m.cheer > 0) { const k = clamp(Math.min(m.cheer / 0.5, (2.4 - m.cheer) / 0.35), 0, 1); copy(joy, P); style.ultimate(joy, 0.44, guard); mix(P, P, joy, k * k * (3 - 2 * k)); P.power = Math.max(P.power, k * 0.9); }
  }
  // state and t come from combat; p supplies position, speed and bow. Works for the Echo's stand-in player too.
  function pose(state, t, p) {
    const now = game.time, dt = Z[0] !== Z[0] ? 0 : Math.min(0.1, Math.max(0, now - Z[0])); Z[0] = now; m.time += dt; const x = group.position.x, y = group.position.y, z = group.position.z, yaw = group.rotation.y; root.x = x; root.y = y; root.z = z;
    if (dt > 0) { const v = Math.min(12, Math.sqrt((x - old.x) ** 2 + (z - old.z) ** 2) / dt); const own = p?.vel && p === m.player, vx = own ? p.vel.x : v ? (x - old.x) / dt : 0, vz = own ? p.vel.z : v ? (z - old.z) / dt : 0; m.speed = damp(m.speed, own ? Math.sqrt((vx) ** 2 + (vz) ** 2) : v, 18, dt); m.gait.travel(vx, vz, yaw, dt); if (state === 'dodge' && last !== 'dodge') m.dodgeWay = Math.sqrt((vx) ** 2 + (vz) ** 2) > 1 ? Math.atan2(m.gait.lx, m.gait.lz) : 0; if (state === 'run') m.phase += Math.min(v, 9) * dt / m.strideLen; let turn = Z[5] !== Z[5] ? 0 : yaw - Z[5]; turn = Math.atan2(Math.sin(turn), Math.cos(turn)); Z[4] = damp(Z[4], state === 'run' ? clamp(-turn / dt * 0.045 * Math.min(1, m.speed / 5) * m.gait.tz, -0.3, 0.3) : 0, 9, dt); m.turning = damp(m.turning || 0, turn / dt, 14, dt); m.fall = damp(m.fall, state === 'fall' || (state === 'jump' && p?.vel?.y < 0) ? 1 : 0, 7, dt); m.jolt = damp(m.jolt || 0, 0, 11, dt); m.float = damp(m.float || 0, state === 'ultimate' && p?.grounded === false ? 1 : 0, 9, dt); m.cheer = Math.max(0, m.cheer - dt); m.bond = damp(m.bond, m.bondTo, 2.5, dt); m.guard = damp(m.guard, p?.fighting ? 1 : 0, 5, dt); } old.x = x; old.z = z; Z[5] = yaw;
    if (state !== last || t < Z[1] - 0.001) { copy(from, shown); for (const k of TURNS) from[k] -= Math.round(from[k] / TAU) * TAU; // a full roll or spin ends where it began
      Z[2] = 0; const quick = /attack|heavy|parry|dodge|hurt|cast|ultimate/.test(state); Z[3] = quick ? 0.06 : /attack|heavy|cast|ultimate|dodge/.test(last) ? 0.16 : state === 'land' ? 0.05 : 0.12; last = state; } Z[1] = t; m.drawn = 0;
    choose(state, t, p); m.hook?.(P, t); if (state === 'idle') m.gait.stand(P, yaw, m.turning || 0, dt); else m.gait.lift(); if (state !== 'run') m.gait.loose();
    // Into every start and back from every stop.
    if (state === 'run' || state === 'idle' || state === 'land') { const g = m.gait, f = clamp(g.az * 0.011, -0.2, 0.24), q = clamp(g.ax * 0.011, -0.2, 0.2); P.cpitch += f; P.hpitch += f * 0.4; P.hz -= f * 0.12; P.croll -= q; P.hroll -= q * 0.4; P.hx -= q * 0.12; P.hy -= Math.min(0.05, (Math.abs(f) + Math.abs(q)) * 0.2); }
    if (rig.lefty) P.ox = -P.ox; P.croll += Z[4]; P.hroll += Z[4] * 0.7; P.nroll += Z[4] * 0.35; Z[2] = Math.min(1, Z[2] + dt / Z[3]); if (Z[2] < 1) { const k = Z[2] * Z[2] * (3 - 2 * Z[2]); from.wyaw = P.wyaw + Math.atan2(Math.sin(from.wyaw - P.wyaw), Math.cos(from.wyaw - P.wyaw)); from.oyaw = P.oyaw + Math.atan2(Math.sin(from.oyaw - P.oyaw), Math.cos(from.oyaw - P.oyaw)); mix(shown, from, P, k); shown.oon = P.oon > 0.5 || from.oon > 0.5 ? from.oon + (P.oon - from.oon) * k : 0; } else copy(shown, P);
    ground(state, p, dt); rig.solve(shown); turnNode.rotation.y = shown.spin; m.power = damp(m.power, Math.max(shown.power, p?.ult >= p?.maxUlt && !p?.downed ? 0.3 : 0), 14, dt);
    const u = mat.outfit.chNow.value; u.x = m.power * (0.92 + 0.08 * Math.sin(m.time * 31)); u.y = damp(u.y, (m.jolt || 0) * 0.5, m.jolt > 0.5 ? 60 : 12, dt); u.z = m.time;
    const total = yaw + shown.spin, wind = game.world?.wind || (still.x = 0.75, still.z = 0.5, still.gust = Math.max(0, Math.sin(now * 0.7)) * 0.5, still); root.s = Math.sin(total); root.c = Math.cos(total); const arr = skel.boneMatrices;
    for (let i = 0; i < NB; i++) { M.compose(rig.pos[i], rig.quat[i], one); M2.makeTranslation(-rig.rest[i].x, -rig.rest[i].y, -rig.rest[i].z); M.multiply(M2).toArray(arr, i * 16); }
    NOW[0] = dt; NOW[1] = root.x; NOW[2] = root.y; NOW[3] = root.z; NOW[4] = root.s; NOW[5] = root.c; NOW[6] = wind.x; NOW[7] = wind.z; NOW[8] = wind.gust; NOW[9] = m.time; NOW[10] = p?.grounded === false ? -1e3 : 0.02; NOW[11] = m.power > 0.35 ? m.power - 0.35 : 0;
    for (let i = 0; i < laid.length; i++) { const k = laid[i]; k.sheet.step(NOW, arr); k.sheet.matrices(arr, k.start); }
    M.compose(rig.pos[B.main], rig.quat[B.main], one).toArray(arr, wb * 16); M.compose(rig.pos[B.off], rig.quat[B.off], one).toArray(arr, wb * 16 + 16); m.animate?.(m, dt); skel.fresh = true;
    at(mainNode, B.main); at(offNode, B.off); at(sockets.hand, free); at(sockets.chest, B.chest); at(sockets.head, B.head);
  }
  let turnFoot = false; const fit = { l: 1e-9, r: 1e-9, lp: 1e-9, rp: 1e-9 };
  const free = B[p0.lefty ? 'handR' : 'handL']; function at(o, i) { o.position.copy(rig.pos[i]); o.quaternion.copy(rig.quat[i]); }
  // Height of the ground at a place given from the body, against the root.
  function under(h, fx, fz, s, c) { return h(root.x + fx * c + fz * s, root.z - fx * s + fz * c) - root.y; }
  // Puts each foot on the ground under it, and lowers the hips so the lower leg can reach.
  function ground(state, p, dt) {
    const h = game.world?.heightAt, on = h && p?.grounded !== false && state !== 'jump' && state !== 'fall'; let l = 0, r = 0, lp = 0, rp = 0; if (on) {
      const s = Math.sin(group.rotation.y + shown.spin), c = Math.cos(group.rotation.y + shown.spin), x = root.x, z = root.z, y0 = root.y; const own = p?.pos ? p.pos.y : y0, stood = own - h(x, z) > 0.12; turnFoot = !turnFoot; // one foot a frame is enough: the heights are smoothed below
      if (stood) { fit.l = fit.r = own - y0; fit.lp = fit.rp = 0; } else if (turnFoot) { fit.l = clamp(under(h, shown.lfx, shown.lfz, s, c), -0.45, 0.45); fit.lp = clamp((under(h, shown.lfx, shown.lfz + 0.12, s, c) - fit.l) / 0.12, -0.6, 0.6); } else { fit.r = clamp(under(h, shown.rfx, shown.rfz, s, c), -0.45, 0.45); fit.rp = clamp((under(h, shown.rfx, shown.rfz + 0.12, s, c) - fit.r) / 0.12, -0.6, 0.6); } l = fit.l; r = fit.r; lp = fit.lp; rp = fit.rp; }
    const k = state === 'run' ? 24 : 14; slope.l = damp(slope.l, l, k, dt); slope.r = damp(slope.r, r, k, dt); slope.lp = damp(slope.lp, lp, k, dt); slope.rp = damp(slope.rp, rp, k, dt); Z[6] = damp(Z[6], Math.min(0, slope.l, slope.r), 12, dt);
    shown.lfy += slope.l; shown.rfy += slope.r; shown.lfpitch -= Math.atan(slope.lp) * (shown.lfy - slope.l < 0.03 ? 1 : 0.4); shown.rfpitch -= Math.atan(slope.rp) * (shown.rfy - slope.r < 0.03 ? 1 : 0.4); shown.hy += Z[6];
  }
  m.sheets = () => cloths.map((c) => c.sheet.about(c.start)); // for the cloth test
  m.pose = (state, t, p) => { pose(state, t, p); }; p0.users++; m.wearKey = wearKey(wear); m.dispose = () => { if (m.gone) return; m.gone = true; p0.users--; mat.dispose(); skel.dispose(); }; m.reset = () => { for (const c of cloths) c.sheet.reset(); };
  // The outfit's own moving parts keep state per model, so ask for a fresh set.
  const moving = p0.cast.filter((q) => q.to > q.from && q.animator).map((q) => q.animator({ J, props: p0.props.slice(q.from, q.to), tier, up: (n) => n * J.k + J.hips.y - 0.965 * J.k })); m.animate = moving.length ? (o, dt) => { for (const f of moving) f(o, dt); } : null;
  return m;
}
