# Building a night mission (owner: missions; the shared parts below are ours, your mission is yours)
Files: `src/server/Missions/<id>.luau` (required, plus your own `_<id>_*.luau` helpers) and `src/client/Missions/<id>.luau` (optional). Nothing has to be registered: Night requires the server
module by id, MissionClient requires the client module by the same id. Full examples: `oak`, `wood`, `bridge`, `forage`. Shared: `_kit` (M), `_foes` (enemy brains), `_lines` (texts), `Combat`.

## 1. Server module
```lua
--!nonstrict
local Kit = require("./_kit")
local Foes = require("./_foes")
local function play(M)          -- runs in its own thread; yield freely; return the result when the job is done
	…
	M.prize = { success = true, materials = { serpent = 2 }, best = "Trapped in one ring" }   -- earned: safe whatever happens now
	M:home(30)                  -- "back to the lantern": waits until everyone is there, or 30 s
	return M.prize
end
local function finish(M, why)   -- only called when play did not return and M.prize is nil. why = "time" | "down" | "gone" | "error"
	return { success = false, materials = { moonwater = 1 } }     -- pay for progress kept in M.data
end
return Kit.mission({ id = "church", area = "Area_church", minutes = 7, play = play, finish = finish })
```
**You cannot hang the game**: a watchdog stops `play` when the night ends, everybody is down for 3 s, everybody left, or it errors. All actors, prompts, enemies, loops, held players and cues made through `M` are
cleaned up. So never write your own `task.spawn` loops or Instances outside `M`. But a *step* can still be boring to be stuck in: give every wait a way out (`M:waitFor(fn, seconds)`).

### M in one table
| | |
|---|---|
| people | `M:players()` `M:up()` (standing) `M:count()` 1–4 · `M:root(p)` `M:pos(p)` (chest) `M:feet(p)` `M:isUp(p)` · `M:nearest(v) → player, dist` |
| senses | `M:speed(p)` studs/s · `M:noise(p)` 0 still, ≈.35 walking (10/s), ≈1 sprinting or casting · `M:look(p) → dir, horizontalFov, fresh` from 10 Hz client reports · `player:GetAttribute("WandOut")` wand in hand |
| places | `M:marker(n)` (a missing marker gives a safe spot and one warning) `M:markers("Bell") → list` `M:has(n)` · `M:ground(v) → floor point` · `M:group("OakTop")` map group · `M:show(name, bool)` also for groups the world hid with `StartHidden` |
| things | `M:actor(model, cf, attrs, size?, name?)` · `M:anim(actor, state)` (only if it changes; `Actor.anim` restarts) · `M:step(actor, target, speed, dt, {look, turn, follow=false}) → distance left` one smooth step on the ground · `M:solid(cf, size)` · `M:part(cf, size)` |
| prompts | `M:prompt(cf \| vec \| part, {action, object, hold, dist, once}, fn(player)) → h`; `h.enable(bool)` `h.destroy()`. Your fn may yield. Ignored while the player is down or held |
| time | `M:every(dt, fn(dt))` until it returns false · `M:spawn(fn)` · `M:wait(s)` · `M:waitFor(fn, timeout) → value or nil` · `M:left()` seconds of night left |
| talk | `M:goal(step, vars)` objective line · `M:toast(key, "good"\|"bad"\|"info", vars)` · `M:say(speaker, key, {actor, mood, wait=1, raw=true})` · `M:choice(player or nil, {speaker, key or text, actor, choices={{id,text}}}, {timeout, default}) → id` always answers · `M:bars({{label,value,max,color}})` |
| juice | `M:fx(name, cf, params)` `M:sound(name, pos, params)` · `M:cue(kind, data)` all · `M:cueTo(p, kind, data)` · `M:keep(kind, data)` like cue, and also sent to whoever joins or respawns later (`keep(kind, nil)` forgets) |
| bodies | `M:hold(p, true, cf?)` pins somebody at a job (camera stays free), `M:hold(p, false)` · `M:push(p, velocity, seconds)` · `M:warp(p, cf)` · `M:hurt(p, n, fromPos, {source=enemy, noward, tick, sure})` |
| pay, memory | `M:give(mat, n, p)` into a bag now (four slots; false = full) or `result.materials` at the end, never both · `M:flag(k, v)` persistent · `M:ally("unicorn", "kind"\|"wronged")` read by the finale · `M:award(p, title)` for the certificate · `M.flags` `M.data` `M.ctx` (docs/PAYLOADS.md: `mercy`, `level`, `hushedWands`…) |
| dice | `M:rand(a,b)` `M:int(a,b)` `M:pick(list)` `M:shuffle(list)` |

Texts: do not edit `_lines.luau`; add yours at load: `Kit.Lines.text.church = { goals = { bells = "…" }, serpent_wakes = "…", greet = { "one of", "these" } }`. `{name}` is filled from vars. `M:toast("serpent_wakes")` looks in your mission's table.

## 2. Client module
```lua
return function(C)              -- C is cleaned up when the mission ends
	C:on("bell", function(d) … end)               -- hears M:cue / cueTo / keep
	C:frame(function(dt, t) … end)                -- each frame, after the camera; t = server time
	local release = C:grab({ "Cast", "Ward" }, function(action, down, held) … end)   -- the triggers are yours (casting is off) until release()
	C:send("pull", { q = 0.8 })                   -- → M:on("pull", function(player, payload) … end). VALIDATE type, range, distance and rate there
end
```
`C:me()` root · `C:eye() → pos, dir` · `C:aimingAt(pos) → cosine` · `C:rig(actor)` (bones: `rig:boneCF("Head")`) · `C:drive(actor, fn(t) → CFrame)` exact motion by formula · `C:turnGroup("OakTop"):set(transform)` moves a big map group locally ·
`C:part{…}` `C:keep(x)` · `C:sound` `C:fx` `C:shake` `C:rumble` · `C:hint("Cast", "Pull!")` · `C:ui("hush"|"beat"|"swing"|"dial"|"pull", opts)` instruments, see `Missions/_ui.luau` (`C.Ui.stage()` + `UI/Theme` for your own) · `C.Draw` strokes of light, `Draw.ground`, `Draw.warn`, `Draw.bolt`.
Send **times, not frames**: `M:cue("beat", { t = workspace:GetServerTimeNow() + 1 })` and let the client animate towards `t`. For a motion worked out on the server send a table of samples (see `oak_fall`).
Cues every client understands already: `push` `slow {k,time}` `warp` `shake {k,time}` `look {at,time}`.

## 3. Combat (server/Combat.luau)
```lua
local e = Combat.enemy(actor, { hp = 90 * Combat.scale().hp, radius = 3, height = 5, stagger = 40,
	zones = { { name = "wound", off = Vector3.new(0, 9, -4), r = 2.2, mul = 2, bone = "Wound" } },   -- off is the server's idea, bone is where the client sees it
	onHit = function(e, info) end,      -- info = { by, dmg, zone, charge, charged, parry, at }
	onStagger = function(e) end, onDeath = function(e, info) end })
e.filter = function(e, n, info) return if info.zone then n else n * 0.2 end   -- change or veto damage
e:hurt(n, { by = player }) · e:stun(seconds) · e:stunned() · e:remove() · e.hp e.max e.alive
```
- `thing = true` (no hp) makes anything answer to spells: bells, ropes, ballista locks → `onHit`.
- Never hit without a warning. `Combat.slam{ owner=e, at, r, time=1, dmg, push, shape="ring"|"line"|"cone", dir, len, width }` warns on the ground, waits, hits. `Combat.tell(actor, { time, kind="melee"|"bolt" })` = the glint that tells people when to raise the ward; then check reach and call `M:hurt`.
  `Combat.bolt{ from, to|dir, speed, dmg, r, color, owner=e, drop }` flies, can be warded, dodged, parried back at its owner. Warnings ≥ 0.6 s; ≥ 1 s for anything above 20 damage.
- `Combat.turn(player, e, seconds)` → is it this enemy's turn to attack? Ask before every wind-up: it stops mobbing (1 at a time solo, 2 in company).
- `M:hurt` returns "hit" | "ward" | "parry" | "dodge" | "none". One blow never takes more than 34 of 100, and there is 0.75 s of grace after it. `tick=true` for fire, cold (small numbers, no grace).
- `Combat.scale()` = `{ n, hp, count, dmg }` for 1–4 players. `Combat.onCast` / `Combat.onParry` signals. `Combat.setActive(false)` in a mission without fighting (or `combat = false` in the definition): then casting does nothing.
- Ready-made enemies: `Foes.wave(M, spots, { { "wight", 2 }, { "hushed", 1 } }, { hp = 1, noTarget = fn }) → list`, `Foes.waitClear(M, list, 90)`; kinds and how to add one: header of `_foes.luau`.

## 4. Tests without Roblox (mandatory)
`tools/tests/missions_mock.luau` is a server with virtual time: a six-minute mission runs in well under a second on the real map (`build/maps/<Area>.json`).
```lua
local T = require("./missions_util")
T.case("church solo", { map = "Area_church", players = 1, seed = 3, answer = function(q) return "free" end }, "church", function(W)
	W.bot(W.players[1], function(p)
		W.goTo(p, W.markers.Bell1, 12)          -- walk (yields)
		W.use(p, "Ring")                         -- nearest prompt whose action/object matches; walks there, holds, triggers. false = none
		W.lookAt(p, W.markers.Altar.Position)    -- view report    W.input(p, "pull", { q = 1 })  MissionInput
		while W.fight(p) do end                  -- shoots the nearest enemy, wards now and then
	end)
end, function(r, W) T.ok(r.success, "wins") end)
T.done()
```
`table.insert(W.listeners, function(player, remote, ...) end)` hears every remote (react to cues like a client would) · `W.leave(p)` · `W.hp[p] = 0` knocks out · `W.mod.live.data` your M.data · extra argument prints objectives: `lune run tools/tests/missions_church "" talk`.
A case fails on any warning, thread error, bad remote payload, empty text, bar or prompt left behind, or player left pinned. Test at least: 1 player winning, 3 winning, a careless run, nobody doing anything, all down halfway, somebody leaving at the worst moment.

## 5. House rules
Warn → act → react → rest. One verb at a time, taught by the objective line. Something must surprise, something must be funny, one choice must matter later. Solo must always work: a job for two has a slower way for one (`oak`: two on the saw, or both hands). `M.ctx.mercy` (0–3 lost tries) makes things kinder.

## 6. One button (night chat, 28 Dec): use this for every new night job
`oak` has its own; `wood bridge glade church cliffs` and the last beat of `dragon` share `Missions/_point` (server and client halves; headers explain every field).
- Server: `local P = Point.new(M, { reach, hit = fn(player, target, wand, seq) → table | nil, ground = fn, press = fn })`, `P.put(id, { actor | at, up, r, kind, on, reach })`, `P.lift(player, id)` (it floats after his wand), `P.fly`, `P.free`.
- Client: `local P = require("./_point")(C, { pick, feel, sure, ground, nothing, hold, wide })`. `feel` runs on the frame the spell lands, before the server has heard of it.
- `shared/NightWand`: what the made wand does (`force 0..1`, `rate`, `wide`, `neat`, `stray`, `steady`, `trick`), and one line about it per job. A new job adds its lines to TRICK and WAY.
- `Night.tour(player, id)` plays any job for one player at any time and leaves nothing in the save. Tests: `night_tour`, `missions_<id>`; wands to test with: `tools/tests/night_wands`.
- `art/models/_photo.mjs`: `photo(model, {skin, slots, tile, keep})` puts a photograph on a creature's limbs, grain along each limb. `tools/night_places.luau`: the places with their creatures in, for `tools/render.mjs`.
