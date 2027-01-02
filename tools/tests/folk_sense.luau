--!nocheck
-- lune run tools/tests/folk_sense   NOBODY TALKS ABOUT WHAT IS NOT THERE. Thousands of visits at every size of the shop: whoever comes, whatever he says first, about the place, and asked about the road. Owner: characters.
-- Fails when somebody at a cart names our door, window, chimney or shelf; when somebody in the Lane speaks of the wood round us; when it is morning at dusk; when a cart has a roof it has not got.
local Pose = require("../folk_pose")
local Case = Pose.load("src/shared/CaseGen.luau")
local Remarks, Lines = Pose.load("src/shared/Story/Remarks.luau"), Pose.load("src/shared/DayLines.luau")
local seed = 11
local function rng() seed = (seed * 48271) % 2147483647 return seed / 2147483647 end
local bad, n, told = 0, 0, {}
local function look(where, text, rules)
	n += 1
	local s = " " .. string.lower(text) .. " "
	for _, q in rules do
		if string.find(s, q) and not told[text] then
			told[text] = true
			bad += 1
			print("FAIL " .. where .. " [" .. q .. "]: " .. text)
		end
	end
end
local DUSK = { "good morning", "^ morning[%.,!]", "^ afternoon[%.,!]" }
local OPEN = { "that door", "your door", "by the door%.", "this window", "that window", "your window", "the window open", "your chimney's been", "new shelf", "ceiling", "upstairs", "came in%.", "your hinge", "our hinge", "the floor" }
local LANE = { "under those trees", "this road has", "in the trees", "only light for miles", "nothing out here", "dark out here", "the awning", "a roof!" }
local SHOP = { "wheel's crying", "our wheel", "the awning", "not got one either", "no chimney%.", "it's got wheels" }
local function rules(stage)
	local l = table.clone(DUSK)
	for _, q in if stage <= 2 then OPEN else SHOP do table.insert(l, q) end
	if stage == 2 then for _, q in LANE do table.insert(l, q) end end
	return l
end
for stage = 1, 6 do
	local R = rules(stage)
	local memory = {}
	for day = 1, 400 do
		for _, c in Case.day(rng, math.min(6, stage), day, stage, 4, { memory = memory, known = {}, people = memory }) do
			if c.special ~= "hollow" then look("stage " .. stage .. " hello", c.greeting, R) end
			for _, q in c.questions do if q.id == "road" then look("stage " .. stage .. " road", q.answer, R) end end
			if c.regular then
				local m = memory[c.regular] or { n = 0 }
				m.n += 1
				memory[c.regular] = m
			end
		end
	end
	for cart = 1, if stage == 1 then 3 else 1 do
		local r = table.clone(R)
		if stage == 1 and cart < 2 then table.insert(r, "a till") table.insert(r, "bigger") end
		if stage == 1 and cart < 3 then table.insert(r, "wagon") table.insert(r, "shelves") end
		for i = 1, 900 do look(`stage {stage} cart {cart} place`, Remarks.place(rng, { stage = stage, cart = cart, late = rng(), outdoors = stage <= 2 }), r) end
	end
end
for key, l in Lines.LIST do if not string.find(key, "^want_") then for _, s in l do look("every day, " .. key, s, rules(1)) end end end
print(if bad == 0 then `FOLK SENSE OK ({n} things said, six sizes of shop)` else `folk_sense: {bad} things said that make no sense, of {n}`)
if bad > 0 then require("@lune/process").exit(1) end
