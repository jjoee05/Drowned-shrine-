--!nocheck
-- lune run tools/demo/rbx <out dir> : every lamp of every place, as it was (version 17) and as Shared/LightPlan and Shared/Moods make it now, for the preview (tools/demo/demo.js?rbx=was|now). Owner: people chat (light)
local fs, serde, R, process, luau = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox"), require("@lune/process"), require("@lune/luau")
local Plan = require("../../src/shared/LightPlan")
local Moods = require("../../src/shared/Moods")
local OUT = process.args[1]
local BAYS = { { -79.8, -33, 1 }, { -69, -33, 1 }, { -55.8, -33, 1 }, { -41.6, -33, 1 }, { -25.6, -33, 1 }, { -9.6, -33, 1 }, { 3.8, -33, 1 }, { 18.2, -33, 1 }, { 57.2, -33, 1 }, { 68.8, -33, 1 }, { 63.8, -1, -1 }, { 81.4, -1, -1 }, { -86.2, -1, -1 } }
local function read(n) return R.deserializeModel(fs.readFile("build/maps/" .. n .. ".rbxm"))[1] end
local PLACES = { cart1 = { { "Area_road", 20000 } }, cart2 = { { "Area_road2", 22500 } }, cart3 = { { "Area_road3", 25000 } } }
for i = 2, 6 do PLACES["shop" .. i] = { { "Street", 0 }, { "Shop" .. i, 0 } } end
local function hex(c) local function h(v) return string.format("%02x", math.clamp(math.round(v * 255), 0, 255)) end return "#" .. h(c[1]) .. h(c[2]) .. h(c[3]) end
for f, list in PLACES do
	for _, now in { false, true } do
		local L, flames = {}, {}
		for _, q in list do
			local m = read(q[1])
			for _, d in m:GetDescendants() do
				if d:IsA("Light") then
					local p = d.Parent.CFrame.Position
					local x, y, z = p.X - q[2], p.Y, if q[2] > 0 then p.Z - 4000 else p.Z
					local b, r, c, sh = d.Brightness, d.Range, "#" .. d.Color:ToHex(), d.Shadows
					local post = d.Parent.Name == "StreetLight" and b > 3
					local inside = string.match(q[1], "^Shop") and z > 0.6
					if now then
						local nb, nr, nc, ns = Plan.lamp(q[1], d.Parent.Name, b, r, c, z)
						b, r, c = nb, nr, nc or c
						if ns ~= nil then sh = ns end
						if post then
							sh = true
							table.insert(L, { p = { x, y, z }, b = Plan.post.core.b, r = Plan.post.core.r, k = c })
							table.insert(L, { p = { x, y, z }, b = Plan.post.wide.b, r = Plan.post.wide.r, k = c })
						end
					end
					table.insert(L, { p = { x, y, z }, b = b, r = r, k = c, sh = sh, inside = inside and true or nil })
				elseif d:IsA("BasePart") and d.Name == "flame" and d.Material.Name == "Neon" then
					local p = d.CFrame.Position
					table.insert(flames, { x = p.X - q[2], y = p.Y, z = if q[2] > 0 then p.Z - 4000 else p.Z, h = math.max(d.Size.Y, 0.15), inside = string.match(q[1], "^Shop") and p.Z > 0.6 })
				end
			end
		end
		local W = {}
		if now then for _, q in list do
			for _, d in read(q[1]):GetDescendants() do
				if d:IsA("BasePart") and d.Material.Name == "Neon" and d.ClassName == "Part" and d.Shape.Name == "Block" then
					local s = d.Size
					local big, small = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
					if d.Name ~= "flame" and small <= 0.35 and s.X + s.Y + s.Z - big - small >= 1.4 and s.Y > 0.5 then
						local c = { d.CFrame:GetComponents() }
						c[1] -= q[2] if q[2] > 0 then c[3] -= 4000 end
						table.insert(W, { c = c, z = { s.X, s.Y, s.Z } })
					end
				end
			end
		end end
		local n = #L
		for _, e in flames do
			local has, range = false, nil
			for i = 1, n do local l = L[i] if (R.Vector3.new(l.p[1] - e.x, l.p[2] - e.y, l.p[3] - e.z)).Magnitude < 2.5 then has, range = true, l.r end end
			range = range or math.clamp(5.5 + e.h * 9, 6.5, 13)
			local F = if now then Plan.flame else { own = 0.85, core = 1.9 }
			if not has then table.insert(L, { p = { e.x, e.y + e.h / 2, e.z }, b = F.own, r = range, k = if now then Plan.color.flame else "#ffa95c", inside = e.inside and true or nil }) end
			table.insert(L, { p = { e.x, e.y + e.h * 0.2, e.z }, b = F.core, r = math.clamp(range * 0.3, 2.4, 4.5), k = if now then Plan.color.flame else "#ffa050", inside = e.inside and true or nil })
		end
		if list[1][1] == "Street" then
			local B = if now then Plan.bay else { b = 1.7, r = 17 }
			for _, q in BAYS do table.insert(L, { p = { q[1], 6, q[2] }, dir = { 0, -4.8, q[3] * 9 }, a = 150, b = B.b, r = B.r, k = if now then Plan.color.window else "#ffbf7a" }) end
		end
		local mood = if string.sub(f, 1, 4) == "cart" then Moods.list.Area_road else Moods.list.Title
		if not now then mood = { bright = 1.0, exposure = 0.08, outdoor = { 0.35, 0.39, 0.56 }, ambient = { 0.15, 0.16, 0.22 }, sun = { 1, 0.68, 0.47 }, air = { 0.55, 0.58, 0.74 }, density = 0.29, bloom = 0.32, bloomAt = 1.7, diffuse = 0.9 } end
		local o, a = mood.outdoor, mood.ambient
		fs.writeFile(`{OUT}/rl_{if now then "now" else "was"}_{f}.json`, serde.encode("json", { unit = 1.7, pow = 1, lights = L, windows = W, mood = { sky = hex({ o[1] + a[1], o[2] + a[2], o[3] + a[3] }), ground = hex({ a[1] + o[1] * 0.3, a[2] + o[2] * 0.3, a[3] + o[3] * 0.3 }), hemi = 1, sun = hex(mood.sun), bright = mood.bright * 0.35, env = mood.diffuse * 0.5, exp = 2 ^ mood.exposure, back = if now then 0.4 else 0.55, fog = hex({ mood.air[1] * 0.35, mood.air[2] * 0.35, mood.air[3] * 0.4 }), near = 60, far = 420, bloom = mood.bloom, at = mood.bloomAt } }))
	end
end
print("lamps written")
