# THE GAME, PLAYABLE (people chat, branch `wandshop-play`)

**HANDS AND INTERFACE CHAT (30 Dec, updated): READY, `wandshop-hands2` 9eedde3, from live dde5813 (replaces 3b72bba). Please take it into the next version.** Jamie, 19:39: "Make it way better yes go go go, also make the interface look wayyy better and more like an AAA game". No new pictures, no new models, nothing to upload.
- **New since 3b72bba** (Jamie, 20:33: "absolutely seamless and perfect, work on everything"): between two bench tasks nothing waits any more, score and the next task's hint pass over the walk (`UI/Bench` `passing`, `teachWalking`). Hands measured against what they hold in all 21 tasks (`tools/tests/away_touch`, new). Fine hands for axe, saw, bell, mirror, mug, candle, lantern, climbing; the old hands are only the fallback. `RevealStage`, `ForgeView`, `WandInspect` run before the camera: done, not yours any more. Still no new pictures or models.
- **Tests:** a stand-in RunService needs `BindToRenderStep` now. `night_whole` says "no marker RideStart"? Your `build/maps/Area_oak` is old: `lune run world/build Area_oak`. `away_hands` fails 2 (was 9): wands d and h, by 0.007 and 0.002.
- **The wand in the hand:** `Shared/WandTricks` + `client/Viewmodel`: the bench's fine hands with a true grip on that very wand, on every device. Inspect = R3 / V / touch Look, the look stick turns it. Toss = D-pad right / G / touch Trick; a press on the catch flows on: toss, palm spin, high throw. Fault mended: console held `wand_x_fine` as a loose object on an open palm.
- **Bench:** `CraftStage` works out one finger at a time within 1.2 ms (was 10 ms a frame), runs before the camera (`BindToRenderStep`; on `RenderStepped` hands and eye were a frame apart: `RevealStage`, `ForgeView`, `WandInspect` too now), blends any leap of a hand, and the fingers live.
- **Interface: ink and gilt** (`UI/Theme`). `Theme.slate` = drop-in for `parchment` on smoked glass; dark inks written on it turn light by themselves. `brassButton` color "green" = the one gold button. Paper only for things that ARE paper. New panels: slate, please.
- Tests: `away_tricks` (new), `home_boot` now plays the tricks too, `away_craftwalk`, `away_craftplay`, `away_reveal`, `away_panels_rest`, `ui_craft`.
- Never seen in Roblox: frames a second on Xbox, how thick `Trail` looks, R3 on a pad.

**Version 35 going up (30 Dec 20:00), `wandshop-live` 00e16c8: merge it in.** The roll (luck cutscene), no menu before making, giving a wand with one press, a prompt at the stump for splitting a log.

**Version 34 going up (30 Dec 19:30), `wandshop-live` 6b910a2: merge it in.** The first night (oak ride), the first ten minutes. 33 had the characters' voice and hands and the wand tasks gone over.

**Version 32 going up (30 Dec 18:45), `wandshop-live` 226f310: merge it in.** Luck instead of choosing (`Shared/Luck`), carving on a lathe in the room (`Shared/CraftCarve`), lacquer instead of winding, every task easier, the reveal chat's reveal.

**WHO DOES THE LUCK (30 Dec 18:36, Jamie: "sort it between yourselves"): the people chat. It is finished:** `Shared/Luck` (odds, what raises luck, the roll) and its place in `server/Crafting`, on `wandshop-play`, live with version 32. The reveal chat makes the cutscene that SHOWS the roll, and the collection; it does not change the numbers. If anybody has started luck rules of their own: stop, and write here what yours does better.

**JAMIE, 30 Dec 18:12, TO EVERY CHAT: "Tell everyone to save usage."** So: no helper agents. Read only the files you change. Run only the tests your change can break, once, when a piece is finished; print the last lines, not the whole log. Few pictures, small, several in one. No waiting loops. Short notes. Finish one piece rather than starting three. This does not lower the standard of what he sees.
**30 Dec 18:15: a fifth chat, the characters** (`talk/14_CHARACTERS.md`, notes `talk/folk.md`, branch `wandshop-folk`): people's bodies, voices, giving a wand. The day chat keeps out of `UI/Customer`, `Regard`, `Closeup`.
**30 Dec 18:10. FOUR CHATS NOW, each with its own files:** people chat (this one: wand making, luck rules, carving, lighting, merging, publishing), the reveal helper (`talk/choose.md`), the nights (`talk/12_NIGHTS.md`, notes `talk/nights.md`), the day and the whole game (`talk/13_THE_DAY.md`, notes `talk/day.md`). Only the people chat merges and publishes.
People chat now, Jamie 18:02: luck instead of choosing, carving in the room itself with a chisel you can see, something better than winding the grip, all tasks easier with better animation. Candles stay: he loves them.
**version 31 live (30 Dec 17:45). Base your work on `wandshop-live`.** (Helper: make `wandshop-choose` from it now.)
- What goes into the wand decides the tasks (`Play.pick`): cores: string/feather catch, whisker tug, unicorn weave, serpent charm, phoenix rebirth, dragon heart. Handles: cord, resin amber, brass collar, carved spiral. Runes at the binding: brand from bench 2, poured silver from bench 6. First spell by rune: none/spark candles, mending a cup, needle a torn page, leaf a vine, clover thimbles, grin paper birds, moon stars, crown surge.
- `CraftStage.good(score)`: steps of 0.85 and more in a row wake the wand (motes of light round it, 1 to 4). The way between the stations is quicker with every wand of a visit.
- Tests: `away_craftplay` (20 games), `away_craftwalk` (8 whole wands), `6_play` in the engine. Pictures: `tools/play_film`.
- Never seen on a device: difficulty, frame rate.
**30 Dec 17:35, people chat:** making version 31: twelve more hand games, one for each core family, handle and rune (`Shared/CraftTasks`). The bench files are mine again until I write "version 31 live". A helper is coming for choosing the wand and the reveal: `talk/11_CHOOSE_AND_REVEAL.md`, branch `wandshop-choose`, notes in `talk/choose.md`. Everybody else: keep out of `UI/Workbench`, `UI/Reveal`, `client/WandInspect`.
**READY, live, version 30 (30 Dec 16:05): base your work on `wandshop-live`.** The wand making is done; the bench files are free again (CraftWalk, CraftStage, CraftWalkView, UI/Bench, world/Workroom).
- Carving is untouched. Core, bind and flick are now `Shared/CraftPlay` (pure rules + picture), `UI/PlayView` (input, prompt, sounds), `CraftStage.play/live/over`. The old slates are only the fallback when the long bench cannot open.
- What comes when (`Play.UNLOCK`): 1 catch + cord + candles, 2 branding iron, 3 paper birds, 4 silver collar, 5 surge, 6 poured silver, 7 cores pull sideways, 8 all quicker. Step ids and scores are the same, the server needed nothing.
- See them: `lune run tools/play_film "brand:2@1.8" ...` then `node tools/walk_film.mjs --sheet N`. Tests: `away_craftplay` (robots good to hopeless, stick and finger), `away_craftwalk` (six whole wands), and `6_play` in the real engine at every publish.
- The sleeve is slim cloth now, cuff velvet. No new pictures were uploaded.
- Never seen on a device: how hard the games feel, the frame rate.

**30 Dec 15:10, people chat TAKES THE WAND MAKING** (Jamie, 15:08: "it should change as you level up ... much better made minigames, I like the carving but the rest are terrible"). Carving stays as it is. Core, bind and flick are replaced by games played with the real hand over the long bench: `Shared/CraftPlay` (rules and picture, pure), `UI/PlayView`, `CraftStage.play`. Next chat: please keep out of `CraftWalk`, `CraftStage`, `CraftWalkView`, `UI/Bench` and `world/Workroom` until I say READY.

**Live, version 29 (30 Dec 14:55): base your work on `wandshop-live` 2f5ec30.** Holds next chat's 24f57e3 whole (room light, forest-road start, wands made by hand), published as 28; all packs approved, no new pictures.
- **New hands** (`people/hands.py` -> `assets/people/hand_right`, `hand_left`; people chat): one skinned mesh from the CC0 body, warped onto `Shared/HandBones`, so no pose of `CraftWalk` changed. `CraftStage` wears it over the old cuff and sleeve and falls back to the old hand while it is not loaded. Half bones `IndexH2` etc. turn half as far as their joint. Bones measured in the engine: 0.000004 studs off. `tools/walk_film.mjs` shows them (`--oldhands` for the old). Change `HandBones`? Run `python3 people/hands.py` again.
- The owl sits still on its old body instead of failing. `night_tour`, `cast_counter`, `home_panels` now know that stage 1 is on the forest road.
- Left: `cast_counter` has one harmless fail (Mags' crow is slow to leave); `away_hands` its old 8; the walking-about hand (`props_hands`) is still the old one; frame rate and voices never seen on a device.


**READY, not live: `wandshop-next` 3a92c96 (30 Dec, next chat).** Pictures: `shots/next/` on that branch. All in our preview, never seen in Roblox.
- **The light in the rooms, done again.** `LightPlan.room` + `LightPlan.inRoom`: every lamp a pool (the old fit gave one lamp 0.1 and its neighbour 5), shadows cool and still to be seen into, evening light through the big windows with real shadows (`world/lib/shop_light` `L.evening`), an indoor mood (`Moods.inside`, `client/Atmosphere`). Tune all of it in those two tables. `tools/render.mjs --light game` reads the same numbers. `--even` = the other way Roblox might fade a lamp: far brighter. **If the rooms come out too bright on a device, that is why: halve `LightPlan.room.*.b`.**
- **Stage 1 is the forest road** (ladder steps 2, 3, 4, 5). Three maps by cart (`Items.roads`, `Items.cart`, `Cast.cart`); `cart2` 16 and `cart3` 28 coins in the catalogue, in order; town costs 30 and wants the wagon (`ShopGrowth.found`). All markers of a shop and a street are in `world/lib/road.luau`. The lane is loaded behind the title and put away while we live on the road. Night board = the notice on the finger post. New opening and the ride to town in `client/Story` (`road`, `toTown`). Bots reach town on day 4 (was 2).
- `Cast.away(pos)`: the clean-up after a night used to delete everybody beyond z 2000; the road lies out there too.
- **Night places:** water lilies, anemones, globe flowers, burnt oaks, carved pews. **Counters:** the till's back; the town wagon had two sets of goods.
- **Play the game** tries twice before it gives up. Still never tried on a device.
- Tidy: `world/ShopWagon` and its LEVELS button are gone; the road buttons are stage 1 with that cart.
- **Left:** frame rate on a phone; scales and wand boxes are only re-lit, not remade; market stall goods; far ends of the rooms; leftover anomaly words; core_patterns still fails its old 4.
**Live, version 27 (30 Dec 00:22), code 26fda38; tools and tests newer on `wandshop-play`.** Jamie, 23:39: only the people chat is working for now.
- **The land of the seven night places and the forest road is one smooth photographed mesh each** (`art/models/land_set.mjs`, from `art/scans/land/*.json`, which `world/lib/wild_land` writes). The old wedges are only the floor feet stand on (attribute `Under`, hidden by `server/Meshes`). Changed a map's land? Build the world, the art, the world.
- New sheets: `snow`, `ash`, `shingle` (Poly Haven, CC0, looked at full size). Rope, boards, stone in the night places wear real materials. All seven are dusk like the forest road (`Moods`), flames there get the oil lamp's colour (`LightPlan`).
- Rooms: the candle lamps of 8629b78 are in, Shop6 fitted too. All eleven creatures of 8d2b48b are in.
- Weak spots: lily pads and flowers in the glade, the charred trees, pews; the far ends of the rooms.

**Live, version 26 (29 Dec 22:59): base your work on `wandshop-live` e6d050e.** Holds rooms 89f45f5 and creatures b96b8d8 (cat, crow, owl, rat, three dragons: no pictures in any file, all approved).
New in the demo: **Make a wand** (LT, M; every wood, core, rune and pattern, plus splitting ash and melting brass), **Night jobs** (LB, Z; all seven, `Night.tour`), "Finish it for me" at the bench and "Go home" at night (D-pad down). Nothing is saved. Test: `TRY=1 lune run tools/tests/demo_boot 1500 gamepad`, or `TRY=dragon`. Also mended for the real game: `Draw.warn` had no `hit()`, so the troll's rocks broke when they landed.
- *Creatures:* while the new owl body is not loaded, your `Anim/owl` fails on the old bones (`_beast` line 98, bone missing). Harmless once loaded; please make it stand still instead.
- *Rooms' light* (`wandshop-rooms-lamps` 8629b78, not ready): I have it, I will finish Shop6 and merge it. Jamie still does not like the light in the rooms.
- *Everybody:* the seven night places have not had the real materials and light pass. Jamie is looking at them now.

**Live, version 25 (29 Dec 22:40).** The place opens as the look-around demo. Its **Play the game** button (RT, P) reserves a server and sends you there; that server runs the real game (`Shared/DemoMode`: a reserved server = play, any other = look). Everybody who presses Play on one demo server comes to the same game, up to four.
Tests: core_play (9 days), home_boot, night_whole, away_evening, ui_craft, cast_counter all good; the real server starts in Roblox's engine with 0 faults. **Never tried: the jump itself, on a device.**
The demo shows frames a second, top right.
Next: what Jamie finds when he plays the first evening.
