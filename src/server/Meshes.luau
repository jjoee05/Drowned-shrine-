--!strict
-- Loads uploaded mesh packs into ReplicatedStorage.Meshes and swaps tagged map props for them. Owner: lead.
local RS = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local Ids = require(RS.Shared.gen.AssetIds) :: any
local Meshes = { surfaces = 70582822650588 }
local folder = Instance.new("Folder")
folder.Name = "Meshes"
function Meshes.init()
	folder.Parent = RS
	task.spawn(function()
		local left = 0
		for name, id in Ids.packs or {} do
			left += 1
			task.spawn(function()
				for try = 1, 4 do
					local ok, res = pcall(function() return InsertService:LoadAsset(id) end)
					if ok then
						for _, d in res:GetDescendants() do
							if d:IsA("MeshPart") then
								local key = string.match(d.Name, "^([%w_]+__[%w_]+)")
								if key then
									d.Name = key
									d.Anchored = true
									d.CanCollide = false
									d.CanQuery = false
									d.CanTouch = false
									d.TextureID = ""
									for _, c in d:GetChildren() do c:Destroy() end
									d.Parent = folder
								end
							end
						end
						res:Destroy()
						break
					end
					warn(`[Meshes] pack {name} try {try}: {res}`)
					task.wait(2 * try)
				end
				left -= 1
			end)
		end
		-- real surfaces: five SurfaceAppearances made of uploaded pictures (tools/bench_look), so the game needs no "Mesh / Image APIs" switch. client/SurfaceMaps puts them on.
		task.spawn(function()
			if not next(Ids.packs or {}) then return end -- no meshes, nothing to dress
			for try = 1, 4 do
				local ok, res = pcall(function() return InsertService:LoadAsset(Meshes.surfaces) end)
				local shelf = ok and res:FindFirstChild("Surfaces", true)
				if shelf then
					shelf.Parent = RS
					res:Destroy()
					return
				end
				warn(`[Meshes] surfaces try {try}: {res}`)
				task.wait(2 * try)
			end
		end)
		-- whole people: skinned models (people/export.py), kept as they are in ReplicatedStorage.People
		local people = Instance.new("Folder")
		people.Name = "People"
		people.Parent = RS
		for name, id in Ids.people or {} do
			left += 1
			task.spawn(function()
				for try = 1, 4 do
					local ok, res = pcall(function() return InsertService:LoadAsset(id) end)
					if ok then
						res.Name = name
						for _, d in res:GetDescendants() do
							if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end
						end
						res.Parent = people
						break
					end
					warn(`[Meshes] person {name} try {try}: {res}`)
					task.wait(2 * try)
				end
				left -= 1
			end)
		end
		while left > 0 do task.wait(0.1) end
		folder:SetAttribute("Ready", true)
	end)
end
function Meshes.wait(timeout: number?)
	local t = os.clock()
	while not folder:GetAttribute("Ready") and os.clock() - t < (timeout or 20) do task.wait(0.1) end
end
-- replace placeholder parts under root with the real meshes (same size, place, colour)
function Meshes.swap(root: Instance)
	local n = 0
	for _, p in root:GetDescendants() do
		local key = p:IsA("BasePart") and p:GetAttribute("Mesh")
		if key then
			local tpl = folder:FindFirstChild(key :: string) :: MeshPart?
			local old = p :: BasePart
			if tpl then
				local m = tpl:Clone()
				m.Name = old.Name
				m.Size = old.Size
				m.CFrame = old.CFrame
				m.Color = old.Color
				m.Material = old.Material
				m.Reflectance = old.Reflectance
				m.Transparency = old.Transparency
				m.CastShadow = old.CastShadow
				for k, v in old:GetAttributes() do m:SetAttribute(k, v) end
				for _, tag in old:GetTags() do m:AddTag(tag) end
				m.Parent = old.Parent
				old:Destroy()
				n += 1
				if n % 400 == 0 then task.wait() end
			end
		end
	end
end
return Meshes
