// Glasswright: turns other people's attacks into their own, including the other player's.
import * as THREE from 'three';
import { crystal } from '../materials.js';
import { clamp, flat } from '../util.js';
const COLOR = 'glasswright', A = new THREE.Vector3();
export const glass = (S) => {
  const { game, fx, strike, actors, projectiles, status } = S;
  const shardGeo = (w, h, seed) => { const pts = [], n = 6; for (let i = 0; i < n; i++) { const a = i / n * 6.283 + seed, r = 0.8 + 0.2 * Math.sin(seed * 7 + i * 2.6); pts.push(new THREE.Vector2(Math.cos(a) * w * r, Math.sin(a) * h * r)); } return new THREE.ExtrudeGeometry(new THREE.Shape(pts), { depth: 0.05, bevelEnabled: true, bevelThickness: 0.025, bevelSize: 0.03, bevelSegments: 1 }); };
  const paneMat = (opacity = 0.3) => crystal({ opacity });
  return {
    spell1: { name: 'Mirror', cost: 26, at: 0.14, end: 0.36, range: 14, cast(p, yaw) {
      const pos = S.ahead(p, yaw, 1.9), root = new THREE.Group(), mat = paneMat(), nx = Math.sin(yaw), nz = Math.cos(yaw), W = 1.5; pos.y += 1.35; root.position.copy(pos); root.rotation.y = yaw;
      const parts = [[0, 0, .8, 1.25], [-1.0, .25, .5, .8], [1.0, -.1, .5, .85], [-.55, -1.05, .3, .32], [.6, 1.0, .33, .36]].map(([x, y, w, h], i) => { const m = new THREE.Mesh(shardGeo(w, h, i * 1.7), mat); m.position.set(x, y, 0); m.userData = { x, y, i }; root.add(m); return m; }); game.scene.add(root); fx.burst('glass', pos, { count: 0.8 }); let left = 5.5 * p.mod('mirror'), age = 0, flash = 0;
      const shield = { owner: p, block(a, b, q) { if (q.team === 'player') return null; const d0 = (a.x - pos.x) * nx + (a.z - pos.z) * nz, d1 = (b.x - pos.x) * nx + (b.z - pos.z) * nz; if (d0 * d1 > 0 && Math.abs(d1) > 0.35) return null; const side = (b.x - pos.x) * nz - (b.z - pos.z) * nx; if (Math.abs(side) > W + 0.3 || Math.abs(b.y - pos.y) > 1.8) return null; flash = 1; fx.burst('glass', b, { count: 0.8 }); fx.burst('parry', b, { color: COLOR, count: 0.6 }); return 'reflect'; } }; projectiles.shields.add(shield); const thing = S.things.add({ kind: 'mirror', owner: p, pos, yaw, flash() { flash = 1; } });
      const off = S.onPlayerHit((target, hit) => { const s = hit.source?.pos; if (!s || hit.projectile) return; if (((s.x - pos.x) * nx + (s.z - pos.z) * nz) > 0 && ((target.pos.x - pos.x) * nx + (target.pos.z - pos.z) * nz) < 0 && flat(target.pos, pos) < 3) { flash = 1; strike(hit.source, p, hit.amount, 'glass', { knock: 4, weight: 1.5, burst: 'glass' }); } });
      actors.add({ update(dt) { left -= dt; age += dt; flash = Math.max(0, flash - dt * 3); const k = clamp(age * 5, 0, 1), e = 1 + 2.2 * (k - 1) ** 3 + 1.2 * (k - 1) ** 2; for (const m of parts) { const u = m.userData; m.scale.setScalar(Math.max(0.01, e)); m.position.set(u.x * e, u.y * e + Math.sin(age * 1.6 + u.i) * 0.05, flash * 0.12 * Math.sin(u.i * 4)); m.rotation.set(Math.sin(age + u.i) * 0.05, Math.sin(age * 0.8 + u.i * 2) * 0.09, 0); } mat.crystal.uPow.value = 1 + flash * 2.5; mat.crystal.uTime.value = game.time; mat.opacity = 0.3 * clamp(left * 3, 0, 1) + flash * 0.3; return left <= 0; }, dispose() { off(); projectiles.shields.delete(shield); S.things.delete(thing); fx.burst('glass', pos, { count: 2 }); game.scene.remove(root); for (const m of parts) m.geometry.dispose(); mat.dispose(); } });
    } },
    // The copy performs the last three seconds again: your steps, and your hits at 60%.
    spell2: { name: 'Echo', cost: 36, at: 0.14, end: 0.34, single: true, cast(p) {
      const tape = p.tape.slice(), n = tape.length; if (n < 6) return; const body = game.characters.build(p.classId), mat = paneMat(0.34); const own = new Set(); body.group.traverse((o) => { if (o.isMesh) { for (const m of [].concat(o.material)) own.add(m); o.material = mat; o.castShadow = false; } }); for (const m of own) m.dispose?.(); game.scene.add(body.group);
      const ghost = { pos: new THREE.Vector3(), yaw: 0 }, start = tape[0].t; let t = 0, i = 0, puff = 0; const fake = { ...p, parrying: 0, downed: false }; delete fake.tape;
      actors.add({ update(dt) { t += dt; while (i < n && tape[i].t - start <= t) { const f = tape[i++]; ghost.pos.set(f.x, f.y, f.z); ghost.yaw = f.yaw; fake.state = f.state; fake.stateTime = f.st; if (f.hit) { S.melee.hit(p, f.hit, 1, 0.6 * p.mod('echo'), ghost); if (f.hit.twin) S.melee.hit(p, f.hit, -1, 0.6 * p.mod('echo'), ghost); } }
        mat.crystal.uTime.value = game.time;
        body.group.position.copy(ghost.pos); body.group.rotation.y = ghost.yaw; fake.pos = ghost.pos; fake.yaw = ghost.yaw; body.pose(fake.state, fake.stateTime, fake); if ((puff -= dt) <= 0) { puff = 0.12; fx.burst('glass', A.copy(ghost.pos).setY(ghost.pos.y + 1), { count: 0.08, scale: 0.6 }); } return i >= n; }, dispose() { fx.burst('glass', A.copy(ghost.pos).setY(ghost.pos.y + 1), { count: 2.4 }); game.scene.remove(body.group); body.group.traverse((o) => o.geometry?.dispose()); body.dispose?.(); mat.dispose(); } });
      fx.burst('glass', S.hand(p, A), { count: 1 });
    } },
    ultimate: { name: 'Kaleidoscope', at: 0.4, end: 0.8, cast(p) {
      const pos = p.pos.clone(), R = 9, root = new THREE.Group(), mat = paneMat(), N = 18; let left = 10 * p.mod('ultTime'), age = 0; const geo = shardGeo(0.32, 1, 2.1), inst = new THREE.InstancedMesh(geo, mat, N), M = new THREE.Object3D(); inst.frustumCulled = false; root.add(inst); game.scene.add(root); fx.ring(pos, { kind: 'glyph', color: COLOR, radius: R, life: 10, gain: 0.9 }); fx.ring(pos, { color: COLOR, radius: R + 2, life: 0.7, gain: 2 }); const zone = { pos, r: R }; S.kaleidos.add(zone);
      actors.add({ update(dt) { left -= dt; age += dt; const k = clamp(Math.min(age * 2, left * 2), 0, 1); for (let i = 0; i < N; i++) { const a = i / N * 6.283 + age * (i % 2 ? 0.35 : -0.25), r = (i % 2 ? R * 0.94 : R * 0.8) * k; M.position.set(pos.x + Math.cos(a) * r, pos.y + 2 + Math.sin(age * 1.3 + i) * 0.6 + (i % 2) * 1.2, pos.z + Math.sin(a) * r); M.rotation.set(Math.sin(age + i) * 0.3, -a + age * 1.2, age * 0.5 + i); M.scale.setScalar(k); M.updateMatrix(); inst.setMatrixAt(i, M.matrix); } inst.instanceMatrix.needsUpdate = true; mat.crystal.uTime.value = game.time; return left <= 0; }, dispose() { S.kaleidos.delete(zone); fx.burst('glass', A.copy(pos).setY(pos.y + 2), { count: 5, spread: R * 0.8 }); game.scene.remove(root); inst.dispose(); geo.dispose(); mat.dispose(); } });
      for (const e of game.entities.near(pos, 5, 'enemy')) { strike(e, p, 30, 'glass', { knock: 9, weight: 2.4, burst: 'glass' }); status.slow(e, 0.6, 3); }
    } },
  };
};
