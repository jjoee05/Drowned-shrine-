--!nocheck
-- lune run tools/tests/away_white : nothing is ever drawn white (Jamie, 2 Jan: "things being like white"). The real forest road, a phone, and everything that can go wrong with a photo: no fine surface at all, an empty one, no place left, a map taken away by the server without a word. Owner: characters.
local fs, luau, R, process, task = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process"), require("@lune/task")
local bad, n = 0, 0
local function check(ok, m) n += 1 if not ok then bad += 1 print("FAIL " .. m) end end
local Set, Tone = require("../../src/shared/MaterialSet"), require("../../src/shared/SheetTone")
local ids = {}
for _, s in Set.skins do ids[s.set .. "_c"], ids[s.set .. "_n"], ids[s.set .. "_r"] = 1, 2, 3 end
for name in Set.skins do check(Tone[name] ~= nil, `the sheet {name} has no colour to lie under it: python3 tools/sheet_tone.py`) end
local function world(mode) -- mode: "fine" | "refused" | "empty"
	local function image(z)
		local i = { Size = R.Vector2.new(z, z) }
		function i:DrawImageTransformed() end
		function i:ReadPixelsBuffer(_, s) local b = buffer.create(s.X * s.Y * 4) buffer.fill(b, 0, if mode == "empty" then 255 else 90) return b end
		function i:WritePixelsBuffer() end
		function i:Destroy() end
		return i
	end
	local AS = { CreateEditableImageAsync = function() if mode == "refused" then error("no") end return image(512) end, CreateEditableImage = function(_, o) return image(o.Size.X) end,
		CreateSurfaceAppearanceAsync = function() return { Clone = function() return { Destroy = function(s) if s.Parent then s.Parent.sa = nil end end } end } end }
	local ws, added = {}, nil
	ws.DescendantAdded = { Connect = function(_, f) added = f end }
	local all = {}
	function ws:GetDescendants() return all end
	local beat
	local services = { AssetService = AS, ReplicatedStorage = { WaitForChild = function() return { MaterialSet = Set, SheetTone = Tone, gen = { AssetIds = { textures = ids } } } end }, Lighting = { GetAttribute = function() return 0 end },
		UserInputService = { TouchEnabled = true }, GuiService = { IsTenFootInterface = function() return false end }, RunService = { Heartbeat = { Connect = function(_, f) beat = f end } } }
	ws.CurrentCamera = { CFrame = R.CFrame.new(20000, 6, 4015) }
	local Inst = { new = function(c) return setmetatable({ ClassName = c }, { __newindex = function(s, k, v) rawset(s, k, v) if k == "Parent" and v then table.insert(v.kids, s) end end }) end }
	local env = setmetatable({ game = { GetService = function(_, k) return services[k] end }, workspace = ws, Instance = Inst, Enum = R.Enum, Vector2 = R.Vector2, Vector3 = R.Vector3, CFrame = R.CFrame, Color3 = R.Color3, Content = { fromUri = function(u) return u end, fromObject = function(o) return o end },
		task = { spawn = function(f, ...) f(...) end, wait = function() end }, warn = function() end, print = function() end, require = function(x) return x end }, { __index = getfenv() })
	local M = luau.load(fs.readFile("src/client/RealSurfaces.luau"), { debugName = "RealSurfaces", environment = env })()
	local W = { M = M, parts = {} }
	function W.part(class, skin, color, cf, size)
		local sigs, v = {}, { Color = color, TextureID = "", Transparency = 0 }
		local p = { ClassName = class, kids = {}, Size = size, CFrame = cf, Material = R.Enum.Material.LeafyGrass, Parent = ws, Shape = R.Enum.PartType.Block, Name = "p" }
		setmetatable(p, { __index = v, __newindex = function(s, k, x) if v[k] ~= nil then v[k] = x for _, f in sigs[k] or {} do f() end else rawset(s, k, x) end end })
		function p:IsA(c) return c == "BasePart" or c == class end
		local at = { Skin = skin }
		function p:GetAttribute(k) return at[k] end
		function p:SetAttribute(k, x) at[k] = x end
		function p:FindFirstChildWhichIsA() return nil end
		function p:FindFirstChildOfClass() return nil end
		function p:GetChildren() return p.kids end
		function p:IsDescendantOf() return p.Parent == ws end
		function p:GetPropertyChangedSignal(k) return { Connect = function(_, f) sigs[k] = sigs[k] or {} table.insert(sigs[k], f) end } end
		table.insert(W.parts, p)
		if added then added(p) else table.insert(all, p) end
		return p
	end
	function W.beat(k) for _ = 1, k do beat() end end
	return W
end
local map = R.deserializeModel(fs.readFile("build/maps/Area_road.rbxm"))[1]
local list = {}
for _, p in map:GetDescendants() do
	local skin = p:IsA("BasePart") and p:GetAttribute("Skin")
	if skin then table.insert(list, { if p.ClassName == "WedgePart" then "WedgePart" else "MeshPart", skin, p.Color, p.CFrame, p.Size }) end
end
check(#list > 2500, `only {#list} pieces of the road have a sheet`)
local function light(c) return 0.3 * c.R + 0.6 * c.G + 0.1 * c.B end
local white = 0
for _, q in list do if light(q[3]) > 0.75 then white += 1 end end
print(`{#list} pieces of the forest road, {white} of them white by themselves`)
for _, mode in { "fine", "refused", "empty" } do
	local W = world(mode)
	for _, q in list do W.part(table.unpack(q)) end
	W.M.start()
	W.beat(600)
	local most = 0
	for _, p in W.parts do most = math.max(most, if string.find("snow lime room_plaster", p:GetAttribute("Skin"), 1, true) then 0 else light(p.Color)) end
	check(most < 0.65, `{mode}: somebody is white: {most}`)
	local c = W.M.count()
	check(c.waiting == 0, `{mode}: {c.waiting} pieces found no place for a photo`)
	local naked = 0
	for i, p in W.parts do
		local own = p.ClassName == "MeshPart" and p.TextureID == "" and not string.find("paint canvas bits jute wool", p:GetAttribute("Skin"), 1, true) or p.ClassName == "WedgePart" and #p.kids == 0 and p.Size.Y * p.Size.Z * 0.5 >= 3 and math.abs(p.CFrame.RightVector.Y) >= 0.25
		if own then naked += 1 end
		local g = p:GetAttribute("Paint")
		check(g and math.abs(g.R - list[i][3].R) < 0.01, `{mode}: the shade for the photo is lost`)
		for _, t in p.kids do if t.ClassName == "Texture" then check(math.abs(t.Color3.R - list[i][3].R) < 0.01, `{mode}: the photo got the wrong shade`) end end
	end
	check(naked == 0, `{mode}: {naked} pieces without any photo`)
	if mode == "empty" then check(c.empty > 0 and c.meshes == 0, "an empty picture was worn") end
	if mode == "fine" then
		check(c.meshes > 0, "nobody wears the fine surface")
		for round = 1, 4 do -- Upgrade, Town and back: the server takes the map away (Parent nil, no Destroying), another comes
			for _, p in W.parts do p.Parent = nil end
			W.parts = {}
			for _, q in list do W.part(table.unpack(q)) end
			W.beat(700)
			local naked2 = 0
			for _, p in W.parts do if p.ClassName == "WedgePart" and #p.kids == 0 and p.Size.Y * p.Size.Z * 0.5 >= 3 and math.abs(p.CFrame.RightVector.Y) >= 0.25 then naked2 += 1 end end
			check(naked2 == 0 and W.M.count().waiting == 0, `after {round} changes of the map {naked2} triangles of ground are bare`)
			check(W.M.count().faces <= 1800, `after {round} changes {W.M.count().faces} places are still taken`)
		end
		local p = W.parts[1]
		p.Color = R.Color3.new(0.5, 0.5, 0.5) -- somebody gives it another shade
		check(math.abs(p:GetAttribute("Paint").R - 0.5) < 0.01 and light(p.Color) < 0.4, "another shade is not taken over")
	end
end
print(if bad == 0 then `away_white: all good, {n} checks` else `{bad} of {n} failed`)
process.exit(if bad == 0 then 0 else 1)
