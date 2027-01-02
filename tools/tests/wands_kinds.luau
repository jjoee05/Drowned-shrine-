--!nocheck
-- lune run tools/tests/wands_kinds : the fifty (talk/12_WANDS.md) as data: every kind complete, no two alike, never rolled before it is learned, the shares of the page, and nothing about wood, core and worth has moved. Owner: wands.
local Items, Luck, Arts, WandMath, Wants = require("../../src/shared/Items"), require("../../src/shared/Luck"), require("../../src/shared/WandArts"), require("../../src/shared/WandMath"), nil
local n, bad = 0, 0
local function ok(c, m) n += 1 if not c then bad += 1 if bad < 40 then print("FAIL " .. m) end end end
local NAMES = { "Common", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Legendary" }
for i, r in Luck.RARITY do ok(r.name == NAMES[i], "step " .. i .. " is called " .. r.name) end
local function has(l, x) return table.find(l, x) ~= nil end
local seen, models = {}, {}
for _, q in Items.patterns do
	ok(q.step and q.home, q.id .. " has no step of luck or no home")
	if q.step then
		local p = Luck.POOL[q.step]
		ok(has(p[1], q.home.wood) and (has(p[2], q.home.core)), `{q.id}: {q.home.wood} and {q.home.core} do not come at step {q.step}`)
		ok(Items.holds(q.home.wood, q.id), `{q.id} cannot be made of {q.home.wood}`)
	end
	ok(not models[q.model], q.id .. " looks like " .. tostring(models[q.model]))
	models[q.model] = q.id
	local k = Arts.kinds[q.id]
	if k then
		for _, part in { "light", "heavy", "ward" } do
			local a = k[part]
			ok(a and a.name and a.text and #a.text > 10, q.id .. " has no " .. part)
			if a then ok(not seen[a.name], `{q.id}: "{a.name}" is also {seen[a.name]}`) seen[a.name] = q.id end
		end
		ok(q.trick and q.weak and q.story and #q.story == 2, q.id .. " lacks a trick, a weakness or its two lines")
		for _, t in { q.trick or "", q.weak or "", (q.story or {})[1] or "", (q.story or {})[2] or "" } do ok(#t < 110, q.id .. ": too long for its page: " .. t) end
		-- made of anything, by anybody: it stays inside the limits of a fight
		for _, wood in Items.woods do for _, core in Items.cores do for _, s in { 0.1, 0.6, 1 } do
			if Items.holds(wood, q.id) then
				local w = WandMath.make({ wood = wood, core = core, rune = "spark", pattern = q.id, scores = { carve = s, core = s, bind = s, flick = s }, roll = 0.3 })
				local a = Arts.of(w)
				ok(a.kind == q.id and a.stats.rate >= 0.8 and a.stats.rate <= 6 and a.stats.ward >= 20 and a.stats.charge >= 0.3 and a.stats.parry > 0.1 and a.stats.parry < 0.4, `{q.id} in {wood} with {core}: out of bounds`)
				ok(a.light.dmg and a.light.pierce and a.heavy.size and a.heavy.poise, q.id .. ": a field is missing")
			end
		end end end
	end
end
for id in Arts.kinds do ok(Items.pattern[id] ~= nil, "a fight for nobody: " .. id) end
-- luck: what comes, and how often
local seed = 7
local function rng() seed = seed * 48271 % 2147483647 return seed / 2147483647 end
local all = {}
for _, q in Items.patterns do all[q.id] = 1 end
for r = 1, 7 do
	local home, low, N = 0, 0, 6000
	local own = Luck.kinds(r, { flags = { patterns = all } })
	for _ = 1, N do
		local d = Luck.wand(r, rng, { stage = 6, flags = { patterns = all } })
		local q = Items.pattern[d.pattern]
		ok(has(Luck.POOL[r][1], d.wood) and has(Luck.POOL[r][2], d.core) or (q.step == r and d.wood == q.home.wood and d.core == q.home.core), `step {r}: wood or core of another step`)
		ok(Items.holds(d.wood, d.pattern) and q.step <= r, `step {r} gave {d.pattern} in {d.wood}`)
		if q.step < own[1].step then low += 1 elseif d.wood == q.home.wood and d.core == q.home.core then home += 1 end
	end
	ok(math.abs(low / N - (if r == 1 then 0 else 0.2)) < 0.025, `step {r}: humble {low / N}`)
	ok(own[1].step ~= r or home / (N - low) > 0.48, `step {r}: its own wood only {home / (N - low)}`)
end
-- Craft's rules (2 Jan): every wood and every core an order can ask for still comes, at no less than two fifths of what it was; nothing humble on the first day, nor for the lucky tenth
for r = 1, 7 do
	local N, got = 9000, {}
	for _ = 1, N do
		local d = Luck.wand(r, rng, { stage = 6, day = 9, flags = { patterns = all } })
		got[d.wood], got[d.core] = (got[d.wood] or 0) + 1 / N, (got[d.core] or 0) + 1 / N
	end
	for _, list in Luck.POOL[r] do
		for _, id in list do
			local was = 0
			for _, x in list do if x == id then was += 1 / #list end end
			local can = list == Luck.POOL[r][2]
			for _, q in Items.patterns do if not can and q.step == r and Items.holds(id, q.id) then can = true end end
			if can then ok((got[id] or 0) > 0.4 * was, `step {r}: {id} comes {math.floor((got[id] or 0) * 1000) / 10} times in a hundred, it was {math.floor(was * 1000) / 10}`) end
		end
	end
	local own = Luck.kinds(r, { flags = { patterns = all } })
	for _ = 1, 400 do
		ok(Items.pattern[Luck.wand(r, rng, { stage = 1, day = 1, flags = { patterns = all } }).pattern].step == own[1].step, "a humble one on the first day")
		ok(Items.pattern[Luck.wand(r, rng, { stage = 6, day = 9, flags = { patterns = all, wandsMade = 19 } }).pattern].step == own[1].step, "a humble one for the lucky tenth")
	end
end
-- nobody gets what he has not learned, and an empty book still makes a wand
for r = 1, 7 do for _ = 1, 400 do
	local d = Luck.wand(r, rng, { stage = 1, flags = { patterns = { twig = 1, candle = 2 } } })
	ok(d.pattern == "twig" or d.pattern == "candle", `step {r} gave {d.pattern}, which nobody has learned`)
	ok(Luck.wand(r, rng, { stage = 1, flags = {} }).pattern == "twig", "an empty book")
end end
-- where the first ones come from
local E = Items.patternEarned
ok(not E(Items.pattern.candle, {}, 1, { day = 1, cart = 1 }) and E(Items.pattern.candle, {}, 1, { day = 2, cart = 1 }), "the candle-end comes on the second day")
ok(not E(Items.pattern.broom, { sold = 9 }, 1, { day = 4, cart = 1 }) and E(Items.pattern.broom, {}, 1, { day = 4, cart = 2 }) and E(Items.pattern.broom, {}, 2), "the besom comes with the market cart")
ok(not E(Items.pattern.key, {}, 6) and E(Items.pattern.key, { makers = { m4 = 1 } }, 2), "the latchkey comes with the first lamp, and never by itself")
ok(not E(Items.pattern.knot, {}, 6) and E(Items.pattern.knot, { guildOrders = 1 }, 2), "the knot comes with the first order")
ok(not E(Items.pattern.spoon, { sold = 2 }, 1) and E(Items.pattern.spoon, { sold = 3 }, 1), "the spoon comes with the third sale")
-- the promise of the page: a Common well made is worth more in a fight than a Legendary badly made. Blow for blow here; wands_duel fights it out
local count = {}
for _, q in Items.patterns do local k = NAMES[q.step or 1] count[k] = (count[k] or 0) + 1 end
local built = 0
for _ in Arts.kinds do built += 1 end
print(`   {#Items.patterns} kinds in the book, {built} with a fight of their own; Common {count.Common}, Uncommon {count.Uncommon}, Rare {count.Rare}, Epic {count.Epic}, Legendary {count.Legendary}`)
print(if bad == 0 then `wands_kinds: all good ({n} checks)` else `wands_kinds: {bad} of {n} FAILED`)
