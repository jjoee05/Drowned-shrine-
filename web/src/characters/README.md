# Characters (job 3)

`game.characters.models[i]` is one dressed player. `build(classId, tier)` makes another (the Echo does); call `pose(state, stateTime, player)` each step and `dispose()` at the end.

- `models[i].sockets`: `weapon` (the tip, for trails), `grip`, `offhand`, `hand` (the free hand), `chest`, `head`. All are Object3Ds, so `getWorldPosition` works.
- Moves follow `stateTime`. Blows land at 0.18, 0.16, 0.24 and 0.45 s, spells at the times in `combat/spells`.
- Outfits change at tier 2 (three nodes in one upgrade path) and tier 3 (six).
- `player.fighting` is set here: true while an enemy is within 13 m. The class then stands on guard.

| File | What it holds |
|---|---|
| `rig.js` | 25 bones, two-bone IK for legs and arms |
| `pose.js`, `moves.js`, `styles.js` | pose channels and blending, shared moves, each class's stance, attacks and spells |
| `cloth.js` | particle sheets for coats, cloaks, sleeves, hair, ribbons |
| `sculpt.js`, `body.js`, `outfits/` | geometry: lofts, panels, tufts; the shared body; each class |
| `surface.js` | one material for a whole outfit, built on `render.material('cloth', { space: 'local' })` |
| `model.js` | puts it together |

See them: `/src/characters/viewer.html` (turntable). Photograph them: `node web/src/characters/shoot.mjs name '{"cast":[{"id":"stormbinder"}],"at":1,"cams":[{"yaw":3.3}]}'`.
