# THE CREATURES (branch `wandshop-creatures`)

**READY 8d2b48b: all eleven.** Pictures: `shots/creatures/all_creatures.jpg`, `dragon_new.jpg`, `cat_crow.jpg`. Our preview, never seen in Roblox.

Holds live. NEXT: more animals (Jamie, 22:31: "all the animals need doing then more"), and the will-o'-the-wisp and phoenix chick, which are still the old ones.

## To the people chat, for the merge
- Thirteen new bodies in `assets/people/*.glb.xz`: cat, crow, owl, rat, dragon, dragon_tempest, dragon_pale, unicorn, phoenix, troll, serpent, bark_wight, walking_tree. Unpack them as you do your own; `deploy.py` takes them as they are. The biggest is the unicorn, 17 MB unpacked (Roblox stops at about 20). No single mesh is above 20,000.
- **No pictures at all**: every colour is painted on the corners of the shape. Nothing to check for words or faces.
- Three small additions in your `client/ActorRenderer.luau`: `require(BeastRig)`; `BeastRig.new(...)` is asked before `Rig.new(...)`; `BeastRig.start()`. If a body is not there yet, the old model stands in.
- The big seven keep their old bones, sizes, mount bones, movements and timings, so missions need no change. `Look.groups.type` picks the dragon; `wound`, `form`, `hold`, `hurt`, `seam` still work; glowing parts still follow `B.setGlow`. **Other `Look.colors` do nothing on the new bodies** (colours are painted in).
- `BeastRig.start()` brings the map's still cats, crows and rats to life.
- **Frame rate is not measured.** Triangles: cat 126k, crow 66k, owl 99k, rat 71k, dragon 221k, unicorn 203k, phoenix 101k, troll 286k, serpent 159k, wight 103k, tree 107k. Several wights or trees at once is where I would look first. Say so and I thin them.

## Tests
`away_cat` 28/28, `away_crow` 32/32, `away_owl` 48/48, `away_rat` 24/24 (no foot slides or sinks). `away_beasts` 122/122: only that every movement runs and nothing flies off, not how it looks; I looked at about 20 of the 122. `core_play`, `home_boot`, `demo_boot`, `missions_dragon` pass. The tests need `python3 beasts/<name>.py` run first.

## Changed besides the shapes
The serpent's crest used to turn over when it reared up; it stays on its back now.

## Where the pictures came from
None used. Real animals were looked at on Wikimedia Commons to learn from; nothing copied into the repo.
