--!nocheck
-- lune run tools/tests/craft_link : one whole wand through the real games, the chain and the server's own check on marks. Owner: crafting.
local Chain, Link, Items = require("../../src/shared/CraftChain"), require("../../src/shared/CraftLink"), require("../../src/shared/Items")
local sims = { carve = require("../../src/client/UI/CarveSim"), core = require("../../src/client/UI/CoreSim"), bind = require("../../src/client/UI/BindSim"), flick = require("../../src/client/UI/FlickSim") }
local fails = 0
local function check(ok, msg) if not ok then fails = fails + 1 print("FAIL " .. msg) end end
local function play(id, d, good)
	local sim = sims[id].new({ wood = d.wood, core = d.core, tier = 3, seed = 11, glyph = Items.rune[d.rune].glyph, temper = 0 })
	local log, t = Link.new(), 0
	while not sim.done and t < 60 do
		local inp = {}
		if id == "carve" then inp = { target = if good then sim:line(math.min(1, sim.x)) else 0.1 }
		elseif id == "core" then inp = if good then { x = -sim.px * 3 - sim.vx, y = -sim.py * 3 - sim.vy, pinch = sim.wind > 0.3 } else { x = 1, y = 0 }
		elseif id == "bind" and good then local q = sim.pts[math.min(sim.n, sim.i + 2)]; inp = { px = q[1], py = q[2], down = true } end
		local b = sim.beats and sim.beats[sim.i]
		local evs = if id == "flick" then sim:step(1 / 60, good and b ~= nil and sim.t >= b.at - 0.01) else sim:step(1 / 60, inp)
		for _, e in evs do Link.hear(log, id, e, sim) end
		t += 1 / 60
	end
	return log, sim
end
local function whole(good)
	local d = { pattern = "acorn", wood = "oak", core = "whisker", rune = "spark" }
	local work = Chain.new(d)
	Chain.result(work, "choose")
	for _, id in { "carve", "core", "bind", "flick" } do
		check(Chain.next(work) == id, "order at " .. id)
		check(type(Chain.setup(work, id, Items)) == "table", "hints for " .. id)
		local log, sim = play(id, d, good)
		Chain.result(work, id, Link.result(log, id, sim:score(), sim))
		Chain.result(work, Link.after[id])
	end
	check(Chain.next(work) == nil, "all nine beats played")
	return Chain.finish(work)
end
local all = { "carve", "core", "bind", "flick" }
local bad, fine = whole(false), whole(true)
local kept = Link.merge({ Link.clean(bad.marks, all) })
check(#kept >= 2 and #kept <= 6, "a badly made wand keeps its marks, six at most: " .. #kept)
check(#fine.marks < #bad.marks, "a careful wand has fewer")
for _, m in bad.marks do check(Link.kinds[m.kind] and Link.kinds[m.kind].text == m.text, "same words as the chain: " .. m.kind) end
-- somebody lies to the server
check(#Link.clean("x", all) == 0 and #Link.clean(nil, all) == 0, "not a list")
local lie = Link.clean({ { kind = "gouge", text = "rude words", at = 0 / 0 }, { kind = "nonsense" }, 7, { kind = "scorch", at = 9 } }, { "carve", "bind" })
check(#lie == 2 and lie[1].text == Link.kinds.gouge.text and lie[1].at == nil and lie[2].at == 1, "words are ours, places are 0..1")
check(#Link.clean({ { kind = "scorch" } }, { "carve" }) == 0, "no marks for a step you did not do")
local many = {}
for i = 1, 40 do many[i] = { kind = "crack", at = i / 40 } end
check(#Link.clean(many, all) == 6, "six at most")
-- two makers, handed in back to front
local two = Link.merge({ Link.clean({ { kind = "scorch" } }, { "bind" }), Link.clean({ { kind = "crack", at = 0.5 } }, { "carve" }) })
check(two[1].kind == "crack" and two[2].kind == "scorch", "in the order it was made")
check(Link.history({}) == "Made without a slip.", "clean label")
local old = { a = { marks = { { kind = "gouge", at = 0.5 }, { kind = "scorch" }, { kind = "gouge", at = 0.5 } } }, b = { marks = { { kind = "gouge", at = 0.31 } } }, c = {}, d = 7 }
Link.mend(old) Link.mend(nil)
check(#old.a.marks == 1 and old.a.marks[1].kind == "scorch" and #old.b.marks == 1 and old.c.marks == nil, "old saves: knots are no gouges, real ones stay")
-- the games of today (Shared/CraftPlay): they have a kind. Only what the player did wrong is written down, never that the wood has a knot
local STEP = { carve = "carve", catch = "core", tug = "core", weave = "core", charm = "core", rebirth = "core", heart = "core", brand = "bind", dip = "bind", collar = "bind", silver = "bind", amber = "bind", spiral = "bind", candles = "flick", birds = "flick" }
local function today(kind, g, score, events)
	g.kind = kind
	local id, log, work = STEP[kind], Link.new(), Chain.new({ wood = "oak", core = "whisker", rune = "spark", pattern = "acorn" })
	for _, e in events or {} do Link.hear(log, id, e, g) end
	Chain.result(work, id, Link.result(log, id, score, g))
	if Link.after[id] then Chain.result(work, Link.after[id]) end
	local m = Chain.finish(work).marks
	for _, q in m do check(Link.kinds[q.kind] and Link.kinds[q.kind].text == q.text and Link.kinds[q.kind].step == q.step, "same words, same step: " .. q.kind) end
	check(#Link.clean(m, { id }) == #m, "the server takes them: " .. kind)
	return if #m == 0 then "" else m[1].kind
end
local knots, rough = {}, {}
for i = 1, 4 do table.insert(knots, { kind = "knot" }) table.insert(knots, { kind = "knock" }) end
for i = 1, 30 do table.insert(rough, { kind = if i % 2 == 0 then "chatter" else "shave" }) table.insert(knots, { kind = "shave" }) end
check(today("carve", {}, 1, knots) == "", "a knot knocked out is no gouge")
check(today("carve", {}, 0.5, knots) == "", "slow is no slip")
check(today("carve", {}, 0.8, rough) == "chatter", "torn is torn")
for kind in STEP do check(today(kind, {}, 1) == "", "well made, nothing to say: " .. kind) end
check(today("catch", { kicks = 0, cap = 0.1 }, 0.7) == "short", "the plug never held")
check(today("tug", {}, 0.3) == "bruised", "a hard pull")
check(today("brand", { scorch = true, lift = 0.6 }, 0.7) == "scorch" and today("brand", { lift = 0.25 }, 0.7) == "hasty", "the iron: too long, too short")
check(today("dip", {}, 0.7, { { kind = "tear" } }) == "tear" and today("collar", { miss = 3 }, 0.7) == "dent" and today("silver", { spill = 2 }, 0.7) == "spill" and today("spiral", {}, 0.3) == "rough", "every grip has its own")
print(if fails == 0 then "craft_link: ok" else "craft_link: " .. fails .. " FAILED")
if fails > 0 then error("craft_link") end
