--!nocheck
-- lune run tools/trick_film [wand_f_fine] [fps] [sheet] → build/film/walk.json for tools/walk_film.mjs: the wand in your own hand (Shared/WandTricks) over the long bench. "sheet" = a few tuning moments only. Owner: hands and interface chat.
local fs, process, serde, luau, R = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local cache = {}
local function load(n)
	if not cache[n] then cache[n] = luau.load(fs.readFile("src/shared/" .. n .. ".luau"), { debugName = n, environment = { CFrame = R.CFrame, Vector3 = R.Vector3, Vector2 = R.Vector2, require = function(s) return load((string.gsub(s, "^%./", ""))) end } })() end
	return cache[n]
end
local Tricks, Walk = load("WandTricks"), load("CraftWalk")
local name, fps, sheet = process.args[1] or "wand_f_fine", tonumber(process.args[2]) or 30, process.args[3] == "sheet"
local map = serde.decode("json", fs.readFile("build/maps/Workroom.json"))
local m = {}
for _, k in map.markers do m[k.name] = R.CFrame.new(table.unpack(k.cf)) end
local walk = Walk.new(m.Origin, m.WandRest, 4)
local still = walk:at(Walk.LENGTH - 0.2)
local function flat(c) local t = { c:GetComponents() } for i, v in t do t[i] = math.round(v * 1e4) / 1e4 end return t end
local w = Tricks.new(name)
while not w:prepare() do end
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local eye = m.Origin * CF(23.4 * 4, 3.3 * 4, 4.2 * 4) * A(math.rad(-9), 0, 0)
local S = 4
local frames, events = {}, {}
local past, bits = {}, {}
local function shot(t)
	local cam = eye * CF(0.05 * math.sin(t * 0.7), 0.05 * math.sin(t * 1.1), 0) * A(0.004 * math.sin(t * 0.8), 0.012 * math.sin(t * 0.45), 0)
	local o = w:pose()
	local function out(c) return cam * (CF(c.Position * S) * c.Rotation) end
	local root = cam * CF(o.root.Position * S)
	local p = {}
	for k, c in o.pose do p[k] = flat(c) end
	local tip = out(o.wand * CF(0, 0, -2.78)).Position
	local extra = {}
	local GOLD = { 1, 0.7, 0.34 }
	for i = 1, #past - 1 do -- rods from place to place, ten to a frame: a line, not beads
		local a, b = past[i], past[i + 1]
		local d = b.p - a.p
		if a.on and b.on and d.Magnitude > 0.004 then
			local k = 1 - i / #past
			table.insert(extra, { "cyl", flat(CF((a.p + b.p) / 2) * CF(V3(0, 0, 0), d) * A(0, math.pi / 2, 0)), { d.Magnitude * 1.08, 0.02 + 0.07 * k, 0.02 + 0.07 * k }, GOLD, 1, 0.72 - 0.66 * k, 0, 0 })
		end
	end
	for i = #bits, 1, -1 do
		local q = bits[i]
		q.v = q.v * 0.94 + V3(0, -9 / fps, 0)
		q.p += q.v / fps
		q.t += 1 / fps
		if q.t > q.l then table.remove(bits, i) else local z = 0.17 * (1 - q.t / q.l) table.insert(extra, { "ball", flat(CF(q.p)), { z, z, z }, GOLD, 1, 0, 0, 0 }) end
	end
	if #extra == 0 then extra = nil end
	table.insert(frames, { t = Walk.LENGTH, cam = flat(cam), fov = 66 - 9 * w.look, st = 3, r = { wrist = flat(root), pose = p }, props = { wand = { flat(out(o.wand)), 1, 1, name } }, bark = 29, pale = 29, paleK = 1, oil = 1, core = 0, sealed = 1, rune = 1, hot = 0.25 + 0.75 * o.glow, heat = 0, blow = 0, flames = { 1, 1, 1, 1, 1, 1 }, clock = t, extra = extra, tip = { tip.X, tip.Y, tip.Z }, trail = o.held and 0 or 1, lamp = { { (cam * V3(-3, 3, -3)).X, (cam * V3(-3, 3, -3)).Y, (cam * V3(-3, 3, -3)).Z }, { 1, 0.85, 0.66 }, 1.3 } })
end
local t = 0
local SUB = 10
function fine(dt) -- the same step in ten small ones, so that the tip leaves a curve
	local all = {}
	for q = 1, SUB do
		for _, e in w:step(dt / SUB) do table.insert(all, e) end
		local o = w:pose()
		table.insert(past, 1, { p = (eye * CF((o.wand * CF(0, 0, -2.78)).Position * S)).Position, on = not o.held })
		past[SUB * 5 + 1] = nil
	end
	return all
end
local function run(sec, each)
	local n = math.round(sec * fps)
	for i = 1, n do
		if each then each(i / fps, 1 / fps) end
		for _, e in fine(1 / fps) do table.insert(events, { #frames, e.name, e.k, 1 })
			if e.name == "perfect" or e.name == "spark" then
				local o = w:pose()
				local at = (eye * CF((o.wand * CF(0, 0, -2.78)).Position * S)).Position
				for k = 1, (if e.name == "perfect" then 26 else 12) do local a, b = k * 2.4, math.sin(k * 7.3) local v = 3 + 5 * math.abs(math.sin(k * 3.1)) table.insert(bits, { p = at, v = V3(math.cos(a) * v, (b + 0.5) * v, math.sin(a) * v), t = 0, l = 0.4 + 0.5 * math.abs(math.sin(k * 5.7)) }) end
			end
		end
		t += 1 / fps
		shot(t)
	end
end
if sheet then
	run(0.1) frames = { frames[#frames] }
	for _, q in { "toss", "spin", "high" } do
		w.act = { name = q, q = Tricks.TRICKS[q], t = 0 }
		local f = Tricks.TRICKS[q].free
		for _, at in { f[1] - 0.16, f[1] + 0.02, (f[1] + f[2]) / 2, f[2] - 0.05, f[2] + 0.06 } do w.act.t = at shot(at) end
	end
	w.act = nil
	w.looking, w.look = true, 0.5 shot(1)
	w.look = 1 shot(1)
	w.tx = 1.2 shot(1)
	w.tx = -1.2 w.ty = 0.5 shot(1)
else
	local function press(at) return function(s) if s >= at and not w._p then w._p = true w:toss() end end end
	run(1.1)
	w:toss("toss")
	run(1.95)
	w:inspect(true)
	run(1.5)
	run(1.3, function(_, dt) w:turn(dt * 2.6, -dt * 0.35) end)
	run(1.5, function(_, dt) w:turn(-dt * 3.1, dt * 0.55) end)
	run(1.0)
	w:inspect(false)
	run(0.9)
	-- the chain: every press on the catch
	w:toss("toss")
	local done, wait = 0, 0
	while done < 7 or w.act or wait < 1.3 do
		local a = w.act
		if a and done < 7 and not w.next and a.t >= a.q.free[2] - 0.05 then if w:toss() then done += 1 end end
		if not a then wait += 1 / fps end
		run(1 / fps)
	end
end
local wicks = {}
for i = 1, 6 do local p = m["Wick" .. i].Position wicks[i] = { p.X, p.Y, p.Z } end
fs.writeDir("build/film")
fs.writeFile("build/film/walk.json", serde.encode("json", { fps = fps, S = 4, frames = frames, events = events, wicks = wicks, origin = { m.Origin.Position.X, m.Origin.Position.Y, m.Origin.Position.Z } }))
print(#frames, "frames", #events, "events")
