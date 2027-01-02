--!nocheck
-- lune run tools/tests/craft_story : a wand through many hands, and what its card says. Owner: craft.
local S, Rules = require("../../src/shared/WandStory"), require("../../src/shared/TradeRules")
local fails = 0
local function check(ok, msg) if not ok then fails = fails + 1 print("FAIL " .. msg) end end
check(S.date(0) == "1 January" and S.date(20820) == "2 January" and S.date(11016) == "29 February" and S.date(20818) == "31 December", "the calendar: " .. S.date(20820) .. ", " .. S.date(11016))
local T = 20820 * 86400 + 3600
local w = { maker = "Jo", no = 14, history = "Yew, cinder heartstring, 11 inches. A gouge. Sold", marks = {} }
local l = S.lines(w)
check(#l == 3 and l[1].text == "No. 14 by Jo" and l[2].text == "Yew, cinder heartstring, 11 inches" and S.owners(w) == 1, "a wand nobody has traded")
S.passed(w, "Jo", "Marlow", T) S.passed(w, "Marlow", "Zed", T + 86400)
l = S.lines(w)
check(#l == 5 and l[4].text == "Marlow, since 2 January" and l[5].text == "Zed, since 3 January" and S.owners(w) == 3, "two trades, and the maker is not named twice")
for i = 1, 20 do S.passed(w, "x", "P" .. i, T) end
l = S.lines(w)
check(#w.owners == S.MAX and w.owners[1].name == "Jo" and w.owners[S.MAX].name == "P20" and S.owners(w) == 23, "the first and the latest are kept, all are counted")
check(l[4].kind == "more" and l[4].text == "15 others between", "and the card says how many are missing: " .. l[4].text)
check(#S.lines({}) == 1 and #S.lines({ maker = "?", owners = 3, marks = "x", history = "" }) == 1, "old and broken wands do not break the card")
-- at the real table
local a = { coins = 0, stage = 3, day = 2, serial = 0, materials = {}, wands = { w1 = { id = "w1", name = "N", maker = "Jo", wood = "oak", core = "feather", grade = 50 } } }
local b = { coins = 50, stage = 3, day = 2, serial = 0, materials = {}, wands = {} }
local function deal(names)
	local d, saves = Rules.new("t", "1", "2", T), { ["1"] = a, ["2"] = b }
	assert(Rules.act(d, "1", "lay", { kind = "wand", id = "w1", n = 1 }, saves, T + 1))
	local got
	for s = 2, 12 do
		for _, u in ipairs({ "1", "2" }) do Rules.act(d, u, "seal", { rev = d.rev }, saves, T + s) end
		if Rules.tick(d, saves, T + s) == "swap" then got = Rules.change(d, saves, T + s, names) break end
	end
	assert(got, "no swap")
	local _, x = next(got["2"].wands)
	return x
end
local x = deal({ ["1"] = "Jo", ["2"] = "Marlow" })
check(x.owners and #x.owners == 2 and x.owners[2].name == "Marlow" and x.maker == "Jo", "a trade writes it down")
check(a.wands.w1.owners == nil, "and only in the new save")
check(deal(nil).owners == nil, "without names nothing is written")
print(if fails == 0 then "craft_story: ok" else "craft_story: " .. fails .. " FAILED")
if fails > 0 then error("craft_story") end
