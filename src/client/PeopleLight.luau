--!nonstrict
-- PEOPLE AND LIGHT. Owner: cast. Jamie, 28 Dec 21:06, of the customers: "They should react to lighting and fit in with the environment."
-- Draws, on this player's own machine, whatever the server says about an actor (attributes):
--   Lamp = "hand"      they carry a lantern: it swings from the left hand, really lights the road, their own legs and the puddles as they come out of the trees
--   Lamp = "down"      they have set it on the ground by their feet; it goes on burning there
--   Lit = true|false   a lantern standing on the ground (server/Visits/duel): the flame and its light, on or off
--   Breath = true      out of doors at dusk: a little smoke at the mouth, unlit by itself, so it shows only where a lamp is behind it
--   Unseen = true      somebody who is keeping to the dark: a black shape, and not much of one, until a light is near enough
-- And two things of the whole counter (attributes on workspace): Trimmed (each time somebody sees to the wick: a warm light grows over the counter until closing), Gust (every flame lies down, and gets up again).
-- PeopleLight.lit(pos) → how much lantern light there is at a place, 0..1 (only the lanterns above)
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local ActorRenderer = require("./ActorRenderer")
local ClientState = require("./ClientState")
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local PeopleLight = {}
local folder, meshes, small = nil, nil, false
local list = {} -- actor → entry
local smoke = nil
local LEFT = { shepherd = true, lamplighter = true, ratcatcher = true, sweep = true, coachman = true, midwife = true, schoolmaster = true, clerk = true } -- trades with something in the left hand (Anim/customer)
local OIL = Color3.new(1, 0.68, 0.36) -- about 2,100 K, as the eye sees it by dusk

local function flicker(t, seed) return 1 + 0.05 * math.sin(t * 2.1 + seed) + 0.03 * math.sin(t * 11.7 + seed * 3) + 0.02 * math.sin(t * 23.9 + seed * 7) end
local function lightIn(parent, bright, range)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = OIL, bright, range, false
	l.Parent = parent
	return l
end
local function ghost(name, size)
	local p = Instance.new("Part")
	p.Name, p.Size = name, size or V3(0.1, 0.1, 0.1)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Parent = folder
	return p
end
local params
local function ground(at)
	params = params or RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder, workspace:FindFirstChild("ActorVisuals"), workspace:FindFirstChild("Actors") }
	local ok, hit = pcall(workspace.Raycast, workspace, at + V3(0, 1.5, 0), V3(0, -4, 0), params)
	return if ok and hit then hit.Position.Y else at.Y
end
local function drop(e, k)
	if e[k] then
		e[k]:destroy()
		e[k] = nil
	end
end
local function add(inst)
	if list[inst] then return end
	list[inst] = { seed = (inst:GetAttribute("Seed") or 1) % 97, swing = 0, sv = 0, k = 0 }
end
local function remove(inst)
	local e = list[inst]
	if not e then return end
	list[inst] = nil
	drop(e, "lamp")
	for _, k in { "glow", "mouth" } do if e[k] then e[k]:Destroy() end end
end
local function show(parts, on) for _, p in parts do p.LocalTransparencyModifier = if on then 0 else 1 end end
local function flames(rig) return rig:pieces("flame") end

function PeopleLight.lit(pos)
	local k = 0
	for _, e in list do
		if e.at and e.on then k = math.max(k, 1 - math.clamp((e.at - pos).Magnitude / 14, 0, 1)) end
	end
	return k
end
local function step(dt)
	local t = os.clock()
	local cam = workspace.CurrentCamera.CFrame.Position
	local near = {}
	for inst, e in list do
		local vis = ActorRenderer.live[inst]
		if not vis or not vis.cf then continue end
		local cf, rig = vis.cf, vis.rig
		e.d = (cf.Position - cam).Magnitude
		-- a lantern of their own ------------------------------------------------------------------------------
		local lamp = inst:GetAttribute("Lamp")
		if lamp and not e.lamp then e.lamp = Rig.new("real_lantern", { scale = 0.82 }, folder, meshes) elseif not lamp then drop(e, "lamp") end
		if e.lamp then
			local g = rig.look and rig.look.groups or {}
			local full = LEFT[g.trade or ""] or g.extra == "basket" -- a pole, a ledger, a basket: then the lantern goes in the other hand
			local grip = if full then rig:boneCF("GripR") or rig:boneCF("HandR") else rig:boneCF("GripL") or rig:boneCF("HandL")
			local at
			if lamp == "down" or not grip then
				if not e.stood then
					local p = (cf * CF(-1.25, 0, -0.35)).Position
					e.stood = CF(p.X, ground(p), p.Z) * cf.Rotation * ANG(0, 0.6, 0)
				end
				at = e.stood
			else
				e.stood = nil
				-- it hangs from the hand and swings with the walk: a real pendulum, about 0.9 s there and back
				local v = (grip.Position - (e.was or grip.Position)) / math.max(dt, 1e-3)
				e.was = grip.Position
				local push = cf:VectorToObjectSpace(v - (e.v or v)).Z
				e.v = v
				e.sv += (-46 * e.swing - 2.2 * e.sv + math.clamp(push * 0.9, -9, 9)) * math.min(dt, 0.033)
				e.swing = math.clamp(e.swing + e.sv * math.min(dt, 0.033), -0.6, 0.6)
				at = CF(grip.Position) * cf.Rotation * ANG(e.swing, 0, 0) * CF(0, -1.32, 0)
			end
			e.lamp:apply(at)
			e.at, e.on = at.Position + V3(0, 0.5, 0), true
			if not e.glow then
				e.glow = ghost("LampLight")
				lightIn(e.glow, 1, 13)
			end
			e.glow.CFrame = CF(e.at)
		elseif inst:GetAttribute("Lantern") then -- one that was left standing on the ground
			local on = inst:GetAttribute("Lit") == true
			e.at = cf.Position + V3(0, 0.55, 0)
			if not e.glow then
				e.glow = ghost("LampLight")
				lightIn(e.glow, 1.4, 17)
				e.on = nil
			end
			e.glow.CFrame = CF(e.at)
			if e.on ~= on then
				e.on = on
				show(flames(rig), on)
				e.k = if on then 1.8 else 0 -- it catches with a jump
			end
		elseif e.glow then
			e.glow:Destroy()
			e.glow, e.at, e.on = nil, nil, nil
		end
		if e.glow then table.insert(near, e) end
		-- breath ----------------------------------------------------------------------------------------------
		if inst:GetAttribute("Breath") and not small and smoke and e.d < 26 then
			local head = rig:boneCF("Head")
			if head then
				if not e.mouth then
					e.mouth = ghost("Breath")
					local p = smoke:Clone()
					p.Parent = e.mouth
					e.puff = p
				end
				e.mouth.CFrame = head * CF(0, 0.28, -0.5)
				local ph = (t + e.seed) % 3.6
				if ph < 0.75 and t > (e.nextPuff or 0) then
					e.nextPuff = t + 0.11
					e.puff:Emit(1)
				end
			end
		elseif e.mouth then
			e.mouth:Destroy()
			e.mouth = nil
		end
		-- keeping to the dark --------------------------------------------------------------------------------
		local hide = inst:GetAttribute("Unseen") == true
		if hide or e.hidden then
			local want = if hide then math.clamp(0.9 - 1.5 * PeopleLight.lit(cf.Position), 0, 0.9) else 0
			e.veil = (e.veil or 0) + (want - (e.veil or 0)) * math.min(1, dt * 7)
			for _, it in rig.items or {} do it.part.LocalTransparencyModifier = e.veil end
			e.hidden = hide or e.veil > 0.01
			if not e.hidden then for _, it in rig.items or {} do it.part.LocalTransparencyModifier = 0 end end
		end
	end
	-- only the nearest few really light the road: eight on a television, three on a phone
	table.sort(near, function(a, b) return a.d < b.d end)
	for i, e in near do
		local l = e.glow:FindFirstChildOfClass("PointLight")
		if l then
			e.k += (1 - e.k) * math.min(1, dt * 5)
			l.Enabled = e.on == true and i <= (if small then 3 else 8) and e.d < 120
			l.Brightness = (if e.lamp then 1.25 else 1.7) * e.k * flicker(t, e.seed)
		end
	end
end

-- the counter: Trimmed and Gust --------------------------------------------------------------------------------
local wick, wickK = nil, 0
local function counterAt()
	local best, bd = nil, 1e9
	local me = game:GetService("Players").LocalPlayer.Character
	local root = me and me:FindFirstChild("HumanoidRootPart")
	for _, m in workspace:GetChildren() do
		if string.match(m.Name, "^Shop%d") then
			local q = m:FindFirstChild("Customer", true)
			if q and q:IsA("BasePart") then
				local d = if root then (q.Position - root.Position).Magnitude else 0
				if d < bd then best, bd = q, d end
			end
		end
	end
	return best and best.Position
end
local function trimmed()
	local at = counterAt()
	if not at then return end
	if not wick then
		wick = ghost("Wick")
		lightIn(wick, 0, 22)
	end
	wick.CFrame = CF(at + V3(0, 6.4, 1.5))
	wickK = math.min(1, wickK + 0.5)
end
function PeopleLight.init()
	small = UserInputService.TouchEnabled and not GuiService:IsTenFootInterface()
	folder = Instance.new("Folder")
	folder.Name = "PeopleLight"
	folder.Parent = workspace
	local ok, ids = pcall(function() return require(Shared.gen.AssetIds) end)
	local tex = ok and type(ids) == "table" and ids.images and (ids.images.fx_glow)
	if tex then
		local p = Instance.new("ParticleEmitter")
		p.Name, p.Enabled, p.Rate = "Puff", false, 0
		p.Texture = "rbxassetid://" .. string.format("%.0f", tex)
		p.LightInfluence, p.LightEmission = 1, 0 -- it has no light of its own: a lamp has to find it
		p.Color = ColorSequence.new(Color3.fromRGB(225, 230, 238))
		p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.9) })
		p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.82), NumberSequenceKeypoint.new(1, 1) })
		p.Lifetime, p.Speed, p.SpreadAngle = NumberRange.new(1.1, 1.7), NumberRange.new(0.8, 1.3), Vector2.new(9, 9)
		p.EmissionDirection, p.Drag, p.Acceleration, p.RotSpeed = Enum.NormalId.Front, 1.4, V3(0.1, 0.35, 0), NumberRange.new(-25, 25)
		smoke = p
	end
end
function PeopleLight.start()
	task.spawn(function() meshes = RS:WaitForChild("Meshes", 30) end)
	CollectionService:GetInstanceAddedSignal("Actor"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Actor"):Connect(remove)
	for _, i in CollectionService:GetTagged("Actor") do add(i) end
	workspace:GetAttributeChangedSignal("Trimmed"):Connect(trimmed)
	workspace:GetAttributeChangedSignal("Gust"):Connect(function()
		local at = counterAt()
		if at then require("./Visitors").gust(at, 16) end
	end)
	ClientState.changed:Connect(function(patch) if patch.phase and patch.phase ~= "Day" then wickK = 0 end end)
	RunService:BindToRenderStep("PeopleLight", Enum.RenderPriority.Camera.Value + 6, function(dt)
		step(dt)
		if wick then
			local l = wick:FindFirstChildOfClass("PointLight")
			local want = wickK * 1.15
			l.Brightness += (want - l.Brightness) * math.min(1, dt * 1.2)
			l.Enabled = l.Brightness > 0.02
		end
	end)
end
return PeopleLight
