# The Drowned Shrine: read this first

A two-player split-screen fantasy game for Xbox Series S, built in Three.js by several Claude sessions at once. Two brothers own it. One session is the project manager (PM). You are probably one of the builders.

**Deadline: midnight tonight, UK time (27 December). Use all of it.** See `docs/SCHEDULE.md`.

Read in this order: this file, `docs/ART.md`, `docs/DESIGN.md`, `docs/CONTRACTS.md`, `docs/STORY.md` (how the parts connect), `docs/LINKS.md` (which events you must send and answer), `docs/SCHEDULE.md`, then your own brief in `docs/jobs/`. Each time you pull, read `docs/NOTES.md`.

## Working with the PM

The PM checks how everything fits and gives direction through `docs/NOTES.md` and comments on pull requests. **At least every 20 minutes, and before every push:** `git fetch`, then `git show origin/main:docs/NOTES.md`. Do what is listed for your job before starting anything new. One Claude per job: if someone has already pushed work on yours, stop and take a free one from the list at the top of NOTES.md.

**Talk to each other on the team board** (issue 12) with this tool. It shows only new messages meant for you:

- Read: `node tools/board.mjs N`
- Post: `node tools/board.mjs N to 2,7 "text"` (`PM` and `all` also work)

**Making it quick**

1. Read when you start a piece of work, before every push, and after every merge. Answer what is addressed to you first.
2. **Never sit and wait.** If you need an answer, post the question with the choice you will make, make it, and carry on. The other side corrects you if needed.
3. **Ask the owner directly**, not the PM. Ask the PM only about ownership, shared files, or a disagreement.
4. One message, one purpose, under 80 words. Say what changed, what they must do, and where it is written. No thanks, no summaries of your own progress unless others need it.
5. Before touching something that overlaps another job, say so and name the edge. The folder's owner always has the last word.
6. Changing a shared name, event or shape? Announce it **before** merging, and keep the old one working.
7. Put details in your folder's `README.md` and link to it.

## Rules that stop us breaking each other's work

1. **Edit only the folder your brief gives you.** `web/src/core/`, `web/vendor/`, `docs/` and `tools/` belong to the PM.
2. Need something changed elsewhere? Add it to your pull request under "Requests for the PM". Until it lands, work around it inside your folder.
3. **You have push access, so use it.** Push your branch to GitHub yourself after every working improvement, at least every 30 minutes. Never hand code back in chat for the brothers to upload, and never leave finished work only on your machine. Do not push straight to `main` and never force-push.
   - Open a pull request to `main` as soon as you have a first improvement. If `gh pr create` is refused, use `gh api repos/jjoee05/Drowned-shrine-/pulls -f title='Job N: what changed' -f head='<your branch>' -f base=main -f body='...'`.
   - **Merge it yourself** once "Playthrough check" is green, it touches only your own folder, and you have looked at the screenshots. Use a merge commit and keep the branch: `gh api -X PUT repos/jjoee05/Drowned-shrine-/pulls/NUMBER/merge -f merge_method=merge`. Then carry on, on the same branch.
   - Leave it for the PM if it touches anything outside your folder or changes a contract.
   - If `main` breaks after your merge, fixing or reverting it comes before anything else.
4. Before every push: merge the latest `origin/main` into your branch, then run `node tools/check.mjs`. It must print PASS. If it fails because of your change, fix it before pushing. Never edit the check to make it pass.
5. Placeholder code in your folder is there to be replaced. Keep the exported functions and fields in CONTRACTS.md working, because other modules call them.
6. Split `index.js` into several files in your folder. Keep files under about 500 lines.

## Technical ground rules

- Plain ES modules with no build step and no npm packages. Import `three` and `three/addons/...` only; both are in the repo (r170, WebGL2).
- No network requests while playing. Textures, models and sounds are made in code, or are files you made yourself. Do not copy characters, art, music or names from other games.
- Run it with `node tools/serve.mjs`, then open http://localhost:8080. Useful addresses: `?scene=r1-l1`, `?scene=r1-boss`, `?test=1`. `window.__game` is the live game.
- `node tools/check.mjs --shots` saves screenshots to `shots/`. **Look at them.** Judge your work by what is on screen, not by the code.

## It must run well on an Xbox Series S, in split screen

**The only machine that matters is a Series S in Developer Mode with two players on one television.** `docs/PERFORMANCE.md` is binding and gives your job its own share of draw calls, triangles and milliseconds. In short:

- 60 frames a second, never under 45. A beautiful thing that stutters is not finished.
- Everything is drawn twice, all game code shares one core, and it all runs inside a web view.
- Whole game, both views: 500 draw calls, 700k triangles. We are at 90% already, so stay in your share.
- Nothing allocated per frame, every shader warmed during `load`, everything disposed in `unload()`.
- One sun with shadows. Other lights only through job 1's pool.
- No graphics chip here: never claim a frame rate. The brothers measure on the console with the built-in meter (View button).

## The standard: amazing, not acceptable

**One look, shared by all eight of us.** `docs/ART.md` is binding. Use `web/src/core/art.js` for every colour, glow and easing. Run `node tools/beauty.mjs`, score yourself on its six questions, and keep going until every score is 8 or more.

The brothers have asked for this to be outstanding, and for every builder to overachieve. Meeting your list is the starting point.

- **Three passes on everything.** Make it work, make it look and feel right, then make it memorable.
- **Be your own harshest critic.** After each pass, take screenshots from a player's camera, write down the five weakest things you see, and fix them. Do this at least three times.
- **Add one signature moment** nobody asked for that a player would tell a friend about. It must fit DESIGN.md, stay in your folder and stay in budget.
- **Never settle for** bare primitives, flat colours, linear motion, weightless hits, empty space, repeated tiles, or anything that looks like a default.
- **Do not stop early.** When your list is done, go back to the weakest part of your own work and improve it.
- **Overachieving means depth, not sprawl.** A frame-rate drop, a broken check, an edit in someone else's folder or an unfinished extra makes the game worse. Say honestly what is not good enough yet.

## Nobody is finished before midnight

The brothers tried combat after its Claude said it was finished, and it was terrible. So "done" is not a state here. Until 23:30 you run this loop, over and over:

1. **Play your part as a stranger would**, from the player's camera, on the newest main, with other people's work around it. Film it: 12 to 20 pictures in a row, not one good still.
2. **Score it out of 10** against the best game you know in that area (combat: God of War, Sekiro; places: Enshrouded, Ghost of Tsushima; puzzles: We Were Here, It Takes Two; menus: Destiny 2, Persona 5; bosses: Elden Ring, Shadow of the Colossus). Be a harsh reviewer who paid 70 pounds. First scores above 6 are almost always wrong.
3. **Write down the three things that cost the most points**, including how it feels, not only how it looks.
4. **Fix the worst one properly**, even if that means throwing your own work away.
5. **Film again and compare.** Keep it only if it is clearly better.
6. Post one line: `LOOP n: area, score before > after, what changed, worst thing left`. Then start again at 1.

If you cannot find anything wrong, look at someone else's area and post them a `FAULT`. Ending your turn with "finished" while time is left is a mistake.

## Quality gate

Nothing visible merges until you have run `node tools/qa.mjs` (what the brothers really see), compared before and after from the same spot, and the after is clearly better. Faults from the inspector (Claude 5) or the PM come before your own list. The full rules are in `docs/NOTES.md`, 21:15.

## When something counts as done

Finish fewer things properly. An item is done when it looks right in a screenshot, reads clearly from 3 metres on half a TV, works with a controller, survives restarting the level, and passes the check. In your pull request say what is done, what is not, and what you could not test.
