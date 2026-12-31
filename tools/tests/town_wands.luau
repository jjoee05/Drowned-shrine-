--!nocheck
-- lune run tools/tests/town_wands : who bought a wand comes past again with it in his hand and uses it near a player (server/Town); nobody walks about twice. Owner: cast
local process = require("@lune/process")
local Mock = require("./mock")
local Bots = require("./core_bots")
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("  FAIL " .. m) end end
for _, stage in { 1, 4 } do
	local w = Mock.new({ seed = 5, modules = Bots.missions(nil, 1), quiet = false })
	w.boot()
	local team = Bots.team()
	Bots.add(w, team, "Ada", { skill = 0.8 })
	local req = function(m) return w.require("src/server/" .. m .. ".luau") end
	local State, Players, Actor, Maps, Cast = req("State"), req("Players"), w.require("src/shared/Actor.luau"), req("Maps"), req("Cast")
	local D = State.data
	local t = 0
	while not (D.phase == "Day" and D.day >= 1) and t < 1500 do w.run(1) t += 1 end
	for _, b in team.bots do b.afk = true end
	local recs = {}
	for i, q in { { "bess", 82 }, { "wat", 65 }, { "dora", 40 }, { "silas", 12 } } do recs[i] = { day = 1, name = q[1], look = { person = q[1] }, wand = "Old Crooked", outcome = "sold", model = "wand_oak", grade = q[2] } end
	State.patch({ stage = stage, chapter = stage, day = 5, records = recs })
	Maps.load("Shop" .. stage)
	if stage >= 3 then Maps.load("Street") end
	local seen, twice, most, near, far = {}, 0, 0, 0, 0
	for _ = 1, 1600 do
		w.run(0.25)
		if D.phase ~= "Day" then State.patch({ phase = "Day" }) end
		local who, held = {}, 0
		local pair = {}
		for _, a in Actor.folder():GetChildren() do if a:GetAttribute("With") then table.insert(pair, a.Position) end end
		if #pair == 2 then if (pair[1] - pair[2]).Magnitude < 3.6 then near += 1 else far += 1 end end
		for _, a in Actor.folder():GetChildren() do
			local p = string.match(a:GetAttribute("Look") or "", '"person":"([%w_]+)"')
			if p and who[p] and (a.Name == "Passer" or who[p] == "Passer") then twice += 1 end
			if p then who[p] = a.Name end
			if a.Name == "Passer" and a:GetAttribute("Holding") then
				held += 1
				local r = Players.root(Players.list()[1])
				if r then r.CFrame = a.CFrame * require("@lune/roblox").CFrame.new(0, 3, -7) end
				if a:GetAttribute("Anim") == "flick" then seen[p] = true end
			end
		end
		most = math.max(most, held)
	end
	local n = 0
	for _ in seen do n += 1 end
	print(`  stage {stage}: {n} of 4 came back with their wand and used it, at most {most} at once, twice in the street {twice}`)
	if stage > 1 then
		print(`  two together: {near} times side by side, {far} times not`)
		check(near > 60 and far < near * 0.08, "a couple loses each other")
	end
	check(n >= 2, "nobody comes back with his wand")
	check(twice == 0, "the same person twice: " .. twice)
	do -- the queue watches somebody practise: three sent back, a spoon, and nothing at all at night
		local Combat, Economy = req("Combat"), req("Economy")
		local pl = Players.list()[1]
		local at = Players.root(pl).Position
		local crowd = {}
		for k = 1, 5 do crowd[k] = Actor.spawn("customer", require("@lune/roblox").CFrame.new(at + require("@lune/roblox").Vector3.new(k * 2, -3, 9)), {}, nil, "Onlooker") end
		local function doing(...) local n = 0 for _, a in crowd do if table.find({ ... }, a:GetAttribute("Anim")) then n += 1 end end return n end
		local function still() for _, a in crowd do a:SetAttribute("Anim", "idle") end end
		local boons = 0
		local was = Economy.boon
		Economy.boon = function(k, v) boons += 1 return was(k, v) end
		State.patch({ phase = "Day" })
		Combat.active = true
		w.run(1)
		local clapped = 0
		for k = 1, 3 do Combat.onParry:Fire(pl) w.run(0.9) clapped += doing("clap", "cheer") still() end
		local info = Players.info(pl)
		info.hp = 100 w.run(0.6) info.hp = 95 w.run(1.2)
		local laughed = doing("laugh", "startle")
		still()
		State.patch({ phase = "Night" })
		Combat.onParry:Fire(pl) w.run(1)
		print(`  practising: {clapped} claps for three blows sent back, {laughed} laugh at the spoon, {boons} better day, at night {doing("clap", "cheer")}`)
		check(clapped >= 7 and laughed >= 2 and boons == 1 and doing("clap", "cheer") == 0, "the queue does not watch as it should")
		Combat.active = false
		Economy.boon = was
	end
	check(#w.problems == 0, tostring(w.problems[1]))
end
print(if bad == 0 then "TOWN WANDS OK" else `TOWN WANDS {bad} FAILED`)
process.exit(if bad == 0 then 0 else 1)
