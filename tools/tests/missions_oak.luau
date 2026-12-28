--!nocheck
-- lune run tools/tests/missions_oak [case] [talk]   The Falling Oak: the sums (blocks, wands, the fall), then the job played by bots through the server alone and through the real client code.
local fs = require("@lune/fs")
local T = require("./missions_util")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame
local Oak = require("../../src/shared/OakCut")
local WandMath, Items
local WANDS = { -- what somebody has made by night one, two, and much later
	twig = { id = "a", name = "Street Twig", wood = "twig", core = "none", rune = "none", grade = 14, temper = 0.1, aff = { care = 0, power = 0, precision = 0, luck = 0, nature = 0.4, mischief = 0.3 } },
	ash = { id = "b", name = "Ash wand", wood = "ash", core = "feather", rune = "none", grade = 36, temper = -0.1, aff = { care = 0.66, power = 0, precision = 0.87, luck = 0.36, nature = 0, mischief = 0 } },
	oak = { id = "c", name = "Oak wand", wood = "oak", core = "none", rune = "spark", grade = 44, temper = 0.2, aff = { care = 0, power = 1.5, precision = 0, luck = 0, nature = 0.25, mischief = 0 } },
	cinder = { id = "d", name = "Late wand", wood = "emberwood", core = "dragon_cinder", rune = "crown", grade = 90, temper = 0.9, aff = { care = 0.6, power = 2.4, precision = 0.1, luck = 0.5, nature = 0, mischief = 0 } },
}
-- the oak as the map has it, for a world without meshes
local Models = require("../../src/shared/gen/Models")
local function plant(W)
	local new = W.instance
	local foot = W.markers.Oak
	local g = new("Model")
	g.Name = "Prop_night_oak"
	for _, pc in Models.night_oak.pieces do
		local p = new("Part")
		p.Name, p.CFrame = pc.id, foot * CF.new(pc.pos[1], pc.pos[2], pc.pos[3])
		p.Transparency = if string.sub(pc.id, 1, 2) == "c_" then 1 else 0
		p.Parent = g
	end
	g.Parent = W.map
	W.oak = g
	local s = new("Model")
	s.Name = "OakTrunk"
	local q = new("Part")
	q.Name = "Solid"
	q.Parent = s
	s.Parent = W.map
end
local function world(o)
	o.map = "Area_oak"
	o.wand = WANDS[o.with or "ash"]
	return o
end
-- ── a player who listens like a client and plays by the server's rules. o = {at = degrees round from the lane where it cuts, wait = seconds between presses, idle, stay} ──
local function play(W, o)
	plant(W)
	W.count = { bite = 0, seam = 0 }
	for i, p in W.players do
		local st, seam, logs, foot = nil, nil, {}, nil
		local loaded = 0
		table.insert(W.listeners, function(q, name, kind, x)
			if q ~= p or name ~= "MissionCue" then return end
			if kind == "oak" then st, foot = Oak.new(), x.foot st.full = x.full end
			if kind == "oak_cut" and st then Oak.unpack(st, x.s) seam = x.seam end
			if kind == "oak_bite" and i == 1 and x.seam then W.count.seam += 1 end
			if kind == "oak_crack" then W.cracked = W.cracked or W.t end
			if kind == "oak_logs" then for k, l in x.list do logs[k] = l end end
			if kind == "oak_lift" and logs[x.i] then logs[x.i].by = x.by end
			if kind == "oak_load" and logs[x.i] then logs[x.i].slot = x.slot loaded += 1 end
			if kind == "oak_drop" and logs[x.i] then logs[x.i].by = nil end
		end)
		W.bot(p, function()
			while not st do W.task.wait(0.1) end
			if o.idle then return end
			local prof = Oak.wand(W.require("src/server/State.luau").data.wands["w" .. p.UserId], W.require("src/shared/WandMath.luau").combat(o.wand or WANDS[W.opts.with or "ash"]))
			local a0 = math.pi + math.rad(o.at or 0) + (i - 1) * 0.25
			W.goTo(p, foot + V3(math.cos(a0) * 15, 0, math.sin(a0) * 15), 14, 1, 30)
			W.firstAt = W.firstAt or W.t
			while not W.cracked do
				-- aims like a person: along the cut, a little either side of it, and at the light when it shows
				local tries = 0
				local id = nil
				if seam and not o.blind and Oak.exposed(st, seam) then id = seam end
				while not id and tries < 40 do
					tries += 1
					local a = a0 + (math.sin(W.t * 3.1 + tries) * 0.5) * (o.spread or 1.5)
					local ex, ey, ez = math.cos(a0) * 15, 4 + 0.6, math.sin(a0) * 15
					local tx, ty, tz = math.cos(a) * 4, 4.4 + 3.8 * (0.5 + 0.5 * math.sin(W.t * 7.7 + tries * 2)), math.sin(a) * 4
					local dx, dy, dz = tx - ex, ty - ey, tz - ez
					local l = math.sqrt(dx * dx + dy * dy + dz * dz)
					id = Oak.aim(st, ex, ey, ez, dx / l, dy / l, dz / l, 40)
				end
				if id then
					W.count.bite += 1
					W.input(p, "bite", { id = id, seq = W.count.bite + i * 1000 })
				end
				W.task.wait(math.max(o.wait or 0, 1.02 / prof.rate))
			end
			if o.stay then W.task.wait(9) else -- run: sideways, round the hill
				W.goTo(p, foot + V3(math.cos(a0 - 1.5) * 24, 0, math.sin(a0 - 1.5) * 24), 16, 2, 8)
			end
			while #logs == 0 do W.task.wait(0.2) end
			W.task.wait(1)
			local cart = W.markers.Cart
			while loaded < #logs and W.alive(p) do
				local n, got = 0, 0
				for k, l in logs do
					if not l.by and not l.slot and got < prof.lift then
						W.goTo(p, l.to, 14, 12, 20)
						W.input(p, "grab", { i = k })
						W.task.wait(0.4)
						if l.by == p.UserId then got += 1 end
					end
				end
				if o.trip and not W.tripped then
					W.tripped = true
					W.input(p, "drop", {})
					got = 0
				end
				if got > 0 then
					W.goTo(p, cart, 14, 18, 20)
					W.input(p, "load", {})
				end
				W.task.wait(0.3)
			end
		end)
	end
end
local only = require("@lune/process").args[1]
if not only then
	-- the map is cut on the same lines as the sums
	local names, n = {}, 0
	for _, pc in Models.night_oak.pieces do names[pc.id] = pc end
	for id = 1, Oak.N do
		local s, k = Oak.cell(id)
		local pc = names[Oak.name(id)]
		local x, y, z = Oak.centre(id)
		if pc and (V3(pc.pos[1], pc.pos[2], pc.pos[3]) - V3(x, y, z)).Magnitude < 0.9 and (k > 1 or names[Oak.name(id, true)]) then n += 1 end
	end
	T.ok(n == Oak.N, "every block is in the model where the sums say (" .. n .. ")")
	for name in Oak.TOP do T.ok(names[name] ~= nil, "model has " .. name) end
	-- aim: from the front at eye height you hit bark; through a hole you hit what is behind it
	local st = Oak.new()
	local id = Oak.aim(st, -15, 6.3, 0.6, 1, 0, 0, 40)
	T.ok(id and select(2, Oak.cell(id)) == 1, "the bark first")
	st.gone[id] = true
	local id2 = Oak.aim(st, -15, 6.3, 0.6, 1, 0, 0, 40)
	T.ok(id2 and select(2, Oak.cell(id2)) == 2, "then the wood behind it")
	T.ok(Oak.exposed(st, id2) and not Oak.exposed(st, Oak.id(1, 2, 2)), "only what shows can be hit")
	local w = Oak.new()
	Oak.unpack(w, Oak.pack(st))
	T.ok(w.gone[id] and w.n == 1 and math.abs(w.hp[id2] - st.hp[id2]) < 1.3, "packs and unpacks")
	-- it falls towards the cut
	for s0 = 1, 16, 5 do
		local c = Oak.new()
		for s = s0, s0 + 7 do for k = 1, 3 do c.gone[Oak.id(s, k, 2)] = true end end
		local x, z = Oak.fallDir(c, 0, 0)
		local a = (s0 + 3) / 16 * 2 * math.pi
		T.ok(x * math.cos(a) + z * math.sin(a) > 0.99, "falls towards the cut")
		T.ok(Oak.state(c) >= Oak.FALL - 0.02, "half the trunk is about enough: " .. Oak.state(c))
	end
	local l, hit = Oak.swing(math.rad(7), math.rad(93))
	T.ok(hit > 20 and hit < 60 and l[#l] > math.rad(92.5), "the fall takes " .. hit / 10 .. " s")
end
local times = {}
for _, w in { "twig", "ash", "oak", "cinder" } do
	T.case("oak solo with " .. w, world({ players = 1, seed = 3, with = w }), "oak", function(W) play(W, { wait = 0.45 }) end, function(r, W)
		local d = W.mod.live.data
		times[w] = W.cracked and W.cracked - W.firstAt
		print(string.format("    cut for %.0f s, %d bites, %d slabs, %.0f deg off, %s", times[w] or -1, W.count.bite, W.count.seam, d.err or -1, tostring(d.grade)))
		T.ok(r.success and r.materials.oak >= 3 and r.materials.feather >= 1, "wood and a feather")
		T.ok(d.grade ~= "smash", "cut from the lane it falls in the lane")
		T.ok(W.took < 240, "in time")
		T.ok(W.oak.trunk.Transparency == 1 and W.oak.burst.Transparency == 0, "it lies open")
	end)
end
if not only then
	T.ok(times.twig > times.ash and times.ash > times.cinder, "a better wand is quicker")
	T.ok(times.twig < 130 and times.cinder > 8, "never a chore, never nothing")
end
T.case("oak from the wrong side", world({ players = 1, seed = 5 }), "oak", function(W) play(W, { at = 150 }) end, function(r, W) T.ok(W.mod.live.data.grade == "smash", "rock") T.ok(r.success and r.materials.oak == 3, "three lengths " .. tostring(r.materials.oak)) end)
T.case("oak towards the cart", world({ players = 1, seed = 6 }), "oak", function(W) play(W, { at = -106 }) end, function(r, W)
	local d = W.mod.live.data
	local v = (W.markers.Cart.Position - W.markers.Oak.Position) * V3(1, 0, 1)
	T.ok(math.abs(v:Dot(V3(-d.dir.Z, 0, d.dir.X))) > 9.5, "the cart is spared")
	T.ok(r.success, "wins")
end)
T.case("oak trio", world({ players = 3, seed = 5, with = "oak" }), "oak", function(W) play(W, {}) end, function(r, W) T.ok(r.success and W.took < 170, "quicker together") end)
T.case("oak, stands under it, drops one", world({ players = 1, seed = 7 }), "oak", function(W) play(W, { stay = true, trip = true }) end, function(r, W) T.ok(W.dmgTaken > 0, "it hurts") T.ok(r.success, "and goes on") end)
T.case("oak, nobody lifts a finger", world({ players = 2, seed = 4 }), "oak", function(W) play(W, { idle = true }) end, function(r, W) T.ok(not r.success and W.mod.live.data.wind, "the wind does it, nobody is paid") end)
T.case("oak, everyone leaves", world({ players = 2, seed = 4 }), "oak", function(W) play(W, {}) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end, function(r, W) T.ok(r.why == "gone" and W.took < 30, "ends at once") end)
T.case("oak, partner leaves with a log in the air", world({ players = 2, seed = 9 }), "oak", function(W)
	play(W, {})
	W.task.spawn(function()
		while true do
			W.task.wait(0.1)
			for _, b in W.mod and W.mod.live and W.mod.live.data.logs or {} do if b.by == W.players[2] then W.leave(W.players[2]) return end end
		end
	end)
end, function(r) T.ok(r.success, "the other one finishes") end)
T.case("oak, cheats", world({ players = 1, seed = 9 }), "oak", function(W)
	plant(W)
	local p = W.players[1]
	W.bot(p, function()
		W.task.wait(1)
		for i = 1, 60 do W.input(p, "bite", { id = i % 144 + 1, seq = i }) end
		for _, v in { { id = 1.5, seq = 1 }, { id = 999, seq = 1 }, { id = 3, seq = 0 / 0 }, { id = "x" }, {} } do W.input(p, "bite", v) end
		W.input(p, "load", {})
		W.input(p, "grab", { i = 1 })
		W.task.wait(0.5)
		T.ok(W.mod.live.data.bites == 0, "nothing from across the clearing")
	end)
end, function(r) T.ok(not r.success, "no pay") end, 1)
-- ── the real client: aims with its own eyes, presses one button ──
for _, w in { "twig", "ash" } do
	T.case("oak through the real client, " .. w, world({ players = 1, seed = 12, with = w }), "oak", function(W)
		plant(W)
		local p = W.players[1]
		local cl = W.client(p)
		local foot = W.markers.Oak.Position
		table.insert(W.listeners, function(_, name, kind) if name == "MissionCue" and kind == "oak_crack" then W.cracked = W.cracked or W.t end end)
		W.bot(p, function()
			local d = function() return W.mod.live and W.mod.live.data end
			W.goTo(p, foot + V3(-16, 0, 1), 14, 1, 30)
			W.firstAt = W.t
			local n = 0
			while not d().cracked and W.t < 220 do
				n += 1
				local at = foot + V3(-3, 4.6 + 3.4 * (0.5 + 0.5 * math.sin(n * 1.7)), 5.5 * math.sin(n * 0.61))
				cl.lookAt(at)
				cl.press("Cast", 0.7)
			end
			print(string.format("    real client cut for %.0f s, %d bites, %d slabs, %.0f deg off", W.cracked - W.firstAt, d().bites, d().seams or 0, d().err or -1))
			T.ok(d().cracked and d().bites > 15, "cut it down with one button (" .. tostring(d().bites) .. " bites)")
			W.goTo(p, foot + V3(2, 0, 26), 16, 2, 8)
			while not d().logs do W.task.wait(0.2) end
			W.task.wait(1.5)
			local t0 = W.t
			while d().loaded and d().loaded < #d().logs and W.t < t0 + 100 or not d().loaded do
				W.task.wait(0.2)
				for _, b in d().logs do
					if not b.by and not b.slot then
						W.goTo(p, b.at, 14, 14, 20)
						cl.lookAt(b.a.Position + V3(0, 0.5, 0))
						W.task.wait(0.1)
						cl.press("Cast", 0.05)
						W.task.wait(0.5)
						if b.by then
							W.goTo(p, W.markers.Cart, 14, 24, 20)
							cl.lookAt(W.markers.Bed.Position + V3(0, 1, 0))
							W.task.wait(0.1)
							cl.press("Cast", 0.05)
							W.task.wait(0.8)
						end
					end
				end
			end
		end)
	end, function(r, W)
		T.ok(r.success and W.mod.live.data.loaded == #W.mod.live.data.logs, "all of it on the cart (" .. tostring(W.mod.live.data.loaded) .. ")")
		-- what the player's own screen shows is what the server knows
		local wrong = 0
		for _, x in W.oak:GetChildren() do
			local t = Oak.shows(x.Name, W.mod.live.data.st, true)
			if t and x.Transparency ~= t then wrong += 1 end
		end
		T.ok(wrong == 0, "screen and server agree (" .. wrong .. " pieces differ)")
	end)
end
T.done()
