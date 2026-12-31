--!nocheck
-- lune run tools/reveal_film "95:ember:#ff8a3c@1,3,4.6" "12:owl@2" ... → build/film/walk.json : moments of the reveal (Shared/RevealShow). Then node tools/walk_film.mjs --sheet N. grade : family : colour : seed @ seconds or a-b. Owner: choosing and reveal chat
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local Play, Walk, Show, Power, Items = load("CraftPlay"), load("CraftWalk"), load("RevealShow"), load("WandPower"), load("Items")
local map, m = serde.decode("json", fs.readFile("build/maps/Workroom.json")), {}
for _, k in map.markers do m[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local w = Walk.new(m.Origin, m.WandRest, 4, process.env.WAND)
local function flat(c) local t = { c:GetComponents() } for i, v in t do t[i] = math.round(v * 1e4) / 1e4 end return t end
local function hand(h) if not h then return nil end local p = {} for k, c in h.pose do p[k] = flat(c) end return { wrist = flat(h.wrist), pose = p } end
local frames = {}
for n, spec in process.args do
	local head, when = string.match(spec, "^(.-)@(.+)$")
	local q = string.split(head, ":")
	local fam = q[2] or "ember"
	local core = "none"
	for id, f in Power.CORE do if f == fam then core = id end end
	local style = Power.of({ core = core, wood = "yew", grade = tonumber(q[1]) }, Items)
	local s = Show.new({ rare = { math.clamp(math.floor(tonumber(q[1]) / 14), 1, 7), ({ "#b9aa94", "#8fbf6a", "#5aa0e8", "#b06af0", "#ffb02e", "#ff4a3a", "#f4f0ff" })[math.clamp(math.floor(tonumber(q[1]) / 14), 1, 7)] }, walk = w, grade = tonumber(q[1]), family = fam, color = style.color, color2 = style.color2, seed = tonumber(q[4] or n), glyph = Items.rune.leaf.glyph })
	local roll = nil
	if q[5] then -- grade:family:colour:seed:rarity = the roll before it
		local Luck, Roll = load("Luck"), load("RevealRoll")
		local cs = {}
		for i, e in Luck.RARITY do cs[i] = e.color end
		roll = Roll.new({ r = tonumber(q[5]), colors = cs, ref = Show.new({ walk = w, grade = 99, family = "plain", color = style.color, seed = n }), seed = 3 })
	end
	local want = {}
	for _, x in string.split(when, ",") do
		local a, b = string.match(x, "^([%d.]+)%-([%d.]+)$")
		if a then for t = tonumber(a), tonumber(b), 1 / 24 do table.insert(want, t) end else table.insert(want, tonumber(x)) end
	end
	for _, t in want do
		if roll and t > 90 then t = roll.stop + (t - 100) * roll.long end -- 100.3 = three tenths into the burst
		if roll then while roll.t < t and not roll.done do roll:step(1 / 60) end else while s.t < t do s:step(1 / 60, 0, 0) end end
		local hold = Play.HOLD.flick
		local o = Play.show(w, w:at(hold), (roll or s):picture())
		local props, extra = {}, {}
		for k, p in o.props do props[k] = { flat(p.cf), p.scale and { p.scale.X, p.scale.Y, p.scale.Z } or 1, p.show or 1, p.model } end
		for _, e in o.extra do table.insert(extra, { e.k, flat(e.cf), e.size and { e.size.X, e.size.Y, e.size.Z } or 0, e.color, e.neon and 1 or 0, e.tr or 0, e.model or 0, e.metal and "metal" or e.skin or 0 }) end
		local lamp = o.lamp and { { o.lamp.p.X, o.lamp.p.Y, o.lamp.p.Z }, o.lamp.color, o.lamp.b } or nil
		table.insert(frames, { t = hold, cam = flat(o.cam), fov = o.fov, st = 3 + 0.95 * (1 - (roll or s).dim), r = hand(o.right), l = nil, props = props, bark = 99, pale = 99, paleK = 1, oil = 1, core = 1, sealed = 1, rune = 1, hot = 0, heat = 0, blow = 0, flames = o.flames, extra = if #extra > 0 then extra else { { "ball", flat(R.CFrame.new(0, 0, 0)), { 0.02, 0.02, 0.02 }, { 0, 0, 0 }, 0, 1, 0, 0 } }, lamp = lamp })
		print(#frames - 1, head, string.format("%.2f", s.t), #o.extra)
	end
end
local wicks = {}
for i = 1, 6 do local p = m["Wick" .. i].Position wicks[i] = { p.X, p.Y, p.Z } end
fs.writeDir("build/film")
fs.writeFile("build/film/walk.json", serde.encode("json", { fps = 24, S = 4, frames = frames, events = {}, wicks = wicks, origin = { m.Origin.Position.X, m.Origin.Position.Y, m.Origin.Position.Z } }))
