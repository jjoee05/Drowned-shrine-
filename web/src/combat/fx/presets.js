// Particle recipes. Each burst is a few layers: a bright instant, a body, and a trace that lingers (ART.md, Effects).
// n: how many. speed, life: [min, max]. size: [start, end]. push: how much of opts.dir to follow. add: 0 solid, 1 pure light. light: metres of glow on the ground.
const L = (o) => ({ n: 10, speed: [1, 3], life: [0.3, 0.6], size: [0.1, 0], color: 'parry', ...o });
const flash = (color, size, life = 0.075, gain = 1) => L({ n: 1, speed: [0, 0], life: [life, life + 0.02], size: [size, size * 0.55], color, gain, add: 0.8 });
const star = (color, size, life = 0.12) => L({ n: 1, speed: [0, 0], life: [life, life + 0.03], size: [size * 0.7, size], color, gain: 0.85, add: 0.95, tint: false }), starred = (o) => ({ ...o, shape: 'star' });
const smoke = (color, o) => L({ n: 5, speed: [0.3, 1.2], life: [0.8, 1.7], size: [0.35, 1.2], color, shape: 'smoke', add: 0, gain: 0.8, drag: 2.5, up: 0.5, spin: 1, tint: false, ...o });
const motes = (color, o) => L({ n: 5, speed: [0.2, 0.9], life: [0.9, 1.9], size: [0.07, 0.015], color, up: 0.7, drag: 1.2, box: 0.4, ...o });
const make = (light, ...layers) => Object.assign(layers, { light });
export const BURSTS = {
  spark: make(1.8, starred(star('sun', 1.9, 0.08)), L({ n: 14, speed: [4, 11], life: [0.15, 0.4], size: [0.075, 0.01], color: 'sun', shape: 'spark', stretch: 0.22, gravity: 14, drag: 2, push: 4, gain: 1.6 }), flash('sun', 0.9), smoke('stone', { n: 1, size: [0.2, 0.6] })),
  heavy: make(3.6, starred(star('parry', 3.4)), L({ n: 34, speed: [5, 16], life: [0.2, 0.6], size: [0.1, 0.01], color: 'sun', shape: 'spark', stretch: 0.2, gravity: 16, drag: 2, push: 6, gain: 1.6 }), flash('sun', 1.9), smoke('stone', { n: 6, speed: [1, 3], size: [0.4, 1.5] })),
  parry: make(5, starred(star('parry', 5, 0.14)), L({ n: 40, speed: [7, 18], life: [0.2, 0.55], size: [0.085, 0.01], color: 'parry', shape: 'spark', stretch: 0.28, drag: 3, gain: 1.6 }), flash('parry', 2.8, 0.08), motes('moon', { n: 8 })),
  dust: make(0, L({ n: 9, speed: [0.6, 2.2], life: [0.35, 0.9], size: [0.25, 1.1], color: 'stone', shape: 'smoke', add: 0, gain: 0.8, drag: 3, flat: 0.2, up: 0.5, box: 0.3, tint: false })),
  storm: make(3, starred(star('stormbinder', 2.6, 0.1)), L({ n: 18, speed: [3, 10], life: [0.12, 0.42], size: [0.085, 0.01], color: 'stormbinder', shape: 'spark', stretch: 0.28, drag: 3, gain: 1.8 }), flash('stormbinder', 1.5, 0.08, 1.3), smoke('waterDeep', { n: 2 }), motes('stormbinder', { n: 4 })),
  spirit: make(2.4, L({ n: 14, speed: [0.6, 3], life: [0.5, 1.2], size: [0.15, 0.03], color: 'bonesinger', up: 1.4, drag: 2, box: 0.4 }), L({ n: 5, speed: [1, 2.4], life: [0.8, 1.6], size: [0.24, 0.16], color: 'bone', shape: 'feather', spin: 7, up: 1.2, gravity: 1.6, drag: 2, add: 0.1 }), flash('bonesinger', 1.1)),
  feather: make(1.4, L({ n: 14, speed: [1.5, 4], life: [0.8, 1.7], size: [0.28, 0.18], color: 'bone', shape: 'feather', spin: 9, up: 1, gravity: 2.2, drag: 2.4, add: 0.1, tint: false }), motes('bonesinger', { n: 6 })),
  glass: make(2.4, L({ n: 22, speed: [2, 8], life: [0.6, 1.3], size: [0.2, 0.13], color: 'glasswright', shape: 'shard', spin: 16, gravity: 15, drag: 0.8, up: 2, push: 3, add: 0.3, gain: 0.9, floor: true }), flash('glasswright', 1.3), motes('glasswright', { n: 4 })),
  tide: make(2.2, L({ n: 26, speed: [2, 8], life: [0.35, 0.9], size: [0.085, 0.035], color: 'tidecaller', shape: 'bubble', stretch: 0.09, gravity: 14, drag: 0.7, up: 2.8, push: 3, add: 0.3, floor: true }), L({ n: 14, speed: [1, 9], life: [0.2, 0.55], size: [0.035, 0.012], color: 'foam', shape: 'spark', stretch: 0.2, gravity: 12, drag: 1, up: 3, push: 3, add: 0.4, tint: false }), L({ n: 2, speed: [1, 3], life: [0.3, 0.6], size: [0.3, 0.8], color: 'foam', shape: 'smoke', add: 0.7, gain: 0.3, drag: 3, tint: false })),
  // The four ways to dodge, and to charge.
  mistsplash: make(1.6, L({ n: 18, speed: [1.5, 5], life: [0.3, 0.7], size: [0.075, 0.03], color: 'tidecaller', shape: 'bubble', stretch: 0.1, gravity: 12, up: 2.2, flat: 0.4, add: 0.3, floor: true }), L({ n: 4, speed: [0.5, 1.5], life: [0.3, 0.6], size: [0.3, 0.8], color: 'tidecaller', shape: 'smoke', add: 0.6, gain: 0.35, drag: 3 })),
  heal: make(3, L({ n: 26, speed: [0.2, 1], life: [0.7, 1.6], size: [0.15, 0.02], color: 'safe', up: 2, drag: 0.6, box: 0.7, tall: 1.4 })),
  ember: make(2.2, L({ n: 20, speed: [1, 5], life: [0.4, 1.2], size: [0.11, 0.02], color: 'danger', up: 1.5, drag: 1.6, gravity: -1, gain: 1.5 }), smoke('ceramic', { n: 2 })),
  cloud: make(0, smoke('waterDeep', { n: 3, speed: [0.2, 0.8], life: [0.9, 1.5], size: [1.8, 2.9], flat: 0.2, up: 0, box: 2.4, tall: 0.5, spin: 0.7, gain: 1.1 })),
  aura: make(0, L({ n: 1, speed: [0.1, 0.4], life: [0.5, 1.1], size: [0.11, 0.01], up: 1.5, box: 0.45, tall: 1.2, gain: 1.2 })),
  death: make(3, L({ n: 14, speed: [2, 6], life: [0.25, 0.6], size: [0.12, 0.02], color: 'danger', drag: 2.4, tall: 1.2, box: 0.3, gain: 1.4 }), L({ n: 22, speed: [1, 4], life: [0.8, 1.7], size: [0.14, 0.02], color: 'safe', up: 2, drag: 1.8, tall: 1.4, box: 0.4 }), smoke('ceramic', { n: 10, speed: [0.6, 2], size: [0.6, 1.8], up: 0.8 })),
};
