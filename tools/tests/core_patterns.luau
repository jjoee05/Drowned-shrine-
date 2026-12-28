--!nocheck
-- lune run tools/tests/core_patterns : wand patterns on the real server: learning, refusing, old saves, wishes, art that arrives later. Owner: crafting.
local fs, process = require("@lune/fs"), require("@lune/process")
local Items, WandMath, CaseGen, Balance = require("../../src/shared/Items"), require("../../src/shared/WandMath"), require("../../src/shared/CaseGen"), require("../../src/shared/Balance")
local Mock, Bots = require("./mock"), require("./core_bots")
local n, bad = 0, 0
local function check(ok, msg) n += 1 if not ok then bad += 1 print("FAIL " .. msg) end end
-- art = true means exactly: the model and its close-up are in the art sources
local art = ""
for _, f in fs.readDir("art/models") do if string.find(f, "wand") then art ..= fs.readFile("art/models/" .. f) end end
local ready = 0
for _, p in Items.patterns do
	local has = string.find(art, `'{p.model}'`, 1, true) and string.find(art, `'{p.model}_fine'`, 1, true)
	check(not p.art or has, p.name .. " says it has art, but " .. p.model .. " or its close-up is missing")
	if has and not p.art then print(`  note: {p.model} exists now: set art = true for {p.name}`) end
	if p.art then ready += 1 end
	check(Items.handle[p.grip] ~= nil and p.how ~= "" and p.desc ~= "", p.name .. " is incomplete")
end
check(ready >= 10, "ten patterns at launch, have " .. ready)
-- maths: old wands are untouched, new ones carry their shape
local S = { carve = 0.7, core = 0.7, bind = 0.7, flick = 0.7 }
local old = WandMath.make({ wood = "oak", core = "feather", rune = "spark", handle = "brass", length = 13, scores = S, roll = 0.5 })
check(old.pattern == nil and old.handle == "brass" and old.length == 13 and Items.wandModel(old) == "wand_c", "a wand made the old way changed")
local new = WandMath.make({ wood = "oak", core = "feather", rune = "spark", pattern = "fern", handle = "resin", length = 15, scores = S, roll = 0.5 })
check(new.pattern == "fern" and new.length == 12 and new.handle == Items.pattern.fern.grip and Items.wandModel(new) == "wand_e", "the pattern should decide length, grip and shape")
check(Items.wandModel({ wood = "ash", pattern = "song" }) == if Items.pattern.song.art then Items.pattern.song.model else "wand_b", "a shape without art must fall back to its wood")
check(Items.wandModel({ wood = "ash", pattern = "nonsense" }) == "wand_b" and Items.wandModel(nil) == "wand_a", "unknown shapes must not break")
check(Items.costOf({ wood = "oak", core = "feather", rune = "none", pattern = "acorn", handle = "resin" }).brass == 1 and Items.costOf({ wood = "oak", core = "feather", pattern = "acorn", handle = "resin" }).resin == nil, "cost comes from the pattern")
check(not Items.holds("twig", "chair") and Items.holds("ash", "chair") and not Items.holds("yew", "master") and Items.holds("stormpine", "master") and Items.holds("twig", "twig") and not Items.holds("feather", "twig"), "which wood holds what")
-- wishes: only shapes we know, the same share for everybody, never proof
do
	local s = 1
	local function rng() s = s * 48271 % 2147483647 return s / 2147483647 end
	local known = { twig = 1, butter = 1, chair = 2, fern = 4, duel = 10, thorn = 16, song = 9 }
	local c = { [true] = { 0, 0 }, [false] = { 0, 0 } }
	for i = 1, 40000 do
		local g = i % 2 == 0
		local w = CaseGen.wish(rng, g, known)
		if w then
			check(known[w] and Items.pattern[w].art, "a wish for a shape nobody can make: " .. w)
			c[g][1] += 1
			if Items.pattern[w].shady then c[g][2] += 1 end
		end
	end
	check(math.abs(c[true][1] - c[false][1]) < 400, `having a wish gives them away: {c[true][1]} {c[false][1]}`)
	local lift = c[true][2] / c[false][2]
	check(lift > 1.4 and lift < 2, "a shady wish should be a hint only, lift " .. lift)
	check(CaseGen.wish(rng, true, { twig = 1 }) == nil and CaseGen.wish(rng, true, {}) == nil, "a wish before there is a choice")
	local case = CaseGen.new(rng, 3, 9, 3, nil, { known = known })
	for _ = 1, 60 do if not case.wish then case = CaseGen.new(rng, 3, 9, 3, nil, { known = known }) end end
	-- said in a person's own words, as a hint ("chair-leg thick"): one of the lines written for that shape, whole
	local said = false
	for _, l in require("../../src/shared/Story/Wants").wishes[case.wish or ""] or {} do if string.find(case.wantLine, l, 1, true) then said = true end end
	check(said, "the wish is not said aloud: " .. tostring(case.wish) .. " / " .. tostring(case.wantLine))
	check(CaseGen.new(rng, 3, 9, 3).wish == nil and CaseGen.new(rng, 1, 1, 1, "ambrose", { known = known }).wish == nil, "a wish where there should be none")
end
-- the real server
local function world(o)
	local w = Mock.new({ seed = 5, modules = Bots.missions(nil, 1), quiet = true })
	w.boot()
	local team = Bots.team()
	local b = Bots.add(w, team, "Ada", { skill = 0.72 })
	local log = { toasts = {}, begins = {} }
	local D = w.require("src/server/State.luau").data
	return w, team, D, b, log
end
do
	local w, _, D, b = world()
	local F = w.require("src/server/Patterns.luau")
	local C, E, State = w.require("src/server/Crafting.luau"), w.require("src/server/Economy.luau"), w.require("src/server/State.luau")
	w.runUntil(function() return D.phase == "Dawn" end, 600)
	check(D.flags.patterns.twig == 1 and not D.flags.patterns.chair, "a new shop knows the twig and nothing else")
	w.runUntil(function() return D.phase == "Closing" end, 3600)
	check(D.flags.sold >= 1 and D.flags.patterns.butter == 1, "the first sale teaches the Butter-Knife")
	b.afk = true
	w.run(30)
	C.stopAll()
	E.give("oak", 9) E.give("ash", 9) E.give("feather", 9) E.give("twig", 9) E.give("brass", 9)
	local function try(d)
		C.stopAll()
		local before, was = D.materials.feather, D.phase
		D.phase = "Dawn" -- wands are made in the morning only (Jamie, 28 Dec)
		w.send(b.player, "CraftStart", d)
		w.run(0.3)
		D.phase = was
		local j = C.busy(b.player)
		local r = j and table.clone(j.design)
		if j then check(D.materials.feather == before - 1, "a wand costs its feather") else check(D.materials.feather == before, "a refused wand must cost nothing") end
		C.stopAll()
		check(D.materials.feather == before, "putting the tools down gives everything back")
		return r
	end
	local base = { wood = "ash", core = "feather", rune = "spark" }
	local function with(t) local r = table.clone(base) for k, v in t do r[k] = v end return r end
	D.flags.patterns.chair, D.flags.patterns.fern, D.flags.patterns.duel, D.flags.patterns.acorn = nil, nil, nil, nil
	local j = try(with({}))
	check(j and j.pattern == "twig", "no pattern means the Street Twig")
	j = try(with({ handle = "carved", length = 15, pattern = "butter" }))
	check(j and j.pattern == "butter" and j.length == 10 and j.handle == "cord", "handle and length from a client must be ignored")
	check(not try(with({ pattern = "chair" })), "a pattern nobody has learned was made")
	check(not try(with({ pattern = "song" })), "a pattern without art was made")
	D.flags.patterns.song = 1 -- even if a broken save claims it
	if not Items.pattern.song.art then check(not try(with({ pattern = "song", wood = "oak" })), "a pattern without art was made from a broken save") end
	D.flags.patterns.song = nil
	for _, x in { 7, true, {}, "", 0 / 0, "toString" } do check(not try(with({ pattern = x })), "nonsense accepted: " .. tostring(x)) end
	D.flags.patterns.chair, D.flags.patterns.fern, D.flags.patterns.acorn = 1, 1, 1
	check(not try(with({ pattern = "chair", wood = "twig" })), "a Chair Leg out of a twig")
	check(not try(with({ pattern = "fern" })), "a Fern Crook out of ash")
	check(try(with({ pattern = "fern", wood = "oak" })), "a Fern Crook out of oak is fine")
	E.give("brass", -99)
	check(not try(with({ pattern = "acorn", wood = "oak" })), "Acorn Knuckles without brass")
	-- learning: by counting, by jobs, by the third try, and by waiting two shops
	local f = D.flags
	f.patterns = { twig = 1 }
	f.missions = { oak = { n = 0, tries = 2 }, glade = { n = 1, tries = 1 } }
	f.caught = 11
	F.check()
	check(not f.patterns.chair and f.patterns.acorn and not f.patterns.thorn, "two failed tries are not enough, one win is, 11 caught are not")
	f.missions.oak.tries, f.caught = 3, 12
	local got = F.check()
	check(f.patterns.chair and f.patterns.thorn and #got == 2 and #F.check() == 0, "the third try and the twelfth catch")
	State.patch({ stage = 6 })
	F.check()
	check(f.patterns.twins and f.patterns.duel and f.patterns.fern and not f.patterns.cathedral and not f.patterns.master, "two shops later the missed ones turn up; the last two rows must be earned")
	w.run(2)
	check(b.state.flags.patterns.thorn ~= nil, "the client is told")
	-- save, load, and a save from before patterns
	local save = E.collect()
	E.restore(save) F.restore(save.flags.patterns == nil)
	check(D.flags.patterns.thorn ~= nil, "patterns survive a save")
	local before = { day = 14, stage = 4, coins = 50, rep = 70, materials = { ash = 2 }, upgrades = {}, records = {}, flags = { sold = 60, caught = 3, missions = { oak = { n = 1, tries = 1 } } },
		wands = { w1 = { id = "w1", name = "The Old Oak", wood = "oak", core = "feather", rune = "spark", handle = "brass", length = 13, grade = 64, tier = "Fine", temper = 0, aff = old.aff, value = 9, power = 9, given = false, history = "", maker = "Ada" } } }
	E.restore(before) F.restore(true)
	local p = D.flags.patterns
	check(p.twig and p.butter and p.chair and p.twins and p.fern and p.duel and not p.thorn and not p.master, "an old save gets what it deserves")
	check(D.flags.fine == true and D.wands.w1 and D.wands.w1.handle == "brass" and Items.wandModel(D.wands.w1) == "wand_c", "an old wand keeps its shape")
	local c = E.collect()
	check(c.flags.patterns.duel ~= nil, "and it is in the next save")
	-- art that arrives in a later update
	local SI = w.require("src/shared/Items.luau")
	local late = SI.pattern.penny
	if not late.art then
		check(not p.penny, "Penny Wand before its art")
		late.art = true
		F.check()
		check(p.penny ~= nil, "a pattern whose art arrives later is handed out at once")
	end
	check(#w.problems == 0, "server problems: " .. tostring(w.problems[1]))
end
print(if bad == 0 then `core_patterns: {n} checks, all good` else `core_patterns: {bad} of {n} failed`)
process.exit(if bad == 0 then 0 else 1)
