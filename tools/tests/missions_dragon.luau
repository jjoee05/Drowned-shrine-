--!nocheck
-- lune run tools/tests/missions_dragon [case] [talk]   The Dragon, one night: fought by bots through the server alone, then with the real client code running and the last beat played through it.
local fs = require("@lune/fs")
local T = require("./missions_util")
local WANDS = require("./night_wands")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame
local FLAT = V3(1, 0, 1)
local sounds, fx = {}, {}
do
	local s = require("../../src/shared/gen/Sounds")
	for k in s.regions do sounds[k] = true end
	for k in s.variants do sounds[k] = true end
	for n in string.gmatch(fs.readFile("src/client/Audio.luau"), "([%w_]+) = {") do sounds[n] = true end
	for n in string.gmatch(fs.readFile("src/client/FX/Recipes.luau"), "R%.(%w+)[ (]") do fx[n] = true end
end
local d = function(W) return W.mod.live and W.mod.live.data or {} end
local seqs = 0
-- o: skill = share of warnings it dodges   aim = share of shots at the chest that hit the chest   still   nobody
local function play(W, o, clients)
	local tells = {}
	table.insert(W.listeners, function(p, n, k, x)
		if n ~= "MissionCue" or p ~= W.players[1] then return end
		if k == "tell" and x.at then tells[x] = W.t + x.time x.skip = {} elseif k == "dr_lane" then local y = { shape = "line", at = x.from, dir = x.dir, len = x.len, width = x.width, r = 0, skip = {} } tells[y] = W.t + x.time end
	end)
	local s = 17
	local function dice() s = s * 48271 % 2147483647 return s / 2147483647 end
	local function danger(p, at)
		for x, till in tells do
			if till < W.t then tells[x] = nil continue end
			if x.skip[p] == nil then x.skip[p] = dice() > (o.skill or 0.8) end
			if x.skip[p] then continue end
			local v = (at - x.at) * FLAT
			if x.shape == "line" then
				local dir = (x.dir * FLAT).Unit
				local al = v:Dot(dir)
				local side = v - dir * al
				if al > -3 and al < x.len + 2 and side.Magnitude < x.width / 2 + 2 then return if side.Magnitude > 0.3 then side.Unit else V3(-dir.Z, 0, dir.X) end
			elseif x.shape == "cone" then
				if v.Magnitude < x.r + 2 and (v.Magnitude < 2 or v.Unit:Dot((x.dir * FLAT).Unit) > (x.cos or 0.6) - 0.1) then return V3(-v.Unit.Z, 0, v.Unit.X) end
			elseif v.Magnitude < x.r + 2 then return if v.Magnitude > 0.3 then v.Unit else V3(1, 0, 0) end
		end
		return nil
	end
	local mid = W.markers.Arena.Position
	for i, p in W.players do
		W.bot(p, function()
			while not d(W).F do W.task.wait(0.1) end
			while W.mod.live and W.mod.live.data.F do
				W.task.wait(0.05)
				if not W.mod.live then return end
				local x, me = d(W), W.pos(p)
				if o.still or not W.alive(p) then W.task.wait(1) continue end
				local F = x.F
				if F.phase == "sleep" then W.goTo(p, mid + V3(i * 6 - 12, 0, 50), 14, 4, 20) W.task.wait(0.2) continue end
				local run = danger(p, me - V3(0, 3, 0))
				if run then W.goTo(p, me + run * 12, 15, 1, 0.45) continue end
				if F.phase == "heart" then
					if x.string then W.task.wait(1) continue end
					local at = x.P and x.P.list.heart and x.P.list.heart.at
					if not at then W.task.wait(0.3) continue end
					if (at - me).Magnitude > 24 then W.goTo(p, at, 12, 17, 2) continue end
					if clients and clients[p] then
						clients[p].lookAt(at)
						W.task.wait(0.05)
						clients[p].press("Cast", 0.6)
					else
						seqs += 1
						W.input(p, "pt", { id = "heart", seq = seqs })
						W.task.wait(0.4)
					end
				elseif F.e and F.e.alive then
					local dist = ((me - x.a.Position) * FLAT).Magnitude
					if dist > 70 and F.phase == "foot" then W.goTo(p, x.a.Position, 14, 50, 1) else
						W.lookAt(p, F.e:center())
						W.shoot(p, F.e, 0, if dice() < (o.aim or 0.7) then "wound" else nil)
					end
				else W.task.wait(0.2) end
			end
		end)
	end
end
local function case(n, k, o, check, extra)
	T.case(n, { map = "Area_mountain", players = k, seed = o.seed or 3, wand = WANDS[o.with or "serpent"], flags = o.flags }, "dragon", function(W)
		if not o.nobody then play(W, o) end
		if extra then extra(W) end
	end, function(r, W)
		if check then check(r, W) end
		if W.mod.live then print("    flights " .. tostring(d(W).flights) .. ", chest hits " .. tostring(d(W).chest) .. ", laid out " .. tostring(d(W).downs or 0)) end
	end)
end
for _, k in { "cinder", "tempest", "pale" } do
	case("dragon solo, " .. k, 1, { flags = { dragonHunt = { stage = 1, met = {}, type = k } } }, function(r, W)
		T.ok(r.success and (r.materials["dragon_" .. k] or 0) + (r.materials["dragon_" .. k .. "_given"] or 0) == 1, "a heartstring of its own kind")
		T.ok(W.flags.dragonHunt and r.flags.dragonHunt.met[k] ~= nil and r.flags.dragonHunt.type == nil, "the next one will be another")
		T.ok(W.took > 80 and W.took < 420, "a good length " .. W.took)
	end)
end
for _, w in { "ash", "oak", "cinder", "tempest", "whisker" } do case("dragon solo with " .. w, 1, { with = w, seed = 7 }, function(r, W) T.ok(r.success or r.why == "down", "won or lost, but it ends") T.ok(W.took < 560, "in time") end) end
case("dragon trio", 3, { seed = 6 }, function(r) T.ok(r.success, "wins") end)
case("dragon four", 4, { seed = 8, with = "oak", skill = 0.92 }, function(r) T.ok(r.success, "wins") end)
case("dragon solo, no good at dodging", 1, { skill = 0.2, seed = 5 }, function(r, W) T.ok(W.dmgTaken > 60, "it hurts") end)
case("dragon, stands and looks", 1, { still = true, seed = 5 }, function(r, W) T.ok(not r.success, "is eaten") T.ok(r.flags.dragonHunt and r.flags.dragonHunt.type ~= nil, "and the same one is there tomorrow") end)
case("dragon, everyone leaves", 2, { seed = 9 }, function(r) T.ok(r.why == "gone", "ends at once") end, function(W) W.task.delay(30, function() for _, p in table.clone(W.players) do W.leave(p) end end) end)
case("dragon, partner leaves in the middle", 2, { seed = 9 }, function(r) T.ok(r.why ~= "error", "goes on") end, function(W) W.task.delay(60, function() W.leave(W.players[2]) end) end)
for _, k in { "cinder", "tempest", "pale" } do
	T.case("dragon with the real client, " .. k, { map = "Area_mountain", players = 1, seed = 12, wand = WANDS.cinder, flags = { dragonHunt = { stage = 1, met = {}, type = k } } }, "dragon", function(W)
		play(W, { skill = 1 }, { [W.players[1]] = W.client(W.players[1]) })
	end, function(r, W)
		T.ok(r.success, "wins, and draws the string with the button")
		for n in W.soundNames or {} do T.ok(sounds[n], "sound " .. n) end
		for n in W.fxNames or {} do T.ok(fx[n], "fx " .. n) end
	end)
end
T.done()
