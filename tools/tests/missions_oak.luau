--!nocheck
-- lune run tools/tests/missions_oak   plays The Falling Oak with bots: careful solo, careless trio, nobody does anything, everyone leaves, all knocked out.
local Mock = require("./missions_mock")
local T = require("./missions_util")
local V3 = require("@lune/roblox").Vector3.new
local function play(W, o)
	local d = function() return W.mod.live and W.mod.live.data or {} end
	W.beats = {}
	table.insert(W.listeners, function(p, name, kind, x)
		if name ~= "MissionCue" then return end
		if kind == "beat" then W.beats[p] = x end
		if kind == "saw_me" then p:SetAttribute("saw", x.on and (x.both and 3 or x.side) or nil) end
		if kind == "steer_me" then p:SetAttribute("steer", x.on and x.side or nil) end
		if kind == "oak_phi" then W.phi = x.phi end
		if kind == "oak_grain" then W.grain = x end
	end)
	for i, p in W.players do
		W.bot(p, function()
			-- grain
			while not W.grain do W.task.wait(0.1) end
			if o.read then
				for k, s in W.grain.spots do
					if (k - 1) % #W.players + 1 == i then
						W.goTo(p, s.at + s.n * 5, 12, 2, 20)
						W.input(p, "grain", { i = k })
					end
				end
			end
			if i == 1 then
				local want = o.notch or -d().lean * 0.77
				local a = math.rad(want)
				local g = W.grain
				local at = g.center + (g.fwd * math.cos(a) + g.left * math.sin(a)) * (g.r + 4)
				W.goTo(p, at, 14, 1, 30)
				W.use(p, "Chalk", { stay = true })
			else W.goTo(p, W.markers.Notch.Position, 12, 5, 30) end
			while not d().depth do W.task.wait(0.1) end
			W.goTo(p, W.markers.Notch.Position, 14, 5, 30)
			while d().depth < 1 do
				W.input(p, "chop", { q = o.skill })
				W.task.wait(0.8)
			end
			local steerDone
			local last
			while not d().cradle do
				W.task.wait(0.05)
				if not W.alive(p) then continue end
				local M = W.mod.live
				if not M then return end
				local side, st = p:GetAttribute("saw"), p:GetAttribute("steer")
				if side then
					local b = W.beats[p]
					if b and b.i ~= last and W.t + 1000 >= b.t - 0.02 and (side == 3 or side == b.side) then
						last = b.i
						W.input(p, "saw", { i = b.i, e = (1 - o.skill) * 0.4 })
					end
					if d().knock == "asked" and o.knock and i == 1 and not W.knocked then
						W.input(p, "letgo", {})
						W.knocked = true
					end
				elseif st then
					W.input(p, "tug", {})
					W.task.wait(0.43)
					if W.phi and W.phi * st > 2 then W.input(p, "letgo", {}) end
				elseif W.findPrompt("Knock back") and o.knock and i == 1 then
					for _ = 1, o.knock do W.use(p, "Knock back", { timeout = 8 }) W.task.wait(0.4) end
				elseif W.findPrompt("wedge") then W.use(p, "wedge", { timeout = 8 }) W.task.wait(0.2)
				elseif i == 3 and W.findPrompt("Tie on") then W.use(p, "Tie on", { timeout = 9 })
				elseif W.findPrompt("Take this end") then W.use(p, "Take this end", { timeout = 8 })
				elseif W.findPrompt("Haul") and o.steer then W.use(p, (W.phi or 0) > 0 and "Right" or "Left", { timeout = 4 })
				elseif W.findPrompt("Look in the stump") then W.use(p, "Look in", { timeout = 15 })
				else W.fight(p) end
			end
			W.goTo(p, W.markers.Exit, 14, 4, 40)
		end)
	end
end
T.case("oak solo, careful", { map = "Area_oak", players = 1, seed = 3 }, "oak", function(W) play(W, { read = true, skill = 0.95, steer = true, knock = 3 }) end,
	function(r, W) T.ok(r.success and r.materials.oak >= 4, "wins oak") T.ok(W.flags.allies and W.flags.allies.wights == "kind", "wights remember") T.ok(W.took < 330, "in time") end)
T.case("oak trio, careful", { map = "Area_oak", players = 3, seed = 5 }, "oak", function(W) play(W, { read = true, skill = 0.9, steer = true, knock = 3 }) end, function(r) T.ok(r.success, "wins") end)
T.case("oak trio, careless, takes the heart", { map = "Area_oak", players = 3, seed = 8, answer = function(t) return t.choices[#t.choices].id end }, "oak", function(W) play(W, { notch = 28, skill = 0.3, knock = 5 }) end,
	function(r, W) T.ok(r.success and r.materials.oak >= 6, "still gets wood") T.ok(W.flags.allies.wights == "wronged", "wronged") T.ok(W.mod.live.data.fought, "had to fight") end)
-- the real client code plays: grain by grazing look, the swing, the saw, the ropes
T.case("oak solo through the real client", { map = "Area_oak", players = 1, seed = 12 }, "oak", function(W)
	local p = W.players[1]
	local cl = W.client(p)
	W.bot(p, function()
		local d = function() return W.mod.live and W.mod.live.data end
		while not d() or not d().reads do W.task.wait(0.2) end
		local M = W.mod.live
		local g
		table.insert(W.listeners, function(_, _, k, x) if k == "oak_grain" then g = x end end)
		local C = cl.mission.live
		local oak = W.markers.Oak.Position
		for deg = 40, 320, 20 do -- walk round the trunk looking along the bark
			local a = math.rad(deg)
			W.goTo(p, oak + V3(math.sin(a) * 19, 0, math.cos(a) * 19), 14, 1, 6)
			for k = -30, 30, 15 do
				local b = math.rad(deg + k * 1.6)
				cl.lookAt(oak + V3(math.sin(b) * 11, 4, math.cos(b) * 11))
				W.task.wait(0.35)
			end
		end
		T.ok(d().reads >= 1, "client read the grain (" .. d().reads .. ")")
		W.goTo(p, W.markers.Notch.Position, 14, 2, 20)
		W.use(p, "Chalk", { stay = true })
		W.task.wait(0.3)
		while d().depth < 1 do
			cl.lookAt(W.markers.Notch.Position + V3(8, 4, 0))
			cl.press("Cast")
			W.task.wait(0.35)
		end
		T.ok(d().chops > 2, "client chopped")
		while W.t < 330 and not d().cradle do
			if p:GetAttribute("Busy") and d().saw and d().saw.p < 1 then
				local b = d().saw.beats[d().saw.i - 1] or d().saw.beats[d().saw.i]
				if b and not b.done and math.abs(b.t - 1000 - W.t) < 0.05 then cl.press(b.side == 1 and "Cast" or "Ward") end
				W.task.wait(0.03)
			elseif p:GetAttribute("Busy") then cl.press("Cast") W.task.wait(0.45)
			elseif W.findPrompt("wedge") then W.use(p, "wedge", { timeout = 8 }) W.task.wait(0.2)
			elseif W.findPrompt("Take this end") then W.use(p, "Take this end", { timeout = 8 }) W.task.wait(0.2)
			elseif W.findPrompt("Haul") then W.use(p, "Haul", { timeout = 6 }) W.task.wait(0.1)
			elseif W.findPrompt("Look in the stump") then W.use(p, "Look in", { timeout = 15 })
			else
				local foe
				for _, e in W.require("src/server/Combat.luau").enemies do foe = e end
				if foe then cl.lookAt(foe:center()) cl.press("Cast", 0.1) else W.task.wait(0.2) end
			end
		end
		W.goTo(p, W.markers.Exit, 14, 4, 40)
	end)
end, function(r, W) T.ok(r.success, "wins") T.ok(W.mod.live.data.saw.q / math.max(1, W.mod.live.data.saw.n) > 0.6, "clean strokes " .. W.mod.live.data.saw.q / math.max(1, W.mod.live.data.saw.n)) end)
T.case("oak, nobody lifts a finger", { map = "Area_oak", players = 2, seed = 4 }, "oak", function() end, function(r) T.ok(r ~= nil, "ends") end)
T.case("oak, everyone leaves", { map = "Area_oak", players = 2, seed = 4 }, "oak", function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end, function(r, W) T.ok(r.why == "gone" and W.took < 30, "ends at once") end)
T.case("oak, all knocked out while sawing", { map = "Area_oak", players = 2, seed = 4 }, "oak", function(W)
	play(W, { read = true, skill = 0.9 })
	W.task.spawn(function() while not (W.mod and W.mod.live and W.mod.live.data.saw) do W.task.wait(1) end W.task.wait(12) for _, p in W.players do W.hp[p] = 0 end end)
end, function(r) T.ok(r.why == "down" and not r.success, "ends when all are down") end)
T.case("oak, partner quits at the saw", { map = "Area_oak", players = 2, seed = 9 }, "oak", function(W)
	play(W, { read = true, skill = 0.9, steer = true })
	W.task.spawn(function() while not (W.mod and W.mod.live and W.mod.live.data.saw) do W.task.wait(1) end W.task.wait(9) W.leave(W.players[2]) end)
end, function(r) T.ok(r.success, "the other one finishes") end)
T.done()
