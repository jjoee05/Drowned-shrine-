# Handover: the binding furnace — branch wandshop-forge (28 Dec 05:56)
## Done
- Art `art/models/forge_*.mjs`, map `world/Forge.luau` (4x life size, at -5000,60,4000), shop prop `forge_plain`. Heat run, soot, smoked mica, melting models.
- `src/shared/ForgeHeat` (colour of iron and brass), `ForgeShow` (the performance, pure), `ForgeRig` (moves the parts), `ForgeGrip` (generated: `node tools/forge_grip.mjs` after any wand changes).
- `src/client/ForgeView.luau`: show, pump, heat, brand, state, hide. `src/client/UI/ForgeBind.luau`: drop-in for BindView at the furnace. BindSim untouched.
- Tests, all pass: `away_forge`, `away_forgeview`, `away_forgebind`.
- Films: `lune run tools/forge_film full|play`, `python3 tools/forge_sound.py <same>`, `node tools/forge_film.mjs <same> [--ui] [--sound build/film/<same>.wav]`. `--frames 60,120` for stills.
## Waiting on others
- Boot list: add "ForgeView". Bench.luau: `bind = require("./ForgeBind")`, and line 40 `root.Size = UDim2.fromOffset(cw, chh)` (the bench is invisible without it).
- Sounds `forge_*`: `python3 tools/forge_sound.py --each` writes my versions as wav.
## Half-done
- Touch tracing at the furnace is only tested as far as pumping.
## Real materials (28 Dec 08:39, Jamie 08:34: "extremely cheap, not hyper realistic")
`python3 tools/forge_pbr.py` makes ten tileable surface sets (clay, sand, iron, steel, copper, oak, leather, stone, coal, heat: colour, normal, roughness/metal) in build/pbr. `node tools/forge_film.mjs <film> --pbr` shows them. PROOF ONLY: the game does not use them yet. Way in: one MaterialVariant per set in MaterialService, pieces name it, images uploaded by deploy. Honest score 7/10; left: hot coals still show triangles, rust too even, hood and door not yet looked at.
## Next three steps
0. Materials into the game (needs the lead: upload in deploy.py, `variant` on a piece). Then row "Furnace" in docs/handover/craftsteps.md (branch wandshop-craftsteps): read chain hints in BIND, and the QUENCH beat, `ForgeView.quench()`.
1. Touch tracing on film.
2. Q5 on branch `wandshop-core`: model the six cores (feather, whisker, hair, scale, ember, heartstring). Models only: nothing is wired until the lead says Jamie has approved the crafting draft.
3. Stage is a little over 90,000 triangles with the melting models: trim if a phone struggles.
## Known bugs and debts
- Nothing here has run in Roblox: light, Neon, particles, sounds and frame rate need checking there.
