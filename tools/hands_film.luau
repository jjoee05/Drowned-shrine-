--!nocheck
-- lune run tools/hands_film [fps] [wand] > writes build/film/hands.json for tools/hands_film.mjs. Runs the real WandHandling; no Roblox. Owner: hands.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local FPS, wand = tonumber(process.args[1] or "24"), process.args[2] or "wand_f_fine"
local env, cache = { CFrame = R.CFrame, Vector3 = R.Vector3 }, {}
local function load(n)
	if not cache[n] then
		local e = table.clone(env)
		e.require = function(s) return load((string.gsub(s, "^%./", ""))) end
		cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = e })()
	end
	return cache[n]
end
local H = load("WandHandling")
local map = serde.decode("json", fs.readFile("build/maps/Inspect.json"))
local rest
for _, m in map.markers do if m.name == "WandRest" then rest = R.CFrame.new(table.unpack(m.cf)) end end
local h = H.new(wand, rest, 4)
local function flat(c) local t = { c:GetComponents() } for i, v in t do t[i] = math.round(v * 1e5) / 1e5 end return t end
local tp = os.clock()
h:prepare(1e9)
print(string.format('prepared in %.2f s', os.clock() - tp))
local frames, worst, n = {}, { 0, 0, 0, 0, 0 }, math.floor(H.LENGTH * FPS)
local ev, bend, t0 = {}, 0, os.clock()
for i = 0, n do
	local o = h:at(i / FPS)
	local p = {}
	for k, c in o.pose do p[k] = flat(c) end
	table.insert(frames, { wand = flat(o.wand), wrist = flat(o.wrist), pose = p, cam = flat(o.cam), fov = o.fov, candle = { o.candle.X, o.candle.Y, o.candle.Z }, act = o.act })
	for k, m in o.miss do if (o.on[k] or 0) > 0.99 then worst[k] = math.max(worst[k], m) end end
	bend = math.max(bend, o.bend)
	for _, e in h:events((i - 1) / FPS, i / FPS) do table.insert(ev, { i, e[2], e[3], e[4] }) end
end
local ms = (os.clock() - t0) / n * 1000
fs.writeDir("build/film")
fs.writeFile("build/film/hands.json", serde.encode("json", { fps = FPS, S = 4, wand = wand, frames = frames, events = ev, clear = H.CLEAR, candle = H.CANDLE }))
print(#frames, "frames", string.format("%.2f ms each", ms), "bend", math.deg(bend), "worst miss", table.unpack(worst))
for i, x in h:at(5).x do print(i, string.format("%.2f %.2f %.2f %.2f", table.unpack(x))) end
