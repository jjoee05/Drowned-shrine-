--!nocheck
-- lune run tools/tests/away_craftdraft : do the 18 wand patterns of docs/drafts/CRAFTING.md work over a whole game? DRAFT numbers, no game code uses them. Owner: crafting.
local process, fs = require("@lune/process"), require("@lune/fs")
local Items, WandMath, Balance = require("../../src/shared/Items"), require("../../src/shared/WandMath"), require("../../src/shared/Balance")
local Wants, Names = require("../../src/shared/Story/Wants"), require("../../src/shared/Story/Names")
local Bind, Flick, Carve = require("../../src/client/UI/BindSim"), require("../../src/client/UI/FlickSim"), require("../../src/client/UI/CarveSim")
local bad = 0
local function check(ok, msg) if not ok then bad += 1 print("  FAIL " .. msg) end end
-- THE DRAFT ---------------------------------------------------------------------------------------------------
-- row 1..6 → finish = added to the best grade it can reach (the five handles gave 0..5); wood = lowest wood tier that holds the shape (0 = even a twig)
local ROW = { { finish = 0, wood = 0 }, { finish = 1.5, wood = 1 }, { finish = 3, wood = 2 }, { finish = 4, wood = 3 }, { finish = 5, wood = 4 }, { finish = 6, wood = 5 } }
-- learn = {stage=n} the shop · {sold=n} · {caught=n} · {job=id} · {fine=1} the first wand of 60 or more · {} from the start;  ch = shop stage it belongs to; mesh = existing model, nil = new art
local P = {
	{ id = "twig", name = "Street Twig", row = 1, ch = 1, mesh = "wand_a", len = 9, aff = { nature = 0.1 }, temper = 0, turns = 1, learn = {} },
	{ id = "butter", name = "Butter-Knife", row = 1, ch = 1, mesh = "wand_b", len = 10, aff = { luck = 0.2 }, temper = 0.05, turns = 1, learn = { sold = 1 } },
	{ id = "chair", name = "Chair Leg", row = 2, ch = 1, mesh = "wand_c", len = 13, aff = { power = 0.35 }, temper = 0.1, turns = 2, maker = "Corbin Ashlar", learn = { job = "oak" } },
	{ id = "penny", name = "Penny Wand", row = 2, ch = 2, len = 9, aff = { care = 0.2, precision = 0.2 }, temper = -0.1, turns = 2, maker = "Isolde Farthing", learn = { stage = 2 } },
	{ id = "twins", name = "Twin Shoots", row = 2, ch = 2, mesh = "wand_d", len = 11, aff = { luck = 0.25, nature = 0.25 }, temper = 0, turns = 3, maker = "Jethro Sallow", learn = { job = "wood" } },
	{ id = "left", name = "Left-Hander", row = 2, ch = 2, len = 11, aff = { mischief = 0.35 }, temper = 0.1, turns = 3, needs = { resin = 1 }, maker = "Marcus Thole", learn = { job = "bridge" } },
	{ id = "fern", name = "Fern Crook", row = 3, ch = 3, mesh = "wand_e", len = 12, aff = { nature = 0.35, care = 0.1 }, temper = -0.15, turns = 3, maker = "Annis Greenhalgh", learn = { stage = 3 } },
	{ id = "acorn", name = "Acorn Knuckles", row = 3, ch = 3, mesh = "wand_f", len = 11, aff = { luck = 0.35 }, temper = -0.05, turns = 4, needs = { brass = 1 }, maker = "Old Mother Pell", learn = { job = "glade" } },
	{ id = "point", name = "Marrow's Balance", row = 3, ch = 3, len = 10, aff = { precision = 0.4 }, temper = -0.05, turns = 3, needs = { brass = 1 }, maker = "Theodora Marrow", learn = { fine = 1 } },
	{ id = "barrow", name = "Barrow Bell", row = 3, ch = 3, len = 12, aff = { care = 0.35 }, temper = -0.2, turns = 4, needs = { rope = 1 }, maker = "Dob Carraway", learn = { sold = 30 } },
	{ id = "cat", name = "Cat's Tail", row = 3, ch = 3, len = 13, aff = { mischief = 0.3, precision = 0.1 }, temper = 0.1, turns = 4, needs = { resin = 1 }, maker = "Hobart Quince", learn = { sold = 45 } },
	{ id = "duel", name = "Duellist", row = 4, ch = 4, mesh = "wand_g", len = 11, aff = { power = 0.25, precision = 0.3 }, temper = 0.05, turns = 4, needs = { brass = 1 }, maker = "Septima Vane", learn = { stage = 4 } },
	{ id = "song", name = "Songbird", row = 4, ch = 4, len = 10, aff = { care = 0.3, luck = 0.2 }, temper = -0.2, turns = 5, needs = { brass = 1 }, maker = "Perpetua Glim", learn = { job = "church" } },
	{ id = "thorn", name = "Thorn", row = 4, ch = 4, mesh = "wand_h", len = 13, aff = { power = 0.3, mischief = 0.25 }, temper = 0.3, turns = 5, needs = { resin = 1 }, learn = { caught = 12 } },
	{ id = "mina", name = "The Wilhelmina", row = 5, ch = 5, len = 12, aff = { care = 0.25, precision = 0.25 }, temper = -0.15, turns = 5, needs = { brass = 1 }, maker = "Wilhelmina Wick", learn = { stage = 5 } },
	{ id = "cathedral", name = "Cathedral", row = 5, ch = 5, mesh = "wand_i", len = 14, aff = { power = 0.3, care = 0.2 }, temper = 0, turns = 6, needs = { brass = 1 }, learn = { job = "cliffs" } },
	{ id = "inside", name = "Inside Job", row = 5, ch = 5, len = 11, aff = { precision = 0.25, mischief = 0.25 }, temper = 0, turns = 5, needs = { brass = 1 }, maker = "Lucius Ffoulkes", learn = { sold = 110 } },
	{ id = "master", name = "Our Masterwork", row = 6, ch = 6, mesh = "wand_j", len = 12, aff = { care = 0.12, power = 0.12, precision = 0.12, luck = 0.12, nature = 0.12, mischief = 0.12 }, temper = -0.05, turns = 6, needs = { brass = 1, moonwater = 1 }, learn = { job = "dragon" } },
}
local FAN, FANSHARE = { 0.2, 0.2, 0.12, 0.12, 0.12, 0.12 }, 0.25 -- by row; one customer in four hopes for a shape we know; bringing it pays this much more (never less without it)
local USUAL = { keep = 0.9 } -- after five of a pattern: only FLICK by hand, the other three steps at 90% of our own usual score
-- first day of each shop, from away_craftmoney ("need" robots: one trip an evening, no hoarding): suggested prices, and today's prices
local CAL = { suggested = { 1, 2, 4, 10, 18, 26 }, today = { 1, 2, 4, 12, 21, 39 } }
local SOLD, CAUGHT = { 4, 4, 4.6, 5.2, 5.8, 7 }, { 0, 0.5, 0.8, 0.9, 1.1, 1.2 }
local WOODS = { { "twig", "ash", "oak" }, { "ash", "oak", "birch", "heartwood" }, { "oak", "birch", "willow", "heartwood" }, { "willow", "heartwood", "yew" }, { "heartwood", "yew", "stormpine" }, { "yew", "stormpine", "emberwood", "ghostwood" } }
local CORES = { { "none", "feather" }, { "feather", "whisker", "whisker_given" }, { "feather", "whisker", "whisker_given", "unicorn_given" }, { "whisker", "unicorn_given", "serpent" }, { "unicorn_given", "serpent", "phoenix" }, { "serpent", "phoenix", "dragon_cinder_given", "dragon_pale_given" } }
local function holds(wood, p) return Items.materials[wood].tier >= ROW[p.row].wood and (wood ~= "twig" or ROW[p.row].wood == 0) end
-- 1 the list itself ---------------------------------------------------------------------------------------------
print("1 the list")
check(#P >= 15 and #P <= 20, "15 to 20 patterns, have " .. #P)
local seen, makers, new = {}, {}, 0
local doc = fs.isFile("docs/drafts/CRAFTING.md") and fs.readFile("docs/drafts/CRAFTING.md") or ""
for i, p in P do
	for _, k in { p.id, p.name, p.mesh or p.id .. "_new" } do check(not seen[k], "twice: " .. k) seen[k] = true end
	if p.maker then makers[p.maker] = (makers[p.maker] or 0) + 1 end
	if not p.mesh then new += 1 end
	check(string.find(doc, p.name, 1, true), p.name .. " is missing from the document")
	check(i == 1 or p.row >= P[i - 1].row, p.name .. ": rows out of order")
	for m in p.needs or {} do check(Items.materials[m], "no material " .. m) end
	local ok = false
	for _, w in WOODS[p.ch] do ok = ok or holds(w, p) end
	check(ok, p.name .. ": no wood of its own chapter can hold it")
end
for _, v in Names.vanished do check(makers[v.name] == 1, v.name .. " should have exactly one pattern, has " .. tostring(makers[v.name])) end
for _, w in Items.woods do check(seen[Items.materials[w].model], w .. "'s old shape has no pattern (old saves)") end
-- every wood and every core has its own line of handwork in the document: | id | feel | see | hear |
for _, list in { Items.woods, Items.cores } do
	for _, id in list do
		if not string.find(id, "_given$") or id == "unicorn_given" then
			local a, b, c = string.match(doc, "\n| `" .. id .. "` |([^|\n]+)|([^|\n]+)|([^|\n]+)|")
			check(a and #a > 15 and #b > 15 and #c > 15, id .. ": the document does not say what the hands feel, see and hear")
		end
	end
end
print(string.format("  %d patterns, %d shapes exist, %d need art; every vanished wandmaker has one", #P, #P - new, new))
-- the wrong hands: each wand reads one Mark that exists in Clues, and every Mark can be read early
local Clues = require("../../src/shared/Story/Clues")
local MARK, first, wanted = { Cold = "cold", Quiet = "quiet", Absence = "absent", Ash = "ash", Lie = "false" }, {}, 0
for _, p in P do
	local star, mark, rest = string.match(doc, "\n| " .. string.gsub(p.name, "%p", "%%%0") .. "( ?[^|]*)| ([%a ]+) |([^\n]+)")
	check(mark, p.name .. ": no line about the wrong hands")
	if mark then
		check(mark == "all five" or Clues.signs[MARK[mark]], p.name .. ": no such Mark: " .. mark)
		check(select(2, string.gsub(rest, "|", "")) == 4, p.name .. ": the line needs wrong hands, honest hand, order, cost")
		if MARK[mark] then first[mark] = math.min(first[mark] or 9, p.ch) end
		if string.find(star, "◆", 1, true) then wanted += 1 end
	end
end
for m, sign in MARK do
	check((first[m] or 9) <= 2, m .. " cannot be read before shop 3")
	local has = false
	for _, c in Clues.list do has = has or (c.channel == "wandtest" and c.sign == sign) end
	check(has, m .. " has no test-flick clue in the game")
end
check(wanted == 5, "five shapes the Hushed prefer, have " .. wanted)
local odds = {}
for st = 2, 6 do local g = Balance.stage[st].guilty table.insert(odds, math.floor(100 * g * 0.5 / (g * 0.5 + (1 - g) * 0.25) + 0.5)) end
print("  a marked order means Hushed in " .. table.concat(odds, ", ") .. "% of cases (shops 2 to 6)")
for _, o in odds do check(o >= 35 and o <= 55, "an order should be a hint, never proof") end
-- 2 when they arrive -----------------------------------------------------------------------------------------------
print("2 when they arrive (day learned, middle of 200 games)")
local JOBS = Balance.jobs
local function game(cal, luck, catches, seed)
	local s = seed * 48271 % 2147483647
	local function rnd() s = s * 48271 % 2147483647 return s / 2147483647 end
	for _ = 1, 5 do rnd() end
	local days, sold, caught, jobs, tries = {}, 0, 0, {}, {}
	for day = 1, 80 do
		local st = 1
		for i, d in cal do if day >= d then st = i end end
		sold += SOLD[st]
		caught += CAUGHT[st] * catches
		local tonight = nil
		for _, id in JOBS.order do if JOBS.chapter[id] <= st and not jobs[id] then tonight = id end end
		for _, p in P do
			if not days[p.id] then
				local l = p.learn
				local got = next(l) == nil or (l.stage and st >= l.stage) or (l.sold and sold >= l.sold) or (l.caught and caught >= l.caught) or (l.job and jobs[l.job]) or (l.fine and st >= 3 and rnd() < 0.3 * luck)
				if got or p.ch <= st - 2 then days[p.id] = day end -- two shops later a missed one turns up by itself
			end
		end
		if tonight and rnd() < 0.7 then -- the other nights: forage or a commission
			tries[tonight] = (tries[tonight] or 0) + 1
			if rnd() < luck or tries[tonight] >= 3 then jobs[tonight] = true end -- the third try always finds it
		end
	end
	return days
end
local function mid(cal, luck, catches)
	local all, r = {}, {}
	for i = 1, 200 do all[i] = game(cal, luck, catches, i) end
	for _, p in P do
		local t = {}
		for _, g in all do table.insert(t, g[p.id] or 999) end
		table.sort(t)
		r[p.id] = { t[100], t[190] }
	end
	return r
end
for _, c in { { "good players, suggested prices", CAL.suggested, 0.85, 1, 6 }, { "clumsy players, suggested prices", CAL.suggested, 0.4, 0.3, 7 }, { "good players, today's prices", CAL.today, 0.85, 1, 99 } } do
	local r, line, order = mid(c[2], c[3], c[4]), {}, {}
	for _, p in P do table.insert(order, { r[p.id][1], p.name }) check(r[p.id][2] < 80, `{c[1]}: {p.name} is never learned by some`) end
	table.sort(order, function(a, b) return a[1] < b[1] end)
	local gap, per = 0, {}
	for i, o in order do
		if i > 1 then gap = math.max(gap, o[1] - order[i - 1][1]) end
		per[o[1]] = (per[o[1]] or 0) + 1
		table.insert(line, o[1] .. " " .. o[2])
	end
	print("  " .. c[1] .. ": " .. table.concat(line, " · "))
	print("    longest wait " .. gap .. " days, last one on day " .. order[#order][1])
	check(gap <= c[5], `{c[1]}: {gap} days without a new pattern`)
	for d, n in per do check(n <= 3, `{c[1]}: {n} patterns on day {d}`) end
end
-- 3 worth making, and the money stays put ----------------------------------------------------------------------------------
print("3 which one is best for whom, and what it does to prices")
local SKILL = 0.72
local function sheet(d, p) -- a design with a pattern instead of handle and length
	local pv = WandMath.preview({ wood = d.wood, core = d.core, rune = d.rune, handle = d.handle, length = if p then p.len else d.length })
	if p then
		for k, v in p.aff do pv.aff[k] += v end
		pv.temper = math.clamp(pv.temper + p.temper, -1, 1)
		pv.maxGrade = math.floor(math.min(98, 26 + 40 * Items.materials[d.wood].q + 34 * Items.materials[d.core].q + ROW[p.row].finish))
	end
	return pv
end
local function sale(pv, d, want, st, skill)
	local wand = { aff = pv.aff, temper = pv.temper, core = d.core, grade = pv.maxGrade * (0.3 + 0.7 * (skill or SKILL) ^ 0.9) }
	local m = WandMath.match(wand, want)
	local _, ask = Balance.offer(wand, m, Balance.stage[st].budget * (want.budgetMul or 1) * 1.07, 70)
	return ask + m * 0.01, wand.grade -- the match breaks ties under a purse
end
for st = 1, 6 do
	local now, draft, n, top, near, fans, row = 0, 0, 0, {}, {}, 0, {}
	for _, p in P do row[p.id] = p.row end
	for _, want in Wants.list do
		if want.chapter <= st then
			local best, bestP, each, old = 0, nil, {}, 0
			for _, wood in WOODS[st] do
				for _, core in CORES[st] do
					for _, r in Items.runes do
						if r.stage <= st then
							local d = { wood = wood, core = core, rune = r.id }
							for _, h in Items.handles do
								if h.stage <= st then
									d.handle = h.id
									for _, L in { 9, 11, 14 } do d.length = L old = math.max(old, (sale(sheet(d), d, want, st))) end
								end
							end
							d.handle = "bare"
							for _, p in P do
								if p.ch <= st and holds(wood, p) then
									local v = sale(sheet(d, p), d, want, st)
									each[p.id] = math.max(each[p.id] or 0, v)
									if v > best then best, bestP = v, p.id end
								end
							end
						end
					end
				end
			end
			now += old draft += best n += 1
			top[bestP] = true
			for id, v in each do if v * (1 + FAN[row[id]]) >= best then near[id] = true end end
		end
	end
	local k, q, known, dull = 0, 0, 0, {}
	for _, p in P do if p.ch <= st then known += 1 fans += FAN[p.row] end end
	fans, known = fans / known, 0
	for _ in top do k += 1 end
	for _, p in P do if p.ch <= st then known += 1 if near[p.id] then q += 1 else table.insert(dull, p.name) end end end
	local change = draft / now - 1
	print(string.format("  shop %d: average best sale %d now, %d with patterns (%+.1f%%, fans add %.1f%%); %d patterns are somebody's best, %d of %d win when a fan asks%s", st, now / n, draft / n, change * 100, fans * FANSHARE * 100, k, q, known, if #dull > 0 then " (not: " .. table.concat(dull, ", ") .. ")" else ""))
	check(math.abs(change) <= 0.08, "prices move too much in shop " .. st)
	check(q >= known - 2, "too many patterns are never worth making in shop " .. st)
	check(k >= math.min(3, st), "one pattern beats everything in shop " .. st)
end
-- 4 a fancy shape is never a Dud in fair hands ----------------------------------------------------------------------------------
print("4 the poorest wand each shape allows, in average hands")
for _, p in P do
	local low, lw = 101, nil
	for _, w in Items.woods do
		if holds(w, p) then
			local g = select(2, sale(sheet({ wood = w, core = "feather", rune = "none", handle = "bare" }, p), { core = "feather" }, Wants.list[1], 1))
			if g < low then low, lw = g, w end
		end
	end
	if p.row >= 4 then check(low >= 48, `{p.name} in {lw} is only {low}`) end
	if p.turns >= 5 or p.id == "twig" then print(string.format("  %-16s %-10s owl feather  %d %s", p.name, lw, low, WandMath.tier(low))) end
end
-- 5 time at the bench ---------------------------------------------------------------------------------------------------------
print("5 seconds at the bench (CORE is assumed to take 9 s; menus not counted)")
local lo, hi = 999, 0
for _, p in P do
	for st = p.ch, 6 do
		for _, w in WOODS[st] do
			for _, c in CORES[st] do
				if holds(w, p) then
					local tier = math.max(Items.materials[w].tier, Items.materials[c].tier)
					local beat, fl = Flick.BEATS[c] or Flick.BEATS[string.gsub(c, "_given$", "")], 0
					for _, g in beat.gaps do fl += g end
					for _, r in Items.runes do
						if r.stage <= st and r.id ~= "none" then
							local bind = Bind.new({ glyph = r.glyph, tier = tier, seed = 1 })
							local t = Carve.TRICKS[w].time + (p.turns - 1) * 0.7 + 9 + bind.len / bind.pace + bind.fuseWait + fl
							lo, hi = math.min(lo, t), math.max(hi, t)
						end
					end
				end
			end
		end
	end
end
print(string.format("  from %.0f to %.0f s by hand", lo, hi))
check(lo >= 18 and hi <= 50, "bench time out of the 40 s idea")
local usual = USUAL.keep * SKILL * 0.77 + SKILL * 0.23
local loss = 1 - WandMath.value({ grade = 80 * (0.3 + 0.7 * usual ^ 0.9) }) / WandMath.value({ grade = 80 * (0.3 + 0.7 * SKILL ^ 0.9) })
print(string.format("  'the usual' is worth %.0f%% less than the same wand by hand", loss * 100))
check(loss > 0.08 and loss < 0.25, "'the usual' should be a fair trade: some loss, not a waste")
print(if bad == 0 then "\naway_craftdraft: all good" else `\naway_craftdraft: {bad} failures`)
process.exit(if bad == 0 then 0 else 1)
