# Enemies and bosses (job 6)

`game.enemies.spawn(type, x, z, { path, power, elite, quiet })`. Types: `husk lanternfox bogknight mirecaller wisp brasshound boss-stag`. `path` makes a raider that attacks buildings and the Heart. `elite` is a bigger mini-boss with five times the health. `power` scales health and damage.

**Rules every attack follows.** A white star 0.35 s before a hit means parry. Ember rings mean move. At most two enemies attack one player at a time.

| Enemy | Teaches |
|---|---|
| Husk | Read the draw back, parry the star |
| Lantern Fox | Patience: it fakes, and only the star is real |
| Bog Knight | Flank it together, the shield covers only its front |
| Mirecaller | Kill the healer first |
| Wisp | Send its shots back with a parry or mirror |
| Brasshound | Pairs strike a beat apart |

**Vael** (`vael/`): numbers in `TUNE` (index.js), attacks as data in `attacks.js`, poses in `poses.js`. Phase 1 to 66% health. Phase 2: one player holds the gaze, the other holds Interact at three seals, and halfway through the second they must swap. Phase 3: ember and brass, with the duet strike both must parry together. Press jump to skip the entrance.

**A new god** needs a body, an `ATTACKS` list and an entry in `TYPES` with `boss: true`, `spawn` and `update`. `boss.js` reads the situation and picks attacks.

**Events:** `enemies:tell{enemy}` (star shown) `enemies:warn{player, dir, source}` (attack from off screen, dir in radians, positive is left) `enemies:attack{enemy, id}` `enemies:block{enemy}` `enemies:mend{enemy, target}` `enemies:hint{text}` `enemies:roar{boss}` `enemies:phase{boss, phase}` `enemies:gaze{player}` `enemies:seal{lit}` `enemies:fallen{boss, seconds}` `enemies:duet{}`

**Look at it:** `node web/src/enemies/dev/shots.mjs [husk | line | vael | vael-sweep ...]` writes to `shots/enemies/`.
