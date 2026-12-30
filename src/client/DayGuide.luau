--!nonstrict
-- THE LAMP MOTH: where to go next, without a word. Owner: day. Started by client/Hud. The server says where (State.guide = a marker's name, set by Cast.goal; table in Shared/DayGoal).
-- A moth with lamp dust on its wings flies out from beside your shoulder to the thing, and turns there. If you do not follow, it comes back for you. When the thing is behind you or far off, a small brass
-- arrow stands at the edge of the screen. The first days it is keen; later it only comes when you have stood about for a while.
--   DayGuide.start(canvas, view)   view() → how visible the HUD is, its size in design pixels, its scale        DayGuide.where(name) → Vector3 | nil        DayGuide.path(u, from, to) → Vector3 (pure)
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local ClientState = require("./ClientState")
local Camera = require("./Camera")
local Controls = require("./Controls")
local Theme = require("./UI/Theme")
local Rig = require(Shared.Rig)
local V3, CF = Vector3.new, CFrame.new
local Guide = {}
local clock, since, look = 0, 0, 0
local name, target, done = nil, nil, false
local moth, pin
local FLY, REST = 1.9, 9 -- seconds for the way; how long it waits there before it comes back for you
local STAND = { Bench = V3(-1.1, 3.1, -1.5), Till = V3(0, 4.6, -1.6), NightBoard = V3(0, 1, 0.6) } -- these markers are where a player stands: the thing is in front of it
function Guide.where(n)
	local d = ClientState.data
	local maps = if (d.stage or 1) == 1 then { "Area_road3", "Area_road2", "Area_road" } else { "Shop" .. d.stage, "Street" }
	for _, mapName in maps do
		local map = workspace:FindFirstChild(mapName)
		local l = map and map:FindFirstChild("Markers")
		local m = l and l:FindFirstChild(n)
		if m then return (m.CFrame * CF(STAND[n] or V3(0, 1.1, 0))).Position end
	end
	return nil
end
-- up and over, never straight: a moth
function Guide.path(u, from, to)
	local e = u * u * (3 - 2 * u)
	local side = V3(-(to - from).Z, 0, (to - from).X)
	side = if side.Magnitude > 0.1 then side.Unit else V3(1, 0, 0)
	local lift = math.sin(u * math.pi)
	return from:Lerp(to, e) + V3(0, lift * 1.1 + math.sin(u * 19) * 0.12 * lift, 0) + side * math.sin(u * 7.5) * 0.7 * lift
end
-- how the wings stand at a moment: bone → turn. The hind wings follow the fore wings a little late
function Guide.wings(t)
	local a, b = 0.32 + math.sin(t * 31) * 0.8, 0.22 + math.sin(t * 31 - 0.7) * 0.62
	local sweep = 0.1 * math.sin(t * 31 + 1)
	return { ForeR = CFrame.Angles(0, sweep, a), ForeL = CFrame.Angles(0, -sweep, -a), HindR = CFrame.Angles(0, 0, b), HindL = CFrame.Angles(0, 0, -b) }
end
local function build()
	local f = Instance.new("Folder")
	f.Name = "LampMoth"
	local p = Instance.new("Part") -- carries the light, the dust and the glow
	p.Name, p.Size, p.Transparency = "Body", V3(0.1, 0.1, 0.1), 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = f
	moth = { folder = f, body = p, state = "off", t = 0, spin = 0, k = 0 }
	moth.rig = Rig.new("day_moth", { scale = 0.95 }, f, game:GetService("ReplicatedStorage"):FindFirstChild("Meshes")) -- art/models/day_moth.mjs
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 190, 110), 11, 0, false
	l.Parent = moth.body
	moth.light = l
	local dust = Instance.new("ParticleEmitter")
	dust.Texture, dust.Rate = "rbxasset://textures/particles/sparkles_main.dds", 0
	dust.Color, dust.LightEmission = ColorSequence.new(Color3.fromRGB(255, 214, 150)), 0.8
	dust.Size, dust.Transparency = NumberSequence.new(0.09, 0), NumberSequence.new(0.2, 1)
	dust.Lifetime, dust.Speed, dust.SpreadAngle, dust.Acceleration = NumberRange.new(0.7, 1.4), NumberRange.new(0, 0.3), Vector2.new(180, 180), V3(0, -0.5, 0)
	dust.Parent = moth.body
	moth.dust = dust
	local b = Instance.new("BillboardGui") -- a glow round it that shows through a crowd at the counter
	b.Size, b.LightInfluence, b.AlwaysOnTop, b.MaxDistance = UDim2.fromScale(1.5, 1.5), 0, true, 90
	local g = Instance.new("ImageLabel")
	g.Image, g.BackgroundTransparency, g.Size, g.ImageColor3, g.ImageTransparency = "rbxasset://textures/particles/sparkles_main.dds", 1, UDim2.fromScale(1, 1), Color3.fromRGB(255, 196, 110), 1
	g.Parent = b
	b.Parent = moth.body
	moth.glow = g
	f.Parent = workspace
end
local function place(at, dir)
	local d = V3(dir.X, dir.Y * 0.4, dir.Z)
	local cf = CFrame.lookAt(at, at + (if d.Magnitude > 0.01 then d else V3(0, 0, -1)))
	moth.body.CFrame = cf
	if moth.rig then
		for bone, turn in Guide.wings(clock) do moth.rig.pose[bone] = turn end
		moth.rig:apply(cf * CFrame.Angles(0, 0, 0.12 * math.sin(clock * 2.1)))
	end
end
local function hide()
	if moth.state == "off" then return end
	moth.state, moth.k = "off", 0
	moth.light.Brightness, moth.dust.Rate, moth.glow.ImageTransparency = 0, 0, 1
	moth.body.CFrame = CF(0, -500, 0)
	if moth.rig then moth.rig:apply(CF(0, -500, 0)) end
end
local function send() -- off it goes, from just in front of your eyes
	local c = Camera.cframe
	moth.from = (c * CF(-1.1, -0.35, -3.2)).Position
	moth.state, moth.t, moth.at = "fly", 0, moth.from
end
local function stepMoth(dt, on, dist)
	local keen = (ClientState.data.day or 1) <= 3
	if not on or not (keen or since > 16) then return hide() end
	if moth.state == "off" then send() end
	moth.t += dt
	moth.k += (1 - moth.k) * math.min(1, dt * 4)
	local at
	if moth.state == "fly" then
		local long = FLY * math.clamp((target - moth.from).Magnitude / 16, 0.7, 2)
		at = Guide.path(math.min(1, moth.t / long), moth.from, target)
		if moth.t >= long then moth.state, moth.t = "wait", 0 end
	else
		moth.spin += dt * 1.9
		local r = 0.42 + 0.1 * math.sin(clock * 0.9)
		local ring = target + V3(math.cos(moth.spin) * r, 0.16 * math.sin(clock * 2.7), math.sin(moth.spin) * r)
		at = moth.at:Lerp(ring, math.min(1, dt * 6))
		if moth.t > REST and dist > 11 then send() at = moth.from end
	end
	place(at, at - moth.at)
	moth.at = at
	local breathe = 0.85 + 0.15 * math.sin(clock * 3.1)
	moth.light.Brightness = 1.15 * moth.k * breathe
	moth.dust.Rate = if moth.state == "fly" then 26 else 5
	moth.glow.ImageTransparency = 1 - 0.55 * moth.k * breathe
end
-- the arrow at the edge: only while the thing is out of the picture, or a long way off
local function buildPin(canvas)
	pin = { frame = Theme.box(canvas, 0, 0, 74, 74, { anchor = { 0.5, 0.5 }, name = "Guide", z = 2 }), k = 0 }
	pin.scale = Theme.new("UIScale", { Parent = pin.frame })
	Theme.box(pin.frame, 11, 11, 52, 52, { corner = 0.5, grad = { Theme.C.brassLight, Theme.C.brass, Theme.C.brassDark }, gradRot = 60, stroke = 3, strokeColor = Theme.C.shadow, strokeTrans = 0.35 })
	pin.turn = Theme.box(pin.frame, 0, 0, 74, 74, { name = "Turn", z = 3 })
	for i = 1, 2 do -- a chevron that points to the right
		local s = if i == 1 then 1 else -1
		Theme.box(pin.turn, 39, 37 - s * 6, 22, 7, { anchor = { 0.5, 0.5 }, corner = 3, color = Theme.C.ink, rot = 45 * s, z = 4 })
	end
end
local function stepPin(dt, on, dist, vis, size, scale, canvas)
	local want = 0
	if on then
		local cam = workspace.CurrentCamera
		local sp = cam:WorldToScreenPoint(target)
		local px, py = (sp.X - canvas.AbsolutePosition.X) / scale, (sp.Y - canvas.AbsolutePosition.Y) / scale
		local cx, cy = size.X / 2, size.Y / 2
		local inside = sp.Z > 0 and px > size.X * 0.06 and px < size.X * 0.94 and py > size.Y * 0.05 and py < size.Y * 0.95
		if not inside and dist > 5 then
			want = 1
			local dx, dy = px - cx, py - cy
			if sp.Z <= 0 then dx, dy = -dx, math.abs(dy) end -- behind: the point is mirrored
			if math.abs(dx) < 1 and math.abs(dy) < 1 then dx = 1 end
			-- an oval that keeps clear of the corners: they belong to the goal, the purse and two thumbs
			local a = math.atan2(dy / size.Y, dx / size.X)
			local x, y = cx + math.cos(a) * size.X * 0.36, cy + math.sin(a) * size.Y * 0.27
			pin.x, pin.y = (pin.x or x) + (x - (pin.x or x)) * math.min(1, dt * 12), (pin.y or y) + (y - (pin.y or y)) * math.min(1, dt * 12)
			pin.frame.Position = UDim2.fromOffset(pin.x, pin.y)
			pin.turn.Rotation = math.deg(math.atan2(dy, dx))
		end
	end
	pin.k += (want * vis - pin.k) * math.min(1, dt * 9)
	pin.frame.Visible = pin.k > 0.03
	pin.scale.Scale = pin.k * (1 + 0.05 * math.sin(clock * 4))
end
local function step(dt, canvas, view)
	clock += dt
	since += dt
	local d = ClientState.data
	local g = if d.mission or d.phase == "Title" or d.phase == "Ending" or d.phase == "Demo" then nil else d.guide
	if g ~= name then name, since, look, target = g, 0, 0, nil end
	look -= dt
	if name and look <= 0 then look, target = 0.7, Guide.where(name) end -- the cart it stands on may have been changed for a better one
	local vis, size, scale = view()
	local free = Controls.context == "play" and Camera.mode == "play" and not Camera.uiMode
	local on = target ~= nil and free and since > 0.6
	local dist = if target then (target - Camera.cframe.Position).Magnitude else 0
	stepMoth(dt, on, dist)
	stepPin(dt, on and ((d.day or 1) <= 3 or since > 16), dist, vis, size, scale, canvas)
end
function Guide.start(canvas, view)
	build()
	buildPin(canvas)
	moth.state = "on"
	hide()
	RunService:BindToRenderStep("LampMoth", Enum.RenderPriority.Camera.Value + 9, function(dt)
		if done then return end
		local ok, e = pcall(step, math.min(dt, 0.1), canvas, view)
		if not ok then -- a guide that is lost goes home; the game goes on
			done = true
			warn("[DayGuide] " .. tostring(e))
			pcall(hide)
			pin.frame.Visible = false
		end
	end)
	-- the first night there is one job: the press at the signpost is the answer
	ProximityPromptService.PromptTriggered:Connect(function(p)
		if p.Name == "Do_board" and (ClientState.data.day or 0) <= 1 and ClientState.data.phase == "Night" then Net.send("ChooseJob", "oak") end
	end)
end
return Guide
