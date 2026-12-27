// What you build with: floor, wall, doorway, battlement, stairs and roof. One cell is C metres square and H high. Shapes only; craft.js decides where they go.
import { block, move, gem, spun } from './kit.js';
import { P, sawn, beam, shingles, lean } from './yard.js';
// Three tones of sawn plank, with a dark line between them, so a wall reads as boards and not as one sheet.
const board = (w, h, d, x, y, z, seed) => P(['plank', 'plankB', 'plankC', 'plankB'][(seed * 7 + 1) % 4], lean(move(sawn(w - 0.035, h, d, seed), x, y, z)));
export const C = 3, H = 2.7;
export const PIECES = {
  floor: { name: 'Floor', text: 'A foundation, or a deck on top of walls', cost: 4, hp: 110, slot: 'slab' },
  wall: { name: 'Timber Wall', text: 'Raiders must break through it', cost: 5, hp: 130, slot: 'edge' },
  door: { name: 'Doorway', text: 'A way through for you, and a choke for them', cost: 6, hp: 130, slot: 'edge' },
  rail: { name: 'Battlement', text: 'A low wall you can see and shoot over', cost: 3, hp: 80, slot: 'edge' },
  stairs: { name: 'Stairs', text: 'Up to the next floor', cost: 6, hp: 110, slot: 'slab' },
  roof: { name: 'Roof', text: 'Caps a tower or a house', cost: 6, hp: 90, slot: 'slab' },
};
const W = C / 2, post = (x, z, h, r = 0.2) => P('timber', move(sawn(r, h, r, x * 7 + z + 3), x, 0, z)), skirt = (w, d, x = 0, z = 0) => P('stone', move(block(w, 0.95, d, { bevel: 0.06, worn: 0.04, seed: 8 }), x, -0.85, z));
function wall(ground) {
  const out = [post(-W, 0, H), post(W, 0, H), beam([-W, H - 0.09, 0], [W, H - 0.09, 0], 0.11), beam([-W, 0.12, 0], [W, 0.12, 0], 0.11)]; for (let i = 0; i < 6; i++) out.push(board(C / 6 - 0.03, H - 0.24, 0.09, (i + 0.5) * C / 6 - W, 0.12, 0.01 * (i % 2), i + 2));
  for (const s of [-1, 1]) out.push(beam([-W + 0.1, 0.3, s * 0.09], [W - 0.1, H - 0.35, s * 0.09], 0.05), beam([-W, H * 0.5, s * 0.08], [W, H * 0.5, s * 0.08], 0.045)); if (ground) out.push(skirt(C + 0.1, 0.42)); return out;
}
function door(ground) {
  const o = 0.82, out = [post(-W, 0, H), post(W, 0, H), post(-o, 0, H, 0.17), post(o, 0, H, 0.17), beam([-W, H - 0.09, 0], [W, H - 0.09, 0], 0.11), beam([-o, 2.15, 0], [o, 2.15, 0], 0.09), P('window', move(gem(0.24, 0.08, 4), 0, 1.86, 0.12))];
  for (const s of [-1, 1]) { out.push(board(W - o - 0.12, H - 0.24, 0.09, s * (W + o) / 2, 0.1, 0, 4 + s), beam([s * o, 1.65, 0], [s * (o - 0.42), 2.12, 0], 0.05)); if (ground) out.push(skirt(W - o + 0.16, 0.42, s * (W + o) / 2)); } for (let i = 0; i < 4; i++) out.push(board(o / 2 - 0.02, H - 2.3, 0.08, (i - 1.5) * o / 2, 2.2, 0, i)); return out;
}
function rail(ground) { const out = [post(-W, 0, 1.25), post(W, 0, 1.25), beam([-W, 0.82, 0], [W, 0.82, 0], 0.07)]; for (let i = 0; i < 6; i++) out.push(board(C / 6 - 0.03, i % 2 ? 0.86 : 1.22, 0.11, (i + 0.5) * C / 6 - W, 0, 0, i + 9)); if (ground) out.push(skirt(C + 0.1, 0.4)); return out; }
function floor(ground) { const out = []; for (let i = 0; i < 8; i++) out.push(board(C / 8 - 0.02, 0.09 + (i % 3) * 0.006, C - 0.02, (i + 0.5) * C / 8 - W, -0.1, 0, i + 20)); if (ground) out.push(skirt(C, C)); else for (const z of [-W + 0.12, 0, W - 0.12]) out.push(beam([-W, -0.18, z], [W, -0.18, z], 0.095)); return out; }
function stairs() { const N = 10, out = []; for (let i = 0; i < N; i++) out.push(P('timber', move(sawn(C - 0.5, 0.09, C / N + 0.05, i), 0, (i + 1) * H / N - 0.1, (i + 0.5) * C / N - W))); for (const s of [-1, 1]) { const x = s * (W - 0.22); out.push(beam([x, -0.1, -W + 0.05], [x, H - 0.18, W - 0.03], 0.12), post(x, -W + 0.25, 1.15, 0.12), P('timber', move(sawn(0.12, H + 0.95, 0.12, 3), x, 0, W - 0.12)), beam([x, 1.1, -W + 0.25], [x, H + 0.9, W - 0.12], 0.05)); } return out; }
function roof() { const out = [], e = 0.42, R = W + e, up = 1.9; for (let s = 0; s < 4; s++) { const a = s * Math.PI / 2, c = Math.cos(a), n = Math.sin(a); out.push(...shingles((u, v) => { const x = (u * 2 - 1) * R * (1 - v), z = R * (1 - v) + 0.01; return [x * c + z * n, -0.12 + v * up, -x * n + z * c]; }, 5, (r) => 6 - r, 31 + s)); out.push(beam([(n - c) * W, -0.02, (c + n) * W], [(n + c) * W, -0.02, (c - n) * W], 0.09)); } out.push(P('brass', move(spun([[0.13, 0], [0.1, 0.1], [0.03, 0.35], [0.02, 0.55]], 7, 0), 0, up - 0.2, 0))); return out; }
export const shape = (kind, ground) => ({ wall, door, rail, floor, stairs, roof })[kind](ground);
