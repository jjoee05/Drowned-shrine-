--!nocheck
-- lune run tools/tests/missions_wood [case] [talk]   The Walking Wood, played by bots through the server alone and through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local FLAT = V3(1, 0, 1)
local seqs = 0
local function press(W, p, id)
	seqs += 1
	W.input(p, "pt", { id = id, seq = seqs })
end
-- o: watch = how often it glances back (s) while it works, stare = never looks away from the light, idle = stops where it is after the first stop, blind = never flashes
local function play(W, o)
	local d = function() return W.mod.live and W.mod.live.data or {} end
	for i, p in W.players do
		W.bot(p, function()
			while not d().small do W.task.wait(0.1) end
			local n = 0
			local function danger(r) -- the nearest tree that is coming, if it is close
				local best, bd = nil, r
				for _, t in d().trees do
					local dist = ((t.a.Position - W.pos(p)) * FLAT).Magnitude
					if t.kind == "walker" and t.root < W.t + 0.5 and dist < bd then best, bd = t, dist end
				end
				return best
			end
			while W.mod.live and W.alive(p) do
				n += 1
				local x = d()
				if x.phase == "follow" then
					local h = x.heart.a.Position
					if o.idle and x.stop >= 1 then W.task.wait(0.5) W.look(p, V3(1, 0, 0)) continue end
					if o.stare then W.lookAt(p, h + V3(0, 5, 0)) W.goTo(p, h, 10, 9, 0.4) W.task.wait(0.1) continue end
					if n % 3 == 0 then W.lookAt(p, h + V3(0, 5, 0)) W.task.wait(0.3) else W.look(p, V3(math.sin(n * 1.9), 0, math.cos(n * 1.9))) W.task.wait(0.25) end
					local t = danger(13)
					if t and not o.blind then W.lookAt(p, t.a.Position + V3(0, 5, 0)) press(W, p, "t" .. t.id) end
					W.goTo(p, h, 11, 9 + i, 0.7)
				elseif x.phase == "heart" then
					if ((W.pos(p) - x.heart.a.Position) * FLAT).Magnitude > 12 + i then W.goTo(p, x.heart.a.Position, 12, 10 + i, 1) end
					local t = n % (o.watch or 4) == 0 and danger(24)
					if t and not o.blind then W.lookAt(p, t.a.Position + V3(0, 5, 0)) press(W, p, "t" .. t.id) W.task.wait(0.45)
					else W.lookAt(p, x.heart.a.Position + V3(0, 5, 0)) press(W, p, "t1") W.task.wait(0.4) end
				elseif x.phase == "home" then
					W.lookAt(p, W.markers.Exit.Position + V3(0, 4, 0))
					local t = n % 2 == 0 and danger(18)
					for _, l in x.lumps do
						if l.thief and not o.blind then t = l.thief elseif not l.lost and not x.P.by[l.id] and (l.a.Position - W.pos(p)).Magnitude < 40 then press(W, p, l.id) W.task.wait(0.4) end
					end
					if t and not o.blind then W.lookAt(p, t.a.Position + V3(0, 5, 0)) W.task.wait(0.1) press(W, p, "t" .. t.id) W.task.wait(0.3) end
					W.task.wait(0.05) W.goTo(p, W.markers.Exit, 14.5, 5, 0.8)
				else W.task.wait(0.5) end
			end
		end)
	end
end
local d = function(W) return W.mod.live.data end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_wood", players = k, seed = o.seed or 3, wand = WANDS[o.with or "ash"] }, "wood", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, check)
end
for _, w in { "twig", "ash", "oak", "serpent", "tempest", "cinder", "whisker" } do
	case("wood solo with " .. w, 1, { with = w }, function(r, W)
		T.ok(r.success and r.materials.heartwood >= 2, "wins heartwood")
		T.ok(W.flags.allies and W.flags.allies.wood == "kind", "the wood remembers")
		T.ok(W.took < 300 and W.took > 45, "a good length, " .. W.took)
		T.ok((d(W).flashes or 0) >= 1, "the wand was needed")
	end)
end
case("wood trio", 3, { seed = 5 }, function(r) T.ok(r.success and r.materials.heartwood >= 2, "wins") end)
case("wood four", 4, { seed = 8, with = "twig" }, function(r) T.ok(r.success, "wins") end)
case("wood solo, never turns round", 1, { blind = true, seed = 4 }, function(r, W)
	T.ok(d(W).grabs >= 2 and W.dmgTaken > 0, "it is caught (" .. d(W).grabs .. ")")
	T.ok(r.success and r.materials.heartwood <= 3, "and still brings something home")
end)
case("wood solo, never looks away", 1, { stare = true, seed = 6 }, function(r, W)
	local told = false
	for _, g in W.goals do if string.find(g, "Look away") then told = true end end
	T.ok(told, "the game says why nothing moves")
end)
case("wood solo, stops in the middle", 1, { idle = true, seed = 6 }, function(r, W) T.ok(d(W).grabs >= 1, "the trees come") end)
case("wood, nobody lifts a finger", 2, { nobody = true, seed = 4 }, function(r) T.ok(not r.success and not r.materials.heartwood, "nobody is paid") end)
case("wood, partner quits with a piece in the air", 2, { seed = 9 }, function(r) T.ok(r.success, "the other one finishes") end, function(W)
	W.task.spawn(function()
		while not (W.mod and W.mod.live and W.mod.live.data.phase == "home") do W.task.wait(0.3) end
		W.task.wait(2)
		W.leave(W.players[2])
	end)
end)
case("wood, all knocked out", 3, { seed = 9 }, function(r) T.ok(r.why == "down" and not r.success, "ends when all are down") end, function(W) W.task.delay(20, function() for _, p in W.players do W.hp[p] = 0 end end) end)
case("wood, everyone leaves", 2, { seed = 9 }, function(r, W) T.ok(r.why == "gone" and W.took < 25, "ends at once") end, function(W) W.task.delay(18, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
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
			if (at - W.pos(p)).Magnitude < 78 then T.ok((h.a.Position - at).Magnitude < 0.01, "moved while watched") end
		end
	end)
end, function() end, 1.2)
T.case("wood, cheats", { map = "Area_wood", players = 1, seed = 2 }, "wood", function(W)
	W.bot(W.players[1], function(p)
		W.task.wait(1)
		for i = 1, 60 do W.input(p, "pt", { id = "t1", seq = i }) W.input(p, "pt", { id = "l1", seq = i }) end
		for _, v in { { id = {}, seq = 1 }, { id = "t99", seq = 1 }, { seq = 0 / 0 }, { id = "t3" }, { at = 5, seq = 3 }, {} } do W.input(p, "pt", v) end
		W.task.wait(0.5)
		T.ok(d(W).pull == 0, "nothing comes out from across the wood")
	end)
end, function(r) T.ok(not r.success, "no pay") end, 0.2)
-- ── the real client: its own eyes, one button ──
for _, w in { "twig", "ash" } do
	T.case("wood through the real client, " .. w, { map = "Area_wood", players = 1, seed = 12, wand = WANDS[w] }, "wood", function(W)
		local p = W.players[1]
		local cl = W.client(p)
		W.bot(p, function()
			local x = function() return W.mod.live and W.mod.live.data end
			while not (x() and x().small) do W.task.wait(0.1) end
			local n = 0
			while W.mod.live and x().phase ~= "done" do
				n += 1
				W.task.wait(0.1)
				local e = x()
				if e.phase == "follow" then
					cl.look = V3(math.sin(n * 0.6), 0, math.cos(n * 0.6))
					W.goTo(p, e.heart.a.Position, 11, 9, 0.5)
				elseif e.phase == "heart" then
					local t, bd = nil, 20
					for _, q in e.trees do local dd = ((q.a.Position - W.pos(p)) * FLAT).Magnitude if q.kind == "walker" and q.root < W.t and dd < bd then t, bd = q, dd end end
					if t and n % 3 == 0 then
						cl.lookAt(t.a.Position + V3(0, 4, 0))
						W.task.wait(0.1)
						cl.press("Cast", 0.05)
						W.task.wait(0.2)
					else
						W.goTo(p, e.heart.a.Position, 12, 11, 1)
						cl.lookAt(e.heart.a.Position + V3(0, 4, 0))
						W.task.wait(0.05)
						cl.press("Cast", 1)
					end
				else
					cl.lookAt(W.markers.Exit.Position + V3(0, 4, 0))
					W.goTo(p, W.markers.Exit, 14.5, 5, 1.2)
				end
			end
		end)
	end, function(r, W)
		T.ok(r.success and r.materials.heartwood >= 1, "home with heartwood")
		T.ok((d(W).flashes or 0) >= 1, "flashed a tree with its own button")
	end)
end
T.done()
