# Job 8: Interface
**Folder:** `web/src/ui/`. **Branch:** `job/8-interface`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve.

The interface connects every other job, so read `docs/STORY.md` first.

1. **Title:** the live world behind it with a slow camera, title lettering made for this game, and a menu: Continue, New journey, Settings, Controls. Everything works with a controller.
2. **Class select:** both players choose at once, seeing the real character model, its magic and its two paths. No duplicates.
3. **In play, per half of the screen:** health, mana, stamina, ultimate (`player.ult / maxUlt`), spell icons with cooldown or cost, riposte ready, partner's state and an arrow to them, controller button pictures.
4. **Shared:** boss bar with phase marks, level name, objectives (seals lit out of total), raid wave and Heart health, warnings for attacks from off screen, pair-combo names.
5. **Screens:** radial build menu (data from `game.base`), upgrade tree (`game.combat.UPGRADES`), pause, settings (volume, camera speed, invert, shake, text size, quality), results after each level and raid.
6. **First-time prompts** that teach one thing at a time, then disappear.

Rules: text at least 26 px on a 1080p screen, inside a 5% safe margin, never across the split line unless it belongs to both players. DOM and CSS or canvas, but no layout work per frame. Drawn icons, no emoji. Keep `say(text, seconds)`, and keep `tools/check.mjs` passing. Tell players what to do in five words.
