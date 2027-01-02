--!nonstrict
-- LOOKS (pure). Owner: people. Turns a trade and a roll of the dice into one particular person for the `customer` model.
-- Look = { groups = {slot = option}, colors = {slot = "#hex"}, scale = n }   (slots: header of art/models/people_customer.mjs)
-- Looks.random(rng, { kind = "f"|"m"|"n", age, outfit?, hat?, extra?, groups? (the cover's hints), trade? (cover id) }) -> Look
--   Without `trade` the hints table is matched to its cover, so CaseGen needs no change. Neither given: a passer-by, some of whom are at work.
-- Looks.trades = { cover ids }, Looks.ambrose, Looks.assistant, Looks.pc(coat 1-4), Looks.finish(look) fills in the derived groups.
local Util = require("./Story/Util")
local Covers = require("./Story/Covers")
local Looks = {}
local pick, num, int = Util.pick, Util.num, Util.int

local function rgb(h) return tonumber(string.sub(h, 2, 3), 16), tonumber(string.sub(h, 4, 5), 16), tonumber(string.sub(h, 6, 7), 16) end
local function mix(a, b, t)
	local r, g, bl = rgb(a)
	local r2, g2, b2 = rgb(b)
	return string.format("#%02x%02x%02x", math.floor(r + (r2 - r) * t + 0.5), math.floor(g + (g2 - g) * t + 0.5), math.floor(bl + (b2 - bl) * t + 0.5))
end

local SKIN = { "#f0c8a8", "#e6b896", "#dba67f", "#c98d63", "#a86f49", "#835236", "#5f3b28" }
local HAIR = { "#2b211c", "#3f2a1e", "#5e3d26", "#7d5230", "#a5562a", "#b88446", "#c9a565" }
local GREY = { "#8d8780", "#b9b2a6", "#dcd6c8" }
local EYES = { "#5f8a72", "#5b7f9c", "#7a5a34", "#4c3a26", "#7f8a4a" }
local FACES = { long = { "hook", "long", "bulb" }, round = { "button", "broad", "bulb" }, square = { "broad", "bulb", "hook" }, young = { "snub", "button", "long" } }
local HAIRS = { f = { "bun", "braids", "long", "curly", "wild" }, m = { "short", "swept", "curly", "wild", "short" }, n = { "short", "curly", "long", "swept", "bun" } }

-- every trade has a wardrobe; lists are choices, so two bakers are still two people
local T = {
	baker = { body = { "stout", "stout", "slim" }, head = { "round", "square" }, groups = { outfit = "apron", hat = "baker", extra = "none", cloak = "none" }, outfit = { "#d9cdb4", "#cbb795" }, vest = { "#e9e0cc", "#dcd0b6" }, legs = { "#6a5a48" }, hat = { "#efe8d8" }, trim = { "#a3342c", "#3f6a86" } },
	midwife = { body = { "stout", "slim" }, head = { "round", "long" }, groups = { outfit = "dress", hat = "bonnet", extra = "none", cloak = "short" }, outfit = { "#4d5d7a", "#6a4a63", "#5b6350" }, hat = { "#5c4a5e", "#3f4c63" }, trim = { "#f0e8d6" }, belt = { "#d8ccb2" }, cloak = { "#7a2f36", "#3d4a63" }, vest = { "#efe8d8" } },
	shepherd = { body = { "tall", "slim" }, head = { "long", "square" }, groups = { outfit = "traveller", hat = "wide", extra = "none", cloak = "none" }, outfit = { "#6d7048", "#7a6242" }, trim = { "#a08a5e", "#8f7a58" }, hat = { "#6e5a3c", "#7d6a48" }, legs = { "#5a4c3a" } },
	fishwife = { body = { "stout", "stout", "small" }, head = { "round", "square" }, groups = { outfit = "apron", hat = "bonnet", extra = "none", cloak = "none" }, outfit = { "#7f95a0", "#a8927a", "#5f7f86" }, vest = { "#3b4f52", "#4d463c" }, hat = { "#b9ad92", "#8a3f36" }, trim = { "#e6dcc4" }, legs = { "#3c4348" } },
	lamplighter = { body = { "tall", "slim" }, head = { "long", "young" }, groups = { outfit = "coat", hat = "top", extra = "none", cloak = "none" }, outfit = { "#27395c", "#2f4a4a" }, vest = { "#a8792f", "#7c4a2c" }, hat = { "#26242c" }, trim = { "#d9a648" }, legs = { "#3a3a44" } },
	schoolmaster = { body = { "slim", "tall" }, head = { "long" }, groups = { outfit = "coat", hat = "mortar", extra = "glasses", cloak = "none" }, outfit = { "#4a4438", "#5a4a36" }, vest = { "#6d6048" }, hat = { "#25222b" }, cloak = { "#25222b", "#2b2433" }, legs = { "#38332c" } },
	charcoal = { body = { "slim", "small", "stout" }, head = { "square", "long" }, groups = { outfit = "traveller", hat = "hood", extra = "none", cloak = "none" }, outfit = { "#4a4038", "#54463a" }, trim = { "#5d5145", "#4f4a44" }, cloak = { "#594838", "#4b4a42" }, legs = { "#2f2b28" }, soot = 0.24 },
	coachman = { body = { "stout", "tall" }, head = { "square", "round" }, groups = { outfit = "coat", hat = "top", extra = "scarf", cloak = "none" }, outfit = { "#5a3a26", "#3f4a3a", "#5e2a2a" }, vest = { "#b08a4c" }, hat = { "#3a2a22" }, trim = { "#b2432f", "#c98f3a" }, cloak = { "#6b4530", "#4a5a44", "#7a3530" }, legs = { "#c9b48c" } },
	clerk = { body = { "small", "slim" }, head = { "young", "long", "round" }, groups = { outfit = "coat", hat = "none", extra = "glasses", cloak = "none" }, outfit = { "#5a5f72", "#6a5a4a" }, vest = { "#3d4256" }, legs = { "#44424c" } },
	apothecary = { body = { "slim", "stout", "tall" }, head = { "long", "round" }, groups = { outfit = "robe", hat = "none", extra = "satchel", cloak = "none" }, outfit = { "#3d6f5a", "#5a4a78", "#7a5a2e" }, belt = { "#4a2f1d" } },
	gravedigger = { body = { "tall" }, head = { "long", "square" }, groups = { outfit = "coat", hat = "wide", extra = "none", cloak = "none" }, outfit = { "#44423c", "#3e4038" }, vest = { "#57493a" }, hat = { "#33302c" }, trim = { "#4c4840" }, legs = { "#4d4335" }, pale = 0.12 },
	ratcatcher = { body = { "small", "slim" }, head = { "long", "young" }, groups = { outfit = "traveller", hat = "cap", extra = "satchel", cloak = "none" }, outfit = { "#7a5a3a", "#6b4a2c" }, trim = { "#8c7a52", "#77705a" }, hat = { "#6a5a3e", "#7b4a34" }, legs = { "#4a4438" } },
	bargee = { body = { "stout", "slim" }, head = { "square", "round" }, groups = { outfit = "coat", hat = "cap", extra = "scarf", cloak = "none" }, outfit = { "#2f4660", "#2c5560" }, vest = { "#d8ccb0" }, hat = { "#22303f" }, trim = { "#c2452f", "#d9b04a" }, legs = { "#4a5460" } },
	tinker = { body = { "slim", "stout" }, head = { "round", "long" }, groups = { outfit = "traveller", hat = "wide", extra = "none", cloak = "none" }, outfit = { "#8a4f34", "#6a5a78" }, trim = { "#b08a4c", "#8fa07a" }, hat = { "#5a4632", "#4b5540" }, cloak = { "#7d8a5c", "#8a5a5a" }, legs = { "#4f4a3a" } },
	sweep = { body = { "small", "slim" }, head = { "young", "round" }, groups = { outfit = "coat", hat = "top", extra = "none", cloak = "none" }, outfit = { "#35322f", "#3b3330" }, vest = { "#5c4a3a" }, hat = { "#221f1e" }, trim = { "#7c1526" }, legs = { "#2b2826" }, soot = 0.3 },
}
Looks.trades = {}
local byHints = {}
for _, c in Covers.list or Covers do
	if type(c) == "table" and c.id and T[c.id] then
		table.insert(Looks.trades, c.id)
		if c.look then byHints[c.look] = c.id end
	end
end

function Looks.finish(look)
	local g, c = look.groups, look.colors
	local fit = g.body == "stout" and "stout" or "slim"
	g.fit = g.outfit .. "_" .. fit
	g.cape = g.cloak ~= "none" and g.cloak .. "_" .. fit or nil
	g.face = g.head .. "_" .. g.nose
	g.hairtop = g.hat == "none" and g.hair or nil
	g.lips = g.beard == "none" and (g.head == "long" and "bare" or "bare_" .. g.head) or nil
	g.stache = g.beard ~= "none" and (g.beard == "braided" and "curl" or "full") or nil
	local skin = c.skin or SKIN[2]
	c.blush = c.blush or mix(skin, "#b8503c", 0.05)
	c.lips = c.lips or mix(skin, "#96403a", 0.38)
	c.hand = c.hand or skin
	return look
end

function Looks.random(rng, o)
	o = o or {}
	local kind, age = o.kind or pick(rng, { "f", "m", "n" }), o.age or int(rng, 18, 75)
	local id = o.trade or (o.groups and byHints[o.groups])
	if not id and not o.outfit and not o.hat and num(rng) < 0.6 then id = pick(rng, Looks.trades) end
	local w = id and T[id] or { groups = {} }
	local g, c = {}, {}
	g.trade = id
	g.body = pick(rng, w.body or { "slim", "stout", "tall", "small" })
	g.head = age < 26 and num(rng) < 0.7 and "young" or pick(rng, w.head or { "long", "round", "square" })
	if g.head == "young" and age > 45 then g.head = "long" end
	g.nose = pick(rng, FACES[g.head])
	local old = age > 50 and (age - 50) / 25 or 0
	g.hair = pick(rng, kind == "m" and age > 44 and { "fringe", "short", "wild", "fringe" } or HAIRS[kind] or HAIRS.n)
	g.beard = kind == "m" and age > 22 and pick(rng, age > 48 and { "long", "short", "braided", "none" } or { "none", "short", "none", "braided", "short" }) or "none"
	g.brow = pick(rng, kind == "f" and { "thin", "soft", "soft" } or age > 48 and { "bushy", "heavy" } or { "soft", "bushy", "heavy" })
	g.outfit = w.groups.outfit or o.outfit or pick(rng, { "robe", "coat", "dress", "apron", "traveller" })
	g.hat = w.groups.hat or o.hat or pick(rng, { "none", "none", "pointy", "wide", "cap", "top", "bonnet" })
	g.extra = w.groups.extra or o.extra or pick(rng, { "none", "none", "scarf", "cane", "basket", "glasses", "satchel", "monocle" })
	g.cloak = w.groups.cloak or pick(rng, { "none", "none", "short", "long", "hood" })
	if g.hat == "hood" then g.hair = "short" -- nothing that would push through the cloth
	elseif g.hat == "bonnet" then
		if g.hair ~= "braids" and g.hair ~= "long" then g.hair = "short" end
	elseif g.hat ~= "none" and (g.hair == "wild" or g.hair == "curly" and g.hat == "mortar") then g.hair = "short" end
	-- colours: cloth from the wardrobe, each piece a little faded or fresh
	local tone = math.min(#SKIN, 1 + math.floor(num(rng) ^ 1.25 * #SKIN))
	local skin = SKIN[tone]
	if w.pale then skin = mix(skin, "#b9b6a6", w.pale) end
	if w.soot then skin = mix(skin, "#2c2825", w.soot * 0.55) end
	c.skin = skin
	if w.soot then c.hand = mix(skin, "#2c2825", w.soot * 1.4) end
	local hair = HAIR[int(rng, 1, tone > 5 and 2 or #HAIR)]
	if old > 0 then hair = mix(hair, pick(rng, GREY), math.min(1, 0.35 + old)) end
	c.hair, c.beard = hair, mix(hair, num(rng) < 0.5 and "#7a4a2a" or "#d8d2c6", 0.15)
	c.eyes = pick(rng, EYES)
	local DEF = { { "outfit", { "#8a6c4e", "#3e4f63", "#6a4a63", "#5b6b43", "#7c4a2c" } }, { "vest", { "#7c4a2c", "#6f4a2f", "#4a5a4a" } }, { "trim", { "#a8502c", "#8a7a55", "#d9b26a" } }, { "hat", { "#54392a", "#3d3a44", "#4b5540" } }, { "cloak", { "#3d6f5a", "#7c1526", "#27395c", "#6b5a3a" } }, { "legs", { "#4d4338", "#3b3f48" } }, { "boots", { "#4a3222", "#33261d", "#5c3f28" } }, { "belt", { "#4a2f1d", "#3b2516" } } }
	for _, d in DEF do
		c[d[1]] = mix(pick(rng, w[d[1]] or d[2]), num(rng) < 0.5 and "#2a2320" or "#cdbf9f", num(rng) * 0.12)
	end
	return Looks.finish({ groups = g, colors = c, scale = math.floor((0.95 + 0.09 * num(rng)) * 100 + 0.5) / 100 })
end

Looks.ambrose = Looks.finish({ person = "ambrose", groups = { body = "stout", outfit = "robe", cloak = "long", head = "long", nose = "bulb", hair = "long", beard = "long", brow = "bushy", hat = "wide", extra = "staffL" }, colors = { skin = "#e6b896", cloak = "#2f6b46", outfit = "#6b4a30", hat = "#5a4030", beard = "#b08a5a", hair = "#a07c50", trim = "#a8502c", eyes = "#5f8a72" }, scale = 1 })
-- the collector of the coach (days 4, 7, 10): plum velvet, a top hat, a white pointed beard, a gold eyeglass
Looks.collector = Looks.finish({ person = "collector", groups = { body = "tall", outfit = "coat", cloak = "long", head = "long", nose = "long", hair = "short", beard = "goatee", brow = "bushy", hat = "top", extra = "none" }, colors = { skin = "#6d4630", cloak = "#2c2834", outfit = "#64324f", hat = "#29232c", beard = "#d6d1c7", hair = "#cdc8be", trim = "#b48b3f", eyes = "#4a3524" }, scale = 1 })
Looks.assistant = Looks.finish({ groups = { body = "small", outfit = "apron", cloak = "none", head = "young", nose = "button", hair = "wild", beard = "none", brow = "soft", hat = "none", extra = "glasses" }, colors = { skin = "#f0c8a8", outfit = "#3d6f5a", vest = "#80583a", hair = "#a5562a", eyes = "#7a5a34" }, scale = 0.92 })
local INK = { "#1f4a9a", "#a3202c", "#1f7046", "#b0620f" } -- Theme.ink, one per coat
function Looks.pc(coat)
	local i = (math.max(1, coat or 1) - 1) % 4 + 1
	return Looks.finish({ person = "mate" .. i, -- a real body, with a cloak in the colour of his coat (tools/player_bodies.py); the rest is the old kit, worn until that body is loaded
		groups = { body = "slim", outfit = "coat", cloak = "none", head = "young", nose = ({ "snub", "button", "long", "snub" })[i], hair = ({ "short", "braids", "curly", "swept" })[i], beard = "none", brow = "soft", hat = "none", extra = "none" },
		colors = { skin = SKIN[({ 2, 5, 3, 1 })[i]], outfit = INK[i], hair = HAIR[({ 3, 1, 2, 5 })[i]], eyes = EYES[i] }, scale = 0.95 })
end
return Looks
