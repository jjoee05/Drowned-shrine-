--!nocheck
-- lune run tools/tests/missions_dragon [case filter] [talk]     The Dragon Hunt, all three nights, all three kinds, played by bots.
local fs, process = require("@lune/fs"), require("@lune/process")
local T = require("./missions_util")
local V3 = require("@lune/roblox").Vector3.new
local FLAT, CF = V3(1, 0, 1), require("@lune/roblox").CFrame
local KINDS = { "cinder", "tempest", "pale" }
local sounds = {}
do
	local s = require("../../src/shared/gen/Sounds")
	for k in s.regions do sounds[k] = true end
	for k in s.variants do sounds[k] = true end
end
local fx = {}
for n in string.gmatch(fs.readFile("src/client/FX/Recipes.luau"), "R%.(%w+)[ (]") do fx[n] = true end
local function names(W) -- every sound and effect we ask for exists
	for n in W.soundNames or {} do T.ok(sounds[n], "sound " .. n) end
	for n in W.fxNames or {} do T.ok(fx[n], "fx " .. n) end
end
local function hunt(stage, kind, x)
	local h = { stage = stage, type = kind }
	for k, v in x or {} do h[k] = v end
	return { dragonHunt = h }
end
local function data(W) return W.mod and W.mod.live and W.mod.live.data or {} end

-- ── night 1 ──
local function track(W, o)
	o = o or {}
	local over = {}
	table.insert(W.listeners, function(p, n, k, x) if n == "MissionCue" and k == "dr_over" then over[p] = W.t + x.time end end)
	for i, p in W.players do
		W.bot(p, function()
			while true do
				if (over[p] or 0) > W.t and not o.careless then
					if x_type(W) == "tempest" then W.goTo(p, W.pos(p) + V3(math.sin(W.t) * 9, 0, math.cos(W.t) * 9), 12, 1, 0.8) else W.task.wait(0.2) end
				elseif o.careless and (over[p] or 0) > W.t then W.task.wait(0.05) W.goTo(p, W.pos(p) + V3(math.sin(W.t) * 9, 0, 0), 16, 1, 0.8)
				elseif i == 1 and W.findPrompt("old ewe") then
					local e = W.findPrompt("old ewe")
					W.goTo(p, e.Parent.Position, 14, 18, 20)
					W.goTo(p, e.Parent.Position, 5, 4, 20)
					W.task.wait(0.6)
					W.use(p, "old ewe", { stay = true })
				elseif W.findPrompt("cart") and i ~= 1 or W.findPrompt("cart") and #W.players == 1 then W.use(p, "cart", { timeout = 20 })
				elseif W.findPrompt("trough") then W.use(p, "trough", { timeout = 20 })
				elseif W.findPrompt("footprint") then
					local e = W.findPrompt("footprint")
					if W.goTo(p, e.Parent.Position, 13, 4, 3) then W.use(p, "footprint", { stay = true }) end
				elseif data(W).hunt and data(W).hunt.stage == 2 then W.goTo(p, W.markers.Exit, 16, 4, 60) W.task.wait(1)
				elseif W.mod.live and W.mod.live.goalKey == "cave" then W.goTo(p, W.markers.Look or W.markers.Cave.Position + V3(0, 0, -56), 12, 5, 30)
				else W.task.wait(0.3) end
			end
		end)
	end
end
function x_type(W) return data(W).hunt and data(W).hunt.type end

-- ── night 2 ──
local function study(W, o)
	o = o or {}
	local freeze = 0
	table.insert(W.listeners, function(p, n, k, x) if n == "MissionCue" and k == "dr_freeze" then freeze = x.t - 1000 + x.time end end)
	for i, p in W.players do
		W.bot(p, function()
			while true do
				local M = W.mod.live
				if not M then return end
				if o.still then W.task.wait(1) continue end
				if W.t < freeze + 0.2 and not o.careless then W.task.wait(0.2) continue end
				local lair = W.markers.Lair
				local g = M.goalKey
				if g == "slip" or g == "run" then W.goTo(p, W.markers.Cave, if g == "run" then 16 else 6, 5, 2) W.task.wait(0.1) continue end
				local done = false
				for k, s in { "throat", "Count", "along the wing", "scale out" } do
					if done or (k - 1) % #W.players ~= i - 1 and #W.players > 1 and W.t < 120 then continue end
					local pr = W.findPrompt(s)
					if pr then
						done = true
						local d = ((pr.Parent.Position - W.pos(p)) * FLAT).Magnitude
						if d > 5 then W.goTo(p, pr.Parent.Position, if o.careless then 16 elseif d > 90 then 9 else 5.5, 4, 1.5) else
							if not o.careless then W.task.wait(0.7) end
							W.use(p, s, { stay = true })
						end
					end
				end
				if not done then W.task.wait(0.4) end
			end
		end)
	end
end

-- ── night 3 ── a player who dodges most warnings, aims with a little error, and uses the toys
local function fight(W, o)
	o = o or {}
	if process.args[2] == "trace" then
		local C = W.require("src/server/Combat.luau")
		local hurt = C.hurt
		C.hurt = function(p, n, from, x) local r = hurt(p, n, from, x) if r == "hit" then local F = data(W).F print("   hit", math.floor(W.t), F and F.phase, x and x.kind or "lane", math.floor(n), p:GetAttribute("Busy")) end return r end
	end
	if process.args[2] == "trace" then W.task.spawn(function() while true do W.task.wait(5) local F = data(W).F if F then print(math.floor(W.t), F.phase, F.a:GetAttribute("Anim"), F.e and math.floor(F.e.hp), F.exposed - W.t, F.sitReq, W.pos(W.players[1]) - F.a.Position, W.hp[W.players[1]], F.A and F.A.bal[1].k) end end end) end
	local tells, buck, ride, bal, stones = {}, nil, {}, {}, {}
	table.insert(W.listeners, function(p, n, k, x)
		if n ~= "MissionCue" then return end
		if k == "tell" and x.at then tells[x] = W.t + x.time elseif k == "dr_lane" then tells[x] = W.t + x.time x.shape, x.at, x.r = "line", x.from, 0
		elseif k == "dr_buck" then buck = { t = x.t - 1000, len = x.len }
		elseif k == "dr_ride_me" then ride[p] = x.on and x or nil
		elseif k == "dr_bal_me" then bal[p] = x.on and x or nil
		elseif k == "dr_stones" then stones[p] = x.n end
	end)
	local function danger(at, crossing)
		for x, till in tells do
			if crossing and x.r == 0 then continue end
			if till < W.t then tells[x] = nil continue end
			local d = (at - x.at) * FLAT
			if x.shape == "line" then
				local dir = (x.dir * FLAT).Unit
				local al = d:Dot(dir)
				local side = d - dir * al
				if al > -3 and al < x.len + 2 and side.Magnitude < x.width / 2 + 2 then return if side.Magnitude > 0.3 then side.Unit else V3(-dir.Z, 0, dir.X) end
			elseif x.shape == "cone" then
				if d.Magnitude < x.r + 2 and (d.Magnitude < 2 or d.Unit:Dot((x.dir * FLAT).Unit) > (x.cos or 0.6) - 0.1) then return V3(-d.Unit.Z, 0, d.Unit.X) end
			elseif d.Magnitude < x.r + 2 then return if d.Magnitude > 0.3 then d.Unit else V3(1, 0, 0) end
		end
		return nil
	end
	W.danger = danger
	local function crank(p) if o.pad then W.clients[p].press("Ward", 0.04) else W.input(p, "crank", {}) end end
	local function loose(p, d) if o.pad then W.clients[p].look = d W.clients[p].press("Cast", 0.04) else W.input(p, "loose", { d = d }) end end
	local function letgo(p) if o.pad then W.clients[p].press("Dodge", 0.04) else W.input(p, "letgo", {}) end end
	local function grip(p, on) if o.pad then W.clients[p].controls[if on then "pressed" else "released"]:Fire("Ward", 0.2) else W.input(p, "grip", { on = on }) end end
	local function up(p) if o.pad then W.clients[p].press("Cast", 0.04) else W.input(p, "climb", {}) end end
	local mid = W.markers.Arena.Position
	for i, p in W.players do
		W.bot(p, function()
			local Combat = W.require("src/server/Combat.luau")
			while true do
				W.task.wait(0.05)
				local M = W.mod.live
				if not M then return end
				local d, me = data(W), W.pos(p)
				local F = d.F
				if not W.alive(p) then W.task.wait(0.5) continue end
				if o.still then W.task.wait(1) continue end
				if M.goalKey == "arena" then W.goTo(p, mid + V3(i * 5 - 12, 0, 55), 14, 4, 20) continue end
				if not F then W.task.wait(0.3) continue end
				local run = (not o.brave) and danger(me - V3(0, 3, 0), F.phase == "air" and W.findPrompt("ballista") ~= nil)
				if bal[p] then
					if run then letgo(p) continue end
					local b = d.arena.man(p)
					if b and b.k < 0.7 then crank(p) W.task.wait(0.2) elseif b then
						local cf = F.a.CFrame
						local at, from = (cf * CF.new(0, 14, 0)).Position, b.at + V3(0, 5, 0)
						local dist = (at - from).Magnitude
						local fly = dist / 200
						local v = F.vlast and (at - F.vlast.at) / math.max(0.01, W.t - F.vlast.t) or V3(0, 0, 0)
						F.vlast = { at = at, t = W.t }
						if v.Magnitude < 22 and dist < 120 then -- waits for the pause
							loose(p, (at + v * fly + V3(0, 8 * fly * fly, 0) - from).Unit)
						end
						W.task.wait(0.1)
					end
				elseif ride[p] then
					local r = F.riders and F.riders[p]
					if not r then W.task.wait(0.1) continue end
					local hold = buck and W.t > buck.t - 0.35 and W.t < buck.t + buck.len + 0.05
					if o.clumsy and M:rand() < 0.5 then hold = false end
					if hold ~= r.hold then grip(p, hold == true) end
					if not hold then up(p) end
				elseif run then
					W.goTo(p, me + run * 12, 16, 1, 0.5)
				elseif M.goalKey == "choose" then
					if i == 1 then W.use(p, "Lay a hand", { timeout = 10 }) end
				elseif M.goalKey == "still" then W.task.wait(0.5)
				elseif F.phase == "climb" then
					if not W.use(p, "Climb!", { timeout = 2 }) then W.task.wait(0.2) end
				elseif F.phase == "air" then
					if not W.use(p, "Man the ballista", { timeout = 1.5 }) and #W.players > 2 then W.fight(p, { range = 160 }) end
				elseif F.phase == "foot" and F.e and F.e.alive then
					local toy = i == 1 and not F.e:stunned() and not o.plain
					if toy and F.type == "cinder" and W.findPrompt("Kick it", me) then
						if ((W.findPrompt("Kick it", me).Parent.Position - F.a.Position) * FLAT).Magnitude < 40 then W.use(p, "Kick it", { timeout = 1.5 }) end
					elseif toy and F.type == "tempest" and W.findPrompt("Raise the rod", me) then W.use(p, "Raise the rod", { timeout = 1.5 })
					elseif toy and F.type == "pale" then
						if (stones[p] or 0) == 0 then W.use(p, "stones", { timeout = 1.5 }) else
							local best, bd = nil, 1e9
							for k = 1, 6 do
								local r = W.markers["Rock" .. k].Position
								local dd = (r - me).Magnitude
								if dd > 14 and dd < bd then best, bd = r, dd end
							end
							local v = best and (best - me) * FLAT
							if v and bd < 60 then W.input(p, "stone", { d = (v.Unit + V3(0, bd / 130, 0)).Unit }) W.task.wait(1.5) end
						end
					end
					local spot = (F.a.CFrame * CF.new(22 + i * 2, 0, -16)).Position
					if ((spot - me) * FLAT).Magnitude > 12 then W.goTo(p, spot, 11, 4, 0.7) end
					if F.e.alive and M:rand() < 0.75 then W.shoot(p, F.e, 0, if M:rand() < (o.aim or 0.55) then "wound" else nil) end
				else W.task.wait(0.2) end
			end
		end)
	end
end
local accept = function(t) for _, c in t.choices do if c.id == "accept" or c.id == t.want then return c.id end end return t.choices[1].id end
local function answers(kind, how, right)
	local want = ({ cinder = "water", tempest = "root", pale = "wool" })[kind]
	return function(t)
		for _, c in t.choices do if c.id == how then return how end end
		for _, c in t.choices do if (c.id == want) == (right ~= false) then return c.id end end
		return t.choices[1].id
	end
end
local A = "Area_mountain"
for k, kind in KINDS do
	T.case("track " .. kind .. " solo", { map = A, players = 1, seed = 10 + k, flags = hunt(1, kind) }, "dragon", function(W) track(W) end, function(r, W)
		T.ok(r.progress == "track" and not r.success, "tracked, not finished")
		T.ok(W.flags.dragonHunt.stage == 2, "next night is the study")
		local n = 0
		for _ in W.flags.dragonHunt.signs do n += 1 end
		T.ok(n >= 7, "read most signs, " .. n)
		T.ok(W.took < 420, "in time " .. W.took)
		names(W)
	end)
	T.case("study " .. kind .. " duo", { map = A, players = 2, seed = 20 + k, flags = hunt(2, kind) }, "dragon", function(W) study(W) end, function(r, W)
		T.ok(r.progress == "study" and W.flags.dragonHunt.stage == 3 and W.flags.dragonHunt.learned.wound, "knows the wound")
		names(W)
	end)
	for _, n in { 1, 2, 4 } do
		local how = if (n + k) % 2 == 0 then "accept" else "take"
		T.case(string.format("fight %s x%d %s", kind, n, how), { map = A, players = n, seed = 30 + k * 7 + n, flags = hunt(3, kind, { learned = { wound = true, scale = true } }), answer = answers(kind, how) }, "dragon", function(W) fight(W) end, function(r, W)
			T.ok(r.success, "wins")
			local mat = "dragon_" .. kind .. (if how == "accept" then "_given" else "")
			T.ok(r.materials[mat] == 1, "has " .. mat)
			T.ok(W.flags.allies and W.flags.allies.dragon == (if how == "accept" then "kind" else "wronged"), "remembers")
			T.ok(W.flags.dragonHunt.stage == 1 and W.flags.dragonHunt.met[kind], "a new hunt can start")
			T.ok(W.took > 90 and W.took < 480, "length " .. W.took)
			names(W)
		end)
	end
end
T.case("track pale, careless trio", { map = A, players = 3, seed = 5, flags = hunt(1, "pale") }, "dragon", function(W) track(W, { careless = true }) end, function(r, W) T.ok(W.dmgTaken > 0, "running about costs something") end)
T.case("study alone", { map = A, players = 1, seed = 6, flags = hunt(2, "pale") }, "dragon", function(W) study(W) end, function(r) T.ok(r.progress == "study", "one can do it") end)
T.case("study, stamping about", { map = A, players = 3, seed = 7, flags = hunt(2, "pale") }, "dragon", function(W) study(W, { careless = true }) end, function(r, W) T.ok(W.mod.live == nil or true, "") T.ok((data(W).wakes or 0) >= 1, "it wakes") end)
T.case("fight cinder, wrong remedy, no toys, one clumsy climber", { map = A, players = 1, seed = 8, flags = hunt(3, "cinder"), answer = answers("cinder", "accept", false) }, "dragon", function(W) fight(W, { plain = true, clumsy = true }) end, function(r) T.ok(r.success, "slower, still possible") end)
T.case("fight, all go down", { map = A, players = 2, seed = 9, flags = hunt(3, "tempest") }, "dragon", function(W)
	fight(W)
	W.task.spawn(function() while not (data(W).F and data(W).F.phase == "foot" and data(W).F.frac < 0.8) do W.task.wait(0.5) end for _, p in W.players do W.hp[p] = 0 end end)
end, function(r, W)
	T.ok(r.why == "down" and not r.success, "lost")
	T.ok(W.flags.dragonHunt.stage == 3 and W.flags.dragonHunt.lost == 1 and W.flags.dragonHunt.plate < 1, "the plate stays cracked")
end)
for _, ph in { "air", "foot", "climb", "quiet" } do
	T.case("fight, one leaves: " .. ph, { map = A, players = 2, seed = 11, flags = hunt(3, "cinder"), answer = answers("cinder", "accept") }, "dragon", function(W)
		fight(W)
		W.task.spawn(function()
			local function ready()
				local F = data(W).F
				if not F or F.phase ~= ph then return nil end
				if ph == "air" then for _, b in data(W).arena.bal do if b.man then return b.man end end return nil end
				if ph == "climb" then for p, r in F.riders or {} do if r.i > 2 then return p end end return nil end
				return W.players[1]
			end
			while not ready() do W.task.wait(0.1) end
			local p = ready()
			W.leave(p)
			if ph == "quiet" then W.bot(W.players[1], function(q) while W.mod.live do W.use(q, "Lay a hand", { timeout = 5 }) W.task.wait(0.5) end end) end
		end)
	end, function(r) T.ok(r.success, "the other one finishes") end)
end
for s = 1, 3 do T.case("nobody does anything, night " .. s, { map = A, players = 2, seed = 12, flags = hunt(s, KINDS[s]) }, "dragon", function(W) end, function(r, W) T.ok(not r.success and W.took <= 605, "ends") end) end
T.case("nobody chooses", { map = A, players = 1, seed = 13, flags = hunt(3, "pale"), answer = answers("pale", "accept") }, "dragon", function(W)
	fight(W)
	local p = W.players[1]
	W.task.spawn(function() while not data(W).choosing do W.task.wait(0.1) end while W.mod.live do W.root(p).CFrame = W.markers.Exit W.task.wait(0.1) end end)
end, function(r) T.ok(r.success and r.materials.dragon_pale_given == 1, "it decides") end)
T.case("everybody leaves", { map = A, players = 2, seed = 14, flags = hunt(3, "tempest") }, "dragon", function(W) fight(W) W.task.delay(60, function() for _, p in table.clone(W.players) do W.leave(p) end end) end, function(r, W) T.ok(r.why == "gone" and W.took < 70, "ends at once") end)
T.case("a new hunt picks a kind not met yet", { map = A, players = 1, seed = 15, flags = { dragonHunt = { stage = 1, met = { cinder = "given", pale = "taken" } } } }, "dragon", function(W) end, function(r, W) T.ok(W.flags.dragonType == "tempest", "tempest") end, 1)
-- the real client code runs along with every kind and every night: no error in a frame, a cue, a widget; the ballista and the climb are worked with buttons
for k, kind in KINDS do
	T.case("client: track " .. kind, { map = A, players = 1, seed = 40 + k, flags = hunt(1, kind) }, "dragon", function(W) W.client(W.players[1]) track(W) end, function(r, W) T.ok(r.progress == "track", "tracked") names(W) end)
	T.case("client: study " .. kind, { map = A, players = 1, seed = 50 + k, flags = hunt(2, kind) }, "dragon", function(W) W.client(W.players[1]) study(W) end, function(r, W) T.ok(r.progress == "study", "studied") names(W) end)
	T.case("client: fight " .. kind, { map = A, players = 2, seed = 60 + k, flags = hunt(3, kind), answer = answers(kind, if k == 2 then "take" else "accept") }, "dragon", function(W)
		for _, p in W.players do W.client(p) end
		fight(W, { pad = true })
	end, function(r, W) T.ok(r.success, "wins with the buttons") names(W) end)
end
T.done()
