--!nocheck
-- lune run tools/tests/missions_glade [case] [talk]   The Unicorn: led by bots through the server alone, then through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local FLAT = V3(1, 0, 1)
local seqs = 0
local function press(W, p, v)
	seqs += 1
	v.seq = seqs
	W.input(p, "pt", v)
end
local d = function(W) return W.mod.live and W.mod.live.data or {} end
-- where a sensible person puts the next light: 14 studs on towards the water, round any wire they have not cut
local function spot(W, x, blind)
	local u = x.uni.Position
	local at, bd = 1, 1e9
	for i, q in x.way do local dd = ((q - u) * FLAT).Magnitude if dd < bd then at, bd = i, dd end end
	local goal = x.way[math.min(#x.way, if bd < 14 or at > 1 and ((x.way[at - 1] - u) * FLAT).Magnitude > ((x.way[at - 1] - x.way[at]) * FLAT).Magnitude then at + 1 else at)]
	local v = (goal - u) * FLAT
	local dir = v.Unit
	local best, bs = nil, -1e9
	for a = -3, 3 do
		local w = R.CFrame.Angles(0, a * 0.35, 0):VectorToWorldSpace(dir)
		local s = -math.abs(a)
		if ((u + w * 14 - W.markers.Pool.Position) * V3(0.74, 0, 1)).Magnitude < 21 then s -= 30 end
		if not blind then
			for _, q in x.wires do
				if q.live then
					local r = (q.at - u) * FLAT
					local t = r:Dot(w)
					if t > -1 and t < 16 and (r - w * t).Magnitude < 2.6 then s -= 10 end
				end
			end
		end
		if s > bs then best, bs = w, s end
	end
	return u + best * math.min(14, v.Magnitude)
end
-- o: blind = sees no wires   rude = runs up to it now and then   nobody
local function play(W, o)
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).P do W.task.wait(0.1) end
			local n = 0
			while W.mod.live and W.alive(p) do
				W.task.wait(0.2)
				n += 1
				local x = d(W)
				local u = x.uni.Position
				local dist = ((W.pos(p) - u) * FLAT).Magnitude
				if x.phase == "lead" then
					if x.snare then
						if dist > 40 then W.goTo(p, u, 9, 34, 3) end
						press(W, p, { id = x.snare.id })
						W.task.wait(0.5)
					elseif o.rude and n % 60 == 30 then W.goTo(p, u, 15, 3, 3)
					elseif dist > 32 then W.goTo(p, u, 9.6, 28, 1)
					elseif dist < 14 then W.goTo(p, W.pos(p) + (W.pos(p) - u) * FLAT, 6, 1, 0.6)
					elseif i == 1 or #W.players > 1 and not W.alive(W.players[1]) then
						local mine = false
						for _, l in x.lights do if l.by == p then mine = true end end
						if not mine and not x.bolting then
							press(W, p, { at = spot(W, x, o.blind) })
							W.task.wait(0.4)
						end
					end
				elseif x.took == nil and x.given then
					press(W, p, { id = "h1" })
					W.task.wait(0.6)
					press(W, p, { id = "h2" })
				elseif dist > 26 then W.goTo(p, u, 8, 20, 2) else W.task.wait(0.5) end
			end
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_glade", players = k, seed = o.seed or 3, wand = WANDS[o.with or "ash"] }, "glade", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, check)
end
for _, w in { "twig", "ash", "oak", "whisker", "serpent", "tempest", "cinder" } do
	case("glade solo with " .. w, 1, { with = w }, function(r, W)
		T.ok(r.success and r.materials.unicorn_given >= 1 and r.materials.moonwater == 2, "a hair")
		T.ok(W.flags.allies and W.flags.allies.unicorn == "kind", "it remembers")
		T.ok(W.took > 35 and W.took < 280, "a good length " .. W.took)
	end)
end
case("glade solo, never sees a wire", 1, { blind = true, seed = 4 }, function(r, W) T.ok((d(W).snared or 0) >= 1, "it gets caught") T.ok(r.success and r.materials.unicorn_given == 1, "one hair") end)
case("glade solo, runs at it", 1, { rude = true, seed = 5 }, function(r, W) T.ok(d(W).frights >= 1, "it bolts") end)
case("glade trio", 3, { seed = 6 }, function(r) T.ok(r.success, "wins") end)
case("glade, nobody comes", 2, { nobody = true, seed = 4 }, function(r, W) T.ok(not r.success and W.took < 170, "it goes home") end)
case("glade, the one with the light leaves", 2, { seed = 9 }, function(r) T.ok(r.why ~= "error", "no fuss") end, function(W) W.task.delay(25, function() W.leave(W.players[2]) end) end)
case("glade, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
T.case("glade, cheats", { map = "Area_glade", players = 1, seed = 2, wand = WANDS.ash }, "glade", function(W)
	W.bot(W.players[1], function(p)
		W.task.wait(1)
		for i = 1, 40 do press(W, p, { at = W.markers.Pool.Position + V3(0, 900, 0) }) press(W, p, { at = V3(0 / 0, 1, 1) }) press(W, p, { id = "h1" }) end
		W.task.wait(0.3)
		T.ok((d(W).placed or 0) == 0, "no lights from nowhere")
	end)
end, function() end, 0.2)
for _, w in { "twig", "ash" } do
	T.case("glade through the real client, " .. w, { map = "Area_glade", players = 1, seed = 12, wand = WANDS[w] }, "glade", function(W)
		local p = W.players[1]
		local cl = W.client(p)
		W.bot(p, function()
			while not d(W).P do W.task.wait(0.1) end
			while W.mod.live and W.alive(p) do
				W.task.wait(0.15)
				local x = d(W)
				local u = x.uni.Position
				local dist = ((W.pos(p) - u) * FLAT).Magnitude
				if x.phase == "lead" then
					if x.snare then
						if dist > 40 then W.goTo(p, u, 9, 34, 3) end
						cl.lookAt(x.snare.at + V3(0, 1.2, 0))
						W.task.wait(0.1)
						cl.press("Cast", 0.05)
					elseif dist > 30 then W.goTo(p, u, 9.6, 26, 1)
					elseif next(x.lights) == nil and not x.bolting then
						cl.lookAt(spot(W, x) + V3(0, -0.5, 0))
						W.task.wait(0.05)
						cl.press("Cast", 0.05)
						W.task.wait(0.5)
					end
				elseif x.given then
					local h = x.P.list["h" .. ((x.took or 0) + 1)]
					if h then cl.lookAt(h.actor.Position) W.task.wait(0.1) cl.press("Cast", 0.05) W.task.wait(0.6) end
				elseif dist > 26 then W.goTo(p, u, 8, 20, 2) end
			end
		end)
	end, function(r, W) T.ok(r.success and (d(W).placed or 0) >= 3, "one button, " .. tostring(d(W).placed) .. " lights, " .. tostring(d(W).frights) .. " frights") end)
end
T.done()
