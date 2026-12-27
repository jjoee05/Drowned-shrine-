// Turns pads and keyboard into the same per-player shape, so no other module reads hardware.
export const BUTTONS = ['jump', 'dodge', 'attack', 'heavy', 'interact', 'parry', 'spell1', 'spell2', 'ultimate', 'build', 'prev', 'next', 'pause', 'view'];
const PAD = { jump: 0, dodge: 1, attack: 2, interact: 3, parry: 4, spell1: 5, spell2: 6, heavy: 7, pause: 9, ultimate: 12, build: 13, prev: 14, next: 15, view: 11 };
const KEYS = [
  { up: 'KeyW', down: 'KeyS', left: 'KeyA', right: 'KeyD', lookL: 'KeyQ', lookR: 'KeyE', jump: 'Space', dodge: 'KeyV', attack: 'KeyF', heavy: 'KeyG', interact: 'KeyT', parry: 'KeyR', spell1: 'Digit1', spell2: 'Digit2', ultimate: 'Digit3', build: 'KeyB', prev: 'KeyZ', next: 'KeyX', pause: 'Escape', view: 'KeyC' },
  { up: 'ArrowUp', down: 'ArrowDown', left: 'ArrowLeft', right: 'ArrowRight', lookL: 'Comma', lookR: 'Period', jump: 'Numpad0', dodge: 'NumpadDecimal', attack: 'Numpad1', heavy: 'Numpad2', interact: 'Numpad5', parry: 'Numpad3', spell1: 'Numpad4', spell2: 'Numpad6', ultimate: 'Numpad8', build: 'Numpad9', prev: 'Numpad7', next: 'NumpadAdd', pause: 'Enter', view: 'NumpadSubtract' },
];
export function createInput() {
  const held = new Set();
  addEventListener('keydown', (e) => { held.add(e.code); if (/^(Space|Arrow|Numpad)/.test(e.code)) e.preventDefault(); });
  addEventListener('keyup', (e) => held.delete(e.code));
  addEventListener('blur', () => held.clear());
  const make = () => ({ move: { x: 0, y: 0 }, look: { x: 0, y: 0 }, script: null, usingPad: false, ...Object.fromEntries(BUTTONS.map((b) => [b, { down: false, pressed: false, released: false }])) });
  const players = [make(), make()];
  const dead = (v) => (Math.abs(v) < 0.18 ? 0 : (v - Math.sign(v) * 0.18) / 0.82);
  const pads = [], none = {};
  function update() {
    pads.length = 0; const all = navigator.getGamepads?.(); if (all) for (let i = 0; i < all.length; i++) if (all[i]?.connected) pads.push(all[i]);
    players.forEach((p, i) => {
      const pad = pads[i], k = KEYS[i], s = p.script || none;
      p.usingPad = !!pad;
      let mx = held.has(k.right) - held.has(k.left), my = held.has(k.up) - held.has(k.down), lx = held.has(k.lookR) - held.has(k.lookL), ly = 0;
      if (pad) { mx += dead(pad.axes[0] || 0); my -= dead(pad.axes[1] || 0); lx += dead(pad.axes[2] || 0); ly -= dead(pad.axes[3] || 0); }
      if (s.move) { mx = s.move.x; my = s.move.y; }
      const len = Math.max(1, Math.hypot(mx, my));
      p.move.x = mx / len; p.move.y = my / len; p.look.x = lx; p.look.y = ly;
      for (const b of BUTTONS) {
        const now = held.has(k[b]) || !!pad?.buttons[PAD[b]]?.pressed || !!s[b], was = p[b].down;
        p[b].down = now; p[b].pressed = now && !was; p[b].released = !now && was;
      }
    });
  }
  function rumble(i, strong = 0.5, ms = 120) {
    const pad = [...(navigator.getGamepads?.() || [])].filter(Boolean)[i];
    pad?.vibrationActuator?.playEffect?.('dual-rumble', { duration: ms, strongMagnitude: strong, weakMagnitude: strong * 0.6 }).catch(() => {});
  }
  return { players, update, rumble };
}
