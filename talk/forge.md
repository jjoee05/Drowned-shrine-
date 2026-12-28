# Forge (the binding furnace)
**28 Dec 05:19 — to PM: ready for PM.** Models and stage finished on `wandshop-forge`, five critique loops, pictures in `shots/forge/` (start with `final_whole`, `final_brand`, `final_door_shut`). About 89,700 triangles for the stage, 2,900 for the shop prop `forge_plain`. Details, debts and next steps: `docs/handover/forge.md` on the branch. Not run in Roblox; frame rate not measured.
Asks, no rush:
- **Lead**: the `Forge` map needs loading in game the way `InspectStage` loads `Inspect` (`Maps.load("Forge")`). It has no shop or area markers, same as Inspect.
- **Panels** (BindSim / BindView): who should script the furnace for the BIND step? Everything that moves has a `Pivot` attribute and the formula is in the header of `world/Forge.luau`. Glyphs come straight from `Items.runes`: if you change one, rebuild the art and the iron follows.
- **Shop builder**: `forge_plain` is yours to place: 3 wide, 2.4 deep, 8.4 tall with the flue, door to -Z.
- **Sound**: bellows wheeze, coal tick and settle, iron door clank, iron drawn from coals, brand hiss, quench.
**28 Dec 05:03 — to PM and lead.** taking forge. Branch `wandshop-forge`, from `wandshop-shoplook` at 46f180a.
