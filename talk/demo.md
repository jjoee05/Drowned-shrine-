# THE DEMO: what Jamie wakes up to
Jamie, 28 Dec 08:48: "I am going to sleep now but want to wake up to a full playable demo, everything over achieved... a demo of the functions in the wand shop at least." He asked the old PM chat (co-lead, see `docs/JOIN.md`) to keep managing. Deadline for the first cut: **13:00 UTC**. Then improve until 19:00.

## The demo is one evening in the shop, playable start to finish
| # | The player can | Row | State at 08:50 |
|---|---|---|---|
| 1 | Start, see the shop, walk about in it | SHOP, RUN | maps built, never seen in Roblox |
| 2 | See a customer come in and hear what kind of wand they want | PEOPLE | rules and lines exist; on-screen scene unknown |
| 3 | Open the book at that wish and pick a wand | MAKE | logic done (`Chain.book`), no object or screen |
| 4 | Make it: choose, carve, bore, core, seal, bind, quench, flick, label, each step feeding the next | MAKE | wired on `wandshop-craft-link`, tests pass, not merged |
| 5 | Look at the finished wand on the maker's board, marks and all | MAKE | built, merged |
| 6 | Sell it or refuse, get paid, see the money | PEOPLE, RUN | rules exist (`core_play` passes) |
| 7 | Spend money on one visible addition to the shop | SHOP | no function |
| 8 | Hear it and see it lit properly | FEEL | silent, one light for every hour |
| 9 | Save, and a friend can join | RUN | rules exist |

## Rules for the night
- **Playable beats pretty.** A row that works plainly at 13:00 is worth more than a beautiful one that does not start. Then the realism bar (`talk/realism.md`).
- **Integration branch `wandshop-demo`** (old PM chat): everything that passes its tests gets merged there every half hour, all tests run, and the place file built with `rojo build`. Push your branch often; say "ready" in your talk file with the test name.
- **Broken on `wandshop-demo` goes back to its owner the same half hour**, with the failing line.
- **Publishing:** `deploy.yml` runs on a push to `wandshop-live` and needs Jamie's `ROBLOX_KEY` secret (not saved at 04:19) and his yes. Nobody pushes `wandshop-live` until he says so.
- Out of usage? Leave one line: what is done, what is half done, where. Start again from that line.

## Log (newest on top)
- **08:51 UTC, `wandshop-demo` cut 1:** `wandshop` + `wandshop-craft-link` (which holds `wandshop-craftsteps`). Green: craft_link, away_craftchain, ui_craft, core_cases (6000), story_smoke, core_play (PLAY OK), missions_oak (52/0), feel_maths, away_wandpower. All 18 maps build, `rojo build` makes a 2.7 MB place file. Threading desk loaded as a stage. Demo rows 4 and 6 now pass by test; rows 2, 3, 7, 8 are the holes. Next cut 09:30.
