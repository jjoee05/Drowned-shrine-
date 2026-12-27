// The upgrades that change how a class plays. Numbers live in upgrades.js; this is where the abilities happen.
import * as THREE from 'three';
import { flat, yawTo } from './util.js';
const A = new THREE.Vector3(), B = new THREE.Vector3();
export function createPerks(S) {
  const { game, fx, time, status } = S, chest = (e, o) => o.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z);
  // A single bolt from the sky.
  function bolt(p, e, dmg, tag = 'bolt') { if (!e?.alive) return; chest(e, B); A.set(B.x + (Math.random() - 0.5) * 2, B.y + 8, B.z + (Math.random() - 0.5) * 2); fx.beam(A, B, { color: 'stormbinder', width: 0.26, jitter: 0.7, branches: 3, life: 0.28, gain: 2 }); fx.ring(e.pos, { color: 'stormbinder', radius: 2, life: 0.35 }); S.strike(e, p, dmg, 'storm', { knock: 1.5, weight: 1.4, tag }); }
  const around = (p, r, fn) => { for (const e of game.entities.near(p.pos, r, 'enemy')) fn(e); };
  return {
    bolt,
    // Something came at this player: dodged late, parried, or landed.
    answer(p, foe, power = 36) { if (p.has('eyebolt') && foe?.team === 'enemy' && (p.answered ?? -9) < game.time - 0.8) { p.answered = game.time; time.after(0.1, () => bolt(p, foe, power)); } },
    cast(p) { if (!p.has('ringout')) return; A.copy(p.pos).y += 1.1; fx.burst('glass', A, { count: 2.6, scale: 1.4 }); fx.ring(p.pos, { color: 'glasswright', radius: 5, life: 0.4, gain: 1.4 }); around(p, 4.6, (e) => S.strike(e, p, 18, 'glass', { knock: 6, weight: 1.6, burst: 'glass', guard: 14 })); },
    dodge(p) {
      if (p.has('slipzap')) { let n = 0; A.copy(p.pos).y += 1; fx.burst('storm', A, { count: 1.6 }); fx.ring(p.pos, { color: 'stormbinder', radius: 5, life: 0.4 }); around(p, 5, (e) => { if (n++ > 4) return; A.copy(p.pos).y += 1.1; chest(e, B); fx.beam(A, B, { color: 'stormbinder', width: 0.14, jitter: 0.45, branches: 1 }); S.strike(e, p, 9, 'storm', { knock: 2, weight: 1.1 }); }); }
      if (p.has('quick')) p.swift = 1.3;
      if (p.has('trap')) { const at = p.pos.clone(), y = p.yaw; A.copy(at).y += 1.1; fx.slash(A, y, { kind: 'glyph', color: 'glasswright', radius: 0.9, life: 0.55, tilt: 1.57, pitch: 0 }); time.after(0.5, () => { A.copy(at).y += 1; fx.burst('glass', A, { count: 2, scale: 1.2 }); fx.ring(at, { color: 'glasswright', radius: 3, life: 0.35 }); for (const e of game.entities.near(at, 2.8, 'enemy')) S.strike(e, p, 18, 'glass', { knock: 5, weight: 1.4, burst: 'glass', guard: 10 }); }); }
    },
    // Once per swing that landed.
    swing(p, name, yaw, first) {
      if (name === 'attack3' && p.has('spray')) for (let i = -2; i <= 2; i++) { const a = yaw + i * 0.2; S.hand(p, A); S.projectiles.fire({ pos: A, vel: B.set(Math.sin(a) * 24, 0.6, Math.cos(a) * 24), team: 'player', source: p, amount: 7, type: 'glass', color: 'glasswright', burst: 'glass', weight: 0.7, guard: 3, width: 0.09, tail: 0.13, life: 0.5, gravity: 3 }); }
      if ((name === 'dash' || name === 'plunge') && p.has('ironrain')) time.after(0.08, () => bolt(p, first, 20));
    },
    heavy(p, e) {
      if (p.has('freeze') && status.wet(e) && e.alive) { e.stagger = Math.max(e.stagger || 0, e.isBoss ? 0.3 : 1.7); chest(e, A); fx.burst('glass', A, { color: 'foam', count: 2, scale: 1.2 }); fx.ring(e.pos, { color: 'foam', radius: 1.6 + e.radius, life: 0.6 }); for (let i = 0; i < 5; i++) { const a = i * 1.257; A.set(e.pos.x + Math.cos(a) * (e.radius + 0.5), e.pos.y - 0.1, e.pos.z + Math.sin(a) * (e.radius + 0.5)); B.set(e.pos.x + Math.cos(a) * (e.radius + 0.9), e.pos.y + e.height * (0.5 + (i % 3) * 0.2), e.pos.z + Math.sin(a) * (e.radius + 0.9)); fx.beam(A, B, { color: 'foam', width: 0.2, solid: 0.75, tusk: 1, grow: 0.08, life: 1.5, gain: 0.8, sag: 0.05 }); } }
      if (p.has('charge') && (p.setOff ?? -1) < game.time - 0.4) { let n = 0; for (const f of game.entities.near(p.pos, 18, 'enemy')) if (f.fx?.charge > 0) { f.fx.charge = 0; const foe = f; time.after(0.06 + n++ * 0.07, () => bolt(p, foe, 24)); } if (n) p.setOff = game.time; }
    },
    kill(p, e, tag) {
      if (tag === 'blink' && p.has('refund')) p.mana = Math.min(p.maxMana, p.mana + 40);
      for (const q of game.players) { if (q.classId !== 'bonesinger' || !status.marked(e)) continue; const at = e.pos.clone();
        if (q.has('burst')) time.after(0.05, () => { A.copy(at).y += 1; fx.burst('feather', A, { count: 4, scale: 1.5 }); fx.ring(at, { color: 'bonesinger', radius: 4.4, life: 0.45 }); for (const f of game.entities.near(at, 4.2, 'enemy')) S.strike(f, q, 26, 'spirit', { knock: 6, weight: 1.6, burst: 'feather' }); });
        if (q.has('passmark')) { q.mana = Math.min(q.maxMana, q.mana + 25); let n = 0; for (const f of game.entities.near(at, 14, 'enemy')) if (f !== e && !status.marked(f) && n++ < 2) { status.mark(f, 8); A.copy(at).y += 1.4; chest(f, B); fx.beam(A, B, { color: 'bonesinger', width: 0.14, bend: 1.2, life: 0.5 }); } } }
    },
    cutAll(p, at, main) { if (!p.has('cutall')) return; let n = 0; for (const e of game.entities.near(at, 7.5, 'enemy')) if (e !== main) { const foe = e; time.after(0.1 + n++ * 0.05, () => { if (!foe.alive) return; chest(foe, A); for (let i = 0; i < 3; i++) fx.slash(A, p.yaw + i, { color: 'glasswright', radius: 2, arc: 1.5, tilt: i * 1.1, life: 0.3, gain: 1.3 }); S.strike(foe, p, 40, 'glass', { knock: 4, weight: 1.8, burst: 'glass', guard: 24 }); }); } },
    // How much of a blow gets through to a player.
    ease(t, h) {
      let k = 1; const foe = h.source; for (const q of game.players) { if (q.has('shelter')) for (const m of S.things.all) if (m.kind === 'mirror' && m.owner === q && flat(m.pos, t.pos) < 4.5) { k *= 0.55; m.flash(); break; } if (q.has('damp') && foe?.fx?.soaked > 0) k *= 0.82; } return k;
    },
    guard(e, amount) { return status.of(e).soaked > 0 && game.players.some((q) => q.classId === 'tidecaller' && q.has('pressure')) ? amount * 1.6 : amount; },
    refract(p, q) { if (q.kind !== 'player' || !q.has('refract') || p.twin) return; for (const s of [-1, 1]) { const c = Math.cos(s * 0.28), n = Math.sin(s * 0.28); B.set(p.vel.x * c + p.vel.z * n, p.vel.y, -p.vel.x * n + p.vel.z * c); const t = S.projectiles.fire({ pos: p.pos, vel: B, team: 'player', source: q, amount: p.amount * 0.6, type: 'glass', color: 'glasswright', burst: 'glass', life: 2 }); t.twin = true; } },
    update(dt) { for (const p of game.players) p.swift = Math.max(0, (p.swift || 0) - dt); },
  };
}
