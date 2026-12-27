// The dodge, one flavour per class: the Stormbinder is briefly lightning, the Bonesinger scatters into feathers,
// the Glasswright leaves a pane of themselves behind, and the Tidecaller skims on water.
import * as THREE from 'three';
const A = new THREE.Vector3(), B = new THREE.Vector3();
export function createSlip(S) {
  const { game, fx, actors } = S;
  function start(p) {
    const c = p.classId, from = p.pos.clone(), low = new THREE.Vector3(), high = new THREE.Vector3(), side = new THREE.Vector3(), t = [], put = () => { const x = Math.cos(p.yaw) * 0.3, z = -Math.sin(p.yaw) * 0.3; low.set(p.pos.x + x, p.pos.y + 0.45, p.pos.z + z); high.set(p.pos.x - x, p.pos.y + 1.45, p.pos.z - z); side.set(p.pos.x, p.pos.y + 0.95, p.pos.z); }; put();
    if (c !== 'glasswright') for (const v of [low, high, side]) t.push(fx.trail(v, { color: c, width: v === side ? 0.34 : 0.12, life: 0.24, gain: v === side ? 0.5 : 1.4, solid: c === 'tidecaller' ? 0.35 : 0 }));
    A.copy(from).y += 1; let left = 0.4, tick = 0; if (c === 'stormbinder') fx.burst('storm', A, { count: 0.7 }); if (c === 'bonesinger') fx.burst('feather', A, { count: 1.5 }); if (c === 'tidecaller') { fx.burst('mistsplash', from); fx.ring(from, { color: c, radius: 1.8, life: 0.45 }); }
    if (c === 'glasswright') { fx.burst('glass', A, { count: 0.8 }); for (let i = 0; i < 3; i++) S.time.after(i * 0.07, () => { A.copy(p.pos).y += 1; fx.slash(A, p.yaw + 1.57, { kind: 'thrust', color: c, radius: 1.15, life: 0.34, tilt: 1.57, pitch: 9, gain: 1.3 }); fx.burst('glass', A, { count: 0.3, scale: 0.8 }); }); }
    let last = from.clone().setY(from.y + 1);
    actors.add({ update(dt) { left -= dt; put(); if ((tick -= dt) <= 0) { tick = 0.05; A.copy(side);
        if (c === 'stormbinder' && left > 0.08) { fx.beam(last, A, { color: c, width: 0.13, jitter: 0.35, branches: 1, life: 0.26 }); last.copy(A); }
        if (c === 'bonesinger') fx.burst('feather', A, { count: 0.25 }); if (c === 'tidecaller' && p.grounded) { B.copy(p.pos).y += 0.1; fx.burst('mistsplash', B, { count: 0.35 }); fx.ring(p.pos, { kind: 'puddle', color: 'water', add: 0.2, radius: 0.8, life: 1.3 }); } }
      return left <= 0; }, dispose() { for (const q of t) q.stop(); } });
  }
  return { start };
}
