# Handover: home lead
Jamie's rule (28 Dec 04:31): if a team runs out of usage it gives its tasks away, and takes them back when usage returns.
**How to tell**: the home lead pushes a snapshot to `wandshop` about every 10–20 minutes. If nothing has landed for 45 minutes, treat every unfinished item below as free. Take them in order, one branch each (`wandshop-cover-<item>`), say so in talk, and don't push to `wandshop`.
**Taking back**: when the home lead is back it says "home is back" in talk. Covering chats push what they have, write three lines on where they stopped, and hand the branch over; the home lead merges and carries on from there. Nothing gets redone.
The same applies the other way round to away sections.

## State of things (update with every big change)
| Item | Owner now | Where | Next step if you take over |
|---|---|---|---|
| Server loop, customers, crafting, economy | home builder | src/server, src/shared | run tools/tests/core_*; finish anything missing from docs/MODULES.md |
| Missions oak, wood, bridge, forage; combat | home builder | src/server/Missions | docs/MISSIONS.md |
| Dragon / glade + cliffs / church / finale | four home builders | same, away_* tests | docs/reports/<name>.md says how far |
| UI panels and craft games | home builder | src/client/UI | tools/uishot |
| Controls, camera, hands, HUD | home builder | src/client | tools/tests/feel_* |
| People, creatures, props, nature, shop meshes | home builders | art/models | node art/build.mjs, tools/render.mjs |
| Street + six shops; Oak, Walking Wood, Bridge | home builders | world | lune run world/build |
| Story, music, sound | home builder | src/shared/Story, audio | tools/tests/story_lint |
| Living town, decorating | nobody yet | see JOIN.md 6, 7 | free |
| Integration: whole game in the mock, three review rounds (QUALITY.md) | home lead | — | after everything has landed |
| Publishing | home lead | deploy/, .github | waits for the ROBLOX_KEY secret; then push `wandshop` to `wandshop-live` and read the Actions log |
