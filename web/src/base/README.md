# base: home, building, raids and progression (job 7)

## For the interface (job 8)

Everything is plain data. Read it every frame if you like: it is reused, not rebuilt. Set `game.ui.drawsBase = true` and the stand-in panel (`panel.js`) disappears.

- `game.base.menu(i)`: what player `i` can do where they stand, or null. `{ kind, title, text, items: [{ id, name, text, cost, currency, ok, why }], index, button }`
  - `kind`: `build building heart bell garden fish practice wall`. `building` adds `tier tiers hp`, `bell` adds `forecast`, `fish` adds `urgent` when it is time to pull.
  - Heart items have `path level of` (class upgrades from `combat.UPGRADES`) or `relic worn verb`.
  - Input is already handled: prev and next move, `button` confirms. To drive it yourself: `choose(i, step)`, `confirm(i)`.
- `game.base.wave`: null by day. At night `{ n, index, of, seconds, left, heart, warning, next: { in, paths, sides, types, count, surprise, champion }, hush: { left, wells }, champion: { name, hp } }`
- `game.base.forecast()`: the coming night `{ n, count, types, champion, firstSide, reward }`. `game.base.heart`: `{ hp, maxHp, stage, name }`.
- `game.base.cannon(i)`: null, or while manned `{ building, form, reload, power, target: {x, y, z}, radius, range, dist }`. `menu(i).use`: what Interact does here, `{ button, text, hold, share }`.
- `game.base.heart` also has `ward`, `wardMax` and `pulse` (ready to use). `forecast().roads`: enemy kinds per side.
- At tier 3 the cannon, spire and wall offer `upgrade:a` and `upgrade:b`. `stats(type, tier, form)` in `data.js` gives the numbers in use.
- `BUILDINGS[id].tiers[n]` has costs and a plain sentence in `gives`. `costs.repair(b)`, `costs.sell(b)`. `relics.RELICS`, `relics.owned()`, `relics.worn(i)`.

## For enemies (job 6)

Raiders are spawned with `{ path, raid: true, elite, champion, name }`. Hit points are set here afterwards from `raidplan.js`, so raids stay as measured. Path 3 climbs out of the lake.

## Rewards

Only this folder adds essence and scrap (`rewards.js`, amounts in `economy.js`). Each payment sends `base:paid{target, essence, scrap}`. `raid:won` carries the night's pay.

## Events (for sound and interface)

`base:knock{pos,step,of}` a piece locks in, `base:raised base:upgraded base:repaired base:sold base:ruined{type}` `base:refused{player,item}` `base:choose{player,index}` `base:learned{player,path,level}` `base:relic{player,relic}`
`base:warn{sides,seconds}` `base:wave{index,of,types}` `base:surprise{kind}` `base:hush{on,good}` `base:well{index}` `base:champion{name,enemy}` `base:heart{hp}` `base:toll{pos,tier}` `base:perfect`
`base:cannon:charge base:cannon:fire base:cannon:hit{pos}` `base:manned{player,building,on}` `base:mend{player,on}` `base:ward{broken}` `base:pulse{player,pos}` `base:fortified{level}`
`base:cast base:bite base:reel base:fish{fish,first}` `base:plant base:harvest{kind}`. `raid:won` also carries `perfect scrap essence flowers seconds`.

## Drawing

Everything at home lives in one mesh per surface (`batch.js`). Each vertex has an owner and each owner a matrix in a small texture, so moving parts cost no extra draw calls. To add a thing: `bake()` its pieces, then `base.batch.add(baked, matrix, owner)`. Full detail near a player, light beyond about 15 m.

## Tests

- `node web/src/base/test.mjs` uses every feature of home and fails if anything is wrong.
- `node web/src/base/play.mjs --kind=all --runs=3` plays real raids with two bots on real controls. **This is the judge of difficulty.** It also counts stuck raiders and wasted shells.
- `node web/src/base/sim.mjs --economy` is the quick model, and prints the ten-region money table.

## The fortress (`fort.js`, `yard.js`)

`yard.js` holds shapes only; `fort.js` decides where they stand. The wall follows the shore at r 24.9 and opens by itself wherever there is a road, a raid route or a building ring, so moving a road in `levels.js` moves the gate. It has four stages, one per night survived: patched ruin with palisade, whole stone, battlements, lamps and banners. The next stage rises at dawn (`base:walls { level }` when finished). The hall, forge, camp, well, stores, racks and standards look for level, free ground near where they are wanted. No extra draw calls: everything goes into the shared batch.
`base.fort.taken(x, z, r)` says whether a spot is in use.

## Free building (`craft.js`, `pieces.js`)

There are no fixed places to build any more. Press Build (D-pad down) on open ground at home: a see-through copy appears in front of the player. Left/right on the D-pad chooses, LB/RB turns, RT or X builds, Y takes down, B ends. Walking, looking and jumping stay as they are.
- **Pieces** (floor, wall, doorway, battlement, stairs, roof) snap to a 3 m grid, 2.7 m a storey. Looking up aims one storey higher. A deck needs a wall under it, or a neighbour that has one. What loses its support falls, with any defence on it, which becomes a ruin to mend.
- **Defences** go anywhere, turned in steps of 45 degrees, on the ground or on a deck. On a deck they reach a quarter further.
- Broken timber returns free at dawn, and after a lost night. By day taking a piece down pays back all of its scrap, at night half.
- Limits: 90 pieces, 24 defences. Saved in `save.data.crafts` as `[kind, i, j, storey, turn, ground]`; free defences keep `x y z yaw`. Old saves still load.
- `game.base.floorAt(x, z)` is the floor for the player at that spot. Events: `base:craft { player, on }`, `base:crafted { player, type }`, `base:broken { pos, type }`.
- `game.base.menu(i)` no longer returns `kind: 'build'`, and returns null while building; craft.js draws its own small panel.

### Stages, and what makes it a home (`homely.js`)

- In build mode D-pad up changes the list (Structure, Home, Defences), LT improves the piece in front of you: timber, then stone (after one night won), then moonsteel (after two, one moonsteel each). Stronger each time: 1, 2.6, 6. Taking a piece down returns everything it cost, less by day only if it is damaged.
- **Gate:** opens for a player within 2.5 m, shut and solid otherwise. Event `base:gate { pos, open }`.
- **Bed:** sleep to be rested, 10% more damage in the next raid. If both players sleep at once a night passes and the garden grows a step, once a visit. `base:sleep { player, on }`.
- **Chest:** without one, what raiders drop is lost. After a won night it holds scrap, essence and moonsteel (`save.data.steel`). `base:chest { player, pos, scrap, essence, steel }`.
- **Workbench:** whetstone, moon salt, iron braces, black powder. Each lasts one raid.
- Fire heals, lamp, table and rug are for looks. Saved in `save.data.fittings`.
- Hold Interact in a raid to mend a wall or gate.
- After Vael is freed the Night Bell always offers another night.
