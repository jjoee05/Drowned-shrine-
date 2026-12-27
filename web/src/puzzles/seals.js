// The link between a solved puzzle and the way out: a spark of healed moonlight climbs out of the puzzle and flies to the gate, lighting its seal.
// Emits puzzles:seal { id, index, of, pos } when it lands. Job 2 owns the gate and can light its own seal from that.
import * as THREE from 'three';
import { PALETTE, GLOW, ease } from '../core/art.js';
const TIME = 4.2;
export function createSeals(game, root) {
  const geo = new THREE.IcosahedronGeometry(0.22, 2), fly = []; let lit = 0;
  const clear = () => { for (const f of fly) { f.trail?.stop?.(); root.remove(f.m); f.m.material.dispose(); } fly.length = 0; };
  return {
    reset() { clear(); lit = 0; },
    send(from, id, index, of) {
      const e = game.world.level.exit; if (!e) return; const m = new THREE.Mesh(geo, game.render.glow(PALETTE.safe, GLOW.hit)), a = from.clone().setY(from.y + 1), b = new THREE.Vector3(e.x, game.world.heightAt(e.x, e.z) + 4.2, e.z), top = Math.max(a.y, b.y) + 9 + a.distanceTo(b) * 0.1;
      m.position.copy(a); root.add(m); fly.push({ m, t: -0.9, id, index, of, curve: new THREE.CubicBezierCurve3(a, new THREE.Vector3(a.x, top, a.z), new THREE.Vector3(b.x, top, b.z + 6), b), trail: null });
    },
    update(dt) {
      for (let i = fly.length - 1; i >= 0; i--) { const f = fly[i]; f.t += dt; if (f.t < 0) { f.m.scale.setScalar(ease.out(Math.max(0, f.t + 0.9) / 0.9)); f.m.position.y = f.curve.v0.y + (f.t + 0.9) * 0.8; f.y0 = f.m.position.y; continue; }
        if (!f.trail) { f.curve.v0.y = f.y0 ?? f.curve.v0.y; f.trail = game.combat?.fx?.trail?.(f.m, { color: 'safe', width: 0.34, life: 1.1 }) || { stop() {} }; game.events.emit('puzzles:sound', { name: 'comet', pitch: f.index, pos: f.m.position.clone(), id: f.id }); }
        f.curve.getPoint(ease.inOut(Math.min(1, f.t / TIME)), f.m.position); f.m.scale.setScalar(1 + 0.25 * Math.sin(f.t * 17));
        if (f.t >= TIME) { lit++; const pos = f.m.position.clone(); f.trail.stop(); root.remove(f.m); f.m.material.dispose(); fly.splice(i, 1); const fx = game.combat?.fx; fx?.burst?.('spirit', pos, { count: 2, scale: 1.2 }); fx?.light?.(pos, { color: 'safe', radius: 9, life: 2 }); game.events.emit('puzzles:sound', { name: 'seal', pitch: f.index, pos, id: f.id }); game.events.emit('puzzles:seal', { id: f.id, index: f.index, of: f.of, pos }); } }
    },
    get lit() { return lit; }, clear,
  };
}
