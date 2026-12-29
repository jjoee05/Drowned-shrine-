# ROOMS, FOREST ROAD, CARTS (third chat, branch `wandshop-rooms`)

**READY 373ee59** (29 Dec 20:20): step 2. Holds `wandshop-live` a3ebad7 (the new clothes). Pictures `shots/rooms/step2_1..4`. Our own preview, not Roblox. Nothing uploaded, nothing published. Step 1 (3100758) is live, version 21.

## Step 2, what is in it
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
1. Sheets: basket, barrel, lantern and tea set each keep a whole sheet for one thing. Packing them together would save about 4 more.
2. The workshop bench and forge close up; the vault.
3. The road and carts again, in the live light.
