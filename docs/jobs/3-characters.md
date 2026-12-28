# Job 3: Characters and animation
**Folder:** `web/src/characters/`. **Branch:** `job/3-characters`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve: see "The standard" there.

Players look at these backs for ten hours. They must be beautiful from behind.

1. **One shared skeleton** of about 25 bones, skinned meshes built in code, realistic proportions (about 7.5 heads tall) and layered clothing. No capsules, no blocky limbs.
2. **Four classes** from the table in DESIGN.md. Each must be recognisable as a black shape at 20 m. Include face or mask, hair, belts, fastenings, worn edges and glowing magic details.
3. **Cloth and hair:** simple bone-chain physics for coats, cloaks, robes and braids. Stable at 30 fps, no clipping through legs when running.
4. **Animation in code:** every state in CONTRACTS.md, with weight: anticipation, strike, follow-through. Blend in about 0.1 s. Feet planted by two-bone IK on slopes. Lean into turns. Idle breathing and a unique idle per class.
5. **Weapons** as separate meshes with a trail attachment point: expose `models[i].sockets` with `weapon, hand, chest, head`.
6. **Upgrades** visibly change the outfit at three tiers.

Traps: animation must follow `stateTime` so it matches hit timing from job 4. Agree on: attacks connect at 0.18, 0.16 and 0.24 s for the three combo hits, and 0.45 s for heavy. Budget 25k triangles and 6 draw calls per character. Make a turntable at `web/src/characters/viewer.html` for checking all four.
