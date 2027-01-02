--!nocheck
-- lune run tools/tests/away_day : the first day, watched from the player's chair. Fails when somebody makes it slow, wordy or stuck again. Owner: day.
local Mock, Bots = require("./mock"), require("./core_bots")
local Goal, Items = require("../../src/shared/DayGoal"), require("../../src/shared/Items")
local bad = 0
local function check(ok, msg) if not ok then bad += 1 print("  FAIL " .. msg) end end
-- what we save for
local function nxt(d) local g = Goal.next(d) return g and g.id .. (if g.found then "" else "?") .. (if g.afford then "!" else "") end
check(nxt({ stage = 1, coins = 3, upgrades = {}, flags = {} }) == "cart2", "first the market cart")
check(nxt({ stage = 1, coins = 30, upgrades = { cart2 = true }, flags = {} }) == "cart3!", "then the wagon")
check(nxt({ stage = 1, coins = 29, upgrades = { cart2 = true }, flags = {} }) == "cart3", "not at 29 coins: the till takes 30 (Balance.upgradeCost), so the goal must not say we have it")
check(nxt({ stage = 1, coins = 0, upgrades = { cart2 = true, cart3 = true }, flags = {} }) == "stage", "then the town")
check(nxt({ stage = 6, coins = 1e6, upgrades = {}, flags = {} }) == nil, "then nothing")
for _, st in { 2, 3, 4, 5 } do local g = Goal.next({ stage = st, coins = 1e6, upgrades = {}, flags = {} }) check(g and (g.found or #g.hint > 5), "a next goal at stage " .. st) end
local function day(n, seed, o)
	o = o or {}
	local w = Mock.new({ seed = seed, modules = Bots.missions(nil, 0.85), quiet = true })
	w.boot()
	local team, t0, words, night, first, cart, words1, firstCoin, pages, goals = Bots.team(), nil, 0, nil, nil, nil, 0, nil, 0, {}
	for i = 1, n do Bots.add(w, team, ({ "Ada", "Barnaby", "Cressida", "Dudley" })[i], { skill = 0.7, afk = o.afk }) end
	local D = w.require("src/server/State.luau").data
	if o.afk then w.task.spawn(function() w.task.wait(3) w.send(team.bots[1].player, "ClientReady") w.task.wait(1) w.send(team.bots[1].player, "Begin", { newGame = true }) end) end
	w.also(team.bots[1].player, function(ev, a, x)
		if ev == "Cutscene" then t0 = t0 or w.now() if a == "NewCart" then cart = cart or w.now() - t0 end end
		if not t0 or night then return end
		if ev == "Dialogue" and a then
			local k = select(2, string.gsub(a.text or "", "%S+", ""))
			words += k
			if D.phase == "Dawn" and not first then words1 += k end
		elseif ev == "Certificate" or ev == "Open" then pages += 1
		elseif ev == "State" then
			if a.phase == "Day" then first = first or w.now() - t0 end
			if a.phase == "Night" then night = w.now() - t0 end
			if a.coins and a.coins > 0 then firstCoin = firstCoin or w.now() - t0 end
			if a.objective and a.objective ~= "\0nil" then goals[a.objective] = true check(#a.objective <= 46, "a goal too long to read at a glance: " .. a.objective) check(not string.find(a.objective, "[{}]"), "a hole in a goal: " .. a.objective) end
		end
	end)
	while not night and w.now() < 1800 do w.run(0.5) end
	local tag = `{n} player(s){if o.afk then ", nobody touches anything" else ""}`
	check(night ~= nil, tag .. ": the first night never came (" .. D.phase .. ")")
	if not night then return end
	print(string.format("  %-40s first customer %3.0f s, first coin %3.0f s, new cart %s, night %3.0f s, %d words, %d pages, %d coins", tag, first or -1, firstCoin or -1, if cart then string.format("%3.0f s", cart) else "none", night, words, pages, D.coins))
	if o.afk then return end
	check(words1 <= 22, tag .. ": " .. words1 .. " words before the first wand")
	check(words <= (if n > 2 then 380 else 260), tag .. ": " .. words .. " words on the first day")
	check(pages == 0, tag .. ": something to read on the first day")
	-- the robots do not walk: 44 s of these are the way to the cart
	check(first < 60 and night < 370, tag .. ": the first day drags")
	check(cart and D.upgrades.cart2, tag .. ": no new cart on the first evening")
	check(#w.problems == 0, tag .. ": " .. tostring(w.problems[1]))
end
for seed = 1, 3 do day(1, seed) end
day(2, 1) day(3, 2) day(4, 3)
day(1, 1, { afk = true })
-- nobody wants what somebody before them wanted (Shared/DayMix), however small the shop still is
local Mix, Gen = require("../../src/shared/DayMix"), require("../../src/shared/CaseGen")
for chapter = 1, 6 do
	local seed, was, people, twice, row = chapter * 77, nil, 0, 0, 0
	local function rng() seed = (seed * 48271) % 2147483647 return seed / 2147483647 end
	for day = 2, 60 do
		local cases = Gen.day(rng, chapter, day, chapter, 5, {})
		was = Mix.spread(rng, cases, chapter, was)
		local seen, last = {}, nil
		for _, c in cases do
			people += 1
			if seen[c.want.id] then twice += 1 end
			if last == c.want.id then row += 1 end
			seen[c.want.id], last = true, c.want.id
			check(#c.wantLine > 8 and not string.find(c.wantLine, "[{}]") and (c.want.chapter or 1) <= chapter + 1, "a strange wish: " .. c.wantLine)
		end
	end
	check(twice == 0 and row == 0, `chapter {chapter}: {twice} of {people} want the same as somebody else that day, {row} in a row`)
end
-- the savings jar (Shared/DayJar): full means enough, and never before; the cloth comes down again
do
	local R, lfs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
	local J = luau.load(lfs.readFile("src/shared/DayJar.luau"), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
	for _, cost in { 16, 28, 140, 5200 } do
		local last = 0
		for c = 0, cost * 2, math.max(1, cost // 90) do local l = J.level(c, { cost = cost }) check(l >= last and (l == 10) == (c >= cost) and (l == 0) == (c <= 0), `the jar: {l} of {c}/{cost}`) last = l end
	end
	for _, n in { 1, 6, 14 } do local top = 0 for t = 0, 4, 0.02 do top = math.max(top, J.cap(t, n)) end check(top > 0.95 and J.cap(4, n) == 0, "the jar's cloth") end
	local a, b = R.Vector3.new(0, 4, 0), R.Vector3.new(1, 4, 4)
	check((J.fly(a, b, 0, 2).Position - a).Magnitude < 0.01 and (J.fly(a, b, 1, 2).Position - b).Magnitude < 0.01, "a coin misses the jar")
end
-- the collector (Shared/DayCase): short lines for every wand, and a case that ends up shut and gone
do
	local RR = require("@lune/roblox")
	local C = require("@lune/luau").load(require("@lune/fs").readFile("src/shared/DayCase.luau"), { environment = { CFrame = RR.CFrame, Vector3 = RR.Vector3 } })()
	for r = 1, 7 do for k = 0, 9 do for _, best in { false, 1, 3, 5, 7 } do local l = C.line(function() return k / 10 end, r, best or nil) check(#l > 8 and #l < 100, "the collector talks too long: " .. l) end end end
	for _, p in { false, { met = true, n = 0 }, { met = true, n = 1, best = 2 }, { met = true, n = 3, best = 4 }, { met = true, n = 3, best = 6 } } do check(#C.hello(p or nil) < 80, "a long hello") end
	local top = 0
	for t = 0, C.LONG, 0.02 do local q = C.at(t) top = math.max(top, q.lid) check(q.lid > -0.1 and q.lid < 1.35 and q.wand >= 0 and q.wand <= 1, "the case, at " .. t) end
	check(top > 0.99 and C.at(C.LONG).see == 0 and C.at(C.LAID).wand > 0.99 and C.at(5).lid > 0.95 and C.at(6.8).lid < 0.01, "the case does not open and shut")
	for t = 0, C.LONG, 0.02 do local a, r, b, l = C.hands(t) check(a >= 0 and b >= 0 and r.Magnitude < 3.2 and l.Magnitude < 3.2, "his hands, at " .. t) end
	do local _, r0, _, l0 = C.hands(0) for t = 0.02, C.LONG, 0.02 do local _, r, _, l = C.hands(t) check((r - r0).Magnitude < 0.24 and (l - l0).Magnitude < 0.24, "a hand jumps at " .. t) r0, l0 = r, l end end
end
-- seven cores (Shared/DaySeven): one goal, counted the same everywhere, said in one breath
do
	local S = require("../../src/shared/DaySeven")
	local f = { missions = {}, seven = {} }
	check(S.due(f) == nil and S.next(f, 1).id == "oak" and S.line(f) == "Cores for the Inspector: 0 of 7", "nothing won yet")
	for i, id in S.ORDER do
		check(S.next(f, S.CHAPTER[id]).id == id, "the next legend: " .. id)
		check(#`Legend {i} of 7: {S.TITLE[id]}` <= 46, "too long a goal")
		f.missions[id] = { n = 1, tries = 2 }
		check(S.due(f) == id and #S.word(id, i) < 115 and #S.word(id, i) > 5, "he does not ask for " .. id)
		f.seven[id] = true
		check(S.laid(f) == i and S.due(f) == nil, "the count at " .. id)
	end
	check(S.next(f, 6) == nil, "after seven there is nothing")
end
-- the thirteen old signs (Shared/DayMakers): one for every name in the story, each at its own place, over everybody's head
do
	local RR = require("@lune/roblox")
	local M = require("@lune/luau").load(require("@lune/fs").readFile("src/shared/DayMakers.luau"), { environment = { CFrame = RR.CFrame, Vector3 = RR.Vector3 } })()
	local N = require("../../src/shared/Story/Names").vanished
	check(#M.LIST == 13 and #N == 13, "there were thirteen")
	for i, m in M.LIST do
		local word = string.match(m.sign, "%a%a%a%a+")
		check(string.find(N[i].shop .. " " .. N[i].name, word, 1, true) ~= nil, `sign {i} says {m.sign}, the story says {N[i].shop}`)
		check(#`{N[i].name} left {m.left}. {N[i].note}` < 130, "too long to read in passing: " .. m.sign)
		for j = 1, i - 1 do check((M.at(i).Position - M.at(j).Position).Magnitude > 8, "two signs in one place") end
	end
	check(M.lit({}) == 0 and M.lit({ makers = { m1 = true, m13 = true } }) == 2, "the count of lamps")
end
-- a fair day (Shared/DayFair): nothing hangs in a face, nothing tears loose in the wind
do
	local R, lfs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
	local Fa = luau.load(lfs.readFile("src/shared/DayFair.luau"), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
	for _, few in { false, true } do
		local p = Fa.plan(function() return 0 end, few)
		check(#p.things > (if few then 24 else 50) and #p.things < 80, "the fair: " .. #p.things .. " things")
		for t = 0, 60, 0.5 do for _, q in p.things do
			local c = Fa.hang(p, q, t)
			local low = (c * R.CFrame.new(0, -1.05 * q.size, 0)).Position.Y
			check(c.X == c.X and low > 5.9 and math.abs(c.UpVector.Y) > 0.5, `the fair: {q.model} hangs at {low} at {t}`)
		end end
	end
end
-- a new cart (Shared/DayUnveil): every lamp wakes, in order; the camera never jumps, never stands in the ground or in a neighbour; and at the end the lamps are as the map has them
do
	local R, lfs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
	local V = R.Vector3.new
	local U = luau.load(lfs.readFile("src/shared/DayUnveil.luau"), { environment = { CFrame = R.CFrame, Vector3 = V and R.Vector3 } })()
	for _, lamps in { { V(-2.2, 6.9, -2.2), V(5, 6.9, -2.2), V(5.7, 4.9, -1.7) }, { V(7, 4.8, -3.5), V(4.4, 6.4, -0.2), V(-0.4, 5.6, -0.2), V(-0.4, 5.6, -4.7), V(6.4, 5.6, -4.7) }, { V(3, 5, -2) } } do for _, aspect in { 1.78, 2.16, 1.33 } do
		local u = U.new(U.order(lamps), aspect)
		local last
		for k = 0, math.floor(u.long * 60) do
			local t = k / 60
			local cf = U.shot(u, t)
			check(cf.X == cf.X and cf.Y > 1 and (not last or (cf.Position - last).Magnitude < 0.34), `the new cart: the camera jumps at {t}: {last and (cf.Position - last).Magnitude}`)
			for _, q in U.crowd do check((V(q.x + 3, 0, q.z) - V(cf.X, 0, cf.Z)).Magnitude > 1.1 or t > u.all, `the new cart: the camera is in a neighbour at {t}`) end
			last = cf.Position
		end
		for i = 1, u.n do check(U.glow(u, i, u.wake[i] - 0.01) == 0 and U.glow(u, i, u.wake[i] + 0.5) > 0.6 and math.abs(U.glow(u, i, u.long) - 1) < 0.05 and (i == 1 or u.wake[i] > u.wake[i - 1]), "the new cart: a lamp does not wake") end
	end end
end
-- the moth that shows the way (Shared/DayMoth): it gets there, sits down, gets up again, never leaves the thing for long, and goes when it is told
do
	local R, lfs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
	local M = luau.load(lfs.readFile("src/shared/DayMoth.luau"), { environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
	for seed = 1, 12 do for _, rate in { 60, 20 } do
		local g = R.Vector3.new(4 + seed, 3, -9 - seed)
		for _, perch in { g, false } do
			local m, there, seats, was, off = M.new(seed, R.Vector3.new(0, 5, 0)), nil, 0, false, 0
			for i = 1, rate * 40 do
				M.step(m, 1 / rate, g, perch or nil)
				local d = (m.p - g).Magnitude
				if d < 1.2 and not there then there = i / rate end
				if there then off = math.max(off, d) end
				if m.sits and not was then seats += 1 end
				was = m.sits
				check(m.p.X == m.p.X and m.v.Magnitude < 16 and m.cf.X == m.cf.X, "the moth is lost, seed " .. seed)
			end
			check(there and there < 5 and off < 3.2, `the moth, seed {seed} at {rate}: there after {there}, strays {off}`)
			check(not perch and seats == 0 or perch and seats >= 2 and seats < 12, `the moth, seed {seed} at {rate}: sat down {seats} times`)
			M.leave(m)
			for _ = 1, rate * 2 do M.step(m, 1 / rate, g, nil) end
			check(m.k == 0, "the moth does not go")
		end
	end end
end
print(if bad == 0 then "away_day: all good" else "away_day: " .. bad .. " FAILED")
if bad > 0 then require("@lune/process").exit(1) end
