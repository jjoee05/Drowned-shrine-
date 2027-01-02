--!nocheck
-- lune run tools/tests/day_kinds : THE KINDS OF DAY (Shared/DayKinds) on the real server: which come when, a fog day by the eyes alone, a wedding that matches and one that does not, everybody wanting the same
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local function world(kind, seed)
	local S = Mock.new({ seed = seed or 3, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local Kinds, of = M("shared/DayKinds"), nil
	of = Kinds.of
	Kinds.of = function(day) return if day >= 4 then kind else "plain" end
	local team = Bots.team()
	Bots.add(S, team, "Ada", { skill = 0.9 })
	local D = M("server/State").data
	local t = 0
	while not (D.phase == "Day" and D.day >= 4) and t < 6000 do S.run(1) t += 1 end
	for _, b in team.bots do b.afk = true end
	return S, M, D, team.bots[1].player, of
end
local function wand(M, wood, core)
	local E, W, D = M("server/Economy"), M("shared/WandMath"), M("server/State").data
	local ok, w = pcall(W.make, { id = E.wandId(), wood = wood, core = core or "feather", rune = "none", pattern = "twig", scores = { carve = 0.9, core = 0.9, bind = 0.9, flick = 0.9 }, maker = "Ada", day = D.day, roll = 0.5 })
	if ok then E.addWand(w) return w end
end
-- which come when
do
	local _, _, _, _, of = world("plain")
	local l, seen = {}, {}
	for d = 1, 20 do table.insert(l, of(d)) seen[of(d)] = true end
	print(table.concat(l, " "))
	for _, k in { "rush", "collector", "fog", "wedding", "alarm", "plain" } do check(seen[k], "never a " .. k) end
	for d = 4, 20 do check(l[d] ~= l[d - 1], `day {d} is the same as the day before`) end
end
-- everybody the same
do
	local S, M, D = world("alarm")
	local ids = {}
	for _, c in M("server/Customers").today do if c.special == nil then ids[c.want.id] = (ids[c.want.id] or 0) + 1 end end
	local k = 0
	for id, x in ids do k += 1 print("alarm: " .. x .. " want " .. id) end
	check(k == 1, "an alarm, and they want different things")
end
-- rats: chased by one who does not serve
do
	local S, M, D, me = world("alarm")
	local Rats, P, R = M("server/DayRats"), M("server/Players"), require("@lune/roblox")
	S.run(16)
	local n = Rats.count()
	local ids = {}
	for _, c in M("server/Customers").today do ids[c.want.id] = true end
	if ids.scare then
		check(n >= 4 and #Rats.all() == n, `{n} rats, {#Rats.all()} in the lane`)
		local coins, t = D.coins, 0
		while Rats.count() > 0 and D.phase == "Day" and t < 200 do
			local best, d = nil, 1e9
			for _, r in Rats.all() do if r.Parent then local x = (r.Position - P.root(me).Position).Magnitude if x < d then best, d = r, x end end end
			if best then -- on foot, 16 studs a second
				local at = P.root(me).Position
				local way = (best.Position - at) * R.Vector3.new(1, 0, 1)
				if way.Magnitude > 0.5 then P.root(me).CFrame = R.CFrame.new(at + way.Unit * math.min(way.Magnitude, 1.6)) end
			end
			S.run(0.1) t += 0.1
			local q = M("server/Customers").current()
			if q then q.patience = 1 end
		end
		print(string.format("rats: %d chased off in %.0f s, %d coins", n - Rats.count(), t, D.coins - coins))
		check(Rats.count() == 0, "they cannot be caught: " .. Rats.count() .. " left")
		check(t > 12, "it is over before it has begun")
	else print("no rats this time: " .. next(ids)) check(n == 0, "rats on the wrong day") end
end
-- fire and flood: the work of those who do not serve
for _, q in { { "weather", 3 }, { "douse", 5 } } do
	local S, M, D, me = world("plain")
	local C = M("server/DayChores")
	C.start(q[1])
	S.run(30)
	local f = S.workspace:FindFirstChild("DayChores")
	check(f ~= nil and C.left() == q[2] and #f:GetChildren() == q[2], `{q[1]}: {C.left()} to do, not {q[2]}`)
	local coins = D.coins
	for i = 1, q[2] do
		local p = f:GetChildren()[1]
		p:FindFirstChild("Do_chore").Triggered:Fire(me)
		S.run(0.2)
		check(C.left() == q[2] - i and math.abs(f:GetAttribute("Left") - (q[2] - i) / q[2]) < 1e-6, `{q[1]}: after {i} there are {C.left()}`)
	end
	print(`{q[1]}: done, {D.coins - coins} coins`)
	check(D.coins > coins, "work for nothing")
	C.stop()
	check(S.workspace:FindFirstChild("DayChores") == nil, "it stays after the day")
end
-- fog
do
	local S, M, D, me = world("fog", 5)
	local C, P = M("server/Customers"), M("server/Players")
	local c, t = nil, 0
	while not c and t < 200 do S.run(0.25) t += 0.25 local q = C.current() if q and q.case.muffled and q.stage == "talking" then c = q end end
	check(c ~= nil, "nobody comes out of the fog")
	if c then
		check(D.customer.want == "Mmf?" and c.e.actor:GetAttribute("Wants") == "Mmf?", "it is written over him what he wants")
		check(string.find(D.objective, "eyes") ~= nil, "the goal says: " .. tostring(D.objective))
		for id in D.wands do M("server/Economy").removeWand(id) end
		for _, w in { "ash", "oak", "willow", "birch", "yew", "holly" } do for _, k in { "feather", "whisker", "none" } do wand(M, w, k) end end
		local best, hi = nil, -1
		for _, w in D.wands do local m = M("shared/WandMath").match(w, c.case.want) if m > hi then best, hi = w, m end end
		P.root(me).CFrame = c.e.actor.CFrame * require("@lune/roblox").CFrame.new(0, 0, -5)
		P.equip(me, nil) S.run(0.3) P.equip(me, best.id) S.run(0.7)
		check((c.e.actor:GetAttribute("Keen") or 0) >= (if hi > 0.55 then 3 else 2), `his eyes say nothing: {c.e.actor:GetAttribute("Keen")}, fits {hi}`)
		C.give(me, best.id)
		t = 0
		while D.wands[best.id] and t < 30 do S.run(0.25) t += 0.25 end
		check(D.wands[best.id] == nil, "he did not take it")
	end
end
-- the lanterns over the Lane, and what the money is for when the shop has all its floors
do
	local Mock = require("./mock")
	local S = Mock.new({ seed = 2, modules = {}, quiet = true })
	local G, L = S.require("src/shared/DayGoal.luau"), S.require("src/shared/DayLanterns.luau")
	local cost = function(id) return S.require("src/shared/Items.luau").upgrade[id].cost end
	check(G.treat({ stage = 3, coins = 9999, upgrades = {} }, cost) == nil, "a treat is offered while we are saving for a floor")
	local x = G.treat({ stage = 6, coins = 2500, upgrades = {} }, cost)
	check(x and x.id == "gilded_sign", "the dearest we can have is not named: " .. tostring(x and x.id))
	local all = {}
	for _, u in S.require("src/shared/Items.luau").upgrades do if not u.repeatable then all[u.id] = true end end
	x = G.treat({ stage = 6, coins = 2500, upgrades = all }, cost)
	check(x and x.id == "lamp", "nothing left to want")
	check(G.treat({ stage = 6, coins = 20, upgrades = all }, cost) == nil, "it asks for money we have not got")
	check(L.count(nil) == 0 and L.count({ lamps = 3 }) == 3 and L.count({ lamps = 40 }) == #L.X, "how many hang")
end
-- two from one branch: only for good work, only so many in a morning, and the second is like the first
do
	local S, M, D, me = world("plain", 5)
	local Cr, E, St = M("server/Crafting"), M("server/Economy"), M("server/State")
	for id in D.wands do E.removeWand(id) end
	St.patch({ phase = "Dawn", day = D.day + 1 })
	check(Cr.TWIN > 0.6 and Cr.TWIN < 0.9, "twin: the bar")
	Cr._twin({ wood = "oak", core = "feather", rune = "leaf", pattern = "twig", maker = "A", rarity = 2 }, 0.5, { carve = 0.5 })
	S.run(5)
	local n = 0 for _ in D.wands do n += 1 end
	check(n == 0, "poor work has a twin")
	for _ = 1, 6 do Cr._twin({ wood = "oak", core = "feather", rune = "leaf", pattern = "twig", maker = "A", rarity = 2 }, 0.9, { carve = 0.9, core = 0.9, bind = 0.9, flick = 0.9 }) end
	S.run(5)
	n = 0
	for _, w in D.wands do n += 1 check(w.wood == "oak" and w.core == "feather" and w.name ~= nil and w.grade > 30, "the twin is another wand") end
	check(n == Cr.TWINS[D.stage], "twins in a morning: " .. n)
end
-- heads up: the coin he flips you. Caught at the best moment it is worth twice, late or never nothing, and nobody can say he caught it before it can be there
do
	local S, M, D, me = world("plain", 6)
	local T, P, Pl = M("server/DayToss"), M("shared/DayToss"), M("server/Players")
	local Vis = require("@lune/roblox")
	local Actor = M("shared/Actor")
	local a = Actor.spawn("customer", Pl.root(me).CFrame * Vis.CFrame.new(0, 0, -6), {}, nil, "Tosser")
	local function go(at, say)
		local before = D.coins
		T.throw(me, a, 100)
		check(type(me:GetAttribute("Toss")) == "string", "nothing is thrown")
		S.run(at)
		S.send(me, "MissionInput", "toss", { t = say or at })
		S.run(0.05)
		local n = D.coins - before
		S.run(3.2)
		check(me:GetAttribute("Toss") == nil, "it hangs in the air for good")
		return n
	end
	local best, ok, late, lie = go(1.0), go(0.85), go(1.4), go(0.2, 1.0)
	print(`the coin: {best} right out of the air, {ok} caught, {late} late, {lie} for a liar`)
	check(best == P.worth(100, 2, 0) and ok == P.worth(100, 1, 1) and late == 0 and lie == 0, "what a caught coin is worth")
end
-- Nib's jars: they stay over the Lane and in sight; whoever hits them all has gold, whoever hits none loses nothing; the first good round is paid, the second is not; she is gone when we go
do
	local V = require("@lune/roblox").Vector3
	local S, M, D, me = world("plain", 6)
	local J, P = M("server/DayJars"), M("shared/DayJars")
	for i = 0, 10 do for k = 0, 10 do
		local v = P.throw(i / 10, k / 10, (i * 7 % 11) / 10, i % 2 == 0)
		local t, top = 0, 0
		while P.at(v, t).Y > 0 do t += 0.05 top = math.max(top, P.at(v, t).Y) end
		local e = P.at(v, t)
		check(t > 1.8 and t < 3.4 and top > 10 and top < 19 and e.X > -14 and e.X < 1.5 and e.Z > -25 and e.Z < -16, `a jar flies {t} s, {top} high, to {e}`)
	end end
	local St, Ka = M("server/State"), M("server/Missions/_kit")
	S.task.spawn(M("server/Customers").clear)
	J.close()
	St.patch({ phase = "Closing", stage = 3 })
	local hit = 0
	local enemy = Ka.Combat.enemy
	Ka.Combat.enemy = function(part, x) local e = enemy(part, x) S.task.spawn(function() S.task.wait(0.7) if e.alive and part.Parent and S.rnd() < hit then e:hurt(9, { by = me, at = e:center() }) end end) return e end
	J.open()
	check(J.isOpen(), "she does not come")
	for _, h in { 1, 1, 0 } do
		hit = h
		local before, t = D.coins, 0
		S.task.spawn(J.go)
		S.run(2)
		check(D.mission ~= nil, "no round")
		while D.mission and t < 70 do S.run(0.5) t += 0.5 end
		print(`jars: {J.score} of {P.most()} in {t} s, {D.coins - before} coins, medal {P.medal(J.score)}`)
		check(h == 0 and J.score == 0 or h == 1 and J.score >= P.most() * 0.95, "the count is wrong")
		check(t < 45 and not Ka.Combat.active and not M("server/Players").fighting, "it does not end")
		S.run(3)
	end
	check(#S.problems == 0, tostring(S.problems[1]))
	J.close()
	S.run(1)
	local left = 0
	for _, a in M("shared/Actor").folder():GetChildren() do if a.Name == "Jar" or a.Name == "Nib" then left += 1 end end
	check(left == 0 and S.workspace:FindFirstChild("DayJars") == nil, "she left things behind")
	Ka.Combat.enemy = enemy
end
-- the last day comes, also when the shelf is empty before the Inspector's turn (31 Dec: one game in three never ended)
for _, n in { 1, 3 } do
	local S, M, D, me = world("plain", 6)
	local C, E, St = M("server/Customers"), M("server/Economy"), M("server/State")
	for id in D.wands do E.removeWand(id) end
	for _ = 1, n do wand(M, "oak", "feather") end
	local hollow = M("shared/CaseGen").new(S.rnd, 6, D.day, 6, "hollow")
	hollow.name, hollow.first, hollow.budget = "Vesper Hollow", "Inspector", 900
	local cases = {}
	for i = 1, 4 do
		local c = M("shared/CaseGen").new(S.rnd, 2, D.day, 2)
		c.want, c.questions, c.wish, c.likes, c.deed = { id = "any", text = "One that works", aff = {}, budgetMul = 1, lines = { "" }, thanks = { "Ta." } }, {}, nil, nil, nil
		table.insert(cases, c)
	end
	table.insert(cases, hollow)
	do -- the game's own day must be over first: two days at once took each other's customers (this test failed now and then for that and nothing else)
		local w = 0
		while D.phase == "Day" and w < 900 do
			local q = C.current()
			if q then q.patience = 0 end
			S.run(0.5) w += 0.5
		end
		check(D.phase ~= "Day", "the old day does not end")
		for id in D.wands do E.removeWand(id) end
		for _ = 1, n do wand(M, "oak", "feather") end
		St.patch({ phase = "Day" })
	end
	S.task.spawn(C.clear) S.run(2)
	C.plan(cases)
	C.visit = nil
	C.outcome = nil
	local done, t, sold = false, 0, 0
	S.task.spawn(function() C.runDay() done = true end)
	while not done and t < 400 do
		S.run(0.5) t += 0.5
		local q = C.current()
		if q and q.stage == "talking" and q.case.special ~= "hollow" then for id in D.wands do C.give(me, id) break end end
	end
	print(`the last day with {n} on the shelf: {t} s, he went {C.outcome}`)
	check(done and C.outcome ~= nil, "the Inspector never came: the game cannot end")
end
-- the last picture: thirteen people under thirteen lamps and Ambrose, and they are gone when the shop opens (server/DayDoors)
do
	local S, M, D = world("plain", 6)
	local Doors = M("server/DayDoors")
	Doors.open(S.rnd, D)
	check(Doors.count() == 14, `{Doors.count()} people in the last picture`)
	Doors.open(S.rnd, D)
	check(Doors.count() == 14, "twice as many")
	Doors.close()
	check(Doors.count() == 0, "they stay for good")
end
-- and on the real bench: whatever was made well enough to have a twin, the twin is worth nearly as much
do
	local S = Mock.new({ seed = 12, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	Bots.add(S, Bots.team(), "Ada", { skill = 0.9 })
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, E = M("server/State").data, M("server/Economy")
	local last, add, pairs_, worst = nil, E.addWand, 0, 99
	E.addWand = function(w, ...)
		if last and w.wood == last.wood and w.core == last.core and w.rune == last.rune and w.pattern == last.pattern and w.maker == last.maker then pairs_ += 1 worst = math.min(worst, w.grade - last.grade) end
		last = w
		return add(w, ...)
	end
	local t = 0
	while D.day <= 8 and t < 4000 do S.run(1) t += 1 end
	print(`twins from the bench: {pairs_}, the worst is {worst} against its brother`)
	check(pairs_ >= 3 and worst > -9, "a twin is not worth what its brother is")
end
-- a wedding, and the first of the two buys the last wand there is (front, 2 Jan: the other half made a joke about the empty shelf)
do
	local S, M, D, me = world("wedding", 5)
	local C, E, Cast, Kinds = M("server/Customers"), M("server/Economy"), M("server/Cast"), M("shared/DayKinds")
	local heard, say = {}, Cast.say
	Cast.say = function(who, text, o) table.insert(heard, text) return say(who, text, o) end
	local t, sold = 0, false
	for id in D.wands do E.removeWand(id) end
	wand(M, "oak", "feather") wand(M, "oak", "feather") wand(M, "oak", "feather")
	while D.phase == "Day" and t < 900 do
		S.run(0.25) t += 0.25
		local q = C.current()
		if not q then continue end
		if not q.case.pair and not q.case.special then q.patience = 0 continue end
		if q.stage ~= "talking" or sold or q.case.pair ~= 1 then continue end
		sold = true
		for id in D.wands do E.removeWand(id) end
		q.case.want = { id = "any", text = "x", aff = {}, budgetMul = 1, lines = { "" } }
		C.give(me, wand(M, "oak", "feather").id)
	end
	check(sold, "wedding, the last wand: the first of them never came")
	check(table.find(heard, Kinds.PAIR.share), "wedding, the last wand: the other half says nothing of his own")
end
-- a wedding, once with the same wood and once without
for _, same in { true, false } do
	local S, M, D, me = world("wedding", 5)
	local C, E = M("server/Customers"), M("server/Economy")
	local today = C.today
	check(today[#today].pair == 2 and today[#today - 1].pair == 1, "the pair is not at the end")
	for id in D.wands do E.removeWand(id) end
	local a, b -- laid out when the first of the two is at the counter: somebody before them may help himself to one (that was "dice" in this test)
	local function lay()
		for id in D.wands do E.removeWand(id) end
		a, b = wand(M, "oak", "feather"), wand(M, if same then "oak" else "ash", "whisker")
		if not same then b.pattern, b.rune = "nothing_alike", "nothing_alike" end
	end
	wand(M, "oak", "feather") wand(M, "oak", "feather") wand(M, "oak", "feather")
	-- -- else they match in shape, and that is a match too (DayFit.twinOf)
	local got, t, coins, gone = {}, 0, 0, 0
	while D.phase == "Day" and t < 900 do
		S.run(0.25) t += 0.25
		local q = C.current()
		if not q then continue end
		if not q.case.pair and not q.case.special then q.patience = 0 continue end
		if q.stage ~= "talking" or got[q.case.pair or 0] == q then continue end
		if q.case.pair == 1 then
			got[1] = q
			lay()
			-- luck may not be what an oak is for: she takes what she is given here
			q.case.want = { id = "any", text = "x", aff = {}, budgetMul = 1, lines = { "" } }
			C.give(me, a.id)
		elseif q.case.pair == 2 then
			got[2] = q
			if same then print("he says: " .. q.case.wantLine) end
			coins = D.coins
			C.give(me, b.id)
			S.run(12)
			gone = D.coins - coins
			if not same then q.patience = 0 end
		end
	end
	check(got[1] and got[2], "the pair never came to the counter")
	if same then check(D.wands[b.id] == nil and gone > 0, "they match, and he did not take it") else check(D.wands[b.id] ~= nil, "it is another wood, and he took it") end
	print(if same then `they match: {gone} coins` else "another wood: he keeps his promise")
end
print(if bad == 0 then `day_kinds: all good ({n} checks)` else `day_kinds: {bad} of {n} wrong`)
if bad > 0 then require("@lune/process").exit(1) end
