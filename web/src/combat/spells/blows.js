// The shared vocabulary of a big hit. Each is several forms laid over each other, lit by a real flash, with a mark left behind.
import * as THREE from 'three';
const A = new THREE.Vector3(), B = new THREE.Vector3(), N = new THREE.Vector3();
export function createBlows(S) {
  const { game, fx } = S, actors = () => S.actors, all = (shake, buzz) => game.players.forEach((q) => { game.cameras.shake(q.index, shake); if (buzz) game.input.rumble(q.index, Math.min(1, shake * 1.3), buzz); });
  return {
    all,
    // Lightning comes down here. size 1 is one foe, 3 is the end of the world.
    smite(pos, size = 1, o = {}) {
      const color = o.color ?? 'stormbinder', tall = o.tall ?? 9; A.copy(pos).y -= 0.1; if (o.column !== false) fx.shape('column', A, { color, radius: 0.36 * size, height: tall, life: 0.26 + 0.12 * size, spin: 5, gain: 1.2 }); fx.shape('crown', A, { color, radius: 0.95 * size, height: 1.0 * size, life: 0.42 + 0.06 * size, from: 0.25, spin: 3 }); if (size > 1.2 || o.dome) fx.shape('dome', A, { color, radius: 2.3 * size, gain: 0.75, life: 0.38 + 0.08 * size, from: 0.15 }); fx.ring(pos, { kind: 'sear', color, radius: 1.5 * size + 0.4, life: 4 + size }); fx.flash(pos, { color, power: 45 * size, range: 8 + 4 * size, life: 0.3 + 0.1 * size, flick: 0.9 });
      B.copy(pos).y += tall; for (let i = 0; i < 1 + size; i++) { N.set(pos.x + (Math.random() - 0.5) * size * 0.6, pos.y, pos.z + (Math.random() - 0.5) * size * 0.6); fx.beam(B, N, { color, width: 0.13 + 0.06 * size, jitter: 0.75, branches: 3, life: 0.3, gain: 2.2 }); }
    },
    // Live current crawling over a body.
    crackle(e, sec = 1.2, color = 'stormbinder') {
      let left = sec, next = 0; const on = (o) => { const a = Math.random() * 6.283, r = e.radius + 0.12; return o.set(e.pos.x + Math.cos(a) * r, e.pos.y + e.height * (0.1 + Math.random() * 0.9), e.pos.z + Math.sin(a) * r); };
      actors().add({ update(dt) { left -= dt; if (!e.alive || left <= 0) return true; if ((next -= dt) <= 0) { next = 0.07 + Math.random() * 0.06; fx.beam(on(A), on(B), { color, width: 0.07, jitter: 0.22, life: 0.1, gain: 1.8 }); if (Math.random() < 0.35) { on(A); B.set(A.x + (Math.random() - 0.5) * 1.4, e.pos.y + 0.05, A.z + (Math.random() - 0.5) * 1.4); fx.beam(A, B, { color, width: 0.06, jitter: 0.25, life: 0.1, gain: 1.6 }); } } return false; } });
    },
    // Water thrown into the air: a crown, a heart of it going straight up, and the wet ground after.
    splash(pos, size = 1, o = {}) {
      A.copy(pos).y -= 0.15; fx.shape('crown', A, { style: 'water', color: 'tidecaller', radius: 1.7 * size, height: 1.7 * size, life: 0.75 + 0.18 * size, from: 0.3, spin: 0.6 }); if (o.jet !== 0) fx.shape('column', A, { style: 'water', color: 'tidecaller', radius: 0.5 * size, height: (o.jet ?? 3.4) * size, life: 0.6 + 0.12 * size, spin: 3 }); if (size > 1.4) fx.shape('crown', A, { style: 'water', color: 'tidecaller', radius: 2.8 * size, height: 0.9 * size, life: 0.9 + 0.2 * size, from: 0.2, delay: 0.06, spin: -0.5 });
      A.copy(pos).y += 0.5; fx.burst('tide', A, { count: 1.4 * size, scale: 0.9 + 0.35 * size }); fx.ring(pos, { kind: 'puddle', color: 'water', add: 0.15, radius: 2 * size, life: 5 }); fx.flash(pos, { color: 'tidecaller', power: 14 * size, range: 9, life: 0.4 });
    },
    // The ground opens and something steps out of the dark.
    gate(pos, size = 1, o = {}) { const color = o.color ?? 'bonesinger'; A.copy(pos).y -= 0.1; fx.shape('vortex', A, { style: 'shadow', color, radius: 1.1 * size, height: 2.3 * size, life: 0.75, spin: 7 }); fx.shape('crown', A, { style: 'shadow', color, radius: 1.5 * size, height: 1.2 * size, life: 0.8, from: 0.25 }); fx.ring(pos, { kind: 'glyph', color, radius: 1.7 * size, life: 1 }); fx.flash(pos, { color, power: 16 * size, range: 8, life: 0.5 }); },
    // Glass going everywhere at once.
    shatter(pos, size = 1) { A.copy(pos); fx.shape('dome', A, { style: 'glass', color: 'glasswright', radius: 2.4 * size, life: 0.5, from: 0.2 }); fx.shape('crown', A, { color: 'glasswright', radius: 1.5 * size, height: 1.3 * size, life: 0.4, from: 0.2 }); A.y += 1; fx.burst('glass', A, { count: 1.8 * size, scale: 0.9 + 0.3 * size }); fx.burst('parry', A, { color: 'glasswright', count: 0.5 * size, scale: 0.7 }); fx.flash(pos, { color: 'glasswright', power: 26 * size, range: 9, life: 0.4 }); },
  };
}
