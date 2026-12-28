// Conditions on enemies: soaked, marked and slowed. Stored on the entity as e.fx so any module can read them.
export function createStatus(game, fx) {
  const of = (e) => (e.fx ||= { soaked: 0, marked: 0, slowed: 0, slow: 1, tick: 0, charge: 0, guardMax: undefined, guard: 0, calm: 0, open: 0, mark: 0, lx: e.pos.x, lz: e.pos.z });
  const api = {
    of,
    soak(e, sec = 6) { of(e).soaked = Math.max(of(e).soaked, sec); },
    mark(e, sec = 10) { of(e).marked = Math.max(of(e).marked, sec); },
    slow(e, scale, sec) { if (e.isBoss) scale = 1 - (1 - scale) * 0.25; const s = of(e); s.slow = s.slowed > 0 ? Math.min(s.slow, scale) : scale; s.slowed = Math.max(s.slowed, sec); },
    // Wet means soaked by magic or standing in the level's water.
    wet: (e) => (e.fx?.soaked || 0) > 0 || e.pos.y < game.world.waterLevel,
    marked: (e) => (e.fx?.marked || 0) > 0,
    // Moves an enemy without the slow undoing it. Bosses feel a quarter of any slow or pull.
    shove(e, dx, dz) { if (e.isBoss) { dx *= 0.25; dz *= 0.25; } e.pos.x += dx; e.pos.z += dz; game.world.collide(e.pos, e.radius); const s = of(e); s.lx += dx; s.lz += dz; },
    update(dt) {
      for (const e of game.entities.list) {
        const s = e.fx; if (!s || e.team !== 'enemy') continue;
        if (s.slowed > 0) { const k = 1 - s.slow, dx = e.pos.x - s.lx, dz = e.pos.z - s.lz; if (dx * dx + dz * dz < 1) { e.pos.x -= dx * k; e.pos.z -= dz * k; } } // hands back part of the step the enemy just took
        s.lx = e.pos.x; s.lz = e.pos.z; s.soaked = Math.max(0, s.soaked - dt); s.marked = Math.max(0, s.marked - dt); s.slowed = Math.max(0, s.slowed - dt); s.charge = Math.max(0, s.charge - dt);
        s.tick -= dt; if (s.tick > 0) continue; s.tick = 0.22; P.x = e.pos.x; P.y = e.pos.y + e.height * 0.6; P.z = e.pos.z;
        if (s.soaked > 0) fx.burst('tide', P, { count: 0.12, scale: 0.6, spread: e.radius });
        if (s.charge > 0) fx.burst('storm', P, { count: 0.12, scale: 0.5 });
        if (s.marked > 0) { P.y = e.pos.y + e.height + 0.5; fx.burst('feather', P, { count: 0.14, scale: 0.7, spread: 0.3 }); }
      }
    },
  };
  const P = { x: 0, y: 0, z: 0 };
  return api;
}
