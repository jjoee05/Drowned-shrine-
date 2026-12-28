--!nocheck
-- lune run tools/tests/missions_church [case] [talk]   plays The Drowned Bell with bots: the song, the wrong voice, the gates, greed, mercy, hurry, leavers, knocked out, time out, the real client.
local T = require("./missions_util")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local FLAT = V3(1, 0, 1)
local function data(W) return W.mod and W.mod.live and W.mod.live.data or nil end
-- o: ear = shushes the right one | "glim" shushes Miss Glim   way = "song" | "trap" | "free" | "echo" (follows the wrong voice)   skill 0..1   fast = splashes about   hold = never lets go   greed = scales wanted
local function play(W, o)
	local s = 7
	local function rnd() s = s * 48271 % 2147483647 return s / 2147483647 end
	local st, reach, letgo = {}, {}, {}
	table.insert(W.listeners, function(p, name, kind, x)
		if name ~= "MissionCue" then return end
		if kind == "ch_stroke" then
			local mine = x
			st[p] = x
			W.task.delay(math.max(0, x.t - (W.t + 1000)) + (if rnd() < (o.skill or 1) then rnd() * 0.06 else (rnd() - 0.7) * 0.6), function()
				if st[p] == mine and p.Parent then W.input(p, "pull", { t = W.t + 1000, side = if rnd() > (o.skill or 1) + 0.5 then 3 - x.side else x.side }) end
			end)
		elseif kind == "ch_rope" and not x.on then st[p] = nil
		elseif kind == "ch_reach" then reach[p] = x.on and x or nil
		elseif kind == "ch_letgo" then letgo[p] = true
		elseif kind == "ch_strike" then W.strikes = (W.strikes or 0) + 1 W.bite = x end
	end)
	local pace = if o.fast then 16 else 8.5
	-- from stone to stone, out of the way of teeth
	local function to(p, at, near, limit)
		local until_ = W.t + (limit or 40)
		while W.t < until_ do
			if not p.Parent or not W.alive(p) then return false end
			local b = W.bite
			if b and b.t > W.t + 1000 and ((W.pos(p) - b.at) * FLAT).Magnitude < 7.5 and not o.numb then
				local v = (W.pos(p) - b.at) * FLAT
				W.goTo(p, b.at + (if v.Magnitude > 0.1 then v.Unit else V3(0, 0, 1)) * 10, 16, 1, 0.9)
			end
			local h = data(W) and data(W).heat[p] or 0
			if h > 0.62 and not o.fast then W.task.wait(1.2) end -- stands still until it has forgotten
			if W.goTo(p, at, pace, near or 3, 0.5) then return true end
		end
		return false
	end
	for i, p in W.players do
		W.bot(p, function()
			while not (data(W) and data(W).gates) do W.task.wait(0.1) end
			W.task.spawn(function()
				local a = i
				while p.Parent and not W.over do
					a += 0.5
					W.look(p, V3(math.sin(a), 0, math.cos(a)))
					W.task.wait(0.2)
				end
			end)
			if o.idle then return end
			W.goTo(p, V3(W.markers.Dry1.Position.X, 0, W.markers.Dry1.Position.Z + 30), 11, 3, 30)
			local function ring(b, loud)
				if not to(p, b.cf.Position, 4) then return end
				local t0 = W.tolls or 0
				if not W.use(p, b.h.prompt, { stay = true }) then W.task.wait(0.5) return end
				local n = data(W).tolls
				local t = W.t
				while W.t - t < 25 and data(W).ringers[p] do
					W.task.wait(0.1)
					local b2 = W.bite
					if b2 and b2.t > W.t + 1000 and ((W.pos(p) - b2.at) * FLAT).Magnitude < 7 and not o.numb then W.input(p, "letgo", {}) end
					if data(W).tolls >= n + loud and not o.hold then W.input(p, "letgo", {}) end
				end
				if o.still and b.hum > W.t then W.use(p, b.still.prompt, { stay = true }) end
			end
			while p.Parent and W.alive(p) and W.mod.live do
				W.task.wait(0.1)
				local d = data(W)
				if not d or d.phase == "done" or d.way == "free" then break end
				if d.phase == "calm" then
					if reach[p] then
						local x = reach[p]
						if letgo[p] and not o.numb then
							W.task.wait(0.4)
							W.input(p, "letgo", {})
							reach[p] = nil
						else W.input(p, "reach", { on = x.k < (x.lo + x.hi) / 2 }) end
					elseif d.way then break
					elseif i == 1 or not W.alive(W.players[1]) then
						to(p, W.markers.Altar.Position, 3)
						if W.findPrompt("Reach in") then W.use(p, "Reach in", { stay = true }) W.task.wait(0.2) end
					end
				elseif d.phase == "trapped" then
					if o.way == "free" then
						if i == 1 then
							to(p, W.markers.Lever1.Position, 3)
							W.use(p, "Haul the gate up", { stay = true })
							W.task.wait(1)
						end
					elseif d.scales < (o.greed or 3) then
						if i == 1 then
							to(p, W.markers.Altar.Position, 3)
							W.use(p, "Prise off", { stay = true })
						end
					else break end
				elseif d.phase == "burst" then break
				elseif o.way == "trap" or o.way == "free" then
					local lever
					for k = 1, 2 do if not d.gates[k].shut and (k == 1 or (d.serpent.mode == "listen" and d.serpent.ring and d.serpent.ring.b.i == 4)) then lever = k break end end
					if lever and (i == 1) then
						to(p, W.markers["Lever" .. lever].Position, 3)
						if not d.gates[lever].shut then W.use(p, d.gates[lever].h.prompt, { stay = true }) W.task.wait(0.5) end
					elseif (i == 2 or #W.players == 1) and d.bells[4].hum < W.t and d.serpent.mode ~= "go" then ring(d.bells[4], 3)
					end
				else
					local echo = d.echoA
					if o.ear == true and echo and not d.spotted and i == #W.players then
						if W.goTo(p, function() return d.echoA and d.echoA.Position end, 9, 5, 4) then
							if W.use(p, d.echoH[1].prompt, { stay = true }) then W.task.wait(0.5) W.use(p, d.echoH[2].prompt, { stay = true }) end
						end
					elseif o.ear == "glim" and not W.shushed and i == 1 then
						to(p, d.glim.Position, 5)
						W.use(p, "Flick", { stay = true })
						W.task.wait(0.3)
						W.shushed = W.use(p, "finger", {})
					elseif d.n < 4 and (d.n % #W.players == i - 1 or not W.alive(W.players[d.n % #W.players + 1])) and d.serpent.mode ~= "strike" then
						if o.way == "echo" and d.n == 2 and not echo then continue end
						local tune = if o.way == "echo" and echo and not d.fooled then d.echo else d.order
						ring(d.bells[tune[d.n + 1]], 1)
					elseif d.n >= 4 then to(p, W.markers.Altar.Position, 4) end
				end
			end
			if p.Parent and W.alive(p) then W.goTo(p, W.markers.Exit, if data(W) and data(W).phase == "burst" then 15 else 12, 4, 60) end
		end)
	end
end
local function case(n, k, o, check, extra, minutes)
	T.case(n, { map = "Area_church", players = k, seed = o.seed or 3, flags = {} }, "church", function(W)
		play(W, o)
		if extra then extra(W) end
	end, check, minutes)
end
local d = function(W) return W.mod.live.data end
case("church solo, the song", 1, {}, function(r, W)
	T.ok(r.success, "wins")
	T.ok(d(W).startled, "the other voice spoils it") T.ok(r.materials.serpent == 1, "one scale")
	T.ok(W.flags.echoLoose ~= nil or r.flags.echoLoose ~= nil, "something came out with them")
	T.ok(W.took < 400, "in time " .. W.took)
end)
case("church solo, with an ear", 1, { ear = true, seed = 4 }, function(r, W)
	T.ok(r.success and d(W).spotted, "knew which one was flat") T.ok(r.materials.serpent == 3, "three scales") T.ok(r.flags.allies.serpent == "kind", "remembered") T.ok(r.flags.glimHeard, "Miss Glim heard")
end)
case("church pair, with an ear", 2, { ear = true, seed = 5 }, function(r, W) T.ok(r.success and r.materials.serpent == 3, "wins well") end)
case("church four, clumsy", 4, { ear = true, skill = 0.75, seed = 8 }, function(r, W) T.ok(r.success, "wins") end)
case("church solo, follows the lovely voice", 1, { way = "echo", seed = 6 }, function(r, W) T.ok((d(W).fooled or 0) >= 1, "fooled") T.ok((W.strikes or 0) >= 1, "and it came for them") T.ok(r.success, "can still be won") end)
case("church solo, shushes Miss Glim", 1, { ear = "glim", seed = 9 }, function(r, W) T.ok(W.shushed, "shushed her") T.ok(r.success, "she comes round") end)
case("church solo, gates and greed", 1, { way = "trap", greed = 3, seed = 4 }, function(r, W) T.ok(r.success and r.materials.serpent == 3, "three scales") T.ok(r.flags.allies.serpent == "wronged", "wronged") end)
case("church pair, far too greedy", 2, { way = "trap", greed = 99, seed = 7 }, function(r, W) T.ok(r.success and r.materials.serpent >= 4, "many scales") T.ok(d(W).phase == "burst", "the gates go") end)
case("church pair, shut in and let out", 2, { way = "free", seed = 7 }, function(r, W) T.ok(r.success and r.materials.serpent == 1, "one scale") T.ok(r.flags.allies.serpent == "kind", "kind after all") end)
case("church solo, splashes about", 1, { fast = true, numb = true, hold = true, seed = 3 }, function(r, W) T.ok((W.strikes or 0) >= 1, "it comes for them") T.ok(W.dmgTaken > 0, "it costs") end)
case("church pair, one hurries, one creeps", 2, { ear = true, still = true, seed = 11 }, function(r) T.ok(r.success, "wins") end, function(W)
	W.task.delay(70, function() W.put(W.players[2], W.markers.Exit) end)
end)
case("church pair, nobody does anything", 2, { idle = true }, function(r, W) T.ok(not r.success and r.why == "time", "time runs out") T.ok(W.dmgTaken == 0, "and nobody is hurt in the churchyard") end)
case("church solo, half done when time ends", 1, { seed = 3 }, function(r) T.ok(not r.success and r.why == "time", "time") T.ok(r.materials.moonwater == 1, "paid for the note") end, nil, 0.9)
case("church pair, all down with a hand on the rope", 2, { seed = 5 }, function(r) T.ok(not r.success and r.why == "down", "down " .. r.why) end, function(W)
	W.task.spawn(function()
		while not (data(W) and data(W).ringers and next(data(W).ringers) and data(W).n >= 1) do W.task.wait(0.1) end
		for _, p in W.players do W.hp[p] = 0 end
	end)
end)
case("church three, one down for good", 3, { ear = true, seed = 5 }, function(r) T.ok(r.success, "the others finish") end, function(W)
	W.task.spawn(function()
		while not (data(W) and data(W).n and data(W).n >= 1) do W.task.wait(0.1) end
		W.hp[W.players[1]] = 0
	end)
end)
case("church pair, one leaves with a hand in its mouth", 2, { ear = true, seed = 5 }, function(r) T.ok(r.success, "the other finishes") end, function(W)
	W.task.spawn(function()
		while not W.findPrompt("Reach in") do W.task.wait(0.1) end
		while W.findPrompt("Reach in") do W.task.wait(0.1) end
		W.task.wait(1)
		W.leave(W.players[1])
	end)
end)
case("church solo, leaves on the rope", 1, { seed = 5 }, function(r) T.ok(not r.success and r.why == "gone", "gone") end, function(W)
	W.task.spawn(function()
		while not (data(W) and data(W).ringers and next(data(W).ringers)) do W.task.wait(0.1) end
		W.leave(W.players[1])
	end)
end)
for _, way in { "song", "trap" } do
	T.case("church solo through the real client, " .. way, { map = "Area_church", players = 1, seed = 4, flags = {} }, "church", function(W)
		local p = W.players[1]
		local cl = W.client(p)
		local real = W.input
		W.input = function(q, kind, x) -- the bot's hands press real buttons
			if kind == "pull" then
				cl.controls.pressed:Fire(if x.side == 1 then "Cast" else "Ward")
				cl.controls.released:Fire(if x.side == 1 then "Cast" else "Ward", 0.05)
			elseif kind == "letgo" then cl.controls.pressed:Fire("Dodge")
			elseif kind == "reach" then
				if W.down ~= x.on then
					W.down = x.on
					if x.on then cl.controls.pressed:Fire("Cast") else cl.controls.released:Fire("Cast", 0.3) end
				end
			else real(q, kind, x) end
		end
		play(W, { way = way, ear = true, seed = 4 })
	end, function(r, W) T.ok(r.success and r.materials.serpent == 3, "wins") end)
end
T.done()
