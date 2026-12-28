--!nocheck
-- lune run tools/tests/missions_cliffs [case] [talk]   The Last Ember: carried up by bots through the server alone, then through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame
local seqs = 0
local function press(W, p, v)
	seqs += 1
	v.seq = seqs
	W.input(p, "pt", v)
end
local d = function(W) return W.mod.live and W.mod.live.data or {} end
-- the way up: ledges and shelters in order of height. Bots are carried from one to the next at walking pace (the test world has no ladders)
local function route(W)
	local l = {}
	for i = 1, 12 do
		local at, clear = W.markers["Climb" .. i].Position, true
		for k = 1, 6 do if (W.markers["Shelter" .. k].Position - at).Magnitude < 7 then clear = false end end
		if clear then l[#l + 1] = { at = at } end
	end
	for i = 1, 6 do l[#l + 1] = { at = W.markers["Shelter" .. i].Position, fire = i } end
	l[#l + 1] = { at = W.markers.Top.Position }
	l[#l + 1] = { at = W.markers.Nest.Position + V3(0, 0, 14), nest = true }
	table.sort(l, function(a, b) return a.at.Y < b.at.Y end)
	return l
end
local function climb(W, p, to, speed, tick)
	while W.mod.live and W.alive(p) do
		local at = W.pos(p) - V3(0, 3, 0)
		local v = to - at
		if v.Magnitude < 1.2 then return true end
		local dt = W.task.wait(0.1)
		if not W.root(p).Anchored then W.root(p).CFrame = CF.new(at + v.Unit * math.min(v.Magnitude, speed * dt) + V3(0, 3, 0)) end
		if tick and tick() then return false end
	end
	return false
end
-- o: still = never breaks a gust   slow
local function play(W, o, cl)
	for i, p in W.players do
		local gust = nil
		table.insert(W.listeners, function(q, name, kind, x)
			if q ~= p or name ~= "MissionCue" then return end
			if kind == "cl_gust" then gust = x x.seen = W.t end
		end)
		W.bot(p, function()
			while not d(W).P do W.task.wait(0.1) end
			local way = route(W)
			local function hit(id, at)
				if cl then
					cl.lookAt(at)
					W.task.wait(0.1)
					cl.press("Cast", 0.05)
				else press(W, p, { id = id }) end
				W.task.wait(0.6)
			end
			while W.mod.live and W.alive(p) and not d(W).nested do
				W.task.wait(0.1)
				local x = d(W)
				if x.P.by.ember ~= p then
					if p == W.players[1] then
						climb(W, p, x.ember.Position + V3(0, -0.5, 6), 14)
						hit("ember", x.ember.Position + V3(0, 0.6, 0))
					else climb(W, p, x.ember.Position + V3(i, -2, 3), 12, function() return true end) end
				else
					local at, bd = 1, 1e9 -- where am I on the way, and what comes next
					for j, q in way do local dd = (q.at - (W.pos(p) - V3(0, 3, 0))).Magnitude if dd < bd then at, bd = j, dd end end
					local nxt = way[math.min(#way, if bd < 2.6 then at + 1 else at)]
					local here = way[at]
					if bd < 2.6 and (here.fire and not x.fires[here.fire].lit or here.nest) then nxt = here end
					local ok = climb(W, p, nxt.at, o.speed or 9.6, function()
						if gust and not o.still and not gust.done then
							gust.done = true
							if cl then
								cl.look = -gust.dir
								W.task.wait(0.5)
								for _ = 1, 3 do cl.press("Cast", 0.05) W.task.wait(0.4) end
							else
								W.look(p, -gust.dir)
								W.task.wait(0.5)
								for _ = 1, 3 do press(W, p, {}) W.task.wait(0.4) end
							end
						end
						return x.P.by.ember ~= p
					end)
					if ok and nxt.fire then hit("f" .. nxt.fire, x.fires[nxt.fire].at + V3(0, 1, 0)) elseif ok and nxt.nest then hit("nest", W.markers.Nest.Position + V3(0, 1.5, 0)) end
				end
			end
			while W.mod.live and W.alive(p) do
				W.task.wait(0.5)
				local x = d(W)
				for k = 1, 2 do local q = x.P and x.P.list["p" .. k] if q and q.on ~= false and not x.P.by["p" .. k] then hit("p" .. k, q.actor.Position) end end
			end
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_cliffs", players = k, seed = o.seed or 3, wand = WANDS[o.with or "ash"] }, "cliffs", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, check)
end
for _, w in { "twig", "ash", "oak", "whisker", "serpent", "tempest", "cinder" } do
	case("cliffs solo with " .. w, 1, { with = w }, function(r, W)
		T.ok(r.success and r.materials.phoenix >= 1, "a plume")
		T.ok(d(W).lit == 6, "every beacon") print("    lowest flame", d(W).low, "gusts on it", d(W).blown)
		T.ok(W.flags.allies and W.flags.allies.phoenix == "kind", "it remembers")
		T.ok(W.took > 60 and W.took < 420, "a good length " .. W.took)
	end)
end
case("cliffs solo, never turns to the wind", 1, { still = true, with = "twig", seed = 5 }, function(r, W) T.ok((d(W).blown or 0) >= 4, "it is blown about") print("    lowest flame", d(W).low, d(W).sparks) T.ok(r.success, "and it still gets there, lost " .. d(W).lost) end)
case("cliffs solo, dawdles", 1, { still = true, speed = 4, seed = 5 }, function(r, W) T.ok((d(W).sparks or 0) >= 1, "it dies to a spark (" .. d(W).lost .. " lost)") end)
case("cliffs trio", 3, { seed = 6 }, function(r) T.ok(r.success, "wins") end)
case("cliffs, nobody comes", 2, { nobody = true, seed = 4 }, function(r, W) T.ok(not r.success and W.took < 180, "it goes out") end)
case("cliffs, the one with the ember leaves", 2, { seed = 9 }, function(r) T.ok(r.success, "the other one takes it on") end, function(W) W.task.delay(40, function() W.leave(W.players[1]) end) end)
case("cliffs, all down", 2, { seed = 9 }, function(r) T.ok(r.why == "down", "ends") end, function(W) W.task.delay(30, function() for _, p in W.players do W.hp[p] = 0 end end) end)
case("cliffs, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
T.case("cliffs, falls off", { map = "Area_cliffs", players = 1, seed = 2, wand = WANDS.ash }, "cliffs", function(W)
	W.bot(W.players[1], function(p)
		while not d(W).P do W.task.wait(0.1) end
		local a = W.markers.Shelter2.Position
		for i = 0, 14 do
			W.root(p).CFrame = CF.new(a + V3(0, 100 - i * 5, 40))
			W.task.wait(0.1)
			if W.dmgTaken > 0 then break end
		end
		T.ok(W.dmgTaken > 0 and W.pos(p).Y < 12, "wakes up by the last fire")
	end)
end, function() end, 0.3)
for _, w in { "twig", "ash" } do
	T.case("cliffs through the real client, " .. w, { map = "Area_cliffs", players = 1, seed = 12, wand = WANDS[w] }, "cliffs", function(W) play(W, {}, W.client(W.players[1])) end, function(r, W) T.ok(r.success and (d(W).broke or 0) >= 2, "one button, " .. tostring(d(W).broke) .. " gusts broken, lost " .. tostring(d(W).lost)) end)
end
T.done()
