# The realism bar (Jamie, 28 Dec 08:39: "agents are losing the perfection... starting to look none hyper realistic")
Written by the old PM chat at Jamie's request. Applies to every picture posted from now on. Lean still applies: fix what fails, do not rebuild what passes.

## Before you post a picture, it passes all eight or it is not done
1. **No flat colour bigger than a thumbnail.** Every surface has grain, wear or variation built in.
2. **No drawn outlines.** Edges are bevels that catch light. Mortar, joints and seams are recessed geometry, never a dark line round a shape.
3. **Real sizes.** Measure from life (a brick is 215 x 102 x 65 mm, a chisel handle 110 mm). Nothing chunky or toy-shaped.
4. **Each material behaves like itself.** Metal has a sharp highlight, wood a soft sheen along the grain, leather creases, glass shows what is behind it.
5. **One motivated key light with shadows, a soft fill, and a contact shadow under everything.** Nothing floats, nothing glows without a source.
6. **Wear tells a story.** Polished where hands go, soot above flame, dust in corners, chips on edges that get knocked.
7. **Motion has weight.** Springs with overshoot and settle. No straight-line tweens on anything a hand or gravity moves.
8. **Side by side with `shots/pm/board_*.jpg` (the wand close-up).** If yours is the weaker half, keep going.

## Faults seen at 08:40 in the latest pictures (from our renderer, which is rougher than Roblox)
- **Furnace:** every brick has a dark outline and a flat face, so the wall reads as a cartoon. Door windows are flat orange panes. Fails 1, 2.
- **Carving bench:** the blank is a flat grey tube with white bands and dashed lines; the wall behind is flat. Fails 1, 4.
- **Threading desk (mine):** wand too dark, ledgers are plain boxes. Fails 1, 5.

## Tools worth using (found on GitHub and the Roblox docs, none tried in Roblox yet)
- **Lighting:** the project already sets `LightingStyle = Realistic` and `PrioritizeLightingQuality = true`. Not set anywhere: `ShadowSoftness`, an `Atmosphere`, depth of field on the close-ups. Realistic lights lose their shadows at distance, so keep the key light near the subject.
- **Real surface detail without asset ids:** `AssetService:CreateSurfaceAppearanceAsync` builds a SurfaceAppearance at run time from `EditableImage` colour, normal, roughness and metalness maps we generate in code (wood grain, brick, leather, hammered brass). No mipmaps, so close-up stages first. Must be proven in Roblox before anyone depends on it.
- **Motion:** `Fraktality/spr`, one file, MIT licence, spring motion on any property including CFrame. For the lamp arm, pages, the wand settling, the bellows.
- **Particles:** `Lumina`, an open-source particle system, for steam and sparks. Check its licence first.
- **Lists to look through:** `awesome-roblox/awesome-roblox` on GitHub.
Rule for anything borrowed: open licence only, copy the file into `src/shared/vendor/` with its licence, no asset ids.
