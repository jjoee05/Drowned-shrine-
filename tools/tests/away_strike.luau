--!nocheck
-- lune run tools/tests/away_strike : the player's half of a fight (client/Combat, FightView, FightSounds) with real presses and a foe in front: a light, three in time, a heavy let go in the flash, too late, no focus, the ward; what is sent, drawn and heard. All cores. Owner: hands.
local process, R = require("@lune/process"), require("@lune/roblox")
local Stub = require("../uishot/stub")
local V3, CF = R.Vector3.new, R.CFrame.new
local bad, n = 0, 0
local function ok(c, what) n += 1 if not c then bad += 1 print("FAIL " .. what) end end
local function world(core)
	local W = Stub.new({ w = 1920, h = 1080, device = "gamepad" })
	local Signal = W.require("src/shared/Signal")
	local G = { sent = {}, fx = {}, snd = {}, struck = 0, speeds = {}, shakes = 0 }
	W.mods["src/shared/Net"].send = function(k, a, b) table.insert(G.sent, { k, a, b }) end
	W.mods["src/client/ClientState"] = { data = { wands = { w = { id = "w", core = core, rune = "none", wood = "ash", grade = 60, temper = 0, aff = { care = 0.5, precision = 0.5, power = 0.5, mischief = 0, luck = 0, nature = 0 } } } }, changed = Signal.new() }
	local eye = V3(0, 5, 0)
	W.mods["src/client/Camera"] = { mode = "play", uiMode = false, cframe = CF(eye), ray = function() return eye, V3(0, 0, -1) end, kick = function() end, push = function() end, shake = function() G.shakes += 1 end, punchFov = function() end, setFov = function() end }
	local C = { context = "play", device = "gamepad", pressed = Signal.new(), released = Signal.new(), down = {}, speed = function(k, v) G.speeds[k] = v end, rumble = function() end, setAssist = function() end }
	C.isDown = function(a) return C.down[a] == true end
	W.mods["src/client/Controls"] = C
	W.mods["src/client/Settings"] = { get = function() return true end }
	W.mods["src/client/Viewmodel"] = { play = function() end, stop = function() end, charge = function() end, glow = function() end, tip = function() return V3(0.4, 4.7, -1.5) end }
	W.mods["src/client/ActorRenderer"] = { live = {}, struck = function() G.struck += 1 end }
	W.mods["src/client/Feel/Me"] = { info = function() return { wandId = "w", hp = 100 } end, infoOf = function() return nil end, down = function() return false end, module = function() return nil end,
		sound = function(k, _, o) ok(o == nil or o.pitch == nil or o.pitch > 0.3 and o.pitch < 3, "a sound at an odd pitch: " .. k) table.insert(G.snd, k) end, fx = function(k, _, p) table.insert(G.fx, { k, p or {} }) end }
	local bolts = 0
	local function bolt() bolts += 1 local alive = true local z = { Size = 0, Color = 0 } return { p = {}, g = {}, im = {}, l = {}, e = {}, t = {}, move = function(at) ok(at.X == at.X, "a spell at no place") end, stop = function() if alive then alive = false bolts -= 1 end end } end
	W.mods["src/client/Missions/_draw"] = { color = function(c) return if type(c) == "string" then R.Color3.fromHex(c) else c end, ray = function() return nil end, bolt = bolt, stroke = function() return W.inst("Part") end, setStroke = function() end, free = function() end, folder = W.inst("Folder"), warn = function() return { set = function() end, stop = function() end } end }
	-- one foe, twelve studs away
	local at = { Guard = 1 }
	local foe = { Parent = true, Position = V3(0, 2, -14), CFrame = CF(0, 2, -14), attrs = { EnemyId = 5, HitR = 2, HitY = 3 } }
	function foe:GetAttribute(k) return self.attrs[k] end
	W.services.CollectionService = { GetInstanceAddedSignal = function() return Signal.new() end, GetInstanceRemovedSignal = function() return Signal.new() end, GetTagged = function() return { foe } end }
	W.services.HttpService = {}
	local me = W.services.Players.LocalPlayer
	local root = { Position = V3(0, 3, 0) }
	me.Character = { FindFirstChild = function() return root end }
	me.GetAttribute = function(_, k) return at[k] end
	me.SetAttribute = function(_, k, v) at[k] = v end
	W.services.Players.GetPlayers = function() return { me } end
	W.services.Players.PlayerRemoving = W.services.Players.PlayerRemoving or Signal.new()
	local X, View = W.require("src/client/Combat"), W.require("src/client/FightView")
	X.init()
	X.start()
	View.start()
	X.active = true
	G.X, G.W, G.C, G.at, G.foe, G.bolts = X, W, C, at, foe, function() return bolts end
	function G.press(a) C.down[a] = true C.pressed:Fire(a) end
	function G.let(a) C.down[a] = nil C.released:Fire(a) end
	function G.count(l, k) local c = 0 for _, e in l do if (type(e) == "table" and e[1] or e) == k then c += 1 end end return c end
	function G.last(k) for i = #G.sent, 1, -1 do if G.sent[i][1] == k then return G.sent[i] end end return nil end
	W.step(0.2, 1 / 60)
	return G
end
for _, core in { "none", "feather", "whisker", "unicorn_given", "unicorn_taken", "serpent", "phoenix", "dragon_cinder", "dragon_tempest", "dragon_pale", "whisker_given", "dragon_cinder_given", "dragon_tempest_given", "dragon_pale_given" } do
	local G = world(core)
	local W, X = G.W, G.X
	local st = X.stats()
	-- one light
	G.press("Cast") W.step(0.05, 1 / 60) G.let("Cast")
	ok(G.last("Cast") and G.last("Cast")[2].charge == 0, core .. ": a tap is a light")
	W.step(0.5, 1 / 60)
	ok(G.last("MissionInput") and G.last("MissionInput")[2] == "hit" and G.last("MissionInput")[3].id == 5, core .. ": it lands and says so")
	ok(G.count(G.fx, "artCast") == 1 and G.count(G.fx, "artHit") == 1 and G.struck == 1 and G.count(G.snd, "hit") == 1, core .. ": it is seen, heard and felt")
	-- three in time
	W.step(1, 1 / 60)
	local beats = {}
	for i = 1, 3 do
		G.press("Cast") W.step(1 / 60, 1 / 60) G.let("Cast")
		table.insert(beats, G.last("Cast")[2].beat)
		W.step(1 / st.rate + 0.04, 1 / 60)
	end
	ok(table.concat(beats, " ") == "1 2 3", core .. ": the rhythm: " .. table.concat(beats, " "))
	W.step(1.5, 1 / 60)
	-- a heavy, let go in the flash
	G.press("Cast")
	W.step(0.22 + st.charge + st.perfect * 0.5, 1 / 60)
	ok(X.reticle.charge == 1 and G.speeds.charge ~= nil and G.count(G.fx, "artGather") > 3, core .. ": it gathers, and is seen to")
	G.let("Cast")
	ok(G.last("Cast")[2].charge > 0.95 and G.last("Cast")[2].perfect == true, core .. ": let go in the flash: perfect")
	W.step(2.6, 1 / 60) -- the slowest needs that long to fly out of sight
	ok(G.speeds.charge == nil and X.reticle.charge == 0 and G.bolts() == 0, core .. ": nothing left hanging, " .. G.bolts())
	-- too late: a plain heavy
	G.press("Cast") W.step(0.22 + st.charge + st.perfect + 0.25, 1 / 60) G.let("Cast")
	ok(G.last("Cast")[2].charge > 0.95 and not G.last("Cast")[2].perfect, core .. ": too late is a plain one")
	W.step(1.2, 1 / 60)
	-- nothing left to give
	G.at.Guard = 0.02
	W.step(0.1, 1 / 60)
	local c0 = G.count(G.sent, "Cast")
	G.press("Cast") W.step(0.3 + st.charge, 1 / 60) G.let("Cast")
	ok(G.count(G.sent, "Cast") == c0 + 1, core .. ": no focus, only the light that began it")
	G.at.Guard = 1
	W.step(1, 1 / 60)
	G.press("Ward") W.step(0.3, 1 / 60)
	ok(G.last("Ward")[2] == true and X.reticle.warding, core .. ": the ward goes up")
	G.let("Ward") W.step(0.3, 1 / 60)
	ok(G.last("Ward")[2] == false and not X.reticle.warding, core .. ": and down")
	for _, e in W.errors do ok(false, core .. ": " .. string.sub(tostring(e), 1, 220)) end
end
do -- a friend's spell: out of the tip of the wand he is seen to hold, and no further than the one he duels with
	local G = world("phoenix")
	local W = G.W
	local tip = CF(1, 4, -2)
	local rr = { Position = V3(0, 3, -24) }
	local foe2 = { UserId = 72, Character = { FindFirstChild = function() return rr end } }
	local fr = { UserId = 71, GetAttribute = function(_, k) return if k == "Rival" then 72 else nil end }
	W.services.Players.GetPlayerByUserId = function(_, id) return if id == 71 then fr elseif id == 72 then foe2 else nil end
	W.mods["src/client/ActorRenderer"].rigOf = function(p) return if p == fr then { boneCF = function() return tip end } else nil end
	local seen = {}
	local D = W.mods["src/client/Missions/_draw"]
	local old = D.bolt
	D.bolt = function(...) local b = old(...) local mv = b.move b.move = function(at, d) table.insert(seen, at) mv(at, d) end return b end
	local n0, f0 = G.bolts(), G.count(G.fx, "castHit")
	W.fire("MissionCue", "bolt", { from = V3(0, 5, 0), dir = V3(0, 0, -1), speed = 40, color = "#ff8a30", charge = 0, who = 71 })
	W.step(1.6, 1 / 60)
	ok(#seen > 5, "his spell is seen: " .. #seen)
	if #seen > 5 then
		ok(seen[1].X > 0.4 and seen[1].Y < 4.6, `it starts at the wand: {seen[1]}`)
		local far = 0
		for _, p in seen do far = math.min(far, p.Z) end
		ok(far > -27 and far < -18 and G.count(G.fx, "castHit") == f0 + 1, `it ends at the other one: {far}`)
	end
	ok(G.bolts() == n0, "and is gone")
	for _, e in W.errors do ok(false, "friend: " .. string.sub(tostring(e), 1, 220)) end
end
do -- a touch too early, and let go at once: it still leaves the wand, and only once
	local G = world("feather")
	local W, st = G.W, G.X.stats()
	W.step(1, 1 / 60)
	local function casts() return G.count(G.sent, "Cast") end
	local n = casts()
	G.press("Cast") W.step(1 / 60, 1 / 60) G.let("Cast")
	W.step(1 / st.rate - 0.12, 1 / 60)
	G.press("Cast") W.step(1 / 60, 1 / 60) G.let("Cast")
	ok(casts() == n + 1, "not before the wand is ready")
	W.step(0.3, 1 / 60)
	ok(casts() == n + 2, "a quick tap a touch too early was lost: " .. casts() - n)
	W.step(1, 1 / 60)
	ok(casts() == n + 2 and G.X.reticle.charge == 0, "and nothing gathers by itself after it")
end
do -- what is taught, and when: the plain things first and on the first nights only, the fine ones from the second night on, nothing at all to an old hand
	local G = world("feather")
	local CS, View = G.W.require("src/client/ClientState"), G.W.require("src/client/FightView")
	local function on(day, phase) CS.data.day, CS.data.phase = day, phase or "Night" return table.concat(View.due(), " ") end
	ok(on(1) == "light heavy ward step", "night one: " .. on(1))
	ok(on(2) == "light heavy ward step beat perfect parry", "night two: " .. on(2))
	ok(on(5) == "beat perfect parry", "night five: " .. on(5))
	ok(on(20) == "", "an old hand: " .. on(20))
	ok(on(0, "Hall") == "beat perfect parry", "the ring: " .. on(0, "Hall"))
end
print(if bad == 0 then `away_strike: all good ({n} checks)` else `away_strike: {bad} FAILED of {n}`)
process.exit(if bad == 0 then 0 else 1)
