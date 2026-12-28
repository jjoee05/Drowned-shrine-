# Handover: the wand close-up ("the maker's board") — branch wandshop-shoplook
Owner: away PM chat. Jamie's brief (28 Dec 04:35, with a reference photo): when a player selects or inspects a wand they see it lying on a dark bench among a wandmaker's curios, "really hyper detailed modelling". Work until 14:00, always improving.
## Done
- `art/models/_still.mjs`: helpers (turned profiles with dense rings where they bend, wood figure, noise).
- `art/models/still_set.mjs`: still_board, still_burl, still_feather, still_ammonite, still_pinecone, still_lichen, still_sprig, still_anise, still_orb, still_censer, still_rose, still_card (pack `still`).
- `art/models/wandfine_set.mjs`: `wand_f_fine` (yew), 12.9k triangles, same axis, bone and slots as `wand_f` (pack `wandfine`).
- `world/Inspect.luau`: the stage, built 4x life size at (-2500, 60, 4000). Markers WandRest, InspectCam, InspectGrip, InspectTip. Groups Curios, Lamp, Sample (a stand-in wand: hide it in game).
## Half-done
- Only one fine wand exists. Nine to go (a, b, c, d, e, g, h, i, j), each keeping the character of its plain twin in `props_wands.mjs`.
- Nothing in the game shows the stage yet: needs a client module (camera to InspectCam, wand laid on WandRest at Scale, colours from the wand record) and calls from the panels.
## Next three steps
1. Critique loop on the picture: weakest are the desert rose (blobby), the burl (reads as a rock), too little sheen along the wand, planks too alike.
2. The other nine fine wands.
3. `src/client/WandInspect.luau` + ask the lead to add it to the client boot list and call it from wand select, craft reveal and the journal.
## How to look at it
`node art/build.mjs && ../bin/lune run world/build Inspect && node tools/render.mjs map Inspect --light night --fov 34 --size 1000x1000 --shot "board|-2500.6,90.4,4010|-2500.4,60,3999"`
(needs `playwright` resolvable: here `ln -s /opt/npm-tools/node_modules/playwright node_modules/playwright`, same for playwright-core). Do not commit `src/shared/gen/Models.luau` from this branch: the lead's build regenerates it.
## Known bugs
- The viewer only approximates Roblox. Glass, Neon and the spot light need checking in a real publish.
