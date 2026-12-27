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
