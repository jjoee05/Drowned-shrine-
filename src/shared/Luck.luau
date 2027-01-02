--!nonstrict
-- LUCK DECIDES WHAT A WAND BECOMES. Owner: people chat, 30 Dec (Jamie, 18:02: "more luck based to what wand you get, but unlocking the better things gives you higher luck chances ... getting better making score also gives better
-- luck values"). Nobody chooses wood or core any more: you make a plain stick, and at the end the magic decides. Pure: the server rolls with it, the client shows the same numbers.
--   Luck.RARITY[1..7] = { id, name, color, oneIn }        oneIn = at luck 1
--   Luck.of(data) → { total, bench, cupboard, tenth, left }     data = the client's or the server's state. tenth = this one is the lucky tenth; left = how many until it is
--   Luck.skill(0..1) → what the making is worth: x0.6 .. x2.5
--   Luck.odds(luck) → { { r, chance } }, together 1        with more luck the plain ones stop coming altogether: luck lifts the floor as well as the roof
--   Luck.roll(luck, rng) → r        Luck.wand(r, rng, data) → { wood, core, rune, pattern }
--   Luck.task(data, rng, last) → { wood, core, rune, handle, pattern }      what lies on the bench for this one: decides which hand games come (CraftPlay.pick). Every unlock adds to it
local Items = require("./Items")
local Luck = {}
local M = Items.materials
Luck.RARITY = { -- seven steps, five names (Jamie, 2 Jan: "five rarities"): the ids and the numbers are as they were
	{ id = "plain", name = "Common", color = "#b9aa94", oneIn = 1 },
	{ id = "fair", name = "Common", color = "#8fbf6a", oneIn = 3 },
	{ id = "rare", name = "Uncommon", color = "#5aa0e8", oneIn = 12 },
	{ id = "epic", name = "Rare", color = "#b06af0", oneIn = 60 },
	{ id = "legendary", name = "Epic", color = "#ffb02e", oneIn = 500 },
	{ id = "mythic", name = "Legendary", color = "#ff4a3a", oneIn = 5000 },
	{ id = "impossible", name = "Legendary", color = "#f4f0ff", oneIn = 60000 },
}
-- what can come of each: woods and cores
local POOL = {
	{ { "twig", "ash", "ash" }, { "none", "feather", "feather" } },
	{ { "ash", "oak", "birch" }, { "feather", "feather", "whisker" } },
	{ { "oak", "birch", "willow", "heartwood" }, { "whisker", "whisker_given" } },
	{ { "willow", "heartwood", "yew" }, { "unicorn_given", "unicorn_given", "unicorn_taken" } },
	{ { "yew", "stormpine" }, { "serpent", "phoenix" } },
	{ { "stormpine", "emberwood" }, { "dragon_cinder", "dragon_tempest", "dragon_pale" } },
	{ { "emberwood", "ghostwood" }, { "dragon_cinder_given", "dragon_tempest_given", "dragon_pale_given" } },
}
Luck.POOL = POOL
Luck.BENCH = { 1, 1.7, 2.8, 5, 9, 16, 28, 50 } -- handcart, bigger cart, wagon, wagon in town, first shop .. great shop
function Luck.level(data): number
	if data.demo and data.phase == "Demo" then return math.clamp(data.demo.i or 1, 1, 8) end
	local stage = data.stage or 1
	if stage > 1 then return math.clamp(stage + 2, 4, 8) end
	local u = data.upgrades or {}
	return if u.cart3 then 3 elseif u.cart2 then 2 else 1
end
Luck.LOG = { 1.05, 1.15, 1.3 } -- one, two, three good lengths
-- everything you have brought home lifts it for good: a first find much, more of the same a little
function Luck.cupboard(data): number
	if data.demo and data.phase == "Demo" then return 1 + 0.35 * (Luck.level(data) - 1) end
	local x = 1
	for id, n in data.materials or {} do
		local m = M[id]
		if m and (m.kind == "wood" or m.kind == "core") and id ~= "twig" and id ~= "none" and n > 0 then x += m.tier * (0.03 + 0.004 * math.min(n - 1, 10))
		elseif m and id ~= "twig" and id ~= "none" and n > 0 then x += 0.01 end -- a bit of brass from a crow, a lump of resin: people give them as thanks, so they are good for something
	end
	return x
end
-- what a night brought home is good for, in one line, or nil when it changed next to nothing. had = Luck.had(data) before the night
function Luck.had(data)
	local cores = {}
	for _, q in Luck.TASK.core do cores[q[1]] = ((data.materials or {})[q[1]] or 0) > 0 or q[2] <= Luck.level(data) end
	local kinds = {}
	for id, n in data.materials or {} do if n > 0 then kinds[id] = true end end
	return { luck = Luck.cupboard(data), cores = cores, kinds = kinds }
end
function Luck.brought(had, data): string?
	local n = math.floor((Luck.cupboard(data) / had.luck - 1) * 100 + 0.5)
	local new = nil
	for _, q in Luck.TASK.core do if not had.cores[q[1]] and ((data.materials or {})[q[1]] or 0) > 0 then new = M[q[1]].name end end -- on the bench before its time
	local fresh = false
	for id, k in data.materials or {} do if k > 0 and not had.kinds[id] then fresh = true end end
	if not new and (n < 1 or n < 2 and not fresh) then return nil end -- one more oak is not news
	local say = if n >= 1 then `{n}% more luck in every wand from now on.` else ""
	if new then say = `New at the bench: {string.lower((string.gsub(new, " %(.-%)", "")))}. ` .. say end
	return say
end
-- what buying n of this would do, in the catalogue's words; nil = it is no wood and no core
function Luck.worth(data, id: string, n: number): string?
	local m = M[id]
	if not m or (m.kind ~= "wood" and m.kind ~= "core") or id == "twig" or id == "none" then return nil end
	local have = (data.materials or {})[id] or 0
	local with = table.clone(data.materials or {})
	with[id] = have + n
	local up = (Luck.cupboard({ materials = with }) / Luck.cupboard({ materials = data.materials }) - 1) * 100
	if up < 0.05 then return "We have plenty. More of it brings no more luck." end
	if have > 0 then return "We have some already. A very little more luck." end
	return `New to us: {math.max(1, math.floor(up + 0.5))}% more luck in every wand, for good.`
end
local function round(x) return if x >= 20 then math.floor(x + 0.5) elseif x >= 3 then math.floor(x * 10 + 0.5) / 10 else math.floor(x * 100 + 0.5) / 100 end
function Luck.of(data)
	local bench, cup = Luck.BENCH[Luck.level(data)], round(Luck.cupboard(data))
	local n = (data.flags or {}).wandsMade or 0
	local tenth = n % 10 == 9
	-- a log split well this morning (server/Morning): "new wood brings luck" is true for the day. flags.log = { day, n = lengths 1..3 }
	local l = (data.flags or {}).log
	local log = if type(l) == "table" and l.day == data.day then Luck.LOG[l.n] or 1 else 1
	return { bench = bench, cupboard = cup, log = log, tenth = tenth, left = 9 - n % 10, total = round(bench * cup * log * (if tenth then 5 else 1)) }
end
function Luck.skill(s: number): number
	s = math.clamp(s, 0, 1)
	return if s < 0.5 then 0.6 + 0.8 * s elseif s < 0.9 then 1 + (s - 0.5) * 2 else 1.8 + (s - 0.9) * 7
end
-- what good work was worth, said on the wand itself: it multiplies the luck by up to two and a half, and nobody was ever told. nil = nothing worth saying
function Luck.workLine(skill: number?, wands: number?): string?
	local k = math.floor((skill or 1) * 10 + 0.5) / 10
	if k >= 1.8 then return `Beautifully made: {k} times the luck.` end
	if (wands or 99) > 12 then return nil end -- the rest is known by then
	if k >= 1.2 then return `Well made: {k} times the luck.` end
	if k < 1 then return "The better it is made, the more luck it has." end
	return nil
end
local function atLeast(r, luck) return if r == 1 then 1 else math.min(1, luck / Luck.RARITY[r].oneIn) end
function Luck.odds(luck: number)
	local t = {}
	for r = 1, 7 do t[r] = { r = r, chance = atLeast(r, luck) - (if r < 7 then atLeast(r + 1, luck) else 0) } end
	return t
end
function Luck.roll(luck: number, rng): number
	local x = rng()
	for r = 7, 2, -1 do if x < atLeast(r, luck) then return r end end
	return 1
end
local function one(t, rng) return t[math.min(#t, 1 + math.floor(rng() * #t))] end
-- how rare it was, in the words of the label: "1 in 500"
function Luck.oneIn(r: number, luck: number): number return math.max(1, math.floor(1 / math.max(Luck.odds(luck)[r].chance, 1e-9) + 0.5)) end
-- THE KIND (Items.patterns, talk/12_WANDS.md): only what has been learned. Mostly one of this very step; one in five a humbler shape in this step's good wood: from town on luck never stops low again, and without this
-- eighteen Commons would be dead. Is nothing of the step learned yet, the best below it. Wood and core always come from the step that was rolled: what a wand is worth does not change by this
-- Craft, 2 Jan: none of that on the first day, nor for the lucky tenth. And HOME is no more than half, so that every wood and core an order of the Guild can ask for still comes (tools/tests/wands_kinds)
Luck.HUMBLE, Luck.HOME = 0.2, 0.5
function Luck.kinds(r: number, data): ({ any }, { any }) -- of this step, and humbler
	local known, woods = (data.flags or {}).patterns or {}, POOL[r][1]
	local own, low, top = {}, {}, 0
	for _, q in Items.patterns do
		if q.art and q.step and q.step <= r and (known[q.id] or next(q.learn) == nil) then
			local fits = false
			for _, w in woods do if Items.holds(w, q.id) then fits = true break end end
			if fits then
				table.insert(low, q)
				top = math.max(top, q.step)
			end
		end
	end
	for i = #low, 1, -1 do if low[i].step == top then table.insert(own, 1, table.remove(low, i)) end end
	return own, low
end
function Luck.wand(r: number, rng, data)
	local p = POOL[r]
	local own, low = Luck.kinds(r, data)
	local plain = data.day == 1 or (data.flags or {}).wandsMade ~= nil and data.flags.wandsMade % 10 == 9 -- the tenth, as Luck.of counts it
	local q = if #low > 0 and not plain and rng() < Luck.HUMBLE then one(low, rng) elseif #own > 0 then one(own, rng) else Items.pattern.twig
	local woods = {}
	for _, w in p[1] do if Items.holds(w, q.id) then table.insert(woods, w) end end
	local wood, core = one(woods, rng), one(p[2], rng)
	if q.step == r and q.home and rng() < Luck.HOME then wood, core = q.home.wood, q.home.core end
	local runes = {}
	for _, x in Items.runes do if x.id ~= "none" and (x.stage <= (data.stage or 1) or r >= 5 or data.phase == "Demo") then table.insert(runes, x.id) end end
	return { wood = wood, core = core, rune = if r == 1 and rng() < 0.35 then "none" else one(runes, rng), pattern = q.id }
end
-- which bench brings which work. What has been brought home from a night comes earlier.
Luck.TASK = {
	core = { { "feather", 1 }, { "whisker_given", 2 }, { "unicorn_given", 3 }, { "serpent", 4 }, { "phoenix", 5 }, { "dragon_cinder", 6 }, { "dragon_tempest", 7 }, { "dragon_pale", 7 } },
	handle = { { "cord", 1 }, { "bare", 2 }, { "resin", 3 }, { "brass", 4 }, { "carved", 5 } }, -- bare = the rune is burnt in, or poured in silver from bench 6
	rune = { { "spark", 1 }, { "leaf", 1 }, { "grin", 2 }, { "clover", 2 }, { "mending", 3 }, { "needle", 3 }, { "moon", 4 }, { "crown", 5 } },
}
-- what each bench brings, said once when one gets there (server/Game: a new cart, a new shop). Keep in step with TASK and Play.BENCH
Luck.NEWS = {
	[2] = "New at the bench: a troll's whisker, and an iron to burn the rune in. And more luck.",
	[3] = "New at the bench: unicorn hair, and a grip of resin. And more luck.",
	[4] = "New at the bench: a serpent's scale, and a collar for the grip. And more luck.",
	[5] = "New at the bench: a phoenix feather, and a carved grip. And more luck.",
	[6] = "New at the bench: a dragon's string, and silver to pour in the rune. And more luck.",
	[7] = "New at the bench: the strings of two more dragons. And far more luck.",
	[8] = "The best bench there is. Nothing in the world gives more luck.",
}
-- every tenth wand has five times the luck: said on the new wand's page when it is near, and when it was it. roll = CraftReveal's
function Luck.tenthLine(roll): string?
	if roll.tenth then return "That was a lucky one: every tenth wand has five times the luck." end
	if roll.left == 0 then return "The next wand is a lucky one: five times the luck!" end
	if roll.left == 2 then return "Two more, then a lucky one: every tenth has five times the luck." end
	return nil
end
function Luck.task(data, rng, last)
	local level = Luck.level(data)
	last = last or {}
	local function pick(kind)
		local open, new = {}, nil
		for _, q in Luck.TASK[kind] do
			if q[2] <= level or (kind == "core" and ((data.materials or {})[q[1]] or 0) > 0 and data.phase ~= "Demo") then
				if q[1] ~= last[kind] then table.insert(open, q[1]) end
				if not (last.seen or {})[q[1]] and level > 1 then new = q[1] end -- what has just been unlocked comes first
			end
		end
		if #open == 0 then return Luck.TASK[kind][1][1] end
		if new and rng() < 0.75 then return new end
		if kind == "rune" and last.rune ~= "spark" and rng() < 0.22 then return "spark" end -- the candles: everybody's favourite
		return one(open, rng)
	end
	local t = { wood = one({ "ash", "oak", "birch", "willow" }, rng), core = pick("core"), handle = pick("handle"), rune = pick("rune"), pattern = one({ "acorn", "twins", "duel" }, rng) }
	last.seen = last.seen or {}
	for _, k in { "core", "handle", "rune" } do last[k] = t[k] last.seen[t[k]] = true end
	return t
end
return Luck
