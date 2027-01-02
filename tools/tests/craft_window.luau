--!nocheck
-- lune run tools/tests/craft_window : the Great Window: can every stand be filled, what it pays, and that no wand is ever lost or doubled in it. Owner: craft.
local W, Items, WandMath = require("../../src/shared/GreatWindow"), require("../../src/shared/Items"), require("../../src/shared/WandMath")
local fails = 0
local function check(ok, msg) if not ok then fails = fails + 1 print("FAIL " .. msg) end end
check(W.ON == false, "off until the stands are built and the old PM turns it")
-- every stand: how many ways lead to it with steady, not perfect, hands, and in how many woods
local ways, woods, plain = {}, {}, {}
for _, wood in ipairs(Items.woods) do for _, core in ipairs(Items.cores) do for _, rune in ipairs(Items.runes) do
	local w = WandMath.make({ wood = wood, core = core, rune = rune.id, pattern = "twig", maker = "r", scores = { carve = 0.8, core = 0.8, bind = 0.8, flick = 0.8 } })
	local id = W.stand(w)
	if id then
		ways[id] = (ways[id] or 0) + 1
		woods[id] = woods[id] or {}
		woods[id][wood] = true
		if Items.materials[wood].tier <= 5 and Items.materials[core].tier <= 5 then plain[id] = (plain[id] or 0) + 1 end
	end
end end end
for _, s in ipairs(W.STANDS) do
	local n = 0
	for _ in pairs(woods[s.id] or {}) do n = n + 1 end
	print(s.id .. ": " .. (ways[s.id] or 0) .. " ways, " .. n .. " woods, " .. (plain[s.id] or 0) .. " without anything from the dragon's mountain")
	check((plain[s.id] or 0) >= 5 and n >= 2, "the stand can be filled more than one way, without the dragon: " .. s.id)
end
-- a thousand days of putting in, taking out, changing about
local KIND = { "care", "power", "precision", "luck", "mischief", "nature" }
local function wand(i, k, g) return { id = "w" .. i, grade = g, aff = { [k] = 1 } } end
local save = { stage = 6, coins = 5, wands = {}, flags = { window = nil } }
local seed, total, crowds = 7, 0, 0
local function r(n) seed = (seed * 48271) % 2147483647 return seed % n + 1 end
for i = 1, 40 do save.wands["w" .. i] = wand(i, KIND[r(6)], 30 + r(70)) total = total + 1 end
save.wands.w1.keep = true
local function all(s)
	local seen, n = {}, 0
	for id, w in pairs(s.wands) do check(w.id == id and not seen[id], "twice in stock") seen[id] = true n = n + 1 end
	for st, w in pairs(s.flags.window or {}) do check(not seen[w.id] and W.stand(w) == st, "on the wrong stand, or twice") seen[w.id] = true n = n + 1 end
	return n
end
for day = 1, 1000 do
	local before = all(save)
	local new, res
	if r(3) == 1 then new = W.take(save, W.STANDS[r(5)].id) else new, res = W.put(save, "w" .. r(42), day) end
	check(all(save) == before, "the old save is not touched")
	if new then
		check(all(new) == total, "no wand lost or made")
		if type(res) == "table" and res.first then crowds = crowds + 1 check(W.crowd(new.flags, day) and not W.crowd(new.flags, day + 1), "a crowd that day and no other") end
		save = new
	end
	local n = W.count(save.flags)
	check(n >= 0 and n <= 5 and W.pay(save.flags) == 1 + 0.05 * n, "pay goes by what stands there now")
end
check(crowds == 5, "each stand draws its crowd once: " .. crowds)
check(save.wands.w1 and save.coins == 5, "what is kept stays, coins are not its business")
local a, why = W.put({ stage = 5, wands = { w = wand(1, "care", 90) }, flags = {} }, "w", 1)
check(a == nil and why == "shop", "only the last shop has the window")
a, why = W.put({ stage = 6, wands = { w = wand(1, "nature", 90) }, flags = {} }, "w", 1)
check(a == nil and why == "other", "no stand for it")
a, why = W.put({ stage = 6, wands = { w = wand(1, "care", 59) }, flags = {} }, "w", 1)
check(a == nil and why == "small", "not good enough")
check(W.count(nil) == 0 and W.pay({ window = 3 }) == 1 and not W.crowd({}, 1) and W.take({ flags = {} }, "care") == nil, "old saves")
print(if fails == 0 then "craft_window: ok" else "craft_window: " .. fails .. " FAILED")
if fails > 0 then error("craft_window") end
