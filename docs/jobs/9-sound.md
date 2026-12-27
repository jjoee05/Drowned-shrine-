# Job 9: Sound and music
**Folder:** `web/src/audio/`. **Branch:** `job/9-sound`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve.

Everything is made in code with Web Audio, so there are no files to license. Export `create(game)` from `index.js`; it is already loaded if the folder exists. Listen to events only (see CONTRACTS.md), so other modules need no changes.

1. **Combat first:** swings, hits by weight and material, parry (the best sound in the game), dodge, hurt, downed, revive, and a distinct voice for each class's magic. Vary pitch so nothing repeats exactly.
2. **World:** wind, water, birds by day, insects by night, footsteps by surface, positioned relative to the nearer player.
3. **Music:** calm exploration, combat, raid and boss layers that fade into one another in time. Vael's fight changes with each phase. One shared melody runs through all of it.
4. **Puzzles, interface, building, gates and raid bell:** clear and satisfying.
5. Volumes in `game.save.data.settings` as `master`, `music`, `effects`. Start only after the first button press. Limit to 32 voices, with a limiter on the output.

Make a test page `web/src/audio/listen.html` with a button for every sound. You cannot hear it yourself, so check levels, length and clipping by rendering offline, and say plainly that a person must listen.
