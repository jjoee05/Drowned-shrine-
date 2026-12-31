--!nocheck
-- lune run tools/day_lanternshot <out dir> <how many ropes> "<camera x,y,z|target x,y,z|fov>;…" : the paid lanterns over the Lane (Shared/DayLanterns), world space, for tools/day_film.py. Prints where each rope finds its walls. Owner: day.
local fs, serde, process, R, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/process"), require("@lune/roblox"), require("@lune/luau")
local L = luau.load(fs.readFile("src/shared/DayLanterns.luau"), { debugName = "L", environment = { CFrame = R.CFrame, Vector3 = R.Vector3 } })()
local V3, CF = R.Vector3.new, R.CFrame.new
local map = serde.decode("json", fs.readFile("build/maps/Street1.json"))
local root = CF()
for _, m in map.markers do if m.name == "Customer" then root = CF(table.unpack(m.cf)) end end
local back = root:Inverse()
local boxes = {}
for _, p in map.parts do if not (p.t and p.t >= 1) and p.z[2] > 0.8 then table.insert(boxes, { c = CF(table.unpack(p.c)):Inverse(), h = V3(table.unpack(p.z)) / 2, e = p.e }) end end
local function wall(x, dir)
	for _, y in { L.HIGH, L.HIGH - 2, L.HIGH + 2, L.HIGH - 4 } do
		local best, who
		for _, b in boxes do
			local o, d = b.c * V3(x, y, L.MID), b.c:VectorToWorldSpace(V3(0, 0, dir))
			local t0, t1 = 0, L.REACH
			for _, a in { "X", "Y", "Z" } do
				if math.abs(d[a]) < 1e-6 then if math.abs(o[a]) > b.h[a] then t0 = 1e9 end else
					local p, q = (-b.h[a] - o[a]) / d[a], (b.h[a] - o[a]) / d[a]
					t0, t1 = math.max(t0, math.min(p, q)), math.min(t1, math.max(p, q))
				end
			end
			if t0 <= t1 and t0 > 0.1 and (not best or t0 < best) then best, who = t0, b.e end
		end
		if best then return V3(x, y, L.MID + dir * best), who end
	end
end
local G = serde.decode("json", fs.readFile("build/geo/day_paperlantern.json")).pieces
local parts, lights = {}, {}
for i = 1, tonumber(process.args[2]) do
	local x = L.X[i]
	local a, wa = wall(x, 1) local b, wb = wall(x + 1.5, -1)
	print(i, x, a and string.format("%.1f/%.1f %s", a.Y, a.Z, tostring(wa)) or "NO", b and string.format("%.1f/%.1f %s", b.Y, b.Z, tostring(wb)) or "NO")
	a, b = a or V3(x, L.HIGH, -6), b or V3(x + 1.5, L.HIGH, -34)
	local last = a
	for k = 1, 12 do
		local p = L.at(a, b, k / 12)
		local c = back * R.CFrame.lookAt((p + last) / 2, p) * R.CFrame.Angles(0, math.pi / 2, 0)
		table.insert(parts, { s = "Cylinder", z = { (p - last).Magnitude + 0.04, 0.05, 0.05 }, c = { c:GetComponents() }, k = "5f513e", m = "Fabric", t = 0, r = 0, sh = false })
		last = p
	end
	for k = 1, 5 do
		local at = back * CF(L.at(a, b, k / 6)) * R.CFrame.Angles(0, i * 1.7 + k * 2.3, 0)
		local size, color = 1.05 + 0.3 * ((i * 7 + k * 3) % 5) / 5, L.COLOR[(i + k) % #L.COLOR + 1]
		for _, p in G do
			local c = at * CF(V3(p.pos[1], p.pos[2], p.pos[3]) * size)
			table.insert(parts, { s = "Part", z = { p.size[1] * size, p.size[2] * size, p.size[3] * size }, c = { c:GetComponents() }, k = string.sub(if p.mat == "Neon" then color else p.color, 2), m = p.mat, t = 0, r = 0, sh = false, e = "day_paperlantern__" .. p.id })
		end
		if k == 3 and i <= 6 then local p = (at * CF(0, -0.5, 0)).Position table.insert(lights, { a = 0, b = 1.3, d = { 0, 0, -1 }, k = "ffb062", kind = "PointLight", n = "Light", p = { p.X, p.Y, p.Z }, r = 17, sh = false }) end
	end
end
local k = 0
for shot in string.gmatch(process.args[3], "[^;]+") do
	k += 1
	local n = {}
	for x in string.gmatch(shot, "[^,|]+") do table.insert(n, tonumber(x)) end
	local cam = back * R.CFrame.lookAt(V3(n[1], n[2], n[3]), V3(n[4], n[5], n[6]))
	fs.writeFile(`{process.args[1]}/f{k}.json`, serde.encode("json", { t = 1, parts = parts, lights = lights, cam = { cam:GetComponents() }, fov = n[7], dim = 0, bars = 0 }))
end
