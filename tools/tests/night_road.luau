--!nocheck
-- lune run tools/tests/night_road : what every account's road grows (Shared/Road): fixed for good, spread evenly, more of ours, still some of everything, nothing that may not be traded, and worth luck
local Mock, process = require("./mock"), require("@lune/process")
local bad, n = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("  FAIL " .. msg) end end
local w = Mock.new({ seed = 2, quiet = true })
local Road, Items, Balance, Rules, Luck = w.require("src/shared/Road.luau"), w.require("src/shared/Items.luau"), w.require("src/shared/Balance.luau"), w.require("src/shared/TradeRules.luau"), w.require("src/shared/Luck.luau")
local seen, same, N = {}, 0, 4000
for i = 1, N do
	local id = 1000000 + i * 7
	local r, q = Road.of(id), Road.of(id)
	for k, l in r do for j, x in l do check(q[k][j] == x and Items.materials[x] ~= nil and Rules.material(x) == true, "fixed, real, may be traded") seen[x] = (seen[x] or 0) + 1 end end
	local o = Road.of(id + 7)
	if r.woods[1] == o.woods[1] and r.woods[2] == o.woods[2] and r.cores[1] == o.cores[1] and r.cores[2] == o.cores[2] then same += 1 end
end
for id, c in seen do local of = if Items.materials[id].kind == "wood" then 4 elseif id == "feather" or id == "whisker" then 2 else 5 check(math.abs(c / N - 1 / of) < 0.05, `{id} falls to {math.floor(c / N * 100)} in a hundred`) end
check(same / N < 0.03, "two neighbours seldom have the same road")
-- what one finds
local function shares(list, road, stage) local t = {} for i = 0, 19999 do local x = Road.pick(list, road, stage, (i + 0.5) / 20000) t[x] = (t[x] or 0) + 1 / 20000 end return t end
for area, list in Balance.forage do
	for stage = 1, 6 do
		local none = shares(list, nil, stage)
		for a = 1, 30 do
			local road = Road.of(a * 991)
			local t, sum = shares(list, road, stage), 0
			for _, x in t do sum += x end
			check(math.abs(sum - 1) < 1e-6, "something every time")
			for _, e in list do
				check((t[e[1]] or 0) > 0.005, `{area}: {e[1]} can still be found`)
				if table.find(road.woods, e[1]) then check(t[e[1]] > none[e[1]], `{area}: more {e[1]}`) end
			end
			for id in t do check(Items.materials[id].tier <= stage or none[id] ~= nil, "nothing beyond the shop") end
			for _, c in road.cores do if c ~= "feather" and t[c] then check(t[c] < 0.12, `{c} stays rare: {t[c]}`) end end
		end
	end
end
check(Road.pick(Balance.forage.Area_oak, nil, 1, 0) ~= nil and Road.pick(Balance.forage.Area_oak, { woods = 3 }, 1, 1) ~= nil, "no road, or nonsense in an old save: as before")
-- and a trade is worth it: eight of one wood, or four of it and four of a friend's
local function luck(m) return Luck.cupboard({ stage = 3, materials = m }) end
check(luck({ birch = 4, yew = 4 }) > luck({ birch = 8 }), `kinds beat heaps: {luck({ birch = 4, yew = 4 })} against {luck({ birch = 8 })}`)
print(`   eight birch: luck x{luck({ birch = 8 })}; four birch and four yew: x{luck({ birch = 4, yew = 4 })}`)
print(`night_road: {n} checks, {if bad == 0 then "all good" else bad .. " BAD"}`)
process.exit(if bad == 0 then 0 else 1)
