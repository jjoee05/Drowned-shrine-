--!nocheck
-- lune run tools/tests/day_letter : THE FORGED ORDER on the real server, three times: the wand is sold, the letter is torn, he waits for nothing. It comes once, on the second morning in town; nobody loses reputation for tearing it; the Constable comes the day after
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
for _, how in { "sold", "torn", "left" } do
	local S = Mock.new({ seed = 3, modules = Bots.missions(nil, 0.85), quiet = true })
	S.boot()
	local team = Bots.team()
	Bots.add(S, team, "Ada", { skill = 0.9 })
	local M = function(k) return S.require("src/" .. k .. ".luau") end
	local D, Customers, Economy, WandMath, Letter = M("server/State").data, M("server/Customers"), M("server/Economy"), M("shared/WandMath"), M("shared/DayLetter")
	local t = 0
	while D.flags.forged == nil and t < 9000 do S.run(1) t += 1 end
	check(D.flags.forged == "here" and D.order and D.order.forged, how .. ": the letter never came")
	check(D.stage == 2 and D.flags.chapterDay >= 2, `{how}: it came in chapter {D.chapter}, shop {D.stage}, day {D.flags.chapterDay}`)
	for _, b in team.bots do b.afk = true end
	local me = team.bots[1].player
	local function prompt() for _, x in S.workspace:GetDescendants() do if x.ClassName == "ProximityPrompt" and x.Name == "Do_letter" and x.Enabled then return x end end end
	S.run(1)
	local p = prompt()
	check(p and p.ActionText == "Read", how .. ": it cannot be read")
	if p then p.Triggered:Fire(me) end
	S.run(1)
	check(D.flags.letterRead == true, how .. ": reading is not remembered")
	for _, b in team.bots do b.afk = false end
	t = 0
	while not (Customers.current() and Customers.current().case.forged and D.flags.forgedMan) and t < 900 do S.run(0.5) t += 0.5 end
	local c = Customers.current()
	check(c and c.case.forged, how .. ": nobody came for it")
	for _, b in team.bots do b.afk = true end
	local rep, coins = D.rep, D.coins
	if how == "torn" then
		p = prompt()
		check(p and p.ActionText == "Tear it up", "it cannot be torn")
		if p then p.Triggered:Fire(me) end
	elseif how == "sold" then
		local best, hi = nil, -1
		for _, wood in { "ash", "oak", "willow", "birch" } do for _, core in { "none", "feather", "whisker", "rope" } do
			local ok, w = pcall(WandMath.make, { id = Economy.wandId(), wood = wood, core = core, rune = "none", pattern = "twig", scores = { carve = 0.8, core = 0.8, bind = 0.8, flick = 0.8 }, maker = "Ada", day = 1, roll = 0.5 })
			local m = if ok and w then WandMath.match(w, c.case.want) else -1
			if m > hi then hi, best = m, w end
		end end
		print(string.format("the best plain wand for him: %s and %s, fits %.2f, grade %d (needs %d)", best.wood, best.core, hi, best.grade, D.order.minGrade))
		Economy.addWand(best)
		Customers.give(me, best.id)
	else
		c.patience = 0
	end
	t = 0
	local function open_() return D.order and D.order.forged end
	while D.flags.forged == "here" or open_() do S.run(0.5) t += 0.5 if how ~= "torn" and how ~= "sold" and Customers.current() == c then c.patience = 0 end if t > 90 then break end end
	S.run(3)
	check(D.flags.forged == how, `{how}: it ended {tostring(D.flags.forged)}`)
	check(not open_() and D.flags.orderWaits == nil, how .. ": the order is still open")
	check(D.rep >= rep, `{how}: it cost reputation ({rep} to {D.rep})`)
	if how == "sold" then check(D.coins > coins, "he did not pay") end
	check(prompt() == nil, how .. ": there is still something to press")
	for _, b in team.bots do b.afk = false end
	t = 0
	while not D.flags["seen_forged_" .. how] and t < 3000 do S.run(1) t += 1 end
	check(D.flags["seen_forged_" .. how] == true, how .. ": the Constable never came")
	S.run(20)
	if how == "torn" then check(D.flags.forgedPaid == true, "the Watch forgot the sock") end
	print(`{how}: ok`)
end
print(if bad == 0 then `day_letter: all good ({n} checks)` else `day_letter: {bad} of {n} wrong`)
if bad > 0 then require("@lune/process").exit(1) end
