# JOB: THE START AND THE END OF EVERY WAND (choosing it, and seeing it finished)
Jamie, 30 Dec 16:52: "Gameplay and visuals must be more intriguing, they're going to be making a lot of wands. It must be good, and I want the tasks to be different as they unlock new things as that makes sense." 17:29: he asks for a helper who works together with the people chat.

**The people chat has the middle:** carving, the core, the binding, the first spell. **You have what comes before and after:**
1. **Choosing** (`src/client/UI/Workbench.luau`). Today a flat panel. Make it a place: the real materials of the shop on a real surface, picked up and laid down by hand, lit like the rest. Each thing you unlock should look worth unlocking. Show in a few words what it will make you do.
2. **The reveal** (`src/client/UI/Reveal.luau`, `src/client/WandInspect.luau`). The finished wand, in the hand, seen properly. A poor one and a masterwork must not feel the same. The hundredth must still be worth a look, and quick to get past.

**Files that are yours:** the three above, and new files with names beginning `choose_`, `Choose`, `reveal_` or `Reveal` (models `art/models/choose_*.mjs`, maps `world/Choose*.luau`).
**Files of the people chat, please do not edit:** `Shared/CraftPlay`, `Shared/CraftTasks`, `Shared/CraftWalk`, `client/CraftStage`, `UI/PlayView`, `UI/CraftWalkView`, `UI/Bench`, `world/Workroom`, `art/models/craft_room.mjs`, `art/models/hands_fine.mjs`, `people/`, all lighting files, `deploy/`. Need a change in one? Write it in `talk/choose.md` and it will be done.

**Where the two halves meet**
- You send `CraftStart` exactly as `Workbench` does now; the bench opens by itself at `CraftBegin`. Change nothing about what is sent.
- `require(Shared.CraftPlay)`: `Play.HEART` (core), `Play.GRIP` (handle), `Play.SPELL` (rune) say which task a thing brings, `Play.pick(id, level, {core, handle, rune, jobId})` says which one will come, `Play.level(data)` which bench it is. Read them, so a new task shows up on your side by itself.
- The scores of the four steps are in the wand's grade. Steps done very well in a row wake the wand up (`CraftStage.good`): light winds round it. The reveal can go on from there.
- The room `world/Workroom` and the real hands (`BeastRig` "hand_right", "hand_left") can be used, not changed.

**How we work together**
- Your branch: `wandshop-choose`, made from `wandshop-live` once the people chat writes "version 31 live" in `talk/play.md`. Until then: read, plan, make models.
- **Only the people chat merges and publishes.** Never push to `wandshop-live` or `main`.
- Write in `talk/choose.md` on `wandshop-talk`: when you start, when you need something, and `READY <commit>` when a piece is finished. Read `talk/play.md` each time before you push.
- Hand over in two pieces: the reveal first (small), then the choosing.
