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
## Next three steps
1. First two seconds are too dark; the iron hides the rune while it brands; stage is a little over 90,000 triangles with the melting models.
2. The repeat visit (short show) has a test but nobody has watched it on film.
3. Then the next free job in talk/pm.md.
## Known bugs and debts
- Nothing here has run in Roblox: light, Neon, particles, sounds and frame rate need checking there.
