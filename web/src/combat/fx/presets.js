// Particle recipes. Each burst is a few layers. n: how many, speed/life: [min, max], size: [start, end], push: how much of opts.dir to follow.
const L = (o) => ({ n: 10, speed: [1, 3], life: [0.3, 0.6], size: [0.1, 0], color: 0xffffff, ...o });
export const BURSTS = {
  spark: [L({ n: 14, speed: [4, 11], life: [0.15, 0.4], size: [0.07, 0.01], color: 0xffe2b0, shape: 'spark', stretch: 0.22, gravity: 14, drag: 2, push: 4, gain: 2 }), L({ n: 1, speed: [0, 0], life: [0.1, 0.12], size: [0.9, 0.2], color: 0xffffff })],
  heavy: [L({ n: 34, speed: [5, 16], life: [0.2, 0.6], size: [0.1, 0.01], color: 0xffd9a0, shape: 'spark', stretch: 0.22, gravity: 16, drag: 2, push: 6, gain: 2 }), L({ n: 1, speed: [0, 0], life: [0.13, 0.15], size: [2, 0.4] }), L({ n: 7, speed: [1, 3], life: [0.4, 0.8], size: [0.4, 1.4], color: 0x9a9484, shape: 'smoke', add: 0, drag: 3, tint: false })],
  parry: [L({ n: 40, speed: [7, 18], life: [0.2, 0.55], size: [0.08, 0.01], color: 0xffffff, shape: 'spark', stretch: 0.3, drag: 3, gain: 2 }), L({ n: 1, speed: [0, 0], life: [0.2, 0.22], size: [3.2, 0.5], gain: 1.6 })],
  dust: [L({ n: 9, speed: [0.6, 2.2], life: [0.35, 0.8], size: [0.25, 1.1], color: 0xa8a288, shape: 'smoke', add: 0, drag: 3, flat: 0.2, up: 0.5, box: 0.3 })],
  storm: [L({ n: 18, speed: [3, 10], life: [0.12, 0.4], size: [0.08, 0.01], color: 0x8fc4ff, shape: 'spark', stretch: 0.3, drag: 3, gain: 2.4 }), L({ n: 1, speed: [0, 0], life: [0.12, 0.16], size: [1.7, 0.3], color: 0xaed6ff, gain: 1.4 })],
  spirit: [L({ n: 16, speed: [0.6, 3], life: [0.5, 1.1], size: [0.22, 0.02], color: 0xb8f29a, up: 1.4, drag: 2, box: 0.4 }), L({ n: 5, speed: [1, 2.4], life: [0.7, 1.4], size: [0.22, 0.14], color: 0xe9f7d2, shape: 'feather', spin: 7, up: 1.2, gravity: 1.6, drag: 2 })],
  feather: [L({ n: 14, speed: [1.5, 4], life: [0.7, 1.5], size: [0.26, 0.16], color: 0x9fd98a, shape: 'feather', spin: 9, up: 1, gravity: 2.4, drag: 2.4 })],
  glass: [L({ n: 24, speed: [2, 8], life: [0.5, 1.1], size: [0.2, 0.12], color: 0xff9fdd, shape: 'shard', spin: 16, gravity: 15, drag: 0.8, up: 2, push: 3, add: 0.55, floor: true }), L({ n: 1, speed: [0, 0], life: [0.12, 0.14], size: [1.5, 0.3], color: 0xffd0f0 })],
  tide: [L({ n: 22, speed: [2, 7], life: [0.35, 0.8], size: [0.16, 0.05], color: 0x58d8d0, shape: 'bubble', gravity: 13, drag: 0.8, up: 2.6, push: 3, add: 0.35, floor: true }), L({ n: 6, speed: [1, 3], life: [0.35, 0.7], size: [0.4, 1.3], color: 0x9fe6e0, shape: 'smoke', add: 0.25, drag: 3 })],
  heal: [L({ n: 26, speed: [0.2, 1], life: [0.7, 1.5], size: [0.16, 0.02], color: 0x6fe8d8, up: 2, drag: 0.6, box: 0.7, tall: 1.4 })],
  ember: [L({ n: 20, speed: [1, 5], life: [0.4, 1.1], size: [0.11, 0.02], color: 0xff6a3d, up: 1.5, drag: 1.6, gravity: -1, gain: 1.8 })],
  cloud: [L({ n: 3, speed: [0.2, 0.8], life: [0.9, 1.5], size: [1.8, 2.8], color: 0x2c3a55, shape: 'smoke', add: 0, flat: 0.2, box: 2.2, tall: 0.5, spin: 0.7 })],
  aura: [L({ n: 1, speed: [0.1, 0.4], life: [0.5, 1], size: [0.11, 0.01], up: 1.5, box: 0.45, tall: 1.2, gain: 1.4 })],
  death: [L({ n: 30, speed: [1, 5], life: [0.6, 1.4], size: [0.16, 0.02], color: 0x9fdfe8, up: 2, drag: 1.8, tall: 1.4, box: 0.4 }), L({ n: 10, speed: [0.6, 2], life: [0.6, 1.2], size: [0.6, 1.7], color: 0x4a4f63, shape: 'smoke', add: 0, drag: 2, up: 0.8, tint: false })],
};
