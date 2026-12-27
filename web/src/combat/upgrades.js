// Two paths of six nodes per class. Levels live in save.data.upgrades[player][path], a number from 0 to 6: buying a node adds one.
// gives: { stat: amount } is added to 1 (or to 0 for 'jumps'). Read a stat with player.mod('melee').
// Job 7 sells these. Cost in essence is a suggestion. tier 1, 3 and 6 are the big ones, and good moments to change an outfit.
const N = (name, text, gives) => ({ name, text, gives }), COST = [40, 60, 100, 140, 190, 280];
const path = (name, about, ...nodes) => ({ name, about, nodes: nodes.map((n, i) => ({ ...n, cost: COST[i], tier: i + 1 })) });
export const UPGRADES = {
  stormbinder: {
    conductor: path('Conductor', 'Lightning that never runs out of people to meet', N('Second Spark', 'Chain jumps once more', { jumps: 1 }), N('Copper Blood', 'Spells cost 10% less', { cost: -0.1 }), N('Live Wire', 'Chain jumps once more, spells hit 15% harder', { jumps: 1, spell: 0.15 }), N('Quick Charge', 'Mana returns 30% faster', { mana: 0.3 }), N('Overload', 'Spells hit 20% harder', { spell: 0.2 }), N('Endless Storm', 'Sky Wound lasts half as long again, Chain jumps once more', { ultTime: 0.5, jumps: 1 })),
    tempest: path('Tempest', 'Arrive like weather', N('Long Reach', 'Weapon hits 15% harder', { melee: 0.15 }), N('Thunderstep', 'Blinking to the rod hits 40% harder', { blink: 0.4 }), N('Eye of the Storm', 'Parry window is 20% longer', { parry: 0.2 }), N('Iron Rain', 'Weapon hits 20% harder', { melee: 0.2 }), N('Gathering Dark', 'Ultimate fills 25% faster', { ult: 0.25 }), N('Lightning Rod', 'Blinking hits 80% harder, weapon hits 15% harder', { blink: 0.8, melee: 0.15 })),
  },
  bonesinger: {
    pack: path('Pack', 'Never hunt alone', N('Old Friend', 'The wolf stays 30% longer', { wolf: 0.3 }), N('Bared Teeth', 'The wolf bites 20% harder', { beast: 0.2 }), N('Second Verse', 'Spells cost 15% less', { cost: -0.15 }), N('Alpha', 'The wolf bites 30% harder', { beast: 0.3 }), N('Long Song', 'The wolf stays 40% longer, mana returns 20% faster', { wolf: 0.4, mana: 0.2 }), N('Elder Herd', 'Ultimate fills 30% faster, beasts hit 30% harder', { ult: 0.3, beast: 0.3 })),
    dirge: path('Dirge', 'One arrow, already decided', N('Taut Sinew', 'Arrows hit 15% harder', { arrow: 0.15 }), N('Carrion Sight', 'Marks last 40% longer', { mark: 0.4 }), N('Bone Point', 'Arrows hit 20% harder', { arrow: 0.2 }), N('Grave Calm', 'Parry window is 20% longer', { parry: 0.2 }), N('Murder of One', 'Marks last 60% longer, spells cost 10% less', { mark: 0.6, cost: -0.1 }), N('Last Note', 'Arrows hit 40% harder', { arrow: 0.4 })),
  },
  glasswright: {
    prism: path('Prism', 'Make everyone else stronger', N('Thicker Glass', 'Mirrors last 40% longer', { mirror: 0.4 }), N('Clean Cut', 'Spells cost 10% less', { cost: -0.1 }), N('True Reflection', 'The Echo hits 30% harder', { echo: 0.3 }), N('Bright Work', 'Mana returns 30% faster', { mana: 0.3 }), N('Great Pane', 'Mirrors last 60% longer', { mirror: 0.6 }), N('Endless Facets', 'Kaleidoscope lasts 40% longer, ultimate fills 20% faster', { ultTime: 0.4, ult: 0.2 })),
    shatter: path('Shatter', 'Break beautifully', N('Honed Edge', 'Weapon hits 15% harder', { melee: 0.15 }), N('Splinters', 'Spells hit 15% harder', { spell: 0.15 }), N('Mask of Calm', 'Parry window is 25% longer', { parry: 0.25 }), N('Double Image', 'The Echo hits 40% harder', { echo: 0.4 }), N('Razor Rain', 'Weapon hits 20% harder', { melee: 0.2 }), N('Thousand Cuts', 'Weapon and Echo both hit 30% harder', { melee: 0.3, echo: 0.3 })),
  },
  tidecaller: {
    moon: path('Moon', 'Hold the ground, hold your friend up', N('Still Water', 'Frozen Wave lasts 30% longer', { wave: 0.3 }), N('Soft Tide', 'Mana returns 25% faster', { mana: 0.25 }), N('Deep Soak', 'Foes stay soaked 50% longer', { soak: 0.5 }), N('Glacier', 'Frozen Wave lasts 40% longer, spells cost 10% less', { wave: 0.4, cost: -0.1 }), N('Moonpull', 'Undertow reaches 20% further', { reach: 0.2 }), N('High Tide', 'Drown lasts 50% longer, ultimate fills 20% faster', { ultTime: 0.5, ult: 0.2 })),
    abyss: path('Abyss', 'Pull everything under', N('Cold Hands', 'Undertow hits 25% harder', { undertow: 0.25 }), N('Lash', 'Weapon hits 15% harder', { melee: 0.15 }), N('Black Current', 'Undertow reaches 15% further and hits 30% harder', { reach: 0.15, undertow: 0.3 }), N('Pressure', 'Spells hit 15% harder', { spell: 0.15 }), N('Riptide', 'Weapon hits 20% harder', { melee: 0.2 }), N('The Floor of the World', 'Undertow hits 60% harder, spells hit 15% harder', { undertow: 0.6, spell: 0.15 })),
  },
};
export function createUpgrades(game) {
  const stats = [{}, {}], stamp = ['', ''];
  // Recounts only when the save changes, so calling mod() often is cheap.
  function fresh(p) { const owned = game.save.data.upgrades[p.index] || {}, set = UPGRADES[p.classId]; let key = p.classId; for (const k in set) key += k[0] + (owned[k] | 0); if (key === stamp[p.index]) return; stamp[p.index] = key; const s = (stats[p.index] = {}); for (const k in set) for (const n of set[k].nodes.slice(0, owned[k] | 0)) for (const g in n.gives) s[g] = (s[g] || 0) + n.gives[g]; }
  for (const p of game.players) p.mod = (name, base = 1) => { fresh(p); return base + (stats[p.index][name] || 0); };
}
