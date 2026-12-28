--!nocheck
-- lune run tools/tests/home_hard     how hard is it to catch the Hushed? A sensible player picks tests until the customer's patience runs low, and reads each result right 9 times in 10. Owner: home lead.
local process = require("@lune/process")
local CaseGen, Items, Balance = require("../../src/shared/CaseGen"), require("../../src/shared/Items"), require("../../src/shared/Balance")
local Random_ = { new = function(s) local x = s return function() x = (x * 48271) % 2147483647 return x / 2147483647 end end }
local cost = { look = 0.0, talk = 0.07 }
local SECONDS = 7 -- to press, see and read one quick check
for _, t in Items.tools do cost[t.id] = t.patience end
local rng = Random_.new(77)
local bad = 0
print("shop  tests there  caught: listens to them / picks at random   honest accused   checks and seconds per customer")
for st = 2, 6 do
	local res = {}
	for _, smart in { true, false } do
		local g, caught, h, wrong, checks, n = 0, 0, 0, 0, 0, 0
		for i = 1, 4000 do
			local c = CaseGen.new(rng, st, st * 4, st, nil, { cat = false })
			local left, acc, tricked = 0.72, false, nil -- the rest of the patience is needed to sell a wand
			local order = Items.toolsFor(st)
			for k = #order, 2, -1 do local j = 1 + math.floor(rng() * k) order[k], order[j] = order[j], order[k] end
			table.insert(order, 1, "look")
			local q = {}
			for _, x in c.questions do table.insert(q, "talk:" .. x.id) end
			for k = 1, #q do table.insert(order, math.min(#order + 1, 2 + math.floor(rng() * #order)), q[k]) end
			if smart and c.flinch then -- goes straight for what they objected to
				local hot = nil
				for ch, w in { papers = { "paper", "coat" }, lens = { "glass", "lens", "through" }, candle = { "candle" }, records = { "book", "look me up" }, bell = { "bell" } } do for _, s in w do if string.find(string.lower(c.flinch), s, 1, true) then hot = ch end end end
				if hot and table.find(order, hot) then table.remove(order, table.find(order, hot)) table.insert(order, 2, hot) end
			end
			for _, o in order do
				local ch, qid = string.match(o, "^(%a+):?(.*)$")
				local spend = (cost[ch] or 0) + SECONDS / Balance.time.patience
				if left < spend then break end
				left -= spend
				checks += 1
				if c.cheats and c.cheats[ch] and tricked ~= ch then -- it came out clean, a little too well: do it again
					tricked = ch
					if left >= spend and rng() < 0.7 then left -= spend checks += 1 else continue end
				end
				for _, e in c.clues do
					if e.channel == ch and (ch ~= "talk" or e.question == qid) then
						local right = rng() < 0.9
						if e.truth == right then acc = true end
					end
				end
				if acc then break end
			end
			n += 1
			if c.guilty then g += 1 if acc then caught += 1 end else h += 1 if acc then wrong += 1 end end
		end
		res[smart] = { caught / g * 100, wrong / h * 100, checks / n }
	end
	print(string.format("  %d       %d            %3.0f%% / %3.0f%%                                    %3.0f%%             %.1f  %ds", st, #Items.toolsFor(st) + 2, res[true][1], res[false][1], res[true][2], res[true][3], res[true][3] * SECONDS))
	if res[true][1] < 50 or res[true][1] > 99 then bad += 1 end
end
print(if bad == 0 then "home_hard: semi-hard" else "home_hard: out of range")
process.exit(if bad == 0 then 0 else 1)
