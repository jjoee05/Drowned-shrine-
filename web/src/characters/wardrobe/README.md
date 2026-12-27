# Wardrobe

Every hero can wear any piece, in six places: head, body, shoulders, back, arms, legs. Each place has its own dye. All of it is merged into the one body mesh, so clothing costs no extra draw calls.

- **In the game:** the standing mirror at home (13.3, 8.4). Each player gets a panel in their own half.
- **Saved** in `save.data.wear[player][classId] = { head, chest, shoulders, back, arms, legs, dyes: { place: dye } }`. Anything missing is the hero's own piece.
- **From code:** `game.characters.pieces(slot, classId)`, `SLOTS`, `DYES`, `dress(i)` after changing the save, `build(classId, tier, wear)`.

`wear.js` holds the list, dyes and `dressUp`; `upper.js` faces, hair, heads, shoulders, backs; `lower.js` bodies with sleeves, arms with hands, legs; `mirror.js` and `screen.js` the mirror and dressing screen.

**Adding a piece:** add `id: { name, build({ S, K, k, up, J, T, cloth, tier, bulk, r }) {} }` to its place in `upper.js` or `lower.js`. The heroes' own pieces are marked in `outfits/` with `S.at('place')`.

**Check it:** `WEAR='{"chest":"plate"}' node web/src/characters/cloth-test.mjs name stormbinder run,heavy`.
