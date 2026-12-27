// Stormbinder: hits the many, and is never where you left them.
import * as THREE from 'three';
import { GLOW } from '../../core/art.js';
import { tint } from '../colors.js';
import { flat, yawTo } from '../util.js';
const A = new THREE.Vector3(), B = new THREE.Vector3(), COLOR = 'stormbinder';
export const storm = (S) => {
  const { game, fx, status, strike, actors, time } = S;
  const mid = (e, out) => out.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z);
  function bolt(e, p, dmg, from = 12) { mid(e, B); A.set(B.x + (Math.random() - 0.5) * 3, B.y + from, B.z + (Math.random() - 0.5) * 3); fx.beam(A, B, { color: COLOR, width: 0.34, jitter: 0.8, branches: 4, life: 0.28, gain: 2.2 }); fx.burst('storm', B, { count: 1.4 }); fx.ring(e.pos, { color: COLOR, radius: 2.2, life: 0.35 }); fx.ring(e.pos, { kind: 'scorch', color: COLOR, radius: 1.2, life: 4 }); strike(e, p, dmg, 'storm', { knock: 1, weight: 1.4 }); }
  function rodMesh() { const g = new THREE.Group(), iron = game.render.material('brass'), glow = game.render.glow(tint(COLOR), GLOW.magic); const shaft = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.05, 2.1, 7), iron); shaft.position.y = 0.95; g.add(shaft);
    for (const y of [0.7, 1.15, 1.6]) { const r = new THREE.Mesh(new THREE.TorusGeometry(0.1, 0.022, 6, 14).rotateX(Math.PI / 2), glow); r.position.y = y; g.add(r); } const t = new THREE.Mesh(new THREE.ConeGeometry(0.085, 0.42, 5), glow); t.position.y = 2.15; g.add(t); g.traverse((o) => (o.castShadow = o.isMesh)); game.scene.add(g); return g; }
  return {
    spell1: { name: 'Chain', cost: 28, at: 0.2, end: 0.46, range: 13, cast(p, yaw, first) { S.combo.prism(p, yaw);
      S.hand(p, A); let from = A.clone(), dmg = 24, last = null; const seen = new Set(); let e = first;
      if (!e) { B.set(p.pos.x + Math.sin(yaw) * 9, p.pos.y + 1, p.pos.z + Math.cos(yaw) * 9); fx.beam(from, B, { color: COLOR, jitter: 0.5, branches: 3, width: 0.16 }); return; }
      for (let i = 0; e && i < 6 + p.mod('jumps', 0); i++) { // each jump is a beat later, so you can watch it travel
        const to = mid(e, new THREE.Vector3()), foe = e, a = from, d = dmg, wet = status.wet(e); seen.add(e);
        time.after(i * 0.07, () => { fx.beam(a, to, { color: COLOR, width: wet ? 0.28 : 0.2, jitter: 0.55, branches: wet ? 4 : 2, life: 0.32, gain: 2 }); fx.burst('storm', to); if (foe.alive) strike(foe, p, d * (wet ? 1.35 : 1), 'storm', { knock: 1.5, weight: 1.2 }); S.combo.chain(p, foe, d, a, to); if (wet) fx.ring(foe.pos, { color: COLOR, radius: 2.4, life: 0.4 }); });
        from = to; dmg *= 0.86; last = e; e = null; let best = wet ? 9.5 : 5.5; if (i >= 3 + p.mod('jumps', 0) && !wet) break; for (const q of game.entities.near(last.pos, best, 'enemy')) { const l = flat(q.pos, last.pos); if (!seen.has(q) && l < best) { best = l; e = q; } }
      }
    } },
    spell2: { name: 'Anchor', cost: 22, at: 0.16, end: 0.36, range: 12, single: true, free: (p) => !!p.rod, cast(p, yaw, target) {
      if (p.rod) { const r = p.rod, was = p.pos.clone(); was.y += 1; fx.burst('storm', was, { count: 2 }); p.pos.copy(r.spot); p.vel.set(0, 0, 0); p.grounded = true; p.invuln = Math.max(p.invuln, 0.3); mid({ pos: p.pos, height: 1.8 }, B); fx.beam(was, B, { color: COLOR, width: 0.42, jitter: 0.5, branches: 5, life: 0.35, gain: 2.4 }); fx.burst('storm', B, { count: 2.5 }); fx.ring(p.pos, { color: COLOR, radius: 4, life: 0.5, gain: 1.6 }); game.cameras.shake(p.index, 0.4); game.input.rumble(p.index, 0.7, 140);
        for (const e of game.entities.near(p.pos, 3.6, 'enemy')) { strike(e, p, 26 * p.mod('blink'), 'storm', { knock: 7, weight: 2 }); e.stagger = Math.max(e.stagger || 0, e.isBoss ? 0.15 : 0.8); } r.life = 0; return; }
      const d = target ? Math.min(12, flat(p.pos, target.pos) - 1.6) : 9, spot = new THREE.Vector3(p.pos.x + Math.sin(yaw) * d, 0, p.pos.z + Math.cos(yaw) * d); game.world.collide(spot, 0.6); spot.y = game.world.heightAt(spot.x, spot.z); const mesh = rodMesh(), from = S.hand(p, new THREE.Vector3()); let t = 0, next = 0, down = false;
      const trail = fx.trail(mesh, { color: COLOR, width: 0.16, life: 0.25, lift: 1 });
      p.rod = actors.add({ spot, life: 10, update(dt) {
        t += dt; this.life -= dt; const k = Math.min(1, t / 0.3); mesh.position.lerpVectors(from, spot, k); mesh.position.y += Math.sin(k * Math.PI) * 2.2; mesh.rotation.set(down ? 0.1 : (1 - k) * 2.2, yaw, 0);
        if (k >= 1 && !down) { down = true; trail.stop(); fx.ring(spot, { color: COLOR, radius: 2, life: 0.4 }); fx.burst('dust', spot); fx.ring(spot, { kind: 'glyph', color: COLOR, radius: 1.4, life: 9.6, gain: 0.8 }); }
        if (down && (next -= dt) <= 0) { next = 1.1; const e = game.entities.nearest(spot, 5, 'enemy'); if (e) { A.copy(spot).y += 2.2; mid(e, B); fx.beam(A, B, { color: COLOR, jitter: 0.4, width: 0.1 }); strike(e, p, 5, 'storm', { knock: 0, weight: 0.4 }); } }
        return this.life <= 0; }, dispose() { trail.stop(); game.scene.remove(mesh); mesh.traverse((o) => o.geometry?.dispose()); if (p.rod === this) p.rod = null; } });
    } },
    ultimate: { name: 'Sky Wound', at: 0.45, end: 0.9, range: 24, cast(p, yaw, target) {
      const at = target ? target.pos.clone() : S.ahead(p, yaw, 8); let e = target, left = 8 * p.mod('ultTime'), next = 0.2, puff = 0; const slot = fx.ring(at, { kind: 'glyph', color: COLOR, radius: 6, life: 8, gain: 0.9 });
      actors.add({ update(dt) { left -= dt; if (!e?.alive) e = game.entities.nearest(at, 14, 'enemy'); if (e) { const k = 1 - Math.exp(-2.4 * dt); at.x += (e.pos.x - at.x) * k; at.z += (e.pos.z - at.z) * k; } at.y = game.world.heightAt(at.x, at.z); fx.move(slot, at);
        if ((puff -= dt) <= 0) { puff = 0.13; B.copy(at).y += 7.2; fx.burst('cloud', B, { scale: 1.25 }); }
        if ((next -= dt) <= 0) { next = 0.42; const near = game.entities.near(at, 6, 'enemy'), foe = near[Math.floor(Math.random() * near.length)]; if (foe) { bolt(foe, p, status.wet(foe) ? 24 : 17, 7); game.players.forEach((q) => game.cameras.shake(q.index, 0.12)); } else { A.copy(at).y += 7; B.set(at.x + (Math.random() - 0.5) * 9, 0, at.z + (Math.random() - 0.5) * 9); B.y = game.world.heightAt(B.x, B.z); fx.beam(A, B, { color: COLOR, width: 0.25, jitter: 0.8, branches: 3 }); fx.burst('storm', B); } }
        return left <= 0; } });
    } },
  };
};
