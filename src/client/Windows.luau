--!nonstrict
-- LIT WINDOWS AND THE ROOMS BEHIND THEM. Owner: people chat (light). Jamie, 29 Dec: his photo showed flat orange cards where windows should be.
--   windows   a pane marked Window (Shared/LightPlan) is dark glass with a room hung behind it: a picture of our own shop, out of focus, a curtain each side (tools/dusk.py). It gives its own light, the
--             same at every hour, so it never burns out to a colour the way Neon does. client/ShopFront says how brightly it is lit (attribute Glow, 0..1); every window has its own warmth and height of flame
--   rooms     lamps inside the town shop are for whoever is inside. Lamps without shadows shine through walls, so from the street they are all but out; and indoors the five nearest throw real shadows
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Shared = RS:WaitForChild("Shared")
local Plan = require(Shared:WaitForChild("LightPlan"))
local Windows = { count = 0 }
local pics, small = {}, false
local rooms = {} -- map -> { { l = light, full = brightness, at } }
local wait_, was = 9, nil
local function hash(p, k) local v = math.sin(p.X * 12.9898 + p.Y * 78.233 + p.Z * 37.719 + k * 17.1) * 43758.5453 return v - math.floor(v) end
-- the side people see: in the lane the one that looks at the road, elsewhere both
function Windows.faces(size: Vector3, cf: CFrame): { Enum.NormalId }
	local pair = if size.X <= size.Y and size.X <= size.Z then { Enum.NormalId.Right, Enum.NormalId.Left } else { Enum.NormalId.Back, Enum.NormalId.Front }
	local best, most = nil, 0
	local p = cf.Position
	local road = Vector3.new(math.clamp(p.X, -70, 70), p.Y, -17)
	for _, f in pair do
		local out = cf:VectorToWorldSpace(Vector3.fromNormalId(f))
		local d = out:Dot(road - p)
		if d > most then best, most = f, d end
	end
	return if best then { best } else pair
end
local function dress(p)
	local at, s = p.CFrame.Position, p.Size
	local wide = math.min(s.X, s.Z) <= 0.36 and math.max(s.X, s.Z) or s.X
	local warm, up = hash(at, 1), hash(at, 2)
	local tone = Color3.fromRGB(255, 226 + warm * 22, 188 + warm * 40)
	local images = {}
	for _, f in Windows.faces(s, p.CFrame) do
		local g = Instance.new("SurfaceGui")
		g.Name, g.Face, g.SizingMode, g.CanvasSize = "Room", f, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(200, math.clamp(200 * s.Y / wide, 60, 600))
		g.LightInfluence, g.Brightness, g.MaxDistance, g.ClipsDescendants = 0, 1, 320, true
		pcall(function() g.ResetOnSpawn = false end)
		local i = Instance.new("ImageLabel")
		i.Size, i.BackgroundTransparency, i.ScaleType = UDim2.fromScale(1, 1), 1, Enum.ScaleType.Crop
		i.Image = pics[1 + math.floor(hash(at, 3) * #pics)]
		i.Parent = g
		g.Parent = p
		table.insert(images, i)
	end
	local function show()
		local k = (p:GetAttribute("Glow") or 1) * (0.62 + 0.38 * up)
		for _, i in images do i.ImageColor3 = Color3.new(tone.R * k, tone.G * k, tone.B * k) end
	end
	show()
	p:GetAttributeChangedSignal("Glow"):Connect(show)
	Windows.count += 1
end
local function bind(map)
	if not map:IsA("Model") then return end
	task.wait(1) -- its pieces are still coming in
	if map.Parent ~= workspace then return end
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Window") and #pics > 0 and not d:FindFirstChild("Room") then
			local ok, e = pcall(dress, d)
			if not ok then warn("[Windows] " .. tostring(e)) end
		end
	end
	if string.match(map.Name, "^Shop%d") then
		local list = {}
		for _, d in map:GetDescendants() do
			local fill = d:IsA("Light") and d.Parent and (d.Parent.Name == "Fill" or d.Parent.Name == "Evening" or d:IsA("SpotLight") and d.Parent.Name == "Bounce") -- light off the floor and ceiling (world/lib/shop_light): never a shadow, and out like the rest when nobody is in
			local dusk = fill and d.Parent.Name == "Evening" -- it hangs OVER THE PAVEMENT and shines in: so it was never on this list, and from the street our window was a cold white sheet, the coldest in the Lane (front, 2 Jan)
			if (fill or d:IsA("PointLight")) and d.Parent and d.Parent:IsA("BasePart") and not d.Parent:GetAttribute("Street") and (dusk or Plan.indoors(d.Parent.CFrame.Position)) then
				local at = d.Parent.CFrame.Position
				local flame = false -- those are client/Flames' to write
				if not fill then for _, f in map:GetDescendants() do if f.Name == "flame" and f:IsA("BasePart") and (f.CFrame.Position - at).Magnitude < 2.5 then flame = true break end end end
				table.insert(list, { l = d, full = d.Brightness, at = at, flame = flame, fill = fill, dusk = dusk })
			end
		end
		rooms[map] = list
		was = nil
	end
end
local function step(dt)
	wait_ += dt
	if wait_ < 0.4 then return end
	wait_ = 0
	local cam = workspace.CurrentCamera
	if not cam then return end
	local at = cam.CFrame.Position
	local inside = Plan.indoors(at)
	for _, list in rooms do
		if inside and not small then
			table.sort(list, function(a, b) return (a.at - at).Magnitude < (b.at - at).Magnitude end)
			local many = game:GetService("Lighting"):GetAttribute("ShadowLamps") or 5 -- client/LaneLight watches the frame rate
			local i = 0
			for _, q in list do
				if q.fill then continue end
				i += 1
				if q.l.Shadows ~= (i <= many) then q.l.Shadows = i <= many end
			end
		end
		if inside ~= was then for _, q in list do if not q.flame then q.l.Brightness = q.full * (if inside then 1 elseif q.dusk then 0 else Plan.outside) end end end
	end
	was = inside
end
function Windows.start()
	small = UserInputService.TouchEnabled and not GuiService:IsTenFootInterface()
	local ok, ids = pcall(function() return require(Shared.gen.AssetIds).images end)
	for _, n in { "room_a", "room_b", "room_c", "room_d" } do if ok and ids and ids[n] then table.insert(pics, "rbxassetid://" .. string.format("%.0f", ids[n])) end end
	workspace.ChildAdded:Connect(function(m) task.spawn(bind, m) end)
	workspace.ChildRemoved:Connect(function(m) rooms[m] = nil end)
	for _, m in workspace:GetChildren() do task.spawn(bind, m) end
	RunService.Heartbeat:Connect(step)
end
Windows._ = { bind = bind, step = step, rooms = rooms }
return Windows
