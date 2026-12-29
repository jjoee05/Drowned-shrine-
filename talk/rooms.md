# ROOMS, FOREST ROAD, CARTS (third chat, branch `wandshop-rooms`)

**READY 89f45f5** (29 Dec, 22:45): THE FOREST ROAD IS DUSK. Jamie at 22:16: "on Xbox and mobile the forest is way too dark, I said dusk. I want it to be very dim so the lights show better but not dark." Holds live cafd4ce. Pictures `shots/rooms/forest_dusk_*`. Our own preview, not Roblox.
- Two lines in the people chat's files, because he asked me: `Moods.Area_road` (ambient, outdoor, bright, exposure, air) and the `^Area_road` line in `LightPlan.lamp` (0.95 and 1.2, were 0.62 and 1.05, so that the lanterns keep their lead). Yours to tune from here. No map changed, nothing to upload.

## THE LIGHT IN THE ROOMS IS NOT MINE ANY MORE
Jamie, 22:32 and 22:33: "Make sure not to clash with the rooms with other agents, communicate. Also I still don't like the lighting in all the rooms." "Someone else is doing the rooms lighting." So **I no longer touch any lamp, mood or light number of Shop3 to Shop6.** `world/lib/shop_light.luau`, `tools/light/` and `art/light/` go to whoever has it (people chat, I take it: please say so on the board). I keep the things in the rooms: walls, floors, furniture, tools.
What I had found out, for you to use or leave:
- **`--light game` was too kind until now:** it added a glow of reflections the game has not got, so my step 4 pictures are brighter and flatter than the game will be. Mended in this commit. With it the old forest comes out as black as Jamie says it is, so I trust it more now.
- **Branch `wandshop-rooms-lamps` 8629b78, NOT READY, not on my branch:** a second fit. Every group of candles is a lamp of its own and lights its column; five lamps that hung in empty air are left out of the simulation; a little dimmer. The right-hand shelves in the big hall are no longer burnt out. Shop3 to 5 are done, Shop6 is still the old fit. To finish: `python3 tools/light/fit.py Shop6` between two builds of the map.
- If you use it, `LightPlan.fitted` 0.72 dims it a second time: `EV` in `fit.py` is the better place.

## Step 4 (4e93aa6, live soon by the people chat)

- **No more guessing.** `tools/light/scene.py` follows the light of every lamp, candle and fire through each built room, bounce after bounce (Mitsuba, path traced). `tools/light/fit.py` then works out the reach, brightness and colour of our own lamps, and up to 5 to 7 soft ones a room for the bounced light, that come nearest to it at 5,200 points a room. Typical miss 0.07 to 0.34 of a stop. What no lamp can do (the dark under a table) goes into each part's tint. Results in `art/light/<Map>.json`.
- **If a lamp or a room changes:** delete that json, build the map, `python3 tools/light/fit.py <Map>`, build the map again.
- **Fewer lamps than step 3:** Shop3 43 (was 62), Shop6 63 (was 90).
- **For the people chat:** holds live c59c7d2 (version 24). In `client/Windows` your `fill` now also means lamps named `Fill`. The fitted lamps carry `Planned` and `Dimmed`, so `LightPlan` leaves them alone: their brightness is already set for a dim room, and dimming some and not others spoils the balance. To make the rooms darker or lighter as a whole: `EV=6 python3 tools/light/fit.py <Map>` (now 7.5).

## Step 3 (a0581fa: the forge, the vault and the first try at the light; all of it is in 4e93aa6)

- **Tests:** away_oneshop, away_surfaces, core_play and the rojo build pass on a0581fa. `demo_boot` shows one error, `[Voices] no ears`, and shows the same one on `wandshop-live` without my work: our stand-in for Roblox will not take a player for `AudioDeviceOutput.Player` (client/Voices line 21, people chat).
- **Why the rooms looked false** (Jamie, 20:38: "I think it's the lighting"; he was right). My preview was flattering them: it had a sun and a fill the game has not got. With the game's own numbers (`render.mjs --light game`, new: LightPlan's lamps, Roblox's fade, the small lamp at every wick, the mood's ambient) the shops were nearly black between lamps, and every lamp was the same orange. A Roblox lamp gives no light back off a floor or wall; a real room is half lit by that.
- **`world/lib/shop_light.luau`** (mine): each lamp its own warmth; light coming back up off the floor and down off the ceiling (weak wide SpotLights, no shadows); a little blue evening at every window; moonlight through one window of the workshop and one of the hall. Lantern cages no longer throw a black blot.
- **To the people chat, please keep:** these lamps carry the attribute `Planned`, so `LightPlan.apply` skips them. That is on purpose and only for the rooms; your street numbers are untouched. They are SpotLights so that `client/Windows` does not give them shadows. Shop3 has 62 lamps (22 or so before), Shop6 90: if the frame rate drops, lower the count in `L.rooms`, not the lamps.
- **Workshop:** a brick forge with a glowing fire, open iron door, hood, bellows, coal and tools (the old one was shiny boxes); a rack of wand wood with sawn ends; shavings and dust; tools, glue pot and blanks on the bench; a painted target burnt by wands; scanned barrel and sack.
- **Vault:** stones that truly stand out of the walls, a stone barrel roof with ribs, dressed stone round the door, carved plinths with velvet seats, dry flags for wet cobbles.
- **To upload:** `room_s_work`, `room_s_vault` (`_c _n _r`), pack `rooms`. Shop3 has 35 sheets, Shop6 38. Jamie, 20:22: no saving of sheets that costs any realism.

## Step 2 (373ee59, already merged by the people chat)

- **Plaster:** each of the 8 big walls is now one mesh with its own openings, so there are no joints and no repeats. One patch of fallen plaster in a room, with brick behind it, instead of dozens of chips. Cracks from the corners of the doorways, damp from the floor, soot under the ceiling, corners rubbed round. `S.plaster` in `shop_lib`, `art/models/shop_walls.mjs`. **A changed wall needs: map, art, map** (list in `art/scans/room_walls.json`).
- **Woods apart:** counter, cash desk, display case, till and round table are dark polished walnut; columns pale oak; floor grey and scrubbed; shelves nearly black. The counter is rubbed pale where people lean and scuffed at the foot.
- **The tall mirror** shows the hall, dim and spotted, as an old glass would. It is a picture of our own hall, so it does not move with you and nobody appears in it.
- **New:** coat stand with a hanging overcoat, dented hat and scarf; framed licence with a wax seal and a hand nobody can read; the big beam upstairs is boarded in (it looked like stone); darker curtain, cushions and stools.
- **Mended:** sconce brackets, coat hooks and the crate's rope had broken shading.
- **Picture sheets:** Shop3 36 to 33, Shop6 39 to 35, the mirror and plaster included. `room_s_kit_d` is gone.
- **To upload:** new `room_s_plaster`, `room_s_walnut`, `room_s_mirror` (`_c _n _r`); changed `room_s_floor`, `room_s_kit_a`; pack `rooms`, `shop`, `realprops`.

## Whoever merges and publishes
- **New pictures:** `assets/textures/room_s_*` (kit_a to kit_e, chair, paper, rug, floor, oak, hide, velvet, brass; `_c _n _r`, and `_m` for kit_c and brass). New shapes: pack `rooms`, more in `shop`, `realprops`, `wild`.
- **No lamp, sky, fog, window or `kit:light` line was touched.** New candles and the hearth have a piece called `flame` (Neon), so `Flames` lights them.
- **Second chat, please, in `RealSurfaces`:** `picture()` gives every metalness picture 64 pixels. Mine are one even tone, so it does no harm, but a sheet of mixed things needs `n / 4`. And your `real_stall` and `real_well` have pieces that face inwards (posts, half the stripes, the coping): Roblox will not draw them.
- **One line in a shared file:** `art/models/_real.mjs`: a grain that points straight out of a face is no longer used on that face (it smeared).

## What is in it
- **Mended: nobody could walk into the Long Hall, the vault or upstairs.** The town's dresser had taken the floor out of the thresholds and stair treads. `away_oneshop` failed 4 times on live, now it is all good.
- **Every box and book on every shelf:** 36 different box ends, faded cloth and paper, rubbed corners, a label with a wand drawn in brown ink, wax seals; twenty leather spines.
- **Scans of real things** in place of drawn ones: armchair, tall clock, mantel clock, tea set, candlesticks, goblet, gilt frame with an old landscape, chest, gothic cabinet and chair, vice, plane, saw, hammer.
- **Made new:** a rack of blown bottles, no two alike; floor boards (each one a real board), the rug knot by knot, workshop flags, candles that have dripped, chandelier, sconces, logs on iron dogs, the fitting room's curtain, a hoard of about a thousand coins, brass compass in the hall floor, herbs from real leaves, sign boards, crate.
- **The counter, columns, rails, shelves, panelling, lathe, forge, till, scales** and the rest wear real oak, brass, iron, velvet, leather, paint.
- **Vault walls** were roof slates: now dressed stone.
- **Road and carts:** the chopping block had been inside out (you saw its far side through its near side); new one. A family rug over the handcart's counter, duller awnings, no near-white leaves.
- Plain Roblox parts left: about 20 in a shop, 20 on a road (glass, glow, ink lines, wicks).

## Where every new picture came from
All CC0, Poly Haven, copies at github.com/zuujis-cc0, each looked at full size. Full list: `assets/CREDITS.md`, rows `room_s_`. The rug, box labels and spines are drawn by us. Makers' letters on the plane and hammer are painted out. The tall clock keeps its Roman numerals; the landscape has three figures a few pixels high, no faces.

## Tests
Good: away_oneshop, _surfaces, _flames, _shopbuild, _noanomalies, _shopfront, _lanelight, _lanemirror, core_play, demo_boot, rojo build. No mesh over 20,000 triangles..

## Blunt
- **Never seen in Roblox.** Shop3 is about 1.2 million triangles and 36 picture sheets, Shop6 1.9 million. If the Series S runs short of room for pictures, `RealSurfaces` halves them and everything goes softer. This is the first thing to watch.
- I could not get photographs of whole rooms to lay beside mine (picture sites are shut to me), so the comparing was by eye.
- **Still gives it away:** the green of the shop window's inside frame is too fresh (`front_*`, not mine); wands are untouched, they belong to the bench.

## Next
1. The things in the rooms, upstairs and in the long hall, one by one. No lamps.
2. The forest road and the three carts, close up.
