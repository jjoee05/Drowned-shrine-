// What Interact does beside a building: a press climbs on a cannon, holding it mends damage during a raid, twice and a bit as fast with two of you.
import * as THREE from 'three';
const A = new THREE.Vector3(), B = new THREE.Vector3(), MEND = 0.075, TOGETHER = 1.25; // share of full strength per second for each player
export function createHands(game, base) {
  const held = [0, 0], tick = [0, 0], busy = [null, null], fx = () => game.combat.fx, hurt = (b) => b.e && b.e.hp < b.e.maxHp - 0.5;
  return {
    // For prompts: what Interact would do for player i right now.
    use(i) { const p = game.players[i], b = base.hands.near(p); if (!b || p.downed || p.manning || game.players[1 - i].downed) return null; if (base.raid.active && hurt(b)) return { button: 'interact', text: b.type === 'cannon' ? 'Press to climb on, hold to mend' : 'Hold to mend', hold: b.type !== 'cannon', share: b.e.hp / b.e.maxHp }; return b.type === 'cannon' && !base.cannons.crews.some((c) => c?.b === b) ? { button: 'interact', text: 'Climb on' } : null; },
    near(p, only) { let best = null, d = 1.75; for (const b of base.buildings.built) { if (b.ruined || !b.ready || !b.e) continue; if (Math.abs(b.at.y - p.pos.y) > 1.7) continue; const q = Math.hypot(b.at.x - p.pos.x, b.at.z - p.pos.z) - b.e.radius; if (q < d) { d = q; best = b; } } return best || (only ? null : base.craft.hurt(p)); },
    mending: busy,
    update(dt) {
      for (let i = 0; i < 2; i++) {
        const p = game.players[i], inp = game.input.players[i].interact, was = busy[i]; busy[i] = null; if (p.downed || p.manning || base.craft.on(i) || game.players[1 - i].downed) { held[i] = 0; continue; }
        const b = base.hands.near(p); if (!b) { held[i] = 0; continue; } const fix = base.raid.active && hurt(b), gun = b.type === 'cannon'; if (inp.pressed && gun && !fix) { base.cannons.climb(i, b); held[i] = 0; continue; }
        if (inp.down) { held[i] += dt; if (fix && held[i] > 0.28) { busy[i] = b; const two = busy[0] === b && (busy[1] === b || held[1] > 0.28 && base.hands.near(game.players[1]) === b); b.e.hp = Math.min(b.e.maxHp, b.e.hp + b.e.maxHp * MEND * (two ? TOGETHER : 1) * dt); if (p.state === 'idle' || p.state === 'interact') { p.state = 'interact'; p.stateTime = Math.min(p.stateTime, 0.25); } p.yaw = Math.atan2(b.at.x - p.pos.x, b.at.z - p.pos.z); if (!was) game.events.emit('base:mend', { player: p, building: b, on: true }); if ((tick[i] -= dt) < 0) { tick[i] = 0.3; A.set(p.pos.x, p.pos.y + 1.2, p.pos.z); B.set(b.at.x, b.at.y + 1.1, b.at.z); fx().beam(A, B, { color: 'safe', width: 0.07, life: 0.4, sag: 0.4 }); fx().burst('heal', B, { count: 0.35, spread: 0.7 }); game.input.rumble(i, 0.15, 60); } } }
        else { if (inp.released && gun && held[i] > 0 && held[i] < 0.28) base.cannons.climb(i, b); held[i] = 0; } if (was && !busy[i]) game.events.emit('base:mend', { player: p, building: was, on: false });
      }
    },
  };
}
