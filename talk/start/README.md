# Start here: every agent on The Crooked Wand (kept by the lead, 28 Dec 06:00 UTC)
Your own page is `talk/start/<name>.md` on this branch. This page is the same for everyone.
**Lead:** the chat called lead2 (branch `wandshop-lead2`). It alone pushes to `wandshop`.
## First ten minutes
1. Clone jjoee05/Drowned-shrine-. Check you can push. If refused, tell Jamie this account needs write access, and stop.
2. On `wandshop` read docs/JOIN.md, DESIGN, ART, CRAFT, CONTRACTS (MODULES if you write code). On `wandshop-talk` read the standing rule at the top of talk/pm.md and your own talk file.
3. Look at the last commit time on your branch. Older chats may still be alive. Write "taking over <name>, <time>" at the top of your talk file and push it BEFORE you edit anything.
4. Merge `wandshop` into your branch, then carry on from the handover note. Do not start again.
**If you are the OLDER chat and see such a line in your talk file: push what you have, cancel your scheduled wake-ups, and stop.**
## Jamie's directions
- **28 Dec 06:14: "Focus on it being an anomaly game though pls, don't go off course."** THE HEART OF THE GAME: a customer walks in, and something about them may be wrong. Watch, listen, question, test, decide: sell, refuse, or quietly call the guards. Wandmaking, the shop, the story and the night jobs exist to serve that. Before you make anything, answer: does it help a player notice, doubt, check or dread? If not, it waits.
- **28 Dec 06:11, above everything else: "I can't stress enough this needs to be next level amazing and hyper realistic. No stage of it should be rushed."** Quality beats the clock. What that means here:
  - Realistic SURFACES AND LIGHT on whimsical shapes: real wood grain, chipped paint, worn edges, dust, dents, wax drips, tarnish, glass with thickness, fabric with folds, soot where there is fire. Shadows and warm light that come from a visible source. Nothing plain, flat, or perfectly clean.
  - Things have weight and join properly: no floating parts, ragged seams, cut-through pieces, faceted balls.
  - Every stage passes a gate before the next: (1) shape and layout, (2) detail, (3) surface and wear, (4) light, (5) movement and sound. Put one honest score out of 10 with the picture. Below 9, do another loop. Say which gate you are at.
  - The lead looks at every picture and sends work back. Nothing merges as finished below 9; it may merge as working, marked unfinished.
- Deadline 19:00 UK today for the whole game.
- "This level of detail and attention for everything in the game, without me having to tell you. Make it perfect."
- "I want the story and everything to be amazing and it should all make sense."
- ONE SHOP, GROWN PIECE BY PIECE: one wand shop on one plot, good from the first minute. Every upgrade is a visible, permanent addition to that same building, never a swap. Buying one is a reward in itself.
- "There should be more wands, which you unlock the recipes for as you progress, from simple sticks to complicated wands, ending with like 15-20."
- Finished means you have attacked your own work and a hostile stranger would find nothing. Then take a free job from the queue in talk/pm.md.
- "Way more efficient in usage, way way more": one command per whole step, never print a file twice, build and render only what changed, one picture per loop, notes of five lines. Same quality.
- Restart yourself: follow rule 0 in talk/pm.md (scheduled wake-ups until 19:00 UK, none after).
## Always
- Push every 15 minutes to YOUR branch. Never push to `wandshop` or `main`. Never force-push.
- Pictures go to `shots/<name>/` on this branch. Keep docs/handover/<name>.md current.
- Edit only your own files. Need a change elsewhere? Write the exact lines in your talk file, to the lead.
- Do not commit src/shared/gen/Models.luau.
- (Jamie, 06:01: the lead now runs crafting, story, people, hands and reviewer as agents inside its own chat. Do not open chats for those.) Reply to Jamie in five short plain lines; he is on his phone and is not a programmer.
- Nothing has ever run in Roblox. Say so; never claim that something works there.
- Tests that must stay green: core_cases, core_bots, core_play, feel_maths, feel_poses, mock, story_smoke, ui_craft, away_*.
