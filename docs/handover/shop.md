# Handover: inside of the shop (Q3)
**State: DRAFT 1 waits for Jamie's yes in the shop chat. No detailing before it.** Nothing in `world/` or `art/` is changed.
- Source: `tools/drafts/shop_inside/`. `scene.mjs` is the layout (rooms, furniture, markers, walk blocks); `lib.mjs` the kit; `check.mjs` proves every marker can be walked to at every step; `bake.c` the light; `pack.py` + `page/` the 3D page; `still.py` pictures and a walker test.
- Rebuild: `node art/build.mjs`, then `node build.mjs ../../../build/geo OUT`, `node check.mjs OUT`, `gcc -O3 -march=native -ffast-math -fopenmp bake.c -lm -o OUT/bake`, `OUT/bake OUT 32`, `python3 pack.py OUT page`, copy `three.module.min.js` into `page/`.
- Steps: 1 Front Shop, 2 Back Workshop, 3 Upstairs, 4 Vault (below), 5 Gallery (x 15.6..43.4, z 3.4..45.6), 6 Crown. Door, Till, Customer and Queue1-3 never move.
- After the yes: (1) shop_plan.luau takes the markers from scene.mjs; (2) Shop1-6.luau become one building with parts added per step; (3) detail room by room at the maker's-board standard, Front Shop first.
- Known debts: draft counts triangles, not Roblox parts (budget 3500 a step not yet tested); not run in Roblox; the front's simple stand-in is not the front chat's model.
- Conflicts with DESIGN.md to settle with Jamie: steps 1 and 2 are now indoors, not the stool and the cart, so Ambrose must hand over the key in chapter 1.
