# JOB: THE NIGHTS, 100 TIMES BETTER
Jamie, 30 Dec 18:03: "make the nights 100x better, I hate them, each should be different and engaging and interesting, it's half the entire game, everything about them needs to be 100x better." Also: "start focusing on bringing the game together."

**What is there is a draft he has now played and hates.** Keep a line of it only if it is good. The places (`world/Area_*`), creatures and the `_kit` scaffolding may stay; the jobs themselves are yours to throw away.

## What a night must be
- **Seven nights, seven different games.** Oak, wood, bridge, glade, church, cliffs, dragon. No two share their main action. If you can describe two of them with the same sentence, one is wrong. Not "walk there, press a button, walk back". Not waves of enemies seven times.
- **One sentence says what to do, and it is fun within ten seconds.** Easy to understand, hard to stop. No reading, no hunting for what to press.
- **It builds:** a calm start, a turn nobody expects, a finish people talk about. Big things happen: they move, they fall, they chase, they fly.
- **Not the same twice.** They will play each many times: what happens, where and in what order must change.
- **Alone and with four.** With friends there is something only friends can do.
- **The wand matters.** You go out with a wand you made. A better one can do more, and you can feel it.
- **It feels good:** camera, hits, sounds, rumble, creatures that are really alive. Losing is funny or thrilling, and quick to try again.
- **It pays.** See "how it joins up".

## How it joins up with the rest (new, 30 Dec 18:02)
- Wands are not designed any more. You make one, and LUCK decides what it becomes, in a big reveal. Unlocks and skill raise your luck. Rules: `Shared/Luck` (people chat, coming).
- **What you bring home from a night raises that luck for good.** Give materials with `Economy.give(id, n)` as now. A first find of something new should be a moment.
- Evening to night to morning is one flow: no menus in between that a door or a walk could do.

## Files
- **Yours:** `src/server/Missions/*`, `src/client/Missions/*`, `src/client/MissionClient.luau`, `src/server/Night.luau`, `Combat.luau` (server and client), `Shared/NightWand`, `Shared/WandPower`, `Shared/Story/Jobs`, the night places `world/Area_oak|wood|bridge|glade|church|cliffs|mountain`, creatures (`src/client/Anim/*`, `art/models/creature_*`, `beasts/`), tests `missions_*`, `night_*`. New files: begin with `night_`.
- **Not yours:** wand making and its room, the reveal, the shop, the road and town, customers, `Economy`, `Balance` prices, `deploy/`. The seven night moods in `Shared/Moods` you may change, the rest of the lighting not. Need something? Write it in `talk/nights.md`.

## How
1. One blunt page in `talk/nights.md`: what each night is today, and the one sentence each will be. Then build. Do not wait for an answer.
2. **One night at a time, finished, in order** (oak first). After each: `READY <commit>` in `talk/nights.md`. The people chat merges and publishes, and Jamie tries it from the demo's "Night jobs" button the same day.
3. Branch `wandshop-nights`, made from `wandshop-live`. Merge `wandshop-live` in before every READY. Tests `missions_<id>`, `night_whole`, `night_tour`, `home_boot`, `demo_boot` pass.
4. Look at pictures of your own work (`tools/render.mjs`, `python3 night.py` is described in `talk/night.md`) before you call it done. The standard is `shots/pm/THE_BAR.jpg`.
