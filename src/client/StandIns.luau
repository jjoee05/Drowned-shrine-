--!nonstrict
-- Who plays a part while its own model is still being sculpted: a townsperson with a fixed face and clothes, so nobody on the lane is ever invisible. Owner: core fixes.
-- The moment gen/Models has the real model, the real one is used and nothing here runs. ActorRenderer asks:
--   StandIns.cast(model, look, attrs) → model, look, states?   the model to draw, its Look, and a table that translates the part's own anim names (nil = none needed)
--   StandIns.anim(model) → anim function or nil                 for the little animals built here
local Models = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").gen.Models)
local StandIns = {}
local sin, cos, max, exp = math.sin, math.cos, math.max, math.exp

-- groups and colours are the customer's own (art/models/people_customer.mjs); each silhouette follows docs/DESIGN.md
-- the four named people and the players are cast from the townspeople's own kit on purpose: nothing is missing when they appear
local CAST = { hollow = true, brack = true, pip = true, tansy = true, apprentice = true }
local LOOKS = {
	hollow = { -- thin, immaculate, grey: nothing on him has ever been creased
		person = "hollow", -- a body of their own (tools/folk_kin.py); what follows is only for as long as it is loading
		groups = { body = "tall", outfit = "coat", cloak = "long", head = "long", nose = "hook", hair = "swept", beard = "none", brow = "thin", hat = "top", extra = "cane" },
		colors = { skin = "#c9beb4", hair = "#8d9299", outfit = "#5c636d", cloak = "#3f454e", hat = "#3a3f47", trim = "#9aa3ad", eyes = "#7d8a96", vest = "#767d87", legs = "#454b54", boots = "#23262b" }, scale = 1.04,
	},
	brack = { -- huge, cheerful, terrifying to criminals
		person = "brack", -- a body of their own (tools/folk_kin.py); what follows is only for as long as it is loading
		groups = { body = "stout", outfit = "coat", cloak = "short", head = "square", nose = "broad", hair = "bun", beard = "none", brow = "heavy", hat = "cap", extra = "none" },
		colors = { skin = "#d99b78", hair = "#7a3b1f", outfit = "#27395c", cloak = "#1d2b47", hat = "#1d2b47", trim = "#d9a648", vest = "#7c1526", legs = "#2a3040", boots = "#1c1714" }, scale = 1.2,
	},
	pip = { -- newspaper girl, all elbows
		person = "pip", -- a body of their own (tools/folk_kin.py); what follows is only for as long as it is loading
		groups = { body = "small", outfit = "traveller", cloak = "none", head = "young", nose = "snub", hair = "braids", beard = "none", brow = "soft", hat = "cap", extra = "satchel" },
		colors = { skin = "#e9b995", hair = "#c5612a", outfit = "#8a5a33", hat = "#5d6b3c", trim = "#e08a4a", vest = "#a9772f", legs = "#4b4436", boots = "#4a2f1d" }, scale = 0.86,
	},
	tansy = { -- swamp-witch, zero patience
		person = "tansy", -- a body of their own (tools/folk_kin.py); what follows is only for as long as it is loading
		groups = { body = "stout", outfit = "robe", cloak = "hood", head = "round", nose = "long", hair = "wild", beard = "none", brow = "bushy", hat = "pointy", extra = "staff" },
		colors = { skin = "#c69b78", hair = "#a9a694", outfit = "#4d5a34", cloak = "#38452b", hat = "#3b3a26", trim = "#8fa35a", vest = "#6a5a34", legs = "#3a3626", boots = "#2c241a" }, scale = 0.94,
	},
	bark_wight = { -- something that was a tree until it was woken
		groups = { body = "tall", outfit = "robe", cloak = "hood", head = "long", nose = "long", hair = "wild", beard = "long", brow = "bushy", hat = "none", extra = "none" },
		colors = { skin = "#6d5438", blush = "#5c462e", hand = "#5a452d", hair = "#55632f", beard = "#5f6e35", outfit = "#4c3a26", cloak = "#3f4a26", trim = "#7c8a45", eyes = "#ffb45e", lips = "#43331f", legs = "#3f3020", boots = "#33271a" }, scale = 1,
	},
	-- anybody not on this list
	other = { groups = { body = "slim", outfit = "robe", cloak = "short", head = "round", nose = "button", hair = "short", beard = "none", brow = "soft", hat = "none", extra = "none" }, colors = {}, scale = 1 },
}
-- the players: one coat colour each, the same four inks the panels use, and four heads that cannot be mixed up across a dark clearing
local COATS = {
	{ coat = "#2c5aa8", dark = "#1d3c73", hair = "#5a3a22", head = "young", style = "swept", hat = "none", scarf = "scarf" },
	{ coat = "#a3202c", dark = "#6e1620", hair = "#2b1c14", head = "round", style = "curly", hat = "none", scarf = "scarf" },
	{ coat = "#23744a", dark = "#174d32", hair = "#c98a3c", head = "long", style = "long", hat = "none", scarf = "scarf" },
	{ coat = "#c07a1c", dark = "#7f4f12", hair = "#7d2f18", head = "square", style = "braids", hat = "none", scarf = "scarf" },
}
local function apprentice(n)
	local c = COATS[(math.max(1, n) - 1) % 4 + 1]
	return {
		groups = { body = "slim", outfit = "coat", cloak = "none", head = c.head, nose = "button", hair = c.style, beard = "none", brow = "soft", hat = c.hat, extra = c.scarf },
		colors = { hair = c.hair, outfit = c.coat, trim = "#d9a648", vest = c.dark, cloak = c.dark, legs = "#4a3b2b", boots = "#3a2417", belt = "#5b3a20" }, scale = 0.97,
	}
end
-- a wight's own states, said in the townsfolk's words
local STATES = { bark_wight = { windup = "angry", attack = "flick", stunned = "nervous", die = "down", rise = "idle", sleep = "down" } }

-- ── the cat: small enough to build here, and it cannot be played by a person ──
local FUR, PALE, DARK, ROSE = "#4a4038", "#d8c7ab", "#2b2520", "#b97b70"
local cat = {
	height = 1.5, bones = {
		{ "Root", false, 0, 0, 0 }, { "Body", "Root", 0, 0.78, 0 }, { "Chest", "Body", 0, 0.8, -0.34 }, { "Head", "Chest", 0, 1.02, -0.62 }, { "Jaw", "Head", 0, 0.98, -0.78 },
		{ "EarR", "Head", 0.13, 1.24, -0.6 }, { "EarL", "Head", -0.13, 1.24, -0.6 }, { "LegFR", "Chest", 0.14, 0.62, -0.4 }, { "LegFL", "Chest", -0.14, 0.62, -0.4 },
		{ "LegBR", "Body", 0.15, 0.62, 0.38 }, { "LegBL", "Body", -0.15, 0.62, 0.38 }, { "Tail1", "Body", 0, 0.86, 0.52 }, { "Tail2", "Tail1", 0, 0.9, 0.84 }, { "Tail3", "Tail2", 0, 0.94, 1.14 },
	}, pieces = {},
}
do
	local function p(id, bone, x, y, z, a, b, c, color, o)
		local q = { id = id, bone = bone, pos = { x, y, z }, size = { a, b, c }, shape = "Ball", color = color, mat = "Fabric" }
		for k, v in o or {} do q[k] = v end
		table.insert(cat.pieces, q)
	end
	p("belly", "Body", 0, 0.74, 0.12, 0.5, 0.54, 0.96, FUR)
	p("rump", "Body", 0, 0.78, 0.36, 0.54, 0.56, 0.52, FUR)
	p("chest", "Chest", 0, 0.78, -0.3, 0.46, 0.54, 0.56, FUR)
	p("bib", "Chest", 0, 0.74, -0.47, 0.3, 0.4, 0.28, PALE)
	p("skull", "Head", 0, 1.08, -0.66, 0.44, 0.4, 0.42, FUR)
	p("muzzle", "Head", 0, 1.0, -0.85, 0.22, 0.15, 0.15, PALE)
	p("chin", "Jaw", 0, 0.95, -0.83, 0.15, 0.08, 0.12, PALE)
	p("nose", "Head", 0, 1.045, -0.92, 0.05, 0.035, 0.03, ROSE, { mat = "SmoothPlastic", shadow = false })
	for s, q in { [1] = "R", [-1] = "L" } do
		p("eye" .. q, "Head", s * 0.105, 1.12, -0.835, 0.1, 0.1, 0.06, "#e8c24a", { mat = "SmoothPlastic", refl = 0.1, shadow = false })
		p("pupil" .. q, "Head", s * 0.108, 1.12, -0.862, 0.028, 0.082, 0.02, "#0d0a08", { mat = "SmoothPlastic", refl = 0.15, shadow = false })
		p("ear" .. q, "Ear" .. q, s * 0.135, 1.31, -0.6, 0.13, 0.22, 0.07, FUR)
		p("earin" .. q, "Ear" .. q, s * 0.132, 1.29, -0.632, 0.07, 0.14, 0.03, ROSE, { shadow = false })
		p("legf" .. q, "LegF" .. q, s * 0.14, 0.36, -0.4, 0.17, 0.62, 0.18, FUR)
		p("pawf" .. q, "LegF" .. q, s * 0.14, 0.06, -0.44, 0.19, 0.12, 0.25, PALE)
		p("thigh" .. q, "LegB" .. q, s * 0.17, 0.54, 0.4, 0.22, 0.44, 0.38, FUR)
		p("shin" .. q, "LegB" .. q, s * 0.16, 0.24, 0.44, 0.14, 0.4, 0.16, FUR)
		p("pawb" .. q, "LegB" .. q, s * 0.16, 0.06, 0.38, 0.18, 0.12, 0.28, PALE)
		for i = 0, 2 do p(`whisker{q}{i}`, "Head", s * 0.21, 1.02 - i * 0.02, -0.86 + i * 0.03, 0.26, 0.007, 0.007, "#efe6d4", { shape = "Block", mat = "SmoothPlastic", shadow = false }) end
	end
	p("tail1", "Tail1", 0, 0.88, 0.68, 0.17, 0.17, 0.42, FUR)
	p("tail2", "Tail2", 0, 0.92, 0.99, 0.15, 0.15, 0.4, FUR)
	p("tail3", "Tail3", 0, 0.96, 1.27, 0.13, 0.13, 0.36, DARK)
	for i, z in { -0.12, 0.08, 0.28 } do p("stripe" .. i, "Body", 0, 0.94, z, 0.42, 0.24, 0.07, DARK) end
end
-- walk is a real cat's: the hind foot lands where the front foot was, four beats, spine and shoulders rolling. States: idle walk sit sleep purr hiss
local ANG, CF = CFrame.Angles, CFrame.new
local function catAnim(rig, s, t, dt)
	local m = rig.mem
	m.k = m.k or { walk = 0, sit = 0, sleep = 0, hiss = 0, purr = 0, phase = s.seed % 7, yaw = 0, pitch = 0 }
	local k, a = m.k, s.anim
	local function to(name, on, rate) k[name] += ((if on then 1 else 0) - k[name]) * (1 - exp(-dt * rate)) end
	to("walk", a == "walk" and s.speed > 0.4, 7)
	to("sit", a == "sit" or a == "purr", 4)
	to("sleep", a == "sleep", 1.6)
	to("hiss", a == "hiss" and s.animT < 1.6, 16)
	to("purr", a == "purr", 5)
	k.phase = (k.phase + dt * s.speed * 1.15) % (2 * math.pi)
	local w, sit, sl, h, ph = k.walk * (1 - k.sleep), k.sit, k.sleep, k.hiss, k.phase
	local breath = sin(t * (if sl > 0.5 then 1.5 else 2.6) + s.seed) * 0.5 + 0.5
	-- where it is looking: at you, or slowly about, with the quick little stops cats make
	local wantY, wantP = sin(t * 0.31 + s.seed) * 0.5 + (if sin(t * 0.83 + s.seed) > 0.6 then 0.35 else 0), sin(t * 0.47) * 0.12
	if s.lookAt and s.root then
		local v = s.root:PointToObjectSpace(s.lookAt)
		wantY, wantP = math.clamp(math.atan2(-v.X, -v.Z), -1.1, 1.1), math.clamp(math.atan2(v.Y - 1, math.sqrt(v.X * v.X + v.Z * v.Z)), -0.4, 0.8)
	end
	local f = 1 - exp(-dt * 9)
	k.yaw += (wantY * (1 - sl) - k.yaw) * f
	k.pitch += (wantP * (1 - sl) - k.pitch) * f
	local P = rig.pose
	local shiver = k.purr * sin(t * 60) * 0.004
	P.Body = CF(0, w * sin(ph * 2) * 0.025 - sit * 0.3 - sl * 0.46 + h * 0.12 + shiver, sit * 0.06) * ANG(sit * 0.78 + h * 0.1, sin(ph) * 0.05 * w, sin(ph) * 0.06 * w + sl * 0.2)
	P.Chest = CF(0, breath * 0.012, 0) * ANG(-sit * 0.42 - h * 0.25 + sl * 0.05, -sin(ph) * 0.08 * w + sl * 0.5, -sin(ph) * 0.05 * w)
	P.Head = ANG(k.pitch - sit * 0.34 - sl * 0.5 + h * 0.2 - w * 0.05 + sin(ph * 2 + 0.6) * 0.04 * w, k.yaw * (1 - w * 0.6) + sl * 0.7, sl * 0.4 + sin(t * 0.4) * 0.05)
	P.Jaw = ANG(-h * 0.7, 0, 0)
	local twitch = max(0, sin(t * 1.7 + s.seed) - 0.96) * 14
	P.EarR = ANG(h * 0.7, -twitch * 0.5 - h * 0.5, -h * 0.7 - sl * 0.2)
	P.EarL = ANG(h * 0.7, h * 0.5, h * 0.7 + sl * 0.2)
	local function leg(name, off, front)
		local c = ph + off
		local swing, lift = sin(c) * 0.52 * w, max(0, cos(c)) * 0.1 * w
		local fold = if front then -sit * 0.36 + sl * 1.25 else -sit * 0.62 + sl * 1.2
		P[name] = CF(0, lift + sl * (if front then 0.1 else 0.14), if front then -h * 0.04 else -sit * 0.08) * ANG(swing + fold, 0, 0)
	end
	leg("LegBL", 0, false) leg("LegFL", -math.pi / 2, true) leg("LegBR", -math.pi, false) leg("LegFR", -math.pi * 1.5, true)
	local lash = if h > 0.3 then 9 else 1.1
	for i = 1, 3 do -- up like a question mark when walking, wrapped round itself asleep, bolt upright and shaking when cross
		local up = (0.5 - i * 0.12) * w + h * (if i == 1 then 1.2 else 0.1) + 0.12 * (1 - sl) - sit * (if i == 1 then 0.5 else -0.1)
		P["Tail" .. i] = ANG(up, sin(t * lash - i * 0.8 + s.seed) * (0.16 + 0.1 * i) * (1 - sl) + sl * 0.85 + sit * 0.3, 0)
	end
end
local animals = { cat = { def = cat, anim = catAnim } }

local warned = {}
local function copy(t)
	local r = {}
	for k, v in t do r[k] = if type(v) == "table" then copy(v) else v end
	return r
end
function StandIns.anim(model) return animals[model] and animals[model].anim end
function StandIns.cast(model, look, attrs)
	if Models[model] then return model, look, nil end
	if not warned[model] then
		warned[model] = true
		if not (CAST[model]) then warn(`[Actor] no model "{model}" yet: a stand-in plays the part`) end
	end
	local animal = animals[model]
	if animal then
		Models[model] = animal.def
		return model, look, nil
	end
	local base = if model == "apprentice" then apprentice(tonumber(attrs:GetAttribute("Coat")) or 1) else copy(LOOKS[model] or LOOKS.other)
	-- what the server asked for wins over the stand-in's own clothes
	for _, part in { "groups", "colors" } do for k, v in (type(look) == "table" and look[part]) or {} do base[part][k] = v end end
	if type(look) == "table" and look.scale then base.scale *= look.scale end
	if model == "apprentice" and type(look) == "table" then base.person = look.person end -- another player has a real body too (front, 2 Jan)
	return "customer", base, STATES[model]
end
return StandIns
