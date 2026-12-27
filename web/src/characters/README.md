# Characters (job 3)

`game.characters.models[i]` is one dressed player. `build(classId, tier)` makes another (the Echo does); call `pose(state, stateTime, player)` each step and `dispose()` at the end.

- `models[i].sockets`: `weapon` (the tip, for trails), `grip`, `offhand`, `hand` (the free hand), `chest`, `head`. All are Object3Ds, so `getWorldPosition` works.
- Moves follow `stateTime`. Blows land at 0.18, 0.16, 0.24 and 0.45 s, spells at the times in `combat/spells`.
- Outfits change at tier 2 (level 1 of either upgrade path), 3 (level 3) and 4 (level 6).
- `player.fighting` is set here: true while an enemy is within 13 m. The class then stands on guard.

- State `cannon`: both hands on two grips at 0.48 m apart, 1.08 m high, 0.5 m ahead. Set `player.recoil` to 1 and let it fall to 0 for the kick.
- Within 3.2 m of each other the pair turn to one another and their emblems wake. `puzzle:solved`, `raid:won` and `level:complete` raise both weapons.
- Four versions of each body, chosen just before each draw: full (own camera), about half (a partner within 5 m), light (beyond), and a rough one from `core/lod.js` for shadows and mirrors (1.6k to 2.6k). Worst pair, side by side at top tier: 65k triangles, 20 calls, everything counted.
- Cloth is laid out afresh each frame from the pose, never simulated point by point: carried by its bones, tilted by speed, turning, wind and gravity within a fixed angle, then pushed out beyond the body. It cannot tear, and the frame rate does not matter. All settings are described at the top of `cloth.js`. `node web/src/characters/cloth-test.mjs` plays every state for every class at uneven frame rates and prints how far the body shows through. `strip.mjs` photographs a move as a strip, `bench.mjs` times `update()` in the real game.

| File | What it holds |
|---|---|
| `rig.js` | 25 bones, two-bone IK for legs and arms |
| `pose.js`, `moves.js`, `styles.js` | pose channels and blending, shared moves, each class's stance, attacks and spells |
| `strikes.js`, `clips.js` | the big moves: combo, heavy, block, dodge. Bodies partly from CC0 movement (Quaternius), baked onto our pose channels, bent in time to combat's `at` |
| `feet.js` | which way the feet go: any direction of travel, turning on the spot, planted feet |
| `cloth.js` | sheets for coats, cloaks, sleeves, hair, ribbons |
| `sculpt.js`, `body.js`, `outfits/` | geometry: lofts, panels, tufts; the shared body; each class |
| `surface.js` | one material for a whole outfit, built on `render.material('cloth', { space: 'local' })` |
| `model.js` | puts it together |

See them: `/src/characters/viewer.html` (turntable). Photograph them: `node web/src/characters/shoot.mjs name '{"cast":[{"id":"stormbinder"}],"at":1,"cams":[{"yaw":3.3}]}'`.
