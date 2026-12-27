// PLACEHOLDER, owned by job 4. Movement, dodge, one attack, parry, one spell, reviving.
export function create(game) {
  const setState = (p, s) => { if (p.state !== s) { p.state = s; p.stateTime = 0; } };
  game.events.on('parry', ({ target, hit }) => { if (hit.source?.team === 'enemy') { hit.source.stagger = 1.6; game.timeScale = 0.35; setTimeout(() => (game.timeScale = 1), 120); } if (target.kind === 'player') { target.mana = Math.min(target.maxMana, target.mana + 20); game.cameras.shake(target.index, 0.4); } });
  game.events.on('hit', ({ target }) => { if (target.kind === 'player') { game.input.rumble(target.index, 0.7); game.cameras.shake(target.index, 0.6); target.invuln = 0.5; } });
  game.players.forEach((p) => { p.onDeath = () => { p.alive = true; p.hp = 1; p.invuln = 9999; p.downed = true; p.reviving = 0; setState(p, 'downed'); game.events.emit('downed', { player: p }); }; });
  function swing(p, range, amount, type) { for (const e of game.entities.near(p.pos, range, 'enemy')) { const a = Math.atan2(e.pos.x - p.pos.x, e.pos.z - p.pos.z) - p.yaw; if (Math.cos(a) > 0.3) game.entities.damage(e, { amount, source: p, type, knock: 3 }); } }
  function update(dt) {
    for (const p of game.players) {
      const inp = game.input.players[p.index]; p.stateTime += dt;
      if (p.downed) { const f = game.players[1 - p.index]; if (!f.downed && f.pos.distanceTo(p.pos) < 2.2 && game.input.players[f.index].interact.down) { p.reviving += dt / 2; if (p.reviving >= 1) { p.downed = false; p.hp = p.maxHp * 0.4; p.invuln = 1.5; setState(p, 'idle'); game.events.emit('revived', { player: p }); } } else p.reviving = 0; continue; }
      p.stamina = Math.min(p.maxStamina, p.stamina + 28 * dt); p.mana = Math.min(p.maxMana, p.mana + 5 * dt);
      const yaw = game.cameras.rigs[p.index].yaw, fx = -Math.sin(yaw), fz = -Math.cos(yaw), mx = fx * inp.move.y - fz * inp.move.x, mz = fz * inp.move.y + fx * inp.move.x, moving = Math.hypot(mx, mz) > 0.1;
      const lock = (p.state === 'attack' && p.stateTime < 0.35) || (p.state === 'dodge' && p.stateTime < 0.4);
      if (!lock) {
        if (moving) p.yaw = Math.atan2(mx, mz);
        p.vel.x = mx * 6.5; p.vel.z = mz * 6.5;
        if (inp.dodge.pressed && p.stamina > 25) { p.stamina -= 25; p.invuln = 0.3; p.vel.x = Math.sin(p.yaw) * 14; p.vel.z = Math.cos(p.yaw) * 14; setState(p, 'dodge'); }
        else if (inp.parry.pressed) { p.parrying = 0.2; setState(p, 'parry'); }
        else if (inp.attack.pressed && p.stamina > 10) { p.stamina -= 10; p.vel.x *= 0.2; p.vel.z *= 0.2; p.state = 'idle'; setState(p, 'attack'); swing(p, 2.4, 14, 'physical'); }
        else if (inp.spell1.pressed && p.mana >= 30) { p.mana -= 30; setState(p, 'cast'); for (const e of game.entities.near(p.pos, 8, 'enemy').slice(0, 3)) game.entities.damage(e, { amount: 18, source: p, type: 'storm', knock: 2 }); game.events.emit('spell', { player: p, slot: 1 }); }
        else if (!(p.state === 'parry' && p.stateTime < 0.3)) setState(p, moving ? 'run' : 'idle');
      }
      if (inp.jump.pressed && p.grounded) { p.vel.y = 8; p.grounded = false; }
      p.vel.y -= 22 * dt; p.pos.addScaledVector(p.vel, dt); game.world.collide(p.pos, p.radius);
      const g = game.world.heightAt(p.pos.x, p.pos.z); if (p.pos.y <= g || (p.grounded && p.pos.y < g + 0.4)) { p.pos.y = g; p.vel.y = 0; p.grounded = true; }
    }
  }
  return { update, setState };
}
