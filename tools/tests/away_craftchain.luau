--!nocheck
-- lune run tools/tests/away_craftchain : the chain between crafting steps and the maker's book. Owner: craftsteps (away).
local Chain = require("../../src/shared/CraftChain")
local Items = require("../../src/shared/Items")
local WandMath = require("../../src/shared/WandMath")
local Wants = require("../../src/shared/Story/Wants")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 print("FAIL " .. msg) end end
for _, id in Chain.order do check(Chain.steps[id] ~= nil and Chain.steps[id].station ~= nil, "step " .. id) end
local function run(carve, slips, core, bind, flick, design)
	local w = Chain.new(design or { pattern = "acorn", wood = "yew", core = "feather", rune = "mending" })
	local seen = {}
	while Chain.next(w) do
		local id = Chain.next(w)
		table.insert(seen, id)
		local hints = Chain.setup(w, id, Items)
		check(type(hints) == "table", "setup " .. id)
		local r = ({ carve = { score = carve, slips = slips }, core = { score = core, hits = core < 0.5 and 5 or 0 }, bind = { score = bind }, flick = { score = flick } })[id]
		if id == "core" then w._lean = hints.lean w._snag = #hints.snag end
		if id == "flick" then w._steady = hints.steady end
		Chain.result(w, id, r)
	end
	check(table.concat(seen, ",") == table.concat(Chain.order, ","), "order")
	return w, Chain.finish(w)
end
local good, gf = run(0.95, {}, 0.95, 0.95, 0.9)
local bad, bf = run(0.3, { { x = 0.3, kind = "gouge" }, { x = 0.7, kind = "crack" } }, 0.3, 0.3, 0.4)
check(gf.scores.carve == 0.95 and gf.scores.core == 0.95 and gf.scores.bind == 0.95 and gf.scores.flick == 0.9, "scores pass through unchanged")
check(#gf.marks == 0 and gf.history == "Made without a slip.", "a clean wand has no marks")
check(#bf.marks >= 4, "a botched wand keeps its marks (" .. #bf.marks .. ")")
check(bad._lean > good._lean, "a bad carve makes the core lean")
check(bad._snag == 2 and good._snag == 0, "thin places become snags")
check(bad._steady < good._steady, "a poor burn and seat make the flick unsteady")
for _, core in Items.cores do
	local w = Chain.new({ pattern = "twig", wood = "twig", core = core, rune = "none" })
	check(Chain.TEMPER[core] ~= nil, "temper for " .. core)
	local h = Chain.setup(w, "bind", Items)
	check(h.gulps >= 1 and h.gulps <= 5, "gulps " .. core)
end
print(string.format("%-10s %-16s %-10s %-14s %5s  %s", "wish", "best page", "wood", "core", "fit", "tier"))
for _, want in Wants.list do
	local pages = Chain.book(want, nil, Items, WandMath, { max = 3 })
	local open, lockedN = 0, 0
	for i, p in pages do
		if p.locked then lockedN += 1 else
			open += 1
			check(p.fit >= 0 and p.fit <= 1, "fit range " .. want.id)
			check(Items.holds(p.wood, p.pattern), "wood holds pattern " .. p.pattern)
			if i > 1 and not pages[i - 1].locked then check(math.floor(pages[i - 1].fit * 10 + 0.5) >= math.floor(p.fit * 10 + 0.5), "sorted " .. want.id) end
		end
	end
	check(open >= 1 and open <= 3, "pages for " .. want.id)
	local p = pages[1]
	print(string.format("%-10s %-16s %-10s %-14s %5.2f  %s", want.id, p.name, p.wood, p.core, p.fit, tostring(p.tier)))
end
local few = Chain.book(Wants.list[1], { twig = 1 }, Items, WandMath, { stock = { twig = 3 }, max = 6 })
check(few[1].pattern == "twig" and few[1].wood == "twig" and few[1].core == "none", "with one pattern and a bag of twigs the book offers a twig")
check(#few > 1 and few[#few].locked == true, "unlearned patterns show as torn pages")
print(if fails == 0 then "away_craftchain: all good" else "away_craftchain: " .. fails .. " failures")
if fails > 0 then require("@lune/process").exit(1) end
