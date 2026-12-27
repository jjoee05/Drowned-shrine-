// Draws every sound away from the game's own thread, most needed first.
import { BANK } from './bank.js'; import { rand } from './dsp.js';
const order = Object.keys(BANK).sort((a, b) => rank(a) - rank(b)); function rank(n) { return n.startsWith('ui.') ? 0 : /^i\.(pad|bell|harp)/.test(n) ? 1 : BANK[n].loop ? 2 : /^(step|swing|hit|block|guard|parry|dodge|hurt|jump|land)/.test(n) ? 3 : n.startsWith('i.') ? 4 : 5; }
for (const n of order) for (let v = 0; v < BANK[n].n; v++) { const o = BANK[n].make(rand(1 + v * 977 + n.length * 31), v); postMessage({ n, v, o }, [o.buffer]); }
postMessage({ done: true });
