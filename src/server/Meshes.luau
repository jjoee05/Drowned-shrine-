--!strict
-- Loads uploaded mesh packs into ReplicatedStorage.Meshes and swaps tagged map props for them. Owner: lead.
local RS = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local Ids = require(RS.Shared.gen.AssetIds) :: any
local Meshes = { surfaces = 70582822650588 }
local folder = Instance.new("Folder")
folder.Name = "Meshes"
local bare: { [Instance]: boolean } = {} -- places that were put up while one of their shapes had not come yet
local mend: () -> ()
function Meshes.init()
	folder.Parent = RS
	task.spawn(function()
		local left = 0
		for name, id in Ids.packs or {} do
			left += 1
			task.spawn(function()
				local waited = true -- the start of the game still waits for this pack
				for try = 1, 12 do -- 2 Jan: four tries and then never again could leave a whole server with boxes where a shop's walls and furniture belong. It keeps asking for about two minutes now, and the maps are mended when it comes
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
						if not waited then task.defer(mend) end -- it came after the game had started: put its shapes into the places that are up
						break
					end
					warn(`[Meshes] pack {name} try {try}: {res}`)
					if try == 4 and waited then
						waited = false
						left -= 1 -- the game starts without it
					end
					task.wait(math.min(2 * try, 12))
				end
				if waited then left -= 1 end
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
		local queue = {}
		for name, id in Ids.people or {} do table.insert(queue, { name, id }) end
		table.sort(queue, function(a, b) return a[1] < b[1] end)
		local function fetch() -- four at a time, behind the maps: nobody waits for all of them
			while #queue > 0 do
				local e = table.remove(queue, 1)
				for try = 1, 4 do
					local ok, res = pcall(function() return InsertService:LoadAsset(e[2]) end)
					if ok then
						res.Name = e[1]
						for _, d in res:GetDescendants() do
							if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end
							if d:IsA("MeshPart") then d.TextureID = "" end
							if d:IsA("SurfaceAppearance") then d:Destroy() end
						end
						res.Parent = people
						break
					end
					warn(`[Meshes] person {e[1]} try {try}: {res}`)
					task.wait(2 * try)
				end
			end
		end
		for _ = 1, 4 do task.spawn(fetch) end
		while left > 0 do task.wait(0.1) end
		Meshes.precise(6) -- full detail before any map copies a mesh; the rest carries on behind
		folder:SetAttribute("Ready", true)
	end)
end
-- FULL DETAIL. Every uploaded mesh arrives with RenderFidelity Automatic: at low graphics settings (a phone, a busy console) Roblox swaps it for a cruder
-- copy, and big thin things (the plaster of the shop front, the sign, the boards, the canopy) collapse to nothing. That is what Jamie saw on 28 Dec: sky through
-- the walls. A script may not always change the property, so where it cannot, the mesh is made again at full detail, biggest first. `budget` = seconds to wait
-- here before the maps may start copying; whatever is left is done behind and only helps copies made later.
function Meshes.precise(budget: number?)
	local AssetService = game:GetService("AssetService")
	local list = {}
	local set = 0
	for _, d in folder:GetChildren() do
		if d:IsA("MeshPart") then
			pcall(function() (d :: any).RenderFidelity = Enum.RenderFidelity.Precise end)
			if d.RenderFidelity == Enum.RenderFidelity.Precise then set += 1 else table.insert(list, d) end
			if math.min(d.Size.X, d.Size.Y, d.Size.Z) < 0.12 then pcall(function() d.DoubleSided = true end) end -- a sheet has no back to cull
		end
	end
	folder:SetAttribute("PreciseSet", set)
	if #list == 0 then return end
	table.sort(list, function(a, b) return a.Size.Magnitude > b.Size.Magnitude end)
	local nextI, made, failed, running = 1, 0, 0, 0
	local function worker()
		running += 1
		while nextI <= #list do
			local d = list[nextI]
			nextI += 1
			local ok, np = pcall(function()
				return (AssetService :: any):CreateMeshPartAsync((Content :: any).fromUri(d.MeshId), { RenderFidelity = Enum.RenderFidelity.Precise, CollisionFidelity = Enum.CollisionFidelity.Box })
			end)
			if ok and np and d.Parent == folder then
				np.Name, np.Size, np.Color, np.Material, np.Transparency, np.Reflectance = d.Name, d.Size, d.Color, d.Material, d.Transparency, d.Reflectance
				np.Anchored, np.CanCollide, np.CanQuery, np.CanTouch, np.CastShadow = true, false, false, false, d.CastShadow
				pcall(function() np.DoubleSided = d.DoubleSided end)
				for k, v in d:GetAttributes() do np:SetAttribute(k, v) end
				np.Parent = folder
				d:Destroy()
				made += 1
			else
				failed += 1
			end
			folder:SetAttribute("PreciseMade", made)
			folder:SetAttribute("PreciseFailed", failed)
		end
		running -= 1
	end
	for _ = 1, 24 do task.spawn(worker) end
	local t = os.clock()
	while running > 0 and os.clock() - t < (budget or 8) do task.wait(0.1) end
end
function Meshes.wait(timeout: number?)
	local t = os.clock()
	while not folder:GetAttribute("Ready") and os.clock() - t < (timeout or 20) do task.wait(0.1) end
end
-- replace placeholder parts under root with the real meshes (same size, place, colour)
function Meshes.swap(root: Instance)
	local n, land = 0, 0
	local missed = false
	for _, p in root:GetDescendants() do
		local key = p:IsA("BasePart") and not p:IsA("MeshPart") and p:GetAttribute("Mesh") -- a piece that is real already is left alone (a place is gone over again when a late pack comes)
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
				if string.sub(key :: string, 1, 5) == "land_" then land += 1 end
				if n % 400 == 0 then task.wait() end
			elseif string.sub(key :: string, 1, 5) == "land_" then
				old:Destroy() -- a box as big as a field is worse than nothing: the old ground is drawn there
				land = -1e6
			else
				missed = true
			end
		end
	end
	bare[root] = if missed then true else nil
	if land > 0 then -- one smooth surface lies over the land: its rough underside is only there to stand on (world/lib/wild_land)
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("Under") then p.Transparency, p.CastShadow = 1, false end
		end
	end
end
mend = function()
	for root in table.clone(bare) do
		if root.Parent then Meshes.swap(root) else bare[root] = nil end
	end
end
return Meshes
