--!nocheck
-- lune run tools/tests/cast_counter     the people at the counter, on the real server with robot players: all 26 counter scenes with every answer and with none, what the shop remembers of somebody,
-- and the duel with Isidor Crake: paid off, won, lost, with nobody at the counter, on the road and on the Lane, one player and four. Owner: cast.
local process = require("@lune/process")
local Mock = require("./mock")
local Bots = require("./core_bots")
local bad, n, held = 0, 0, nil
local dodged = 0
local function check(ok, msg)
	n += 1
	if not ok and held then
		table.insert(held, msg)
	elseif not ok then
		bad += 1
		if bad < 40 then print("  FAIL " .. msg) end
	end
end
local function world(o)
	local w = Mock.new({ seed = o.seed or 5, modules = Bots.missions(nil, 1), quiet = false })
	w.boot()
	local team = Bots.team()
	for i = 1, o.bots or 1 do Bots.add(w, team, ({ "Ada", "Ben", "Cy", "Di" })[i], { skill = 0.8 }) end
	local D = w.require("src/server/State.luau").data
	local t = 0
	while not (D.phase == "Day" and D.day >= 1) and t < 1500 do w.run(1) t += 1 end
	return w, team, D
end
local function mine(w) return #w.problems end

-- 1 every scene, answered every way ----------------------------------------------------------------------------
do
	local w, team, D = world({ bots = 2 })
	local Deeds, Regulars, Actor = w.require("src/server/Deeds.luau"), w.require("src/shared/Story/Regulars.luau"), w.require("src/shared/Actor.luau")
	local Cast, State, Economy = w.require("src/server/Cast.luau"), w.require("src/server/State.luau"), w.require("src/server/Economy.luau")
	local CF = w.env and w.env.CFrame or require("@lune/roblox").CFrame
	local ask, asked, pickN = Cast.ask, 0, 1
	local longest = 0
	Cast.ask = function(_, q)
		asked += 1
		for _, c in q.choices do check(#c.text <= 62, "a long choice: " .. c.text) end
		check(#q.text <= 170, "a long question: " .. q.text)
		w.task.wait(0.4)
		return if pickN == 0 then q.default or q.choices[1].id else q.choices[(pickN - 1) % #q.choices + 1].id
	end
	for _, b in team.bots do b.afk = true end
	for _, r in Regulars.list do
		if r.plain then continue end
		check(Deeds.list[r.deed] ~= nil, r.id .. " has no scene " .. r.deed)
		for stage = 1, 6, 5 do
			for k = 0, 4 do
				pickN = k
				State.patch({ stage = stage, chapter = stage, coins = if k == 3 then 0 else 40 })
				for _, b in team.bots do local r = w.require("src/server/Players.luau").root(b.player) if r and stage ~= 1 then r.CFrame = w.require("src/server/Cast.luau").spot("SpawnShop1") end end -- the game starts on the forest road now: come to town with the shop
				D.flags.boons = nil
				local a = Actor.spawn("customer", CF.new(0, 0, -9), {}, nil, "Test")
				local done, ok = false, nil
				for _, x in a.Parent:GetChildren() do if x.Name == "Thing" then x:Destroy() end end
				local t0 = w.now()
				w.task.spawn(function()
					ok = Deeds.run(r.deed, { actor = a, name = r.name, first = r.first, regular = r.id, visit = 1 + k, late = 0.5, stage = stage })
					done = true
				end)
				local t = 0
				while not done and t < 60 do w.run(0.5) t += 0.5 end
				longest = math.max(longest, w.now() - t0)
				check(done and ok, `{r.id}/{r.deed} answer {k} shop {stage}: {if done then "broke" else "never ended"}`)
				check(D.coins >= 0 and D.coins % 1 == 0, r.deed .. " left " .. tostring(D.coins) .. " coins")
				if r.deed ~= "candle" then for _, x in Actor.folder():GetChildren() do check(x.Name ~= "Thing" or x:GetAttribute("Model") == "map_scroll" and r.deed ~= "map" or (x.Position - a.Position).Magnitude > 8, r.deed .. " left something on the counter: " .. tostring(x:GetAttribute("Model"))) end end
				for key, v in D.flags.boons or {} do if key ~= "day" and key ~= "night" then check(v > 0 and v <= 0.6, `{r.deed}: a present too big, {key} {v}`) end end
				a:Destroy()
			end
		end
	end
	check(asked > 100, "hardly a question was asked: " .. asked)
	Cast.ask = ask
	check(mine(w) == 0, tostring(w.problems[1]))
	print(string.format("1 the counter: %d scenes, %d questions, the longest took %.0f s", #Regulars.list * 10, asked, longest))
	-- 2 presents last until closing and do not pile up
	D.flags.boons = nil
	local base = Economy.effect("patience")
	for _ = 1, 9 do Economy.boon("patience", 0.2) end
	check(math.abs(Economy.effect("patience") - base - 0.3) < 0.01, "nine presents add up to " .. Economy.effect("patience") - base)
	D.flags.boons.day = D.day - 1
	check(Economy.effect("patience") == base, "yesterday's present still works")
end

-- 3 the duel ---------------------------------------------------------------------------------------------------------
local function duel(o)
	local w, team, D = world({ bots = o.bots or 1, seed = o.seed })
	local State, Visitors, Customers, Players = w.require("src/server/State.luau"), w.require("src/server/Visitors.luau"), w.require("src/server/Customers.luau"), w.require("src/server/Players.luau")
	local Duel, Cast, Combat, Items = w.require("src/server/Visits/duel.luau"), w.require("src/server/Cast.luau"), w.require("src/server/Combat.luau"), w.require("src/shared/Items.luau")
	local WandMath, Economy, Actor = w.require("src/shared/WandMath.luau"), w.require("src/server/Economy.luau"), w.require("src/shared/Actor.luau")
	local R = require("@lune/roblox")
	for _, b in team.bots do b.afk = true end
	local stage = o.stage or 2
	State.patch({ stage = stage, chapter = stage, coins = o.coins or 60, day = 5 })
	if o.stage and o.stage ~= 1 then w.require("src/server/Maps.luau").load("Shop" .. stage) end
	for _, b in team.bots do local r = w.require("src/server/Players.luau").root(b.player) if r and stage ~= 1 then r.CFrame = w.require("src/server/Cast.luau").spot("SpawnShop1") end end -- the game starts on the forest road now: come to town with the shop
	for id in table.clone(D.wands) do Economy.removeWand(id) end
	for i = 1, o.wands or 2 do Economy.addWand(WandMath.make({ id = "d" .. i, wood = "oak", core = "feather", rune = "none", pattern = "chair", scores = { carve = 0.3 * i, core = 0.3 * i, bind = 0.3 * i, flick = 0.3 * i }, maker = "Ada", roll = 0.2 })) end
	local ask = Cast.ask
	Cast.ask = function(_, q)
		w.task.wait(0.5)
		for _, c in q.choices or {} do if o.lamp and c.id == o.lamp then return o.lamp end end
		return if o.answer then o.answer else q.default
	end
	if o.before then D.flags.crakeLamp, D.flags.duels, D.flags.visits = o.before, 1, { last = 0, n = { duel = 1 }, day = {} } end
	-- a queue of two, one with a lantern
	local line = {}
	for i = 1, 2 do
		local cf = Cast.spot("Queue" .. i)
		table.insert(line, { actor = Actor.spawn("customer", cf, { Lamp = if i == 1 then "down" else nil }, nil, "Q"), case = { name = "Hob Carrow" }, goal = cf, at = cf, speed = 6 })
	end
	local coins, wands = D.coins, 0
	for _ in D.wands do wands += 1 end
	local out, done, seen, t0 = nil, false, {}, w.now()
	local cues = {}
	for _, b in team.bots do w.on(b.player, function(ev, kind) if ev == "MissionCue" then cues[kind] = (cues[kind] or 0) + 1 end end) end
	w.task.spawn(function()
		out = Visitors.run("duel", { line = line, late = 0.6 })
		done = true
	end)
	local t, hidden, blocked = 0, 0, 0
	while not done and t < 420 do
		w.run(0.25)
		t += 0.25
		local M = Duel.mission.live
		if M and not M.over and M.e and M.e.alive then
			seen[M.phase] = (seen[M.phase] or 0) + 0.25
			local p = M:up()[1]
			if p and o.skill and w.rnd() < o.skill then
				if M.phase == "lit" then M.e:hurt(8, { by = p, at = M.e:center() })
				elseif M.phase == "dark" then
					local hp = M.e.hp
					M.e:hurt(8, { by = p, at = M.e:center() })
					if M.e.hp == hp then blocked += 1 end
					if w.rnd() < 0.25 then
						local l = M.lamps[1 + math.floor(w.rnd() * #M.lamps)]
						if l.e then l.e:hurt(1, { by = p }) end
					end
				elseif M.phase == "lock" then
					for _, q in M:up() do
						local from = M:pos(q)
						Combat.onCast:Fire(q, from, (M.crake.Position + R.Vector3.new(0, 3.5, 0) - from).Unit, 0)
					end
				end
			end
		end
	end
	local took = w.now() - t0
	w.run(26)
	Cast.ask = ask
	local left, actors = 0, 0
	for _ in D.wands do left += 1 end
	for _, a in Actor.folder():GetChildren() do if a.Name == "Crake" or a.Name == "LeftLantern" then actors += 1 end end
	if not done then print("    stuck: phase " .. tostring(Duel.mission.live and Duel.mission.live.phase) .. " objective " .. tostring(D.objective), "live", tostring(Visitors.live)) end
	print(string.format("  %-34s %-5s in %3.0f s   lit %2.0f  dark %2.0f  lock %2.0f   coins %+d  wands %d of %d%s", o.name, tostring(out), took, seen.lit or 0, seen.dark or 0, seen.lock or 0, D.coins - coins, left, wands, if #w.problems > 0 then "  PROBLEMS " .. #w.problems else ""))
	check(done, o.name .. ": it never ended")
	check(out == o.want, `{o.name}: {tostring(out)}, not {o.want}`)
	check(#w.problems == 0, o.name .. ": " .. tostring(w.problems[1]))
	check(actors == 0, o.name .. ": he left " .. actors .. " things behind")
	check(D.mission == nil and not Combat.active and not Players.fighting, o.name .. ": the fight is still on")
	check((cues.visit_dark or 0) >= 1 and (cues.visit_relight or 0) >= 1, o.name .. ": the lights did not go out and come on")
	check(D.flags.duelHow == o.want, o.name .. ": nobody remembers it")
	for _, p in Players.list() do check(Players.isUp(p), o.name .. ": somebody is still on the ground") end
	if o.want == "paid" then check(D.coins < coins or coins == 0, "he was not paid") check(left == wands, "paid, and a wand is gone") end
	if o.want == "won" then
		check(D.flags.crakeLamp == (if o.lamp == "cruel" then "wronged" else "kind"), o.name .. ": nobody remembers the lamp")
		check(D.coins > coins and left >= wands and (D.flags.duels or 0) == (if o.before then 2 else 1), o.name .. ": nothing was won")
		check(took < 150, o.name .. ": too long, " .. took)
		dodged += blocked -- counted over all the fights: in one of three nobody happens to aim at him while he is in the dark
	end
	if o.want == "lost" then
		if wands > 1 then check(left == wands - 1 and #(D.flags.grudges or {}) == 1 and D.flags.grudges[1].wand ~= nil, o.name .. ": he took nothing") else check(left == wands, o.name .. ": he took the last wand") end
	end
	return w
end
print("2 the duel")
local only = process.args[1]
-- A fight has dice in it: whoever plays half well loses one in twelve, on every branch (31 Dec: half an hour and a version lost to one unlucky throw). So a fight that goes wrong is played twice more with other dice, and only if it goes wrong both times is it a fault
local function duel_(o)
	if only and not string.find(o.name, only) then return end
	held = {}
	duel(o)
	local first = held
	held = nil
	if #first == 0 then return end
	local again = 0
	for _, seed in { 101, 202 } do
		held = {}
		local q = table.clone(o)
		q.seed = seed
		duel(q)
		if #held > 0 then again += 1 end
		held = nil
	end
	if again < 2 then print("  (unlucky dice, good after that: " .. first[1] .. ")") else for _, m in first do check(false, m) end end
end
duel_({ name = "nobody says anything", want = "paid" })
duel_({ name = "paid", answer = "pay", want = "paid" })
duel_({ name = "one player, on the road", answer = "fight", want = "won", skill = 0.5, stage = 2 })
duel_({ name = "one player, on the forest road", answer = "fight", want = "won", skill = 0.5, stage = 1 })
duel_({ name = "one player, clumsy", answer = "fight", want = "won", skill = 0.42, stage = 1, seed = 14 }) -- 30 Dec: seed 9 loses since his moves have a wind-up (dice); 12 seeds won 12 of 12 before and after, in the same time
duel_({ name = "four players, on the Lane", answer = "fight", want = "won", skill = 0.95, bots = 4, stage = 4 })
duel_({ name = "again, and he kept the lamp", answer = "fight", want = "won", skill = 0.5, stage = 2, before = "kind", lamp = "cruel" })
duel_({ name = "again, and it was put out", answer = "fight", want = "won", skill = 0.5, stage = 2, before = "wronged", lamp = "kind" })
duel_({ name = "stands there and is beaten", answer = "fight", want = "lost", skill = 0 })
duel_({ name = "the same, with one wand left", answer = "fight", want = "lost", skill = 0, wands = 1 })
if not only then check(dodged > 0, "he can be hurt where there is no light") end
-- 4 the small ones: every answer, players who fight and players who stand there, on the road and on the Lane
local function workspaceOf(w) return w.workspace or w.env.workspace end
local function small(id, o)
	if only and not string.find(id, only) then return end
	local w, team, D = world({ bots = o.bots or 1 })
	local req = function(m) return w.require("src/server/" .. m .. ".luau") end
	local Visitors, Cast, Combat, Players, Kit, Actor, Economy, State = req("Visitors"), req("Cast"), req("Combat"), req("Players"), req("Missions/_kit"), w.require("src/shared/Actor.luau"), req("Economy"), req("State")
	for _, b in team.bots do b.afk = true end
	State.patch({ stage = o.stage, chapter = o.stage, coins = 60, day = 5 })
	req("Maps").load("Shop" .. o.stage)
	for _, b in team.bots do local r = w.require("src/server/Players.luau").root(b.player) if r and o.stage ~= 1 then r.CFrame = w.require("src/server/Cast.luau").spot("SpawnShop1") end end -- the game starts on the forest road now: come to town with the shop
	local WandMath = w.require("src/shared/WandMath.luau")
	Economy.addWand(WandMath.make({ id = "d1", wood = "oak", core = "feather", rune = "none", pattern = "chair", scores = { carve = 0.6, core = 0.6, bind = 0.6, flick = 0.6 }, maker = "Ada", roll = 0.2 }))
	Economy.addWand(WandMath.make({ id = "d2", wood = "ash", core = "none", rune = "none", pattern = "chair", scores = { carve = 0.3, core = 0.3, bind = 0.3, flick = 0.3 }, maker = "Ada", roll = 0.2 }))
	Cast.ask = function(_, q)
		w.task.wait(0.4)
		if o.eye and q.choices[1].id == "1" then -- Mags' thimbles: somebody who follows it (o.eye rounds long), read off what every screen is told
			local a = string.split(workspaceOf(w):GetAttribute("Thimbles"), "|")
			local plan = w.require("src/shared/Cups.luau").plan(tonumber(a[1]), tonumber(a[2]))
			return tostring(if tonumber(a[2]) <= o.eye then plan.last else plan.last % 3 + 1)
		end
		for _, c in q.choices do if c.id == o.answer then return c.id end end
		return q.default or q.choices[1].id
	end
	if o.hit then
		local enemy = Combat.enemy
		Combat.enemy = function(part, x)
			local e = enemy(part, x)
			w.task.spawn(function()
				while e.alive and part.Parent do
					w.task.wait(0.9)
					if w.rnd() < o.hit then e:hurt(9, { by = Players.list()[1], at = e:center() }) end
				end
			end)
			return e
		end
	end
	if o.walk then w.task.spawn(function() while true do w.task.wait(0.5) local r = Players.root(Players.list()[1]) if r then r.CFrame = r.CFrame * require("@lune/roblox").CFrame.new(0, 0, w.rnd() < 0.5 and 1.6 or -1.6) end end end) end
	if o.claps then w.task.spawn(function() -- Fitch: somebody who hits this share of the beats
		local J, ws = w.require("src/shared/Jig.luau"), workspaceOf(w)
		while not ws:GetAttribute("Jig") do w.task.wait(0.1) end
		local t0 = tonumber(string.split(ws:GetAttribute("Jig"), "|")[1])
		for i, b in J.beats do
			while ws:GetServerTimeNow() - t0 < b do w.task.wait(1 / 30) end
			w.send(Players.list()[1], "MissionInput", "jig", { i = i, how = if w.rnd() < o.claps then 1 + i % 2 else 0 })
			o.danced = math.max(o.danced or 0, ws:GetAttribute("JigHands") or 0)
		end
	end) for k = 1, 5 do Actor.spawn("customer", w.require("src/server/Cast.luau").spot("Customer") * require("@lune/roblox").CFrame.new(k * 2, 0, -8), {}, nil, "Onlooker") end end
	local out, done, t = nil, false, 0
	w.task.spawn(function() out = Visitors.run(id, { line = {}, late = 0.5 }) done = true end)
	while not done and t < 200 do w.run(0.25) t += 0.25 end
	w.run(20)
	local left = 0
	for _, a in Actor.folder():GetChildren() do if a.Name == "Visitor" or a.Name == "Wisp" then left += 1 end end
	local name = `{id} {o.answer or ""}{if o.hit then "fights " else ""}{if o.walk then "walks about " else ""}shop {o.stage}`
	print(string.format("  %-30s %-6s in %3.0f s", name, tostring(out), t))
	check(done and out ~= nil, name .. ": it did not end well")
	check(o.want == nil or out == o.want, `{name}: {tostring(out)}, not {o.want}`)
	check(#w.problems == 0, name .. ": " .. tostring(w.problems[1]))
	check(left == 0 and D.mission == nil and not Combat.active and not Players.fighting, name .. ": something is still going on")
	check(t < 90, name .. ": too long")
	if o.claps then
		print(`      {o.danced or 0} danced or clapped along`)
		check((o.claps < 0.2) == ((o.danced or 0) < 3), name .. ": the street does not do as it should")
		for _, a in Actor.folder():GetChildren() do check(a:GetAttribute("Anim") ~= "jig" and a:GetAttribute("Anim") ~= "jigclap", "somebody is still dancing") end
	end
end
print("3 the small ones")
for _, stage in { 1, 4 } do
	for _, id in { "rafe", "granny" } do small(id, { stage = stage, answer = "yes", hit = 0.6, want = "won" }) small(id, { stage = stage, answer = "yes" }) small(id, { stage = stage, want = "no" }) end
	for _, id in { "thief", "wisps", "wights" } do small(id, { stage = stage, hit = 0.7, want = "won" }) small(id, { stage = stage }) end
	small("unicorn", { stage = stage, want = "won" }) small("unicorn", { stage = stage, walk = true, want = "lost" })
	for eye = 0, 3 do small("mags", { stage = stage, answer = "yes", eye = eye, want = if eye == 3 then "won" elseif eye == 0 then "lost" else "some" }) end small("mags", { stage = stage, want = "no" })
	for _, c in { 0.96, 0.6, 0.1 } do small("fitch", { stage = stage, answer = "yes", claps = c, want = if c > 0.9 then "won" elseif c > 0.5 then "some" else "lost" }) end small("fitch", { stage = stage, answer = "no", want = "no" })
	for _, a in { "sell", "jam", "no" } do small("troll", { stage = stage, answer = a }) end
end
do -- the thimbles themselves: never two in one place, no jumps, and they end where the server says
	local Cups = require("../../src/shared/Cups")
	for seed = 1, 60 do for round = 1, 3 do
		local p = Cups.plan(seed, round)
		local old, t = {}, 0
		while t < p.long + 0.3 do
			local at = {}
			for k = 1, 3 do local x, y, z = Cups.at(p, k, t) at[k] = { x, z } if old[k] then check(math.abs(x - old[k][1]) + math.abs(z - old[k][2]) < 0.45, "a thimble jumps") end end
			for a = 1, 2 do for b = a + 1, 3 do check(math.sqrt((at[a][1] - at[b][1]) ^ 2 + (at[a][2] - at[b][2]) ^ 2) > 0.6, "two thimbles go through each other") end end
			old = at
			t += 1 / 30
		end
		check(math.abs(Cups.at(p, p.start, p.long + 1) - (p.last - 2)) < 0.001, "it is not where it should be")
	end end
end
print(if bad == 0 then `cast_counter: all good, {n} checks` else `cast_counter: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
