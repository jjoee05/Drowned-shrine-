// Lets a menu borrow one player's buttons. While borrowed, the rest of the game sees that player let go of everything.
// Nothing else needs to know: it sits on top of game.input.update(). Camera speed and invert are applied here too.
const NAMES = ['jump', 'dodge', 'attack', 'heavy', 'interact', 'parry', 'spell1', 'spell2', 'ultimate', 'build', 'prev', 'next', 'pause'];
export function createUiInput(game, settings) {
  const base = game.input.update, raw = [0, 1].map(() => ({ move: { x: 0, y: 0 }, look: { x: 0, y: 0 }, held: {}, hit: {}, up: false, down: false, left: false, right: false, ok: false, back: false, pad: false, dir: '', repeat: 0 })), mute = [new Set(), new Set()], owner = [null, null], hooks = [];
  let last = performance.now();
  const nav = (r, dt) => {
    const v = r.move, x = Math.abs(v.x) > 0.55 ? Math.sign(v.x) : 0, y = Math.abs(v.y) > 0.55 ? Math.sign(v.y) : 0;
    const dir = r.held.ultimate && r.pad || y > 0 && Math.abs(v.y) >= Math.abs(v.x) ? 'up' : r.held.build && r.pad || y < 0 && Math.abs(v.y) >= Math.abs(v.x) ? 'down' : r.held.prev && r.pad || x < 0 ? 'left' : r.held.next && r.pad || x > 0 ? 'right' : '';
    r.up = r.down = r.left = r.right = false; if (!dir) { r.dir = ''; return; }
    if (dir !== r.dir) { r.dir = dir; r.repeat = 0.38; r[dir] = true; } else if ((r.repeat -= dt) <= 0) { r.repeat = 0.11; r[dir] = true; }
  };
  game.input.update = () => {
    base(); const now = performance.now(), dt = Math.min(0.1, (now - last) / 1000) || 1 / 60; last = now;
    for (let i = 0; i < 2; i++) {
      const p = game.input.players[i], r = raw[i]; r.pad = p.usingPad; r.move.x = p.move.x; r.move.y = p.move.y; r.look.x = p.look.x; r.look.y = p.look.y;
      for (const b of NAMES) { const d = p[b].down, was = !!r.held[b]; r.held[b] = d; r.hit[b] = d && !was; if (!d) mute[i].delete(b); p[b].pressed = d && !was; p[b].released = !d && was; }
      const enter = i === 1 && !r.pad && r.hit.pause; r.ok = r.hit.jump || enter; r.back = r.hit.dodge || (r.hit.pause && !enter); nav(r, dt);
      const s = settings(); p.look.x *= s.look[i]; p.look.y *= s.look[i] * (s.invert[i] ? -1 : 1);
    }
    for (const h of hooks) h();
    for (let i = 0; i < 2; i++) {
      const p = game.input.players[i]; if (owner[i]) { p.move.x = p.move.y = p.look.x = p.look.y = 0; }
      for (const b of NAMES) if (owner[i] || mute[i].has(b)) { p[b].down = p[b].pressed = p[b].released = false; }
    }
  };
  return { raw, owner,
    onInput(fn) { hooks.push(fn); }, // runs after buttons are read and before the game sees them
    take(i, who) { owner[i] = who; },
    // Buttons still held when a menu closes stay hidden until they are let go, so A never also jumps.
    give(i, who) { if (owner[i] !== who) return; owner[i] = null; for (const b of NAMES) if (raw[i].held[b]) mute[i].add(b); },
    swallow(i, b) { mute[i].add(b); } };
}
