--!nocheck
-- lune run tools/tests/away_words : words that fit. In a fog nobody is understood, but one hears how it is meant; no two wands of a day, or on the shelf, have one name. Owner: front
local Mock, Bots = require("./mock"), require("./core_bots")
local bad, n = 0, 0
local function check(ok, what) n += 1 if not ok then bad += 1 print("FAIL " .. what) end end
local S = Mock.new({ seed = 3, modules = Bots.missions(nil, 0.85), quiet = true })
S.boot()
local M = function(k) return S.require("src/" .. k .. ".luau") end
local Kinds, Wand, Items = M("shared/DayKinds"), M("shared/WandMath"), M("shared/Items")
local fog, clear = { muffled = true }, {}
for _, l in { Kinds.HELLO, Kinds.MUFFLED, Kinds.GLAD, Kinds.CROSS, { "Mmf?" } } do for _, t in l do check(Kinds.heard(fog, t, "jolly", 0.5) == t, "said twice over: " .. t) end end
for _, t in { "It pulls. Like a dog.", "Mother says hello.", "My own head.", "May I?", "Mm. That is nice." } do
	for i = 0, 10 do
		local r = i / 10
		check(Kinds.heard(clear, t, "jolly", r) == t, "no fog: every word")
		check(table.find(Kinds.GLAD, Kinds.heard(fog, t, "jolly", r)) or t == "Mm. That is nice.", "glad: " .. t)
		check(table.find(Kinds.CROSS, Kinds.heard(fog, t, "angry", r)) or t == "Mm. That is nice.", "cross: " .. t)
		check(table.find(Kinds.MUFFLED, Kinds.heard(fog, t, nil, r)) or t == "Mm. That is nice.", "neither: " .. t)
	end
end
for group, words in Items.nameWords do for _, w in words do
	local taken, got = {}, {}
	for i = 1, #words + 4 do
		local w2 = { name = `The {w} Chair Leg` }
		Wand.christen(w2, taken)
		check(not taken[w2.name], `{group}: {w2.name} twice`)
		if i == 1 then check(w2.name == `The {w} Chair Leg`, "the first keeps its own") end
		taken[w2.name] = true
	end
end end
local odd = { name = "The old stick" }
check(Wand.christen(odd, { ["The old stick"] = true }) == "The old stick", "a name of no known make is left alone")
print(if bad == 0 then `away_words: all good, {n} checks` else `away_words: {bad} of {n} failed`)
if bad > 0 then error("failed", 0) end
