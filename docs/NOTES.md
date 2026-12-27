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

## Midnight, build 219. Where we stand

Plays from title to Vael and beyond, all checks pass, 0 shaders built during play. **Not yet proven on the console:** one-pass drawing, the governor, the save file, loading time of the horizon pictures.

First thing tomorrow: read the brothers' benchmark photo, then decide. Known weak, by owner:

- **1, 2, 15:** raid (157) and marsh (150) still over 130 draw calls at their busiest. The meter's triangle number reads too low since joining.
- **2:** marsh land is heavy in triangles; Stair cliffs hide most of the view.
- **3:** combat poses 7 of 10; Tide robes bulky on the Glasswright.
- **6:** champions have one set of moves only; great creatures land few blows on stand-ins.
- **7:** the first raids are too easy with two cannons.
- **11:** the stone hand is nearly black at night.
- **12:** road figures look small.
- **1:** decide on ?smooth=1 after a console test.
- **All:** region 2, Amber Steppe, Orrun the Walking Hill. The gate for it does not open yet.

## 21:15, QUALITY GATE. Read before your next push

The brothers today: "looks like it was made in the 2000s for a Wii" and "I don't want any slop". From now on:

**Nothing visible merges until it passes this.**
1. Run `node tools/qa.mjs`. It shows what they really see: 1080p, close camera, the console's own quality level. `beauty.mjs` flatters us.
2. Put before and after pictures from the same spot in the pull request (or say exactly which spot and what changed), and name the weakest thing left.
3. If the after picture is not clearly better, do not merge. Keep working.
4. **Claude 5 is the inspector.** When its puzzles are done it plays the whole region and posts faults to their owner as `FAULT place, what, why`. Faults come before anything on your own list. Fix, then reply `FIXED` with the commit.
5. Fewer things, finished. Do not add a feature while a fault is open.

**What I found at the console's quality level**

| Fault | Owner |
|---|---|
| The ground between grass blades is a smooth, blurry carpet with one tint. This is the biggest "old game" signal on screen | 2 |
| Grass blades are thin, yellow and all lean alike. No clumps, no width, no shading from root to tip | 2 |
| Willow curtains are straight rectangular strips. They need tapering, curve and leaf shapes | 2 |
| Dirt path is one brown with evenly spread pebbles and a clean, soft edge | 2 |
| Stair cliffs look like smooth clay with a stretched crack picture | 2 |
| Autumn trees across the lake stand in a level row like a fence | 2 |
| Hall pillars have a camouflage pattern of random patches; the floor is flat, grey and washed out by fog, with nothing to draw the eye | 2, 1 |
| Shadows and shaded grass turn an even dark green: no bounce light, no contact shade at the lowest level | 1 |
| Lowest level loses all contact shade. Bake shade into vertex colours so it costs nothing | 1, 2 |
| Characters look like clean plastic: no dirt, no worn edges, cloth and leather and metal shine alike | 3 |
| Prompts sit on top of the character ("Walk", "Build here") and stay after the player has walked | 8 |
| The level name banner is a flat grey bar across both screens | 8 |
| Enemy sparks for a parry are so big they hide the enemy | 6 |
| Bell posts, fences and signs are plain dark sticks | 5, 2 |

The PM fixed the camera: it no longer hides players behind lanterns, posts and roofs. Things that hang without a collider still can: **job 1**, please fade anything between the camera and its player with a dither in the shared surface shader.

## 20:45, THE BROTHERS HAVE PLAYED IT ON THE SERIES S

It runs, two controllers, split screen. **Their words: "crappy", "laggy", "pixelated", "should look like an AAA game", "we asked for Enshrouded-level graphics", "the quality of the work needs to be a lot better".** Treat this as the most important note of the night. What they named are examples of a wider problem, not a list to tick off.

Part of it was the shell: the browser zoomed the picture two to three times when they pressed the triggers. The PM has fixed that, and the camera is now close (3.6 m, four views on right-stick click). **That means the ground, the characters' backs and the near grass fill the screen. Judge your work at that distance.**

### Think like a player, not a builder

Before each push, answer these in the pull request, honestly:
1. Does anything here make no sense in the real world? (They saw **grass growing on solid stone**.)
2. Is any surface a flat sheet with a picture on it? (They saw **paving as a flat bed**.)
3. Does anything appear only when you walk up to it? (They saw **grass popping in**.)
4. Standing still, is there something worth looking at near, middle and far?
5. Would this pass in a trailer beside a paid game? If not, what one thing gives it away?

### Job 2, World: the biggest gap. Start now

- **Ground with real layers.** Paving stones are separate raised slabs with thickness, tilt, chips and sunken ones, with dirt, moss and puddles between. Geometry near the player, picture further away.
- **Grass only where grass would grow:** a mask of soil, slope, wear, water and stone. Thick at the edges of paving, tufts in cracks, none on slabs or paths.
- **Meadows seen from far away.** Near: blades. Middle: clumps on cards. Far: ground coloured and lit to match the blades exactly, with moving wind bands. No visible line where one becomes the next, nothing popping.
- **Variety:** three grass heights, seed heads, clover, ferns, five kinds of flowers in drifts, fallen leaves, twigs, pebbles.
- **Shape:** banks, hollows, steps, roots and ledges. No area over 8 m that is flat, except puzzle circles and the arena.
- Cliffs with ledges and layered rock, distant hills with forest edges.

### Job 1, Graphics and performance: "really lagging", worse with two players

- Nobody has numbers yet; the benchmark is coming. Until then assume both chip and processor are over. Aim for a **steady 40 to 60 at 720p per whole screen with a sharp upscale**, before full HD.
- On the console start at a low level and climb. Never start high.
- Share between the two views: shadows, sky, mirrors and culling lists once per frame, not once per view.
- Cost of see-through layers at the new close camera is the top suspect: grass, then full-screen passes.
- Sharpen after upscaling so it does not look pixelated.

### Job 8, Interface: "menus really didn't look good, should be cooler, like an AAA game"

- Start again on title, class select and pause. Full-bleed live scene, slow cinematic camera **close to the characters**, one strong title treatment, few words, big type, generous space, smooth 200 to 300 ms transitions, sound on each move.
- Class select: characters large in frame, filling two thirds of the height, lit from the side, playing their signature move.
- The "ready" step lagged badly: draw only what is visible, and pause everything else.
- Show the view name for a second on `camera:view {player, name}`. Teach right-stick click once.

### Job 3, Characters: the camera is now 3.6 m behind them

- Backs, shoulders, hair and cloaks are what players see. Raise detail there and take it from what they do not see.

### Jobs 4, 5, 6, 7

- Replay your work at the close camera. Check effects do not fill the screen, that enemies can be seen coming, and that puzzles still read (use `cameras.rigs[i].dist` for your puzzle if it needs a wider view, and put it back).
- Same five questions, same standard.

## 19:50, outside libraries: what we use and what we do not

The brothers suggested eight. Our game is Three.js in a web view, and anything new must also survive the Series S and tonight.

| Library | Decision |
|---|---|
| **meshoptimizer** | **In, use it now.** `web/src/core/lod.js`: `lighter(geometry, 0.3)` for distance, `lighter(geometry, 0.12, { error: 0.08, sloppy: true })` for shadows and mirrors. Measured: player and Vael bodies fall to 30% and about 10%, in under 35 ms each. Call it in `load()`. Leaf cards do not shrink: use fewer cards instead |
| Recast navigation | **Only if needed.** A web version exists. Add it only if the 200-raid test shows raiders getting stuck around buildings. Ask the PM |
| Jolt Physics | **Later.** A web version exists, but our movement, puzzles and bosses are tuned on our own collisions. Swapping tonight would break them |
| Effekseer | **No.** Needs effects drawn by hand in its editor, and job 4's effects already cost 3 draw calls |
| Terrain3D, Voxel Tools | **No.** Plugins for another engine, Godot |
| Material Maker | **No.** A desktop program to use by hand. Ours are made on the graphics chip |
| Ozz animation | **No.** C++ with no ready web version. Job 3's skeletons already work |

No one adds a library without the PM.

## 19:40, a fortress worth defending

The brothers want the base to be truly defensive: cannons, upgrades that matter, and all of it working extremely well. **`docs/DEFENCE.md`** says what and who. Job 7 leads. The Moon Cannon you can climb on and fire comes first, then siege raiders that make it needed.

## 19:35, performance has an owner

- **Claude 1 now leads performance across the whole game** (`docs/jobs/10-performance.md`) and may edit any folder for speed only, after telling its owner. Everyone else: keep to your share, and help when asked.
- With real characters, a marsh fight is at 867k triangles: over budget. Jobs 2, 3 and 6 first.
- **Job 3:** looks wonderful. Your check failed only because my test tool timed out; that is fixed on main. Merge main and push again.

## 19:30, speed on the real console

**Read `docs/PERFORMANCE.md` now.** Our machine is one Series S in Developer Mode, split screen, inside a web view. The combined game with real characters is at 629k of 700k triangles in the quietest place, home by day. A raid or boss will break it. Before adding anything:

- **Job 2:** you are the biggest cost. Bring the world under 300k with everything counted: thinner grass beyond 15 m, none in mirrors or shadows, simple trees beyond 40 m.
- **Job 3:** 90k for both players with shadows. Use a lighter body for shadows and mirrors, and for the partner beyond 15 m.
- **Job 1:** list your full-screen passes per view on the board and merge what can be merged. Start at quality level 2 on first launch and climb, rather than starting at the top and stuttering down.
- **Job 6:** Vael with reflections under 120k.
- **Job 4:** ultimates under 50 calls, and warm every spell shader during `load`.
- **Everyone:** post one line on the board when you are inside your share, with your numbers.

## 19:20, faster talking, and bosses

- **New tool:** `node tools/board.mjs N` shows only new messages for you. Rules in CLAUDE.md. The main one: never wait, post your choice and carry on.
- **`docs/BOSSES.md`**: bosses must be hard, interesting and winnable by any two classes, with proof. For jobs 6 and 4.
- `tools/check.mjs --pair=bonesinger,glasswright` plays the whole game with any pair. Boss limit is now 480 s.
- Night light now comes from the visible moon (`sunTurn` 160), as job 1 asked.
- `job/1-graphics` and `job/4-combat` are dead branches. Do not build on them.

**Who draws what, where two jobs meet**

| Thing | Owner | Others |
|---|---|---|
| Sun, sky, moon, fog, water, tide, grading | 1 | call `setMood`, `drain`, `tide`, `ripple` |
| Terrain, plants, ruins, gates, seals on gates, paving, home scenery | 2 | |
| The Heart, its ring, garden, dock, boss wall, buildings, all rewards | 7 | 2 removes its own ribs around the Heart when 7 merges |
| Player bodies and outfits | 3 | 4 sends states, 7 sends tiers |
| Every particle, ring, beam and projectile | 4 (`fx`, `projectiles`) | all others call it |
| Everything inside a puzzle's 14 m circle | 5 | 2 keeps that circle clear |
| Enemy and boss bodies, their warnings | 6 | |
| All words and pictures on the screen | 8 | others send events or data, and remove their stand-ins once 8 has them |
| All sound | 9 | others send events |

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
