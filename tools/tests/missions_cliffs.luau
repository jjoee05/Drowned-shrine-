--!nocheck
-- lune run tools/tests/missions_cliffs   the last ember: carried, shared, handed to the wrong lamp-keeper, dropped, broken in half, reborn.
-- The real map's markers without its rocks (the mock walks on boxes, and this map is a wall): what is tested is the mission, not the footing.
local T = require("./missions_util")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local d = function(W) return W.mod and W.mod.live and W.mod.live.data or {} end
local function answer(o)
	return function(q)
		local ids = {}
		for _, c in q.choices do ids[c.id] = true end
		if ids.crack then return if o.crack then "crack" else "set" end
		local x = o.W and d(o.W)
		local wrong = x.keeper and x.keeper.wrong
		if ids.hold and o.check then return "hold" end
		if o.wise then return if wrong then "away" elseif ids.give then "give" else "no" end
		if o.trusting and ids.give then return "give" end
		if o.rude then return "away" end
		return "no"
	end
end
-- o: wise | trusting | rude, check, careless (never turns), choke (always closed), crack, drop, stand (stands on the nest)
local function play(W, o)
	o.W = W
	table.insert(W.listeners, function(p, name, kind, x) if name == "MissionCue" and kind == "cl_gust" then W.gust = x.t and x or nil end end)
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).phase do W.task.wait(0.1) end
			local cup = false
			local function hands(on) if on ~= cup then cup = on W.input(p, "cup", { on = on }) end end
			local function mind() -- what a sensible person does about the wind; true = busy with it
				local g, now = W.gust, 1000 + W.t
				if d(W).carrier ~= p then return false end
				if o.choke then hands(true) return false end
				if g and now > g.t - 1 and now < g.t + g.time then
					if o.careless then W.look(p, -g.dir) return false end
					W.look(p, g.dir)
					hands(now > g.t - 0.2 and d(W).air > 0.05)
					return true
				end
				hands(false)
				return false
			end
			while W.mod.live and not d(W).way and not d(W).lost do
				W.task.wait(0.05)
				if not W.alive(p) or not p.Parent then return end
				local x = d(W)
				if o.sit then W.task.wait(1) continue end
				if W.findPrompt("Breathe on it") and not o.cold then W.use(p, "Breathe on it", { timeout = 4 })
				elseif x.phase == "find" then
					if i == 1 then
						if W.findPrompt("Kneel") then W.use(p, "Kneel", { timeout = 10 }) elseif W.findPrompt("Take the ember") and not x.carrier then W.use(p, "Take the ember", { timeout = 10 }) end
					end
				elseif x.phase == "carry" then
					if not x.carrier then
						if not (o.dropper == i) and W.findPrompt("Take the ember") then W.use(p, "Take the ember", { timeout = 6 }) end
					elseif x.carrier == p then
						mind()
						local K = x.keeper
						if K and not K.done and not o.shy and (W.pos(p) - K.at).Magnitude < 60 then
							W.goTo(p, K.at, 8, 6, 0.3)
							if (W.pos(p) - K.at).Magnitude < 10 then
								local pr = W.findPrompt("Speak to")
								if pr and not W.talking then
									W.talking = true
									W.use(p, pr, { stay = true })
									W.task.wait(6)
									W.talking = false
								end
							end
						elseif x.leg < 12 then
							if not (x.heat < 0.55 and x.safe > 0 and not o.careless and (W.pos(p) - W.markers["Shelter" .. x.safe].Position).Magnitude < 6 and mind() ~= nil) then
								local to = W.markers["Climb" .. (x.leg + 1)].Position
								if W.goTo(p, to, if mind() then 4 else 8, 3, 0.25) and math.abs(W.pos(p).Y - to.Y) > 5 then -- a ladder
									W.task.wait(1.5)
									if p.Parent and W.alive(p) then W.put(p, to) end
								end
							end
						else
							W.goTo(p, W.markers.Nest.Position, 8, 6, 0.4)
							if (W.pos(p) - W.markers.Nest.Position).Magnitude < 9 then W.use(p, "Set the ember", { stay = true }) W.task.wait(2) end
						end
					else
						local g = W.gust
						if g then W.goTo(p, W.pos(x.carrier) - g.dir * 4 - V3(0, 3, 0), 12, 0.6, 0.25) else W.goTo(p, W.pos(x.carrier) - V3(i, 3, 0), 11, 3, 0.25) end
					end
				elseif x.phase == "wall" and not o.lazy then
					if W.gust then W.goTo(p, W.markers.Nest.Position - W.gust.dir * 7 + V3(i, 0, 0), 12, 1, 0.3) end
				end
			end
			if not o.stand then W.goTo(p, W.markers.Nest.Position + V3(0, 0, 20), 12, 2, 4) end
			while W.mod.live and W.pos(p).Y > 40 do W.task.wait(0.3) end
			W.goTo(p, W.markers.Exit, 9, 4, 60)
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_cliffs", players = k, seed = o.seed or 3, flags = o.flags, noRays = true, floor = -900, answer = answer(o) }, "cliffs", function(W)
		play(W, o)
		if extra then extra(W) end
	end, check)
end
local function when(W, fn, act) W.task.spawn(function() while not fn(d(W)) do W.task.wait(0.2) end act(d(W)) end) end
case("cliffs solo, careful and wise", 1, { wise = true, check = true }, function(r, W)
	T.ok(r.success and r.materials.phoenix == 2, "two plumes")
	T.ok(W.flags.allies.phoenix == "kind" and r.flags.lastEmber.met == "spotted", "remembered")
	T.ok(d(W).escort and r.flags.hushedTip, "helped by the honest one, learnt a sign")
	T.ok(d(W).breaths == 0, "never went out")
end)
case("cliffs solo, other order", 1, { wise = true, seed = 8 }, function(r, W) T.ok(r.success and d(W).met == "spotted", "spotted again") end)
case("cliffs pair, trusts everybody", 2, { trusting = true, seed = 4 }, function(r, W) T.ok(r.success, "still gets there") T.ok(d(W).met == "fooled" and d(W).breaths + W.dmgTaken > 0, "blown out") end)
case("cliffs four, rude to everybody", 4, { rude = true, seed = 5 }, function(r, W) T.ok(r.success and d(W).met == "spotted", "one of them deserved it") end)
case("cliffs solo, stops for nobody", 1, { shy = true, seed = 6 }, function(r, W) T.ok(r.success and d(W).met == "passed", "passed by") end)
case("cliffs solo, breaks it in half", 1, { wise = true, crack = true, seed = 7 }, function(r, W) T.ok(r.success and r.materials.phoenix == 2, "half a phoenix") T.ok(W.flags.allies.phoenix == "wronged", "wronged") T.ok(W.dmgTaken >= 15, "the quick way") end)
case("cliffs pair, stands on the nest", 2, { wise = true, stand = true, seed = 9 }, function(r, W) T.ok(r.success, "wins") T.ok(W.dmgTaken >= 14, "singed") end)
case("cliffs solo, face to the wind", 1, { careless = true, seed = 3 }, function(r, W) T.ok(d(W).breaths > 0, "it goes out, " .. d(W).breaths) end)
case("cliffs solo, face to the wind, never breathes on it", 1, { careless = true, cold = true, shy = true, seed = 3 }, function(r, W) T.ok(not r.success and d(W).lost and r.why == "done", "lost") T.ok(r.flags.allies == nil, "no hard feelings") end)
case("cliffs solo, never opens the hands", 1, { choke = true, shy = true, seed = 3 }, function(r, W) T.ok(d(W).breaths > 0 or d(W).lost, "choked") end)
case("cliffs solo, met it before and broke it", 1, { wise = true, seed = 11, flags = { allies = { phoenix = "wronged" }, lastEmber = { n = 1 } } }, function(r, W) T.ok(r.success and W.flags.allies.phoenix == "kind" and r.flags.lastEmber.n == 2, "forgiven") end)
case("cliffs, nobody kneels", 2, { sit = true }, function(r) T.ok(not r.success and r.why == "time", "dawn") end)
case("cliffs, the carrier quits on a bridge", 2, { wise = true, seed = 5 }, function(r) T.ok(r.success, "the other picks it up") end, function(W) when(W, function(x) return (x.leg or 0) >= 5 and x.carrier end, function(x) W.leave(x.carrier) end) end)
case("cliffs, the carrier goes down", 2, { wise = true, seed = 5 }, function(r) T.ok(r.success, "the other picks it up") end, function(W) when(W, function(x) return (x.leg or 0) >= 7 and x.carrier end, function(x) W.hp[x.carrier] = 0 end) end)
case("cliffs, the carrier falls off", 1, { wise = true, seed = 5 }, function(r, W) T.ok(r.success, "wins") T.ok(string.find(table.concat(W.toasts, " "), "lets go of you"), "put back") end, function(W)
	when(W, function(x) return (x.leg or 0) >= 7 and x.carrier end, function(x)
		local p = x.carrier
		W.root(p).Anchored = true -- the bot's own legs would climb back up
		for k = 1, 14 do
			local r = W.root(p)
			if r.Anchored and r.Position.Y > 20 then r.CFrame = r.CFrame - V3(0, 9, 0) end
			W.task.wait(0.1)
		end
	end)
end)
case("cliffs, all down halfway", 3, { wise = true, seed = 5 }, function(r) T.ok(not r.success and r.why == "down" and r.materials.stormpine, "ends, paid a little") end, function(W) when(W, function(x) return (x.leg or 0) >= 6 end, function() for _, p in W.players do W.hp[p] = 0 end end) end)
case("cliffs, everyone leaves", 3, {}, function(r, W) T.ok(r.why == "gone" and W.took < 25, "ends at once") end, function(W) W.task.delay(18, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
for _, o in { { wise = true, check = true, seed = 3 }, { trusting = true, crack = true, seed = 4 } } do
	case("cliffs through the real client, " .. (o.wise and "wise" or "trusting"), 1, o, function(r, W) T.ok(r.success, "wins") T.ok(W.heard, "the client closed its hands") end, function(W)
		local cl = W.client(W.players[1])
		local send = W.input
		function W.look(p, dir) cl.look = dir.Unit end
		function W.input(p, kind, v)
			if kind == "cup" then
				W.heard = true
				if v.on then cl.controls.pressed:Fire("Cast") else cl.controls.released:Fire("Cast", 0.5) end
			else send(p, kind, v) end
		end
	end)
end
T.done()
