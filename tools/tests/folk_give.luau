--!nocheck
-- lune run tools/tests/folk_give : GIVING A WAND on the real server: one press, they take it, they pay at once, no screen and no haggling; four at the counter at once; the wrong wand comes back; the client's swapping and tapping. Owner: characters.
local Mock, fs, luau, R = require("./mock"), require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
-- ── the client's half, pure ──
local src = fs.readFile("src/client/FolkGive.luau")
local env = setmetatable({ game = { GetService = function() return { WaitForChild = function() return setmetatable({}, { __index = function() return 0 end }) end } end }, require = function() return {} end, Vector2 = R.Vector2 }, { __index = getfenv() })
local Give = luau.load(src, { debugName = "FolkGive", environment = env })()
local wands = { a = { grade = 50 }, b = { grade = 80 }, c = { grade = 80 }, d = { grade = 10 } }
local l, at = Give.order(wands, { ["1"] = { wandId = "c" }, ["2"] = { wandId = "a" } }, "c", 1)
check(#l == 3 and l[1].id == "b" and l[2].id == "c" and l[3].id == "d" and at == 2, "the wands go round in order and skip what another player holds")
local V = R.Vector2.new
check(Give.near(V(500, 600), V(500, 200), V(540, 380)) < 0.24, "a finger on the coat is a finger on the person") check(Give.near(V(500, 600), V(500, 200), V(760, 380)) > 0.24, "a finger beside them is not")
-- ── the server's half ──
local Bots = require("./core_bots")
local S = Mock.new({ seed = 5, modules = Bots.missions(nil, 0.85), quiet = true })
local names, text = {}, fs.readFile("src/server/Customers.luau")
for _, w in { "HaggleMove", '"Haggle"', "HAGGLE" } do check(not string.find(text, w, 1, true), "there is still haggling: " .. w) end
for _, w in { "GiveWand", "Customers.given:Fire", "Prompt.make" } do check(string.find(text, w, 1, true), "missing: " .. w) end
S.boot()
local team = Bots.team()
for i = 1, 4 do Bots.add(S, team, ({ "Ada", "Ben", "Cy", "Di" })[i], { skill = 0.9 }) end
local M = function(k) return S.require("src/" .. k .. ".luau") end
local D, State, Customers, Players, WandMath, Economy, Actor = M("server/State").data, M("server/State"), M("server/Customers"), M("server/Players"), M("shared/WandMath"), M("server/Economy"), M("shared/Actor")
local t = 0
while not (D.phase == "Day" and D.day >= 2) and t < 4000 do S.run(1) t += 1 end
for _, b in team.bots do b.afk = true end
local function talking(limit)
	local q = 0
	while q < (limit or 90) do
		local c = Customers.current()
		if c and c.stage == "talking" then return c end
		S.run(0.25)
		q += 0.25
	end
	return nil
end
local ps = {}
for _, b in team.bots do table.insert(ps, b.player) end
for id in D.wands do Economy.removeWand(id) end
local function make(want, good) -- a wand that suits, or the worst that can be made
	local best, bv
	for _, wood in { "ash", "oak", "willow", "birch", "twig", "yew", "holly", "hazel" } do
		for _, core in { "none", "feather", "whisker", "rope" } do
			local ok, w = pcall(WandMath.make, { id = Economy.wandId(), wood = wood, core = core, rune = "none", pattern = "twig", scores = { carve = 0.8, core = 0.8, bind = 0.8, flick = 0.8 }, maker = "test", roll = 0.5 })
			if ok and w then
				local m = WandMath.match(w, want)
				if not bv or (if good then m > bv else m < bv) then best, bv = w, m end
			end
		end
	end
	Economy.addWand(best)
	return best, bv
end
local heard = {}
Customers.given:Connect(function(player, actor, wand, m) table.insert(heard, { player, actor, wand, m, S.now() }) end)
-- 1 the right wand, four people pressing at once
local c = talking()
check(c ~= nil, "nobody came to the counter")
if c then
	c.patience = 1
	make(c.case.want, false) -- one stays on the shelf: with nothing left to sell the day is over, and nobody else comes (server/Customers, sold out)
	local w = make(c.case.want, true)
	for _, p in ps do Players.equip(p, nil) end
	check(Players.equip(ps[2], w.id), "she cannot take it up")
	S.run(1.2)
	local a = c.e.actor
	local at = a:FindFirstChild("GiveWand")
	local prompt = at and at:FindFirstChild("GiveWand")
	check(prompt and prompt.Enabled, "nothing to press on the customer")
	check(a:GetAttribute("Wants") == c.case.want.text, "what they want is not over them")
	local coins, held = D.coins, a:GetAttribute("Holding")
	check(held == nil, "they hold something before it is given")
	local t0 = S.now()
	for i, p in { ps[2], ps[1], ps[3], ps[4] } do prompt.Triggered:Fire(p) end
	S.run(0.3) check(a:GetAttribute("Anim") == "take" and a:GetAttribute("Holding") == nil, "the hand comes first, then the wand")
	S.run(0.7) check(a:GetAttribute("Holding") ~= nil, "the wand is not in their hand") check(#heard == 1 and heard[1][1] == ps[2] and heard[1][3] == w, "Customers.given was fired " .. #heard .. " times")
	local q = 0
	while D.coins == coins and q < 12 do S.run(0.1) q += 0.1 end
	local took = S.now() - t0
	check(D.coins > coins, "they never paid")
	check(took < 4, `paid only after {took} s`) check(D.wands[w.id] == nil, "the wand is still ours") check(a:GetAttribute("Holding") ~= nil, "they left without it")
	print(`  one press to the money: {string.format("%.1f", took)} s, {D.coins - coins} coins`)
end
-- 2 the wrong wand comes back, and is not taken twice
local spare = make(c and c.case.want or {}, true) -- a shop that has sold its last wand shuts early (SOLD OUT); this one has another on the shelf
S.run(6)
c = talking()
Economy.removeWand(spare.id)
if check(c ~= nil, "nobody else came") or c then
	c.patience = 1
	c.case.want.aff = { care = 1, power = -1, precision = 1, luck = 0, nature = 0 }
	local w, m = make(c.case.want, false)
	Players.equip(ps[1], w.id) S.run(1.2)
	local a, coins, had = c.e.actor, D.coins, #heard
	Customers.give(ps[1]) S.run(9)
	if m < 0.3 then
		check(D.wands[w.id] ~= nil and D.coins == coins, "the wrong wand was bought") check(a:GetAttribute("Holding") == nil, "they keep the wrong wand in their hand") check(Players.wandOf(ps[1]) == w, "it did not come back to the hand it came from")
		check(Customers.give(ps[1]) == false and #heard == had + 1, "they take the same wrong wand twice")
	else print("  (no wand bad enough: match " .. m .. ")") end
	-- 3 nothing in the hand
	for id in D.wands do Economy.removeWand(id) end
	check(Customers.give(ps[3]) == false, "gave a wand that is not there")
end
for _, p in S.problems do print("  problem: " .. tostring(p)) end
check(#S.problems == 0, #S.problems .. " problems on the server")
print(if bad == 0 then `FOLK GIVE OK ({n} checks)` else `{bad} of {n} FAILED`)
if bad > 0 then require("@lune/process").exit(1) end
