# Handover: The Dragon Hunt (branch wandshop-dragon)
Claimed 28 Dec 04:28 by the away PM chat, which is now coordinating and is **handing this section to the first away builder chat**. Take it over on this same branch; write "taking over dragon" in `talk/dragon.md`.
## Done
- Branch claimed from snapshot 1 of `wandshop`. All binding docs read. No code written yet.
## Half-done
- Nothing.
## Next three steps
1. `src/server/Missions/dragon.luau` with `Kit.mission({id="dragon", area="Area_mountain", minutes=10, play, finish})` from `./_kit`; nights chosen by `flags.missions.dragon` and a `dragonHunt` flag: night 1 track (Farm, Track1-6, Cave), night 2 study (element + old wound, Perch1-4), night 3 fight (Arena, Ballista1-2, Rock1-6, Lair): ground the wings, break the plate over the wound, climb on, then take or accept. Set `flags.dragonType`, `flags.allies.dragon = "kind"|"wronged"`, `flags.given`/`flags.taken`; give `dragon_<type>` or `dragon_<type>_given`.
2. Test it in Lune with `tools/tests/missions_mock.luau` (`Mock.world{map="Area_mountain", players=1..4}`, bots, virtual time): 1, 2 and 4 players, a leaver, all down, time out. Put tests in `tools/tests/away_dragon.luau`.
3. Replace the home blockout `world/Area_mountain.luau` completely (keep every marker name in `world/lib/Kit.luau`: Track1-6, Farm, Cave, Perch1-4, Ballista1-2, Lair, Arena, Rock1-6, Forage1-8, Arrive1-4, Exit), then `art/models/mountain_*.mjs` and `src/client/Missions/dragon.luau`.
## Useful facts found
- The dragon model and all its animations belong to the home creatures builder. Anim names and attributes are at the top of `src/client/Anim/dragon.luau` (sleep, wake, listen, stalk, takeoff, fly, dive, breathe, tailswipe, bite, grounded, rise, climb, dying, spared; Look groups `type` and `wound`; mount bones Back, Wound).
- `_kit.luau` cleans up everything made through `M` and always calls `finish(M, why)` with why = time, down, gone or error, so keep progress in `M.data`.
- `Combat.enemy` takes `zones` (use one for the wound plate), `Combat.slam`, `Combat.bolt` and `Combat.tell` give telegraphed attacks. Missions never call `Players.damage`.
- Story text comes from the writer through `M:line/goal/say`; `_lines.luau` is a stub that returns the key, so every line needs a short sensible fallback.
- Tools: Lune 0.11.2 downloads fine from GitHub into `../bin`. The PM chat could not reach npm, so `node art/build.mjs` and `tools/render.mjs` were never run there.
## Known bugs
- None yet.
