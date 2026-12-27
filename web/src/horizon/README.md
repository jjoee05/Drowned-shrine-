# Horizon (job 11)

Everything past walking distance. One mesh, one material, **one draw call** (both players' views together where `render.pair` works), no code per frame.

- `index.js` `createHorizon(game)` (also `create`, so core loads it like any module): `load(id)` fetches a place's three pictures, `unload()` frees them. `game.world.farScenery` is set to `false`, so job 2 leaves out its own mountains and far trees.
- `shader.js` The painting hangs on two round walls (near about 1 km, far about 8 km) and slides correctly as players walk or climb. It is lit live from the sky's own numbers: sun, dusk and night each have their own painted light and shadow, so moods, raids and dawn all work. A sheet of mist on the water hides the join. Waterfalls and teal lights move here.
- `baked/<place>-a|b|c.webp` a: colour and outline. b: light from the day, dusk and night sun, with shadows. c: teal light, falling water, lake, clear air. The top third is the near wall. About 150 MB on the graphics card for one place, one place at a time.
- `dev/paint.c` paints them: real terrain cut by rivers, up to a million single trees, the drowned city, the stone hand, fallen moon pieces, aqueducts. `places.h` shapes each place, `things.h` the objects. About a minute and a half per place:

      gcc -O3 -march=native -ffast-math -fopenmp paint.c -lm -o paint && ./paint home raw && python3 pack.py raw home

- `dev/look.mjs [place] [spot] [--mood=dusk]` photographs it from eye height in the game. `dev/prev.py` shows a painting before it is packed.

Never seen in mirrors: the water remembers the drowned city instead (job 1). The sky's own hills now live only in that mirror.

**The suns are baked in.** `dev/paint.c` (`SUN`) uses day: turn 112, height 20; dusk: 35, 7; night and boss: 160, about 45; mirrored on the Sunken Stair, like `render/moods.js`. The shader tells them apart by height. Change the sun there and the pictures must be painted again.
