--!nocheck
-- lune run tools/tests/missions_wood [case] [talk]   The Walking Wood, played by bots through the server alone and through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local FLAT = V3(1, 0, 1)
-- o: look = seconds between two glances back, blind = never looks back, nowand = never flashes, nobody = stands at the start, far = walks off and stays
local function play(W, o)
	local d = function() return W.mod.live and W.mod.live.data or {} end
	for i, p in W.players do
		W.bot(p, function()
			while not d().trees do W.task.wait(0.1) end
			local shot, back, n = 0, 0, 0
			while W.mod.live and W.alive(p) and p.Parent do
				local x = d()
				n += 1
				if not x.taken then
					W.goTo(p, W.markers.HeartStone, 9, 5, 1)
				elseif x.phase == "done" then W.task.wait(0.5)
				else
					local s = x.trail.near(W.pos(p))
					local to, dir = x.trail.at(math.min(x.trail.total, s + 7))
					if s > x.trail.total - 6 then to = W.markers.Inside.Position end
					local ahead = ((to - W.pos(p)) * FLAT)
					ahead = if ahead.Magnitude > 0.1 then ahead.Unit else dir
					local bd, bt = 99, nil
					for _, t in x.trees do local v = ((t.a.Position - W.pos(p)) * FLAT).Magnitude if v < bd and t.root < W.t and not t.lamp then bd, bt = v, t end end
					local run = x.phase == "run"
					-- a glance back now and then, sooner if something is close
					if not o.blind and not run and W.t > back then
						back = W.t + (o.look or 1.7) + (i % 2) * 0.4
						W.look(p, -ahead)
						W.task.wait(0.45)
						if not o.nowand and bt and bd < 13 and W.t > shot then
							shot = W.t + 8.6
							W.input(p, "flash", { dir = ((bt.a.Position - W.pos(p)) * FLAT).Unit })
						end
					end
					for _, q in W.players do -- somebody has been picked up
						if q ~= p and W.mod.live and W.mod.live:isHeld(q) and not o.nowand then W.input(p, "flash", { dir = ((W.pos(q) - W.pos(p)) * FLAT + V3(0.01, 0, 0)).Unit }) end
					end
					W.look(p, ahead)
					W.goTo(p, to, if run then 15.6 elseif o.sprint then 12.8 else 8, 1.5, if run then 0.5 else 0.35)
				end
				W.task.wait(0.02)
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
		print("      played: " .. table.concat(d(W).played, " ") .. " · caught " .. d(W).grabs .. " · flashes " .. (d(W).flashes or 0))
		T.ok(r.success and r.materials.heartwood >= 1, "home with the heart")
		T.ok(W.took < 230 and W.took > 60, "a good length, " .. W.took)
		T.ok(W.flags.allies and W.flags.allies.wood == "kind" and W.flags.sapling, "the small one stays")
	end)
end
do -- no two nights the same
	local seen = {}
	for seed = 1, 5 do
		case("wood, night " .. seed, 1, { seed = seed * 13 }, function(r, W)
			local k = table.concat(d(W).hand, " ")
			T.ok(not seen[k], "another hand: " .. k)
			seen[k] = true
			T.ok(r.success and #d(W).played >= 5, "and it was played: " .. #d(W).played)
		end)
	end
end
case("wood trio", 3, { seed = 5 }, function(r) T.ok(r.success, "wins") end)
case("wood four", 4, { seed = 8, with = "twig" }, function(r) T.ok(r.success, "wins") end)
case("wood solo, runs and never turns round", 1, { blind = true, sprint = true, nowand = true, seed = 4 }, function(r, W)
	print("      caught " .. d(W).grabs) T.ok(d(W).grabs >= 3 and d(W).pieces == 1, "it is caught (" .. d(W).grabs .. ")")
	T.ok(r.success and r.materials.heartwood >= 1, "and still brings something home")
end)
case("wood, nobody lifts a finger", 2, { nobody = true, seed = 4 }, function(r) T.ok(not r.success and not r.materials.heartwood, "nobody is paid") end)
case("wood, partner quits halfway", 2, { seed = 9 }, function(r) T.ok(r.success, "the other one finishes") end, function(W) W.task.delay(50, function() W.leave(W.players[2]) end) end)
case("wood, everyone leaves", 2, { seed = 9 }, function(r, W) T.ok(r.why == "gone" and W.took < 25, "ends at once") end, function(W) W.task.delay(18, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
T.case("wood, a tree that is looked at stays where it is", { map = "Area_wood", players = 1, seed = 2 }, "wood", function(W)
	W.bot(W.players[1], function(p)
		while not (W.mod.live and W.mod.live.data.trees) do W.task.wait(0.1) end
		W.goTo(p, W.markers.HeartStone, 9, 5, 5)
		W.task.wait(4)
		local moved = 0
		for n = 1, 40 do
			local x = W.mod.live.data
			local h = x.trees[n % 5 + 1]
			W.lookAt(p, h.a.Position + V3(0, 6, 0))
			W.task.wait(0.15)
			W.task.wait(0.1)
			local at, g0 = h.a.Position, x.grabs
			for _ = 1, 8 do W.lookAt(p, h.a.Position + V3(0, 6, 0)) W.task.wait(0.1) if x.dark or h.has or h.red then at = h.a.Position end end
			if (at - W.pos(p)).Magnitude < 78 and not x.dark and not h.has and not h.red and g0 == x.grabs and h.shy < W.t + 5 and not W.mod.live:isHeld(p) then T.ok((h.a.Position - at).Magnitude < 0.01, "moved while watched") end
		end
	end)
end, function() end, 1.2)
T.case("wood, cheats", { map = "Area_wood", players = 1, seed = 2 }, "wood", function(W)
	W.bot(W.players[1], function(p)
		W.task.wait(1)
		for _, v in { { dir = 5 }, { dir = V3(0, 0, 0) }, { dir = V3(9, 9, 9) }, { dir = V3(0 / 0, 0, 0) }, {} } do W.input(p, "flash", v) end
		W.goTo(p, W.markers.HeartStone, 9, 5, 5)
		W.task.wait(1)
		for _ = 1, 30 do W.input(p, "flash", { dir = V3(1, 0, 0) }) end
		W.task.wait(0.5)
		T.ok(d(W).flashes == 1, "one flash at a time")
	end)
end, function(r) T.ok(not r.success, "no pay") end, 0.3)
-- ── the real client ──
for _, w in { "twig", "ash" } do
	T.case("wood through the real client, " .. w, { map = "Area_wood", players = 1, seed = 12, wand = WANDS[w] }, "wood", function(W)
		local p = W.players[1]
		local cl = W.client(p)
		W.bot(p, function()
			local x = function() return W.mod.live and W.mod.live.data end
			while not (x() and x().trees) do W.task.wait(0.1) end
			local n = 0
			while W.mod.live and x().phase ~= "done" do
				n += 1
				local e = x()
				if not e.taken then W.goTo(p, W.markers.HeartStone, 9, 5, 1) else
					local s = e.trail.near(W.pos(p))
					local to = e.trail.at(math.min(e.trail.total, s + 7))
					if s > e.trail.total - 6 then to = W.markers.Inside.Position end
					local dir = ((to - W.pos(p)) * FLAT + V3(0.01, 0, 0)).Unit
					if n % 4 == 0 and e.phase ~= "run" then
						cl.look = -dir
						W.task.wait(0.4)
						cl.press("Jump", 0.05)
						if n % 12 == 0 then cl.press("Cast", 0.05) end
					end
					cl.look = dir
					W.goTo(p, to, if e.phase == "run" then 15.5 else 8, 1.5, 0.5)
				end
				W.task.wait(0.02)
			end
		end)
	end, function(r, W)
		T.ok(r.success and r.materials.heartwood >= 1, "home with the heart")
		T.ok((d(W).flashes or 0) >= 1, "flashed with its own button")
		local S, bad = require("../../src/shared/gen/Sounds"), {}
		for name in W.soundNames do if not (S.regions[name] or S.variants[name]) then table.insert(bad, name) end end
		T.ok(#bad == 0, "every sound is there: " .. table.concat(bad, ", "))
	end)
end
T.done()
