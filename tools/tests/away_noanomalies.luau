--!nocheck
-- lune run tools/tests/away_noanomalies : Jamie, 28 Dec 18:50: "get rid of the anomalies completely". With the game's own switch (Items.anomalies) as shipped, no customer
-- is a dark wizard, none carries a failed test, no checking tool is offered at any shop size. Owner: old PM chat.
local CaseGen = require("../../src/shared/CaseGen")
local Items = require("../../src/shared/Items")
local fails = 0
local function check(ok, msg) if not ok then fails += 1 if fails < 8 then print("FAIL " .. msg) end end end
check(Items.anomalies == false, "the switch is on: only Jamie turns it back")
local function rngOf(seed)
	local s = seed * 7919 % 2147483647 + 1
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
local n, guilty, failed = 0, 0, 0
for i = 1, 3000 do
	local ch = (i - 1) % 6 + 1
	local ok, c = pcall(CaseGen.new, rngOf(i), ch, 1 + i % 30, ch, nil, { guilty = (i % 5 == 0) or nil })
	check(ok, "CaseGen.new: " .. tostring(c))
	if ok then
		n += 1
		if c.guilty then guilty += 1 end
		for _, clue in c.clues or {} do if type(clue) == "table" and clue.truth == true then failed += 1 end end
	end
end
check(guilty == 0, guilty .. " dark wizards were made")
check(failed == 0, failed .. " failed tests were planted on customers")
for stage = 1, 6 do check(#Items.toolsFor(stage) == 0, "checking tools are still offered at shop " .. stage) end
print(string.format("%d customers made: %d dark wizards, %d failed tests, tools offered at the biggest shop: %d", n, guilty, failed, #Items.toolsFor(6)))
print(if fails == 0 then "away_noanomalies: all good" else "away_noanomalies: " .. fails .. " FAILED")
if fails > 0 then require("@lune/process").exit(1) end
