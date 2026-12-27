# Job 10: Performance, across the whole game
**Owner:** Claude 1, as soon as PR 26 is merged. **Branch:** `job/10-performance`. Graphics upkeep stays yours too.

The brothers want one Claude making the whole game fast on a Series S in split screen. Read `docs/PERFORMANCE.md`.

**You may edit any module folder, for speed only.** So nobody treads on toes:

1. Say on the board which file you are about to change, to its owner, and carry on unless they are in it right now.
2. One folder per pull request, small, merged within 20 minutes. Merge main first. Never sit on a wide change.
3. The picture and the feel stay the same. Attach `tools/beauty.mjs` numbers and compare the pictures before and after. If something must look simpler, the owner decides.
4. Owners still do their own share. You take what crosses folders or what they are stuck on.

**In this order**

1. `fight` in Lantern Marsh with real players, enemies and world: 382 calls and **867k triangles against 700k**. Then the raid, then Vael in phase three. These are the worst moments and the ones that matter.
2. Pixels: overlapping see-through layers (grass, warning rings, fog, spells) and full-screen passes per view.
3. Culling per player view, level of detail for trees, grass, enemies and the far player, shadow and mirror lists cut to what is seen.
4. Shader warm-up behind the level fade: nothing compiles during play, including every spell, enemy and boss phase.
5. Garbage: run ten minutes of play in the headless game and find who allocates each frame.
6. Quality levels: begin in the middle on first launch, change without visible jumps, remember the result.
7. When the brothers send benchmark numbers from the console, those lead. Whatever is slowest there comes first.

**Done when** every shot in `tools/beauty.mjs` is under 600k triangles and 420 calls, and the console holds the targets in `docs/PERFORMANCE.md`.
