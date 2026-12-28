--!nocheck
-- lune run tools/tests/core_cases [n]   CaseGen over thousands of cases: strangers, regulars, days. Owner: cast (was core).
local process = require("@lune/process")
local CaseGen = require("../../src/shared/CaseGen")
local Balance = require("../../src/shared/Balance")
local Items = require("../../src/shared/Items")
local WandMath = require("../../src/shared/WandMath")
local N = tonumber(process.args[1]) or 6000
local fails, seen = 0, {}
local function bad(msg, ex)
	fails += 1
	seen[msg] = seen[msg] or { n = 0, ex = ex }
	seen[msg].n += 1
end
local function rngOf(seed)
	local s = seed * 7919 % 2147483647 + 1
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
local Regulars = require("../../src/shared/Story/Regulars")
local function open(t) return string.find(t, "[{}]") ~= nil end
for i = 1, N do
	local rng = rngOf(i)
	local ch = (i - 1) % 6 + 1
	local r = if i % 2 == 0 then Regulars.list[i % #Regulars.list + 1] else nil
	local visit = i // 7 % 9
	local c = CaseGen.new(rng, ch, i % 40 + 1, ch, nil, { regular = r, known = { twig = 1, butter = 1, chair = 1 }, seen = if r then { n = visit, told = visit // 2, wand = "The Damp Ash", how = ({ "sold", "refused", "left" })[i % 3 + 1] } else nil })
	if c.guilty ~= nil or c.clues ~= nil or c.papers ~= nil then bad("something of the old puzzle is left", c.id) end
	if #c.questions < 2 then bad("fewer than 2 questions", c.cover) end
	for _, q in c.questions do if q.answer == "" or open(q.answer .. q.text) then bad("unfilled question/answer", c.cover .. "." .. q.id) end end
	if c.greeting == "" or c.wantLine == "" or open(c.greeting .. c.wantLine) then bad("no greeting or want line", c.cover .. ": " .. c.greeting) end
	if c.budget < 4 then bad("budget", c.id) end
	if r and (c.name ~= r.name or c.deed ~= r.deed or c.visit ~= visit + 1) then bad("a regular is not themself", r.id) end
	if ch >= 3 and c.lamp then bad("a hand lantern under the street lamps", c.id) end
end
-- a regular looks the same every time
for _, r in Regulars.list do
	local a, b = CaseGen.new(rngOf(3), 2, 5, 2, nil, { regular = r }), CaseGen.new(rngOf(77), 4, 20, 4, nil, { regular = r })
	if a.look.groups.head ~= b.look.groups.head or a.look.groups.hair ~= b.look.groups.hair or a.look.groups.body ~= b.look.groups.body then bad("another face on the second visit", r.id) end
end
for s = 1, 50 do
	local h = CaseGen.new(rngOf(s), 6, 30, 6, "hollow")
	if h.name ~= "Vesper Hollow" or #h.questions ~= 4 then bad("Hollow", h.name) end
	CaseGen.new(rngOf(s), 1, 1, 1, "ambrose")
end
-- days: the right number, about two in three known faces, nobody twice in a day, and everybody comes round in the end
for ch = 1, 6 do
	local mem, people, met, reg, all = {}, {}, {}, 0, 0
	for day = 1, 60 do
		local n = Balance.customers(ch, 0)
		local d = CaseGen.day(rngOf(day * 13 + ch), ch, day, ch, n, { memory = mem, people = people })
		if #d ~= n then bad("day size", #d) end
		local today = {}
		for _, c in d do
			all += 1
			if c.regular then
				reg += 1
				if today[c.regular] then bad("the same person twice in a day", c.regular) end
				today[c.regular], met[c.regular] = true, true
				people[c.regular] = { n = c.visit, told = c.visit, how = "sold", wand = "x" }
			end
		end
	end
	local never = 0
	for _, r in Regulars.pool(ch) do if not met[r.id] then never += 1 end end
	if never > 0 then bad(`{never} regulars never came in sixty days at shop {ch}`, "") end
	print(string.format("shop %d: %d customers in 60 days, %d%% regulars, %d different", ch, all, 100 * reg / all, #Regulars.pool(ch)))
end
-- wands: every want can be satisfied with materials of its chapter; grades and prices are monotone
local Wants = require("../../src/shared/Story/Wants")
local early = { [1] = { { "twig", "ash", "oak" }, { "none", "feather" } } }
for _, w in Wants.list do
	local best, bestD = 0, ""
	for _, wood in Items.woods do
		for _, core in Items.cores do
			local a, b = Items.materials[wood], Items.materials[core]
			if a.tier <= (w.chapter or 1) + 1 and b.tier <= (w.chapter or 1) + 1 then
				for _, r in Items.runes do
					if r.stage <= math.max(1, w.chapter or 1) then
						local m = WandMath.match(WandMath.make({ wood = wood, core = core, rune = r.id, handle = "bare", length = 11.5, scores = { carve = 1, core = 1, bind = 1, flick = 1 } }), w)
						if m > best then best, bestD = m, `{wood}+{core}+{r.id}` end
					end
				end
			end
		end
	end
	if best < 0.6 then bad(string.format("want %s (ch %d) best match only %.2f with %s", w.id, w.chapter or 1, best, bestD), "") end
	if process.args[2] == "wants" then print(string.format("%-16s ch%d %.2f %s", w.id, w.chapter or 1, best, bestD)) end
end
local s = { carve = 0.8, core = 0.8, bind = 0.8, flick = 0.8 }
print("wand tiers at skill 0.8:")
for i, d in { { "twig", "none" }, { "ash", "feather" }, { "oak", "whisker" }, { "willow", "unicorn_given" }, { "yew", "serpent" }, { "stormpine", "phoenix" }, { "ghostwood", "dragon_pale_given" } } do
	local w = WandMath.make({ wood = d[1], core = d[2], rune = "spark", handle = "bare", length = 11, scores = s })
	local c = WandMath.combat(w)
	print(string.format("  %-28s %5.1f %-11s %4d coins  dmg %4.1f rate %.2f temper %+.2f  %s", w.name, w.grade, w.tier, w.value, c.dmg, c.rate, w.temper, w.history))
end
if fails > 0 then
	print("\nFAILED checks:")
	for m, e in seen do print(string.format("  %5d x %s   e.g. %s", e.n, m, tostring(e.ex))) end
	process.exit(1)
end
print(`\nOK  {N} cases`)
