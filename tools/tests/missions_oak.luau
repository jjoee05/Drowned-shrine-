--!nocheck
-- lune run tools/tests/missions_oak [case] [talk]   The Falling Oak: the sums (blocks, wands, the fall, the ride), then the job played by bots through the server alone and through the real client code.
local fs = require("@lune/fs")
local T = require("./missions_util")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame
local Oak = require("../../src/shared/OakCut")
local luau = require("@lune/luau")
local Ride = luau.load(fs.readFile("src/shared/night_ride.luau"), { environment = setmetatable({ Vector3 = R.Vector3, CFrame = R.CFrame }, { __index = _G }), injectGlobals = true })()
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
-- ── a player who listens like a client and plays by the server's rules. o = {at = degrees round from the lane where it cuts, wait = seconds between presses, idle, skill = how well it steers, mute = never steers} ──
local function play(W, o)
	plant(W)
	W.count = { bite = 0, seam = 0 }
	for i, p in W.players do
		local st, seam, foot, lay, log, ride = nil, nil, nil, nil, nil, nil
		table.insert(W.listeners, function(q, name, kind, x)
			if q ~= p or name ~= "MissionCue" then return end
			if kind == "oak" then st, foot = Oak.new(), x.foot st.full = x.full end
			if kind == "oak_cut" and st then Oak.unpack(st, x.s) seam = x.seam end
			if kind == "oak_bite" and i == 1 and x.seam then W.count.seam += 1 end
			if kind == "oak_crack" then W.cracked = W.cracked or W.t end
			if kind == "ride" then
				ride = x
				if not lay then
					lay = Ride.layout(x.seed, x.n, x.origin, x.a0)
					log = Ride.new(lay)
					W.rideAt = W.rideAt or W.t
				end
			end
			if kind == "log" and log and x.own then W.auto = true log.s, log.x, log.vx, log.v, log.y, log.vy, log.air = x.s, x.x, x.vx, x.v, x.y, x.vy, x.a == true end
			if kind == "ride_gone" and log then log.gone[x.i] = true end
			if kind == "ride_len" and x.wipe and log then log.wipe, log.safe = 2.6, 3 end
			if kind == "ride_fly" then W.flown = x end
		end)
		W.bot(p, function()
			while not st do W.task.wait(0.1) end
			if o.idle then return end
			local prof = Oak.wand(W.require("src/server/State.luau").data.wands["w" .. p.UserId], W.require("src/shared/WandMath.luau").combat(o.wand or WANDS[W.opts.with or "ash"]))
			local a0 = math.pi + math.rad(o.at or 0) + (i - 1) * 0.25
			W.goTo(p, foot + V3(math.cos(a0) * 15, 0, math.sin(a0) * 15), 14, 1, 30)
			W.firstAt = W.firstAt or W.t
			while not W.cracked do
				local tries, id = 0, nil
				if seam and Oak.exposed(st, seam) then id = seam end
				while not id and tries < 40 do
					tries += 1
					local a = a0 + (math.sin(W.t * 3.1 + tries) * 0.5) * 1.5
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
			while not lay or W.t < W.rideAt + 6.5 do W.task.wait(0.05) end
			if o.mute then return end
			local ev, nextShot = {}, 0
			while not W.flown and W.alive(p) and p.Parent do -- the log, on my own machine
				local dt = W.task.wait(1 / 30)
				if ride.host == p.UserId then
					local out = {}
					local steer, hop = Ride.pilot(log, lay, o.skill or 0.8)
					if hop then
						Ride.hop(log, 1)
						W.input(p, "hop", {})
					end
					for _ = 1, 2 do Ride.step(log, lay, steer, dt / 2, out) end
					for _, e in out do table.insert(ev, e) end
					W.input(p, "drive", { s = log.s, x = log.x, vx = log.vx, v = log.v, y = log.y, vy = log.vy, a = log.air, w = log.wipe, ev = ev })
					ev = {}
				else W.input(p, "lean", { k = math.sin(W.t) }) end
				if o.shoot ~= false and W.t > nextShot then
					nextShot = W.t + 1 / prof.rate
					local s = W.mod.live.data.log.s
					local hit = false
					for _, e in lay.stump do if Ride.stumpAt(e, s) == "face" then W.input(p, "blast", { stump = e.n }) hit = true end end
					log.s = math.max(log.s, s)
					while log.next <= #lay.things and lay.things[log.next].s < log.s do log.next += 1 end
					local t = not hit and Ride.aim(log, lay, 80)
					if t then W.input(p, "blast", { i = t.i }) end
				end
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
if not only then
	-- the ride: every road can be ridden, joins up, and no two are the same
	local seen = {}
	for seed = 1, 60 do
		local lay = Ride.layout(seed * 7919, 1 + seed % 4, V3(0, 0, 0), -math.pi / 2)
		local key = ""
		for k, p in lay.pieces do
			key ..= string.sub(p.kind, 1, 1) .. p.turn
			if k < #lay.pieces then T.ok(((Ride.at(lay, k * Ride.L - 0.01, 9)) - (Ride.at(lay, k * Ride.L + 0.01, 9))).Magnitude < 0.1, "piece " .. k .. " joins the next") end
			T.ok(p.x < 60 and math.abs(p.z) < 1500, "it stays in its own valley: " .. p.x .. ", " .. p.z)
		end
		T.ok(not seen[key], "a new road")
		seen[key] = true
		for n = 1, 2 do T.ok(lay.stump[n].s + 415 + 85 * (lay.stump[n].rams - 0) <= lay.stump[n + 1].s + 1, "the stump gets its breath back") end
		T.ok(lay.stump[3].s + 100 + 170 + 45 + 240 < lay.total + 20, "and is done in time")
		local st, t, sink = Ride.new(lay), 0, 0
		while not st.done and t < 150 do
			local out = {}
			local steer, hop = Ride.pilot(st, lay, 0.7)
			if hop then Ride.hop(st, 1) end
			Ride.step(st, lay, steer, 1 / 60, out)
			t += 1 / 60
			local p = Ride.pieceAt(lay, st.s)
			local u = (st.s - p.s) / Ride.L
			if p.kind == "gap" and u > Ride.LIP + 0.01 and u < Ride.FAR then sink = math.min(sink, st.y - (p.y + Ride.prof("gap", Ride.FAR) + Ride.bank(st.x))) end
		end
		T.ok(st.done and t > 55 and t < 90, "about a minute and a quarter: " .. t)
		T.ok(sink > -6, "nobody falls down the ravine: " .. sink)
	end
end
local times = {}
for _, w in { "twig", "ash", "oak", "cinder" } do
	T.case("oak solo with " .. w, world({ players = 1, seed = 3, with = w }), "oak", function(W) play(W, { wait = 0.45 }) end, function(r, W)
		local d = W.mod.live.data
		times[w] = W.cracked and W.cracked - W.firstAt
		print(string.format("    cut for %.0f s, %d bites · %d of 5 lengths, %d/%d acorns, %d smashed, %d sheep, stump beaten %d fed %d, wiped out %d", times[w] or -1, W.count.bite, d.len, d.got, d.all, d.smash, d.sheep, d.beaten or 0, d.fed or 0, d.wipes or 0))
		T.ok(r.success and r.materials.oak >= 1 and r.materials.feather >= 1, "wood and a feather")
		T.ok(not W.auto, "the rider steers, not the server")
		T.ok(W.took < 190, "in time")
		T.ok(d.got > 20 and d.smash > 5, "there is plenty to hit")
	end)
end
if not only then
	T.ok(times.twig > times.cinder, "a better wand is quicker")
	T.ok(times.twig < 45 and times.cinder > 3, "never a chore, never nothing")
end
T.case("oak from the wrong side", world({ players = 1, seed = 5 }), "oak", function(W) play(W, { at = 150 }) end, function(r) T.ok(r.success, "it goes down the mountain all the same") end)
T.case("oak, four of them", world({ players = 4, seed = 5, with = "oak" }), "oak", function(W) play(W, {}) end, function(r, W) T.ok(r.success and W.took < 170, "together") T.ok(#W.flown > -1 and W.mod.live.data.len >= 1, "home") end)
T.case("oak, nobody steers", world({ players = 1, seed = 7 }), "oak", function(W) play(W, { mute = true }) end, function(r, W) T.ok(W.auto, "the log finds its own way") T.ok(r.success and W.mod.live.data.hits > 0, "badly") end)
T.case("oak, nobody lifts a finger", world({ players = 2, seed = 4 }), "oak", function(W) play(W, { idle = true }) end, function(r, W) T.ok(W.mod.live.data.wind and r.success, "the wind does it, and off they go") end)
T.case("oak, everyone leaves", world({ players = 2, seed = 4 }), "oak", function(W) play(W, {}) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end, function(r, W) T.ok(r.why == "gone" and W.took < 30, "ends at once") end)
T.case("oak, the one who steers leaves halfway", world({ players = 2, seed = 9 }), "oak", function(W)
	play(W, {})
	W.task.spawn(function()
		while not (W.mod and W.mod.live and W.mod.live.data.log and W.mod.live.data.log.s > 900) do W.task.wait(0.1) end
		W.leave(W.players[1])
	end)
end, function(r, W) T.ok(r.success and W.took < 200, "the other one takes over") end)
T.case("oak, cheats", world({ players = 1, seed = 9 }), "oak", function(W)
	play(W, { mute = true })
	local p = W.players[1]
	W.bot(p, function()
		W.task.wait(0.15)
		for i = 1, 60 do W.input(p, "bite", { id = i % 144 + 1, seq = i }) end
		for _, v in { { id = 1.5, seq = 1 }, { id = 999, seq = 1 }, { id = 3, seq = 0 / 0 }, { id = "x" }, {} } do W.input(p, "bite", v) end
		W.task.wait(0.1)
		T.ok(W.mod.live.data.bites == 0, "nothing from across the clearing")
		while not W.mod.live.data.log do W.task.wait(0.1) end
		local L = W.mod.live.data.log
		for _, v in { { s = 3700, x = 0, vx = 0, v = 0, y = 0, vy = 0 }, { s = 0 / 0, x = 0, vx = 0, v = 0, y = 0, vy = 0 }, { s = "x" }, {} } do W.input(p, "drive", v) end
		T.ok(L.s < 60, "no short cuts")
		local ev = {}
		for i = 200, 240 do table.insert(ev, { "got", i }) end
		W.input(p, "drive", { s = L.s, x = 0, vx = 0, v = 0, y = 0, vy = 0, ev = ev })
		W.input(p, "blast", { i = 250 })
		W.input(p, "blast", { stump = 3 })
		W.input(p, "blast", { i = 0 / 0 })
		T.ok(W.mod.live.data.got == 0, "nothing from down the mountain")
	end)
end, function(r) T.ok(r.success, "and it goes on") end)
-- ── the first time: one thing at a time ──
T.case("oak, the very first time", world({ players = 1, seed = 31, with = "twig" }), "oak", function(W)
	plant(W)
	local p = W.players[1]
	local cl, seen = W.client(p), {}
	W.bot(p, function()
		local d = function() return W.mod.live and W.mod.live.data end
		W.task.wait(2)
		local C = cl.mission.live
		local old = C.hint
		C.hint = function(self, a, t) table.insert(seen, a or "-") return old(self, a, t) end
		T.ok(next(d().st.seam) ~= nil, "a light in the grain before the first blow")
		local id = next(d().st.seam)
		W.task.wait(12)
		T.ok(next(d().st.seam) == id, "and it waits")
		W.goTo(p, W.markers.Oak.Position + V3(-3, 0, 36), 14, 2, 30)
		W.task.wait(1)
		T.ok(seen[#seen] == "Cast", "near it, the button: " .. table.concat(seen, " "))
	end)
end, function(r) T.ok(r ~= nil, "and the wind ends it") end)
-- ── the real client: aims with its own eyes, cuts with one button, rides with a stick and two ──
for _, w in { "twig", "cinder" } do
	for n = 1, if w == "twig" then 1 else 2 do
	T.case("oak through the real client, " .. w .. " x" .. n, world({ players = n, seed = 12 + n, with = w }), "oak", function(W)
		plant(W)
		local foot = W.markers.Oak.Position
		table.insert(W.listeners, function(_, name, kind) if name == "MissionCue" and kind == "oak_crack" then W.cracked = W.cracked or W.t end end)
		for i, p in W.players do
			local cl = W.client(p)
			W.bot(p, function()
				local d = function() return W.mod.live and W.mod.live.data end
				W.goTo(p, foot + V3(-16, 0, i * 2), 14, 1, 30)
				W.firstAt = W.firstAt or W.t
				local k = 0
				while not d().cracked and W.t < 220 do
					k += 1
					cl.lookAt(foot + V3(-3, 4.6 + 3.4 * (0.5 + 0.5 * math.sin(k * 1.7)), 5.5 * math.sin(k * 0.61)))
					cl.press("Cast", 0.7)
				end
				local hop = false
				cl.mission.live.pilot = function(st, lay)
					local s, h = Ride.pilot(st, lay, 0.75)
					hop = h
					return s
				end
				while not d().log or d().log.s < 60 do W.task.wait(0.1) end
				cl.controls.pressed:Fire("Cast")
				while d().log.s < d().lay.total - 2 do
					W.task.wait(1 / 30)
					if hop then cl.press("Jump", 0.05) end
				end
				cl.controls.released:Fire("Cast", 1)
			end)
		end
	end, function(r, W)
		local d = W.mod.live.data
		print(string.format("    %d of 5 lengths, %d/%d acorns, %d smashed, %d sheep, stump beaten %d fed %d, wiped out %d, server had to steer %.1f s", d.len, d.got, d.all, d.smash, d.sheep, d.beaten or 0, d.fed or 0, d.wipes or 0, d.auto or 0))
		T.ok(r.success and d.got > 30, "down the mountain with a stick and two buttons")
		T.ok((d.auto or 0) < 2, "the player's own machine steers")
		T.ok((d.stumpHits or 0) > 3, "and the stump is hit")
		local S, bad = require("../../src/shared/gen/Sounds"), {}
		for name in W.soundNames do if not (S.regions[name] or S.variants[name]) then table.insert(bad, name) end end
		T.ok(#bad == 0, "every sound is there: " .. table.concat(bad, ", "))
	end)
	end
end
T.done()
