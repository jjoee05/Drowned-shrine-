--!nocheck
-- lune run tools/tests/away_surfaces : client/RealSurfaces with a pretend engine: the right level at the right distance, no flicker on the line, nothing leaked, less memory when told no. Owner: inside.
local fs, luau, R, process, task = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process"), require("@lune/task")
local bad = 0
local function check(ok, m) if not ok then bad += 1 print("FAIL " .. m) end end
local function run(limit, leaf, paint)
	local alive, mem, peak = 0, 0, 0
	local function image(n)
		if limit and mem + n * n * 4 > limit then return nil end
		alive += 1 mem += n * n * 4 peak = math.max(peak, mem)
		local i = { Size = R.Vector2.new(n, n), n = n }
		function i:DrawImageTransformed(_, _, _, src) i.from = src.n i.mask = src.mask assert(src.n == n * 2, "not a clean halving: " .. src.n .. " to " .. n) end
		function i:ReadPixelsBuffer(_, z) local b = buffer.create(z.X * z.Y * 4) buffer.fill(b, 0, i.mask and 200 or 90) i.read = (i.read or 0) + z.X * z.Y return b end
		function i:WritePixelsBuffer(at, z, b) i.alpha = buffer.readu8(b, 3) i.colour = buffer.readu8(b, 0) i.cut = (i.cut or 0) + z.X * z.Y end
		function i:Destroy() alive -= 1 mem -= n * n * 4 end
		return i
	end
	local clones = 0
	local function look(n) return { n = n, Clone = function() clones += 1 local s = { n = n } function s:Destroy() clones -= 1 end return s end } end
	local AS = { CreateEditableImageAsync = function(_, u) local i = image(1024) or error("memory") i.mask = u == "rbxassetid://4" return i end, CreateEditableImage = function(_, o) return image(o.Size.X) end, CreateSurfaceAppearanceAsync = function(_, c) return look(c.ColorMap.n) end }
	local sig = { Connect = function() end }
	local ws = { }
	local Content = { fromUri = function(u) return u end, fromObject = function(o) return o end }
	local Set, ids = require("../../src/shared/MaterialSet"), if leaf then { wild_sprays_c = 1, wild_sprays_n = 2, wild_sprays_r = 3, wild_sprays_a = 4 } elseif paint then { town_paint_c = 1, town_paint_n = 2, town_paint_r = 3 } else { wood_c = 1, wood_n = 2, wood_r = 3 }
	local level = 0
	local mods = { MaterialSet = Set, gen = { AssetIds = { textures = ids } } }
	local env = { game = { GetService = function(_, n) return n == "AssetService" and AS or n == "ReplicatedStorage" and { WaitForChild = function() return mods end } or { GetAttribute = function() return level end, TouchEnabled = false, IsTenFootInterface = function() return true end, Heartbeat = sig } end }, workspace = ws, Content = Content, Vector2 = R.Vector2, buffer = buffer, Vector3 = R.Vector3, Color3 = R.Color3, Enum = setmetatable({ AlphaMode = { Transparency = 2 }, ImageCombineType = { Overwrite = 1 } }, { __index = R.Enum }), Instance = R.Instance, task = { spawn = function(f) f() end, wait = function() end }, warn = function(...) print("warn", ...) end }
	env.require = function(x) return x end
	local M = luau.load(fs.readFile("src/client/RealSurfaces.luau"), { debugName = "RealSurfaces", environment = env })()
	local list = {}
	local function mesh(z, size)
		local p = { Parent = ws, Size = R.Vector3.new(size, size, size), CFrame = R.CFrame.new(0, 0, z), Material = R.Enum.Material.Wood, Color = R.Color3.new(.5, .4, .3), TextureID = "", Skin = leaf and "sprays" or nil }
		function p:IsA(c) return c == "BasePart" or c == "MeshPart" end
		function p:FindFirstChildWhichIsA() return nil end
		function p:GetAttribute(k) return p[k] end
		function p:GetPropertyChangedSignal() return sig end
		table.insert(list, p) M.take(p) return p
	end
	mesh(5, 3) mesh(20, 3) mesh(45, 3) mesh(5, .5) mesh(200, 3)
	M.slow = function(n) level = n end
	M.paint = function(z, color, was) -- a painted thing, with an engine that tells of a change of colour later, as Roblox does
		local p = mesh(z, 0) or nil
		p = { Parent = ws, Size = R.Vector3.new(3, 1, 0.2), CFrame = R.CFrame.new(0, 0, z), Material = R.Enum.Material.Wood, TextureID = "", late = {}, at = { Skin = "paint", Paint = was } }
		local c = color
		setmetatable(p, { __index = function(_, k) if k == "Color" then return c end return nil end, __newindex = function(t, k, v)
			if k == "Color" then c = R.Color3.fromRGB(math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255)) return end
			rawset(t, k, v)
		end })
		rawset(p, "IsA", function(_, x) return x == "BasePart" or x == "MeshPart" end)
		rawset(p, "FindFirstChildWhichIsA", function() return nil end)
		rawset(p, "GetAttribute", function(_, k) return p.at[k] end)
		rawset(p, "SetAttribute", function(_, k, v) p.at[k] = v end)
		rawset(p, "GetPropertyChangedSignal", function(_, k) return { Connect = function(_, f) if k == "Color" then p.late[#p.late + 1] = f end end } end)
		M.take(p)
		return p, function() for _, f in p.late do f() end end
	end
	return M, function() return alive, mem, clones, peak end
end
local M, stat = run()
for _ = 1, 40 do M.step(R.Vector3.zero, 10) end
local alive, mem, clones, peak = stat()
check(clones == 4, "four should be dressed, the far one not: " .. clones)
check(alive == 9, "three levels of three pictures should live, no leftovers: " .. alive)
for z = 0, 30 do for _ = 1, 3 do M.step(R.Vector3.new(0, 0, z), 10) end end
local _, _, c2 = stat()
check(c2 <= 5 and c2 >= 1, "clones leak while walking: " .. c2)
local a2 = stat()
check(a2 == 9, "pictures leak while walking: " .. a2)
print(string.format("memory for one set, all levels: %.1f MB, at most %.1f while making", mem / 1e6, peak / 1e6))
local M2, s2 = run(9e6)
for _ = 1, 60 do M2.step(R.Vector3.zero, 10) end
check(M2.fine() < 1024 and select(3, s2()) == 4, "a device that says no must get smaller pictures: " .. tostring(M2.fine()) .. " " .. select(3, s2()))
do -- leaves: the mask goes into the alpha of the picture, whole, at every level; two pictures more for a moment and none for good; gone past 46 studs and when the machine is slow
	local M3, s3 = run(nil, true)
	for _ = 1, 40 do M3.step(R.Vector3.zero, 10) end
	local a3, _, c3 = s3()
	check(c3 == 4 and a3 == 9, `leaves: {c3} dressed, {a3} pictures`)
	for l = 1, 3 do
		local m = M3.force("wild_sprays", l)
		local i = m and m.look and m.images and m.images[1]
		local cut = nil
		for _, q in m and m.images or {} do if q.cut then cut = q end end
		check(cut and cut.cut == cut.n * cut.n and cut.colour == 90 and cut.alpha == math.min(255, math.floor(200 * (if l > 1 then 1.7 else 1.15))), `leaves, level {l}: not cut out`)
	end
	check(M3.left() == 0, "the loading screen would wait for something that never comes: " .. M3.left())
	M3.slow(5)
	for _ = 1, 20 do M3.step(R.Vector3.zero, 10) end
	check(select(3, s3()) == 0 and M3.left() == 0, "a slow machine keeps plain leaves")
end
do -- PAINT IS PAINT: a mesh with a photograph on it does not show its Color (Jamie's phone, 2 Jan: a white sign, a white awning)
	local M4 = run(nil, nil, true)
	local green = R.Color3.fromRGB(47, 74, 56)
	local function is(c, k, w) return math.abs(c.R - w.R * k) < 0.006 and math.abs(c.G - w.G * k) < 0.006 and math.abs(c.B - w.B * k) < 0.006 end
	local far, tellFar = M4.paint(60, green)
	check(far.TextureID == "" and is(far.Color, 0.63, green), "far off a green board is green, as dark as its sheet")
	for _ = 1, 50 do tellFar() end
	check(is(far.Color, 0.63, green), "our own change, told late fifty times, darkens nothing")
	for _ = 1, 40 do M4.step(R.Vector3.new(0, 0, 55), 10) end
	check(is(far.Color, 1, green), "near by the finer surface carries the colour, whole")
	tellFar()
	for _ = 1, 40 do M4.step(R.Vector3.new(0, 0, -60), 10) end
	check(is(far.Color, 0.63, green), "and back again")
	local red = R.Color3.fromRGB(150, 30, 40)
	far.Color = red tellFar()
	check(is(far.Color, 0.63, red), "painted over: red")
	tellFar() tellFar()
	check(is(far.Color, 0.63, red), "and it stays that red")
	local copy = M4.paint(70, far.Color, far.at.Paint)
	check(is(copy.Color, 0.63, red), "a copy of a dressed thing is not darkened twice")
	local white = M4.paint(60, R.Color3.fromRGB(230, 226, 218))
	check(white.TextureID ~= "", "what is nearly white keeps its photograph")
end
print(if bad == 0 then "away_surfaces: all good" else bad .. " failed")
process.exit(if bad == 0 then 0 else 1)
