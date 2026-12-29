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
