--!nocheck
-- lune run tools/tests/missions_church [case] [talk]   The Drowned Bell: rung and robbed by bots through the server alone, then through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3 = R.Vector3.new
local FLAT = V3(1, 0, 1)
local seqs = 0
local function press(W, p, v)
	seqs += 1
	v.seq = seqs
	W.input(p, "pt", v)
end
local d = function(W) return W.mod.live and W.mod.live.data or {} end
local function flat(a, b) return ((a - b) * FLAT).Magnitude end
-- the bell furthest from me; the nearest dry stone or place in the middle to a thing
local function farBell(W, p)
	local best, bd = 1, -1
	for i = 1, 4 do local dd = flat(W.markers["Bell" .. i].Position, W.pos(p)) if dd > bd and dd < 92 then best, bd = i, dd end end
	return best
end
local function stone(W, at)
	local best, bd = nil, 1e9
	for i = 1, 6 do local q = W.markers["Dry" .. i].Position local dd = flat(q, at) if dd < bd then best, bd = q, dd end end
	return best, bd
end
-- o: quiet (walks) or not (runs), nobell = never rings to be safe
local function play(W, o, cl)
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).P do W.task.wait(0.1) end
			local speed = if o.loud then 15 else 7.5
			W.goTo(p, W.markers.Dry1, 14, 2, 20)
			local function hit(id, at)
				if cl and cl[p] then
					cl[p].lookAt(at)
					W.task.wait(0.08)
					cl[p].press("Cast", 0.05)
				else press(W, p, { id = id }) end
			end
			while W.mod.live and W.alive(p) and not d(W).free do
				W.task.wait(0.15)
				local x = d(W)
				local P = x.P
				if x.phase == "loose" then
					local best, bd = nil, 1e9
					for id, q in P.list do if q.kind == "scale" and q.on ~= false then local dd = flat(q.actor.Position, W.pos(p)) if dd < bd then best, bd = id, dd end end end
					if best then
						local q = P.list[best]
						local at = stone(W, q.actor.Position)
						if x.S.mode ~= "bell" and not o.nobell and flat(x.S.a.Position, q.actor.Position) < 45 then
							local b = farBell(W, p)
							hit("b" .. b, W.markers["Bell" .. b].Position + V3(0, 5, 1))
							W.task.wait(0.7)
						end
						if flat(at, q.actor.Position) < 22 then W.goTo(p, at, speed, 1.5, 9) end
						if x.S.mode == 'strike' then W.goTo(p, W.pos(p) + V3(-9 * math.sign(W.pos(p).X - W.origin.X + 0.1), 0, 4), 15, 1, 1.5) W.task.wait(1) elseif o.nobell ~= true and x.S.mode ~= 'bell' and flat(x.S.a.Position, q.actor.Position) < 45 then W.task.wait(0.1) elseif (P.pos(q) - W.pos(p)).Magnitude < 27 then hit(best, P.pos(q)) W.task.wait(0.42)
						else W.goTo(p, q.actor.Position, speed, 16, 3) end
					end
				else
					if x.S.mode ~= "bell" and i == 1 then
						local b, bd = 1, 1e9
						for k = 1, 4 do local dd = flat(W.markers["Bell" .. k].Position, W.pos(p)) if dd < bd then b, bd = k, dd end end
						hit("b" .. b, W.markers["Bell" .. b].Position + V3(0, 5, 1))
						W.task.wait(0.8)
					elseif x.S.up then
						local at = x.S.a.Position + V3(0, 9, 0)
						if (at - W.pos(p)).Magnitude > 55 then W.goTo(p, stone(W, x.S.a.Position), speed, 2, 4) else hit("wild", at) W.task.wait(0.35) end
					end
				end
			end
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_church", players = k, seed = o.seed or 3, wand = WANDS[o.with or "ash"] }, "church", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, check)
end
for _, w in { "twig", "ash", "oak", "whisker", "serpent", "tempest", "cinder" } do
	case("church solo with " .. w, 1, { with = w }, function(r, W)
		T.ok(r.success and r.materials.serpent == 4, "four scales")
		T.ok(W.flags.allies and W.flags.allies.serpent == "kind", "it remembers")
		T.ok(W.took > 40 and W.took < 300, "a good length " .. W.took)
	end)
end
case("church solo, runs about", 1, { loud = true, nobell = true, seed = 5 }, function(r, W) T.ok(r.materials.serpent ~= nil or r.why == "down", "one or the other") end)
case("church trio", 3, { seed = 6 }, function(r) T.ok(r.success, "wins") end)
case("church four, twigs, loud", 4, { seed = 8, with = "twig", loud = true }, function(r) T.ok(r.success, "wins") end)
case("church, nobody comes", 2, { nobody = true, seed = 4 }, function(r, W) T.ok(not r.success and W.took < 200, "it is left in peace") end)
case("church, all down", 2, { seed = 9 }, function(r) T.ok(r.why == "down", "ends") end, function(W) W.task.delay(25, function() for _, p in W.players do W.hp[p] = 0 end end) end)
case("church, partner leaves", 2, { seed = 9 }, function(r) T.ok(r.success, "the other one finishes") end, function(W) W.task.delay(30, function() W.leave(W.players[2]) end) end)
case("church, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
T.case("church, splashes about in front of it", { map = "Area_church", players = 1, seed = 2 }, "church", function(W)
	W.bot(W.players[1], function(p)
		while not d(W).S do W.task.wait(0.1) end
		while W.mod.live and W.alive(p) and (d(W).strikes or 0) < 2 and W.t < 80 do
			W.root(p).CFrame = R.CFrame.new(W.origin + V3(8 * math.sin(W.t * 1.7), 1, 3 + 8 * math.cos(W.t * 1.7))) -- (the test's floor is the water: walk him in by hand)
			W.task.wait(0.1)
		end
		T.ok((d(W).strikes or 0) > 0, "it comes for you")
		-- and standing still loses it
		W.hp[p] = 100
		W.task.wait(8)
		T.ok(d(W).S.mode == "roam", "stand still and it goes away, " .. d(W).S.mode)
	end)
end, function() end, 1.8)
T.case("church, cheats", { map = "Area_church", players = 1, seed = 2, wand = WANDS.ash }, "church", function(W)
	W.bot(W.players[1], function(p)
		W.task.wait(1)
		for i = 1, 30 do for _, id in { "s1", "s2", "s3", "s9", "wild" } do press(W, p, { id = id }) end end
		W.task.wait(0.3)
		T.ok(#d(W).got == 0, "nothing from the graveyard")
	end)
end, function() end, 0.2)
for _, w in { "twig", "ash" } do
	T.case("church through the real client, " .. w, { map = "Area_church", players = 1, seed = 12, wand = WANDS[w] }, "church", function(W)
		local p = W.players[1]
		play(W, {}, { [p] = W.client(p) })
	end, function(r, W) T.ok(r.success and r.materials.serpent == 4, "one button, " .. tostring(d(W).rung) .. " rings") end)
end
T.done()
