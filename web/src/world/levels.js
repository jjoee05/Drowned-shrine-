// Level data. `areas` and `links` are the walkable shape: the terrain, the collision edge and the paths all come from them.
// area: { x, z, r, y, flat }   link: [areaA, areaB, halfWidth, { stair, boards, ford, bend, wave, plain }]   Everything runs towards -z, under the broken moon.
// wood: tree kinds that close over a link. crags: rock with a waterfall, { x, z, r, h, yaw }. weather: [kind, seconds] in turn, see weather.js
// quiet: places to rest, { kind: 'bench' | 'bells', x, z, yaw }   arches: seal gates on a link, { link, t, needs: [puzzle ids] }
// lifts: { a, b, needs }  secrets: { id, x, z, kind: 'shard' | 'pair' }  encounter.after = puzzles solved before it may start
const T = (type, n) => ({ type, n });
const home = {
  name: 'The Drowned Shrine', kind: 'home', mood: 'day', water: 0, seed: 11, style: 'lake', grassTint: 0.35,
  spawns: [{ x: -2, z: 15 }, { x: 2, z: 15 }], exit: { x: 0, z: -29, r: 4 }, shrine: { x: 0, z: 0 }, bell: { x: 7.5, z: 6 },
  areas: { core: { x: 0, z: 0, r: 26, y: 1.6 }, south: { x: 0, z: 24, r: 12, y: 1.5 }, gate: { x: 0, z: -29, r: 7, y: 2.6 }, west: { x: -60, z: -26, r: 8, y: 1.3 }, east: { x: 60, z: -24, r: 7, y: 2.2 }, back: { x: 8, z: 68, r: 9, y: 1.5 }, garden: { x: -30, z: 22, r: 8, y: 1.3 }, dock: { x: 33, z: 18, r: 6, y: 0.9 } },
  // three different roads for raiders: wide shallows, a narrow bridge, open ground
  links: [['core', 'south', 9], ['core', 'gate', 4.5, { stair: true }], ['core', 'west', 6.5, { ford: true, plain: true }], ['core', 'east', 1.8, { boards: true }], ['south', 'back', 7.5, { bend: 3 }], ['core', 'garden', 3.4, { bend: 7 }], ['core', 'dock', 1.7, { boards: true }], ['south', 'garden', 2.2, { bend: 5 }], ['south', 'dock', 2.2, { bend: -5 }]],
  courts: [{ x: 0, z: 0, r: 11.4 }, { x: 0, z: 24, r: 5 }, { x: 0, z: -29, r: 5.4 }],
  clearings: [{ x: 13.3, z: 8.4, r: 2.2 }, { x: -10.6, z: -15.4, r: 3 }, { x: 12.5, z: -16.6, r: 2.6 }], // the mirror, and job 7's hall and forge
  weather: [['still', 90], ['breeze', 50], ['drizzle', 45], ['after', 70]],
  puzzles: [], encounters: [], secrets: [{ id: 'home-s1', x: -34, z: 25 }, { id: 'home-s2', x: 36.5, z: 19 }], quiet: [{ kind: 'bench', x: -31.5, z: 17.4, yaw: 2.4 }],
  buildNodes: [[-7.5, -8.5], [7.5, -8.5], [-11.5, 3], [11.8, 1], [-7, 11.5], [9, 13], [-17, -9], [17, -8.5], [-19, 5], [19.5, 7], [-3.5, 20.5], [5, 25], [-20.5, -13.5], [20.5, -12.8]].map(([x, z], i) => ({ id: 'n' + i, x, z })),
  raidPaths: [[[-62, -27], [-43, -19], [-24, -10], [-11, -4], [0, 0]], [[62, -25], [42, -16.8], [24, -9.6], [11, -4], [0, 0]], [[8, 70], [6, 46], [1, 27], [0, 12], [0, 0]]].map((p) => p.map(([x, z]) => ({ x, z }))),
};
const l1 = {
  name: 'Lantern Marsh', kind: 'level', mood: 'day', water: 0, seed: 23, style: 'marsh', grassTint: 0.5,
  spawns: [{ x: -2, z: 166 }, { x: 2, z: 166 }], exit: { x: 12, z: -186, r: 4 },
  areas: {
    start: { x: 0, z: 165, r: 9, y: 5.2 }, brook: { x: 24, z: 126, r: 9, y: 2.2 }, meadow: { x: -4, z: 82, r: 15, y: 1.4 }, bells: { x: -58, z: 46, r: 17, y: 0.9, flat: true }, reeds: { x: 14, z: 30, r: 15, y: 0.8 }, moons: { x: 78, z: 6, r: 17, y: 2.4, flat: true },
    tree: { x: 12, z: -36, r: 21, y: 1.5 }, shadow: { x: -58, z: -58, r: 17, y: 1.1, flat: true }, still: { x: -84, z: -108, r: 9, y: 0.7 }, hollow: { x: -34, z: -144, r: 15, y: 1.2 }, end: { x: 12, z: -184, r: 10, y: 3 }, s1: { x: -52, z: 108, r: 5, y: 1.4 }, s2: { x: 82, z: -58, r: 6, y: 3 },
  },
  links: [['start', 'brook', 3.2, { bend: -7 }], ['brook', 'meadow', 3, { bend: 4, wave: 4, wood: ['oak', 'birch', 'maple'] }], ['meadow', 'bells', 3, { wave: 5 }], ['bells', 'reeds', 1.9, { boards: true }], ['meadow', 'reeds', 2.6, { bend: 4 }], ['reeds', 'moons', 3, { wave: -5, bend: -4 }], ['moons', 'tree', 3, { bend: 7 }], ['reeds', 'tree', 1.9, { boards: true }], ['tree', 'shadow', 2.4, { boards: true, arm: true }], ['shadow', 'still', 2.6, { bend: 5 }], ['still', 'hollow', 2.6, { bend: 5, wave: 4, wood: ['willow', 'oak', 'birch'] }], ['hollow', 'end', 3.2, { wave: -4, bend: -3, wood: ['oak', 'birch', 'maple'] }], ['meadow', 's1', 1.7, { bend: 5, plain: true }], ['tree', 's2', 1.6, { bend: -9, plain: true }]],
  clearings: [{ x: 24, z: -36 }], // job 5's Sky Engine
  crags: [{ x: 40, z: 97, r: 13, h: 10.5, yaw: -1.75 }], weather: [['still', 40], ['breeze', 26], ['drizzle', 34], ['rain', 60], ['after', 60]],
  puzzles: [{ id: 'r1-l1-p1', type: 'bells', x: -58, z: 46, yaw: 0 }, { id: 'r1-l1-p2', type: 'moons', x: 78, z: 6, yaw: 0 }, { id: 'r1-l1-p3', type: 'shadow', x: -58, z: -58, yaw: 0 }],
  arches: [{ link: 'reeds-tree', t: 0.27, needs: ['r1-l1-p1', 'r1-l1-p2'] }, { link: 'moons-tree', t: 0.3, needs: ['r1-l1-p1', 'r1-l1-p2'] }],
  quiet: [{ kind: 'bench', x: 27.5, z: 122, yaw: 2.6 }, { kind: 'bells', x: 13, z: -30, yaw: 0 }, { kind: 'bench', x: -88, z: -110, yaw: 1.9 }],
  encounters: [
    { id: 'r1-l1-e1', x: -4, z: 80, r: 11, waves: [[T('husk', 1)], [T('husk', 3)]] }, { id: 'r1-l1-e2', x: 14, z: 30, r: 11, waves: [[T('husk', 2), T('lanternfox', 1)], [T('lanternfox', 2), T('husk', 1)]] },
    { id: 'r1-l1-e3', x: -34, z: -144, r: 11, waves: [[T('lanternfox', 2), T('husk', 2)], [T('husk', 3), T('wisp', 1)], [T('bogknight', 1), T('lanternfox', 1)]] }],
  secrets: [{ id: 'r1-l1-s1', x: -54, z: 109, kind: 'pair' }, { id: 'r1-l1-s2', x: 84, z: -60 }],
};
const l2 = {
  name: 'The Sunken Stair', kind: 'level', mood: 'day', water: -2, seed: 37, style: 'cliff', grassTint: 0.15,
  spawns: [{ x: -2, z: 134 }, { x: 2, z: 134 }], exit: { x: 2, z: -186, r: 4 },
  areas: {
    start: { x: 0, z: 133, r: 9, y: 0 }, court: { x: 4, z: 92, r: 14, y: 2 }, water: { x: -46, z: 56, r: 17, y: 6.5, flat: true }, falls: { x: 10, z: 22, r: 14, y: 11 }, view: { x: 52, z: 4, r: 8, y: 13 }, loom: { x: 64, z: -40, r: 17, y: 16.5, flat: true },
    ledge: { x: 8, z: -66, r: 15, y: 20 }, clock: { x: -54, z: -92, r: 17, y: 23.5, flat: true }, rest: { x: -34, z: -134, r: 8, y: 26 }, crown: { x: 8, z: -146, r: 14, y: 28 }, end: { x: 2, z: -183, r: 9, y: 31.5 }, s1: { x: 46, z: 74, r: 5, y: 3.4 }, s2: { x: -90, z: -66, r: 5, y: 21 },
  },
  links: [['start', 'court', 4.4, { stair: true }], ['court', 'water', 3.4, { stair: true }], ['water', 'falls', 3.4, { stair: true }], ['falls', 'view', 2.8, { bend: -4, gallery: [0.46, 0.79, 1] }], ['view', 'loom', 3.2, { stair: true }], ['loom', 'ledge', 3.4, { stair: true }], ['ledge', 'clock', 3.4, { stair: true }], ['clock', 'rest', 2.8, { bend: -4, gallery: [0.42, 0.8, 1] }], ['rest', 'crown', 3, { bend: 4, wood: ['pine', 'birch', 'maple'] }], ['crown', 'end', 4.4, { stair: true }], ['court', 's1', 1.7, { bend: 5, plain: true, wood: ['pine', 'birch', 'maple'] }], ['clock', 's2', 1.7, { bend: 4, plain: true }]],
  courts: [{ x: 4, z: 92, r: 6 }, { x: 10, z: 22, r: 5.5 }, { x: 8, z: -66, r: 6 }, { x: 8, z: -146, r: 6 }, { x: 2, z: -183, r: 6 }],
  clearings: [{ x: 52, z: 3 }], // job 5's Sky Engine
  weather: [['breeze', 50], ['still', 40], ['drizzle', 50], ['after', 50]],
  puzzles: [{ id: 'r1-l2-p1', type: 'water', x: -46, z: 56, yaw: 0 }, { id: 'r1-l2-p2', type: 'loom', x: 64, z: -40, yaw: 0 }, { id: 'r1-l2-p3', type: 'clock', x: -54, z: -92, yaw: 0 }],
  arches: [{ link: 'falls-view', t: 0.32, needs: ['r1-l2-p1'] }, { link: 'ledge-clock', t: 0.24, needs: ['r1-l2-p1', 'r1-l2-p2'] }],
  lifts: [{ a: { x: 1, z: 28 }, b: { x: 12, z: 84 }, needs: 'r1-l2-p1' }, { a: { x: 15, z: -74 }, b: { x: 17.5, z: 16 }, needs: 'r1-l2-p2' }],
  quiet: [{ kind: 'bench', x: 57.4, z: 9.4, yaw: 0.9 }, { kind: 'bells', x: 10, z: -60, yaw: 0 }, { kind: 'bench', x: -38, z: -137, yaw: 2 }],
  encounters: [
    { id: 'r1-l2-e1', x: 4, z: 92, r: 10, waves: [[T('husk', 4)]] }, { id: 'r1-l2-e2', x: 10, z: 22, r: 10, waves: [[T('wisp', 2), T('husk', 2)], [T('mirecaller', 1), T('husk', 3)]] },
    { id: 'r1-l2-e3', x: 8, z: -66, r: 11, waves: [[T('brasshound', 2)], [T('bogknight', 1), T('lanternfox', 2)]] }, { id: 'r1-l2-e4', x: 8, z: -146, r: 10, waves: [[T('husk', 3), T('wisp', 2)], [T('bogknight', 2), T('mirecaller', 1)]] }],
  secrets: [{ id: 'r1-l2-s1', x: 47.5, z: 74 }, { id: 'r1-l2-s2', x: -91.5, z: -66, kind: 'pair' }],
};
const l3 = {
  name: 'Hall of the Quiet Machine', kind: 'level', mood: 'cave', water: -1.2, seed: 53, style: 'hall', grassTint: 0,
  spawns: [{ x: -2, z: 126 }, { x: 2, z: 126 }], exit: { x: 0, z: -158, r: 4 },
  areas: {
    start: { x: 0, z: 125, r: 9, y: 2.4 }, nave: { x: 0, z: 84, r: 15, y: 1 }, glyphs: { x: -58, z: 44, r: 17, y: 0.4, flat: true }, unwatched: { x: 58, z: 40, r: 17, y: 0.4, flat: true }, heart: { x: 0, z: 0, r: 26, y: 0 },
    rootwire: { x: -62, z: -36, r: 17, y: 0.6, flat: true }, duet: { x: 60, z: -40, r: 17, y: 0.6, flat: true }, deep: { x: 0, z: -78, r: 15, y: 0.6 }, vault: { x: 0, z: -122, r: 13, y: 1.4 }, end: { x: 0, z: -155, r: 9, y: 2.8 }, s1: { x: -92, z: 8, r: 5, y: 0.6 }, s2: { x: 92, z: -4, r: 5, y: 0.8 }, nook: { x: -34, z: 78, r: 7, y: 1 },
  },
  links: [['start', 'nave', 5, { stair: true }], ['nave', 'heart', 5], ['glyphs', 'heart', 3.4, { bend: 5 }], ['unwatched', 'heart', 3.4, { bend: -5 }], ['heart', 'rootwire', 3.4, { bend: 5 }], ['heart', 'duet', 3.4, { bend: -5 }], ['heart', 'deep', 5, { bend: 0, rings: true }], ['deep', 'vault', 5], ['vault', 'end', 4.4, { stair: true }], ['rootwire', 's1', 1.7, { bend: 4, plain: true }], ['unwatched', 's2', 1.7, { bend: -4, plain: true }], ['nave', 'nook', 2.6], ['nook', 'glyphs', 2.6]],
  clearings: [{ x: 0, z: -7 }], // job 5's Sky Engine
  puzzles: [{ id: 'r1-l3-p1', type: 'glyphs', x: -58, z: 44, yaw: 0 }, { id: 'r1-l3-p2', type: 'unwatched', x: 58, z: 40, yaw: 0 }, { id: 'r1-l3-p3', type: 'rootwire', x: -62, z: -36, yaw: 0 }, { id: 'r1-l3-p4', type: 'duet', x: 60, z: -40, yaw: 0 }],
  arches: [{ link: 'heart-deep', t: 0.4, needs: ['r1-l3-p1', 'r1-l3-p2', 'r1-l3-p3', 'r1-l3-p4'] }],
  quiet: [{ kind: 'bench', x: -36, z: 82, yaw: 2.2 }, { kind: 'bells', x: 0, z: 70, yaw: 0 }],
  encounters: [
    { id: 'r1-l3-e1', x: 0, z: 84, r: 11, waves: [[T('husk', 3), T('brasshound', 1)]] }, { id: 'r1-l3-e2', x: 0, z: 14, r: 9, after: 2, waves: [[T('brasshound', 2), T('wisp', 2)], [T('bogknight', 2), T('wisp', 1)]] },
    { id: 'r1-l3-e3', x: 0, z: -78, r: 11, waves: [[T('mirecaller', 1), T('husk', 4)], [T('brasshound', 2), T('lanternfox', 2)]] }, { id: 'r1-l3-e4', x: 0, z: -122, r: 10, waves: [[T('bogknight', 2)], [T('mirecaller', 1), T('brasshound', 2), T('husk', 2)]] }],
  secrets: [{ id: 'r1-l3-s1', x: -93.5, z: 8 }, { id: 'r1-l3-s2', x: 93.5, z: -5, kind: 'pair' }],
};
const boss = {
  name: 'The Moon Pool', kind: 'boss', mood: 'boss', water: 0, seed: 71, style: 'pool', grassTint: 0,
  spawns: [{ x: -2, z: 71 }, { x: 2, z: 71 }], exit: { x: 0, z: -25, r: 4 },
  areas: { pool: { x: 0, z: 0, r: 27, y: -0.12, flat: true }, south: { x: 0, z: 70, r: 8, y: 2.2 } }, links: [['pool', 'south', 4.2, { bend: 0 }]],
  puzzles: [], encounters: [{ id: 'r1-boss-e', x: 0, z: -4, r: 18, waves: [[T('boss-stag', 1)]] }], secrets: [],
};
export const levels = { home, 'r1-l1': l1, 'r1-l2': l2, 'r1-l3': l3, 'r1-boss': boss };
