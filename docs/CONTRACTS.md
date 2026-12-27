# Contracts between modules

Each folder in `web/src/` exports `create(game)` from `index.js` and returns an object, stored as `game.<folder>`. Optional methods on all: `load(sceneId)` (may be async), `unload()`, `update(dt)`.

**Load and unload order:** world, characters, combat, enemies, puzzles, base, ui, render.
**Update order:** input, entities, combat, enemies, puzzles, base, characters, world, flow, cameras, ui, then `render.frame`. Units are metres and seconds, y is up, and yaw 0 faces +z.

## `game`

`THREE, scene, time, dt, paused, timeScale, test, events, input, entities, save, players[2], cameras, flow` plus every module.

- `game.input.players[i]`: `move{x,y}`, `look{x,y}`, and buttons `jump dodge attack heavy interact parry spell1 spell2 ultimate build prev next pause`, each `{down, pressed, released}`. `game.input.rumble(i, strength, ms)`. Never read the keyboard or controllers directly.
- `game.entities`: `add(e)`, `remove(e)`, `near(pos, range, team)`, `nearest(...)`, `damage(target, hit)`. **All damage goes through `damage`.** `hit = {amount, source, type, knock, parryable}`. Teams: `player`, `enemy`, `build`.
- `game.players[i]`: an entity plus `index classId vel yaw grounded downed state stateTime mana stamina`. Combat owns `state`; characters only read it.
- Player states: `cannon` (manning the Moon Cannon) `idle run jump fall land dodge attack1 attack2 attack3 heavy parry cast1 cast2 ultimate hurt downed revive interact build`. (The placeholder uses a few simpler names, `attack` and `cast`. Characters should accept both.)
- `game.cameras`: `rigs[i]` with `yaw pitch dist override`, and `shake(i, amount)`. Set `override = (camera, dt) => {}` for a cutscene, then set it back to null.
- `game.flow`: `state` is `title|home|level|boss`, plus `sceneId`, `exitOpen`, `go(id)`, `raidDue()`, `nextLevel()`.
- `game.save.data`: only add fields and never rename them. Call `game.save.write()` after a change that matters.

## What each module must provide

| Module | Must keep |
|---|---|
| render | `renderer`, `frame(views, dt)`, `material(kind, opts)`, `glow(color, strength)`, `setMood(name)` with `day dusk night cave boss` |
| world | `level`, `levels`, `heightAt(x,z)`, `collide(pos, radius)`, `colliders[]`, `waterLevel`, `root` |
| characters | `CLASSES`, `build(classId)` returning `{group, pose(state, t, player)}`, `models[]`, `refresh()` |
| combat | `update`, `setState(player, state)` |
| enemies | `spawn(type, x, z, opts)`, `live[]`, `allClear()`, `TYPES`; `opts.path` makes a raider |
| puzzles | `types`, `live[]`, `allSolved()`; each puzzle has `solved`, `hint`, `update(dt)`, and for the check `solve(run, put)` |
| base | `BUILDINGS`, `built[]`, `shrine`, `raidActive`, `startRaid()`, `place(node, type, free)`, `choice[]` |
| ui | `say(text, seconds)` |

`render.material(kind)` kinds: `stone moss wood brass bark cloth bone ground glass`. Use these instead of making your own so the world matches. If you need another kind, ask in your pull request and use `opts` until it exists.

`puzzle.solve(run, put)` must solve the puzzle the way players would. `run(seconds, everyStep)` advances the game, and `put(player, x, z)` moves a player.

## Level data (owned by world, read by everyone)

`{name, kind, spawns[2], exit{x,z,r}, puzzles[{id,type,x,z,yaw}], encounters[{id,x,z,r,waves[[{type,n}]]}]}`. Home adds `shrine bell buildNodes[] raidPaths[][]`. Level ids: `home r1-l1 r1-l2 r1-l3 r1-boss`.

Puzzle type names: `bells moons loom clock shadow water glyphs unwatched rootwire duet`. Each gets a clear, level circle of 14 m radius. Unknown names fall back to `plates`, so world can place them before they exist.
Enemy type names: `husk lanternfox bogknight mirecaller wisp brasshound boss-stag`, and for raids `siege shieldbearer runner`. Unknown names fall back to `husk`.

## Events

`scene:enter{sceneId,level}` `scene:leave{from}` `hit{target,hit}` `death{target,hit}` `parry{target,hit}` `downed{player}` `revived{player}` `wipe` `spell{player,slot}` `encounter:clear{id}` `puzzle:solved{id}` `exit{open}` `level:complete{sceneId}` `boss:start{boss,name}` `build{type,node}` `raid:start{size}` `raid:won` `raid:lost` `pause{paused}`

New events are welcome. Prefix them with your folder name and list them in your pull request.
