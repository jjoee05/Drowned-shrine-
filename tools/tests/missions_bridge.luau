--!nocheck
-- lune run tools/tests/missions_bridge [case] [talk]   The Bridge Troll: caught and thrown back by bots through the server alone, then through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame
local seqs = 0
local function press(W, p, id)
	seqs += 1
	W.input(p, "pt", { id = id, seq = seqs })
end
-- o: skill = chance to catch one in the air (else it dodges and picks it up)   stand = never moves   nobody
local function play(W, o)
	local d = function() return W.mod.live and W.mod.live.data or {} end
	local s = 11
	local function dice() s = s * 48271 % 2147483647 return s / 2147483647 end
	for i, p in W.players do
		W.bot(p, function()
			while not d().P do W.task.wait(0.1) end
			local spot = W.markers.BridgeA.Position + V3((i - 1) * 9 - 8, 0, 14)
			W.goTo(p, spot, 12, 2, 30)
			while W.mod.live and W.alive(p) do
				W.task.wait(0.15)
				local x = d()
				if x.friend then
					for g = 1, 3 do if W.mod.live and x.P.list["g" .. g] and not x.P.by["g" .. g] then press(W, p, "g" .. g) W.task.wait(0.9) end end
				elseif #x.P.held(p) > 0 then
					W.lookAt(p, x.troll.Position + V3(0, 13, 0))
					W.task.wait(0.35)
					press(W, p, "troll")
				else
					local best, bd = nil, 60
					for id, r in x.rocks do
						local dist = (r.a.Position - W.pos(p)).Magnitude
						if (r.state == "ground" or r.state == "air" and (r.big or dist < 34 and r.go ~= false)) and dist < bd then best, bd = id, dist end
					end
					local r = best and x.rocks[best]
					if r and r.state == "air" and not r.big and r.go == nil then
						r.go = dice() < (o.skill or 1)
						if not r.go and not o.stand then W.goTo(p, W.pos(p) + V3(12, 0, 4), 15, 1, 1) W.goTo(p, spot, 12, 2, 2) end
					elseif r then
						W.lookAt(p, r.a.Position)
						press(W, p, best)
						W.task.wait(0.35)
					end
				end
			end
		end)
	end
end
local d = function(W) return W.mod.live.data end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_bridge", players = k, seed = o.seed or 3, wand = WANDS[o.with or "ash"] }, "bridge", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, check)
end
local took = {}
for _, w in { "twig", "ash", "oak", "whisker", "serpent", "tempest", "cinder" } do
	case("bridge solo with " .. w, 1, { with = w, skill = 0.7 }, function(r, W)
		took[w] = W.took
		T.ok(r.success and r.materials.whisker_given >= 1 and r.materials.willow == 3, "a whisker")
		T.ok(W.flags.allies and W.flags.allies.troll == "kind", "a friend")
		T.ok(W.took > 45 and W.took < 260, "a good length " .. W.took)
	end)
end
case("bridge solo, all thumbs", 1, { skill = 0, seed = 5 }, function(r, W) T.ok(r.success and r.materials.whisker_given == 1, "dodging and picking up is enough") T.ok(d(W).caught <= 2, "caught none but the big one") end)
case("bridge solo, stands still and misses", 1, { skill = 0, stand = true, seed = 5 }, function(r, W) T.ok(W.dmgTaken > 0, "it hurts") end)
case("bridge trio", 3, { skill = 0.6, seed = 6 }, function(r, W) T.ok(r.success and W.took < 200, "quicker together") end)
case("bridge four, twigs", 4, { skill = 0.4, seed = 6, with = "twig" }, function(r) T.ok(r.success, "wins") end)
case("bridge, nobody plays", 2, { nobody = true, seed = 4 }, function(r, W) T.ok(not r.success, "no whisker") T.ok(W.took < 300 or r.why == "down", "he gives up") end)
case("bridge, partner leaves with a rock in the air", 2, { seed = 9 }, function(r) T.ok(r.success, "the other one finishes") end, function(W)
	W.task.spawn(function()
		while true do
			W.task.wait(0.1)
			local x = W.mod and W.mod.live and W.mod.live.data
			if x and x.P and #x.P.held(W.players[2]) > 0 then W.leave(W.players[2]) return end
		end
	end)
end)
case("bridge, all down", 2, { seed = 9 }, function(r) T.ok(r.why == "down" and not r.success, "ends") end, function(W) W.task.delay(25, function() for _, p in W.players do W.hp[p] = 0 end end) end)
case("bridge, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
T.case("bridge, walks over to have a word", { map = "Area_bridge", players = 1, seed = 2 }, "bridge", function(W)
	local p = W.players[1]
	table.insert(W.listeners, function(_, _, k, v) if k == "push" then W.pushed = true end end)
	W.bot(p, function()
		while not d(W).troll do W.task.wait(0.1) end
		W.put(p, W.markers.BridgeB)
		W.task.wait(1)
		T.ok(W.pushed, "and is asked to stand over there")
		W.root(p).CFrame = CF.new(W.origin + V3(0, -52, 0))
		W.task.wait(0.5)
		T.ok(W.pos(p).Y > -10, "the river gives him back")
	end)
end, function() end, 0.3)
for _, w in { "twig", "ash", "cinder" } do
	T.case("bridge through the real client, " .. w, { map = "Area_bridge", players = 1, seed = 12, wand = WANDS[w] }, "bridge", function(W)
		local p = W.players[1]
		local cl = W.client(p)
		W.bot(p, function()
			while not d(W).P do W.task.wait(0.1) end
			W.goTo(p, W.markers.BridgeA.Position + V3(0, 0, 14), 12, 2, 30)
			while W.mod.live and W.alive(p) do
				W.task.wait(0.05)
				local x = d(W)
				if x.friend then
					for g = 1, 3 do if W.mod.live and x.P.list["g" .. g] and not x.P.by["g" .. g] then cl.lookAt(x.P.list["g" .. g].actor.Position) W.task.wait(0.15) cl.press("Cast", 0.05) W.task.wait(0.7) end end
				elseif #x.P.held(p) > 0 then
					cl.lookAt(x.troll.Position + V3(3, 11, 0))
					W.task.wait(0.4)
					cl.press("Cast", 0.05)
				else
					local best, bd = nil, 58
					for id, r in x.rocks do local dist = (r.a.Position - W.pos(p)).Magnitude if (r.state == "air" or r.state == "ground") and dist < bd then best, bd = id, dist end end
					if best then
						cl.lookAt(x.rocks[best].a.Position + V3(0, 0.6, 0))
						W.task.wait(0.05)
						cl.press("Cast", 0.05)
					end
				end
			end
		end)
	end, function(r, W)
		T.ok(r.success and d(W).hits >= 4, "one button, " .. tostring(d(W).hits) .. " hits, " .. tostring(d(W).caught) .. " caught")
	end)
end
T.done()
