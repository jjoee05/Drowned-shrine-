// Everything that can be hit lives here. All damage in the game goes through damage().
import * as THREE from 'three';
export function createEntities(game) {
  let next = 1;
  const list = [];
  function add(e) {
    const ent = Object.assign({ id: next++, team: 'enemy', kind: 'thing', pos: new THREE.Vector3(), yaw: 0, radius: 0.5, height: 1.8, hp: 10, maxHp: 10, alive: true, invuln: 0, parrying: 0, onHit: null, onDeath: null }, e);
    list.push(ent); return ent;
  }
  function remove(e) { const i = list.indexOf(e); if (i >= 0) list.splice(i, 1); e.alive = false; }
  function near(pos, range, team) { return list.filter((e) => e.alive && (!team || e.team === team) && Math.hypot(e.pos.x - pos.x, e.pos.z - pos.z) < range + e.radius); }
  function nearest(pos, range, team) { let best = null, d = Infinity; for (const e of near(pos, range, team)) { const q = e.pos.distanceTo(pos); if (q < d) { d = q; best = e; } } return best; }
  // hit: { amount, source, type:'physical'|'storm'|'spirit'|'glass'|'tide', knock:number, parryable:boolean }
  // returns 'hit' | 'kill' | 'parry' | 'miss'
  function damage(target, hit) {
    if (!target.alive || target.invuln > 0) return 'miss';
    if (hit.parryable !== false && target.parrying > 0) { game.events.emit('parry', { target, hit }); return 'parry'; }
    target.hp = Math.max(0, target.hp - hit.amount);
    target.onHit?.(hit);
    game.events.emit('hit', { target, hit });
    if (target.hp > 0) return 'hit';
    target.alive = false; target.onDeath?.(hit); game.events.emit('death', { target, hit });
    return 'kill';
  }
  function update(dt) { for (const e of list) { e.invuln = Math.max(0, e.invuln - dt); e.parrying = Math.max(0, e.parrying - dt); } }
  function clear(keep = () => false) { for (const e of [...list]) if (!keep(e)) remove(e); }
  return { list, add, remove, near, nearest, damage, update, clear };
}
