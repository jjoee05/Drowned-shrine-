--!nocheck
-- lune run tools/day_money <first seed> <last seed> [players] [skill] : THE LADDER IN NUMBERS. For every shop: minutes and days in it, coins in and out, what was bought, how many wands sold and what for, the longest time without anything new. Middle of all the games. Owner: day
local Mock, Bots = require("./tests/mock"), require("./tests/core_bots")
local a = require("@lune/process").args
local T, from, to = {}, tonumber(a[1]) or 1, tonumber(a[2]) or 6
for s = 1, 7 do T[s] = {} end -- 7 = after the end
local function add(s, k, v) T[s][k] = T[s][k] or {} table.insert(T[s][k], v) end
for seed = from, to do
	local S = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	for i = 1, tonumber(a[3]) or 1 do Bots.add(S, team, ({ "Ada", "Ben", "Cy", "Dot" })[i], { skill = tonumber(a[4]) or 0.75 }) end
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, E = M("server/State").data, M("server/Economy")
	local ins, outs, bought, sold, price, news = 0, 0, {}, 0, 0, 0
	local coins, buy = E.coins, E.buy
	E.coins = function(n, kind) n = math.floor(n + 0.5) if n > 0 then ins += n else outs -= n end return coins(n, kind) end
	local t, stage, began, day0, last, lastSold, gap = 0, 1, 0, 1, 0, 0, 0
	local up, found, seven = {}, 0, 0
	local function close(s)
		add(s, "min", (t - began) / 60) add(s, "days", D.day - day0) add(s, "in", ins) add(s, "out", outs) add(s, "sold", sold) add(s, "gap", math.max(gap, t - last) / 60)
		add(s, "bought", #bought) add(s, "each", if sold > 0 then price / sold else 0)
		T[s].names = T[s].names or {}
		for _, b in bought do T[s].names[b] = (T[s].names[b] or 0) + 1 end
		began, day0, ins, outs, sold, price, bought, gap = t, D.day, 0, 0, 0, 0, {}, 0
	end
	local before = 0
	while D.day <= 30 and t < 14000 do
		S.run(1) t += 1
		local n = D.flags.sold or 0
		if n > lastSold then sold += n - lastSold lastSold = n price += (D.flags.lastWand and D.flags.lastWand.price or 0) end
		for id in D.upgrades do if not up[id] then up[id] = true table.insert(bought, id) gap = math.max(gap, t - last) last = t end end
		local k = 0
		for _ in D.flags.found or {} do k += 1 end
		found = k
		if D.stage ~= stage then close(stage) stage = D.stage gap = 0 last = t end
		if D.flags.finaleWon then close(6) stage = 7 break end
	end
end
local function mid(l) table.sort(l) return l[math.ceil(#l / 2)] or 0 end
print("shop  minutes  days   coins in  coins out  wands sold  bought  longest min without anything bought")
for s = 1, 6 do local q = T[s] if q.min then
	print(string.format("  %d    %5.0f   %4d     %6d     %6d       %4d      %3d      %4.0f", s, mid(q.min), mid(q.days), mid(q["in"]), mid(q.out), mid(q.sold), mid(q.bought), mid(q.gap)))
	local l = {}
	for n, k in q.names do table.insert(l, `{n} {k}/{to - from + 1}`) end
	table.sort(l)
	print("        " .. table.concat(l, ", "))
end end
