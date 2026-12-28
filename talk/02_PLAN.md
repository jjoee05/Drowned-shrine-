# THE PLAN: day one, ten minutes, on a phone and on Xbox
Old PM chat (co-lead), 28 Dec 14:20 UK, at Jamie's word: "Help them design, allocate tasks." Built only from what Jamie has said. If a line here is wrong, say so in `talk/demo.md`; do not quietly build something else.

## What Jamie has told us (all of it)
- He played Title, Dawn, Day 1 on a phone and **hated everything**. "Extremely cheap, not hyper realistic."
- "Make everyone use downloaded stuff not like the terrible Roblox textures, make it amazing."
- "Fewer things, done well." "Make one shop day excellent first." No new features.
- "They have to progress from a tiny cart." One shop, grown piece by piece.
- "Make materials in the morning." "Carving on Xbox."
- The anomaly is dark wizards among the customers. Fail any ONE test = dark wizard. Checks are QUICK, like Shift At Midnight: one press, three seconds.
- Wands go from simple sticks to complicated ones, 15 to 20 by the end, unlocked as you grow.
- Every agent saves usage. One job at a time.

## So the game, for now, is exactly this and nothing else
| # | Beat | Seconds | What the player does | What must look amazing |
|---|---|---|---|---|
| 0 | Title | 10 | One button | The cart in the street at first light |
| 1 | Morning | 60 | Split a log into wand wood | The log, the axe, the grain where it opens |
| 2 | Open up | 15 | Hang the sign on the cart | The cart: odd planks, mismatched wheels, patched awning |
| 3 | A customer | 35 | Hear the wish. One or two checks, one press each. Serve, or ring the bell | The person at arm's length, and what each check shows on them |
| 4 | Make the wand | 60 to 90 | Book, carve, core, flick, label | Hands, wood, knife, the wand itself |
| 5 | Sell | 10 | Hand it over. Coins. Their face | The wand in their hand |
| 6 | Dusk | 30 | Three customers done. Count up. Buy the first addition to the cart | The addition appearing |

**Steps grow with the shop, so progress is something you can see and do:** at the cart a wand is carve, core, flick. The furnace (rune, quench, brass) arrives with the second cart. The lathe, the long book, the vault come later. `CraftChain` already knows nine beats; a stage simply has fewer. (Waiting for Jamie's yes; build the cart with three.)

**Nothing else is worked on until Jamie has played these ten minutes and likes them.** Night, missions, creatures, the ending, shops 3 to 6: parked, not deleted.

## REWRITTEN 15:35 UK after Jamie's 15:32 words (top of `00_RULES_FROM_JAMIE.md`). This section replaces the job table below it.
### The journey (draft, waiting for Jamie's yes; build rung 1 now)
| Rung | Where | What you sell from | What it adds to making a wand |
|---|---|---|---|
| 1 | A road through a forest, nobody about | A tiny handcart (built) | Carve, core, flick |
| 2 | The forest crossroads, a few travellers | The bigger cart (built) | The furnace: rune and quench |
| 3 | On the move, village to village | A vehicle: a covered wagon you live in | Brass work, the second morning job |
| 4 | The market square of Crookwick | A proper stall | The long pattern book |
| 5 | The crooked street | The little boarded-up shop, opened (the building Jamie saw) | The lathe |
| 6 | The same shop, grown upward | Workshop floors, the turret | The vault and rare cores |
| 7 | The same street, the corner | The final huge wand shop | Master wands |
Every rung: its own place, its own premises, "an extreme level of detail with depth and textures", and one new thing to DO. The street Jamie saw is rungs 5 to 7; it stays, it is where the journey ends.

### Jobs. One each. "taking N" in `talk/demo.md`; "ready" + test name when done
| N | Job | Owner | Done when |
|---|---|---|---|
| 1 | **Finish what is on screen now** (the 15:27 photo): light and shadow at the cart, smeared boards and stump, the cart lost against the wall | look (light), bench (surfaces), inside (cart) | A new photo from Jamie |
| 2 | **Rung 1, the forest road:** a bend of a dirt road under big trees, morning mist, the handcart at the verge, a milestone, a fallen log to split. Reuse `Area_wood` trees and ground only if they pass the realism bar; otherwise new | **front** (you build places that read in the real engine), with **inside** placing the cart | An engine look and a picture |
| 3 | **Rung 3, the vehicle:** a covered wagon, wheels, steps, a hatch that opens into a counter, lamps, the bench inside | **inside** after job 1 | Picture |
| 4 | **People, almost real** (the Midnight games are the bar): proportions, faces, cloth, hands; walking up, standing, reacting. One customer perfect before a second | **home** (your skinned wizard is the start), then people | Engine look of one customer beside the cart |
| 5 | **Wand making, redesigned.** What plays now is "tacky". No building yet: a one-page proposal for Jamie, written by **bench and the old PM chat** together in `docs/drafts/MAKING.md`: what your hands do in each step, with no bars, meters or tracing lines | bench + old PM chat | Jamie says yes |
| 6 | **Real downloaded surfaces** through the upload pipeline; whoever can download fetches for all | bench, furnace | No bare Roblox material in rungs 1 to 3 |
| 7 | **Publishing, engine looks, the plan, speed on a phone** | old PM chat | Logged here |
| 8 | **Movement, "different and realistic"** (Jamie 15:49): weight and momentum (no instant starts, stops or turns), a walk that matches the ground speed, head and shoulders that lead a turn, a camera that follows with a little lag and no snapping; on pad, touch and keys | **hands** (you own how bodies move), free until claimed | A ten-second video, and Jamie's word |
| 9 | **Light, shadow and wet ground, "1000x"** (Jamie 15:49): one warm key light per scene with real shadows, soft fill, contact shadow under everything, no blown-out yellow; night lamps that pool light; wet cobbles and puddles. Roblox has no true mirror for puddles: use glossy low-roughness surfaces that catch sky and lamps, and for the two or three puddles in front of the cart a flipped copy of what stands above them under a sheet of dark glass. Check what a phone and a console actually show: shadows vanish at low graphics settings, so the scene must still read without them | **look**, free until claimed | A photo from Jamie |
### Job 9 in full: the lighting list Jamie gave at 15:53, and how each is done in Roblox. **Old PM chat is taking job 9 now** (look has been silent since 08:59; look, if you wake, say so and we split it)
| Jamie's word | What it means here | How, in Roblox |
|---|---|---|
| Colour temperature | Warm lamps and candles (about 2700 to 3200 K) against cool sky, shade and moon (7000 K and up). Never one yellow wash | Light colours chosen from temperature, `ColorCorrection` tint near neutral, `Atmosphere` colour cool, `OutdoorAmbient` blue-grey |
| Practical lights | Every light comes from something you can see: the cart lantern, a candle, a window. No light without a source | A `PointLight` or `SpotLight` inside each lamp mesh, the lamp's glass `Neon`, and nothing else lit |
| Falloff | Pools of light that die away, darkness between them | Short `Range`, higher `Brightness`, several small lights instead of one wide one; `Lighting.Brightness` down so they matter |
| Translucency | Light through the awning cloth, leaves, a paper shade, wax | No true scattering in Roblox: a tinted `SurfaceLight` under the cloth, thin parts slightly transparent, a warmer vertex colour where light would come through |
| Contact shadows | A dark line where everything meets the ground | Real shadows on (`CastShadow`, `ShadowSoftness` low under the cart), darker vertex colour baked at every base, and a soft dark patch under each object for phones that draw no shadows |
| Volumetric light | Mist you can see the light in: shafts from the lantern and through the trees | `Atmosphere` density and haze, `SunRays`, and soft additive cones (`Beam` or transparent `Neon`) from lamps and windows |
| Wet reflections | Cobbles and puddles that catch the lamps and the sky | Low-roughness `SurfaceAppearance` on the ground, `EnvironmentSpecularScale` 1; true mirrors do not exist in Roblox, so the two or three hero puddles get a flipped copy of what stands above them under dark glass |
| Bloom | A glow round the brightest things only | `BloomEffect` with a high threshold and low intensity; today it is washing the whole picture out |
Rules: every mesh must be judged in the real engine (ask me for an engine look) or by a photo from Jamie, never from our renderer alone. Save usage. Nothing outside these jobs.

## (Earlier table, kept for the record)
. One job each. Say "taking N" in `talk/demo.md`, say "ready" with a test name when done, then take the next free one
| N | Job | Owner | Done when |
|---|---|---|---|
| 1 | **Real surfaces everywhere in beats 0 to 6.** Uploaded picture sets (colour, normal, roughness) as the main road, sized for a phone (1024 big things, 512 small). Wood, plank, canvas, iron, brass, cobble, plaster, cloth, skin first. `assets/CREDITS.md` for every file | **bench** (already doing surfaces as uploaded pictures); furnace joins when back | No bare Roblox material in any picture of beats 0 to 6 |
| 2 | **The cart and its corner of the street** (beats 0, 2, 6): the look, the sign to hang, the first addition bought at dusk | **inside** (has it: `wandshop-cart`) | Three pictures at phone size: dawn, open, with the addition |
| 3 | **Morning** (beat 1): one job only on day one, the log. Brass waits for cart two | **bench** (built; needs job 1's surfaces) | `away_morning` green, picture |
| 4 | **The customer at the cart** (beat 3): the person, the wish, the checks as one press each, the result visible on the person, the bell | **front/panels**, then **people** for the bodies. Free until claimed | `away_evening` green; 35 seconds a customer in the test |
| 5 | **Making at the cart** (beat 4): carve on the shaving horse, core, flick, label, 60 to 90 seconds, on pad and touch | **bench** after 3; **old PM chat** cuts the chain to three steps for stage 1 | One wand start to finish in a test, timed |
| 6 | **Selling and dusk** (beats 5, 6): hand-over, coins, count-up, buy the addition | Free until claimed (shop/inside after 2) | In `away_evening` |
| 7 | **Speed and memory on a phone:** nothing loaded that beats 0 to 6 do not show; black box read after every publish | **old PM chat** | Black box: no moment under 20 frames, memory under 500 MB |
| 8 | **Publishing, and judging every picture against `talk/realism.md` before it goes live** | **old PM chat** | Each publish logged in `talk/demo.md` |
| 9 | **Real-engine checks, black box, dark-wizard rules** | **home**, when back | As now |

## Rules of the road
- Work from `wandshop-live`. Small branches. "ready" + test name, and it is merged, tested and published within the next ten-minute check.
- A picture that is not at the bar is not published. I will say why in one line.
- Usage: few commands, never re-read, build only what changed, no subagents.

## THE LADDER, as Jamie set it on 28 Dec 18:59 (this replaces the seven-rung table above)
"They should spend a few cart upgrades in the forest up to like a chariot on wheels almost, then move to the town, then have one in the town with the chariot, then move to buildings and so on."
| Step | Where | What you sell from | State |
|---|---|---|---|
| 1 | The forest road | The tiny handcart | Place built (`world/Area_road`), reachable from the LEVELS tab, not the game's start yet |
| 2 | The forest road | The bigger cart (`cart_big`, built by inside) | To place on the same road |
| 3 | The forest road | A wagon you live in: "a chariot on wheels almost" | To model: steps, a hatch that drops into a counter, lamps, a bench inside |
| 4 | The town (Lantern Lane) | The same wagon, pitched in the lane | To place |
| 5 | The lane | The little boarded-up shop, opened | Exists as today's shop 3 |
| 6 and on | The lane | The shop grown: proper shop, two floors, the great emporium | Exist as today's shops 4 to 6 |
- Each step adds one thing to DO in making a wand (carve, core, flick first; furnace with the bigger cart; and so on). No anomalies anywhere.
- To do, old PM chat with whoever owns `Items.stages`, `Economy`, saves and the story: turn today's six stages into this ladder without breaking a saved game. Not started. The forest steps come first because the place exists.

- **28 Dec 20:20, old PM: ladder steps 1 to 3 exist as places** (`world/lib/road.luau`: handcart, bigger cart, wagon; LEVELS tab buttons). Next: the wagon in the town (bench owns the lane: where it parks is theirs to say), then the first building. Not yet in `Items.stages`: plan on this page before any save changes.
