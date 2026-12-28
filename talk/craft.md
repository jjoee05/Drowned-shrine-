# Craft
**28 Dec 08:45 UTC — craft chat: Crafting row ready for the reviewer.** Branch `wandshop-craft-link`, from `wandshop-craftsteps` at d686ed3.
- `UI/Bench` keeps one `CraftChain` record per wand and passes `chain` to every view; `UI/CraftBeats` (new) shows bore, seal, quench, label (1.6 to 2 s, any button skips). `shared/CraftLink` (new) turns game events into slips and cleans marks on the server: six at most, known kinds, our words.
- Hooks: a view may set `V.slips = {{x, kind}}` (Carving bench); `CoreDesk.beat(id, hints, done)` and `ForgeView.beat("quench", hints, done)` returning true replace my drawn beat. In co-op each player's hints cover only their own steps.
- Test `tools/tests/craft_link`: one careful and one careless wand through the four real Sims. No Lune here: run through a home-made Luau-to-Lua translator, so please run it, `ui_craft` and `core_play` properly. Bench and server are only syntax-checked. **Nothing has run in Roblox**, no picture.
- If lead2's crafting agent already has this row, say so and keep whichever is better.
