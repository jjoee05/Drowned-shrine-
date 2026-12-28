--!nocheck
-- lune run tools/tests/away_anomaly [customers per chapter]   Is it fair to hunt the Hushed? Robot shopkeepers of different habits over thousands of customers,
-- a search for shortcuts (one sight that settles it alone), repeats, and what each channel and each extra player is worth. Owner: anomaly.
-- The tables are the audit; the checks under each table are the rules of docs/DESIGN.md that CaseGen and Balance can keep by themselves.
local process = require("@lune/process")
local CaseGen = require("../../src/shared/CaseGen")
local Balance = require("../../src/shared/Balance")
local Items = require("../../src/shared/Items")
local Clues = require("../../src/shared/Story/Clues")
local Covers = require("../../src/shared/Story/Covers")
local N = tonumber(process.args[1]) or 3000
local bad = 0
local function check(ok, msg)
	if not ok then bad += 1 end
	print((if ok then "  ok   " else "  FAIL ") .. msg)
end
local function rngOf(seed)
	local s = seed * 7919 % 2147483647 + 1
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
local function pc(a, b) return if b == 0 then "   -" else string.format("%4.0f", 100 * a / b) end
local CH = { "look", "talk", "papers", "lens", "candle", "records", "bell", "wandtest" }
-- customers in the order a shop would meet them, day after day
local days = {} -- [chapter] = list of cases
for ch = 1, 6 do
	local list, rng, day, memory = {}, rngOf(ch * 101), 1, {}
	while #list < N do
		for i, c in CaseGen.day(rng, ch, day % 60 + 1, ch, Balance.customers(ch, 0), { chapterDay = 3, cat = ch >= 3, memory = memory }) do
			c.place = i
			table.insert(list, c)
		end
		day += 1
	end
	days[ch] = list
end
local function remarks(c, only)
	local n = if c.catHiss and (not only or only.cat) then 1 else 0
	for _, e in c.clues do if not only or only[e.channel] then n += 1 end end
	return n
end
-- 1 habits -------------------------------------------------------------------------------------------------------------------
print(`\n1. HOW OFTEN EACH KIND OF PLAYER IS RIGHT, % of all customers ({N} per chapter)`)
print("   chapter              1    2    3    4    5    6")
local careful = {}
local HABITS = {
	{ "every check, two odd things", function(c) return remarks(c) >= 2 end },
	{ "looks+asks, guards at one", function(c) return remarks(c, { look = true, talk = true }) >= 1 end },
	{ "every check, guards at one", function(c) return remarks(c) >= 1 end },
	{ "sells to everybody", function() return false end },
	{ "only the cat (once bought)", function(c) return remarks(c, { cat = true }) >= 1 end },
}
for _, ch in CH do
	table.insert(HABITS, { "only " .. ch .. ", guards at one", function(c) return remarks(c, { [ch] = true }) >= 1 end, ch })
end
local single = {}
for _, h in HABITS do
	local row, caught, wrong = "", "", ""
	for ch = 1, 6 do
		local right, g, hit, inn, acc = 0, 0, 0, 0, 0
		local usable = not h[3] or CaseGen.channels(ch)[h[3]]
		for _, c in days[ch] do
			local v = h[2](c)
			if v == c.guilty then right += 1 end
			if c.guilty then g += 1 if v then hit += 1 end else inn += 1 if v then acc += 1 end end
		end
		row ..= if usable then " " .. pc(right, #days[ch]) else "    -"
		caught ..= if usable then " " .. pc(hit, g) else "    -"
		wrong ..= if usable then " " .. pc(acc, inn) else "    -"
		if h[1] == HABITS[1][1] then careful[ch] = right / #days[ch] end
		if h[3] and usable and g > 0 and ch >= 3 then -- chapter 2 teaches: looking or asking is enough there
		 single[h[3]] = math.max(single[h[3]] or 0, hit / g) end
	end
	print(string.format("   %-30s%s  | caught%s | accused%s", h[1], row, caught, wrong))
end
for ch = 1, 6 do if careful[ch] < 1 then check(false, `a player who checks everything and waits for two odd things is wrong in chapter {ch}`) end end
local top, which = 0, ""
for k, v in single do if v > top then top, which = v, k end end
check(top <= 0.85, `from chapter 3 no single channel is enough: the best is {which}, {math.floor(top * 100)}% of the Hushed`)
-- 2 shortcuts ----------------------------------------------------------------------------------------------------------------
print("\n2. SHORTCUTS: how sure one sight makes you (% Hushed among the people who show it, chapters 2-6)")
local facts = {}
local function fact(name, c)
	facts[name] = facts[name] or { 0, 0 }
	facts[name][1] += 1
	if c.guilty then facts[name][2] += 1 end
end
local coverWant = {}
for _, cv in Covers.list do coverWant[cv.id] = {} for _, w in cv.wants do coverWant[cv.id][w] = true end end
for ch = 2, 6 do
	for _, c in days[ch] do
		fact("anybody", c)
		if c.place == 1 then fact("first customer of the day", c) end
		if c.want.hush then fact("wants: any of the Hushed's favourites", c) end
		if not coverWant[c.cover][c.want.id] then fact("wants: something their trade never asks for", c) end
		if c.want.id == "undo" then fact("wants: undo", c) end
		if c.budget > Balance.stage[ch].budget * c.want.budgetMul * 1.31 then fact("purse too fat", c) end
		if c.catHiss then fact("the cat hisses", c) end
		for k, v in c.papers do if c.honestPapers[k] ~= v then fact("a real fault in the papers", c) break end end
		for _, e in c.clues do
			fact("remark: " .. e.channel, c)
			if e.tells then fact("sight: " .. e.tells, c) end
		end
	end
end
local names = {}
for k in facts do table.insert(names, k) end
table.sort(names)
for _, k in names do print(string.format("   %-46s %s   of %5d", k, pc(facts[k][2], facts[k][1]), facts[k][1])) end
local function surely(k, most) local f = facts[k] check(f == nil or f[2] / f[1] <= most, `"{k}" is no proof (at most {math.floor(most * 100)}%)`) end
surely("wants: any of the Hushed's favourites", 0.62)
surely("wants: something their trade never asks for", 0.62)
surely("wants: undo", 0.7)
surely("sight: Gloves", 0.9)
surely("sight: SmellSmoke", 0.9)
surely("sight: FrostBreath", 0.9)
surely("sight: MothCloak", 0.9)
surely("purse too fat", 0.75)
surely("the cat hisses", 0.7)
-- 3 channels -----------------------------------------------------------------------------------------------------------------
print("\n3. WHAT EACH CHANNEL IS WORTH: % of the Hushed it says something about / % who could not be reasoned out without it")
for _, k in CH do
	local a, b = "", ""
	for ch = 2, 6 do
		local g, has, need = 0, 0, 0
		if CaseGen.channels(ch)[k] then
			for _, c in days[ch] do
				if c.guilty then
					g += 1
					local h = false
					for _, e in c.clues do if e.channel == k then h = true end end
					if h then has += 1 if #c.clues - 1 < 2 then need += 1 end end
				end
			end
		end
		a ..= " " .. pc(has, g)
		b ..= " " .. pc(need, g)
	end
	print(string.format("   %-10s ch2-6%s   |%s", k, a, b))
end
-- 4 friends ------------------------------------------------------------------------------------------------------------------
print("\n4. TALKING: % of the Hushed that no single player could settle from what they alone were shown")
local talk = {}
for _, players in { 2, 4 } do
	local row, rng = "", rngOf(77)
	for ch = 2, 6 do
		local g, need = 0, 0
		for _, c in days[ch] do
			if c.guilty then
				g += 1
				local seen = {}
				for p = 1, players do seen[p] = 0 end
				for _, e in c.clues do
					local who = math.floor(rng() * players) + 1
					for p = 1, players do if not e.private or p == who then seen[p] += 1 end end
				end
				local most = 0
				for _, n in seen do most = math.max(most, n) end
				if most < 2 then need += 1 end
			end
		end
		talk[players .. "_" .. ch] = need / g
		row ..= " " .. pc(need, g)
	end
	print(`   {players} players ch2-6{row}`)
end
check(talk["2_6"] >= talk["2_2"], "the need to talk grows with the chapters")
-- 5 repeats ------------------------------------------------------------------------------------------------------------------
print("\n5. REPEATS within 20 customers: same trade again / same remark again (average)")
local worstSame, again, shopDays = 0, 0, 0
for ch = 1, 6 do
	local tr, cl, w = 0, 0, 0
	for i = 1, #days[ch] - 19, 20 do
		w += 1
		local a, b = {}, {}
		for k = i, i + 19 do
			local c = days[ch][k]
			if a[c.cover] then tr += 1 end
			a[c.cover] = true
			for _, e in c.clues do
				local id = e.id .. tostring(c.guilty)
				if b[id] then cl += 1 end
				b[id] = true
			end
		end
	end
	print(string.format("   chapter %d   trades %4.1f   remarks %4.1f", ch, tr / w, cl / w))
	-- nobody of the same trade twice in one day, no remark twice in one day
	local per, k = Balance.customers(ch, 0), 1
	while k + per - 1 <= #days[ch] do
		local a, b = {}, {}
		for j = k, k + per - 1 do
			local c = days[ch][j]
			if a[c.cover] then worstSame += 1 end
			a[c.cover] = true
			for _, e in c.clues do if b[e.id] and ch >= 3 then again += 1 end b[e.id] = true end
		end
		k += per
		if ch >= 3 then shopDays += 1 end
	end
end
check(worstSame == 0, `no trade twice in one day ({worstSame})`)
check(again / shopDays < 0.05, `from chapter 3 a remark comes twice in one day on fewer than 1 day in 20 ({again} of {shopDays})`)
-- 6 rules of DESIGN.md -------------------------------------------------------------------------------------------------------
print("\n6. RULES")
local size, last = {}, 0
for ch = 2, 6 do
	local row, open, n = Balance.stage[ch], CaseGen.channels(ch), 0
	for _, c in Clues.list do if open[c.channel] and c.chapter <= ch and c.strength >= row.strength[1] and c.strength <= row.strength[2] then n += 1 end end
	size[ch] = n
	check(n >= last, `chapter {ch}: {n} different clues can turn up (pools grow, never shrink)`)
	last = n
end
local odd = { slip = 0, face = 0, tall = 0, sweep = 0 }
for ch = 2, 6 do
	for _, c in days[ch] do
		local g = c.look.groups or {}
		for _, e in c.clues do
			if e.id == "records_sameface" and c.guilty and c.vars.age > 40 then odd.face += 1 end
			if e.id == "records_wrongman" and c.guilty and g.body == "tall" then odd.tall += 1 end
			if e.id == "look_scorch" and not c.guilty and c.cover ~= "sweep" then odd.sweep += 1 end
			if e.id == "talk_slip" and c.guilty and string.find(e.why, "Forty years", 1, true) and (c.vars.age >= 58 or c.papers.age == "") then odd.slip += 1 end
		end
	end
end
check(odd.slip == 0, `"forty years at it" is only said by somebody too young for it ({odd.slip})`)
check(odd.face == 0, `"not a day over thirty" is only said of somebody whose papers allow it ({odd.face})`)
check(odd.tall == 0, `"the book says tall, this one is not" is never said of a tall customer ({odd.tall})`)
check(odd.sweep == 0, `only a chimney sweep has a chimney sweep's excuse ({odd.sweep})`)
-- a careful single player with every tool: is there time to read and think before the customer walks out?
for ch = 2, 6 do
	local cost, busy = 4 * 0.05, 4 * (2.2 + 5) -- four questions: the server's pause plus five seconds to read
	for _, t in Items.tools do if t.stage <= ch then cost += t.patience busy += 2 + 6 end end
	local spare = (1 - cost) * Balance.time.patience - busy
	check(spare >= 20, string.format("shop %d: after every check a lone player has %d seconds left to decide", ch, math.floor(spare)))
end
-- the shop's memory is plain data (it goes into the save) and stays small
local mem = {}
for d = 1, 30 do CaseGen.day(rngOf(d), 6, d, 6, 8, { memory = mem }) end
check(#(mem.covers or {}) <= 40 and #(mem.clues or {}) <= 40 and #(mem.covers or {}) > 0, "memory of recent customers is kept and stays small")
print(if bad == 0 then "\nANOMALY OK" else `\nANOMALY FAILED ({bad})`)
process.exit(if bad == 0 then 0 else 1)
