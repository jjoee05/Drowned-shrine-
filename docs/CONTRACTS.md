# Contracts (binding — if you need a change, note it in your report; do not edit other people's files)
Everything is Luau `--!strict`-friendly (use `--!nonstrict` if strict fights you). Tabs, no external packages.
Requires: same tree → relative string (`require("./Foo")`). Across trees → `require(game:GetService("ReplicatedStorage").Shared.Foo)`.
NEVER yield at module load except WaitForChild. No infinite loops without task.wait. All connections cleaned up when their thing ends.
Pure logic modules must not touch Roblox globals at load, so that Lune can test them.
## Trees (Rojo)
`src/shared`→ReplicatedStorage.Shared · `src/server`→ServerScriptService.Server · `src/client`→StarterPlayer.StarterPlayerScripts.Client
`world/*.luau` run at BUILD time in Lune and become ServerStorage.Maps. `art/models/*.mjs` become GLB packs + `src/shared/gen/Models.luau`.
## Boot
`server/init.server.luau` requires each module in `server/` listed in it and calls `.init()` then `.start()` if present. Same for `client/init.client.luau`. Owner: lead.
Each client module (except Anim/*) returns a table with optional `init()`, `start()`.
## Net (`Shared.Net`) — see file. `Net.fire(plr,name,...)`, `Net.all(name,...)`, `Net.send(name,...)` (client→server), `Net.on(name,fn)`.
Names and payloads are listed in `Shared/Net.luau`; add nothing without listing it in your report.
## State (`server/State.luau`, `client/ClientState.luau`) — the one replicated table; shape in `Shared/Types.luau`.
Server: `State.data` (read), `State.patch({key=value,...})` (shallow merge; use `State.NIL` to clear), `State.changed:Connect(fn(patch))`.
Client: `ClientState.data`, `ClientState.changed:Connect(fn(patch))`. UI must render from state, not guess.
## Actors — every person/creature
Server creates an invisible anchored Part tagged `Actor` (use `Shared.Actor.spawn(model, cf, attrs)`), parented in workspace.Actors. Attributes:
`Model` (key in Models), `Look` (JSON string: {groups={slot=option}, colors={slot="#hex"}, scale=1}), `Anim` (state name), `AnimT0` (workspace:GetServerTimeNow()),
`LookAt` (Vector3 or nil), `Mood` (string), `Speed`, `Tells` (comma list), `Aim` (Vector3), plus free ones a model's Anim documents.
Server moves the part's CFrame (≤ 20 Hz). Client `ActorRenderer` builds a Rig, smooths position, and calls the Anim module each frame. The part is at the FEET,
facing −Z. Players' own characters are drawn the same way (model `apprentice`) by ActorRenderer from their HumanoidRootPart.
## Rig (`Shared/Rig.luau`) and Anim (`client/Anim/<model>.luau`)
Anim module = `function(rig, s, t, dt)`; `s` = {anim, animT (seconds in this anim), speed, lookAt (Vector3? world), aim, mood, tells={[name]=true}, attr=function(name), root=CFrame, seed}.
Set `rig.pose[boneName] = CFrame` (rotation/offset about that joint, in the parent's space; rest = identity). Purely mathematical: only CFrame/Vector3/math. Blend: ease between
anims yourself with `rig:blend(bone, targetCFrame, alpha)`. `rig.mem` is a scratch table. Anim names all humanoids support: idle, walk, run, talk, nod, shake, think, wave, offer, take,
flick, laugh, angry, nervous, cast, hurt, down, sit, work, bow, point.
Pieces: `rig:setColor(slot, Color3)`, `rig:showGroup(slot, option)`, `rig:pieces(slot)`.
## Models (`art/models/*.mjs`)
See `art/lib/kit.mjs` header. Studs, feet at y=0, facing −Z, +X is the character's RIGHT. Bones have a rest joint position and identity rotation. Each piece hangs off one bone.
`npm run art` builds packs + gen/Models.luau (also checks budgets). Pieces have a `shape` fallback (Ball/Block/Cylinder) used if the mesh upload is unavailable: choose sensibly.
## Maps (`world/<Name>.luau`) — see `world/lib/Kit.luau` header
Module returns `function(Kit) return Model end`. Street/Shops share one space: street surface y=0, runs along X between z=−34 and z=0; the shop plot is x −45..45, z 0..95, facade on z=0 facing −Z.
Stages 1–2 stand on the pavement (z −10..−1) in front of the boarded-up shop facade. Night areas are built at the world offset `Kit.offset(name)`.
Markers: `kit:marker(name, cframe)` (invisible parts in Model.Markers). Colliders: visible parts collide by default; `kit:prop` pieces do not (add `kit:solid`).
Required markers — Street: PlayerSpawn1-4, QueueStart, QueueEnd, NightBoard, TansySpot, PipSpot, BrackSpot, HollowEnter, WalkA1..WalkA6 (passers-by loop).
Every Shop: Till (shopkeeper stands), Customer (customer stands, faces Till), Queue1-3, Door, Bench (crafting station), Bench2-4, Stock1-6 (where wands show), CertSpot, Catalogue, PaperSpot, Bell, HollowSpot, AmbroseSpot, SpawnShop1-4;
Shop4-6 also Vault, Mirror, FittingRoom, Raid1-4; Shop6 also Balcony1-4, FinaleHollow, Skeleton.
Every Area: Arrive1-4, Exit (the lantern), plus mission markers listed in world/lib/Kit.luau.
## Interaction
Server makes ProximityPrompts with `Shared.Prompt.make(part, {action="Ring", object="Opening bell", key="…", hold=0}, fn(player))` (Style Custom; the HUD draws it). `Prompt` handles gamepad X / E / tap.
## Assets
`Shared/gen/Sounds.luau` (sprite regions + music keys; `client/Audio.luau` plays: `Audio.play(name, posOrNil, {pitch,vol})`, `Audio.music(name)`), `Shared/gen/AssetIds.luau` (written by deploy; may be empty → fallbacks must work).
FX: `client/FX/init.luau`: `FX.play(name, CFrame|Vector3, params)`; server fires `Net.all("FX", name, cf, params)`. Atmosphere: `client/Atmosphere.luau` `Atmosphere.set(key)` keys: Dawn, Day, Closing, Night, Finale, Area_*.
