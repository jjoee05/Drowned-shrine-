# Job 7: Base building, raids and progression
**Folder:** `web/src/base/`. **Branch:** `job/7-base`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve: see "The standard" there.

1. **Building:** the eight buildings in DESIGN.md with three tiers each and visible upgrades. Radial menu data for the UI, ghost preview, sell, repair. Construction should be a pleasure to watch.
2. **Night raids:** about 4 minutes in waves, 3 paths, a warning of what comes next, a mid-raid surprise and a mini-boss at the end. The brothers should have to split up, then regroup. Dusk falls, the fight happens, and dawn breaks.
3. **Balance:** write a simulation script in your folder that plays raids with good and poor layouts, so difficulty is measured. A careless base should lose raid 3. A thoughtful one should survive with damage.
4. **Progression:** essence buys class upgrades (data from job 4), scrap builds, relics from secrets change play. The shrine itself grows through 5 stages as regions are cleared.
5. **Calm activities at home:** fishing, a garden that grows between levels, a practice ground, and a wall that records boss times.
6. **Economy for ten hours:** a table of income and costs across ten regions with no grinding. Put it in `web/src/base/economy.js` with the reasoning in comments.

Traps: a lost raid never destroys saved buildings, it damages them. Saves from the placeholder must still load. Raids must be winnable by two average players with any class pair.

**Added 19:40:** `docs/DEFENCE.md` is now your main list: the Moon Cannon, tier 3 forms, siege raiders, and proof that it all works.
