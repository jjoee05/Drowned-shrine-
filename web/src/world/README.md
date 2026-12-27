# World (job 2)

Five places from one height field. `levels.js` is the data, `field.js` turns it into ground, `places/` dresses each one.

## For other jobs: `game.world`

| Call | What it does |
|---|---|
| `heightAt(x, z)`, `collide(pos, r)`, `colliders[]`, `waterLevel` | As in CONTRACTS.md. A collider may set `off` or `top` (height above which it is ignored) |
| `groundInfo(x, z)` | `{ path, wet, grass, edge, depth }`. `depth` is metres of water overhead, for footsteps and splashes |
| `heal(x, z, radius = 14)` | Teal spreads through the ground and flowers open behind it. Ten spots at a time |
| `clear(from, to, gap)` | 0..1: how far the line stays above ground and out of walls. For cameras |
| `setDetail(v)`, `detail` | Grass drawn, 0.25 to 1. Instant, no rebuild. For job 1's quality scaler |
| `wind {x, z, gust}` | One wind for everything |
| `lanterns[]` | `{ x, y, z, warn(v) }`. `warn(1)` turns a lantern ember, `warn(0)` turns it back |

`encounters[].after = n` asks that a fight waits until `n` puzzles are solved (used in the Quiet Machine heart).

## Events sent
`world:heal {x, z, radius}` `world:secret {id, player}` `world:rest {x, z}` `world:bell {pitch, x, z}` (0 or 1) `world:duet {x, z}` `world:sealed {missing[]}` `world:lift {player}` `world:bud {id}`

## Events answered
`puzzles:seal` lights a gate seal. `encounter:clear` heals the ground. `spell` opens stone buds when both players cast together.

## Adding a place
Add an entry to `levels.js`: `areas` (circles) and `links` (paths: `stair`, `boards`, `ford`, `bend`, `wave`). Collision, terrain, stairs and lanterns follow from those. Then add dressing in `places/`.

## Check it
`node web/src/world/dev/deeds.mjs` plays every bench, bell, lift, arch and secret with real button input.
