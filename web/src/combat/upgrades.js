// Two paths of six nodes per class. Levels live in save.data.upgrades[player][path], a number from 0 to 6: buying a node adds one.
// gives: { stat: amount } is added to 1 (or to 0 for 'jumps'). Read a stat with player.mod('melee').
// Names with a plain 1 are abilities, not numbers: perks.js, or the spell itself, asks has(player, 'split').
// Job 7 sells these. Cost in essence is a suggestion. tier 1, 3 and 6 are the big ones, and good moments to change an outfit.
const N = (name, text, gives) => ({ name, text, gives }), COST = [40, 60, 100, 140, 190, 280];
const path = (name, about, ...nodes) => ({ name, about, nodes: nodes.map((n, i) => ({ ...n, cost: COST[i], tier: i + 1 })) });
export const UPGRADES = {
  stormbinder: {
    conductor: path('Conductor', 'Lightning that never runs out of people to meet',
      N('Second Spark', 'Chain leaps to one more foe', { jumps: 1 }), N('Live Skin', 'Every dodge shocks everyone around you', { slipzap: 1 }), N('Return Stroke', 'Chain comes back and strikes the first foe again', { back: 1, jumps: 1 }),
      N('Copper Blood', 'Spells cost 20% less', { cost: -0.2 }), N('Storm Memory', 'Chain leaves a charge. Your heavy sets them all off', { charge: 1 }), N('Endless Storm', 'Sky Wound lasts longer and ends in a pillar on every foe', { ultTime: 0.4, pillars: 1 })),
    tempest: path('Tempest', 'Arrive like weather',
      N('Thunderstep', 'Blinking burns everyone you pass through', { pass: 1 }), N('Long Reach', 'Weapon hits 20% harder', { melee: 0.2 }), N('There and Back', 'After a blink, blink again to return', { twinrod: 1 }),
      N('Eye of the Storm', 'Attackers are struck. Far harder if you slip past them', { eyebolt: 1 }), N('Iron Rain', 'Dash strikes and plunges call down a bolt', { ironrain: 1 }), N('Lightning Rod', 'Blinks hit twice as hard. A kill gives the mana back', { blink: 1, refund: 1 })),
  },
  bonesinger: {
    pack: path('Pack', 'Never hunt alone',
      N('Old Friend', 'The wolf stays half as long again', { wolf: 0.5 }), N('Howl', 'The wolf\'s first bite cracks guard and slows', { howl: 1 }), N('Second Voice', 'A smaller wolf answers the first', { twinwolf: 1 }),
      N('Pack Bond', 'Every bite mends you a little', { bond: 1 }), N('Bared Teeth', 'Beasts bite 30% harder', { beast: 0.3 }), N('Elder Herd', 'The elk turns and charges a third time', { herd: 1 })),
    dirge: path('Dirge', 'One arrow, already decided',
      N('Three-Part Song', 'A full draw looses three arrows', { split: 1 }), N('Carrion Sight', 'Marks last half as long again', { mark: 0.5 }), N('Whisper Step', 'After a dodge your next draw is instant', { quick: 1 }),
      N('Burst of Feathers', 'A marked foe\'s death wounds those near it', { burst: 1 }), N('Bone Point', 'Arrows hit 25% harder', { arrow: 0.25 }), N('Last Note', 'A marked death marks two more and feeds your magic', { passmark: 1 })),
  },
  glasswright: {
    prism: path('Prism', 'Make everyone else stronger',
      N('Shelter', 'Beside your mirror you both take far less harm', { shelter: 1 }), N('Great Pane', 'Mirrors last 60% longer', { mirror: 0.6 }), N('Refraction', 'Whatever you turn back returns as three', { refract: 1 }),
      N('Bright Work', 'Mana returns 40% faster', { mana: 0.4 }), N('Second Echo', 'The Echo performs twice', { echo2: 1 }), N('Endless Facets', 'Kaleidoscope lasts longer and follows you', { ultTime: 0.3, follow: 1 })),
    shatter: path('Shatter', 'Break beautifully',
      N('Splinters', 'Your third cut sprays shards ahead', { spray: 1 }), N('Honed Edge', 'Weapon hits 15% harder', { melee: 0.15 }), N('Left Behind', 'Dodging leaves a pane that bursts', { trap: 1 }),
      N('Glass Heart', 'Every spell you cast bursts into shards around you', { ringout: 1 }), N('Double Image', 'The Echo hits 50% harder', { echo: 0.5 }), N('Thousand Cuts', 'Finishers cut every foe around you', { cutall: 1 })),
  },
  tidecaller: {
    moon: path('Moon', 'Hold the ground, hold your friend up',
      N('Moonwell', 'Your frozen wave slowly mends you both', { moonwell: 1 }), N('Soft Tide', 'Mana returns 30% faster', { mana: 0.3 }), N('Heavy Water', 'Soaked foes hit you both more softly', { damp: 1 }),
      N('Lifeline', 'You lift your partner twice as fast', { lifeline: 1 }), N('Still Water', 'Frozen Wave lasts half as long again', { wave: 0.5 }), N('High Tide', 'Drown lasts longer and mends you both', { ultTime: 0.4, hightide: 1 })),
    abyss: path('Abyss', 'Pull everything under',
      N('Second Pull', 'Undertow drags them in twice', { twice: 1 }), N('Lash', 'Weapon hits 20% harder', { melee: 0.2 }), N('Black Ice', 'A heavy freezes a soaked foe where it stands', { freeze: 1 }),
      N('Pressure', 'Soaked foes lose guard much faster', { pressure: 1 }), N('Cold Hands', 'Undertow hits 35% harder', { undertow: 0.35 }), N('What Lives Below', 'Something larger answers Drown, and strikes twice as hard', { below: 1 })),
  },
};
export function createUpgrades(game) {
  const stats = [{}, {}], stamp = ['', ''];
  // Recounts only when the save changes, so calling mod() often is cheap.
  function fresh(p) { const owned = game.save.data.upgrades[p.index] || {}, set = UPGRADES[p.classId]; let key = p.classId; for (const k in set) key += k[0] + (owned[k] | 0); if (key === stamp[p.index]) return; stamp[p.index] = key; const s = (stats[p.index] = {}); for (const k in set) for (const n of set[k].nodes.slice(0, owned[k] | 0)) for (const g in n.gives) s[g] = (s[g] || 0) + n.gives[g]; }
  for (const p of game.players) { p.has = (name) => { fresh(p); return (stats[p.index][name] || 0) > 0; }; p.mod = (name, base = 1) => { fresh(p); return base + (stats[p.index][name] || 0); }; }
}
