--!nocheck
-- lune run tools/tests/missions_wood   plays The Walking Wood with bots: follow, look away, count, breathe; greedy; standing about; nobody; leavers; knocked out; the real client.
local T = require("./missions_util")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local FLAT = V3(1, 0, 1)
-- o: chalk = "right" | "wrong"   breathe = skill 0..1    stare = never look away    idle = stand still in the wood
local function play(W, o)
	local d = function() return W.mod.live and W.mod.live.data or {} end
	local breath, on = nil, {}
	table.insert(W.listeners, function(p, name, kind, x)
		if name ~= "MissionCue" then return end
		if kind == "wood_breath" then breath = x end
		if kind == "wood_me" then on[p] = x.on end
		if kind == "wood_near" then W.felt = (W.felt or 0) + 1 end
	end)
	for i, p in W.players do
		W.bot(p, function()
			while not d().small do W.task.wait(0.1) end
			-- the eyes: at the light for a moment, then round about
			W.task.spawn(function()
				local a = i
				while p.Parent and not W.done do
					local h = d().heart
					local me = W.pos(p)
					if o.stare and h then W.lookAt(p, h.a.Position + V3(0, 5, 0)) W.task.wait(0.1) continue end
					a += 0.55
					W.look(p, V3(math.sin(a * 1.3 + i), 0, math.cos(a * 1.3 + i)))
					W.task.wait(0.2)
					if h and a % 3 < 0.55 then W.lookAt(p, h.a.Position + V3(0, 5, 0)) W.task.wait(0.3) end
				end
			end)
			while not d().took do
				W.task.wait(0.1)
				local x = d()
				if not W.mod.live or not W.alive(p) then return end
				if on[p] then
					local t = W.t + 1000
					local rising = math.sin((t - breath.t0) / breath.period * 2 * math.pi) > 0
					if W.R() > (o.breathe or 1) then rising = not rising end
					if rising ~= p:GetAttribute("on") then
						p:SetAttribute("on", rising)
						W.input(p, "hands", { on = rising })
					end
				elseif x.phase == "heart" and W.findPrompt("both hands") and i == 1 then W.use(p, "both hands", { timeout = 20 })
				elseif o.chalk == "right" and not x.counted and x.stop >= 2 and i == #W.players and not x.wrong.dead then
					W.goTo(p, function() return not x.wrong.dead and x.wrong.a.Position or nil end, 14, 4, 6)
					if x.wrong.h1.alive and (x.wrong.a.Position - W.pos(p)).Magnitude < 8 then
						W.use(p, x.wrong.h1.prompt, { stay = true })
						W.task.wait(0.4)
						W.use(p, x.wrong.h1.prompt, { stay = true })
					end
				elseif o.chalk == "wrong" and x.stop >= 2 and x.chalkWrong == 0 and i == 1 then
					local t
					for _, w in x.trees do if w.kind == "walker" then t = w break end end
					if W.goTo(p, function() return t.a.Position end, 14, 4, 8) then
						W.use(p, t.h1.prompt, { stay = true })
						W.task.wait(0.4)
						W.use(p, t.h1.prompt, { stay = true })
					end
				elseif o.idle and x.stop >= 1 and not x.folds then W.task.wait(0.5)
				else W.goTo(p, x.heart.a.Position, 11, 8 + i, 1.2) end
			end
			W.goTo(p, W.markers.Exit, 14, 4, 60)
		end)
	end
	local s = 7
	W.R = function() s = s * 48271 % 2147483647 return s / 2147483647 end
end
local function case(n, k, o, check, extra)
	local w = { map = "Area_wood", players = k, seed = o.seed or 3, answer = o.greedy and function(t) return t.choices[#t.choices].id end or nil }
	T.case(n, w, "wood", function(W)
		play(W, o)
		if extra then extra(W) end
	end, check)
end
local d = function(W) return W.mod.live.data end
case("wood solo, gentle", 1, {}, function(r, W)
	T.ok(r.success and r.materials.heartwood >= 2, "wins heartwood")
	T.ok(W.flags.allies and W.flags.allies.wood == "kind", "the wood remembers")
	T.ok(W.took < 330, "in time " .. W.took)
	T.ok((d(W).scares or 0) >= 1, "somebody got a fright")
end)
case("wood pair, counts right", 2, { chalk = "right", seed = 5 }, function(r, W) T.ok(r.success, "wins") T.ok(d(W).counted, "found the one too many") T.ok(r.flags.woodCounted == 1, "flag") T.ok(#d(W).trees == 13, "thirteen left, " .. #d(W).trees) end)
case("wood four, clumsy hands, wrong chalk", 4, { chalk = "wrong", breathe = 0.7, seed = 8 }, function(r, W) if not r.success then print("   ", d(W).stop, d(W).folds, d(W).touched, d(W).phase, W.hp[W.players[1]], W.hp[W.players[2]], W.hp[W.players[3]], W.hp[W.players[4]]) end T.ok(r.success, "wins") T.ok(d(W).chalkWrong == 1, "chalked a tree") end)
case("wood solo, greedy", 1, { greedy = true, seed = 4 }, function(r, W) T.ok(r.success and r.materials.heartwood == 5, "the lot") T.ok(W.flags.allies.wood == "wronged", "wronged") end)
case("wood solo, stands about", 1, { idle = true, seed = 6 }, function(r, W) T.ok((d(W).folds or 0) >= 1, "the wood folds") T.ok(W.dmgTaken > 0, "it costs") T.ok(r.success, "and it can still be won") end)
case("wood solo, never looks away", 1, { stare = true, seed = 6 }, function(r, W)
	T.ok(not r.success and r.why == "time", "it never moves")
	local told = false
	for _, g in W.goals do if string.find(g, "Look at something else") then told = true end end
	T.ok(told, "and the game says why")
end)
T.case("wood, nobody lifts a finger", { map = "Area_wood", players = 2, seed = 4 }, "wood", function() end, function(r) T.ok(not r.success and r.why == "time", "dawn") end)
case("wood, partner quits with his hands on the seam", 2, { seed = 9 }, function(r, W) T.ok(r.success, "the other one finishes") end, function(W)
	W.task.spawn(function()
		while not (W.mod and W.mod.live and W.mod.live.data.breather) do W.task.wait(0.5) end
		W.task.wait(2)
		W.leave(W.mod.live.data.breather)
		-- bot 2 takes over
		local p = W.players[1]
		W.task.wait(1)
		W.use(p, "both hands", { timeout = 20 })
		while not W.mod.live.data.took do W.task.wait(0.5) W.input(p, "hands", { on = true }) end
	end)
end)
case("wood, all knocked out", 3, { seed = 9 }, function(r) T.ok(r.why == "down" and not r.success, "ends when all are down") end, function(W) W.task.delay(50, function() for _, p in W.players do W.hp[p] = 0 end end) end)
case("wood, everyone leaves", 2, { seed = 9 }, function(r, W) T.ok(r.why == "gone" and W.took < 25, "ends at once") end, function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
T.case("wood, a tree that is looked at stays where it is", { map = "Area_wood", players = 1, seed = 2 }, "wood", function(W)
	W.bot(W.players[1], function(p)
		while not (W.mod.live and W.mod.live.data.small) do W.task.wait(0.1) end
		W.goTo(p, W.markers.Path1, 12, 2, 20)
		for n = 1, 40 do
			local h = W.mod.live.data.trees[(n * 5) % 13 + 1]
			W.lookAt(p, h.a.Position + V3(0, 6, 0))
			W.task.wait(0.15)
			local at = h.a.Position
			for _ = 1, 8 do W.lookAt(p, h.a.Position + V3(0, 6, 0)) W.task.wait(0.1) end
			if not W.mod.live.data.dark and (at - W.pos(p)).Magnitude < 78 then T.ok((h.a.Position - at).Magnitude < 0.01, "moved while watched") end
		end
	end)
end, function() end, 1.5)
T.case("wood solo through the real client", { map = "Area_wood", players = 1, seed = 12 }, "wood", function(W)
	local p = W.players[1]
	local cl = W.client(p)
	W.bot(p, function()
		local x = function() return W.mod.live and W.mod.live.data end
		while not (x() and x().small) do W.task.wait(0.1) end
		W.task.spawn(function()
			local a = 0
			while p.Parent and W.mod.live and not x().took do
				a += 0.6
				cl.look = V3(math.sin(a), 0, math.cos(a))
				W.task.wait(0.2)
			end
		end)
		local breath
		table.insert(W.listeners, function(_, _, k, v) if k == "wood_breath" then breath = v end end)
		while not x().took do
			W.task.wait(0.05)
			if p:GetAttribute("Busy") then
				local s = math.sin((W.t + 1000 - breath.t0) / breath.period * 2 * math.pi)
				if s > 0.05 and not W.down then W.down = true cl.controls.pressed:Fire("Cast") elseif s < 0 and W.down then W.down = false cl.controls.released:Fire("Cast", 1) end
			elseif x().phase == "heart" and W.findPrompt("both hands") then W.use(p, "both hands", { timeout = 20 })
			else W.goTo(p, x().heart.a.Position, 11, 8, 1.2) end
		end
		W.goTo(p, W.markers.Exit, 14, 4, 60)
	end)
end, function(r, W) T.ok(r.success, "wins") T.ok((d(W).care or 0) > 0.8, "breathes well " .. tostring(d(W).care)) end)
T.done()
