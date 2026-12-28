# Handover: the carving bench — branch wandshop-bench (updated 28 Dec 06:00 UTC)
## Done
- `world/Bench.luau`: the stage, 4x life size at (-7500, 60, 4000). Its header lists every upgrade group, marker, moving group, attribute and formula, and how each CarveSim value shows on the wood.
- Upgrades that join on: Start (horse, stump, candle, knife, half a twig), Bench, Lathe (+ Tools), Rack, LampStand. Nothing is swapped away; the candle and the chisels move to their better place.
- Wood: Square, Round, Rough, Finished, and Live (64 slices, chalk line, bark, knots, cracks) which shows whatever CarveSim does.
- Models: `bench_room`, `bench_top`, `bench_lathe`, `bench_work`, `bench_tools`, `bench_horse`; helpers `bench_lib`.
- `bench_shop.mjs`: the cheap version for the shop floor, `bench_plain_horse/_bench/_lathe/_rack/_lamp`, in studs. Place all five at the same CFrame. About 8,000 triangles together.
- Triangles: 88,224 as built, 20,600 at the start; about 91,500 while Live is showing. Largest mesh piece 3,276. 247 visible parts, 2 lights.
## Checked
- All maps build. Every mover was moved by the header's formulas from the attributes alone and looked at (`moved_by_formula.jpg`), except the wedge on the left and the knife, twig and candle.
- Live wood was driven by the real CarveSim for oak, birch and heartwood (`CARVE="oak,0.55"`).
## Half-done
- Nothing plays yet: no client script drives the bench, and nothing shows or hides the upgrades.
## Next three steps
1. A client view for the CARVE step over the live bench, shaped like `CarveView` (as `ForgeBind` does for BIND).
2. Shavings that peel off the chisel and join the drift; dust, creak and thump sounds.
3. Look at it in a real publish and set light brightness there.
## Known bugs and debts
- **Never run in Roblox.** Light, metal shine, Neon, Glass and shadows are only approximated by the viewer. Frame rate not measured.
- Live is about 1,500 triangles over the 90,000 aim.
- The light sits 1.4 studs beside the lamp's flame (before scaling), so that the lamp does not shade the work.
- Slices show small steps where the radius jumps; the cord's wrap does not turn with the wood.
- Sway, bolts, surge and a cracked wand have a recipe in the header but have not been looked at.
- `slim`, `diet`, `block` and friends in `bench_lib` are copies from `forge_lib`.
## How to look at it
`node art/build.mjs && ../bin/lune run world/build Bench && node tools/render.mjs map Bench --light night --fov 34 --size 1280x720 --shot "cam|-7496.4,84,3934|-7497,78.2,4000"`. Before the lune command: STEP=1..5, STAGE=Square, CARVE="oak,0.55". Do not commit `src/shared/gen/Models.luau`.
