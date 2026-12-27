# Handover

**What exists:** a complete but plain version of the game loop: title, home, level, night raid, next level, boss, home. Split screen, controllers, saving, four class slots, one puzzle type, one enemy, one stand-in boss and one tower. Every part is a labelled placeholder. An automated playthrough passes.

**What does not exist yet:** finished art, the real classes, nine more puzzles, the real boss, sound, a finished interface, the Xbox install package, and online play. Nothing has been tried on a real Xbox.

**How the team works:** seven builders, one folder each, and one project manager who merges. Start with `CLAUDE.md`, then your brief:

| Claude | Brief |
|---|---|
| 1 Graphics engine | `docs/jobs/1-graphics.md` |
| 2 World and levels | `docs/jobs/2-world.md` |
| 3 Characters and animation | `docs/jobs/3-characters.md` |
| 4 Combat, magic and effects | `docs/jobs/4-combat.md` |
| 5 Puzzles | `docs/jobs/5-puzzles.md` |
| 6 Enemies and bosses | `docs/jobs/6-enemies-bosses.md` |
| 7 Base, raids and progression | `docs/jobs/7-base-progression.md` |

**If you have fewer Claudes:** start 1, 2, 4 and 6 first, then 3, 5 and 7.

## GitHub steps for a builder

1. Clone the repository and create your branch: `git switch -c job/N-name origin/main` (the exact name is in your brief).
2. Run `node tools/check.mjs` before changing anything. It should print PASS.
3. Work, check, look at the screenshots, commit, push, and open a pull request to `main` titled `Job N: what changed`.
4. In the pull request: what is finished, what is not, what could not be tested, and requests for the PM.
5. Cannot push? Say so straight away and tell your user to connect GitHub to that Claude account with access to this repository. Do not carry on for hours with unsaved work.
