--!nonstrict
-- CONTACT SHADOWS: the dark where a thing meets what it stands on. Owner: old PM chat (job 9; the lane's own are in client/LaneLight, bench's).
-- Why: Roblox only draws that dark at high graphics settings, and draws no shadows at all below level 4, which is where most phones sit. Without it everything floats. These are
-- pictures (assets/images/fx_blob.png), so they are there on every device. They are soft and weak enough to sit under a real shadow without doubling it.
--   things   every prop that stands on a floor, a table or the ground, in every map except the lane (LaneLight) and the close-up stages: one soft patch, the shape of its foot
--   people   every customer and player carries one under the feet: wider and fainter when the sun is high, tight and dark under a roof or at night
-- Looks only. Contact.count = patches under things, Contact.people = patches under people.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local V3, CF = Vector3.new, CFrame.new
local Contact = { count = 0, people = 0 }
local SKIP = { Street = true, Inspect = true, Forge = true, Bench = true, CoreBench = true, Workroom = true, CraftStage = true, ActorVisuals = true, LaneLight = true, LaneMirror = true, Flames = true, Contact = true }
local PLANT = { fern = true, grass = true, bush = true, tree = true, mushroom = true, roots = true, ivy = true, moss = true } -- growing things sit in the ground: no patch, and they must not use up the count
local folder, tex = nil, nil
local small = false
local maps, walkers = {}, {}

-- how big and how dark the patch under a thing is. w, d = its foot in studs, h = its height. → width, depth, transparency (tested: tools/tests/away_flames)
function Contact.patch(w: number, d: number, h: number): (number, number, number)
	local grow = 1.32 + math.clamp(h / 8, 0, 0.3) -- a tall thing shades further out
	local foot = math.sqrt(w * d)
	local trans = math.clamp(0.52 - foot * 0.035 - math.clamp(h, 0, 6) * 0.02, 0.26, 0.5) -- small things touch lightly
	return w * grow + 0.3, d * grow + 0.3, trans
end
local function part(cf, w, d, trans)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = "Contact", V3(w, 0.02, d), cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	local e = Instance.new("Decal")
	e.Face, e.Texture, e.Transparency = Enum.NormalId.Top, tex, trans
	e.Parent = p
	return p, e
end
local function under(from, skip) -- the solid thing straight below, looking through anything invisible
	local hit = nil
	for _ = 1, 4 do
		hit = workspace:Raycast(from, V3(0, -1.4, 0), skip.q)
		if not hit or hit.Instance.Transparency < 0.5 then break end
		table.insert(skip.list, hit.Instance)
		skip.q.FilterDescendantsInstances = skip.list
		hit = nil
	end
	return hit
end
local function clear(map)
	local set = maps[map]
	if not set then return end
	maps[map] = nil
	if set.conn then set.conn:Disconnect() end
	Contact.count -= set.n
	if set.folder then set.folder:Destroy() end
end
local function bind(map)
	if maps[map] or SKIP[map.Name] or not map:IsA("Model") or not tex then return end
	local set = { n = 0 }
	maps[map] = set
	task.wait(2) -- its pieces are still coming in
	if map.Parent ~= workspace or maps[map] ~= set then return end
	set.folder = Instance.new("Folder")
	set.folder.Name = map.Name
	local props = {} -- nothing taller than 12 studs: a tree's crown is not its foot
	for _, m in map:GetDescendants() do
		if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Prop_" and not PLANT[string.match(m.Name, "^Prop_(%a+)") or ""] then
			local ok, cf, s = pcall(function() return m:GetBoundingBox() end)
			if ok and s.Y > 0.25 and s.Y < 12 and s.X < 14 and s.Z < 14 and s.X * s.Z > 0.04 then table.insert(props, { m = m, cf = cf, s = s, area = s.X * s.Z }) end
		end
	end
	table.sort(props, function(a, b) return a.area > b.area end) -- if there are too many, the big ones matter most
	local most = if small then 45 else 150
	for _, q in props do
		if set.n >= most then break end
		local ok, err = pcall(function()
			local list = { q.m, folder }
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = list
			local foot = q.cf.Position - V3(0, q.s.Y / 2 - 0.35, 0)
			local hit = under(foot, { q = rp, list = list })
			if not hit or hit.Normal.Y < 0.9 then return end
			local w, d, trans = Contact.patch(q.s.X, q.s.Z, q.s.Y)
			local p = part(CF(hit.Position + V3(0, 0.03, 0)) * (q.cf - q.cf.Position), w, d, trans)
			p.Parent = set.folder
			set.n += 1
		end)
		if not ok then warn("[Contact] " .. tostring(err)) break end
	end
	set.folder.Parent = folder
	Contact.count += set.n
	set.conn = map.DescendantAdded:Connect(function(d) -- the shop grows: lay them again once things are quiet
		if set.again or not d:IsA("Model") or string.sub(d.Name, 1, 5) ~= "Prop_" then return end
		set.again = true
		task.delay(4, function()
			if maps[map] ~= set then return end
			clear(map)
			task.spawn(bind, map)
		end)
	end)
end

-- people
local function follow(key, feet, body)
	if walkers[key] or not tex then return end
	local w, d = 2.6, 2.2
	if body then w, d = math.clamp(body.X * 1.5, 1.6, 9), math.clamp(body.Z * 1.5, 1.6, 9) end
	local p, decal = part(CF(0, -50, 0), w, d, 0.45)
	p.Name = "Tread"
	p.Parent = folder
	walkers[key] = { p = p, decal = decal, feet = feet, key = key, t = math.random() * 0.5, on = true }
	Contact.people += 1
end
local function forget(key)
	local w = walkers[key]
	if not w then return end
	walkers[key] = nil
	w.p:Destroy()
	Contact.people -= 1
end
local function player(pl)
	local function char(c)
		local root = c:WaitForChild("HumanoidRootPart", 10)
		if not root then return end
		follow(c, function() return if root.Parent then root.CFrame * CF(0, -3, 0) else nil end)
		c.AncestryChanged:Connect(function(_, par) if not par then forget(c) end end)
	end
	if pl.Character then task.spawn(char, pl.Character) end
	pl.CharacterAdded:Connect(char)
end
local function grounded(w, at) -- a thing in the air (a wisp, a bird, somebody falling) has no dark under it
	local ok, hit = pcall(function()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { folder, w.key }
		return workspace:Raycast(at + V3(0, 0.6, 0), V3(0, -1.6, 0), rp)
	end)
	return not ok or hit ~= nil
end
local function step(dt)
	for key, w in walkers do
		local cf = w.feet()
		if cf then
			local at = cf.Position
			w.t -= dt or 0.016
			if w.t <= 0 then
				w.t = 0.5
				local on = grounded(w, at)
				if on ~= w.on then
					w.on = on
					w.decal.Transparency = if on then 0.45 else 1
				end
			end
			local look = cf.LookVector
			local flat = V3(look.X, 0, look.Z)
			w.p.CFrame = if flat.Magnitude > 0.1 then CFrame.lookAt(V3(at.X, at.Y + 0.04, at.Z), V3(at.X, at.Y + 0.04, at.Z) + flat) else CF(at.X, at.Y + 0.04, at.Z)
		else
			forget(key)
		end
	end
end

function Contact.start()
	local ok, ids = pcall(function() return require(RS:WaitForChild("Shared").gen.AssetIds) end)
	local id = ok and type(ids) == "table" and ids.images and ids.images.fx_blob
	tex = if id then "rbxassetid://" .. string.format("%.0f", id) else nil
	if not tex then return end -- no picture yet (before the first upload): nothing is laid
	small = UserInputService.TouchEnabled and not GuiService:IsTenFootInterface()
	folder = Instance.new("Folder")
	folder.Name = "Contact"
	folder.Parent = workspace
	workspace.ChildAdded:Connect(function(m) task.spawn(bind, m) end)
	workspace.ChildRemoved:Connect(clear)
	for _, m in workspace:GetChildren() do task.spawn(bind, m) end
	local function actor(inst)
		if not inst:IsA("BasePart") then return end
		local hit = inst:FindFirstChild("Hit")
		follow(inst, function() return if inst.Parent then inst.CFrame else nil end, hit and hit:IsA("BasePart") and hit.Size or nil)
	end
	CollectionService:GetInstanceAddedSignal("Actor"):Connect(actor)
	CollectionService:GetInstanceRemovedSignal("Actor"):Connect(forget)
	for _, i in CollectionService:GetTagged("Actor") do actor(i) end
	Players.PlayerAdded:Connect(player)
	for _, pl in Players:GetPlayers() do player(pl) end
	RunService.RenderStepped:Connect(step)
end
Contact._ = { bind = bind, clear = clear, step = step, maps = maps, walkers = walkers }
return Contact
