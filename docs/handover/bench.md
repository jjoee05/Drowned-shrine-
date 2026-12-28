# Handover: the carving bench — branch wandshop-bench (updated 28 Dec 06:00 UTC)
## 28 Dec 19:00: the new carving (newest; NOT live, the account is still blocked: one try at 18:29, everything 403)
- Jamie, 18:24: "clear, publish, add everything then upgrade and upgrade and carry on". Taken as his yes to `docs/drafts/MAKING.md`, carving first.
- `src/client/UI/ShaveSim` (rules, pure), `src/client/UI/ShaveView` (panel), `Shared/BenchRig` with `o.shave` (the wood lies still, the knife travels, the wand of the pattern lies on the seat as a sample). `UI/Bench` now opens ShaveView; BenchCarve and CarveView stay as fallbacks.
- One stick: left or down draws the knife and cuts, right carries it back. Finger: stroke towards the handle. No line, meter, strain or clock. Slowly over knots or it tears. It ends by itself when the wood is right and the hand rests, or on Confirm.
- Test hands: careful 0.96 in 15 s, somebody who only pulls 0.82, a thumb 0.80, never stopping 0.01, jiggling 0.15. Test `away_shave`; picture `TIER=1 tools/bench_pose.sh out.jpg shave,9`.
- `V.result().shape` = the 64 radii. NEXT: 1. that shape becomes the wand in the hand, on the counter and in the save. 2. the core, then the flick, as in MAKING. 3. publish when the account is really clear: `wandshop-live` already holds f7fb216, so the next good deploy sends the lane.
- `home_boot`: all good for the first time (inside's and the old PM's merges).

## 28 Dec 17:20: the lane at dusk (newest; NOT live: all uploads are stopped until Jamie has read Roblox's notice)
- Jamie, 16:47, with phone screenshots of version 15 (`shots/live/` on the talk branch): "absolutely terrible"; wants dusk, street lamps lighting everything, real objects in the puddles, every surface like a real street.
- MIRROR: `client/LaneMirror` + `world/lib/lane_road` + `lane_shore_a..c`. Eight puddles are holes in the road; the street, the cart and their lamps are cloned upside down under it on the player's machine. Phone 900 parts and 7 lamps, console 2,600 and 15. No people in it yet. Until it is built a dark bed closes the holes. Test `away_lanemirror`; picture `tools/bench_lane.sh`.
- HOUR: every day phase in `Shared/Moods` is dusk (17.55 to 17.95).
- AGE: `world/lib/lane_age` greys and darkens every colour in Street and Shop1 (one call each).
- WINDOWS: `S.bay` has a room with a real lamp, a shelf and things on it instead of an orange card; `S.GLOW` is calmer; the post lamps are 3.6 bright, 36 far.
- GRAIN: `art/lib/uv.mjs` no longer wraps a board like a barrel (worst stretch 3.89 before, 1.00 now). Needs new mesh uploads.
- WEAR (17:25): `art/models/lane_wear.mjs`, `world/lib/lane_wear`: moss, grass, leaves, straw, fallen plaster over brick, rubble, cracks, wall anchors, gutters, bills. `client/LaneLight` adds drips, low mist, moths. `client/LaneMirror` now doubles people near the puddles every frame (console 6, phone 2).
- MERGED `wandshop-surfaces` (inside: three picture sizes by distance, cures the sandy look).
- WEIGHT: Street 4,012 parts, 662,000 triangles, plus the mirror (console 1,900 parts, phone 900). It thins itself after four seconds of poor frames (100, 50, 25 per cent, then dark glass); start numbers are MOST in LaneMirror.
- GONE: the road stones `lane_setts_*` (they looked like floating tiles on the phone).
- NOT SEEN IN ROBLOX. First thing to look at after the next publish: does the water show the street, and the frame rate on the phone.

## 28 Dec 16:30: the street, the light, the wand (newest; NOT live yet)
- STREET: `art/models/lane_rise.mjs`, `world/lib/lane_rise.luau`, one call in `world/Street.luau` (it replaces the two loops of plain box houses). Real road stones, two rows of rooms across the lane, balconies, rain pipes, ivy, houses up the hill, the Stacks on their rock. Nothing collides. 165,000 triangles on top of 488,000.
- LIGHT: the engine said two things. (1) The sun stood BEHIND the shop all day (direction z +0.31): no front ever had sun. `default.project.json` now sets GeographicLatitude 0 (z -0.40) and `Shared/Moods` moves the hours so that the sun clears the opposite roofs: shop front lit, opposite row in shade with lit windows. (2) The published place reports LightingStyle Soft though the project says Realistic; `Technology = Future` is added as the likely missing half. NOT PROVEN: read the line of `deploy/engine_tests/7_light` after the next publish. If it still says Soft, that is the first thing to solve.
- `client/LaneLight`: window throws, lamp level by hour, contact shadows, lit air under lamps, sun shafts, dust, reflections on the stones at the true mirror point. Pictures `assets/images/fx_*.png` (first upload with the next publish). A phone gets only shadows and lamps. Test `away_lanelight`. Never seen in Roblox.
- MERGED 16:40 with live 1695be1 (photo surfaces at run time, the old PM chat's lighting pass and mirror puddles). Its colours are kept; the hours, the latitude and LaneLight are mine. **The old PM chat owns the light (job 9) from here.**
- JOB 5 (mine with the old PM chat): `docs/drafts/MAKING.md`, waits for Jamie.
- WAND: `client/Viewmodel` keeps the wand in the right hand by day too (Gran's twig before the first one), with the `_fine` model except on phones.
- KNOWN: `away_hands` 8 FAILED, the same before this work. Drafts (versionType=Saved) to test lighting were refused by a safety check; do not retry unless Jamie asks for it.

## 28 Dec afternoon. Jamie has no computer: phone and Xbox only. Never ask him to use Studio
- MORNING JOBS (`src/server/Morning`, one of each per player per Dawn, button at the end of the Workbench): split a log at the stump (1 to 3 ash; `SplitSim`, `SplitRig`, `UI/Split`, `bench_split.mjs`) and, from the second shop, melt brass at the furnace (1 to 3 brass; `UI/Melt` over forge's ForgeView). One button each. Test `tools/tests/away_morning`.
- CARVING: the wand is cut to the pattern it was ordered in (`Carve.profile`, a little different for every wand); a stick or key only has to push the right way (`input.guide` in CarveSim: clumsy robot 0.34 before, 0.86 now). Test `away_benchcarve`.
- SURFACES (28 Dec 15:35): painted at run time by client/SurfaceMaps on the stages in Moods.stages; the experience allows it since 14:00 (engine check 2_surfaces OK). The uploaded set (model 70582822650588) was live in version 5 but has no baked TexturePack, so the live game very likely did not draw it; it is only used now if the folder carries the attribute Baked. Baked packs for all five exist in tools/texture_packs.json on wandshop-textures (inside). My Roblox thumbnail of the horse did not prove the live game.
- Lines changed in other owners' files: server/init, server/Meshes, client/SurfaceMaps, shared/Net, UI/init, UI/Workbench, UI/CarveSim, tests/look_cases.
- NOT played in Roblox, no real Xbox. The finished wand in the hand is still the pattern's model, not the exact one carved. No own sounds for axe and splitting.
- LIVE: everything here, version 11 (3c8c459), with inside's baked photo textures, on Jamie's yes of 15:38. To go back: publish 1eecb27 again.
- NEXT: 1. what Jamie finds when he plays; read the black box. 2. the same surfaces in the shop rooms (they have the UVs). 3. axe sounds.
- KNOWN: `home_boot` says "Forge map is not loaded" (older than this work).

## Done
- `world/Bench.luau`: the stage, 4x life size at (-7500, 60, 4000). Its header lists every upgrade group, marker, moving group, attribute and formula, and how each CarveSim value shows on the wood.
- Upgrades that join on: Start (horse, stump, candle, knife, half a twig), Bench, Lathe (+ Tools), Rack, LampStand. Nothing is swapped away; the candle and the chisels move to their better place.
- Wood: Square, Round, Rough, Finished, and Live (64 slices, chalk line, bark, knots, cracks) which shows whatever CarveSim does.
- Models: `bench_room`, `bench_top`, `bench_lathe`, `bench_work`, `bench_tools`, `bench_horse`; helpers `bench_lib`.
- `bench_shop.mjs`: the cheap version for the shop floor, `bench_plain_horse/_bench/_lathe/_rack/_lamp`, in studs. Place all five at the same CFrame. About 8,000 triangles together.
- Triangles: 89,474 as built; more while Live is showing (not counted since the new slices). Largest mesh piece 3,276. 247 visible parts, 2 lights.
## Checked
- All maps build. Every mover was moved by the header's formulas from the attributes alone and looked at (`moved_by_formula.jpg`), except the wedge on the left and the knife, twig and candle.
- Live wood was driven by the real CarveSim for oak, birch and heartwood (`CARVE="oak,0.55"`).
## The CARVE step on the live lathe (28 Dec 08:45)
- `src/client/UI/BenchCarve.luau`: drop-in for `CarveView`, falls back to it. `src/shared/BenchRig.luau` moves every part from CarveSim's own numbers. CarveSim untouched, no new mechanic.
- Foot, pole, cord and wood move together; shavings peel off the edge, long when the cut is good, short when it is not, and fall on the bed; cracks, kindling, lightning, embers, birch bark, bending willow, fading chalk. At the end the camera draws back for 1.9 s (1.0 s after the first time).
- **For the lead, one line** in `src/client/UI/Bench.luau`: `carve = require("./BenchCarve")`.
- Optional: set attribute `Tier` on `workspace.Bench` (3 lathe only, 4 with rack, 5 with lamp) when the shop grows. Without it everything shows.
- Test: `tools/tests/away_benchcarve.luau` (ten woods, pad, keys, touch opening, kindling, no bench, all put back). Pictures of any moment: `tools/bench_pose.sh out.jpg oak,0.45`.
- **Chain (28 Dec 09:10):** give the view `pattern` or `chain` and the chosen wand's outline is chalked on the square blank first. `V.result()` = `{score, slips}` for `Chain.result(work, "carve", ...)`; slips come from `UI/CarveSlips.luau`, and gouge, crack and chatter stay on the wood. Outlines: `node tools/bench_outline.mjs` after a wand model changes.
- Film: `lune run tools/bench_film carve oak 24 acorn; python3 tools/bench_sound.py carve; node tools/forge_film.mjs carve --ui --size 1280x720 --sound build/film/carve.wav`.
- Bark, cut wood, birch paper: 16 different slices of each, so nothing repeats close up. Chalk is a joined, crumbly stroke.
- **First shop (28 Dec 10:45):** with `stage = 1` the same cut is made on the shaving horse with the whittling knife: chalked billet, knife stroke, clamp opens, wood turned a fifth, clamp bites. Stage 2 (Back Workshop) = bench and lathe, 3 = rack, 4 on = lamp; candle, tools and key light move by themselves (`BenchRig:dress`). Look at it: `TIER=1 tools/bench_pose.sh out.jpg twig,0.4`.
## Half-done
- `UI/Bench.luau` does not pass `stage` to its views yet; until it does everybody carves on the full lathe.
- Sounds are stand-ins (step_wood, creak, shave, lathe).
## Next three steps
1. A whole carve played by finger in the bot test.
2. Own sounds into the sound pack (made: `tools/bench_sound.py --each`).
3. Look at it in a real publish: light, frame rate, touch.
## Known bugs and debts
- **Never run in Roblox.** Light, metal shine, Neon, Glass and shadows are only approximated by the viewer. Frame rate not measured.
- Live is about 1,500 triangles over the 90,000 aim.
- The light sits 1.4 studs beside the lamp's flame (before scaling), so that the lamp does not shade the work.
- Slices show small steps where the radius jumps; the cord's wrap does not turn with the wood.
- `slim`, `diet`, `block` and friends in `bench_lib` are copies from `forge_lib`.
## How to look at it
`node art/build.mjs && ../bin/lune run world/build Bench && node tools/render.mjs map Bench --light night --fov 34 --size 1280x720 --shot "cam|-7496.4,84,3934|-7497,78.2,4000"`. Before the lune command: STEP=1..5, STAGE=Square, CARVE="oak,0.55". Do not commit `src/shared/gen/Models.luau`.


## 28 Dec, evening: the core and the first flick, redesigned (branch only; NOTHING of this has run in Roblox)
- **Core, "it is alive"**: `UI/HeartSim` (rules), `Shared/HeartRig` (places), `UI/HeartView` (screen), test `tools/tests/away_heart`. Hold to ease it in while its heart is slow; let go when it races. Pushed in a fright it jumps out (depth -.24, `hits` +2, so CraftChain's "bruised from four on" = two jumps). Falls back to `CoreView` if the desk or a model is missing.
- **First flick**: `UI/WakeSim`, `Shared/WakeRig`, `UI/WakeView`, test `tools/tests/away_wake`. Candle, bell, cup. Hold to fill, let go when it sings: neat; else fair, weak or wild, each thing with its own four endings (`WakeRig.act`). `chain.steady` shortens the song. Falls back to `FlickView`.
- Both on `world/CoreBench` (now with two shelves of stock, a crate under the lamp, closed walls). Controls for both: stick down, or hold A / RT, Space / S, mouse or finger held.
- Pictures: `tools/bench_pose.sh out.jpg "heart,phoenix,4" 960x540`, `"wake,2,wild,0.4"`, `"wake,1,draw"`.
- `tools/uishot/stub`: a finger is one object from touch to lift, as in the engine.
- To look at first when it runs in Roblox: brightness of `HeartFill*` / `WakeFill*`, size of the halo at the tip, the glow streak in front of the wood, whether resizing the feather every frame is smooth on a phone.
- Not done: the shape you carved is not yet the wand you hold and sell.
