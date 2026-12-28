# Handover: inside of the shop (Q3)
**State (28 Dec 08:56 UTC): Jamie said YES to draft 1 at 08:28**, and rooms must open with the story. Work goes on in branch `wandshop-growth` (row SHOP in talk/gaps.md).
- Done there: `src/shared/ShopGrowth.luau` + `tools/tests/away_growth.luau`. Not wired into Economy/Game.
- **Waiting for Jamie:** (1) room order front, workshop, long hall, vault, upstairs, crown, to match the written story (this draft has upstairs 3, vault 4, gallery 5); (2) starting inside the shop on day one.
- Next, the same either way: front shop and workshop as ONE building with fixed markers, plain and tested first.
- A wake-up that finds `wandshop-growth` or this branch pushed in the last 12 minutes does nothing.
- Source: `tools/drafts/shop_inside/`. `scene.mjs` is the layout (rooms, furniture, markers, walk blocks); `lib.mjs` the kit; `check.mjs` proves every marker can be walked to at every step; `bake.c` the light; `pack.py` + `page/` the 3D page; `still.py` pictures and a walker test.
- Rebuild: `node art/build.mjs`, then `node build.mjs ../../../build/geo OUT`, `node check.mjs OUT`, `gcc -O3 -march=native -ffast-math -fopenmp bake.c -lm -o OUT/bake`, `OUT/bake OUT 32`, `python3 pack.py OUT page`, copy `three.module.min.js` into `page/`.
- Steps: 1 Front Shop, 2 Back Workshop, 3 Upstairs, 4 Vault (below), 5 Gallery (x 15.6..43.4, z 3.4..45.6), 6 Crown. Door, Till, Customer and Queue1-3 never move.
- After the yes: (1) shop_plan.luau takes the markers from scene.mjs; (2) Shop1-6.luau become one building with parts added per step; (3) detail room by room at the maker's-board standard, Front Shop first.
- Known debts: draft counts triangles, not Roblox parts (budget 3500 a step not yet tested); not run in Roblox; the front's simple stand-in is not the front chat's model.
- Conflicts with DESIGN.md to settle with Jamie: steps 1 and 2 are now indoors, not the stool and the cart, so Ambrose must hand over the key in chapter 1.
