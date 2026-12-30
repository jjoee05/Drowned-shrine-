--!nocheck
-- lune run tools/day_mothfilm <out dir> <old|new> <t,t,..> <camx,y,z|tx,ty,tz|fov> : the moth that guides you, on its way to the counter and sitting there, for tools/day_film.py. "old" = as it flew until 30 Dec. Owner: day
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local E = { CFrame = R.CFrame, Vector3 = R.Vector3, Color3 = R.Color3, Enum = R.Enum }
local Moth = luau.load(fs.readFile("src/shared/DayMoth.luau"), { environment = E })()
local Def = if process.args[2] == "old" then require("../src/shared/gen/Models").day_moth else serde.decode("json", fs.readFile("build/geo/day_mothp.json")) -- node tools/day_mothgeo.mjs first
local V3, CF, A = R.Vector3.new, R.CFrame.new, R.CFrame.Angles
local out, old, times, n = process.args[1], process.args[2] == "old", {}, {}
for x in string.gmatch(process.args[3], "[^,]+") do table.insert(times, tonumber(x)) end
for x in string.gmatch(process.args[4], "[^,|]+") do table.insert(n, tonumber(x)) end
local from, seat = V3(3.6, 5.2, -0.6), V3(tonumber(process.args[5]) or 0.1, tonumber(process.args[6]) or 3.76, tonumber(process.args[7]) or -3.3)
local bones = {}
for _, b in Def.bones do bones[b[1] or b.name] = b end
local m, dt, t = Moth.new(3, from), 1 / 60, 0
local function oldAt(x)
	local to = seat + V3(0, 0.9, 0)
	if x > 1.9 then local a = (x - 1.9) * 1.9 return to + V3(math.cos(a) * 0.42, 0.16 * math.sin(x * 2.7), math.sin(a) * 0.42) end
	local u = x / 1.9 local e = u * u * (3 - 2 * u) local s = V3(-(to - from).Z, 0, (to - from).X).Unit local l = math.sin(u * math.pi)
	return from:Lerp(to, e) + V3(0, l * 1.1 + math.sin(u * 19) * 0.12 * l, 0) + s * math.sin(u * 7.5) * 0.7 * l
end
for k, at in times do
	while t < at do Moth.step(m, dt, seat, seat) t += dt end
	local cf, w = m.cf, Moth.wings(m)
	if old then
		local p, q = oldAt(at), oldAt(at + 0.02)
		cf = R.CFrame.lookAt(p, p + V3(q.X - p.X, (q.Y - p.Y) * 0.4, q.Z - p.Z))
		local a, b, s = 0.32 + math.sin(at * 31) * 0.8, 0.22 + math.sin(at * 31 - 0.7) * 0.62, 0.1 * math.sin(at * 31 + 1)
		w = { ForeR = A(0, s, a), ForeL = A(0, -s, -a), HindR = A(0, 0, b), HindL = A(0, 0, -b) }
	end
	local parts = {}
	for _, pc in Def.pieces do
		local b = bones[pc.bone]
		local o = if b then V3(b[3] or b.pos[1], b[4] or b.pos[2], b[5] or b.pos[3]) else V3(0, 0, 0)
		local c = cf * CF(o * 0.95) * (w[pc.bone] or CF()) * CF((V3(pc.pos[1], pc.pos[2], pc.pos[3]) - o) * 0.95)
		table.insert(parts, { s = "Part", z = { pc.size[1] * 0.95, pc.size[2] * 0.95, pc.size[3] * 0.95 }, c = { c:GetComponents() }, k = string.sub(pc.color, 2), m = pc.mat or "Fabric", t = 0, r = 0, sh = false, e = (if old then "day_moth__" else "day_mothp__") .. pc.id })
	end
	local cam = R.CFrame.lookAt(V3(n[1], n[2], n[3]), if n[7] and n[8] then cf.Position else V3(n[4], n[5], n[6]))
	fs.writeFile(`{out}/f{k}.json`, serde.encode("json", { parts = parts, lights = { { a = 0, b = if old then 1.15 else 0.6, d = { 0, 0, -1 }, k = "ffbe6e", kind = "PointLight", n = "Light", p = { cf.X, cf.Y + (if old then 0.02 else 1.1), cf.Z }, r = 11, sh = false } }, cam = { cam:GetComponents() }, fov = n[7], dim = 0, bars = 0 }))
end
