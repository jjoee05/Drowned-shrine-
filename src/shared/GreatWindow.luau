--!nonstrict
-- THE GREAT WINDOW: something to make in the last shop (talk/NOW.md, Craft's plan of 2 Jan 08:00). Five stands in the emporium's front window, one for each strength a wand can have. Pure. Owner: craft.
-- ON = false: nobody sees or hears of it until the stands are built (world) and the old PM turns it.
--   W.stand(wand) -> id | nil, why         the one stand it can stand on: its strongest side, Fine or better. why = "small" (not good enough) | "other" (its strength has no stand) | "story"
--   W.put(save, wandId, day) -> new save, result | nil, why      on a COPY. result = { stand, first, back = wand that stood there, full }   why also "gone" | "shop" (not the last shop)
--   W.take(save, stand) -> new save, wand | nil           it comes back into the stock whenever he likes
--   W.count(flags) -> 0..5     W.pay(flags) -> factor on what customers bring to spend     W.crowd(flags, day) -> bool: a stand was filled for the first time today: people at the glass
-- save = { stage, wands, flags }. A wand in the window is in flags.window[stand] and not in wands: it can't be sold, offered, traded or lost at night.
-- Nothing waits for it: the last day comes when it comes, full or empty. flags.windowFirst[stand] = day: each stand draws its crowd once, so changing wands about earns nothing.
local WandMath = require("./WandMath")
local W = {}
W.ON = false
W.STAGE, W.GRADE, W.EACH = 6, 60, 0.05
W.STANDS = {
	{ id = "care", name = "The kind one", text = "For somebody who is ill, or is looking after somebody who is." },
	{ id = "power", name = "The strong one", text = "For doors, storms and very large dogs." },
	{ id = "precision", name = "The exact one", text = "For clockmakers, surgeons, and people who cut bread straight." },
	{ id = "luck", name = "The lucky one", text = "For people who have tried everything else." },
	{ id = "mischief", name = "The other one", text = "Do not put it next to the kind one." },
}
W.byId = {}
for _, s in ipairs(W.STANDS) do W.byId[s.id] = s end
local function copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in pairs(t) do o[k] = copy(v) end
	return o
end
local function window(flags) return if type(flags) == "table" and type(flags.window) == "table" then flags.window else {} end
function W.stand(wand)
	if wand.story or wand.keep then return nil, "story" end
	if (tonumber(wand.grade) or 0) < W.GRADE then return nil, "small" end
	local id = WandMath.strongest(wand.aff or {})
	if not W.byId[id] then return nil, "other" end
	return id
end
function W.count(flags): number
	local n = 0
	for _, s in ipairs(W.STANDS) do if window(flags)[s.id] then n = n + 1 end end
	return n
end
function W.pay(flags): number return 1 + W.EACH * W.count(flags) end
function W.crowd(flags, day: number): boolean
	for _, d in pairs(if type(flags) == "table" and type(flags.windowFirst) == "table" then flags.windowFirst else {}) do if d == day then return true end end
	return false
end
function W.put(save, wandId, day: number)
	if (save.stage or 1) < W.STAGE then return nil, "shop" end
	local w = save.wands and save.wands[wandId]
	if not w then return nil, "gone" end
	local id, why = W.stand(w)
	if not id then return nil, why end
	local new = copy(save)
	local f = new.flags or {}
	new.flags = f
	f.window, f.windowFirst = copy(window(f)), if type(f.windowFirst) == "table" then f.windowFirst else {}
	local back = f.window[id]
	if back then new.wands[back.id] = back end
	f.window[id] = new.wands[wandId]
	new.wands[wandId] = nil
	local first = f.windowFirst[id] == nil
	if first then f.windowFirst[id] = day end
	return new, { stand = id, first = first, back = back, full = W.count(f) == #W.STANDS }
end
function W.take(save, id)
	local w = window(save.flags)[id]
	if not w then return nil end
	local new = copy(save)
	new.wands = new.wands or {}
	new.wands[w.id] = new.flags.window[id]
	new.flags.window[id] = nil
	return new, new.wands[w.id]
end
return W
