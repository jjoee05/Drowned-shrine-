--!nocheck
-- lune run tools/tests/cast_counter     the people at the counter, on the real server with robot players: all 26 counter scenes with every answer and with none, what the shop remembers of somebody,
-- and the duel with Isidor Crake: paid off, won, lost, with nobody at the counter, on the road and on the Lane, one player and four. Owner: cast.
local process = require("@lune/process")
local Mock = require("./mock")
local Bots = require("./core_bots")
local bad, n = 0, 0
local function check(ok, msg)
	n += 1
	if not ok then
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
		check(Deeds.list[r.deed] ~= nil, r.id .. " has no scene " .. r.deed)
		for stage = 1, 6, 5 do
			for k = 0, 4 do
				pickN = k
				State.patch({ stage = stage, chapter = stage, coins = if k == 3 then 0 else 40 })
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
				if r.deed ~= "candle" then for _, x in Actor.folder():GetChildren() do check(x.Name ~= "Thing", r.deed .. " left something on the counter") end end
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
	for id in table.clone(D.wands) do Economy.removeWand(id) end
	for i = 1, o.wands or 2 do Economy.addWand(WandMath.make({ id = "d" .. i, wood = "oak", core = "feather", rune = "none", pattern = "chair", scores = { carve = 0.3 * i, core = 0.3 * i, bind = 0.3 * i, flick = 0.3 * i }, maker = "Ada", roll = 0.2 })) end
	local ask = Cast.ask
	Cast.ask = function(_, q)
		w.task.wait(0.5)
		return if o.answer then o.answer else q.default
	end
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
		check(D.coins > coins and left >= wands and (D.flags.duels or 0) == 1, o.name .. ": nothing was won")
		check(took < 150, o.name .. ": too long, " .. took)
		check(blocked > 0, o.name .. ": he can be hurt where there is no light")
	end
	if o.want == "lost" then
		if wands > 1 then check(left == wands - 1 and #(D.flags.grudges or {}) == 1 and D.flags.grudges[1].wand ~= nil, o.name .. ": he took nothing") else check(left == wands, o.name .. ": he took the last wand") end
	end
	return w
end
print("2 the duel")
local only = process.args[1]
local function duel_(o) if not only or string.find(o.name, only) then duel(o) end end
duel_({ name = "nobody says anything", want = "paid" })
duel_({ name = "paid", answer = "pay", want = "paid" })
duel_({ name = "one player, on the road", answer = "fight", want = "won", skill = 0.5, stage = 2 })
duel_({ name = "one player, on the forest road", answer = "fight", want = "won", skill = 0.5, stage = 1 })
duel_({ name = "one player, clumsy", answer = "fight", want = "won", skill = 0.32, stage = 1, seed = 9 })
duel_({ name = "four players, on the Lane", answer = "fight", want = "won", skill = 0.95, bots = 4, stage = 4 })
duel_({ name = "stands there and is beaten", answer = "fight", want = "lost", skill = 0 })
duel_({ name = "the same, with one wand left", answer = "fight", want = "lost", skill = 0, wands = 1 })
print(if bad == 0 then `cast_counter: all good, {n} checks` else `cast_counter: {bad} of {n} FAILED`)
process.exit(if bad == 0 then 0 else 1)
