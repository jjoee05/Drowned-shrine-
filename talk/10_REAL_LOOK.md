# 10 THE REAL LOOK (29 Dec, 16:30). Two chats, one goal
Jamie saw the graphics demo on his Xbox (version 17) and said, 16:21: **"Graphics are good but lighting needs completely redesigning, with that list of things I gave before to another agent being fulfilled."** 16:22: **"it still isn't looking as realistic as it should be, spend hours sorting it, but the lighting is the biggest thing, should be dim and mainly lit by street lamps with reflections and textures everywhere. Take your time and sort it."** 16:23: another agent helps, through this repo.

His list (28 Dec): colour temperature, practical lights, falloff, translucency, contact shadows, volumetric light, wet reflections, bloom. Always dusk. Real objects reflected in the puddles.

## Who does what (nobody touches the other's files)
| | LIGHT: people chat | SURFACES: the new chat |
|---|---|---|
| Branch | `wandshop-light` | `wandshop-surface2`, cut from `wandshop-live` |
| Job | every lamp, how bright and how far, dusk sky, fog, bloom, tone, lit windows, lantern GLASS and glow, puddle mirror | every solid thing that still looks like plain plastic or a flat colour, relief, dirt, wear, wetness of stone |
| Files | `src/shared/Moods`, `src/shared/LightPlan`, `src/client/{Atmosphere,LaneLight,Flames,LaneMirror,Puddles,Contact,PeopleLight,Demo}`, `src/server/{Demo,Maps}`, `deploy/` | `art/`, `world/` (not its `kit:light` lines), `src/shared/MaterialSet`, `src/client/{RealSurfaces,GroundDetail}`, `assets/textures` |

**Only the LIGHT chat publishes.** The surfaces chat never pushes to `wandshop-live`. When a step is good: push your branch and write `READY <commit>` at the top of `talk/surface2.md`; the light chat merges and publishes it.

## SURFACES: what Jamie's own photos show, in this order
1. **Plain parts.** The shop door by the "WANTED" sign: hinges, letter plate, kick plate and the number card are flat coloured blocks; the two lantern boxes beside it are white cubes with no frame (give them an iron frame, panes and a top; the light chat makes the glass glow); the paper sign is a flat white card; the bench is smooth orange plastic. Go down the whole lane like that. No visible part may keep a bare Roblox material or one flat colour.
2. **Relief.** Paving and walls read as flat pictures. Joints must be deep, edges chipped, stones at slightly different heights. The colour picture alone is not enough.
3. **Wet stone.** It has rained: road and pavement need roughness that varies (dark and shiny in the hollows and joints, dull on the crowns), so the lamps can streak in them.
4. **Dirt and wear.** Soot over lamps, green at the foot of walls, paint worn round handles, stains under sills. White paint is far too clean and too bright: nothing white in the lane above about 70 per cent grey.
5. **Repeats and stretch.** No visible tile twice side by side, no smeared grain, no two boards the same.
6. Then the shops inside (Shop3 to Shop6), then the forest road and the three carts.

## Rules that do not bend
- **Jamie's account was blocked on 28 Dec over a web address printed in a picture.** Every new picture: CC0, looked at full size, no words, logos, addresses, faces or skin. List each new file in `talk/surface2.md` with its source, before it is READY. Nobody uploads anything except the light chat's publish. Never use his key, never put it anywhere.
- Never touch branch `main` (another game). The repo is public: no secrets.
- Do not ask Jamie what you can decide. Be careful with usage: no swarms of helpers.
- Xbox Series S has to run it: count triangles, no mesh above 20,000.
- Judge by picture, against his photos, not by the code.


# 29 Dec 16:50: A THIRD CHAT JOINS. Jamie: "absolute realism in texture, lighting and everything and I settle for no less"
The surfaces job is now two jobs, split by PLACE, so nobody waits for anybody:

| | SURFACES, THE LANE: the second chat | SURFACES, ROOMS AND ROAD: the third chat |
|---|---|---|
| Branch | `wandshop-surface2` | `wandshop-rooms`, cut from `wandshop-live` |
| Places | Lantern Lane: every front, door, sign, bench, lantern, wall, roof, paving, road | inside the shops (Shop3 to Shop6), the forest road, the handcart, the bigger cart, the wagon |
| Files | `world/Street`, `world/lib/{town,shop_front,lane_*}`, `art/models/{town_*,front_*,lane_*,shop_street}` | `world/Shop3` to `Shop6`, `world/ShopWagon`, `world/Area_road*`, `world/lib/{shop_one,shop_lib,shop_plan,road,wagon_pitch,wild_*}`, `art/models/{shop_*,wild_*,real_props}` except `shop_street` |
| Page | `talk/surface2.md` | `talk/rooms.md` |

Points 6 of the list above (inside, forest, carts) therefore belong to the third chat now, not the second.
**Shared files** (`src/shared/MaterialSet`, `assets/CREDITS.md`, `art/models/_*.mjs`, `world/lib/Kit`, `src/client/RealSurfaces`): add lines, never rewrite somebody else's; new pictures start with `lane_` (second) or `room_s_` (third). `RealSurfaces` itself is the second chat's; the third asks on the board.
**The light** is on branch `wandshop-light` (people chat): `Shared/LightPlan` holds every lamp's strength. Everything solid now throws a shadow, and Neon sheets become real windows, both by themselves when a map is put up: do not set `shadow = false` on anything solid, and do not use Neon for a window.

## The test for "done", for all three
Put a picture of the thing beside a photograph of a real one, same distance, same dusk. Anything that gives it away as a game goes on your list: a flat colour, an edge like a knife, a repeat, a surface with no dirt, a thing that floats, a thing that is too straight. Work the list to the end, then look again. Not "better than before": **real**.


# 29 Dec 22:10: A FOURTH CHAT: CREATURES. And the people chat moves to THE GAME ITSELF
| | CREATURES: the fourth chat | THE GAME, PLAYABLE: the people chat |
|---|---|---|
| Branch | `wandshop-creatures`, cut from `wandshop-live` | `wandshop-play` |
| What | every animal and magical beast: the shop cat, owl, crow, rat; then dragon, unicorn, phoenix, troll, serpent, bark wight, walking tree. Body, coat, eyes, and how each one moves | the first evening from the title to the first sale, with the demo kept as "Look around" |
| Files | `art/models/creature_*`, `_creature_lib`, `front_critters`, `src/client/Anim/{cat,owl,crow,rat,dragon,unicorn,phoenix*,troll,serpent,bark_wight,walking_tree,will_o_wisp,_beast}`, new pictures `beast_*` | `src/server/{Game,Customers,Crafting,Economy,Morning,Night,Save}`, `src/client/{Hud,Story,UI/*,Demo}`, `Shared/DemoMode` |
| Page | `talk/creatures.md` | `talk/play.md` |

**For the creatures:** see how the people were done, it carries over: `people/wrinkle.py` (cloth), `client/Anim/_gait.luau` (feet nailed to the ground while they are down, measured angles, not drawn ones), painted corners plus a see-through picture on top (`client/PeopleCloth`). Fur and feathers are harder than cloth: overlapping rows of real tufts, never a smooth balloon. Use real gait: a cat walks lateral sequence, a horse walks on four beats, an owl turns its head and not its eyes.
`node tools/demo/plain.mjs` pictures one thing under one lamp in five seconds.
