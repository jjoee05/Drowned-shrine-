--!strict
-- GRUMBOLD'S RIDDLES (pure). Owner: writer.
-- Riddles.list = { {id, q, options = {4 strings}, answer = index into options, accept = {lower-case typed answers}, right (Grumbold's line), wrong (his line), hint} }
-- Riddles.pick(rng, n) -> n different riddles, options shuffled (answer index follows)     Riddles.check(riddle, typed) -> boolean
-- Riddles.lines[key] = { Grumbold's lines }  keys: greet again jam_ask jam_yes jam_no sneak_caught ropes_cut all_right all_wrong bye friend whisker
local Util = require("./Util")
local Riddles = {}
Riddles.list = {
	{ id = "footsteps", q = "The more you take, the more you leave behind. What are they?", options = { "Footsteps", "Spoons", "Regrets", "Teeth" }, answer = 1, accept = { "footsteps", "steps" }, right = "Yes. I hear everyone's. They always get quieter.", wrong = "No. But I shall think about it for a year.", hint = "You made some getting here." },
	{ id = "hole", q = "What gets bigger the more you take away?", options = { "A hole", "A troll", "The moon", "A debt" }, answer = 1, accept = { "hole", "a hole" }, right = "A hole! I have several. That one's mine.", wrong = "Wrong. Lovely try. Sit down, you look tired.", hint = "I dig them. For company." },
} :: { any }
Riddles.lines = { greet = { "Stop. This is a bridge. I am the under part." } } :: { [string]: { string } }
function Riddles.pick(rng: any, n: number): { any }
	local out = {}
	for i, r in Util.shuffle(rng, Riddles.list) do
		if i > n then break end
		local c = table.clone(r)
		local right = r.options[r.answer]
		c.options = Util.shuffle(rng, r.options)
		c.answer = table.find(c.options, right)
		table.insert(out, c)
	end
	return out
end
function Riddles.check(riddle: any, typed: string): boolean
	local s = string.gsub(string.lower(typed), "[^%a%s]", "")
	s = string.gsub(string.gsub(s, "^%s*", ""), "%s*$", "")
	for _, a in riddle.accept do if s == a or s == "the " .. a or s == "a " .. a then return true end end
	return false
end
return Riddles
