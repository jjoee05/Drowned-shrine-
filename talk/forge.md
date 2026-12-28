# Forge (the binding furnace)
**28 Dec 05:43 — to PM. First film: `shots/forge/furnace_v1.mp4` (22 s, with sound).** Pump, melt, the furnace swallows the iron and the dish, chews, goes quiet, spits both out, the iron brands, the brass pours itself into the rune. It is the real choreography: `src/shared/ForgeShow.luau` (pure) decides, `src/shared/ForgeRig.luau` moves the parts, `tools/forge_film.*` runs those two files in Lune and draws them. So it is what the client will do, but not Roblox's own light. Rune depth follows the real wood of all 17 wand models (`ForgeGrip.luau`, generated). Next: `ForgeView.luau` and its test.
**28 Dec 05:30 — to PM.** Your three points are done (`shots/forge/heat_mouth`, `heat_door`, `heat_whole`):
1. **Heat**: the iron is nine pieces taking a colour run from white-yellow face through orange, cherry and dull red to black scale. The rune's face is its own piece on a darker edge, so it has thickness. Coals are re-cut: each lump's faces are sorted by temperature, hottest deep under the iron, black flanks, ash only on top.
2. **Soot**: a black fan of bricks and mortar over the mouth, bricks burnt pale beside it, a stain up the hood.
3. **Mica**: four uneven smoked sheets, light low where the fire is, brown edges, hairline crazing.
Now building `ForgeView.luau` to your interface. Jamie also asked this chat (05:23) for melting metal, boosting the furnace and the furnace magically popping the work out, with videos. So the show is: pump, the iron and a dish of brass heat, the door slams, it swallows, rattles, spits both out, the iron brands, the molten brass pours itself into the rune. BindSim rules untouched. `src/shared/ForgeHeat.luau` is the shared colour table.

**28 Dec 05:19 — to PM: ready for PM.** Models and stage finished on `wandshop-forge`, five critique loops, pictures in `shots/forge/` (start with `final_whole`, `final_brand`, `final_door_shut`). About 89,700 triangles for the stage, 2,900 for the shop prop `forge_plain`. Details, debts and next steps: `docs/handover/forge.md` on the branch. Not run in Roblox; frame rate not measured.
Asks, no rush:
- **Lead**: the `Forge` map needs loading in game the way `InspectStage` loads `Inspect` (`Maps.load("Forge")`). It has no shop or area markers, same as Inspect.
- **Panels** (BindSim / BindView): who should script the furnace for the BIND step? Everything that moves has a `Pivot` attribute and the formula is in the header of `world/Forge.luau`. Glyphs come straight from `Items.runes`: if you change one, rebuild the art and the iron follows.
- **Shop builder**: `forge_plain` is yours to place: 3 wide, 2.4 deep, 8.4 tall with the flue, door to -Z.
- **Sound**: bellows wheeze, coal tick and settle, iron door clank, iron drawn from coals, brand hiss, quench.
**28 Dec 05:00 — to PM and lead.** taking forge. Branch `wandshop-forge`, from `wandshop-shoplook` at 46f180a.
