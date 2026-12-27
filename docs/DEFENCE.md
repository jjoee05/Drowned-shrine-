# Defence: making the shrine a fortress

From the brothers: the base must be truly defensive, with cannons and upgrades, and work extremely well. What job 7 has built (eight buildings, three tiers, raids, simulation) is the right base. This adds weight, choice and hands-on control. Job 7 owns it. Jobs named below help.

## 1. The Moon Cannon (first priority)

A long brass barrel from the old machine, half grown over, on a stone turntable. It fires a slow, heavy shell of healed moonlight. Id `cannon`.

- **By itself:** a big arcing shot every 5 s at the thickest group. Long range (22 m), cannot hit anything within 6 m, so it needs walls in front.
- **Manned:** press Interact to climb on. The camera sits behind the barrel, the stick aims, heavy fires, and a landing ring shows where it falls. Twice the rate and a third more damage by hand. Dodge jumps off. One player may be on it while the other fights: that choice is the fun.
- **Feel:** wind-up glow, recoil that rocks the whole turntable, a shell you can follow with your eyes, a hit that throws raiders, water sheeting off the ground, shake and rumble by distance. It should be the most satisfying button in the home.
- **Tiers:** 1 single shell. 2 bigger blast that soaks. 3 choose one of two, below.
- Limit two cannons, so placing them matters.

## 2. Upgrades that change play

- Tiers 1 and 2 stay. **At tier 3 choose one of two forms**, first for `cannon`, `bolt` and `wall`, then others if time allows:
  | Building | Form A | Form B |
  |---|---|---|
  | Moon Cannon | **Skyfall:** three shells in a spread | **Leviathan:** one huge shell that pierces champions |
  | Bolt Spire | **Storm Crown:** chains to many | **Long Rod:** very long range, one hard strike |
  | Root Wall | **Thornwall:** wounds and holds | **Living Gate:** opens for you, shuts on them, regrows |
- Every tier looks clearly different from 20 m away. Upgrading during the day is a small show, during a raid it is instant but costs a quarter more.
- **The Heart can be fortified** with scrap: a barrier that takes the first hits, then a pulse once per night, set off by either player, that throws everything back.

## 3. Raids that need a real defence

- **Siege raiders** (job 6): a slow giant that outranges spires and breaks walls, there for the cannon. A shield bearer that walks in front of others, for traps and bells. Runners that ignore buildings and go for the Heart, for the hounds and you.
- The coming night shows its paths and enemy kinds before the bell is rung, so building is an answer to a question.
- The three approaches differ (MAPS.md): shallows in the west, a narrow bridge in the east, open ground in the south.
- Damaged buildings can be mended in a raid by holding Interact, faster with two of you.

## 4. Building together

- A building that supports its neighbour shows a thin teal line while placing: frost beside a spire, a bell beside a wall, a lantern beside a cannon. Placing well should be visible, not something to look up.
- Move any building by day for nothing. Nobody should be afraid to experiment.
- Two buttons from walking up to having placed. No screen covers the world.

## 5. What "works extremely well" means

- `sim.mjs` includes the cannon, both forms and siege raiders. A careless base loses raid 3, a thoughtful one survives with damage, and **no single building in any layout wins alone**. At least four different layouts win.
- Never possible: blocking a path completely, trapping a player, a cannon firing at nothing, a shot through a hill, a raider stuck. Prove with 200 simulated raids in the real game and post the result.
- Leaving the cannon always works: when hit hard, when downed, when the raid ends, when the game is paused.
- Inside job 7's share in PERFORMANCE.md at the peak of raid 3 with 14 buildings.
- Old saves still load.

## Who does what

**7** all of the above. **6** the siege giant, shield bearer and runner. **4** the shell in `projectiles`, its blast and muzzle in `fx`. **3** a manned pose, state `cannon`. **8** build ring, forms, night preview, cannon sight. **9** charge, boom, distant impact. **10** checks the cost.

**If time gets short, keep:** the cannon with manning, forms for the cannon, siege giant, mending in a raid. Cut the rest.
