# Job 5: Puzzles
**Folder:** `web/src/puzzles/`. **Branch:** `job/5-puzzles`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve: see "The standard" there.

Ten puzzles that share nothing but quality. One file each in `types/`, registered in `types`.

1. Build all ten from DESIGN.md with these names: `bells moons loom clock shadow water glyphs unwatched rootwire duet`.
2. **Start with three:** `shadow`, `unwatched`, `bells`. Make them excellent, open a pull request, then continue.
3. Each has three stages: teach it without words, test it, then twist it. Aim for 4 to 8 minutes for two smart players on their first try.
4. **Both players are busy at all times.** If one can solve it while the other waits, redesign it.
5. Randomise the solution on each visit from a seed, and prove that every seed can be solved: write a solver for each and run at least 200 seeds in a script in your folder.
6. Failing is cheap: reset the stage, not the puzzle. No instant deaths. Hints come in three steps after 3 minutes without progress.
7. Every interaction responds with light, movement and an event for sound. The solve moment should be a small spectacle.
8. Any class pair must be able to finish. Class magic can offer a clever extra route but never be required.

Provide `solve(run, put)` for each. Traps: stay inside a 14 m radius, never trap a player, work at any `yaw`, and clean up in `dispose()`. Things players walk on need a request to the PM for moving platforms: until then expose `game.puzzles.floorAt(x, z)` returning a height or null.
