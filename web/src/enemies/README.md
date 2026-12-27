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

**Vael** (`vael/`): numbers in `TUNE` (index.js), attacks as data in `attacks.js`, poses in `poses.js`. Phase 1 to 66% health. Phase 2: one player holds the gaze, the other holds Interact at three seals, and halfway through the second they must swap. Phase 3: ember and brass, with the duet strike both must parry together. Press jump to skip the entrance; after the first meeting it is under two seconds.

**What each class can exploit.** Stormbinder: Vael always stands in water, and the seal towers are worth a blink. Bonesinger: while the moon is wide open (moonfall, shards, beam) hits from beyond 7 m wear its guard down faster. Glasswright: a mirror turns the beam back. Tidecaller: a frozen wave stops a charge dead, and the drowned who come in phase 2 can be dragged together. Every pair combo wears down its guard. When the guard breaks (job 4's `combat:open`) Vael falls and takes far more damage.

**Proof:** `node web/src/enemies/dev/fight.mjs [runs] [skilled|clumsy|both] [classA,classB]` prints the table from `docs/BOSSES.md`. `save.data.gentle = true` softens Vael; `enemies:struggle{losses}` fires from the fifth loss so the menu can offer it.

**A new god** needs a body, an `ATTACKS` list and an entry in `TYPES` with `boss: true`, `spawn` and `update`. `boss.js` reads the situation and picks attacks.

**Events:** `enemies:tell{enemy}` (star shown) `enemies:warn{player, dir, source}` (attack from off screen, dir in radians, positive is left) `enemies:attack{enemy, id}` `enemies:block{enemy}` `enemies:mend{enemy, target}` `enemies:hint{text}` `enemies:roar{boss}` `enemies:phase{boss, phase}` `enemies:gaze{player}` `enemies:seal{lit}` `enemies:fallen{boss, seconds}` `enemies:duet{}` `enemies:freed{boss}` `enemies:answered{boss, how}` (`wave` or `mirror`) `enemies:struggle{losses}` `enemies:champion{enemy, down}`

**Look at it:** `node web/src/enemies/dev/shots.mjs [husk | line | vael | vael-sweep ...]` writes to `shots/enemies/`.
