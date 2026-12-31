--!nocheck
-- lune run tools/tests/night_foes   how the small foes fight: strings of blows, going round you, learning, changing at half. Owner: nights.
local Mock, WANDS = require("./missions_mock"), require("./night_wands")
local R = require("@lune/roblox")
local V3, CF = R.Vector3.new, R.CFrame.new
local bad, checks = 0, 0
local function ok(c, m) checks += 1 if not c then bad += 1 print("  FAIL " .. m) end end
local function fight(name, kinds, players, skill, seed)
	local W = Mock.world({ map = "Area_wood", players = players, seed = seed, wand = WANDS.oak, flags = {} })
	local Kit, Foes = W.require("src/server/Missions/_kit.luau"), W.require("src/server/Missions/_foes.luau")
	local s, tells, melee, slams, half, warded, group = seed * 7 + 3, 0, 0, 0, 0, {}, nil
	local function dice() s = s * 48271 % 2147483647 return s / 2147483647 end
	local at = W.markers.Arrive1 and W.markers.Arrive1.Position or V3(0, 0, 0)
	local mod = Kit.mission({ id = "foes", area = "Area_wood", minutes = 3, again = -9, play = function(M)
		local l = {}
		local mid = M:pos(M:players()[1])
		for i = 1, 4 do l[i] = CF(mid + V3(math.cos(i * 1.6) * 16, 0, math.sin(i * 1.6) * 16)) end
		group = Foes.wave(M, l, kinds, {})
		local clean = Foes.waitClear(M, group, 150)
		return { success = clean }
	end, finish = function() return { success = false } end })
	table.insert(W.listeners, function(p, n, k, x)
		if n ~= "MissionCue" or p ~= W.players[1] or k ~= "tell" then return end
		tells += 1
		if x.kind == "melee" then melee += 1 elseif x.at then slams += 1 end
		for _, q in W.players do -- the ward goes up just before it lands, when he is good
			if x.time and dice() < skill then
				W.task.delay(math.max(0, x.time - 0.12), function()
					if not W.alive(q) then return end
					if x.at and ((W.pos(q) - x.at) * V3(1, 0, 1)).Magnitude < (x.r or 5) + 2 then W.goTo(q, W.pos(q) + V3(9, 0, 3), 16, 1, 0.5) return end
					W.send(q, "Ward", true)
					W.task.wait(0.35)
					W.send(q, "Ward", false)
				end)
			end
		end
	end)
	for _, p in W.players do
		W.bot(p, function()
			while not group do W.task.wait(0.1) end
			while W.mod.live do
				W.task.wait(0.05)
				if W.alive(p) then
					local best, bd = nil, 1e9
					for _, f in group do if not f.dead then local d = (f.a.Position - W.pos(p)).Magnitude if d < bd then best, bd = f, d end if f.half then half = math.max(half, 1) end end end
					if best then W.lookAt(p, best.e:center()) W.shoot(p, best.e, if dice() < 0.3 then 1 else 0) end
				end
			end
		end)
	end
	local r = W.mission(mod, 3)
	print(string.format("%-34s %4.0fs  %-7s dmg %3d  tells %3d (%d blows, %d to step out of)  %s", name, W.took, if r.success then "won" else r.why, W.dmgTaken, tells, melee, slams, if half > 0 then "changed at half" else ""))
	for i, w in W.warnings do ok(false, name .. ": " .. string.sub(w, 1, 260)) if i > 2 then break end end
	return r, W, melee
end
for _, sk in { 0.9, 0.5, 0.1 } do
	fight("one wight, " .. sk, { { "wight", 1 } }, 1, sk, 3)
	fight("three wights, " .. sk, { { "wight", 3 } }, 1, sk, 4)
	fight("a duelist and a hushed, " .. sk, { { "duelist", 1 }, { "hushed", 1 } }, 1, sk, 5)
	fight("two trappers, " .. sk, { { "trapper", 2 } }, 1, sk, 6)
	fight("four against a mob, " .. sk, { { "wight", 2 }, { "duelist", 1 }, { "sprout", 2 } }, 4, sk, 7)
end
print(if bad == 0 then `night_foes: all good, {checks}` else `night_foes: {bad} failed`)
