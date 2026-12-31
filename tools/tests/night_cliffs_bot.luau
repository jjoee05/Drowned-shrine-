--!nocheck
-- Bots for the Last Ember, for tools/tests/missions_cliffs and tools/night_cliffs_film. Owner: nights.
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
return { play = play, d = d, press = press }
