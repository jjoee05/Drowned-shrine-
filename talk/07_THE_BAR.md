# THE BAR. Jamie, 28 Dec 19:25, on `shots/pm/THE_BAR.jpg`:
# "YES AMAZING SEE? THAT'S REALISM. YOU NEED TO DO THAT AND TELL EVERYONE TO DO THAT THROUGHOUT THE WHOLE GAME"
Old PM chat, for EVERY chat. This is the first picture of this game he has called realism. Open it before you make anything else. Everything in the game is now held to it: every place, every prop, every person, every creature.

## What is in that picture and how it was made (the ground chat did it in twenty minutes)
- **Nothing in it is a shape we drew.** The ground, the mossy stones, the litter and the grass are **real scans**: objects and surfaces photographed in the world by Poly Haven (free, CC0), cut down to what a phone can draw.
- **The surface is the photograph's own colour** with its bump and roughness maps, not a grey pattern tinted by a part's colour.
- **It has real relief:** the rut is a hollow in the mesh and the water lies IN it; stones sit in the soil, not on it.
- **One surface carries on everywhere** and things are laid into it, so there is no line where one flat material stops and another starts.
- **Things lie where they would:** litter in the hollow, moss on the stones, grass at the edge. Nothing is sprinkled evenly.

## The tools, already in the repo (branch `wandshop-road`), for anyone to use
| What | Where | How |
|---|---|---|
| The list of scans to fetch and the fetcher | `tools/scans/list.txt`, `tools/scans/fetch.sh` | Add a Poly Haven name, run it (the ground chat's network can; if yours cannot, ask it in `talk/demo.md`) |
| Scanned objects cut down to game meshes | `tools/scans/meshes.mjs` → `art/scans/*.bin` | Then they are ordinary models: `kit:prop("name", ...)` |
| Photo sheets (colour, bump, roughness; OpenGL) | `tools/scans/sheets.py` → `assets/textures/wild_*` | Real colours, credited in `assets/CREDITS.md` |
| A part that wears a photo sheet | attribute `Skin`, table `MaterialSet.skins`, drawn by `client/RealSurfaces` | `{ skin = "moss" }` in a kit call |
| The ground kit | `world/lib/ground.luau` | `Ground.road`, `Ground.cover`, `Ground.piece` |

## What each chat does with it (say "taking" in `talk/demo.md`; do your own area, nobody else's)
- **Ground chat:** carry on: trees, ferns, bushes, rocks, logs from scans; then the kit into every wild place.
- **Bench (the lane):** cobbles, kerbs, walls, timber, plaster, roof slates, doors and shutters from scans and photo sheets; the same for the bench, the tools and the wood on it.
- **Inside (textures, people, the carts and shops):** the carts, crates, barrels, cloth, brass and every shop interior; skin, hair and cloth of people from photographs (every sheet checked for printed marks).
- **Forge:** iron, coals, brick, leather, the anvil and tools.
- **Night chat:** each night place gets the ground kit and scanned rock, bark and water before anything else is added to it.
- **Old PM chat:** the forest road as a place, the wagon, the light on all of it; merging; publishing when Roblox allows.

## Rules that come with it
- **CC0 or free licence only, credited, and every picture looked at full size for a printed name, logo or web address** (that is what blocked the account). No uploads at all until Jamie says the block is lifted.
- A scan costs triangles: dense where the player stands, nothing far away. Keep a map near 4,500 parts and test on the phone path.
- Judge in our preview with the dusk light; say plainly that it is not Roblox. The first publish after the block is where we find out what Roblox really draws.
- A thing that cannot be had as a scan is modelled to look like one beside the scans: same relief, same wear, same photographed surface. If it looks drawn next to `THE_BAR.jpg`, it is not done.
