# Combat, magic and effects (job 4)

## For everyone: `game.combat.fx`

| Call | What it does |
|---|---|
| `fx.burst(kind, pos, { count, scale, dir, spread, color })` | Particles. Kinds: `spark heavy parry dust storm spirit feather glass tide heal ember cloud aura death`. Bigger ones light the ground by themselves |
| `fx.ring(pos, { kind, color, from, radius, life, yaw, delay })` | On the ground, following the slope. Kinds: `shock scorch warn glyph puddle`. **`warn` with `color: 'danger'` is the dodge-this mark**: it fills up over `life` and is full when the hit should land |
| `fx.light(pos, { color, radius, life })` | A pool of coloured light on the ground. Free, unlike a real light |
| `fx.beam(a, b, { color, width, jitter, branches, life, solid, sag, follow })` | Lightning when `jitter` is above 0, a clean beam at 0, water when `solid` is above 0 |
| `fx.trail(object, { color, width, life })` | Ribbon behind an Object3D or a Vector3 that you move. Returns `{ stop() }`. Always stop it |
| `fx.slash(pos, yaw, { color, radius, arc, tilt, flip })` | A weapon arc in the air |
| `fx.pierce(pos, yaw, opts)`, `fx.halo(pos, opts)` | An upright ring facing forward, and a flat ring at any height |
| **`fx.shape(kind, pos, { style, color, radius, height, life, delay, from, spin, yaw, pitch, roll, follow })`** | Big 3D forms, any number in **one draw call**. Kinds: `column crown dome vortex crescent pool storm orb`. Styles: `light water shadow glass`. Returns `{ live(), end(), size(r) }` |
| `fx.flash(pos, { color, power, range, life, flick })` | Real light on the world for an instant, lent by the renderer. Three at a time |
| `fx.horn(a, b, { to, life, delay, fat })` | A carved horn bursting from the ground at `a` toward `b`. One draw call for all |
| `fx.ring(pos, { kind: 'sear' })` | Branching burn marks that glow, cool and stay as charcoal |

Ready-made big hits, for combat's own files: `S.blows.smite splash gate shatter crackle` in `spells/blows.js`.

`color` takes a class name (`'tidecaller'`), `'enemy'`, or a name from `PALETTE` in `core/art.js`. All of it together is 5 draw calls per view at most. Everything clears itself when a level unloads.

## Also shared

- `game.combat.projectiles.fire({ pos, vel, team: 'enemy', source, amount, color: 'danger', target, turn, gravity })`. **Job 6: use this for anything that flies**, and blocks, mirrors and frozen waves will work on it.
- `game.combat.status`: `soak(e, s)`, `mark(e, s)`, `slow(e, scale, s)`, `wet(e)`, `marked(e)`.
- `game.combat.time`: `after(seconds, fn)` and `slow(scale, seconds)`. Game time, so use these and never `setTimeout`.
- `game.combat.UPGRADES[classId][path].nodes[]` for job 7. Levels are saved as `save.data.upgrades[player][path] = 0..6`.
- Players also have `ult`, `maxUlt` (100 is ready), `riposte` (seconds left), `bow` (seconds drawn) for the interface.

## Cooldowns, commitment and cues

- Abilities cool down for 5 to 11 s: `p.cool.spell1/spell2` seconds left, `p.coolMax`, or `SPELLS[class][slot].cooldown` and `.cooldownLeft(p)`. A third light takes off 1.2 s, a perfect dodge 2 s, a finisher 3 s. `spell:ready { player, slot }` fires when one returns.
- Heavies and casts cannot be cancelled, and shrug off hits under 30.
- Attacks, casts and charge go where the camera looks. Soft aim takes over within reach.
- `combat:cue { name, pos, player }`: `ultimate.<class>`, `skytear` (0.42 s before the sky opens), `skyfall`, `herd`, `dome`, `implode` (0.93 s before), `flood`, `breach` (0.95 s before), `crash`, `toll`, `finish.<class>` (0.17 s before).

## Block (there is no parry)

Hold LB: `p.blocking` is true, hits from the front do 20% (orange blows break it at once and 72% gets through: dodge those) and cost stamina. Holding it also drains 23 stamina a second (a full bar lasts about 4 s), raising it costs 7, and stamina does not come back while it is up or for 0.7 s after. Empty stamina breaks it, leaves you reeling and keeps it down for 3 s (`p.guardWait`). `block:break` has `hit: null` when it simply ran out. `damage()` returns `'block'`. Events: `block { target, hit, cost }`, `block:break { target, hit }`. The state is still named `parry` so its pose keeps working. `'parry'` never fires for players now.

## How fighting works

| Idea | What the player does |
|---|---|
| Guard | Every enemy has a hidden guard, `e.fx.guard / guardMax`. Heavies and spells wear it down. Empty, the enemy is **open** (`e.fx.open` seconds, gold sparks overhead) |
| Finisher | Heavy near an open enemy. One ending per class, heals 18% |
| Perfect dodge | Dodge as the blow lands: slow motion, and the next hit is a riposte |
| Rally | Part of lost health (`player.rally`) returns if you hit something within 4 s |
| Branches | 1 light + heavy: sweep. 2: guard breaker. 3: quake. Dodge + attack: dash strike. Jump + heavy: plunge. Hold heavy: charge (the Bonesinger draws the bow) |
| Woven spells | Land the third light, then cast within 1.5 s (hands glow): the spell becomes its stranger version, `game.combat.WOVEN` |
| Weapon touch | After any spell, the next 3 hits carry something of it |
| Flow | Varied moves raise `player.flow` 0 to 3 (Still, Rising, Flood, Moon-tide): more damage and ultimate. Being hit costs a level |

Events: `combat:open` `combat:finisher` `combat:slip` `combat:flow` `combat:woven` `combat:combo`. **`spell:combo { id, name, players }`** carries every name worth showing (pair combos and woven spells). Combat shows them with `ui.say` until the interface sets `game.ui.showsCombos = true`. Good places for sound.

**Job 6:** honour `e.stagger`, keep `e.mesh` or `e.group` on the entity (Stolen Shadow copies it), and use `game.combat.arts.guard(e, amount)` for anything special on a boss.

## Check it

`node web/src/combat/test.mjs --shots` tests every move, spell and pair combo and photographs them into `shots/combat/`. Add `--only=move`, a class name, `special`, `combos`, `arts`, `woven` or `mash` (random play, looking for crashes) to run one part.

## The Moon Cannon (for job 7)

`projectiles.lob({ from, to, time, source, size, blast: { radius, amount, knock, soak, guard }, onLand(pos) })` throws the shell so it lands on `to` after `time` seconds, with its muzzle flash, trail, splash, shake and rumble. Pass the player as `source` when manned, the building's entity otherwise. `fx.muzzle` and `fx.blast` also work alone. Landing sends `combat:blast { x, z, radius }`. For the landing ring use `fx.ring(pos, { kind: 'glyph', color: 'safe' })`.

## A landed blow

`strike()` puts one spark at the contact point, sets `p.freeze` and `e.freeze` (0.06 to 0.13 s, real time), throws the enemy along the swing and calls `stage.nudge(player, direction, power)`, which pushes only the picture. The `hit` record carries `melee: true` and `weight` 1 to 3. Weapon trails take `{ grip }` and draw the whole blade, not a ribbon behind the tip.
