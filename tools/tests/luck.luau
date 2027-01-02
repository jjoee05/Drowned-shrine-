--!nocheck
-- lune run tools/tests/luck : what luck gives at each bench. Owner: people chat.
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local cache = {}
local function load(n) if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end return cache[n] end
local Luck, Items, WM = load("Luck"), load("Items"), load("WandMath")
local fails, s = 0, 7
local function check(ok, m) if not ok then fails += 1 print("FAIL " .. m) end end
local function rng() s = (s * 48271) % 2147483647 return s / 2147483647 end
local seen = { { "ash", "feather" }, { "oak", "birch", "whisker" }, { "willow", "heartwood" }, { "unicorn_given" }, { "yew", "serpent" }, { "stormpine", "phoenix" }, { "emberwood", "dragon_cinder" }, { "ghostwood", "dragon_pale_given" } }
local mats, before = {}, 0
do -- what good work was worth: always told when it was a lot, otherwise only while it is new
	check(Luck.workLine(Luck.skill(1), 99) ~= nil and Luck.workLine(Luck.skill(0.75), 5) ~= nil and Luck.workLine(Luck.skill(0.75), 40) == nil and Luck.workLine(Luck.skill(0.5), 5) == nil, "what good work is worth")
end
do -- ten wands: it is said when the lucky one is near, and when it was it
	local d, said = { stage = 1, upgrades = {}, materials = {}, flags = { wandsMade = 0 } }, {}
	for w = 1, 10 do
		local m = Luck.of(d)
		d.flags.wandsMade += 1
		said[w] = Luck.tenthLine({ tenth = m.tenth, left = Luck.of(d).left }) ~= nil
	end
	for w = 1, 10 do check(said[w] == (w == 7 or w == 9 or w == 10), "the lucky tenth, said at wand " .. w) end
end
for b = 1, 8 do
	for _, id in seen[b] do mats[id] = 6 end
	local pats = {} for _, q in Items.patterns do if q.art and q.ch <= math.max(1, b - 2) then pats[q.id] = 1 end end
	local data = { stage = if b > 3 then b - 2 else 1, upgrades = { cart2 = b >= 2, cart3 = b >= 3 }, materials = mats, flags = { patterns = pats, wandsMade = 1 } }
	local L = Luck.of(data)
	do
		local had, q = Luck.had(data), table.clone(data)
		q.materials = table.clone(data.materials)
		check(Luck.brought(had, q) == nil, "nothing brought, nothing said")
		q.materials.heartwood = (q.materials.heartwood or 0) + 2
		q.materials.dragon_pale = 1
		local s = Luck.brought(had, q)
		check(s ~= nil and string.find(s, "more luck", 1, true) ~= nil and (string.find(s, "New at the bench", 1, true) ~= nil) == (b < 7), "a good night says what it was good for: " .. tostring(s))
	end
	check(b == 1 or Luck.NEWS[b] ~= nil, "nobody says what bench " .. b .. " brings")
	for n, x in Luck.LOG do local q = table.clone(data) q.day, q.flags = 7, table.clone(data.flags or {}) q.flags.log = { day = 7, n = n } local a = Luck.of(q).total q.day = 8 check(a >= L.total and Luck.of(q).total == L.total, "a split log is worth " .. x .. ", for its own day only") end
	check(Luck.level(data) == b, "level " .. b)
	check(L.total > before, "luck does not rise at bench " .. b) before = L.total
	local line = string.format("bench %d  luck %6.1f = %g x %g ", b, L.total, L.bench, L.cupboard)
	for _, k in { 0.5, 0.95 } do
		local luck, n, g, v = L.total * Luck.skill(k), { 0, 0, 0, 0, 0, 0, 0 }, 0, 0
		for i = 1, 4000 do
			local r = Luck.roll(luck, rng) n[r] += 1
			local d = Luck.wand(r, rng, data)
			check(Items.holds(d.wood, d.pattern), d.wood .. " does not hold " .. d.pattern)
			local w = WM.make({ wood = d.wood, core = d.core, rune = d.rune, pattern = d.pattern, scores = { carve = k, core = k, bind = k, flick = k } })
			g += w.grade v += w.value
		end
		for i = 1, 7 do n[i] = string.format("%.1f", n[i] / 40) end
		line ..= string.format("| skill %.2f  grade %2.0f worth %3.0f  %%: %s ", k, g / 4000, v / 4000, table.concat(n, " "))
	end
	print(line)
	local sum = 0 for _, q in Luck.odds(L.total) do sum += q.chance end check(math.abs(sum - 1) < 1e-9, "odds")
	local last, kinds, same = {}, {}, 0
	for i = 1, 60 do local was = last.core local t = Luck.task(data, rng, last) kinds[t.core .. t.handle .. t.rune] = true if t.core == was and b > 1 then same += 1 end end
	local c = 0 for _ in kinds do c += 1 end
	check(b == 1 or c >= 8 * b / 2, "bench " .. b .. " has only " .. c .. " kinds of making") check(same < 60 and (b < 3 or same == 0), "the same core twice running")
end
print(if fails == 0 then "luck: all good" else "luck: " .. fails .. " failures") if fails > 0 then process.exit(1) end
