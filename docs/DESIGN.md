# Design bible

## In one paragraph

Two travellers cross a sunlit, flooded world built on top of a dead machine civilisation. They explore at their own pace, solve puzzles that need both of them, and meet one enormous old god per region. Between levels they rebuild a shrine by day and defend it through a night raid.

**Priorities, in order:** boss fights and combat, puzzles, exploration, base building with raids. Mood: calm and beautiful for long stretches, then very demanding.

## Look

Painterly realism. Warm low sun, deep blue sky, layers of misty mountains, golden and green foliage, tall grass, still water that reflects. Weathered stone and moss, with dead machinery beneath: brass, dark ceramic, and thin seams of glowing glyphs. Fantasy leads and technology is a discovery.

- Day palette: sky `#4f9bd9`, sun `#ffd9a0`, foliage `#7f9a3a` and `#d9a63a`, stone `#8d9488`, water `#2f6f78`
- Night palette: `#0d2233` base, moonlight `#a9c8ff`, shrine teal `#6fe8d8`, enemy ember `#ff6a3d`
- **Colour language:** teal means safe or useful, ember orange means danger, white flash means "parry now". Never use ember for decoration.

## The four classes

No samurai. Each has its own silhouette, movement and magic. All share: 3-hit light combo, heavy, dodge, parry, jump, two spells, one ultimate.

| Class | Silhouette | Weapon | Spell 1 | Spell 2 | Ultimate | Upgrade paths |
|---|---|---|---|---|---|---|
| Stormbinder | Tall, long torn coat, ring of floating iron rods | Rod-spear | Chain: lightning jumps between foes, further if they stand in water | Anchor: plant a rod, then blink to it | Sky Wound: a storm follows your target | Conductor / Tempest |
| Bonesinger | Broad, antler crown, long cloak, bone flute-staff | Staff and bow | Wolf: spectral beast hunts a target | Crow: marks a foe, and arrows curve to it | Requiem: a giant spectral elk charges the arena | Pack / Dirge |
| Glasswright | Slim, faceted glass mask, floating shards | Twin glass blades | Mirror: a pane that reflects projectiles and beams | Echo: a glass copy repeats your last 3 seconds | Kaleidoscope: every spell cast nearby is tripled for a time | Prism / Shatter |
| Tidecaller | Flowing robes held as if underwater, coral crown | Water whip | Undertow: drags foes together and soaks them | Frozen Wave: raises a wave you can climb and shelter behind | Drown: floods the arena and slows everything but you two | Moon / Abyss |

**Pair combos** (design for all six pairs): soaked foes take double chain lightning; mirrors split beasts; a frozen wave shatters into glass shards, and so on.

## Combat feel

- Hard but fair. Every enemy attack has a readable wind-up. A white flash is parryable, an ember ring must be dodged.
- Parry window 0.20 s, dodge safe time 0.30 s. A parry gives mana and staggers the attacker.
- Hits land with hit-stop, camera shake, rumble, sparks and sound together.
- Downed players are revived by holding Interact for 2 s. If both fall, the level's current fight restarts.

## Puzzles

Inspired by co-op games built on talking to each other, using our own puzzles. Each needs both players, uses a different idea and never repeats a mechanic. Both brothers share a television, so **secret information does not work by itself**. Build the difficulty from timing, viewpoint, different abilities and doing two things at once. Where a puzzle does split information, keep the data per player so it can be hidden properly when online play arrives.

Region 1 set, ten puzzles:

1. **Drowned Bells** (sound): one strikes bells while the other changes their pitch by raising and lowering the water
2. **Two Moons** (viewpoint): broken shapes line up into a symbol only from one spot; one stands there and directs the other
3. **Light Loom** (beams): rotate mirrors to weave a beam through moving gaps
4. **The Slow Clock** (time): one room runs at half speed, and actions there land later in the other
5. **Shadow Bridge** (light): one carries a lantern, and the shadows it casts become solid ground for the other
6. **Weight of Water** (physics): floodgates move water between tanks to float platforms while both keep moving
7. **Glyph Tongue** (language): learn six machine glyphs from the world, then compose a sentence
8. **The Unwatched** (movement): statues move only when neither of you is looking at them
9. **Root and Wire** (paths): each lays one kind of line across a grid; the lines may cross only at nodes
10. **Echo Duet** (memory): a ghost replays what you did, and you must perform a duet with it

Each has a wordless introduction, a real middle and a twist. Hints arrive after 3 minutes without progress.

## Region 1: Mirefall

Lantern Marsh (sunlit wetland, 3 puzzles), The Sunken Stair (vertical ruins and waterfalls, 3 puzzles), Hall of the Quiet Machine (first look inside the old world, 4 puzzles), then the boss.

**Boss: Vael, the Moon-Drowned Stag.** About 8 minutes for a good pair. A colossal stag of pale fur and moonlight whose antlers hold a broken machine moon.
1. *The Pool:* charges, antler sweeps, reflections of Vael that attack from the water
2. *The Moon:* one player holds its gaze while the other climbs to relight three seals; swaps partway through
3. *The Machine:* the fur burns away in places to show brass; faster, with a duet attack both must parry at the same moment

## Home shrine and raids

By day: gather, place defences on rings, upgrade, fish, talk. Ring the bell to begin the night. Raids are about 4 minutes of tower defence in which you also fight. After each new level one raid must be survived before the next gate opens. Eight buildings, three tiers each: Bolt Spire, Root Wall, Frost Font, Mirror Totem, Ember Trap, Bell Ward (slows), Spirit Kennel (summons), Mending Lantern.

## The full game (target 10 hours)

Ten regions of about 45 minutes, then harder rematches, secrets and a final boss. Build Region 1 to a finished standard first. Everything must be data-driven so later regions add content, not systems.

| # | Region | Old god |
|---|---|---|
| 1 | Mirefall, the flooded forest | Vael, the Moon-Drowned Stag |
| 2 | Amber Steppe, endless gold grass | Orrun, the Walking Hill |
| 3 | The Glass Reef, a dry sea of crystal | Sessary, the Thousand Panes |
| 4 | Hollow Spires, a city hung from cliffs | The Bell Mother |
| 5 | Ashen Orchard, burning trees that never fall | Cindergaunt |
| 6 | The Still, a frozen storm | Ithe, Who Stopped the Rain |
| 7 | Rootdeep, machinery and fungus | The Gardener Engine |
| 8 | Skerry Lights, islands and lighthouses | Morrow and Marrow, the twin eels |
| 9 | The Upside Lake | The Reflection of You Both |
| 10 | The First Shrine | The One Who Drowned the World |
