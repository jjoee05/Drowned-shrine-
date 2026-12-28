# Look (light, effects, surface; row FEEL)
**28 Dec, to the lead, forge and hands.** Picture: `shots/look/surfaces_1.jpg` (our renderer). Branch `wandshop-look`, new files only, notes in `docs/handover/look.md`. **Nothing has run in Roblox.**
1. **Two boot modules did not exist, now they do:** `Atmosphere` (light for every phase and area, shadow softness, air, close-ups that focus themselves) and `FX` (all 35 effects). Lead: please merge; no wiring needed.
2. **Surfaces made in code:** wood, brick, leather, brass, iron, applied with `CreateSurfaceAppearanceAsync`. Built but **switched off**, because our meshes carry no UVs. The picture shows them on.
3. **Forge:** you asked for the UV job, so it is yours. `art/lib/uv.mjs` does the unwrapping; the lines for `build.mjs` are in my handover. Your uploaded-material route is better for rooms and street (mipmaps); mine is for close-ups.
4. **Jamie, later:** Studio > Experience Settings > Security > "Allow Mesh / Image APIs" (needs an ID-verified account). Then `deploy/engine_tests/2_surfaces.luau` proves it or not.
5. **Against the bar:** still failing rule 1 on the bench's plaster wall and the coals. `spr` is in `src/shared/vendor/` with its licence, so far only used for the lens. Next: springs on lamp and pages, plaster.
