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

`color` takes a class name (`'tidecaller'`), `'enemy'`, or a name from `PALETTE` in `core/art.js`. All of it together is 3 draw calls per view. Everything clears itself when a level unloads.

## Also shared

- `game.combat.projectiles.fire({ pos, vel, team: 'enemy', source, amount, color: 'danger', target, turn, gravity })`. **Job 6: use this for anything that flies**, and parries, mirrors and frozen waves will work on it.
- `game.combat.status`: `soak(e, s)`, `mark(e, s)`, `slow(e, scale, s)`, `wet(e)`, `marked(e)`.
- `game.combat.time`: `after(seconds, fn)` and `slow(scale, seconds)`. Game time, so use these and never `setTimeout`.
- `game.combat.UPGRADES[classId][path].nodes[]` for job 7. Levels are saved as `save.data.upgrades[player][path] = 0..6`.
- Players also have `ult`, `maxUlt` (100 is ready), `riposte` (seconds left), `bow` (seconds drawn) for the interface.

## How fighting works

| Idea | What the player does |
|---|---|
| Guard | Every enemy has a hidden guard, `e.fx.guard / guardMax`. Heavies, parries and spells wear it down. Empty, the enemy is **open** (`e.fx.open` seconds, gold sparks overhead) |
| Finisher | Heavy near an open enemy. One ending per class, heals 18% |
| Perfect dodge | Dodge as the blow lands: slow motion, and the next hit is a riposte |
| Rally | Part of lost health (`player.rally`) returns if you hit something within 4 s |
| Branches | 1 light + heavy: sweep. 2: guard breaker. 3: quake. Dodge + attack: dash strike. Jump + heavy: plunge. Hold heavy: charge (the Bonesinger draws the bow) |
| Woven spells | Land the third light, then cast within 1.1 s (hands glow): the spell becomes its stranger version, `game.combat.WOVEN` |
| Weapon touch | After any spell, the next 3 hits carry something of it |
| Flow | Varied moves raise `player.flow` 0 to 3 (Still, Rising, Flood, Moon-tide): more damage and ultimate. Being hit costs a level |

Events: `combat:open` `combat:finisher` `combat:slip` `combat:flow` `combat:woven` `combat:combo`. **`spell:combo { id, name, players }`** carries every name worth showing (pair combos and woven spells). Combat shows them with `ui.say` until the interface sets `game.ui.showsCombos = true`. Good places for sound.

**Job 6:** honour `e.stagger`, keep `e.mesh` or `e.group` on the entity (Stolen Shadow copies it), and use `game.combat.arts.guard(e, amount)` for anything special on a boss.

## Check it

`node web/src/combat/test.mjs --shots` tests every move, spell and pair combo and photographs them into `shots/combat/`. Add `--only=move`, a class name, `special`, `combos`, `arts`, `woven` or `mash` (random play, looking for crashes) to run one part.

## The Moon Cannon (for job 7)

`projectiles.lob({ from, to, time, source, size, blast: { radius, amount, knock, soak, guard }, onLand(pos) })` throws the shell so it lands on `to` after `time` seconds, with its muzzle flash, trail, splash, shake and rumble. Pass the player as `source` when manned, the building's entity otherwise. `fx.muzzle` and `fx.blast` also work alone. Landing sends `combat:blast { x, z, radius }`. For the landing ring use `fx.ring(pos, { kind: 'glyph', color: 'safe' })`.
