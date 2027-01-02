--!nocheck
-- lune run tools/walk_film [fps] [t0] [t1] → build/film/walk.json : Shared/CraftWalk on world/Workroom, frame by frame. Then node tools/walk_film.mjs. No Roblox.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local FPS, T0, T1 = tonumber(process.args[1] or "30"), tonumber(process.args[2] or "0"), tonumber(process.args[3] or "999")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local Walk = load("CraftWalk")
local map = serde.decode("json", fs.readFile("build/maps/" .. (require("@lune/process").env.PLACE or "Workroom") .. ".json"))
local m = {}
for _, k in map.markers do m[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local w = Walk.new(m.Origin, m.WandRest, 4)
local function flat(c) local t = { c:GetComponents() } for i, v in t do t[i] = math.round(v * 1e4) / 1e4 end return t end
local function hand(h) if not h then return nil end local p = {} for k, c in h.pose do p[k] = flat(c) end return { wrist = flat(h.wrist), pose = p } end
local frames, ev = {}, {}
T1 = math.min(T1, Walk.LENGTH)
local bend = { 0, 0 }
for i = 0, math.floor((T1 - T0) * FPS) do
	local t = T0 + i / FPS
	local o = w:at(t)
	local props = {}
	for n, p in o.props do props[n] = { flat(p.cf), p.scale and { p.scale.X, p.scale.Y, p.scale.Z } or 1, p.show or 1, p.model } end
	local seep = nil
	if o.sink then local p = (o.props.wand.cf * R.CFrame.new(0, 0, o.sink.z * 4)).Position + R.Vector3.new(0, 0, 0.28 * 4) seep = { { p.X, p.Y, p.Z }, { 1, 0.5, 0.16 }, 1.5 * o.sink.b } end -- the light that goes down through the wood (client/CraftStage)
	table.insert(frames, { lamp = seep, fire = o.atFire, t = t, cam = flat(o.cam), fov = o.fov, st = o.station, r = hand(o.right), l = hand(o.left), props = props, bark = o.bark, pale = o.pale, paleK = o.paleK, oil = o.oil, core = o.core, sealed = o.sealed, rune = o.rune, hot = o.runeHot, heat = o.heat, blow = o.blow, flames = o.flames, candle = o.candle and { o.candle.X, o.candle.Y, o.candle.Z } })
	for _, e in w:events(t - 1 / FPS, t) do table.insert(ev, { i, e[2], e[3], e[4] }) end
end
local wicks = {}
for i = 1, 6 do local p = m["Wick" .. i].Position wicks[i] = { p.X, p.Y, p.Z } end
fs.writeFile("build/film/walk.json", serde.encode("json", { fps = FPS, S = 4, frames = frames, events = ev, wicks = wicks, origin = { m.Origin.Position.X, m.Origin.Position.Y, m.Origin.Position.Z } }))
print(#frames, "frames, length", Walk.LENGTH)
