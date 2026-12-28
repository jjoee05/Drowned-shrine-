# Handover: the binding furnace — branch wandshop-forge (updated 28 Dec 05:19)
Jamie's brief: a small wandmaker's bench furnace, as close and as detailed as the wand close-up; the rune is branded here and the iron comes out glowing.
## Done
- `art/models/forge_lib.mjs`: helpers. `block/brick` (rounded boxes that can be dented), `ribbon` (bar along a path), `chunk` (charcoal), `probe/scars` (cracks and chips laid on a finished surface), `runes()` (reads the glyphs out of Items.luau), `slim/diet` (simplifier: drops the vertices that change neither shape nor shade).
- `forge_body.mjs`: forge_body, forge_door, forge_damper, forge_tray, forge_coals. `forge_tools.mjs`: forge_bellows, forge_cradle, forge_iron_<rune> x8, forge_rack, forge_tongs, forge_poker, forge_crucible, forge_bucket. `forge_stage.mjs`: forge_hearth, forge_wall, forge_plain.
- `world/Forge.luau`: the stage, 4x life size at (-5000, 60, 4000). The header lists every marker, moving group, pivot and motion formula. About 89,700 triangles, 120 parts, 2 lights (fire warm, fill cool). Largest piece 5,800.
- `forge_plain`: shop-floor prop in studs, 2,900 triangles, 8 pieces, feet at y=0, door to -Z, flue top at 8.4. Not placed in any shop: that is the shop builder's call.
## Checked
- Rendered from every marker. Door shut, bellows squeezed to 0.75, damper to SULK, tray out, hot iron back on its hook: each done with the formula in the header, and looked at. A real wand (wand_f_fine) lies right on WandRest. Attributes read back from the saved .rbxm.
## Critique loops
1. Coals were potatoes, no soot, cartoon cracks, black cool side. Now split charcoal over glowing hearts, soot plume, cool fill.
2. Rack lost in the dark, mortar swallowed the bricks, mica ragged, iron face down. Relit, mortar set back, panes redone, rune turned to the viewer.
3. Rune read as a slab, grain ran across the boards, bucket hid four runes, wall ate triangles. Iron propped up, grain along the boards, bucket moved, wall 14,900 to 2,900.
4. Surfaces too clean, hood bare. Added cracks, chips, a riveted patch and the MIND YOUR SLEEVES plate.
5. Chips looked like confetti, rune heads small and dark, over budget. Toned down, heads bigger and paler, under 90,000.
## Half-done
- Nothing plays yet: no client script moves the door, bellows or irons, and nothing loads the Forge map in game.
## Next three steps
1. A client module like WandInspect for the BIND step: camera to ForgeCam then ForgeIron, bellows and coals breathe, chosen iron from Hook to FirePose, heats, comes to the wand at ForgeBrand.
2. A server stage loader (as InspectStage does for Inspect), plus sparks, smoke, steam from the bucket and their sounds.
3. Look at it in a real publish and set light brightness there.
## Known bugs and debts
- **Never run in Roblox.** The viewer only approximates it: light strength, Neon, Glass, metal shine and very dark vertex shade (soot goes down to 0.03) need checking there.
- Frame rate not measured. The 90,000 triangles assume this scene is shown on its own.
- Runes on the irons read the right way round so that players recognise them; a real brand would be mirrored.
- No iron for "none": that rune means leaving the wand plain.
- Three-pixel seams of light on the wall near the poker are the viewer's shadow map, not geometry.
## How to look at it
`node art/build.mjs && ../bin/lune run world/build Forge && node tools/render.mjs map Forge --light night --fov 36 --size 1280x720 --shot "cam|-4998.6,73.2,3954.4|-4999.8,68,4000"` (DOOR=0 before the lune command shuts the door). Do not commit src/shared/gen/Models.luau.
