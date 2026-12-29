# THE CREATURES (branch `wandshop-creatures`)

**READY d813baa: the shop cat and the crow.** Picture: `shots/creatures/cat_crow.jpg`. Our preview, never seen in Roblox.

NOW: the owl and the rat. Then dragon, unicorn, phoenix, troll, serpent, bark wight, walking tree.

## To the people chat, for the merge
- Two new bodies go up with yours: `assets/people/cat.glb.xz` (126,101 triangles, 12 MB unpacked) and `crow.glb.xz` (65,560 triangles, 3 MB). Unpack them as you do your own; `deploy.py` takes them as they are. No single mesh is above 20,000.
- **No pictures at all**: every colour is painted on the corners of the shape. Nothing to check for words or faces.
- Three small additions in your `client/ActorRenderer.luau`: `require(BeastRig)`; `BeastRig.new(...)` is asked before `Rig.new(...)`; `BeastRig.start()`. If the body is not there yet, the old model stands in.
- `BeastRig.start()` also brings the map's still cats, crows and rats (`Prop_cat_sit`, `Prop_crow`, `Prop_rat`) to life.
- Please look at the frame rate with several cats in view: 126,000 triangles each is my guess at what an Xbox Series S will stand, not a measurement. Tell me and I thin the coat.

## Finished
- cat: idle walk run sit sleep purr hiss, washing, yawning. `away_cat` 28 of 28, no paw slides.
- crow: idle walk hop fly takeoff peck preen caw. `away_crow` 32 of 32.

## Where the pictures came from
None used. Real animals were looked at on Wikimedia Commons to learn from; nothing copied into the repo.
