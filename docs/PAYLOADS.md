# Payloads (owner: core). Exact shapes the server really sends and accepts.
## WAND PATTERNS: the contract for the workbench panel (28 Dec, Jamie approved; replaces the handle and length menus)
The player chooses **pattern, wood, core, rune**. Everything below is in `Shared.Items` (pure, safe on the client).
- **List:** `Items.patterns` in display order (18), by id `Items.pattern[id]`. One entry: `{id, name, noun, row=1..6, rowName, ch=shop stage it belongs to, model="wand_a".., art=bool, len=inches, grip=old handle id, aff={..}, temper, finish, turns=1..6, needs={[matId]=n}, maker=name|nil, desc=one line, how=how it is learned (text), learn={stage|sold|caught|job|fine}}`.
- **Known:** `State.flags.patterns = {[id]=day learned}`. `Items.patternState(id, flags.patterns)` → `"known"` | `"hidden"` (art not finished: do not draw its peg as reachable, show nothing or a covered peg) | `"locked"` (draw an empty peg and `how`). Progress for a locked one: `Items.patternProgress(p, flags, stage)` → `have, need` (nil when it is not a count).
- **Wood:** `Items.holds(woodId, patternId)` → bool. If false show the name from `Items.weakest(patternId)` ("Needs willow or better").
- **Cost:** `Items.costOf{wood, core, rune, pattern}` → `{[matId]=n}`. **Preview:** `WandMath.preview{wood, core, rune, pattern}` → `{aff, temper, maxGrade, length}`. **Shape:** `Items.wandModel{pattern=id, wood=id}` → model name; the close-up is that name .. `"_fine"`. Colour the wood slot by the wood.
- **Send:** `CraftStart{pattern, wood, core, rune, coop}`. `handle` and `length` are ignored. No `pattern` means the Street Twig. The server refuses, with a Toast to that player: a pattern not learned, or a wood that is too weak.
- **Receive:** `CraftBegin.design = {pattern, rune, handle, length}`. `handle` is the pattern's own grip in the old words (`bare|cord|resin|brass|carved`), so `ForgeBind`, `FlickView` and `Draw.wand` work unchanged. `State.crafting[jobId]` also has `pattern`.
- **Learned:** a normal `Toast` with an extra field `pattern=id` goes to everybody; hang the board on its peg then. After loading an old save there is one Toast without the field.
- **Wands:** new wands have `pattern`; wands from old saves have none and keep the shape of their wood (`Items.wandModel` handles both). Never read `wand.pattern` without a nil check.
- **A customer's wish:** `State.customer.wish = patternId|nil`: a shape they hope for. It is already said in `wantLine`. Bringing it pays more (`Balance.fan[row]`); not bringing it costs nothing. It is not a clue.
`uid` = `tostring(player.UserId)`. Every table below is plain JSON-able. Times called `at`/`timer`/`until_` are `workspace:GetServerTimeNow()` values.
Shared data the client may require: `Shared.Items` (materials, runes, handles, upgrades, stages, supplies, tools), `Shared.WandMath` (`preview`, `match`, `tier`), `Shared.Balance`.

## State (keys on top of Types.luau; missing = nil)
| key | shape |
|---|---|
| `phase` | Title, Dawn, Day, Closing, Night, Finale, Ending |
| `title` | `{host=uid, hostName, ready=bool, save={day,stage,chapter,coins,shop}?}` only during Title. Only the host's `Begin{newGame}` counts. `ready=false` while the save loads |
| `players` | `{[uid]=PlayerInfo}`; `where` = "Shop" or "Area_*"; `down=true` means knocked out |
| `customer` | CustomerView + `{patience=0..1, tested={[wandId]=true}, last={text,mood}?, answers={[questionId]=text}, tools={toolId,...}` still unused `, used={[toolId]=true}, offer, wandId, haggle=Haggle?, special="ambrose"|"hollow"|"order"|nil, wish=patternId|nil}`. `look` is a JSON Look string. `papers` appears after UseTool("papers"): `{field=text,...}` + the order in `papersOrder={field,...}` |
| `customersLeft` | people still to come today, not counting the one at the counter |
| `order` | open commission `{id, from, text, want, core?, due=day, reward, minGrade}` |
| `crafting` | `{[jobId]={maker=uid, coop, lobby=bool, roles={[uid]={"carve","bind"}}, done={[step]=true}, pattern, wood, core, at}}` |
| `records` | list, newest first, max 40: `{day, name, wand, tier, price, outcome="sold"|"refused"|"arrested"|"fled"|"left", truth="hushed"|"honest"|nil}` (truth is filled in only once the players would know) |
| `votes` | Night board: `{[uid]=jobId}` |
| `countdown` | `{at, label, ready=n, need=n}?` majority reached, will go at `at`; everybody ready = goes at once |
| `jobs` | `{NightJob}`; ids: oak wood bridge glade church cliffs dragon forage commission rest. `mult`= times already done |
| `paper` | whatever Story/Newspaper returns, else `{title, date, lead={head,text}, items={{head,text}}, hint}` |
| `mission` | `{id,title,objective,step,bars={{label,value,max,color}},prompt?, leaving={n,need}?, haul={[matId]=n}}` |
| `timer` | server time at which the night (or the job board) runs out |
| `flags` | persistent story flags (table below) |
| `shopName` | string |

## Server → client
- `Toast{text, icon?, tone, pattern?}` icon = coin, wand, clue, guard, star, skull, key, moon, book, heart.
- `Dialogue{speaker, text, mood?, actor?, auto, key, choices?, scene?, i, n, private?}` — every line has a `key`. No choices: any player may skip by `DialogueReply(key,"next")` (goes on when half of the players pressed). With choices `{{id,text}}`: first valid reply wins, `auto` seconds is the time limit, then the first choice is taken. `Dialogue(nil)` = scene over, close the box.
- `Clue(ClueView)` to the finder. If `private=true` only that player ever gets it; otherwise it is also in `State.customer.clues`. `ClueView{id, channel, text, private, finder?}`. Channel "note" = harmless observation (never marked as such).
- `CraftBegin{jobId, wood, core, design={pattern,rune,handle,length}, steps={"carve","core","bind","flick"}, role?, coop, tutorial?}` — `steps` = only the steps THIS player does, in order. It may arrive again with more steps for the same jobId (somebody left): play the extra ones.
- `CraftReveal{wand, exploded, by, coop, comment?}` to all. When exploded, `wand` is the ghost of what it would have been.
- `Certificate(cert)`: `{day, stage, chapter, shop, takings, costs, pay, bounty, best={name,tier,by}?, happiest={name,text}?, sold, caught, missed, accused, awards={{player, title, text}}, grade={n=0..100, title}, signature, remark, signer="hollow"|"brack", first=bool}`.
- `Cutscene(id, params)`: `Intro{seconds}`, `ShopUpgrade{from,to,seconds}`, `Hushed{actor,seconds}` (mask falls), `Raid{seconds}`, `Hollow{actor,seconds}`, `Ending{seconds, creatures={..}, wand=Wand?}`. The server waits `seconds`, then carries on.
- `Haggle{offer, ask, patience=0..1, beat, max=3, mood, line, wandId}` to all; also in `State.customer.haggle`. nil = haggle over.
- `Open(panel, data)`: from world prompts. `Craft{}`, `Catalogue{}`, `Jobs{}`, `Newspaper{}`, `Customer{}`, `Journal{tab}`.
- `Teleported(areaKey)`: Shop1..6, Street, Area_*. `Hurt{amount, from}`. `FX(name, cf|vec, params)`, `Sound(name, vec?, params?)`, `MissionCue(kind, payload)`.
## Client → server
- `Begin{newGame}` · `ReadyUp(bool)` (Dawn, Closing) · `RingBell` = ReadyUp(true) in Dawn.
- `Ask(questionId)` · `UseTool("papers"|"lens"|"candle"|"bell"|"records")` · `OfferWand(wandId)` · `HaggleMove("hold"|"lower"|"charm"|"accept")` · `Refuse()` · `CallGuards()`.
- `CraftStart{pattern, wood, core, rune, coop}` · `CraftDone{jobId, carve?, core?, bind?, flick?, marks?={{kind, at?}}}` 0..1 for your own steps, all in one message · `CraftStart{join=jobId}` joins an open co-op lobby (6 s; also a prompt at the benches).
- `BuyUpgrade(id)`: upgrade id, `"stage"`, or a supply id (`Items.supplies`), only in Closing and Dawn. · `ChooseJob(jobId)` a vote, may be changed. · `EquipWand(wandId)` · `DialogueReply(key, choiceId|"next")`.
- `MissionInput(kind, payload)`, `Cast`, `Ward`: not handled by core, missions listen to them.
## Flags (State.flags; ctx.flags is the same live table, persistent)
`seen={[sceneId]=true}`, `endless`, `chapterDay` (days in this chapter), `missions={[id]={n=wins, tries, best}}`, `given={[matId]=true}` / `taken={[matId]=true}` how each core was won, `hollowCores` (n sold to Hollow as "samples"), `hollowWand` (Wand|nil he bought from you at the end),
`darkWands={Wand,...}` wands sold to the Hushed (max 6, newest first): enemies should carry them, `caught`, `missed`, `accused`, `allies`: set by missions, read by the finale: `unicorn`, `troll`, `phoenix`, `dragon` = "kind"|"wronged"|nil, `firstWand` (Ambrose's twig, a Wand), `dragonType`, `patterns={[id]=day}`, `fine=true` once a Fine wand was made.
## Mission ctx (additions to MODULES.md)
`ctx.mercy` 0..3 (failed tries of this job: make it easier), `ctx.level` 1..∞, `ctx.minutes`, `ctx.hushedWands` (=flags.darkWands), `ctx.order` (commission) and `ctx.want` (material a commission night should yield), `ctx.up()` players still standing, `ctx.isOut(player)`, `ctx.bag` slots per player, `ctx.shop` stage,
`ctx.say(speaker, text, {actor, mood, auto})` one line without choices, `ctx.scene(sceneId, actors)`, `ctx.setMission(patch)`, `ctx.net` (Shared.Net), `ctx.on(remoteName, fn(player,...))` connection cleaned up for you, `ctx.prompt(part, opts, fn)` same, `ctx.wait(seconds)→not ended`, `ctx.clean(thing)` Instance/connection/function destroyed at the end.
`ctx.choice(player|nil, {speaker,text,choices={{id,text}},auto?,actor?}) → id`. Returning is enough: core brings everybody home, pays out the haul and removes any Actor left in the area. `result.materials` is added to the haul in full.
## Story scenes played by core (Story/Dialogue ids; missing ones fall back to one plain line)
See the table `BEATS` in src/server/Cast.luau.
