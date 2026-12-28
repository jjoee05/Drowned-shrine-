# Crafting, stage by stage: who does what
Jamie, 28 Dec 08:21 and 08:33: every crafting step in full detail, each step feeding the next, and a book where a customer's wish leads to the wands that suit it. Shared out so nobody waits. **Keep doing your current job as well: this is added, not instead.** Lean: few commands, one picture, five-line notes.

## The one thing everybody plugs into
`src/shared/CraftChain.luau` (pure, test `tools/tests/away_craftchain.luau` passes). Read its header, nothing else.
Nine beats: choose, carve, bore, core, seal, bind, quench, flick, label. One `work` record goes through all of them.
- Before your step: `hints = Chain.setup(work, id, Items)` tells you how to start.
- After your step: `Chain.result(work, id, r)` records what happened.
- The four scores (carve, core, bind, flick) pass through untouched. The approved rules in `docs/drafts/CRAFTING.md` stand.
Need a field changed in the chain? Say so in `talk/pm.md`; the old PM chat owns that file and will change it.

## Jobs
| Who | Job | Done when |
|---|---|---|
| **Lead** | Add `"CoreBench"` to `InspectStage.stages`. Merge `wandshop-craftsteps` when the reviewer passes it. Tell Jamie which agent has which row. | Threading desk loads |
| **Crafting (owns `UI/Bench.luau`, `server/Crafting.luau`)** | In Bench: one `Chain.new(design)` per job; pass `chain = Chain.setup(...)` in the table each view gets; feed each view's events and score to `Chain.result`; play the in-between beats (bore, seal, quench, label) as short shows between games; send `Chain.finish(work).marks` with CraftDone. Server: keep at most 6 marks on the wand, known kinds only, `at` 0..1. | A Lune test plays one whole wand and the marks are on it |
| **Carving bench** | CHOOSE: the chalk outline of the chosen pattern on the blank. CARVE: report slips as `{x = 0..1 along the wand, kind = "gouge" / "crack" / "chatter"}` (CarveSim already has `cracks` and `shaved`). Show the mark where it happened. | Slips reach `Chain.result(work, "carve", {score, slips})` |
| **Furnace** | BIND: read `chain.temper`, `gulps`, `eager`, `sulky`, `depth` so a dragon core makes the furnace eager and a cold one makes it sulk. QUENCH: a new 3-second beat, bucket, steam, brass from orange to gold (`ForgeView.quench()`). | One picture of the quench |
| **Hands** | The core step at `world/CoreBench.luau`: one hand steadies the wand in the vice, the other feeds the core at marker `CoreMouth`; turning the brace; thumb on the wax. Same for lifting the wand from station to station. | Short video for review |
| **Story / people** | `src/shared/Story/BookPages.luau`: for each of the 18 patterns one maker's note (two lines, in that vanished maker's voice) and a torn-page hint for when it is not learned. For each of the 16 wants, three ways a customer might ask for it, so "a certain type of wand" always maps to one want id. | Data file, no clashes with Clues |
| **Interior** | Put the stations in making order along one wall of the one shop: book lectern, carving bench, threading desk, furnace, maker's board. Give sizes and positions. | A plan picture |
| **Reviewer** | Try to break the chain: every step out of order, every score 0 and 1, every core. Check nothing contradicts `docs/drafts/CRAFTING.md`. List faults bluntly. | Fault list in talk |
| **Old PM chat** | The chain file itself; the threading desk on screen (`client/CoreDesk.luau`, `UI/CoreThread.luau` as a drop-in for CoreView); the maker's book as an object and stage (`art/models/book_set.mjs`, `world/Book.luau`). | Pictures, test |

## Rules
New files where you can. Never commit `src/shared/gen/Models.luau`. Never touch `main`. Nothing has run in Roblox: say so.
