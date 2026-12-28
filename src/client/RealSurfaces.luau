--!nonstrict
-- The photographed surfaces (Shared/MaterialSet, pictures in assets/textures) put on while the game runs. Owner: inside.
-- Why not MaterialVariants: a published one is drawn only from its baked TexturePack, and Roblox does not hand ours out (approved, ours, and still "Failure", 28 Dec). The plain pictures do load. So:
--   blocks   a Texture on every face worth seeing: colour, normal and roughness by asset id. Real mip levels, any distance
--   meshes   a SurfaceAppearance made of the same pictures as editable images, near the camera only (those have no mip levels); needs Mesh / Image APIs switched on. Refused = the plain material stays
-- Close-up stages belong to SurfaceMaps, people to their own renderer: both are left alone.
local AssetService = game:GetService("AssetService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Set = require(Shared.MaterialSet)
local IDS = require(Shared.gen.AssetIds).textures or {}
local Real = { faces = 0, meshes = 0, sets = 0 }
local SKIP = { Inspect = true, Forge = true, Bench = true, CoreBench = true, ActorVisuals = true, Actors = true, LaneMirror = true }
local NEAR, FAR = 62, 78 -- studs: a mesh is dressed inside NEAR and undressed outside FAR
local FACES, MESHES = 5000, 900 -- never more than this many
local SMALL_FACE, SMALL_MESH = 1.4, 0.7
local LIFT = 1.28 -- the pictures average about 0.76
local seen = setmetatable({}, { __mode = "k" })
local made, dead = {}, false
local fine -- pixels a side for the mesh pictures: full 1024 on a television or computer, 512 on a phone; halves when the device says no
local meshes, queue, head = {}, {}, 1
local function phone() return UserInputService.TouchEnabled and not GuiService:IsTenFootInterface() end
local function lift(c) return Color3.new(math.min(1, c.R * LIFT), math.min(1, c.G * LIFT), math.min(1, c.B * LIFT)) end
local function uri(id) return "rbxassetid://" .. string.format("%.0f", id) end
local function rowOf(p)
	local row = Set.list[p.Material.Name]
	return if row and IDS[row.set .. "_c"] then row else nil
end
-- ── blocks ──
local SIDES = { { "Top", "X", "Z" }, { "Bottom", "X", "Z" }, { "Front", "X", "Y" }, { "Back", "X", "Y" }, { "Left", "Z", "Y" }, { "Right", "Z", "Y" } }
local function block(p, row)
	local list, s = {}, p.Size
	local at = p.CFrame.Position
	local d = (at - (Real.eye or at)).Magnitude
	local least = if d < 45 then SMALL_FACE elseif d < 90 then 5 else 16 -- a far wall is worth a picture, a far batten is not
	for _, q in SIDES do
		if s[q[2]] * s[q[3]] >= least and not (q[1] == "Bottom" and at.Y < 4) and math.min(s[q[2]], s[q[3]]) > 0.12 and Real.faces < FACES then
			local t = Instance.new("Texture")
			t.Name = "Real"
			t.Face = Enum.NormalId[q[1]]
			t.Texture = uri(IDS[row.set .. "_c"])
			pcall(function()
				t.NormalMapContent = Content.fromUri(uri(IDS[row.set .. "_n"]))
				t.RoughnessMapContent = Content.fromUri(uri(IDS[row.set .. "_r"]))
				if IDS[row.set .. "_m"] then t.MetalnessMapContent = Content.fromUri(uri(IDS[row.set .. "_m"])) end
			end)
			t.StudsPerTileU, t.StudsPerTileV = row.studs, row.studs
			local o = p.CFrame.Position -- neighbours must not show the same knot
			t.OffsetStudsU, t.OffsetStudsV = (o.X * 1.7 + o.Y) % row.studs, (o.Z * 1.3 + o.Y * 0.7) % row.studs
			t.Color3, t.Transparency = lift(p.Color), p.Transparency
			t.Parent = p
			table.insert(list, t)
			Real.faces += 1
		end
	end
	if #list == 0 then return end
	p:GetPropertyChangedSignal("Color"):Connect(function() for _, t in list do t.Color3 = lift(p.Color) end end)
	p:GetPropertyChangedSignal("Transparency"):Connect(function() for _, t in list do t.Transparency = p.Transparency end end)
	p:GetPropertyChangedSignal("Material"):Connect(function() local on = Set.list[p.Material.Name] == row for _, t in list do t.Parent = if on then p else nil end end)
	p.Destroying:Connect(function() Real.faces -= #list end)
end
-- ── meshes ──
local function picture(id, n)
	local big = AssetService:CreateEditableImageAsync(Content.fromUri(uri(id)))
	if big.Size.X <= n then return big end
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	if not img then error("no memory left for editable images") end
	img:DrawImageTransformed(Vector2.new(n / 2, n / 2), Vector2.one * (n / big.Size.X), 0, big, { CombineType = Enum.ImageCombineType.Overwrite, PivotPoint = big.Size / 2 })
	big:Destroy()
	return img
end
local function surface(set) -- one a set, made once. false = being made; nil = cannot be
	if made[set] ~= nil or dead then return made[set] end
	made[set] = false
	fine = fine or (if phone() then 512 else 1024)
	local tried = fine
	task.spawn(function()
		local imgs = {}
		local ok, r = pcall(function()
			local n, c = fine, {}
			for key, k in { ColorMap = "c", NormalMap = "n", RoughnessMap = "r", MetalnessMap = "m" } do
				if IDS[set .. "_" .. k] then
					local img = picture(IDS[set .. "_" .. k], if k == "r" then n / 2 elseif k == "m" then 64 else n)
					table.insert(imgs, img)
					c[key] = Content.fromObject(img)
					task.wait()
				end
			end
			return AssetService:CreateSurfaceAppearanceAsync(c)
		end)
		if ok then
			made[set] = { look = r, images = imgs } -- the images must live on: the surface is drawn from them
			Real.sets += 1
		else
			for _, i in imgs do i:Destroy() end
			if fine > 256 then -- no memory for that much: smaller, and once more
				fine = math.min(fine, tried / 2)
				made[set] = nil
				return
			end
			dead = true
			warn("[RealSurfaces] meshes keep plain materials: " .. tostring(r))
		end
	end)
	return false
end
local function dress(e)
	local s = surface(e.row.set)
	if not s then return end
	local sa = s.look:Clone()
	sa.Name = "Real"
	sa.Color = lift(e.p.Color)
	sa.Parent = e.p
	e.sa = sa
	Real.meshes += 1
end
local function undress(e)
	if e.sa then
		e.sa:Destroy()
		e.sa = nil
		Real.meshes -= 1
	end
end
local function mesh(p, row)
	if p:FindFirstChildWhichIsA("SurfaceAppearance") or p.TextureID ~= "" then return end
	local e = { p = p, row = row, big = p.Size.Magnitude }
	if e.big < SMALL_MESH then return end
	table.insert(meshes, e)
	p:GetPropertyChangedSignal("Color"):Connect(function() if e.sa then e.sa.Color = lift(p.Color) end end)
	p:GetPropertyChangedSignal("Material"):Connect(function()
		undress(e)
		e.row = rowOf(p)
	end)
end
local function skipped(d)
	local q = d
	while q and q.Parent ~= workspace do q = q.Parent end
	return q == nil or SKIP[q.Name] == true or q:FindFirstChildOfClass("Humanoid") ~= nil
end
function Real.take(d) -- true when it was something for us
	if seen[d] or not d:IsA("BasePart") then return false end
	seen[d] = true
	local row = rowOf(d)
	if not row then return false end
	if d:IsA("MeshPart") then mesh(d, row) elseif d:IsA("Part") and d.Shape == Enum.PartType.Block and not d:FindFirstChildWhichIsA("SpecialMesh") then block(d, row) end
	return true
end
local cursor = 1
function Real.step(eye, budget) -- a little work a frame
	Real.eye = eye
	local n = 0
	while head <= #queue and n < budget do
		local d = queue[head]
		queue[head] = false
		head += 1
		if d and d.Parent and not skipped(d) and Real.take(d) then n += 1 end
	end
	if head > #queue and #queue > 0 then table.clear(queue) head = 1 end
	for _ = 1, math.min(#meshes, 60) do
		if cursor > #meshes then cursor = 1 end
		local e = meshes[cursor]
		if not e then break end
		if not e.p.Parent then
			undress(e)
			meshes[cursor] = meshes[#meshes]
			meshes[#meshes] = nil
		else
			local far = (e.p.CFrame.Position - eye).Magnitude - e.big / 2
			if e.sa and far > FAR then undress(e) elseif not e.sa and e.row and not dead and far < NEAR and Real.meshes < MESHES then dress(e) end
			cursor += 1
		end
	end
end
function Real.start()
	if next(IDS) == nil then return end
	if phone() then NEAR, FAR, FACES, MESHES = 34, 46, 2200, 350 end
	workspace.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then table.insert(queue, d) end end)
	for _, d in workspace:GetDescendants() do if d:IsA("BasePart") then table.insert(queue, d) end end
	local cam0 = workspace.CurrentCamera
	local eye = if cam0 then cam0.CFrame.Position else Vector3.zero
	local how = {}
	for _, d in queue do how[d] = (d.CFrame.Position - eye).Magnitude - d.Size.Magnitude end
	table.sort(queue, function(a, b) return how[a] < how[b] end) -- what is close is done first
	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if cam then Real.step(cam.CFrame.Position, 12) end
	end)
end
Real.force = surface -- tests
function Real.fine() return fine end
return Real
