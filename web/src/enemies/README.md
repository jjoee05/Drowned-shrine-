# Enemies and bosses (job 6)

`game.enemies.spawn(type, x, z, { path, power, elite, quiet })`. Types: `siege shieldbearer runner husk lanternfox bogknight mirecaller wisp brasshound boss-stag`. `path` makes a raider that attacks buildings and the Heart. `elite` is a bigger mini-boss with five times the health. `power` scales health and damage.

**Rules every attack follows.** A white star 0.35 s before a hit means block or dodge. Blocking is plain defence: the attacker's arm rebounds for a quarter of a second, no more. Bosses and champions shrug it off. Ember rings mean move. At most two enemies attack one player at a time.

| Enemy | Teaches |
|---|---|
| Husk | Read the draw back, block the star |
| Lantern Fox | Patience: it fakes, and only the star is real |
| Bog Knight | Flank it together, the shield covers only its front |
| Mirecaller | Kill the healer first |
| Wisp | Send its shots back with a mirror, or block them |
| Brasshound | Pairs strike a beat apart |

**Raiders for the fortress** (used by job 7)

| Type | Health | Speed | What it does | Answer |
|---|---|---|---|---|
| `siege` | 420 | 1.35 | Throws a stone (30, one every 6 s) from up to 17 m at the nearest building, walls first. Slams within 4 m | Cannon, or strike the ember on its back for 1.6 times damage. Stones can be blocked |
| `shieldbearer` | 160 | 2.4 | Walks ahead. Its door stops anything fired through `projectiles` for all behind it, and 85% of blows from the front | Traps, bells, flanking |
| `runner` | 34 | 7.2 | Ignores buildings and players, bites the Heart for 9 every 2 s | Hounds, slows, you |

**Vael** (`vael/`): numbers in `TUNE` (index.js), attacks as data in `attacks.js`, poses in `poses.js`. Phase 1 to 66% health. Phase 2: one player holds the gaze, the other holds Interact at three seals, and halfway through the second they must swap. Every seal that wakes swaps the gaze. At 20% health the Eclipse: five strikes on the whole arena, with one small teal circle safe; every circle both players keep adds a second to the fall that follows. Phase 3: ember and brass, with the duet strike both must block together. Press jump to skip the entrance; after the first meeting it is under two seconds.

**What each class can exploit.** Stormbinder: Vael always stands in water, and the seal towers are worth a blink. Bonesinger: while the moon is wide open (moonfall, shards, beam) hits from beyond 7 m wear its guard down faster. Glasswright: a mirror turns the beam back. Tidecaller: a frozen wave stops a charge dead, and the drowned who come in phase 2 can be dragged together. Every pair combo wears down its guard. When the guard breaks (job 4's `combat:open`) Vael falls and takes far more damage.

**Proof:** `node web/src/enemies/dev/fight.mjs [runs] [skilled|clumsy|both] [classA,classB]` prints the table from `docs/BOSSES.md`. `save.data.gentle = true` softens Vael; `enemies:struggle{losses}` fires from the fifth loss so the menu can offer it.

**A new god** needs a body, an `ATTACKS` list and an entry in `TYPES` with `boss: true`, `spawn` and `update`. `boss.js` reads the situation and picks attacks.

**Events:** `enemies:tell{enemy}` (star shown) `enemies:warn{player, dir, source}` (attack from off screen, dir in radians, positive is left) `enemies:attack{enemy, id}` `enemies:block{enemy}` `enemies:mend{enemy, target}` `enemies:hint{text}` `enemies:roar{boss}` `enemies:phase{boss, phase}` `enemies:gaze{player}` `enemies:seal{lit}` `enemies:fallen{boss, seconds}` `enemies:duet{}` `enemies:eclipse{boss, on}` `enemies:light{x, z, r, seconds}` `enemies:sheltered{count}` `enemies:freed{boss}` `enemies:answered{boss, how}` (`wave` or `mirror`) `enemies:struggle{losses}` `enemies:step{enemy}` `enemies:stone{pos}` (giant's footfall and stone landing) `enemies:champion{enemy, down}`

**Taking a hit** (`kit/impact.js`): every blow twists the body away and whips the head, heavies (weight 2.4 or knock 8 and up) throw ordinary enemies down, the last blow is a real fall before the light leaves. Give a new type `topple: 'back' | 'side'`, `thick` and a `limp` pose. `node web/src/enemies/dev/hits.mjs husk` films it. `enemies:land{enemy, hard}` is the body hitting the ground.

**Look at it:** `node web/src/enemies/dev/shots.mjs [husk | line | vael | vael-sweep ...]` writes to `shots/enemies/`.

## Great creatures (`roam.js`)

One per level, on the side path to a hidden place, so nobody has to meet it. They never count towards opening the gate, and a beaten one stays beaten until the level is finished.

| Level | Creature | How to avoid it |
|---|---|---|
| r1-l1 | The Lantern Mother | she walks the path to 84,-60; stay behind her, or let her pass |
| r1-l2 | The Stair Warden | asleep beside 48,74; it wakes if you strike it or linger within 4 m |
| r1-l3 | The Hall Hound | walks the path to 94,-5; wait until it turns |

An ember light grows over its head while it notices you, and it gives up if you run far enough. `game.enemies.roaming` is the creature. Event: `enemies:roused {enemy, name}`. Time the fights with `node web/src/enemies/dev/roam.mjs`.

## What the ground tells you

- **Orange** (`marks.mark`): leave. It breaks a block.
- **White** (`marks.fan`, `marks.under`), with a white star just before the blow: block it, or leave.
- Every Vael blow is drawn on the ground at least 0.7 s ahead, and once a white fan is shown he no longer turns.

`game.enemies.left()` lists the fights still to win: `[{ id, x, z, r, on }]`. In the hall and in raids, bodies carry an ember edge so they can be found at 25 m.

**The Lantern Mother changes at half health** (`lights.js`), and again every 24 seconds. Her light goes out, dusk falls, and three lights are left. Two hang still; one sways, because it is carried. Strike that one and she is helpless for 3.6 s. Strike a still one and it bursts (orange disc, 0.8 s). After 9 s she comes to you. She cannot be hurt while hidden. Events: `enemies:lightsout`, `enemies:lie {x, z}`, `enemies:found`. Test and film: `node web/src/enemies/dev/lights.mjs`.

**The Hall Hound changes at half health** (`echo.js`): it tears in two, itself and a pale echo, with one life between them. Within 7 m of each other a burning chain joins them and only a fifth of any blow gets through, on either. Each hunts a different player, so the pair has to part. If one player is down the chain does not hold. The echo pays nothing and never counts as a kill. Events: `enemies:split {enemy, echo}`, `enemies:apart`. Test and film: `node web/src/enemies/dev/echo.mjs`.

**The Stair Warden changes at half health** (`warden.js`): its front seals (15% of a blow gets through) and its back cracks open (twice the blow). Its eye rests on one player, shown by a thin line of light, and it turns to keep them in front. After about 12 s, or if that player leaves, the eye moves to the other. Events: `enemies:sealed`, `enemies:watched {enemy, player}`. Test and film: `node web/src/enemies/dev/warden.mjs`.

**What they can take** (`tough` in `roam.js`): 5400 to 6000 health, half of each blow, less the harder they are pressed, never more than 120 from one blow, everything while staggered. Hits do not stop them. Nothing can hurt or interrupt the change at half health. `roam.mjs` stand-ins with no upgrades take 33 to 71 s.
