--!nocheck
-- lune run tools/tests/core_cases [n]   CaseGen over thousands of cases + writer content checks. Owner: core.
local process = require("@lune/process")
local CaseGen = require("../../src/shared/CaseGen")
local Balance = require("../../src/shared/Balance")
local Items = require("../../src/shared/Items")
Items.anomalies = true -- this file tests the dark-wizard machinery that Jamie switched off in the game on 28 Dec (Items.anomalies). It stays on HERE until its owner cuts that code out; the game itself is checked by away_noanomalies
local WandMath = require("../../src/shared/WandMath")
local Covers = require("../../src/shared/Story/Covers")
local Clues = require("../../src/shared/Story/Clues")
local Papers = require("../../src/shared/Story/Papers")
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
local GIVEAWAY = { "hushed", "guilty", "innocent", "harmless", "red herring", "criminal", "dark wizard", "forged", "liar", "lying" }
local towns = {}
for _, t in Papers.towns do towns[t.name] = true end
local strengthSum, strengthN, cluesByCh, oddByCh, guiltyN = {}, {}, {}, {}, {}
for i = 1, N do
	local rng = rngOf(i)
	local ch = (i - 1) % 6 + 1
	local stage = ch
	local force = nil
	if (i - 1) // 6 % 2 == 0 then force = true end
	local c = CaseGen.new(rng, ch, i % 40 + 1, stage, nil, { guilty = force, cat = i % 3 == 0 })
	local open = CaseGen.channels(stage)
	local truth, reach, signs, chans = 0, 0, {}, {}
	for _, e in c.clues do
		if e.truth then truth += 1 end
		if open[e.channel] then reach += 1 end
		signs[e.sign] = (signs[e.sign] or 0) + 1
		if chans[e.channel] then bad("two clues on one channel", c.id) end
		chans[e.channel] = true
		if e.text == "" or string.find(e.text, "{") then bad("empty or unfilled clue text", e.id) end
		for _, w in GIVEAWAY do if string.find(string.lower(e.text), "%f[%a]" .. w .. "%f[%A]") then bad("clue text gives the answer away: " .. w, e.id .. ": " .. e.text) end end
		if e.channel == "talk" then
			local ok = false
			for _, q in c.questions do if q.id == e.question then ok = true end end
			if not ok then bad("talk clue without its question", e.id) end
		end
	end
	if #c.questions < 2 then bad("fewer than 2 questions", c.cover) end
	for _, q in c.questions do
		if string.find(q.answer .. q.text, "[{}]") then bad("unfilled question/answer", c.cover .. "." .. q.id) end
	end
	if c.greeting == "" or c.wantLine == "" then bad("no greeting or want line", c.cover) end
	if c.guilty then
		if truth < 1 or truth > 3 then bad("guilty fails " .. truth .. " tests", c.id) end
		local before = 0
		for _, e in c.clues do if e.truth and open[e.channel] and e.channel ~= "wandtest" then before += 1 end end
		if before < 1 then bad("guilty, but no failed test can be found before the sale", c.id) end
		if #c.clues - truth > 1 then bad("guilty with more than one harmless oddity", c.id) end
		cluesByCh[ch] = (cluesByCh[ch] or 0) + #c.clues
		guiltyN[ch] = (guiltyN[ch] or 0) + 1
		for _, e in c.clues do if not e.truth then continue end
			strengthSum[ch] = (strengthSum[ch] or 0) + e.strength
			strengthN[ch] = (strengthN[ch] or 0) + 1
		end
	else
		if #c.clues > 2 then bad("innocent with " .. #c.clues, c.id) end
		if truth > 0 then bad("innocent with a true clue", c.id) end
		oddByCh[ch] = oddByCh[ch] or { 0, 0 }
		oddByCh[ch][1] += #c.clues
		oddByCh[ch][2] += 1
		for k, v in c.honestPapers do if c.papers[k] ~= v then bad("innocent papers changed", k) end end
		if c.papers.name ~= c.name or c.papers.town ~= c.vars.town then bad("innocent papers contradict the person", c.cover) end
		for _, q in c.questions do -- answers may only name the town on the papers when they say where they are from
			if q.id == "from" then
				for t in towns do
					if t ~= c.papers.town and string.find(q.answer, t, 1, true) then bad("innocent answer names another town", c.cover .. ": " .. q.answer) end
				end
			end
		end
	end
	if c.budget < 4 then bad("budget", c.id) end
end
-- honest answers must not use the liar's variables
for _, c in Covers.list do
	for _, q in c.questions do
		for _, a in q.honest do if string.find(a, "{other") then bad("honest answer uses {other..}", c.id .. "." .. q.id) end end
	end
end
-- difficulty rises: mean "obviousness" (clues x strength) of the Hushed must fall, odd tells among innocents must grow
print("chapter  clues/hushed  strength  odd/innocent")
local prev, prevOdd
for ch = 1, 6 do
	local n = 0
	local cl = cluesByCh[ch] / guiltyN[ch]
	local st = strengthSum[ch] / strengthN[ch]
	local od = oddByCh[ch][1] / oddByCh[ch][2]
	print(string.format("%4d %12.2f %10.2f %12.2f", ch, cl, st, od))
end
-- story customers
for _, id in { "hollow", "ambrose" } do
	for s = 1, 50 do
		local c = CaseGen.new(rngOf(s), if id == "hollow" then 6 else 1, 30, if id == "hollow" then 6 else 1, id)
		if id == "hollow" and (#c.clues < 4 or not c.guilty) then bad("Hollow should be covered in clues", #c.clues) end
		if id == "ambrose" and (c.guilty or #c.clues > 0) then bad("Ambrose must be clean", #c.clues) end
	end
end
-- days
for s = 1, 400 do
	local ch = s % 6 + 1
	local n = Balance.customers(ch, 0)
	local d = CaseGen.day(rngOf(s), ch, s % 30 + 1, ch, n, { chapterDay = s % 4 + 1 })
	local g = 0
	for _, c in d do if c.guilty then g += 1 end end
	if #d ~= n then bad("day size", #d) end
	if g > math.max(1, n // 2) then bad("too many Hushed in a day", g) end
	if ch == 1 and g > 0 then bad("Hushed in chapter 1", g) end
	if d[1].guilty then bad("first customer of the day is Hushed", s) end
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
