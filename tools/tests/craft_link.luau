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
print(if fails == 0 then "craft_link: ok" else "craft_link: " .. fails .. " FAILED")
if fails > 0 then error("craft_link") end
