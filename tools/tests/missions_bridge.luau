--!nocheck
-- lune run tools/tests/missions_bridge [case] [talk]   The Bridge Troll: caught and thrown back by bots through the server alone, then through the real client code.
local T = require("./missions_util")
local WANDS = require("./night_wands")
local NT = require("../../src/shared/night_troll")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame
local d = function(W) return W.mod.live and W.mod.live.data or {} end
local FLAT = V3(1, 0, 1)
-- the nearest thing still coming at p, and how long until it lands
local function coming(W, p)
	local best, bt = nil, 9
	for _, t in d(W).things or {} do
		if t.state == "air" then
			local left = t.t0 + t.time - (1000 + W.t)
			if ((t.to - W.pos(p)) * FLAT).Magnitude < 14 and left < bt then best, bt = t, left end
		end
	end
	return best, bt
end
-- o: skill = how often it bothers to catch   lead = when it presses   greed = how long it holds after the first one   nobody
local function play(W, o)
	local s = 11
	local function dice() s = s * 48271 % 2147483647 return s / 2147483647 end
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).whirls do W.task.wait(0.1) end
			local spot = W.markers.BridgeA.Position + V3((i - 1) * 7 - 6, 0, 8)
			W.goTo(p, spot, 12, 2, 30)
			local passed = {}
			while W.mod.live and W.alive(p) do
				W.task.wait(0.05)
				local t, left = coming(W, p)
				if t and t.kind == "margaret" and not passed[t.id] then
					if left < 0.7 then
						W.input(p, "whirl", { on = true })
						W.task.wait(left + 0.5)
						W.input(p, "whirl", { on = false })
					end
				elseif t and left < (o.lead or 0.3) and not passed[t.id] then
					if dice() < (o.skill or 1) then
						W.input(p, "whirl", { on = true })
						W.task.wait(o.greed or 1)
						W.input(p, "whirl", { on = false })
					else
						passed[t.id] = true
						if not o.stand then W.goTo(p, W.pos(p) + V3(if i % 2 == 0 then 9 else -9, 0, 2), 15, 1, 0.8) W.goTo(p, spot, 12, 2, 1.5) end
					end
				end
			end
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { groups = { "BridgeSpan" }, map = "Area_bridge", players = k, seed = o.seed or 3, wand = WANDS[o.with or "ash"] }, "bridge", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, function(r, W) print(string.format("    took %d  hits %s caught %s hurt %s spills %s best %s hand %s", W.took, tostring(d(W).hits), tostring(d(W).caught), tostring(d(W).hurts), tostring(d(W).spills or 0), tostring(d(W).best), table.concat(d(W).hand or {}, " "))) check(r, W) end)
end
for i, w in { "twig", "ash", "oak", "whisker", "serpent", "tempest", "cinder" } do
	case("bridge solo with " .. w, 1, { with = w, skill = 0.75, seed = i }, function(r, W)
		T.ok(r.success and r.materials.whisker_given >= 1 and r.materials.willow == 3, "a whisker")
		T.ok(W.flags.allies and W.flags.allies.troll == "kind", "a friend")
		T.ok(W.took > 75 and W.took < 300, "a good length " .. W.took)
	end)
end
case("bridge solo, clumsy", 1, { skill = 0.35, seed = 5 }, function(r, W) T.ok(r.success or r.why == "down", "an end of some sort") end)
case("bridge solo, greedy", 1, { greed = 3.4, seed = 5, with = "oak" }, function(_, W) T.ok((d(W).spills or 0) > 2, "it lands on its head") end)
case("bridge trio", 3, { skill = 0.7, seed = 6 }, function(r, W) T.ok(r.success and W.took < 280, "together") end)
case("bridge four, twigs", 4, { skill = 0.6, seed = 6, with = "twig" }, function(r) T.ok(r.success, "wins") end)
case("bridge, nobody plays", 2, { nobody = true, seed = 4 }, function(r, W) T.ok(not r.success, "no whisker") T.ok(W.took < 200 or r.why == "down", "he gives up") end)
case("bridge, partner leaves while holding", 2, { seed = 9 }, function(r) T.ok(r.success, "the other one finishes") end, function(W)
	W.task.spawn(function()
		while true do
			W.task.wait(0.05)
			local w = d(W).whirls
			if w and w[W.players[2]] and #w[W.players[2]].list > 0 then W.leave(W.players[2]) return end
		end
	end)
end)
case("bridge, all down", 2, { seed = 9 }, function(r) T.ok(r.why == "down" and not r.success, "ends") end, function(W) W.task.delay(25, function() for _, p in W.players do W.hp[p] = 0 end end) end)
case("bridge, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(20, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
do -- a better wand does more, and never less
	local NW, WM = require("../../src/shared/NightWand"), require("../../src/shared/WandMath")
	local a, b = NT.whirl(NW.of(WANDS.twig, WM.combat(WANDS.twig))), NT.whirl(NW.of(WANDS.cinder, WM.combat(WANDS.cinder)))
	T.ok(b.time > a.time and b.cap > a.cap and b.power > a.power, "a good wand holds more, longer, harder")
end
for _, w in { "twig", "ash", "cinder" } do
	T.case("bridge through the real client, " .. w, { groups = { "BridgeSpan" }, map = "Area_bridge", players = 1, seed = 12, wand = WANDS[w] }, "bridge", function(W)
		local p = W.players[1]
		local cl = W.client(p)
		W.bot(p, function()
			while not d(W).whirls do W.task.wait(0.1) end
			W.goTo(p, W.markers.BridgeA.Position + V3(0, 0, 8), 12, 2, 30)
			cl.lookAt(W.markers.BridgeB.Position + V3(0, 12, 0))
			while W.mod.live and W.alive(p) do
				W.task.wait(0.03)
				local t, left = coming(W, p)
				if t and left < 0.35 then cl.press("Cast", if t.kind == "margaret" then 0.8 else 1) end
			end
		end)
	end, function(r, W)
		T.ok(r.success and d(W).hits >= 10, "one button, " .. tostring(d(W).hits) .. " hits, " .. tostring(d(W).caught) .. " caught")
	end)
end
T.done()
