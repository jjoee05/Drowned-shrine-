# Handover

**What exists:** a complete but plain version of the game loop: title, home, level, night raid, next level, boss, home. Split screen, controllers, saving, four class slots, one puzzle type, one enemy, one stand-in boss and one tower. Every part is a labelled placeholder. An automated playthrough passes.

**What does not exist yet:** finished art, the real classes, nine more puzzles, the real boss, sound, a finished interface, and online play. The Xbox install package builds on GitHub (see `xbox/README.md`). Nothing has been tried on a real Xbox.

**How the team works:** nine jobs, one folder each, and one project manager who owns the shared code and reviews anything that crosses folders. Start with `CLAUDE.md`, then your brief:

| Claude | Brief |
|---|---|
| 1 Graphics engine | `docs/jobs/1-graphics.md` |
| 2 World and levels | `docs/jobs/2-world.md` |
| 3 Characters and animation | `docs/jobs/3-characters.md` |
| 4 Combat, magic and effects | `docs/jobs/4-combat.md` |
| 5 Puzzles | `docs/jobs/5-puzzles.md` |
| 6 Enemies and bosses | `docs/jobs/6-enemies-bosses.md` |
| 7 Base, raids and progression | `docs/jobs/7-base-progression.md` |
| 8 Interface | `docs/jobs/8-interface.md` |
| 9 Sound and music | `docs/jobs/9-sound.md` |

**If you have fewer Claudes:** start 1, 2, 4 and 6 first, then 3, 5 and 7.

## GitHub steps for a builder

Every builder has push access to https://github.com/jjoee05/Drowned-shrine-.

1. If your session has a tool for adding a repository, add this one with **push** access. Clone it and create your branch: `git switch -c job/N-name origin/main` (the exact name is in your brief).
2. Run `node tools/check.mjs` before changing anything. It should print PASS.
3. Work, check, look at the screenshots, commit, and push your branch yourself. Repeat often.
4. Open a pull request titled `Job N: what changed`. Say what is finished, what is not, what could not be tested, and any requests for the PM.
5. Merge it yourself once the check is green and it touches only your folder. The exact commands are in `CLAUDE.md`, rule 3. Anything wider waits for the PM.
6. If a push is refused, try once more after adding the repository with push access. If it still fails, tell your user the exact error straight away.
