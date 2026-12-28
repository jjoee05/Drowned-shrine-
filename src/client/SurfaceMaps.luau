--!nonstrict
-- Puts real surfaces (Shared/SurfaceGen) on mesh pieces at run time: no uploads, no asset ids. Owner: look. Started by Atmosphere for the close-up stages.
--   SurfaceMaps.dress(model)     every MeshPart in it, now and later, gets the surface of its Material. Yields the first time (about a second of work, a few ms a frame)
-- Painted at run time (the experience allows it since 28 Dec 14:00). ReplicatedStorage.Surfaces (server/Meshes) is only the second choice, and only once it is baked.
--   SurfaceMaps.meshesHaveUV     FALSE until the mesh packs are exported with art/lib/uv.mjs. Without UVs a map would show as one smeared colour, so nothing is dressed
-- Needs "Allow Mesh / Image APIs" switched on in the experience's Security settings. If it is off, or the device has no memory to spare, it warns once and the plain materials stay.
-- The images have no mipmaps: near things only. Never dress a street with it.
-- NOT PROVEN IN ROBLOX: deploy/engine_tests/2_surfaces.luau asks the real engine.
local AssetService = game:GetService("AssetService")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = RS:WaitForChild("Shared")
local Gen = require(Shared.SurfaceGen)
local Moods = require(Shared.Moods)

local SurfaceMaps = { meshesHaveUV = false }
SurfaceMaps.kindOf = { Wood = "wood", WoodPlanks = "wood", Brick = "brick", Concrete = "brick", Slate = "brick", Leather = "leather", Metal = "brass", Foil = "brass", CorrodedMetal = "iron" } -- as KIND in art/lib/uv.mjs
local LIFT = 1.3 -- the maps average about 0.75: this gives the piece its brightness back
local SLICE = 0.004 -- seconds of work a frame
local sets, dead = {}, false
local busy, seen = {}, setmetatable({}, { __mode = "k" })

local function image(n, data)
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	if not img then error("no memory left for editable images") end
	img:WritePixelsBuffer(Vector2.zero, img.Size, data)
	return img
end
local function build(kind)
	local n = if UserInputService.TouchEnabled and not GuiService:IsTenFootInterface() then 256 else 512
	local from = os.clock()
	local m = Gen.make(kind, n, function()
		if os.clock() - from > SLICE then
			task.wait()
			from = os.clock()
		end
	end)
	local one = buffer.create(4 * 4 * 4)
	buffer.fill(one, 0, math.round(m.metal * 255))
	local made, content = {}, {}
	local ok, err = pcall(function()
		for key, e in { ColorMap = { n, m.color }, NormalMap = { n, m.normal }, RoughnessMap = { n, m.rough }, MetalnessMap = { 4, one } } do
			local img = image(e[1], e[2])
			table.insert(made, img)
			content[key] = Content.fromObject(img)
			task.wait() -- the engine shows one changed image a frame
		end
	end)
	if not ok then
		for _, img in made do img:Destroy() end
		error(err, 0)
	end
	return { look = AssetService:CreateSurfaceAppearanceAsync(content), images = made } -- the images must stay alive: the surface is drawn from them
end
local function setOf(kind) -- waits its turn if somebody is already making it. nil = not on this device
	while busy[kind] do task.wait() end
	if dead then return nil end
	if sets[kind] then return sets[kind] end
	busy[kind] = true
	local ok, r = pcall(build, kind)
	busy[kind] = nil
	if ok then
		sets[kind] = r
		return r
	end
	-- uploaded pictures instead, but only if they carry a baked TexturePack: without one the live game does not draw them (found by inside, 28 Dec), and plain wood is better than nothing
	local shelf = RS:FindFirstChild("Surfaces")
	local ready = shelf and shelf:GetAttribute("Baked") and shelf:FindFirstChild(kind)
	if ready then
		sets[kind] = { look = ready, images = {} }
		return sets[kind]
	end
	if not dead then warn("[SurfaceMaps] keeping plain materials: " .. tostring(r)) end
	dead = true
	return nil
end
local function follow(part)
	local sa, kind = nil, nil
	local function color()
		if not sa then return end
		local c = part.Color
		sa.Color = Color3.new(math.min(c.R * LIFT, 1), math.min(c.G * LIFT, 1), math.min(c.B * LIFT, 1))
	end
	local function material() -- hot iron turns Neon for a while: then its surface must be off
		local want = SurfaceMaps.kindOf[part.Material.Name]
		if want == kind then return end
		if sa then sa:Destroy() end
		sa, kind = nil, want
		local set = want and setOf(want)
		if not set or kind ~= want or not part.Parent then return end
		sa = set.look:Clone()
		color()
		sa.Parent = part
	end
	part:GetPropertyChangedSignal("Color"):Connect(color)
	part:GetPropertyChangedSignal("Material"):Connect(function() task.spawn(material) end)
	material()
end
function SurfaceMaps.dress(model)
	if not SurfaceMaps.meshesHaveUV or dead then return end
	local function take(d)
		if d:IsA("MeshPart") and not seen[d] then
			seen[d] = true
			follow(d)
		end
	end
	if not seen[model] then
		seen[model] = true
		model.DescendantAdded:Connect(function(d) task.spawn(take, d) end)
	end
	for _, d in model:GetDescendants() do take(d) end
end
function SurfaceMaps.reset() -- gives the memory back (tests)
	for _, s in sets do for _, img in s.images do img:Destroy() end end
	table.clear(sets)
	dead = false
end
function SurfaceMaps.start()
	SurfaceMaps.meshesHaveUV = true -- every pack is exported with UVs since 28 Dec; Jamie switched the Mesh / Image APIs on at 14:00
	-- the crafting stages come and go (server/InspectStage): every new copy is dressed when it arrives
	local names = {}
	for _, row in Moods.stages do names[row.name] = true end
	local function arrived(map) if names[map.Name] then task.spawn(SurfaceMaps.dress, map) end end
	workspace.ChildAdded:Connect(arrived)
	for _, map in workspace:GetChildren() do arrived(map) end
end
return SurfaceMaps
