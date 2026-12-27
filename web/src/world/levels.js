// Level data. `areas` and `links` are the walkable shape: the terrain, the collision edge and the paths all come from them.
// area: { x, z, r, y, flat }   link: [areaA, areaB, halfWidth, { stair }]   Everything runs towards -z, the way players first look.
const home = {
  name: 'The Drowned Shrine', kind: 'home', mood: 'day', water: 0, seed: 11, style: 'lake', grassTint: 0.35,
  spawns: [{ x: -2, z: 15 }, { x: 2, z: 15 }], exit: { x: 0, z: -29, r: 4 }, shrine: { x: 0, z: 0 }, bell: { x: 7.5, z: 6 },
  areas: { core: { x: 0, z: 0, r: 26, y: 1.6 }, south: { x: 0, z: 24, r: 11, y: 1.5 }, gate: { x: 0, z: -29, r: 7, y: 2.6 }, west: { x: -58, z: -26, r: 7, y: 1.5 }, east: { x: 58, z: -24, r: 7, y: 1.5 }, back: { x: 8, z: 66, r: 7, y: 1.5 }, garden: { x: -30, z: 22, r: 8, y: 1.3 }, dock: { x: 33, z: 18, r: 6, y: 0.9 } },
  links: [['core', 'south', 9], ['core', 'gate', 4.5, { stair: true }], ['core', 'west', 3.4], ['core', 'east', 3.4], ['south', 'back', 3.4], ['core', 'garden', 4], ['core', 'dock', 1.7, { boards: true }]],
  puzzles: [], encounters: [], secrets: [{ id: 'home-s1', x: -34, z: 25 }, { id: 'home-s2', x: 36.5, z: 19 }],
  buildNodes: [[-7.5, -8.5], [7.5, -8.5], [-11.5, 3], [11.8, 1], [-7, 11.5], [9, 13], [-17, -9], [17, -8.5], [-19, 5], [19.5, 7], [-3.5, 20.5], [5, 25], [-20.5, -13.5], [20.5, -12.8]].map(([x, z], i) => ({ id: 'n' + i, x, z })),
  raidPaths: [[[-60, -27], [-42, -19], [-24, -9], [-11, -4], [0, 0]], [[60, -25], [42, -17], [24, -8], [11, -3], [0, 0]], [[8, 68], [4, 44], [0, 26], [0, 12], [0, 0]]].map((p) => p.map(([x, z]) => ({ x, z }))),
};
const l1 = {
  name: 'Lantern Marsh', kind: 'level', mood: 'day', water: 0, seed: 23, style: 'marsh', grassTint: 0.5,
  spawns: [{ x: -2, z: 98 }, { x: 2, z: 98 }], exit: { x: 4, z: -122, r: 4 },
  areas: {
    start: { x: 0, z: 97, r: 9, y: 4.2 }, meadow: { x: 6, z: 62, r: 15, y: 1.3 }, bells: { x: -30, z: 32, r: 17, y: 0.9, flat: true }, reeds: { x: 16, z: 10, r: 15, y: 0.8 }, moons: { x: 52, z: -16, r: 17, y: 2.4, flat: true },
    tree: { x: 8, z: -46, r: 21, y: 1.5 }, shadow: { x: -38, z: -56, r: 17, y: 1.1, flat: true }, hollow: { x: -24, z: -96, r: 15, y: 1.2 }, end: { x: 4, z: -120, r: 10, y: 2.6 }, s1: { x: -34, z: 80, r: 5, y: 1.4 }, s2: { x: 62, z: -58, r: 5, y: 3 },
  },
  links: [['start', 'meadow', 3.4], ['meadow', 'bells', 3], ['bells', 'reeds', 1.9, { boards: true }], ['meadow', 'reeds', 2.6], ['reeds', 'moons', 3], ['moons', 'tree', 3], ['reeds', 'tree', 1.9, { boards: true }], ['tree', 'shadow', 1.9, { boards: true }], ['shadow', 'hollow', 3], ['hollow', 'end', 3.4], ['meadow', 's1', 1.8], ['moons', 's2', 1.8]],
  puzzles: [{ id: 'r1-l1-p1', type: 'bells', x: -30, z: 32, yaw: 0 }, { id: 'r1-l1-p2', type: 'moons', x: 52, z: -16, yaw: 0 }, { id: 'r1-l1-p3', type: 'shadow', x: -38, z: -56, yaw: 0 }],
  encounters: [
    { id: 'r1-l1-e1', x: 6, z: 62, r: 11, waves: [[{ type: 'husk', n: 3 }]] }, { id: 'r1-l1-e2', x: 16, z: 10, r: 11, waves: [[{ type: 'husk', n: 2 }, { type: 'lanternfox', n: 1 }], [{ type: 'lanternfox', n: 2 }]] },
    { id: 'r1-l1-e3', x: 10, z: -36, r: 10, waves: [[{ type: 'husk', n: 3 }], [{ type: 'husk', n: 2 }, { type: 'wisp', n: 2 }]] }, { id: 'r1-l1-e4', x: -24, z: -96, r: 11, waves: [[{ type: 'lanternfox', n: 3 }], [{ type: 'bogknight', n: 1 }, { type: 'husk', n: 2 }]] }],
  secrets: [{ id: 'r1-l1-s1', x: -35, z: 80.5 }, { id: 'r1-l1-s2', x: 63, z: -59.5 }],
};
const l2 = {
  name: 'The Sunken Stair', kind: 'level', mood: 'day', water: -2, seed: 37, style: 'cliff', grassTint: 0.15,
  spawns: [{ x: -2, z: 94 }, { x: 2, z: 94 }], exit: { x: 2, z: -124, r: 4 },
  areas: {
    start: { x: 0, z: 93, r: 9, y: 0 }, court: { x: 2, z: 60, r: 14, y: 2 }, water: { x: -32, z: 30, r: 17, y: 6.5, flat: true }, falls: { x: 10, z: 8, r: 14, y: 11 }, loom: { x: 46, z: -18, r: 17, y: 15.5, flat: true },
    ledge: { x: 6, z: -44, r: 15, y: 20 }, clock: { x: -38, z: -62, r: 17, y: 23.5, flat: true }, crown: { x: 0, z: -92, r: 14, y: 27.5 }, end: { x: 2, z: -121, r: 9, y: 31 }, s1: { x: 36, z: 46, r: 5, y: 3.4 }, s2: { x: -70, z: -40, r: 5, y: 20 },
  },
  links: [['start', 'court', 4.4, { stair: true }], ['court', 'water', 3.4, { stair: true }], ['water', 'falls', 3.4, { stair: true }], ['falls', 'loom', 3.4, { stair: true }], ['loom', 'ledge', 3.4, { stair: true }], ['ledge', 'clock', 3.4, { stair: true }], ['clock', 'crown', 3.4, { stair: true }], ['crown', 'end', 4.4, { stair: true }], ['court', 's1', 1.8], ['clock', 's2', 1.8]],
  puzzles: [{ id: 'r1-l2-p1', type: 'water', x: -32, z: 30, yaw: 0 }, { id: 'r1-l2-p2', type: 'loom', x: 46, z: -18, yaw: 0 }, { id: 'r1-l2-p3', type: 'clock', x: -38, z: -62, yaw: 0 }],
  encounters: [
    { id: 'r1-l2-e1', x: 2, z: 60, r: 10, waves: [[{ type: 'husk', n: 4 }]] }, { id: 'r1-l2-e2', x: 10, z: 8, r: 10, waves: [[{ type: 'wisp', n: 2 }, { type: 'husk', n: 2 }], [{ type: 'mirecaller', n: 1 }, { type: 'husk', n: 3 }]] },
    { id: 'r1-l2-e3', x: 6, z: -44, r: 11, waves: [[{ type: 'brasshound', n: 2 }], [{ type: 'bogknight', n: 1 }, { type: 'lanternfox', n: 2 }]] }, { id: 'r1-l2-e4', x: 0, z: -92, r: 10, waves: [[{ type: 'husk', n: 3 }, { type: 'wisp', n: 2 }], [{ type: 'bogknight', n: 2 }, { type: 'mirecaller', n: 1 }]] }],
  secrets: [{ id: 'r1-l2-s1', x: 37.5, z: 46 }, { id: 'r1-l2-s2', x: -71.5, z: -40 }],
};
const l3 = {
  name: 'Hall of the Quiet Machine', kind: 'level', mood: 'cave', water: -1.2, seed: 53, style: 'hall', grassTint: 0,
  spawns: [{ x: -2, z: 98 }, { x: 2, z: 98 }], exit: { x: 0, z: -124, r: 4 },
  areas: {
    start: { x: 0, z: 97, r: 9, y: 2.4 }, nave: { x: 0, z: 64, r: 15, y: 1 }, glyphs: { x: -36, z: 38, r: 17, y: 0.4, flat: true }, unwatched: { x: 36, z: 34, r: 17, y: 0.4, flat: true }, heart: { x: 0, z: 0, r: 26, y: 0 },
    rootwire: { x: -46, z: -30, r: 17, y: 0.6, flat: true }, duet: { x: 42, z: -36, r: 17, y: 0.6, flat: true }, deep: { x: 0, z: -62, r: 15, y: 0.6 }, vault: { x: 0, z: -94, r: 13, y: 1.4 }, end: { x: 0, z: -121, r: 9, y: 2.6 }, s1: { x: -66, z: 14, r: 5, y: 0.6 }, s2: { x: 66, z: -62, r: 5, y: 0.8 },
  },
  links: [['start', 'nave', 5, { stair: true }], ['nave', 'glyphs', 3.6], ['nave', 'unwatched', 3.6], ['nave', 'heart', 5], ['glyphs', 'heart', 3.6], ['unwatched', 'heart', 3.6], ['heart', 'rootwire', 3.6], ['heart', 'duet', 3.6], ['heart', 'deep', 5], ['rootwire', 'deep', 3.6], ['duet', 'deep', 3.6], ['deep', 'vault', 5], ['vault', 'end', 4.4, { stair: true }], ['rootwire', 's1', 1.8], ['duet', 's2', 1.8]],
  puzzles: [{ id: 'r1-l3-p1', type: 'glyphs', x: -36, z: 38, yaw: 0 }, { id: 'r1-l3-p2', type: 'unwatched', x: 36, z: 34, yaw: 0 }, { id: 'r1-l3-p3', type: 'rootwire', x: -46, z: -30, yaw: 0 }, { id: 'r1-l3-p4', type: 'duet', x: 42, z: -36, yaw: 0 }],
  encounters: [
    { id: 'r1-l3-e1', x: 0, z: 64, r: 11, waves: [[{ type: 'husk', n: 3 }, { type: 'brasshound', n: 1 }]] }, { id: 'r1-l3-e2', x: 0, z: 14, r: 9, waves: [[{ type: 'brasshound', n: 2 }, { type: 'wisp', n: 2 }], [{ type: 'bogknight', n: 2 }, { type: 'wisp', n: 1 }]] },
    { id: 'r1-l3-e3', x: 0, z: -62, r: 11, waves: [[{ type: 'mirecaller', n: 1 }, { type: 'husk', n: 4 }], [{ type: 'brasshound', n: 2 }, { type: 'lanternfox', n: 2 }]] }, { id: 'r1-l3-e4', x: 0, z: -94, r: 10, waves: [[{ type: 'bogknight', n: 2 }], [{ type: 'mirecaller', n: 1 }, { type: 'brasshound', n: 2 }, { type: 'husk', n: 2 }]] }],
  secrets: [{ id: 'r1-l3-s1', x: -67.5, z: 14 }, { id: 'r1-l3-s2', x: 67.5, z: -63 }],
};
const boss = {
  name: 'The Moon Pool', kind: 'boss', mood: 'boss', water: 0, seed: 71, style: 'pool', grassTint: 0,
  spawns: [{ x: -2, z: 23 }, { x: 2, z: 23 }], exit: { x: 0, z: -25, r: 4 },
  areas: { pool: { x: 0, z: 0, r: 27, y: -0.12, flat: true }, south: { x: 0, z: 32, r: 6, y: 0.7 } }, links: [['pool', 'south', 4]],
  puzzles: [], encounters: [{ id: 'r1-boss-e', x: 0, z: -4, r: 18, waves: [[{ type: 'boss-stag', n: 1 }]] }], secrets: [],
};
export const levels = { home, 'r1-l1': l1, 'r1-l2': l2, 'r1-l3': l3, 'r1-boss': boss };
