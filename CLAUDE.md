# The Drowned Shrine: read this first

A two-player split-screen fantasy game for Xbox Series S, built in Three.js by several Claude sessions at once. Two brothers own it. One session is the project manager (PM). You are probably one of the seven builders.

Read in this order: this file, `docs/DESIGN.md`, `docs/CONTRACTS.md`, then your own brief in `docs/jobs/`.

## Rules that stop us breaking each other's work

1. **Edit only the folder your brief gives you.** `web/src/core/`, `web/src/ui/`, `web/vendor/`, `docs/` and `tools/` belong to the PM.
2. Need something changed elsewhere? Add it to your pull request under "Requests for the PM". Until it lands, work around it inside your folder.
3. Work on the branch named in your brief. Commit small and push often. Open a pull request to `main` as soon as you have the first working improvement, then keep updating it. Never push to `main` or force-push.
4. Before every push: merge the latest `origin/main` into your branch, then run `node tools/check.mjs`. It must print PASS. If it fails because of your change, fix it before pushing. Never edit the check to make it pass.
5. Placeholder code in your folder is there to be replaced. Keep the exported functions and fields in CONTRACTS.md working, because other modules call them.
6. Split `index.js` into several files in your folder. Keep files under about 500 lines.

## Technical ground rules

- Plain ES modules with no build step and no npm packages. Import `three` and `three/addons/...` only; both are in the repo (r170, WebGL2).
- No network requests while playing. Textures, models and sounds are made in code, or are files you made yourself. Do not copy characters, art, music or names from other games.
- Run it with `node tools/serve.mjs`, then open http://localhost:8080. Useful addresses: `?scene=r1-l1`, `?scene=r1-boss`, `?test=1`. `window.__game` is the live game.
- `node tools/check.mjs --shots` saves screenshots to `shots/`. **Look at them.** Judge your work by what is on screen, not by the code.

## Performance budget (Series S, installed through Developer Mode)

An app installed this way gets only part of the console. Everything is also drawn twice, once per player.

- 60 fps goal at 1920x1080 total, never below 30. Resolution may scale down before effects are cut.
- Per player view: 250 draw calls, 350k triangles. Use InstancedMesh for anything repeated.
- One shadow-casting sun, 2048 map. At most 4 other dynamic lights in view, none with shadows. Fake the rest with emissive and sprites.
- No new objects or arrays per frame in hot loops. Pool particles, projectiles and vectors.
- Dispose of geometry, materials and textures in `unload()`.
- The headless check has no graphics card, so its frame rate means nothing. Report draw calls and triangles from `game.render.renderer.info` instead, and never claim a frame rate you did not measure on real hardware.

## Quality bar

Finish fewer things properly. An item is done when it looks right in a screenshot, reads clearly from 3 metres on half a TV, works with a controller, survives restarting the level, and passes the check. In your pull request say what is done, what is not, and what you could not test.
