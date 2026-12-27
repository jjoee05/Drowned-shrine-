# base: home, building, raids and progression (job 7)

## For the interface (job 8)

Everything is plain data. Read it every frame if you like: it is reused, not rebuilt. Set `game.ui.drawsBase = true` and the stand-in panel (`panel.js`) disappears.

- `game.base.menu(i)`: what player `i` can do where they stand, or null. `{ kind, title, text, items: [{ id, name, text, cost, currency, ok, why }], index, button }`
  - `kind`: `build building heart bell garden fish practice wall`. `building` adds `tier tiers hp`, `bell` adds `forecast`, `fish` adds `urgent` when it is time to pull.
  - Heart items have `path level of` (class upgrades from `combat.UPGRADES`) or `relic worn verb`.
  - Input is already handled: prev and next move, `button` confirms. To drive it yourself: `choose(i, step)`, `confirm(i)`.
- `game.base.wave`: null by day. At night `{ n, index, of, seconds, left, heart, warning, next: { in, paths, sides, types, count, surprise, champion }, hush: { left, wells }, champion: { name, hp } }`
- `game.base.forecast()`: the coming night `{ n, count, types, champion, firstSide, reward }`. `game.base.heart`: `{ hp, maxHp, stage, name }`.
- `BUILDINGS[id].tiers[n]` has costs and a plain sentence in `gives`. `costs.repair(b)`, `costs.sell(b)`. `relics.RELICS`, `relics.owned()`, `relics.worn(i)`.

## For enemies (job 6)

Raiders are spawned with `{ path, raid: true, elite, champion, name }`. Hit points are set here afterwards from `raidplan.js`, so raids stay as measured. Path 3 climbs out of the lake.

## Rewards

Only this folder adds essence and scrap (`rewards.js`, amounts in `economy.js`). Each payment sends `base:paid{target, essence, scrap}`. `raid:won` carries the night's pay.

## Events (for sound and interface)

`base:knock{pos,step,of}` a piece locks in, `base:raised base:upgraded base:repaired base:sold base:ruined{type}` `base:refused{player,item}` `base:choose{player,index}` `base:learned{player,path,level}` `base:relic{player,relic}`
`base:warn{sides,seconds}` `base:wave{index,of,types}` `base:surprise{kind}` `base:hush{on,good}` `base:well{index}` `base:champion{name,enemy}` `base:heart{hp}` `base:toll{pos,tier}` `base:perfect`
`base:cast base:bite base:reel base:fish{fish,first}` `base:plant base:harvest{kind}`. `raid:won` also carries `perfect scrap essence flowers seconds`.

## Balance

`node web/src/base/sim.mjs --economy` plays 60 raids per layout with weak, average and good pairs and prints the ten-region money table. It ends in `BALANCE OK` or says what is off. The game reads the same `data.js` and `raidplan.js`.
