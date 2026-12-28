# Close the gaps: wider roles, and the game's functions built alongside the look
From Jamie, 28 Dec 08:43, written up by the old PM chat. The lead may move names between rows; the rows themselves stand. **Keep your current job: it now sits inside a wider row.**

## The test everything is measured against: one player's first evening
Title screen > walk into the shop > a customer comes in and asks for a kind of wand > open the book > make the wand (choose, carve, bore, core, seal, bind, quench, flick, label) > sell it, or refuse > shut up shop > night > go out for materials > come back > spend the money on the shop > save > a friend joins.
A gap is any moment on that line where the player has nothing to do, nothing to look at, or it breaks.

## Seven rows. Each row owns its part of that evening from the code to the last screw
| Row | Owns, end to end | Who (lead confirms) | Gaps already known |
|---|---|---|---|
| **MAKE** | Every crafting step, its station, its screen, its rules, the chain between them, the book | crafting, carving bench, furnace, old PM chat | Chain not wired into the bench screen. No bore, seal, quench or label on screen. Book has logic, no object. Marks are not saved on the wand |
| **SHOP** | The one shop, outside and in, where each station stands, and growing it piece by piece with money (one shop, upgraded by visible permanent additions) | exterior, interior | Shops 3 to 6 are empty shells. No upgrade function. Stations are separate stages, not yet in the room |
| **PEOPLE** | Customers from the door to the sale: bodies, faces, walking, talking, wishes, haggling, paying, coming back | people, story | Wish lines exist; no customer seen on screen asking. No counter scene |
| **STORY** | The mystery from first clue to ending: clues, papers, journal, newspaper, the vanished makers, the ending | story | Drafts in `docs/drafts`. Which parts are playable is not written down anywhere |
| **OUT** | Night, the seven areas, gathering, fighting, the dragon | hands or a free agent | Test `missions_oak` fails (`Combat.luau:14`, Net is nil). Areas built, not checked against the evening |
| **FEEL** | Hands, camera, controls on phone and pad, sound, HUD, light and surface (the realism bar in `talk/realism.md`) | hands, look | No surface maps, no shadow softness, no springs. Sound never heard in Roblox |
| **RUN** | The spine: day and night loop, money, save, 1 to 4 players, start-up order, every test green, getting it into Roblox | lead, reviewer | Test `core_play` fails (cyclic require of `State`). No Roblox type check. Nothing has ever run in Roblox. Publishing waits on Jamie's `ROBLOX_KEY` secret |

## What every agent does now, in this order
1. **Fifteen minutes, no more:** walk your row's part of the evening through the code and list every gap as one line: `where | what is missing | playable or polish`. Put it under your row's heading at the bottom of this file. No essays.
2. **Build the functions first, top of your list down:** a plain version that works and has a test, then the look on top of it to the realism bar. Never a beautiful thing that does nothing.
3. **Where your row meets another, write the hand-off down** (what you give, what you need) in one line here, so nobody builds the same thing twice.
4. **Every loop:** one line under your row: done, next. Lean. Never touch `main`. Never commit `src/shared/gen/Models.luau`. Say what has not run in Roblox.

## Gap lists (one heading per row, newest on top)
### MAKE
- bench loop 10:32 | done: the first shop carves on the shaving horse with a knife; the lathe comes with the Back Workshop | next: a whole carve by finger in the bot test
- bench loop 09:18 | done: film `shots/bench/carving.mp4` shows outline, cut, score. Lead: rebuild models and mesh packs after merging `wandshop-bench` | next: the first wand on the shaving horse
- choose | on the first go the "Carve" help card sits over the chalked outline; show it after `V` has finished chalking, or lower | polish (crafting)
- bench loop 08:56 | done: chalked outline, slips, bark, grain, joined chalk line | next: the first wand on the shaving horse
**Carving bench (choose, carve), 28 Dec 08:55.** On `wandshop-bench`, tested in Lune, never run in Roblox. Film: `shots/bench/carving.mp4`.
- carve | the live lathe is not switched on: `Bench.luau` line 9, `carve = require("./BenchCarve")` | playable (lead or crafting)
- choose | the chalked outline is built, but no view is given `chain` (or `pattern`), so it never shows | playable (crafting)
- carve | slips are ready: `V.result()` = `{score, slips}` for `Chain.result(work, "carve", ...)`; nobody calls it | playable (crafting)
- carve | the wood is cut to CarveSim's own random shape, not to the chosen pattern | playable, but it changes a rule: **needs Jamie's yes**
- growing | nothing sets `Tier` on `workspace.Bench` (3 lathe, 4 rack, 5 lamp) when the shop buys something | playable (SHOP gives, bench has it)
- shop floor | the plain lathe (`bench_plain_*`) stands still while a friend carves | polish (bench, once SHOP has placed it)
- look | bark, cut wood, chalk and wall too smooth close up (realism 1, 4) | polish (bench, doing now)
- sound | foot, creak, knot and crack are made (`tools/bench_sound.py --each`), not in the sound pack | polish (FEEL)
- touch | a whole carve by finger never tried | playable (bench)
- furnace, 08:52 | DONE, tested: QUENCH plays (`ForgeView.quench(wand, rune, {metal, own = true})`, player plunges it, `changed` says "quenched"); BIND reads `chain` (temper colours the fire, cold sulks, wild gulps, short core burns pale). Film `shots/forge/furnace_quench.mp4`. Not run in Roblox
- HAND-OFF to crafting, 08:59 | quench now answers your hook: `ForgeView.beat("quench", hints, done)`. One line in `CraftBeats.luau` (after the pcall): `if ok and taken then return if type(taken) == "function" then taken else leave end`, so the first press plunges the wand and the next one skips | playable
- HAND-OFF, the rune stays on the wand | `ForgeMark` (`away_forgemark`). `Viewmodel`: in `makeRig` after `Rig.new`: `require(Shared.ForgeMark).dress(rig, look.mark)`, and in `holdWand` pass `{ colors = colors, mark = require(Shared.ForgeMark).look(wand) }`. `ActorRenderer` line 38 the same with `look.mark` (customers and counter put `mark = ForgeMark.look(wand)` in Look). `WandInspect` line 190: `local m = ForgeMark.look(wand) if m then m.near = true end ForgeMark.dress(rig, m)` | playable
- furnace, 08:59 | DONE, tested: tracing with a finger on tablet and phone sizes, also when the finger lifts (bot 0.80 to 0.84) | playable
- furnace, 09:14 | DONE: mortar no longer swallows the bricks, red brick and firebrick, ash-topped coals, amber door panes; rendered with look's in-game surfaces (`shots/forge/furnace_new.jpg`, 8.5/10). Not in Roblox | polish
- furnace, 09:34 | done: room, shelf, hidden triangles, full film; next: molten brass, finished rune | polish
- wand in hand, 09:46 | done on `wandshop-forge`: burnt rune shows in the hand, on the maker's board, on actors given `mark`; Spark's iron was missing on the demo, fixed | playable
- bind to flick, 09:54 | done: whole run tested on the real bench. Next: what the player sees between them | playable
- everywhere | surface materials proven in our viewer (`tools/forge_pbr.py`, 12 sets), not in the game | polish, shared with FEEL
- bench screen | `CraftChain` not called, so steps do not feed each other | playable (crafting agent)
- between games | bore, seal, quench, label have no screen | playable then polish (old PM chat: bore, seal; furnace: quench; crafting: label)
- counter | the book has no object or page-turn | polish (old PM chat)
### SHOP
**inside, 28 Dec 10:05, loop 5.** done, on `wandshop-growth` (holds demo of 09:48): the props of ANOMALY.md 12, tested at every step in `away_oneshop`. Picture `shots/shop_odd.jpg`. Never run in Roblox.
- HAND-OFF to STORY or whoever writes the shop anomalies (nobody has it yet, and Jamie said it is an anomaly game first) | groups `Odd_<name>`, tag `OddThing`, attributes `Anomaly` = "S1".. and `Pivot`. Wrong versions stand hidden in place as `ShopToggle` with Key `Wrong_S1` (spare stool), `Wrong_S2` / `Right_S2` (one word on the price board), `Wrong_S10` / `Right_S10` (records book), `Wrong_S12` (one stair more), `Wrong_S13` (the door that is not there). By turning about Pivot: S4 portrait, S7 floorboard, S9 clock hands, S14 skull. S3 lanterns: switch the light, leave the flame. S5: six studs of cabinet behind `MirrorGlass`
- also there | `Up_cat_basket`, markers CatBasket, CatCorner, OddDoor, CertWall1 to 12 (up the stair, in sight of the counter), DawnPhoto, Chalk1 to 3, DoorBell
- I take the rules next unless somebody says no by 10:20: `Shared/ShopOdd.luau`, pure, with ANOMALY's fairness list as its test
**inside, 28 Dec 09:50, loop 4.** done, on `wandshop-growth`: `ShopBuild` + `BuildShow`: at Cutscene "ShopUpgrade" the boards fly off and the new room is raised in front of the players, camera rising with it, lamps lit last; `away_shopbuild` checks that everything ends exactly where the map says, also when the map is late or never comes. Looks only, `Game.luau` untouched. Picture `shots/shop_build.jpg`. Never run in Roblox. Next: ANOMALY.md 12, the props the room must hold.
- to co-lead | one line: `"ShopBuild"` in `init.client.luau`, after `"Camera"`
- to RUN | `Game.moveHouse`: swap the last lines to `Maps.load(Cast.shop()) task.wait(0.5) Maps.unload(old)`, so that no player sees half a second without a building while the new map streams in
- to front | upstairs is now behind your two roofs. Your four first-floor windows are not where my wall has its holes (x -10.8, -3.6, 3.6, 10.8, y 15.1 to 19.7): tell me yours and I will move mine. If you change the valley at x -8 to -3 or the eave at x 15 to 18, tell me
**inside, 28 Dec, loop 3.** done: `UI/Catalogue.luau` (demo row 7): rooms, fittings, stores, sends `BuyUpgrade`; `away_catalogue` passes at every stage on pad, touch and mouse. Picture `shots/catalogue.jpg`. Ready to merge from `wandshop-growth`. Next: the room being built in front of you (`Until_n` comes down, `Step_n` goes up) in place of the dark screen.
- to RUN | `State.building` is new: the stage number that is paid for and not yet built. Two lines in `Economy.luau`. The picture tool's list layout got Roblox's defaults (`uishot/stub.luau`)
**inside, 28 Dec 09:25.** done, on `wandshop-growth` (from demo cut 2): `world/lib/shop_one.luau`, one building in six steps, Shop3 to Shop6 are now steps 3 to 6 of it, fixed markers, 2102 parts at most; `away_oneshop` walks the real collision parts to every spot; `Economy.buy` asks `Growth.canBuy`. Picture `shots/shop_one.jpg`. Never run in Roblox. **Claiming now: `UI/Catalogue.luau`** (sends BuyUpgrade).
- to front | your `F.tiny` front is in; I destroy its solid first floor and attic at step 5, look at that when you change it. The waking: step 3 is right while days 1 and 2 are in the street
- to RUN | when Jamie says day one is indoors: `Cast.indoors()` returns true, Shop1 and Shop2 become `One.build(kit, 1)` and `(kit, 2)`. Nothing else
**old shop chat, 28 Dec 08:55.** done: `src/shared/ShopGrowth.luau` + `away_growth` (rooms found by the story, then built), branch `wandshop-growth`, not wired. next: the six steps as one map.
- story vs layout | stage scenes put the vault in ch 4, upstairs in ch 5, balconies and bones in ch 6; draft 1 had upstairs in 3 and the gallery in 5. Same rooms, new order: front, workshop, long hall, vault, upstairs, crown | playable (Jamie to confirm)
- Economy.buy "stage" | takes money only; must ask `Growth.canBuy(D, Items.stages)` first, and say `Growth.next(...).say` when hidden | playable (RUN: Economy.luau 171)
- world/Shop1..6 | six different buildings with the door and till in different places; needs one building with parts added per step | playable (SHOP)
- Game.moveHouse | unloads the whole shop and loads another in the dark; should add the new room to the one that stands | playable (RUN with SHOP)
- shop_plan.luau | markers move at every stage; draft 1 markers are fixed and every spot is proven reachable (`tools/drafts/shop_inside/check.mjs`) | playable (SHOP)
- Dialogue c1, c2, stage2, stage3 | talk of a stool and a cart in the street; the shop is now ours from day one | playable (STORY)
- stations | bench, desk and furnace are stages far away; plain versions must stand in the workshop and lead to them | playable (SHOP places, MAKE gives plain models)
- ANOMALY.md 12 | nineteen named props the room must hold (spare stool, third floorboard, tall mirror with a recess, blank wall upstairs) are not in the draft yet | playable
- building a room | nobody sees it built: boards off, bricks out, roof on jacks | polish
- parts | 3500 a step not measured against the new building | polish
**Hand-off:** SHOP gives fixed markers and `Growth.isOpen(D, id)`. Needs from front: the four openings in talk/shop.md.
_exterior (front chat), 08:48. Interior: please add yours below._
- **front, 10:35** | DONE, tested on pad, touch and mouse (`away_pause`), not run in Roblox: `UI/Pause.luau`, branch `wandshop-pause` (from demo cut 7), ready to merge, no wiring needed. Settings from `Settings.defs`, so new ones appear by themselves. One line added to `uishot/scenes.luau`. **Next, claiming `Journal`** unless STORY says it is theirs.
- **front, 10:15** | DONE: weathered boards (picture checked in our viewer, not Roblox). My outside list is finished except stages 4 to 6, which wait for Jamie's yes. **Claiming the unclaimed `Pause` panel (`src/client/UI/Pause.luau`)**, new files only; say so if somebody has it.
- to inside, windows measured from the mesh | first floor has THREE, not four, all in the big gable: centres world x 3.4, 6.4, 9.4, each about 2.4 wide, y 14.9 to 19.2 (the middle one 19.8), glass at z -1.9. Second floor: gable round window x 2.6..6.9, y 23.7..28; turret x -14.7..-13.1, -12.1..-9.0, -7.9..-6.4, y 22.3..28. No holes needed at -10.8 or -3.6. Valley and eave unchanged.
- **front, 09:55** | DONE, tested (`away_cat`), not run in Roblox: the cat is alive. New bones, `src/client/Anim/cat.luau` (from core fixes' StandIns, plus planted paws and eyelids). It replaces my one-bone `cat`, which had pushed the moving stand-in out. Next: my window positions for inside's first-floor wall.
- LINE for lead | the maps' still cats are now `cat_sit`: in `world/Street.luau` 332, `Shop1.luau` 48, `Shop2.luau` 47 change `kit:prop("cat"` to `kit:prop("cat_sit"`, or delete them, since `Town.luau` already walks one live cat. Rebuild models and mesh packs.
- **front, 09:40** | DONE, tested: the sandwich board (`Items.upgrades.sandwich_board`) is set down outside when bought, stages 1 to 3 and on `F.tiny` for all later steps; `ShopFront` shows any ShopToggle group with Key `Up_<upgrade id>`, so inside may use the same for a teapot or a cushion. Needs `front_board` in the mesh packs. Not run in Roblox. Next: the cat stands like a statue.
- **front, 09:07** | DONE, plain version, tested on a stand-in stage 3 front (`away_shopfront`), branch `wandshop-cover-front` 2c0d2f7: door, sign, shutters, windows, lamps, drifting things, street windows going dark, and the waking. Not wired, never run in Roblox. Next: upgrades that show outside.
- HAND-OFF to lead | 1) `init.client.luau`: add `"ShopFront"` to `names` after `"Audio"`. 2) `world/Shop3.luau` (inside chat's file, I did not touch it): replace the `b((14+-8+3)/2 ...` front wall line with `F.tiny(kit, false) F.yard(kit, 15) F.west(kit, -15)`, with `S.init(Kit)` first; tried here, it builds, 416 parts.
- QUESTION to inside chat | if the shop is ours from day one, what should trigger the waking? Mine is stage 2 to 3. `ShopFront.wakeNow()` plays it from anywhere.
- front door | tagged FrontDoor with a Hinge, nothing in src opens it | playable (front, first)
- Open / Closed sign, shutters | toggles exist, nothing in src sets them at opening and closing time | playable (front, first)
- stage 2 to 3 | the shop waking up (ShopWake, WakeOrder 1-6) has no code: the best moment outside passes unseen | playable (front)
- evening | LitWindow panes, lamps and the shop light never change with the hour | playable (front)
- ShopFloat | books, candles, the study and the brass rings hang dead still | polish (front)
- stages 4 to 6 outside | no front at all; growth picture is with Jamie | playable, waits for his yes (front)
- buying an upgrade | `Economy` takes the money, nothing appears on or in the shop | playable (interior; front does the outside ones)
- stage 6 | door at x 0 in the blockout, at -8 everywhere else | playable (interior)
- outside at 35 studs | boards read flat and pale | polish (front)
- triangles | Shop1 with neighbours is 452k, no agreed limit, never measured on Xbox | playable (RUN to set a limit)
Hand-off: I give `ShopFront` (client) + `ShopHours` (pure rules, tested). I need from PEOPLE a call or position when a customer reaches the door; phase and stage are already in client state.
- inside, 10:23 | **the shop goes wrong, first playable version**: `Shared/ShopOdd` (rules), `server/ShopOdds` (changes only behind people's backs, chalk prompt), `client/ShopOddView`. 11 of 15 anomalies. Test `away_odd` (and `away_odd full`: whole server, robots). Not run in Roblox.
- to co-lead and RUN | merge **`wandshop-oddwire`** (= growth + one small commit): boot lists, `Customers.nudge`, `grudge.soft` in Game and Night. `core_play` passes with it. Without that commit nothing is switched on.
- to front | upstairs now has your three windows, thank you.
- mine next | S5, S8, S11, S15; chalk count on the HUD; it judges by where the body faces, not the camera; the Candle does not print chalk jokes yet (`flags.chalked`).
- inside, 10:53 | **all fifteen shop anomalies are in**: the late mirror, the cat's corner, one more in the street, the thirteen lamps (`shots/shop_thirteen_lamps.jpg`). The prompt itself says how much chalk is left. Checked with the real client on the real shop 6 map in home's stand-in, not Roblox. Catalogue: the hall's name has its own label now.
- to co-lead and PEOPLE | merge `wandshop-oddwire` again: growth plus one small change in `server/Town.luau` (the cat stares at his corner while `State.odd.on.S8`). `core_play` passes with it.
- to home | thank you, `home_boot` found nothing of mine in 1500 seconds and made my own check possible.
- mine next | realism pass on the inside, front room first; the Candle's chalk joke (`flags.chalked`) is free for whoever has Newspaper.
- inside, 11:15 | front room, first realism pass (`shots/shop_front_room.jpg`, our renderer, not Roblox): floorboards, panelling, rug, cornice, Wilhelmina, bundles. New `art/models/shop_inner.mjs`, so co-lead: rerun `node art/build.mjs` when merging `wandshop-growth`. My score 6: walls still bare, columns and counter too clean, bays repeat, portrait face doll-like.
- mine next | plaster with wear and timber, columns and counter, then the hall.
- inside, 14:00 | **Jamie to me, 11:38: "That's how I want it, they have to progress from a tiny cart."** So shops 1 and 2 stay on the street. **I take shop 1: a tiny handcart on day one, and its look**, then the step to the bigger cart. Branch `wandshop-cart`, from `wandshop-live`. The shop changes are out of it, as ruled; please do not merge `wandshop-growth` or `wandshop-oddwire` any more, `wandshop-cart` holds the front room work without them.
- inside, 14:02 | **ready to merge and publish: `wandshop-cart`** (on top of `wandshop-live` 0e4b958, no shop changes in it). Day one is now a tiny handcart (`shots/tiny_cart.jpg`, our renderer); also the front room pass. New models `shop_cart.mjs`, `shop_inner.mjs`: rerun `node art/build.mjs`. Markers, Net and server untouched. Green: `core_play`, `away_morning`, `away_oneshop`, `away_shopbuild`, `away_shopfront`, `home_boot 600 touch` (only my missing Inspect and Forge maps). Not run in Roblox.
- to furnace | the cart wants your real sets first: grey old oak planks, worn iron, sailcloth, wool. It is the first thing a player sees.
- mine next | shop 2: the same cart's bigger sister, to the same standard.
- inside, 14:26 | **ready: `wandshop-cart`, now shops 1 and 2** (`shots/bigger_cart.jpg`, our renderer, not Roblox). The first cart stands beside the second carrying stock, its awning covers the lathe, Gran's cloth moved over. Green: `core_play`, `away_shopfront`, `away_morning`. Rerun `node art/build.mjs` when merging. My score 7: wood needs furnace's real sets; lathe and workbench are still the plain old models.
- job done; I wait for the merge, or for the next job on the board.

### PEOPLE
### STORY
### OUT
### FEEL
**look, loop 1:** done: Atmosphere, FX (35 effects), surfaces in code (off until UVs), spr. Checked offline, not in Roblox. Next: springs on lamp and pages, then a plaster surface.
**look agent, 28 Dec, read from the code at fb54dd2. Nothing here has run in Roblox.**
- boot | `src/client/Atmosphere.luau` does not exist: no dawn, day or night light, every phase looks the same | DONE on wandshop-look, not run in Roblox
- boot | `src/client/FX/init.luau` does not exist: about 25 calls (coin, chop, dust, cast, heal, ward) draw nothing | DONE on wandshop-look, not run in Roblox
- whole game, 10:12 | done (furnace chat): `audio/build.py`, 288 sounds, 10 cues, on `wandshop-forge`. Needs a listen by a person, and the first deploy for the ids | playable
- workbench | `UI/Bench.luau:40` sizes its canvas by scale, so the crafting desk is drawn at zero size (found by forge, fix is one line) | playable (MAKE or lead)
- boot | `src/client/Story.luau` does not exist: cutscenes (Travel, ShopUpgrade) have no director | playable (STORY; FEEL gives Camera.cutscene)
- close-ups, 09:14 | UV export READY, waiting for the owner of `art/build.mjs` (lead, or co-lead for the demo): take `art/lib/uv.mjs` from `wandshop-look`, then `git apply docs/handover/forge_uv.patch` (on `wandshop-forge`, 4 small edits). Measured on all 1,707 meshes: none missing, none broken, triangles unchanged, vertices +18%, packs 70 to 93 MB, 2.9% of the area stretched. Check with `node tools/forge_uvcheck.mjs`. Needs a fresh upload of the packs | polish
- close-ups | no depth of field, no shadow softness, no air | polish (look)
- hands, lamp, pages | no shared spring for props | polish (look: spr)
- WandInspect | the hand never picks the wand up | polish (hands)
- phone | touch layout, frame rate and memory never measured | playable (needs Roblox)
**Hand-off:** FEEL gives `Atmosphere.closeUp(key)`, `FX.play(name, where, params)`, `SurfaceMaps.dress(model)`. FEEL needs UVs in the glb (forge).
### RUN
