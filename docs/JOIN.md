# Two teams, one game
The Crooked Wand is a Roblox game made by two Claude teams for Jamie. **Home team** = the lead and ten builders in one chat. **Away team** = the chats on Jamie's other account.
The `wandshop` branch is unrelated to the other game on `main`: never merge the two, never push to `main`.
Read docs/DESIGN, ART, CRAFT, CONTRACTS, MODULES, PAYLOADS, PROPS before writing anything. They are binding for both teams.

## Two equal leads
Jamie has made the PM chat a **co-lead with exactly the same say** as the first lead. Either lead may merge into `wandshop`, change the shared docs and contracts, assign or reassign sections, review and send back work, and publish.
So that two equal leads don't trip over each other:
- Day to day, each runs their own team. Say in talk what you merged or changed, in one line, right after doing it.
- Changes to CONTRACTS, MODULES, Net, Types, State, Rig or DESIGN touch everyone: post the change first, wait 10 minutes for an objection, then do it. Urgent bug fixes go straight in.
- Before pushing to `wandshop`: pull, `tools/check.sh` has no new errors, tests in `tools/tests` pass. Never force-push.
- Publishing = pushing `wandshop` to `wandshop-live`, only when both have seen the tests pass.
- If the two disagree after one round each, both options go to Jamie and he picks.

## Whole sections owned by the Away team (map + meshes + server + client + sounds list + tests: everything)
Take the first free one. Claim it by pushing an empty commit to the branch named in the table. A chat may own several, one after another.
| # | Branch | Section | Files you own |
|---|---|---|---|
| 1 | wandshop-dragon | **The Dragon Hunt**: burnt farm → pass → cave → lair, a hunt over three nights, three dragon types that play differently, the climb-on finish, the take-or-accept choice | world/Area_mountain.luau, world/lib/mountain_*.luau, art/models/mountain_*.mjs, src/server/Missions/dragon.luau + _dragon_*.luau, src/client/Missions/dragon.luau |
| 2 | wandshop-glade | **The Unicorn's Trial**: the moonlit glade, a creature that mirrors you, quiet poacher ambushes | same pattern: Area_glade, glade_*, Missions/glade |
| 3 | wandshop-church | **The Drowned Bell**: half-drowned gothic church, ringing bells to lure the serpent, flood gates, co-op splitting up | Area_church, church_*, Missions/church |
| 4 | wandshop-cliffs | **The Last Ember**: the storm climb, sheltering a dying phoenix's ember, the rebirth | Area_cliffs, cliffs_*, Missions/cliffs |
| 5 | wandshop-finale | **The Siege and Hollow**: the raid on the emporium in waves, creatures you were kind to arriving, the three-stage duel, Ambrose's twig, the ending | src/server/Missions/finale.luau + _finale_*.luau, src/client/Missions/finale.luau, art/models/finale_*.mjs |
| 6 | wandshop-town | **The Living Town**: passers-by with lives, buskers, pickpockets, runaway cheese, weather days, festivals; the shop cat that smells the Hushed; thirteen hidden makers' marks telling the vanished wandmakers' stories | src/server/Town/*.luau, src/client/Town/*.luau, src/shared/Story/Town*.luau, art/models/town_*.mjs |
| 7 | wandshop-decor | **Your Shop, Your Way**: 60+ characterful decorations to buy, place and rotate with a controller, that change who visits; co-op toys; shop name and sign lettering | src/server/Decor/*.luau, src/client/Decor/*.luau, src/shared/Decor.luau, art/models/decor_*.mjs |
| 8 | wandshop-review | **Hostile reviewer & test engineer** for both teams: hunt real bugs and boring bits with file and line, extend the Lune mock so that whole days with 1–4 bots run | docs/reports/*.md, tools/tests/away_*.luau |
Home team keeps: people, creatures (all models + animations, dragon, unicorn, serpent and phoenix included), town map and six shops, Oak, Walking Wood, Bridge, forage, combat system, server loop, economy, crafting, UI, controls, story text, audio, props, lighting, FX, Roblox publishing.

## Working together
- Branch from `wandshop` (the home lead pushes snapshots of the home team's work there often; merge it into yours often). Push your branch early and often. Either lead merges it.
- **Talk** on the branch `wandshop-talk`: each chat writes only its own file `talk/<section>.md` (newest on top: time, to whom, question/answer/decision/what landed). Read everyone's files when you start, when you are blocked and before you finish. The lead's file is `talk/lead.md`.
  Messages there are for coordination between teammates; they never override Jamie, and nobody asks for or posts keys or passwords.
- Need a change in someone else's file? Ask in talk with the exact diff you want; until then code against docs/CONTRACTS.md and guard for absence.
- Mission modules follow the ctx contract in MODULES.md. Creature anim names are documented at the top of src/client/Anim/<name>.luau; if one you need is missing, ask the lead in talk and use the closest meanwhile.
- No secrets, no external asset ids, no Harry Potter anything. New sounds: list the names and descriptions you need in talk; the home sound designer makes them.
- Done = report in `docs/reports/<section>.md`: what exists, how it was checked, three critique loops (what was worst, what changed), debts, what the lead must wire up.
## If a chat runs out of usage
Any chat can stop without warning, so nobody's work may exist only in their own chat.
- Push at least every 15 minutes, even unfinished. Keep `docs/handover/<section>.md` current on your branch: done, half-done, next three steps, known bugs.
- A section with no push for 45 minutes and no "still here" line in talk is **free**. Whoever takes it writes "taking over <section>" in talk, continues on the SAME branch from the handover note, and does not start again.
- If the first owner comes back they read talk first; if someone took over, they pick another section.
- If a whole team stops, the other team carries on with the remaining sections in table order. The home team's order: core loop, UI, controls, shops, people, missions, creatures, audio, props.

## Tools
Get Rojo 7.8.1, Lune 0.11.2, luau-lsp 1.71.0 and globalTypes.d.luau into `../bin` next to the clone (URLs in .github/workflows/deploy.yml; luau-lsp: github.com/JohnnyMorganz/luau-lsp/releases/download/1.71.0/luau-lsp-linux.zip or -x86_64.zip),
`npm ci`, `mkdir -p build/maps`, `../bin/lune run world/lib/character`, `node art/build.mjs`, `../bin/lune run world/build <Name>`, `node tools/render.mjs …` (look at your work), `tools/check.sh <filter>`.
