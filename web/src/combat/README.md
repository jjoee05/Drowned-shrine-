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

## Check it

`node web/src/combat/test.mjs --shots` tests every move, spell and pair combo and photographs them into `shots/combat/`. Add `--only=move`, a class name, `special` or `combos` to run one part.
