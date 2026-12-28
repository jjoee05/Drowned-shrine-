--!nocheck
-- lune run tools/tests/away_craftmoney <policy> [days] [bots] [seed] : same server, same robots, one habit changed: how they spend at closing. Owner: crafting.
-- policies: once (core_bots untouched: one trip an evening) · old (its first habit: again on every pass until closing ends) · save (one trip, a quarter on supplies, only cheap extras) · need (like save, and never buys what there are six of already)
-- fifth argument: prices to try for shops 3-6, e.g. the old "260,900,2600,7000". Any sixth argument prints the ledger by source line.
local process, fs, luau = require("@lune/process"), require("@lune/fs"), require("@lune/luau")
local Mock = require("./mock")
local Items, WandMath, Wants = require("../../src/shared/Items"), require("../../src/shared/WandMath"), require("../../src/shared/Story/Wants")
local policy, days, nb, seed = process.args[1] or "once", tonumber(process.args[2]) or 16, tonumber(process.args[3]) or 2, tonumber(process.args[4]) or 3
local try = string.split(process.args[5] or "260,750,1700,3600", ",")
for i = 3, 6 do Items.stages[i].cost = tonumber(try[i - 2]) end
local src = fs.readFile("tools/tests/core_bots.luau")
local function swap(a, b)
	local i, j = string.find(src, a, 1, true)
	assert(i, "core_bots changed, cannot find: " .. a)
	src = string.sub(src, 1, i - 1) .. b .. string.sub(src, j + 1)
end
if policy == "old" then swap(" and b.shopped ~= s.day then", " then") end
if policy == "need" then swap('x.mat ~= "jam"', '(b.state.materials[x.mat] or 0) < 6 and x.mat ~= "jam"') end
if policy == "save" or policy == "need" then
	swap("b.state.coins * 0.45", "b.state.coins * 0.25")
	swap("b.state.coins * 0.3 > u.cost", "(b.state.stage == 6 or u.cost <= 0.12 * Items.stages[b.state.stage + 1].cost) and b.state.coins * 0.3 > u.cost")
end
local Bots = luau.load(src, { debugName = "bots", environment = { require = function(p) return if string.find(p, "Items") then Items elseif string.find(p, "WandMath") then WandMath elseif string.find(p, "Balance") then require("../../src/shared/Balance") else Wants end } })()
local w = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.85), quiet = true })
w.boot()
local SI = w.require("src/shared/Items.luau")
for i = 3, 6 do SI.stages[i].cost = Items.stages[i].cost end
local team = Bots.team()
for i = 1, nb do Bots.add(w, team, ({ "Ada", "Barnaby", "Cressida", "Dudley" })[i], { skill = 0.72 }) end
local D = w.require("src/server/State.luau").data
-- the ledger: who moved coins, by the line that asked
local E, flow = w.require("src/server/Economy.luau"), {}
local coins = E.coins
E.coins = function(n, kind)
	local who = string.match(debug.info(2, "s"), "([%w_]+)[%.%]\"luau]*$") .. ":" .. debug.info(2, "l")
	local f = flow[D.stage] or {}
	flow[D.stage] = f
	local before = D.coins
	coins(n, kind)
	f[who] = (f[who] or 0) + D.coins - before
end
local first, stage, last, sum, seenC, rows = {}, 0, 0, {}, 0, {}
while D.day <= days and w.now() < days * 2400 and D.phase ~= "Ending" do
	w.run(1)
	if D.stage ~= stage then stage = D.stage first[stage] = D.day end
	if #team.certs > seenC then
		seenC = #team.certs
		local c = team.certs[seenC]
		local s = sum[D.stage] or { n = 0, inc = 0, sold = 0 }
		sum[D.stage] = s
		s.n += 1 s.inc += c.takings + c.pay + (c.bounty or 0) s.sold += c.sold
	end
end
local t = {}
for i = 2, 6 do table.insert(t, if first[i] then "s" .. i .. "=d" .. first[i] else "s" .. i .. "=never") end
local u = {}
for i = 1, 6 do local s = sum[i] if s then table.insert(u, string.format("%d:%d/day(%.1f sold)", i, s.inc / s.n, s.sold / s.n)) end end
local ext, left = 0, 0
for _, n in D.materials do left += n end
for _ in D.upgrades do ext += 1 end
print(string.format("%-5s %s bots %d seed %d | %s | income by stage %s | patterns %s | extras %d | unused materials %d | day %d coins %d, %d min", policy, table.concat(try, "/"), nb, seed, table.concat(t, " "), table.concat(u, " "), (function() local k = {} for _, p in Items.patterns do local d = D.flags.patterns[p.id] if d then table.insert(k, p.id .. ":" .. d) end end return table.concat(k, " ") end)(), ext, left, D.day, D.coins, w.now() // 60))
if process.args[6] then
	for st, f in flow do
		local l = {}
		for k, v in f do table.insert(l, string.format("%s %+d", k, v / math.max(1, (sum[st] or { n = 1 }).n))) end
		table.sort(l)
		print("   stage " .. st .. " a day: " .. table.concat(l, "  "))
	end
end
