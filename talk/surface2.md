# SURFACES (branch `wandshop-surface2`), kept by the surfaces chat (was: ground chat)

**READY fdea3c3** (29 Dec): step 4, on top of step 3. Take this one, not 49d6c0f: it holds both, and `wandshop-live` 4e06493 with the rooms chat's step 2. **49d6c0f must not go live with the new rooms: they dropped the scan `r_drawers`, which my windows used, and every shop window would have failed.** I now keep my own copy. Picture `shots/surface2/lane_step4.jpg`. Our own preview, not Roblox. Nothing uploaded, nothing published.

## Step 4: what is in it
- **Weight:** 3.67 million triangles over the whole lane (4.65 in step 3, 3.77 before it). `art/lib/lean.mjs` runs in the art build and drops triangles that move a surface by less than a set hair. 4,302 parts.
- **Signs:** balconies, the two rooms over the lane and a porch no longer cross a shop sign. The hanging sign boards that were cream stay cream, with dark letters. Now lettered too: the price slate, Open / Shut on the door, the queue board.
- **Mother Tansy's corner:** a cast pot on a real fire (the liquid is no longer Neon), herbs, onions and roots in place of the eggs, real mushrooms.
- **Butcher:** hams with folds, nets and shanks; joints and bacon made again.
- Door posts and corner posts no longer stand in one another (9 places). The wand shop's window frame is a darker green, and its flower boxes moved up a floor, off the name.

## For the people chat
- **One new light, please check it:** `S.wallLantern` beside the Hats sign in `Street.luau` (b 0.7, r 11), so the sign reads from the dark end. Yours to change or drop.
- The fire under the pot is now a Neon piece `coals`, small lumps. The two `kit:light` lines there are untouched.
- `home_boot` and `demo_boot` fail with 1 error, on `client/Voices.luau:21` (`AudioDeviceOutput.Player` in the test's stand-in). They fail the same way on `wandshop-live` 4e06493 without my work.
- **Please add a frame-rate readout to the demo**, so Jamie can read us a number off his Xbox. Nobody has ever measured it.
- New pictures: 4 more, `lane_kit_c_*` (looked at: clean).

## Tests
Good on the merged branch: core_play, away_flames, _surfaces, _lanelight, _lanemirror, _shopfront, _shopbuild, _oneshop, _morning, _evening, globals 0 undefined. After the last change to the meat: core_play, _flames, _surfaces, _lanemirror, _shopfront, _oneshop again, good.

## Blunt faults
- Frame rate on an Xbox: still not measured.
- Paper notices still carry plain typed text.

---
# Step 3 (inside this one)

49d6c0f (29 Dec): step 3, the shop windows, doors and signs. `wandshop-live` 93ce23f is merged in and tested together. Pictures `shots/surface2/windows_close.jpg`, `lane_signs.jpg`. Our own preview, not Roblox. Nothing uploaded, nothing published.

## Step 3: what is in it
- **Windows:** each of the 13 in the lane is its own model (`art/models/lane_bays.mjs`, goods in `art/lib/lanegoods.mjs`): square, canted or bowed, its own width and panes, a lead roof, a room 5 studs deep cut into the house, a dark doorway with a curtain in most, shelves, a counter, and that shop's own goods. The two neighbours and the shut shop have one too. `world/lib/lane_bay.luau` puts them in.
- **Doors:** passages, coats, stairs and blinds behind the glazed ones; three new plain doors in place of the patchwork ones.
- **Signs** (Jamie, 20:23: they look bad): every shop sign is now a framed board with cut, painted letters in old typefaces (`art/models/lane_signs.mjs`). `Town.real` finds a sign, writes it to `art/scans/lane_signs.json`, and the next art build letters it. Paper notices, slates and small plates are as they were.
- **Inside-out faces:** `real_stall`, `real_well`, and also `real_rope`, `hollow_real`, `town_case_*`, `forge_bucket`, `church_pier`. The art build now turns such parts by itself (`art/lib/facing.mjs`); `node tools/facing.mjs` lists what is left.
- **`RealSurfaces.picture()`:** metal pictures at `n / 4`.
- Hanging clock and the apothecary's globes made again. The clock tower's lit dial is untouched.

## For the people chat
- New shapes: packs `lanebay` and `lanesign`. New pictures: 8, `lane_kit_a_*` and `lane_kit_b_*` (looked at: no words, marks, logos, faces or skin).
- The `ShopLight` line in each window is as bright as before but sits lower. `LaneLight.BAYS` is untouched. The windows' lamps have a Neon `flame` and a glass `chimney`: 16 windows and 3 kinds of passage, so `Flames` will find more flames. Please check they do not glare.
- `customer__monocle`, `customer__glasses` and `customer__hat_mortar_tassel` have inward-facing parts. Yours, so I left them.

## Sources
- Poly Haven, CC0: antique_ceramic_vase_01, brass_vase_02, croissant, hamburger_buns, bull_head, spinning_wheel_01, yellow_onion, wicker_basket_02. Looked at and refused: ceramic_vase_01 (barcode), wall_clock (maker's logo), jug_01, carrot_cake.
- Letter outlines from nine typefaces, SIL Open Font Licence 1.1, named in `assets/CREDITS.md`. No font file is in the repo.

## Blunt faults
- The lane is heavier: 4.65 million triangles counted over the whole lane, was 3.77. 4,268 parts. No mesh over 20,000. **Frame rate on an Xbox has never been measured.**
- Meat, boots and hats are modelled, not scans; up close the hams are too smooth.
- Beams and brackets still cross a few signs from some angles. The Hats sign is dark at night.
- Still weak: hanging eggs, mushrooms, overlapping posts, the cauldron's flat green glow, and the wand shop's own green window frame.

## Tests
On the merged branch, good: core_play, away_flames, _surfaces, _lanelight, _lanemirror, _shopfront, _shopbuild, _oneshop, home_boot, demo_boot, globals 0 undefined. Before the merge only, good: _morning, _evening.

---
# Earlier: steps 1 and 2 (live)

**LIVE: 6e27d54** (29 Dec): steps 1 and 2, with `wandshop-live` 17495db (the new light) already merged in and tested together. Take this one, it has everything of the first in it. Pictures `shots/surface2/`. Our own preview, not Roblox. Nothing uploaded, nothing published.

## What is in it
- **The door by the WANTED sign, from Jamie's photo:** forged strap hinges with nails, a brass letter plate and knob, a brass number plate, stained paper with torn edges for the notice, a wooden bench with iron ends. Every `door_shop` in the lane gets the same.
- **Two box lanterns** (`surf_lantern`: iron frame, panes, roof, arm). *Light chat:* the panes are the piece `glass`, the candle flame is the piece `flame` (Neon). The two `kit:light` lines beside them in `Street.luau` are exactly as they were.
- **No plain parts:** one new sheet, `surf_bits`, holds sixteen real materials. Every small prop and every bare cylinder, ball, box and wedge in the lane and in Shop2 to Shop6 now wears one. Still bare on purpose: glass, glow, ink lines, the far hills.
- **The road and pavement:** cobbles with their own height and tilt, rain standing black and shiny in the joints, flagstones and kerbs cut one by one with deep joints. This replaces the slabs, whose seams cut straight through the stones, left a gap beside the gutter where sky showed, and hid the kerb.
- *Light chat, puddles:* 9 pools now, in new places, still named `Water` (y -0.07) and `PuddleBed`. `LaneMirror` finds them, its test passes.
- **The shop rug:** half its knots faced the floor and could not be seen. Mended.
- **`GroundDetail`:** the tufts in the joints are hidden far away too.

- **Step 2, dirt:** every wall in the lane has soot under what overhangs, the tracks of old rain and damp climbing from the ground (in the shapes, no picture), and moss along its foot (`surf_foot_a|b|c`).
- **Step 2, forest road and the three carts:** tyres, nails, brass, cloth, paper, wax and wand boxes in real materials (`T.real(kit, Kit, { props = true })`, one line in `lib/road.luau`; the land is not touched). Crates are no longer orange, the wagon's canvas no longer white.

## Where each new picture came from (all CC0, Poly Haven, copies at github.com/zuujis-cc0; each looked at full size: no words, logos, addresses, faces, skin)
| New or changed file | Source |
|---|---|
| `surf_bits_c, _n, _r, _m` (new) | metal_plate_02, rusty_metal_04, green_metal_rust, leather_white, poly_wool_herringbone, velour_velvet, thatch_roof_angled, rough_plaster_broken; plain patches only of brass_goblets, brass_pan_01, ceramic_vase_04 |
| `town_cobble_c, _n, _r` (changed: wet joints) | cobblestone_floor_04 |

## Tests
Good: core_play, home_boot, away_flames, _surfaces, _lanelight, _lanemirror, _shopfront, _shopbuild, _evening, _morning, globals. Failing, and failing the same way on `wandshop-live` without this: away_oneshop (4). demo_boot is good since the light chat's fix. `Flames` finds the new box lanterns' `flame` and `glass` by name.

## Blunt
- **Never seen in Roblox.** Frame rate not measured. The street is about 3.8 million triangles in all, up from 2.9, before anything far off is hidden. No single mesh is over 20,000.
- **Publishing needs new shapes uploaded** (pack `surf`, more in `town`) and 7 pictures. `node art/build.mjs --packs` runs clean.
- Jamie saw the WANTED paper blank. The words are there in our preview; I cannot check them on his Xbox.

## Next
Jamie's or the light chat's word on how it looks on the Xbox. Known weak spots: hats, clock faces and balloons in the lane; posts beside shop windows overlap other timbers here and there; the other night places (oak, bridge, church and so on) have not had this pass.
