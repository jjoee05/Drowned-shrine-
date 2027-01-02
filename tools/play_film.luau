--!nocheck
-- lune run tools/play_film "catch:3:phoenix:1:stick@1.5,4,7" "brand:2@2,6" ... → build/film/walk.json : moments of the bench's hand games (Shared/CraftPlay) played by a robot. Then node tools/walk_film.mjs --sheet N. Owner: people chat.
-- each: kind : level : core : skill 0..1 : stick|finger @ moments in seconds (or an "a-b" stretch at 12 a second)
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local Bots = require("./tests/play_bots")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local Play, Walk = load("CraftPlay"), load("CraftWalk")
local Life = if process.env.LIFE == "0" then nil else load("HandLife") -- LIFE=0: the bare rules, as it was before 30 Dec 22:00
Bots.Play = Play
local map = serde.decode("json", fs.readFile("build/maps/" .. (require("@lune/process").env.PLACE or "Workroom") .. ".json"))
local m = {}
for _, k in map.markers do m[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local w = Walk.new(m.Origin, m.WandRest, 4)
local function flat(c) local t = { c:GetComponents() } for i, v in t do t[i] = math.round(v * 1e4) / 1e4 end return t end
local function hand(h) if not h then return nil end local p = {} for k, c in h.pose do p[k] = flat(c) end return { wrist = flat(h.wrist), pose = p } end
local COL = { feather = "#c8a06a", whisker = "#b8c48a", unicorn = "#dfe8ff", serpent = "#4fd6b0", phoenix = "#ff8a3c", dragon = "#ff5a2a", none = "#ffc27a" }
local STEP = { carve = "carve", dip = "bind", catch = "core", tug = "core", weave = "core", charm = "core", rebirth = "core", heart = "core", amber = "bind", spiral = "bind", mend = "flick", stitch = "flick", grow = "flick", cups = "flick", stars = "flick", brand = "bind", collar = "bind", silver = "bind", candles = "flick", birds = "flick", surge = "flick" }
local frames = {}
for n, spec in process.args do
	local head, when = string.match(spec, "^(.-)@(.+)$")
	local q = string.split(head, ":")
	local kind, core = q[1], q[3] or "phoenix"
	local tint = "#ff8a3c"
	for k, v in COL do if string.sub(core, 1, #k) == k then tint = v end end
	local g = Play.new(kind, { walk = w, level = tonumber(q[2] or "1"), core = core, color = tint, wood = process.env.WOOD, seed = 5 + n, bright = process.env.BRIGHT == "1" })
	local bot = Bots.new(tonumber(q[4] or "1"), q[5] or "stick", 3 + n)
	local want, life = {}, Life and Life.new(4)
	for _, x in string.split(when, ",") do
		local a, b = string.match(x, "^([%d.]+)%-([%d.]+)$")
		if a then for t = tonumber(a), tonumber(b), 1 / 12 do table.insert(want, t) end else table.insert(want, tonumber(x)) end
	end
	local hold = Play.HOLD[STEP[kind]]
	for _, t in want do
		local o
		while g.t < t and not g.done do
			g:step(1 / 60, bot(g, 1 / 60))
			o = Play.show(w, w:at(hold), g:picture())
			if life then life:step(1 / 60, o) end
		end
		o = o or Play.show(w, w:at(hold), g:picture())
		local props, extra = {}, {}
		for k, p in o.props do props[k] = { flat(p.cf), p.scale and { p.scale.X, p.scale.Y, p.scale.Z } or 1, p.show or 1, p.model } end
		for _, e in o.extra do table.insert(extra, { e.k, flat(e.cf), e.size and { e.size.X, e.size.Y, e.size.Z } or 0, e.color, e.neon and 1 or 0, e.tr or 0, e.model or 0, e.metal and "metal" or e.glass and "glass" or e.skin or 0 }) end
		local lamp = o.lamp and { { o.lamp.p.X, o.lamp.p.Y, o.lamp.p.Z }, o.lamp.color, o.lamp.b } or nil
		table.insert(frames, { t = hold, cam = flat(o.cam), fov = o.fov, st = o.station, r = hand(o.right), l = hand(o.left), props = props, bark = o.bark, pale = o.pale, paleK = o.paleK, oil = o.oil, core = o.core, sealed = o.sealed, rune = o.rune, hot = o.runeHot, heat = o.heat, blow = o.blow, flames = table.clone(o.flames), clock = g.t, extra = extra, lamp = lamp, cm = Play.coreModel(core), dim = o.dim, nw = o.turn and 1 or 0, turn = o.turn and { flat(o.turn.cf), (function() local l = {} for i, v in o.turn.bark do l[i] = v and 1 or 0 end return l end)(), o.turn.k } or nil })
		print(#frames - 1, kind, string.format("%.2f", g.t), g.phase or "", #o.extra, g.prompt)
	end
end
local wicks = {}
for i = 1, 6 do local p = m["Wick" .. i].Position wicks[i] = { p.X, p.Y, p.Z } end
fs.writeDir("build/film")
fs.writeFile("build/film/walk.json", serde.encode("json", { fps = 12, S = 4, frames = frames, events = {}, wicks = wicks, origin = { m.Origin.Position.X, m.Origin.Position.Y, m.Origin.Position.Z } }))
