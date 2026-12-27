# Job 1: Graphics engine
**Folder:** `web/src/render/`. **Branch:** `job/1-graphics`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve: see "The standard" there.

You decide how the whole game looks. Everyone else uses your materials, so ship those first.

1. **Materials (first pull request, as early as you can):** `material(kind)` for all nine kinds, made from textures generated in code: colour, normal, roughness and ambient occlusion, tiling without visible repeats. Cache and share them. Use triplanar mapping for stone and ground so nothing stretches. `setMood` must never break shared materials.
2. **Light and sky:** a physical sky with sun, scattering and drifting clouds, and image-based lighting made from that sky. A stable shadow map that follows the players. Smooth 2 s changes between moods.
3. **Water:** planar reflections with ripples, depth colour, soft shorelines and foam. Export `createWater({size, level})` for world to use. Split screen doubles the cost: half-resolution reflections, updated for each view on alternating frames if needed.
4. **Atmosphere:** height fog, light shafts through trees, distance haze layers. A cheap volumetric fog at quarter resolution.
5. **Finish:** HDR pipeline per view, bloom on emissive only, ACES tone mapping, a colour grade per mood, subtle vignette, good edge smoothing. Ambient occlusion only if the budget allows.
6. **Quality scaler:** watch real frame time and step resolution, then reflections, then fog. Expose `quality` and `stats()`.

Traps: post-processing must respect each split-screen rectangle with no bleeding at the join. Check the join in a screenshot. Water must not reflect itself. Sun and fog are created by the world placeholder today; take them over and tell job 2 in your pull request.
