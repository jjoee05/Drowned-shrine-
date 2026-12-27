// The Sky Engine: one per level, never in the way of the gate. Two arms, two people, and the sky turns with the machine.
// Rules: both hold an arm and push the same way. Stop the needle on the lit mark. The third mark is alive: stay with it.
import * as THREE from 'three';
import { createKit, say, litMesh, glowSet, lightColumn, PALETTE, GLOW, ease, damp } from '../kit.js';
import { at, block, lathe, merge, paving, weather } from '../geo.js';
const TAU = Math.PI * 2, wrap = (a) => a - TAU * Math.floor((a + Math.PI) / TAU), half = (a) => a - Math.PI * Math.round(a / Math.PI), TICKS = 36, ARM = 3.05, TOP = 7.3, NEAR = 0.13;
const TAKE = say('interact', 'Take the arm'), HELD = say('interact', 'Let go', 'Push together'), WAIT = say('interact', 'Let go', 'It takes two');
// What the sky does as each mark locks. The last one stays.
const SKIES = { 'r1-l1': ['dusk', 'night', 'boss'], 'r1-l2': ['dusk', 'night', 'dusk'], 'r1-l3': ['night', 'dusk', 'day'] };
export default function engine(game, spec, root) {
  const kit = createKit(game, spec, root), { rnd } = kit, skies = SKIES[spec.level] || SKIES['r1-l1'], roofed = spec.level === 'r1-l3', top = roofed ? 4.6 : TOP;
  let stage = 0, solved = false, theta = 0.35, v = 0, hold = 0, creak = 0, tickAt = 0, told = -1, clock = 0, spin = 0, wake = 0; const grip = [-1, -1], hp = [0, 0], push = [0, 0], bot = [null, null], face = [0, 0];
  const marks = [1.25 + rnd() * 0.25, -1.3 - rnd() * 0.2, 1.1 + rnd() * 0.3]; marks[1] += marks[0]; marks[2] += marks[1]; let mark = theta + marks[0]; const start = theta; let from = theta;
  // ---- stone: a worn round floor, a drum for the shaft, and two horns that carry the rings
  const stone = [paving(1.5, 5.3, 4, rnd, 0, 0.94), weather(lathe([[0, 1.0], [0.62, 1.0], [0.78, 0.9], [0.82, 0.72], [1.0, 0.6], [1.06, 0.3], [1.3, 0.2], [1.36, 0], [1.36, -0.5]].reverse(), 20), 0.03, 0.4, 4)];
  // each horn is one leaning tusk of laid stone: courses bite into each other, and brass straps hold the joints
  const straps = []; if (!roofed) for (const s of [-1, 1]) { const N = 8, x = (y) => 7.25 - 0.0372 * y * y, wide = (y) => 1.75 - y * 0.125; for (let k = 0; k < N; k++) { const y = k * 1.04, m = y + 0.52, w = wide(m), turn = s * Math.atan(0.0744 * m); stone.push(at(weather(block(w * 0.8, 1.16, w, 0.09, 2.2), 0.04, 0.55, 31 + k + (s > 0 ? 40 : 0)), s * x(m), m, 0, (rnd() - 0.5) * 0.05, 0, turn)); if (k % 2) straps.push(at(new THREE.BoxGeometry(wide(y) * 0.8 + 0.1, 0.13, wide(y) + 0.1), s * x(y), y + 0.02, 0, 0, 0, turn)); }
    straps.push(at(new THREE.TorusGeometry(0.42, 0.12, 8, 24), s * (x(top) - 0.62), top, 0, 0, 0, 0).rotateY(0), at(new THREE.CylinderGeometry(0.3, 0.42, 0.75, 12), s * (x(top) - 0.35), top, 0, 0, 0, Math.PI / 2)); stone.push(at(weather(block(2.3, 0.5, 2.5, 0.09, 2), 0.05, 0.6, 77 + s), s * 7.25, 0.12, 0)); kit.solids.push({ x: s * 7.1, z: 0, hx: 0.8, hz: 0.9, top: 8 }); }
  kit.mesh(merge(stone), kit.mat('stone', { moss: 0.05 }), 0, 0, 0, { mirror: true }); kit.solids.push({ x: 0, z: 0, r: 1.34, top: 3 });
  // ---- the capstan: two arms with upright grips, and the needle between them
  const tor = (r, t, a = 64, y = 0) => at(new THREE.TorusGeometry(r, t, 7, a), 0, y, 0, 0, Math.PI / 2), arms = [], lit = [], X = Math.sin, Z = Math.cos;
  for (const s of [1, -1]) { arms.push(at(new THREE.CylinderGeometry(0.075, 0.13, 2.7, 8), 0, 1.16, s * 1.95, 0, s * Math.PI / 2), at(new THREE.CylinderGeometry(0.06, 0.075, 0.85, 8), 0, 1.24, s * 3.16), at(new THREE.SphereGeometry(0.105, 10, 8), 0, 0.8, s * 3.16), at(new THREE.TorusGeometry(0.14, 0.035, 6, 14), 0, 1.16, s * 1.4), at(new THREE.TorusGeometry(0.115, 0.03, 6, 14), 0, 1.16, s * 2.6), at(new THREE.CylinderGeometry(0.03, 0.03, 1.5, 6), 0, 1.5, s * 1.05, 0, s * 0.95)); lit.push(at(new THREE.SphereGeometry(0.1, 10, 8), 0, 1.74, s * 3.16), at(new THREE.TorusGeometry(0.085, 0.02, 5, 14), 0, 1.42, s * 3.16, 0, Math.PI / 2)); }
  arms.push(lathe([[0.5, 0.98], [0.5, 1.08], [0.36, 1.12], [0.34, 1.34], [0.2, 1.5], [0.13, 1.9], [0.11, top - 3.4], [0.22, top - 3.2], [0.09, top - 3.0], [0, top - 2.98]], 14), tor(0.42, 0.05, 28, 1.13), tor(0.2, 0.035, 18, 1.9));
  // a pointer at each end, so both people have one straight ahead of them, behind their partner
  for (const e of [1, -1]) { arms.push(at(new THREE.BoxGeometry(0.12, 0.05, 1.5), 0, 0.36, e * 3.2), at(new THREE.CylinderGeometry(0.04, 0.05, 0.5, 6), 0, 0.58, e * 3.16)); lit.push(at(new THREE.ConeGeometry(0.17, 0.62, 4).scale(1, 1, 0.45), 0, 0.36, e * 4.1, 0, e * Math.PI / 2)); }
  if (straps.length) litMesh(kit, 'brass', straps, [], { mirror: true, cast: false, clear: 3.2 });
  const rotor = litMesh(kit, 'brass', arms, lit, { mirror: true }); rotor.m.position.set(0, 0, 0);
  // ---- the dial on the floor
  const dial = glowSet(kit, Array.from({ length: TICKS }, (_, i) => { const a = i / TICKS * TAU; return at(new THREE.BoxGeometry(0.1, 0.035, i % 3 ? 0.26 : 0.46), X(a) * 4.72, 0.19, Z(a) * 4.72, a); }));
  const star = kit.glow(PALETTE.parry, GLOW.magic);
  // the mark behind you belongs to your partner: it is not drawn right in front of your lens
  star.onBeforeCompile = (sh) => { sh.vertexShader = 'varying float vFar;\n' + sh.vertexShader.replace('#include <project_vertex>', '#include <project_vertex>\n vFar = length(mvPosition.xyz);'); sh.fragmentShader = 'varying float vFar;\n' + sh.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n if (vFar < 3.6) discard;'); }; star.customProgramCacheKey = () => 'engine-mark';
  const target = kit.mesh(merge([1, -1].flatMap((e) => [at(new THREE.OctahedronGeometry(0.26).scale(0.7, 1.7, 0.7), 0, 1.05, e * 4.72), at(new THREE.TorusGeometry(0.46, 0.04, 6, 28), 0, 0.2, e * 4.72, 0, Math.PI / 2), at(new THREE.CylinderGeometry(0.02, 0.05, 2.6, 5), 0, 2.7, e * 4.72)])), star, 0, 0, 0, { cast: false });
  // ---- the rings: ribs, rivets and a line of old light on each
  const ring = (r, t, n) => { const plain = [new THREE.TorusGeometry(r, t, 8, 72), new THREE.TorusGeometry(r - t * 1.5, t * 0.35, 5, 64), new THREE.TorusGeometry(r + t * 1.25, t * 0.3, 5, 64)], glow = []; for (let i = 0; i < n; i++) { const a = i / n * TAU; plain.push(at(new THREE.BoxGeometry(t * 3.7, t * 1.5, t * 2.7), Math.cos(a) * r, Math.sin(a) * r, 0, 0, 0, a)); const b = a + TAU / n / 2; for (const s of [-1, 1]) glow.push(at(new THREE.BoxGeometry(t * 0.5, r * TAU / n * 0.5, 0.02), Math.cos(b) * r, Math.sin(b) * r, s * t * 1.0, 0, 0, b)); } for (const s of [-1, 1]) plain.push(at(new THREE.CylinderGeometry(t * 0.9, t * 1.3, t * 5, 10), s * (r + t * 1.6), 0, 0, 0, 0, Math.PI / 2)); const L = litMesh(kit, 'brass', plain, glow, { mirror: true, cast: r > 4, clear: 4 }); L.m.position.y = top; return L; };
  const rings = roofed ? [ring(1.9, 0.09, 12), ring(1.45, 0.075, 10)] : [ring(4.35, 0.17, 18), ring(3.45, 0.14, 14), ring(2.6, 0.11, 12)];
  const core = kit.glow(PALETTE.moon, GLOW.hint), heart = kit.mesh(merge([new THREE.IcosahedronGeometry(roofed ? 0.34 : 0.72, 2), ...[0, 1, 2].map((k) => at(new THREE.OctahedronGeometry(0.12).scale(0.6, 2.2, 0.6), X(k * TAU / 3) * (roofed ? 0.75 : 1.5), 0, Z(k * TAU / 3) * (roofed ? 0.75 : 1.5)))]), core, 0, top, 0, { cast: false }), beam = lightColumn(kit, roofed ? 0.5 : 1.0, 0.3, 46, root, 0, top, 0);
  kit.hints = ['It takes both of you: one on each arm, pushing the same way round', 'Stop the needle on the bright mark, then let it rest', 'The last mark walks away. Follow it together'];
  const W = new THREE.Vector3(), sky = (k, sec) => { if (skies[k]) game.render.setMood(skies[k], sec); };
  const heal = (k) => game.world.heal?.(spec.x, spec.z, [18, 34, 60][k]);
  function lock() {
    game.events.emit('engine:lock', { n: stage, x: spec.x, z: spec.z }); kit.sound('lit', 0, 0, stage * 2); spin = 1; hold = 0; v = 0; if (told < stage) sky(stage, 5); told = stage; heal(stage); kit.advance(); kit.fx('light', kit.toWorld(0, 0, 2.5), { color: stage === 2 ? 'moon' : 'safe', radius: 16, life: 2.4 }); kit.fx('ring', kit.toWorld(0, 0, 0.3), { color: 'safe', radius: 9 + stage * 7, life: 1.6 }); game.players.forEach((_, i) => { kit.rumble(i, 0.6, 260); if (Math.hypot(kit.pl[i].x, kit.pl[i].z) < 15) game.cameras.shake(i, 0.3); });
    stage++; from = theta; if (stage < 3) mark = start + marks[stage]; else { solved = true; grip.fill(-1); kit.celebrate(0, 0, 1.4); game.events.emit('engine:awake', { x: spec.x, z: spec.z }); }
  }
  const spot = (k) => theta + k * Math.PI; // where arm k points
  function hands(dt) {
    kit.pl.forEach((l, i) => {
      const p = game.players[i], other = grip[1 - i], r = Math.hypot(l.x, l.z);
      if (grip[i] >= 0) {
        if (p.downed || p.hp < hp[i] - 0.5 || kit.pressedHold[i] || game.input.players[i].jump?.pressed || game.input.players[i].dodge?.pressed) { grip[i] = -1; kit.pressedHold[i] = false; kit.sound('drop', l.x, l.z); return; }
        const a = spot(grip[i]), tx = Z(a), tz = -X(a), c = Math.cos(spec.yaw || 0), s = Math.sin(spec.yaw || 0), vx = p.vel.x * c - p.vel.z * s, vz = p.vel.x * s + p.vel.z * c, want = bot[i] ?? Math.max(-1, Math.min(1, (vx * tx + vz * tz) / 3)); push[i] = damp(push[i], Math.abs(want) < 0.2 ? 0 : want, 12, dt);
      } else { push[i] = 0; if (!p.downed && r > 1.4 && r < 4.6) { let best = -1, bd = 1.35; for (const k of [0, 1]) { if (k === other) continue; const d = Math.hypot(l.x - X(spot(k)) * ARM, l.z - Z(spot(k)) * ARM); if (d < bd) { bd = d; best = k; } } if (best >= 0) { kit.act[i] = TAKE; if (game.input.players[i].interact.pressed) { grip[i] = best; face[i] = 0.9; hp[i] = p.hp; kit.sound('take', l.x, l.z); kit.rumble(i, 0.3); } } } }
    });
  }
  kit.pressedHold = [false, false];
  function seat(dt) { // each pair of hands stays on its arm, a step behind the way it is being pushed
    kit.pl.forEach((l, i) => { if (grip[i] < 0) return; const p = game.players[i], lean = Math.abs(v) > 0.02 ? Math.sign(v) : Math.sign(push[i]) || (i ? 1 : 1), a = spot(grip[i]) - lean * 0.17, rig = game.cameras.rigs[i]; face[i] = Math.max(0, face[i] - dt); if (bot[i] == null) rig.yaw += v * dt + (face[i] > 0 ? wrap(spot(grip[i]) + (spec.yaw || 0) - rig.yaw) * Math.min(1, dt * 7) : 0); kit.toWorld(X(a) * ARM, Z(a) * ARM, 0, W); p.pos.x += (W.x - p.pos.x) * 0.5; p.pos.z += (W.z - p.pos.z) * 0.5; hp[i] = Math.max(hp[i], p.hp); kit.act[i] = grip[1 - i] < 0 ? WAIT : HELD; });
  }
  const show = (dt) => {
    spin = Math.max(0, spin - dt * 0.28); wake = damp(wake, solved ? 1 : stage * 0.22, 1.6, dt); const drift = solved ? 0.22 : 0; clock += dt * (drift + spin * spin * 2.6); rotor.m.rotation.y = theta;
    rings.forEach((L, i) => { const g = theta * (0.9 - i * 0.22) + clock * (1 - i * 0.24); if (i === 0) L.m.rotation.set(g, 0, 0); else if (i === 1) L.m.rotation.set(0.5 + clock * 0.2, g * 1.3, 0.35); else L.m.rotation.set(g * 1.1, 0.8 - clock * 0.3, g * 0.6); L.set((stage > i || solved ? GLOW.magic : 0.12) + spin * 1.6); });
    heart.rotation.y = theta * 2 + kit.time * 0.3 + clock; core.emissiveIntensity = 0.5 + wake * 2.2 + spin * 2; beam.set(wake > 0.6 ? (wake - 0.6) * 2.4 : 0, kit.time);
    target.visible = !solved; target.position.y = 0.05 + Math.sin(kit.time * 3) * 0.05; target.rotation.y = mark; star.emissiveIntensity = GLOW.magic * (1 + hold * 1.5);
    const n = theta, d = half(mark - n); for (let i = 0; i < TICKS; i++) { const a = i / TICKS * TAU, e = half(a - n), between = !solved && Math.sign(e) === Math.sign(d) && Math.abs(e) < Math.abs(d); dial.set(i, solved ? 0.7 + 0.5 * Math.sin(kit.time * 1.6 - i * 0.7) : between ? 0.95 : 0.16); }
    rotor.clear.value = grip[0] >= 0 || grip[1] >= 0 ? 1.6 : 4; rotor.set(solved ? GLOW.magic : 0.5 + Math.min(1.4, Math.abs(v) * 2.2) + (grip[0] >= 0 && grip[1] >= 0 ? 0.4 : 0) + hold);
  };
  function update(dt) {
    kit.tick(dt); if (solved) { show(dt); return; }
    for (const i of [0, 1]) if (grip[i] >= 0 && game.input.players[i].interact.pressed) kit.pressedHold[i] = true;
    hands(dt);
    const both = grip[0] >= 0 && grip[1] >= 0, same = both && push[0] * push[1] > 0, w = same ? Math.sign(push[0]) * Math.min(Math.abs(push[0]), Math.abs(push[1])) * 0.62 : 0, d0 = half(mark - theta), slow = Math.abs(d0) < NEAR * 1.6 ? 0.55 : 1;
    v = damp(v, w * slow, same ? 3.2 : 7, dt); theta += v * dt; if (stage === 2) mark += (Math.sin(kit.time * 0.6) * 0.09 + 0.17) * (both ? 1 : 0) * dt;
    if (told < stage && Math.abs(theta - from) > 0.3) { told = stage; sky(stage, 9); } // the sun leaves its place as soon as the arms truly move, so shadows sweep the ground while they push
    const strain = !same && (Math.abs(push[0]) > 0.4 || Math.abs(push[1]) > 0.4); if (strain) { creak -= dt; rotor.m.position.x = Math.sin(kit.time * 60) * 0.006; if (creak <= 0) { creak = 1.1; kit.sound('stuck', 0, 0); [0, 1].forEach((i) => Math.abs(push[i]) > 0.4 && kit.rumble(i, 0.2)); } } else rotor.m.position.x = 0;
    if (Math.abs(theta - tickAt) > TAU / TICKS) { tickAt = theta; kit.sound('ratchet', X(theta) * 3, Z(theta) * 3, stage); game.events.emit('engine:turn', { k: Math.min(1, Math.abs(v) / 0.62) }); if (both) game.players.forEach((_, i) => kit.rumble(i, 0.12, 40)); }
    const d = Math.abs(half(mark - theta)), on = both && d < (stage === 2 ? 0.2 : NEAR) && (stage === 2 || Math.abs(v) < 0.09); hold = Math.max(0, Math.min(1, hold + dt * (on ? (stage === 2 ? 0.42 : 1.6) : -0.8))); seat(dt); if (hold >= 1) lock(); show(dt);
  }
  show(0);
  return {
    kit, update, get ahead() { return half(mark - theta); }, arm: (k) => [X(spot(k)) * ARM, Z(spot(k)) * ARM], holds: (i) => grip[i] >= 0, get held() { return grip.every((q) => q >= 0); }, get stage() { return stage; }, of: 3, get solved() { return solved; }, get hint() { return kit.hint; }, dispose: kit.dispose, floorAt: (x, z) => (Math.hypot(x, z) < 5.3 ? 0.16 : null),
    // Solved before the pair fell: the sky is already turned.
    skip() { stage = 3; solved = true; theta = start + marks[2]; wake = 1; [0, 1, 2].forEach(heal); sky(2, 0.1); },
    solve(run, put) { let t = 0; put(0, X(spot(0)) * ARM, Z(spot(0)) * ARM); put(1, X(spot(1)) * ARM, Z(spot(1)) * ARM); run(0.1); grip[0] = 0; grip[1] = 1; hp[0] = game.players[0].hp; hp[1] = game.players[1].hp; while (!solved && t < 90) { const d = half(mark - theta), go = Math.abs(d) < (stage === 2 ? 0.02 : 0.06) ? 0 : Math.sign(d) * Math.min(1, Math.abs(d) * 3 + 0.25); bot[0] = bot[1] = go; run(1 / 30); t += 1 / 30; } bot[0] = bot[1] = null; return solved; },
  };
}
