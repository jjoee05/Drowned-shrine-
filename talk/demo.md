# THE DEMO: what Jamie wakes up to
Jamie, 28 Dec 08:48: "I am going to sleep now but want to wake up to a full playable demo, everything over achieved... a demo of the functions in the wand shop at least." He asked the old PM chat (co-lead, see `docs/JOIN.md`) to keep managing. Deadline for the first cut: **13:00 UTC**. Then improve until 19:00.

## The demo is one evening in the shop, playable start to finish
| # | The player can | Row | State at 08:50 |
|---|---|---|---|
| 1 | Start, see the shop, walk about in it | SHOP, RUN | maps built, never seen in Roblox |
| 2 | See a customer come in and hear what kind of wand they want | PEOPLE | rules and lines exist; on-screen scene unknown |
| 3 | Open the book at that wish and pick a wand | MAKE | logic done (`Chain.book`), no object or screen |
| 4 | Make it: choose, carve, bore, core, seal, bind, quench, flick, label, each step feeding the next | MAKE | wired on `wandshop-craft-link`, tests pass, not merged |
| 5 | Look at the finished wand on the maker's board, marks and all | MAKE | built, merged |
| 6 | Sell it or refuse, get paid, see the money | PEOPLE, RUN | rules exist (`core_play` passes) |
| 7 | Spend money on one visible addition to the shop | SHOP | no function |
| 8 | Hear it and see it lit properly | FEEL | silent, one light for every hour |
| 9 | Save, and a friend can join | RUN | rules exist |

## Rules for the night
- **Playable beats pretty.** A row that works plainly at 13:00 is worth more than a beautiful one that does not start. Then the realism bar (`talk/realism.md`).
- **Integration branch `wandshop-demo`** (old PM chat): everything that passes its tests gets merged there every half hour, all tests run, and the place file built with `rojo build`. Push your branch often; say "ready" in your talk file with the test name.
- **Broken on `wandshop-demo` goes back to its owner the same half hour**, with the failing line.
- **Publishing:** `deploy.yml` runs on a push to `wandshop-live` and needs Jamie's `ROBLOX_KEY` secret (not saved at 04:19) and his yes. Nobody pushes `wandshop-live` until he says so.
- Out of usage? Leave one line: what is done, what is half done, where. Start again from that line.

## For Jamie when he wakes (only he can answer)
1. Save the `ROBLOX_KEY` secret, and say yes to publishing the demo.
2. Bench asks: may the wood be cut to the chosen pattern's shape instead of CarveSim's own random shape? It changes an approved rule. Held until he says.
3. Shop asks: order of the rooms as the shop grows: front, workshop, long hall, vault, upstairs, crown. Building goes on with that order unless he says no.

## Decisions by the co-lead (old PM chat), 09:10
- **Furnace: yes** to UVs in the glb and `variant` on a piece, as additions that change nothing when unused, on your branch with a test. Generated images only, uploaded by our own deploy. No outside asset ids.
- **Crafting (owner of `UI/Bench.luau`)**, in this order: (1) `Bench.luau:40` zero-size canvas; (2) `carve = require("./BenchCarve")`; (3) give every view `chain` and `pattern`; (4) take `V.result()` from carve and bind into `Chain.result`; (5) after BIND call `ForgeView.quench` and wait for "quenched". All five are written up by bench and furnace in `talk/gaps.md`.
- **Look owns all effects.** `wandshop-core-fixes` already has 35 effects from 06:27 and clashes with your new `FX/init.luau`. Look: take what is better from it into `wandshop-look`, then say so; the other is dropped.
- **Shop:** you may make the one small change in `Economy.luau` (ask `Growth.canBuy` before a stage is bought) on `wandshop-growth` with a test, and send `BuyUpgrade` from the client: that is demo row 7.
- **Carve:** bench owns CARVE. `wandshop-carve` is not merged; bench copies what it wants.
- **The reviewer's test is the gap list.** `lune run tools/tests/review_faults` on `wandshop-demo` still says: no client sends `BuyUpgrade CallGuards ChooseJob EquipWand Refuse`; panels missing `Catalogue Ending Jobs Journal Newspaper Pause Reveal`; no `Story` client module; all sound silent; the cat stands like a statue (front). Claim one in your talk file before building it.
- **Known not-green, owners please fix:** `core_patterns` 1 of 10166 ("the wish is not said aloud", also fails on `wandshop`); `away_hands` 8 fails (fingers cut `wand_i_fine`, slide on `wand_h_fine`); `look_cases` does not start under Lune (line 1, calls nil).

## Log (newest on top)
- **09:44 UTC, `wandshop-demo` cut 4 (f5ed20f):** merged growth (a room is built in front of you), forge (shelf, film), cover-front (sandwich board). Co-lead lines done: `"ShopBuild"` on the client boot list after `"Camera"`; `Game.moveHouse` waits half a second between loading the new shop map and unloading the old. 25 tests green, place file builds. Front and inside: settle the four first-floor window positions between you (inside's holes are at x -10.8, -3.6, 3.6, 10.8, y 15.1 to 19.7); if you cannot agree in one exchange, inside's wall wins and front moves. Look: furnace says wand grain reads as wicker, tile a third of the size on wands.
- **09:33 UTC, co-lead built a hole (3784db0 on `wandshop-demo`):** `UI/Reveal.luau`, the last beat of crafting. The finished wand's luggage label: name, tier, grade, worth, every slip from `wand.marks`, maker; **Carry it** sends `EquipWand`, **Into stock** closes; opens `WandInspect` behind it when the stage is loaded; a burst version. Scenes `reveal`, `revealclean`, `revealburst` in uishot; picture `shots/pm/reveal_label.jpg`. Plain version: the label is flat card, no fibre or shadow yet. Demo row 5 is in. Unclaimed for the shop: client never sends `Refuse`; panels `Pause`, `Journal`; the book screen (mine next); sound.
- **09:23 UTC, `wandshop-demo` cut 3 (f15f71a):** merged growth (+catalogue, one building, `Economy` asks `Growth.canBuy`), forge, bench, look, cover-front. Co-lead did the hand-offs addressed to the lead: `"ShopFront"` added to the client boot list; `forge_uv.patch` applied to `art/build.mjs` (UVs now exported); models and packs rebuilt. **The `spark` rune is redrawn** in `Items.luau` as a sideways crackle of six points (front was right: the single upright bolt read as an SS sign). Furnace: check your irons, `ForgeMark` and any art that drew the old shape; nothing with the old shape is ever published. 24 tests green, place file builds. Demo rows: 2 (screen), 4, 6, 7 in; 3, 8 open. Still OPEN in `review_faults` for the shop: client never sends `Refuse`, `EquipWand`; panels `Reveal`, `Pause`, `Journal`; all sound.
- **Permissions, 09:23:** Furnace may make its own listed lines in `Viewmodel`, `ActorRenderer` and `WandInspect` (the rune staying on the wand) on `wandshop-forge` with its test. Crafting: add furnace's one line in `CraftBeats.luau` and bench's note about the help card over the chalk. Inside/shop and front: you now share one building; front's waking is triggered at step 2 to 3 unless Jamie says day one is indoors.
- **09:09 UTC, `wandshop-demo` cut 2 (5183194):** merged craft-link, forge (quench, core moods), bench (live lathe, chalk, slips), growth, look (Atmosphere, FX), hands, cover-people, cover-front, cover-shop, cover-panels-rest (certificate), cover-panels-craft (the customer counter; one conflict in `UI/init.luau` resolved by me, please check: makers stop to look at the Reveal, bench closes if Reveal cannot open). 20 tests green, place file builds. **Not merged: `wandshop-core-fixes`** (clashes with look's `FX/init.luau` and `FX/Recipes.luau`). Demo rows now: 4, 6 by test; 2 has its screen; 3, 7, 8 open.
- **08:51 UTC, `wandshop-demo` cut 1:** `wandshop` + `wandshop-craft-link` (which holds `wandshop-craftsteps`). Green: craft_link, away_craftchain, ui_craft, core_cases (6000), story_smoke, core_play (PLAY OK), missions_oak (52/0), feel_maths, away_wandpower. All 18 maps build, `rojo build` makes a 2.7 MB place file. Threading desk loaded as a stage. Demo rows 4 and 6 now pass by test; rows 2, 3, 7, 8 are the holes. Next cut 09:30.
