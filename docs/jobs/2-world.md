# Job 2: World and levels
**Folder:** `web/src/world/`. **Branch:** `job/2-world`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve: see "The standard" there.

Build places people want to stop and look at.

1. **Terrain:** sculpted height per level with cliffs, paths and pools. `heightAt` must match the visible ground to within 5 cm. Blend grass, mud, rock and moss by slope and height.
2. **Foliage:** instanced trees with real branch structure and leaf cards, tall grass that moves in wind and bends around players, ferns, reeds, lilies, fallen petals. Fade out with distance.
3. **Architecture:** a kit of shrine gates, stairs, columns, bridges, lanterns, broken walls and half-buried machines with glyph seams. Bevel the edges. Build levels from the kit.
4. **Five places:** the home shrine, Lantern Marsh, The Sunken Stair, Hall of the Quiet Machine and The Moon Pool. Each has one unforgettable view, a readable path, two secrets and calm stretches between fights. A level takes 12 to 15 minutes.
5. **Placement:** 3, 3 and 4 puzzle sites using the type names in CONTRACTS.md, a clear 14 m radius for each, and 3 to 4 encounters per level. Home has at least 12 build rings and 3 raid paths.
6. **Life:** fireflies, birds, fish, drifting mist, waterfalls.

Traps: colliders must match what is seen, and players must never get stuck. Keep the boss arena flat and open with a 26 m radius. Use `game.render.material(kind)` from the start; job 1 will improve it underneath you.
