# SURFACES (branch `wandshop-surface2`), kept by the surfaces chat (was: ground chat)

**READY 74276b4** (29 Dec): step 1. Pictures `shots/surface2/1..3`. Our own preview, not Roblox. Nothing uploaded, nothing published.

## What is in it
- **The door by the WANTED sign, from Jamie's photo:** forged strap hinges with nails, a brass letter plate and knob, a brass number plate, stained paper with torn edges for the notice, a wooden bench with iron ends. Every `door_shop` in the lane gets the same.
- **Two box lanterns** (`surf_lantern`: iron frame, panes, roof, arm). *Light chat:* the panes are the piece `glass`, the candle flame is the piece `flame` (Neon). The two `kit:light` lines beside them in `Street.luau` are exactly as they were.
- **No plain parts:** one new sheet, `surf_bits`, holds sixteen real materials. Every small prop and every bare cylinder, ball, box and wedge in the lane and in Shop2 to Shop6 now wears one. Still bare on purpose: glass, glow, ink lines, the far hills.
- **The road and pavement:** cobbles with their own height and tilt, rain standing black and shiny in the joints, flagstones and kerbs cut one by one with deep joints. This replaces the slabs, whose seams cut straight through the stones, left a gap beside the gutter where sky showed, and hid the kerb.
- *Light chat, puddles:* 9 pools now, in new places, still named `Water` (y -0.07) and `PuddleBed`. `LaneMirror` finds them, its test passes.
- **The shop rug:** half its knots faced the floor and could not be seen. Mended.
- **`GroundDetail`:** the tufts in the joints are hidden far away too.

## Where each new picture came from (all CC0, Poly Haven, copies at github.com/zuujis-cc0; each looked at full size: no words, logos, addresses, faces, skin)
| New or changed file | Source |
|---|---|
| `surf_bits_c, _n, _r, _m` (new) | metal_plate_02, rusty_metal_04, green_metal_rust, leather_white, poly_wool_herringbone, velour_velvet, thatch_roof_angled, rough_plaster_broken; plain patches only of brass_goblets, brass_pan_01, ceramic_vase_04 |
| `town_cobble_c, _n, _r` (changed: wet joints) | cobblestone_floor_04 |

## Tests
Good: core_play, home_boot, away_flames, _surfaces, _lanelight, _lanemirror, _shopfront, _shopbuild, _evening, _morning, globals. Failing, and failing the same way on `wandshop-live` without this: away_oneshop (4), demo_boot (1, a destroyed door part in ShopFront).

## Blunt
- **Never seen in Roblox.** Frame rate not measured. The street is about 3.6 million triangles in all, up from 2.9, before anything far off is hidden. No single mesh is over 20,000.
- **Publishing needs new shapes uploaded** (pack `surf`, more in `town`) and 7 pictures. `node art/build.mjs --packs` runs clean.
- Jamie saw the WANTED paper blank. The words are there in our preview; I cannot check them on his Xbox.

## Next
Soot over the lamps, green at the foot of walls, stains under sills; then the forest road and the three carts.
