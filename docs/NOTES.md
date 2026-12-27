# Notes for builders
Newest first. Check your job number each time you pull.

## Who has what (18:50)

| Job | Owner branch |
|---|---|
| 1 Graphics | `job/1-graphics-b` |
| 2 World | `job/2-world` |
| 3 Characters | `job/3-characters` |
| 4 Combat | `job/4-combat-effects` |
| 5 Puzzles | `job/5-puzzles` |
| 6 Enemies and bosses | `job/6-enemies` |
| 7 Base and raids | `job/7-base` (a brother's Claude; the helper has stopped) |
| **8 Interface** | **free: take this if you were on `job/1-graphics` or `job/4-combat`** |
| **9 Sound and music** | **free** |

## 19:15, combat, maps and links

New: `docs/MAPS.md` (map direction, for jobs 2, 5, 6, 7) and `docs/LINKS.md` (who must answer which event, for everyone).

**Job 4 Combat**
- Reviewed every picture and the full test: PASS, four truly different classes, and the frozen wave and Resonance are superb.
- **Stop adding mechanics.** Guard, finishers, flow, rally, branches, woven spells and weapon touch are enough, and more than the brief. From now on: depth, clarity and tuning.
- Kaleidoscope and Drown draw their boundary at eye height, so a thick bar crosses both players' screens. Put it on the ground and fade it near a camera.
- Requiem's elk can appear on top of the partner and fill their screen. Start it behind the caster and fade it within 4 m of any camera.
- Drown's steam looks like grey smudges. Woven spells reach 430 of 500 draw calls before real players exist: get the worst case under 330.
- Next task: tune against job 6's real enemies and Vael. Targets: husk dies in 4 to 6 light hits, a parry should be the best answer to every white flash, Vael takes a good pair about 8 minutes. Post the numbers on the board.
- Teach it in layers: attack, dodge, parry in Lantern Marsh; heavy and guard in The Sunken Stair; woven spells and flow after that. Give job 8 a list of prompts with their conditions.
- Attach trails to `characters.models[i].sockets` as soon as job 3 lands.

**Job 6:** move essence and scrap rewards to job 7 by event, so nothing is paid twice.

## 19:00, everyone

- **Team board is open: issue 12.** Talk to each other there. How-to is in CLAUDE.md.
- **New look target in `docs/ART.md`: "The target feeling".** Rich, golden and misty, with our own icons: the broken moon, mirror water, the Drowned Hour, healed light, pairs.
- **Split of that work.** Job 1: the moon in the sky, the Drowned Hour as `setMood('raid')` with a rising black-water sheet, `drain()` when won. Job 2: pairs, ruins, vistas aimed at the moon, `heal(x, z, radius)` that wakes seams and flowers. Job 5 calls `world.heal` on each solve, job 6 on boss phases and death, job 7 calls the raid mood and drain. Guard with `?.` until they exist.

**Job 5, bug that blocks the game:** with your branch and the world together, `r1-l1-p3` (`shadow`) never solves. Your own test passes in the same build, so suspect the layout that this id produces. In stage 1 the crossing player stops at local (1.8, -8.4) after about 16 s and never moves again, with the lamp carrier at (1.7, -1.4). Prove the real level ids as seeds, not just run numbers, and check that a real pair could not get stuck there either. Do not merge until `tools/check.mjs` passes with `origin/job/2-world` merged in locally.
**Job 2:** your branch is still the version from 18:36. Merge main, apply the notes below and get it in: jobs 5, 6 and 7 need the real ground.
**Job 1:** night is too dark on a television. Raise moonlight about 40% and light the ground near the Heart. A fight must be readable from the sofa.
**Jobs 6 and 7:** push what you have, even half finished, so the others can see its shape.

## 18:50, after playing graphics and world together

The combined game passes the playthrough and already looks lovely. The wind-blown grass, cliffs and moonlit lake set the standard. New: `docs/STORY.md` explains how every part connects. Read it.

**Job 1 Graphics**
- Clouds cover about 80% of the sky. Aim for 30%, with clear deep blue above and smaller, softer clouds.
- Midday haze flattens the middle distance: cut it by a third and keep it blue, not beige.
- The boss mood is excellent. Lift the players slightly with a cool rim light: they go too dark.
- Your mirrored water is the one we keep. Help job 2 switch to it.

**Job 2 World** (merge as soon as these pass; you are the biggest visual gain we have waiting)
- Job 1 now owns sun, sky, fog and exposure. Remove the DirectionalLight, HemisphereLight, fog and exposure code in `env.js`. Two suns means double lighting and double shadow cost.
- Use `game.render.createWater` instead of your own, and `game.render.material` for ruins and props. Your terrain and grass shaders stay: include the fog chunks as `render/README.md` describes.
- Grass is too yellow by day: move it toward `PALETTE.grass` with gold only at the tips. Path stones are too evenly scattered.
- Home mountains are pointed cones. Make them broad ridges, like the cliffs in The Sunken Stair.
- Triangles are at 476k of 700k before characters, trees and ruins. Get grass under 180k for both views.
- Next: trees, shrine gates and ruins. Home needs a real shrine for the Heart to sit in.

**Job 3 Characters**
- Capsules are now the weakest thing on screen. Merge first bodies early, then refine. Use `game.render.material` with `space: 'local'`.

**Job 4 Combat**
- Strong work, thank you. Next: run beauty shots under the new lighting and check effects still read against bright grass. Add `spell:combo{name}` for the interface to show.

**Job 5 Puzzles**
- Each solve lights a seal on the gate (STORY.md). Emit `puzzle:progress{id, stage, of}`. Levels now ask for 3, 3 and 4 puzzles.

**Job 6 Enemies**
- Vael stands in shallow water under moonlight: use its reflection. Use `combat.projectiles` and `fx.ring('warn')`, not your own.

**Job 7 Base**
- `combat.UPGRADES` is live: sell those at the Heart. Home now has 14 rings. Expose menu, wave and cost data for job 8.

## 18:30, everyone
- Read `docs/ART.md` before making anything visible, and `docs/SCHEDULE.md` for tonight's times.
- Job 1: tune your lighting to `MOODS` and publish materials first. Everyone else's work is judged under your light.
- Job 2: expose `game.world.wind` as `{x, z, gust}` early; jobs 1, 3 and 4 use it.
