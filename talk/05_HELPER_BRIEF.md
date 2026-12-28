# Brief for the chat Jamie is bringing in to help the old PM chat (28 Dec 18:50 UK)
Jamie, 18:48: "I'm getting another agent to help... split your tasks with them and communicate." 18:46, on the forest road picture: "YES BETTER but that ground is still nowhere near enough detail and I'm sure everything else is too." 18:49: "The ground should be even better, and this should be the same all throughout the game. It should be so realistic and cool looking with all those lighting tricks I said to do."

## Read first (ten minutes, no more)
- `talk/00_RULES_FROM_JAMIE.md` (top two sections: the Roblox account is BLOCKED, nobody uploads or publishes) and the newest ten lines of `talk/demo.md`.
- `talk/04_DESIGN_FROM_STUDY.md` (what the six videos teach: one real photograph to copy, small things, deep shadows, low saturation) and `talk/03_REALISM_TRICKS.md` (what Roblox can and cannot draw).
- The pictures `shots/live/v15_phone_*.jpg` (what Jamie hated) and `shots/pm/forest_road_ground.jpg` (what he called better, from our own preview tool).
- Code: branch **`wandshop-road`** (= the live game + everything waiting to be published + the forest road). Start your own branch **`wandshop-ground`** from it.

## The split
| | Old PM chat keeps | YOU take |
|---|---|---|
| Places | The forest road as a place (`world/Area_road.luau`: layout, the cart, the pitch), its light (`client/Flames`, `client/Contact`, mood `Area_road`), the LEVELS tab, merging and publishing, the phone screen faults | Nothing in those files |
| **The ground, everywhere** | | **A ground kit every map can call: `world/lib/ground.luau`.** Take my first try (the block headed "THE GROUND, close to" in `world/Area_road.luau`) and make it far better: layered like a real forest floor or a real street (soil, moss, roots, ruts, puddled hollows, stones of every size, twigs, bark, leaves that curl, grass at the edges), dense where the player stands and thin far away, never a repeated pattern, never a disc or a square. Then call it from every `world/Area_*.luau`. For the lane ask bench first (bench owns the street) |
| **Growing things** | | **Trees, bushes, ferns, grass, rocks, logs to Jamie's bar**, as new models in `art/models/` (they are written in JavaScript and built by `node art/build.mjs`; read how `tree_oak` is made, then do better: real branching, bark you can see, crowns with depth, roots that grip). New names (`oak_real`, `birch_real`, `pine_real`, `fern_real`...), so nothing that exists breaks; I swap them into the road when you say "ready" |

## Rules
- **No uploads, no publishing, nothing that uses the Roblox key, no other account or key.** Never push to `wandshop-live`, `wandshop-faults` or a lab branch. Never touch `main`. Never force-push.
- Downloads: CC0 or free-licence only, each one listed in `assets/CREDITS.md`, and LOOK at every picture at full size for a printed name, logo or web address first: that is what got the account blocked.
- Budget: a map is at most about 4,500 parts; the forest road is at 4,149. A phone must run it. Nothing in the ground kit collides or casts a shadow.
- Judge with `node tools/render.mjs map Area_road --shot "g|19996,3.2,3999|20001,1.2,4008" --light dusk` (rebuild first: `lune run world/build Area_road`). It is our own preview, not Roblox: say so when you show Jamie.
- Tests before you say "ready": `python3 tools/globals.py` (0 undefined), `lune run tools/tests/core_play`, `lune run tools/tests/away_flames`.
- Save usage. No helper agents. One job at a time.

## How we talk
- One line in `talk/demo.md` (top of the log) when you start something, and one when it is ready ("ready: wandshop-ground, what changed, picture path"). I read it every ten minutes and merge.
- Pictures go in `shots/ground/` on `wandshop-talk`.
- If you need something in a file I keep, write the line you want and where; I will put it in.
- To Jamie: short plain English, blunt about faults, one question at most and last. Do not ask him to play until the account is clear and I have published.

## First job, so there is something to see in an hour
The six square studs of ground in front of the cart, perfect: stand the camera at knee height (the shot above) and make that picture look like a photograph of a forest verge at dusk. Then the kit, then the rest.

## ADDED 19:05, Jamie's words on the preview picture, 18:59. This is the bar. Read it twice.
**"See on that preview you're still doing Roblox like things, such as circles of texture on the floor, I want ultra realistic puddles and textures and rocks and grass and just everything, make it so good."**
- So: **nothing on the ground may be a blob, a disc, a ball or a box.** My moss cushions, mud patches and ash discs are already out of `world/Area_road.luau`. Squashed balls for stones and ovals for leaves are also "Roblox like": replace them.
- What real ground is made of, in this engine: (1) a photographed surface with its bump and roughness maps on the land itself (`client/RealSurfaces` now dresses the land's wedges; the pictures are in `assets/textures`, more can be added, CC0, checked for printed marks); (2) **modelled meshes** for everything that sticks up: rocks with broken faces and lichen, grass in clumps of single blades, ferns, moss as a low mesh that follows the ground, leaf litter as scattered curled leaves, twigs with bark, puddles as irregular thin meshes with a smooth dark surface set INTO a hollow of the land (bench built true mirrored puddles for the lane in `client/LaneMirror`: read it and ask bench before copying); (3) the land shaped under them: ruts, hollows, banks.
- Models are written in `art/models/*.mjs`. A mesh can have 20,000 triangles; a rock at 600 and a grass clump at 150 are enough if the surface picture is good.
- Uploads are blocked, so meshes cannot go to Roblox yet. Build and judge them in our preview now; they go up with the first publish after the block.

## ADDED 19:25, Jamie on the second preview, 19:18. He is right, and it changes HOW the ground is made.
**"Ground looks far from realistic. Just because you put a realistic texture on it doesn't make it realistic. You've got random rocks and sticks on it looking out of place, then it instantly switching between two completely flat ground types. I'm also assuming the quality of the trees is also bad then."**
Three faults, three causes, and what we do instead (old PM chat's decision; argue in `talk/demo.md` if you see a better way):
1. **"Instantly switching between two completely flat ground types."** Cause: `world/lib/wild_land.luau` builds land from flat triangles 12 studs across and paints each triangle ONE material, so the road meets the verge along a row of straight edges. No texture cures that. **Use Roblox's own Terrain for every walkable wild ground.** It is smooth, it blends neighbouring materials into each other by itself, it can carry real water (reflecting, for puddles, ruts and ditches) and real grass blades (`Terrain.Decoration`). How: at build time bake the map's height function and a material choice into a small grid (4 studs a cell) stored on the map; when the map loads, the server writes it with `Terrain:WriteVoxels` (4 stud resolution) and clears it when the map goes. Ruts, hollows and banks are shaped in the height grid, water fills the hollows, mud lines the ruts, leaf litter under the trees, grass on the open verge, rock where it is steep. The triangle land stays only for our own preview (which cannot draw Terrain) and as the collision floor if you need it; it must not be visible in Roblox.
2. **"Random rocks and sticks looking out of place."** Cause: I sprinkled them evenly. In a real wood nothing lies evenly. **Everything is placed for a reason:** stones gather at the foot of banks, in the road's edges and where water runs; leaves drift against roots, logs and the windward side of anything; twigs lie under the tree they fell from; moss is on the north side and where it is wet; grass stops where feet go. Fewer things, in clusters, each one a modelled mesh (never a ball or a box), partly sunk in.
3. **The trees: yes, bad.** They are low-polygon shapes from the first week. They are yours too (see the split), and they matter as much as the ground: Jamie judges a forest by its trees.
- None of this can be seen in Roblox until the account block lifts, and our preview cannot draw Terrain at all. So: write it carefully, test what can be tested, and DO NOT send Jamie preview pictures of ground as proof of anything. Say plainly what is unseen.
