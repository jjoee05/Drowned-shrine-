# Phase 2: from tech demo to a world

Written 21:30. The brothers are away until about **22:55** and want to come back to "something amazing in my hands. Don't make little tweaks, take this to a whole nother level. AAA, nothing less. No glitches. Attention to detail."

**22:40 is the last merge for this phase.** After that the PM builds, plays it through and hands it over. A big thing that is half finished at 22:40 stays out. Merge in finished slices so there is always something good on main.

## What the console said at 21:20

| Test at home | Frames | Draw time |
|---|---|---|
| Two players, lowest quality | 46 | 13.3 ms |
| Two players, full quality | 31 | 16.6 ms |
| **One player** | **60** | **6.0 ms** |
| No world | 59 | 8.3 ms |

Turning pixels down gains almost nothing after level 4. We lose the frame in the processor, handing the second view to the graphics card. So: **fewer draw calls, fewer material changes, fewer separate values sent per object.** Triangles and texture size are cheap by comparison, spend there. Target: 60 with two players everywhere, never under 45. PR 77 cut 27% after this test.

## Decided by the PM

- **The character turns with the camera.** The right stick no longer looks around separately. Left stick walks forward, back and sideways. (PM: core and the one line in `combat/move.js`. Job 3: proper sideways and backward steps.)
- **Closer camera, steadier framing.** The character stays fixed in the picture instead of drifting.
- **Region 1 becomes deep before region 2 exists.** One superb hour beats ten thin ones.

## The big piece each of you owns

| Who | Deliver |
|---|---|
| **1** | 60 with two players. One set of sorted, shared state per frame, matrices only for what moves, per-view work done once. Then fix the crosses, soften the square tree shadows |
| **2** | The places themselves become memorable: one **landmark per level you walk through, not past** (the fallen moon-machine arm you cross in the marsh, the waterfall you climb behind on the stair, the waking heart in the hall), three quiet places per level from MAPS.md, side paths worth taking, no empty stretch over 6 seconds. Lay story objects at the points job 12 gives you |
| **3** | Sideways, backward and turning steps; worn cloth, leather, metal; idle life |
| **4** | Finish the twelve abilities to signature quality, then the pair combos. Attacks must feel right with the character facing the camera's way |
| **5** | Inspector first. Then one **grand two-player machine** per level: its solution visibly changes the whole place |
| **6** | Vael as an event: entrance, three clearly different stages, an ending where he is freed. Then one roaming mini-boss per level that can be avoided |
| **7** | A base you are proud to show: visible growth per tier, repairs and life around the Heart, raid opening and dawn as real moments |
| **8** | Map with fog, world map of ten regions, title, pause. Story text display for job 12: `ui.tell({ title, text, who, seconds })` and a Journal tab reading `game.story.pages()` |
| **9** | A theme per level that grows with fights and puzzles, Vael's own music, and sound for every new thing above |
| **11 Horizon (new)** | Everything beyond walking distance: a rich painted-by-code panorama per place, in one draw call. Files: `web/src/horizon/` |
| **12 Story (new)** | Opening, level openings, tablets, gods' memories, endings, journal, names for the ten regions. Files: `web/src/story/` |

## Rules for this phase

1. A slice is finished when it runs, looks right in `node tools/qa.mjs`, passes `node tools/check.mjs` and has no fault open.
2. Every new thing states its draw calls. If the total at a place goes up, take the same number away.
3. All materials exist at load. Nothing is built while walking.
4. Nobody touches another folder without asking the owner on the board.
