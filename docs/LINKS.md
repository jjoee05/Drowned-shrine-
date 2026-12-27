# Links: who must connect to whom

The PM checks this table each time branches are combined. Owners: tick yours in a pull request note when it works in the combined game.

| When this happens | Sent by | Must respond |
|---|---|---|
| Puzzle solved (`puzzles:seal`, `puzzle:solved`) | 5 | 2 lights the gate seal and heals the land, 8 updates objectives, 9 plays the solve melody |
| Level gate opens (`exit`) | core | 2 opens it visibly, 8 tells both players, 9 |
| Enemy freed (`death`) | core | 7 pays essence and scrap once only, 4 draws the freed light, 8 shows the gain |
| Attack from off screen (`enemies:warn`) | 6 | 8 edge arrow, 9 positional sound |
| Parry, dodge, finisher (`parry`, `combat:slip`, `combat:finisher`) | 4 | 6 staggers, 8 flash on the bar, 9 |
| Named move (`spell:combo`) | 4 | 8 shows the name, 9 |
| Raid (`raid:start`, `raid:won`, `raid:lost`) | 7 | 1 raises and drains the Drowned Hour, 2 shuts and opens the gate, 8 wave and Heart health, 9 raid music |
| Upgrade bought | 7 | 4 changes the numbers, 3 changes the outfit at tiers 1, 3 and 6, 8 redraws |
| Boss phase | 6 | 1 shifts the light, 8 marks the bar, 9 changes the music, 2 changes the arena |
| Boss freed | 6 | 1 dawn, 2 water drops here and at home, 7 grows the shrine, 8 results screen |
| Player down or revived | 4 | 3 poses, 6 changes target, 8 shows it to the partner, 9 |
| Class chosen | 8 | 3 rebuilds the model, 4 swaps spells, 7 loads that class's upgrades |

One owner for each reward: **job 7 alone adds essence and scrap.** Others send events.

## Free projects worth using (checked by the PM, 21:45)

Only where they beat what we have. Copy just the files needed, keep the licence text beside them, convert offline, no new package at run time.

| What | From | Licence | For |
|---|---|---|---|
| 46 professional body animations: sword, roll, spells, jog, hits, idles | github.com/J-Ponzo/gltf-universal-animation-library (Quaternius) | CC0 | 3, 4 |
| 40 more body motions, plus dog, dragon, bird, fish, snake, spider rigs with animation | github.com/johnisking/free-3d-game-animations | CC0 | 3, 6, 2 (wildlife) |
| ez-tree: natural branch growth, many tree kinds, plus rock1-3.glb and three flower .glb files | github.com/dgreenheck/ez-tree, `src/lib`, `src/app/public/models` | MIT | 2 |
| Real recorded effects: impacts, ambience, magic, interface | github.com/facebookincubator/Meta-open-sound, `corpora/oculus-audio-pack/ogg` (read its ATTRIBUTION.md, take only CC0 ones) | CC0 / CC BY | 9 |
| 300 designed game sounds as code | github.com/maximilianfeix/plinkfx | CC0 sounds, MIT code | 9 |
| Photo-scanned paving stones: colour, normal, height, roughness, shade | github.com/struffel/PBR.ONE, `test/test-media/mat-paving-*.jpg` | MIT repository, from ambientCG | 2, 7 |

The texture files inside ez-tree are locked (Git LFS), leave those. Not taken: Jolt and Recast (our levels do not need them), extra post effects (they cost frame time).
