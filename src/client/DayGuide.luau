--!nonstrict
-- THE LAMP MOTH: where to go next, without a word. Owner: day. Started by client/Hud. The server says where (State.guide = a marker's name, set by Cast.goal; table in Shared/DayGoal).
-- A moth with lamp dust on its wings flies out from beside your shoulder to the thing, and sits down on it if there is something to sit on. If you do not follow, it comes back for you. How it flies: Shared/DayMoth. When the thing is behind you or far off, a small brass
-- arrow stands at the edge of the screen. The first days it is keen; later it only comes when you have stood about for a while.
--   DayGuide.start(canvas, view)   view() → how visible the HUD is, its size in design pixels, its scale        DayGuide.where(name) → Vector3 | nil
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local ClientState = require("./ClientState")
local Camera = require("./Camera")
local Controls = require("./Controls")
local Theme = require("./UI/Theme")
local Rig = require(Shared.Rig)
local Moth = require(Shared.DayMoth)
local V3, CF = Vector3.new, CFrame.new
local Guide = {}
local clock, since, look = 0, 0, 0
local name, target, done = nil, nil, false
local moth, pin
local REST = 9 -- how long it waits there before it comes back for you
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
local function build()
	local f = Instance.new("Folder")
	f.Name = "LampMoth"
	local p = Instance.new("Part") -- carries the light, the dust and the glow
	p.Name, p.Size, p.Transparency = "Body", V3(0.1, 0.1, 0.1), 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = f
	moth = { folder = f, body = p, state = "off" }
	moth.rig = Rig.new("day_moth", { scale = 0.95 }, f, game:GetService("ReplicatedStorage"):FindFirstChild("Meshes")) -- art/models/day_moth.mjs
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 190, 110), 11, 0, false
	local over = Instance.new("Attachment") -- a hand above it: any nearer and it burns the pattern off its own wings
	over.Position = V3(0, 1.1, 0)
	over.Parent = moth.body
	l.Parent = over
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
local function hide()
	if moth.state == "off" then return end
	moth.state, moth.m = "off", nil
	moth.light.Brightness, moth.dust.Rate, moth.glow.ImageTransparency = 0, 0, 1
	moth.body.CFrame = CF(0, -500, 0)
	if moth.rig then moth.rig:apply(CF(0, -500, 0)) end
end
-- is there something to sit on, just under the place it wants? A counter, a bell, a board: whatever is flat enough
local function seat(at)
	if moth.seatFor and (moth.seatFor - at).Magnitude < 0.05 then return moth.seat end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local not_ = { moth.folder }
	for _, n in { "Actors", "ActorRigs", "DayWonder" } do local f = workspace:FindFirstChild(n) if f then table.insert(not_, f) end end
	for _, p in game:GetService("Players"):GetPlayers() do if p.Character then table.insert(not_, p.Character) end end
	rp.FilterDescendantsInstances = not_
	local hit = workspace:Raycast(at + V3(0, 0.6, 0), V3(0, -2.6, 0), rp)
	moth.seatFor = at
	moth.seat = if hit and hit.Normal.Y > 0.8 then hit.Position + V3(0, 0.07, 0) else nil
	return moth.seat
end
local exact = nil -- a place to sit that no ray finds: the lid of the savings jar
local lead = nil -- a film has asked it to come (client/Story films.NewCart)
local function stepMoth(dt, on, dist)
	local keen = (ClientState.data.day or 1) <= 3
	local m = moth.m
	if not on or not (keen or since > 16 or lead) then
		if not m then return end
		Moth.leave(m) -- it does not vanish: it goes
	elseif not m or m.left then -- off it goes, from just in front of your eyes
		local c = Camera.cframe
		m = Moth.new((since * 7.3 + clock) % 91, if m then m.p elseif lead and lead.from then lead.from else (c * CF(-1.1, -0.35, -3.2)).Position)
		moth.m, moth.state, moth.back = m, "on", 0
	end
	local goal, perch = (lead and lead.at) or target or m.p, nil
	if lead then moth.back = 0 end
	if lead and not m.left then
		m.up = 0
	elseif not m.left then
		if moth.back > 0 then -- it has come back for you: once past your eyes, and off again
			moth.back -= dt
			goal = (Camera.cframe * CF(-0.7, -0.1, -4.2)).Position
			if (goal - m.p).Magnitude < 1.6 then moth.back = math.min(moth.back, 0.5) end
			m.still = 0
		else
			perch = exact or seat(goal)
			if perch then goal = perch end
			if m.still > REST and dist > 11 then moth.back = 4 end
		end
	end
	Moth.step(m, dt, goal, perch)
	if m.left and m.k <= 0 then return hide() end
	-- SPEED (31 Dec): this was the dearest thing in the client, a third of every frame. Sitting down, or far off, a moth is drawn twenty times a second; the arrow is not touched while nobody sees it
	moth.wait = (moth.wait or 0) + dt
	if moth.wait < (if m.sits then 1 / 15 elseif (m.p - Camera.cframe.Position).Magnitude > 22 then 1 / 24 else 1 / 40) then return end
	moth.wait = 0
	moth.body.CFrame = m.cf
	if moth.rig then
		for bone, turn in Moth.wings(m) do moth.rig.pose[bone] = turn end
		moth.rig:apply(m.cf)
	end
	local breathe = 0.85 + 0.15 * math.sin(clock * 3.1)
	moth.light.Brightness = 0.6 * m.k * breathe
	local rate = if m.left then 0 elseif m.sits then 2 else 8 + 4 * math.floor(5 * m.effort + 0.5)
	if rate ~= moth.rate then moth.rate = rate moth.dust.Rate = rate end
	moth.glow.ImageTransparency = 1 - 0.55 * m.k * breathe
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
		local corner = canvas.AbsolutePosition -- asked once: each question may make the engine lay out the screen again
		local px, py = (sp.X - corner.X) / scale, (sp.Y - corner.Y) / scale
		local cx, cy = size.X / 2, size.Y / 2
		local inside = sp.Z > 0 and px > size.X * 0.06 and px < size.X * 0.94 and py > size.Y * 0.05 and py < size.Y * 0.95
		if not inside and dist > 5 then
			want = 1
			local dx, dy = px - cx, py - cy
			if sp.Z <= 0 then dx, dy = -dx, math.abs(dy) end -- behind: the point is mirrored
			if math.abs(dx) < 1 and math.abs(dy) < 1 then dx = 1 end
			-- an oval that keeps clear of the corners: they belong to the goal, the purse and two thumbs
			local a = math.atan2(dy / size.Y, dx / size.X)
			local wide = if Controls.device ~= "touch" then 0.36 elseif math.cos(a) > 0 then 0.14 else 0.31 -- on glass the round buttons own the right third, and the stick and TEST the left edge: it lay on Jump
			local x, y = cx + math.cos(a) * size.X * wide, cy + math.sin(a) * size.Y * (if Controls.device == "touch" and math.sin(a) < 0 then 0.14 else 0.27)
			pin.x, pin.y = (pin.x or x) + (x - (pin.x or x)) * math.min(1, dt * 12), (pin.y or y) + (y - (pin.y or y)) * math.min(1, dt * 12)
			pin.frame.Position = UDim2.fromOffset(pin.x, pin.y)
			pin.turn.Rotation = math.deg(math.atan2(dy, dx))
		end
	end
	if want == 0 and pin.k <= 0.03 then
		if pin.shown ~= false then pin.shown, pin.k = false, 0 pin.frame.Visible = false end
		return
	end
	pin.shown = true
	pin.k += (want * vis - pin.k) * math.min(1, dt * 9)
	pin.frame.Visible = pin.k > 0.03
	pin.scale.Scale = pin.k * (1 + 0.05 * math.sin(clock * 4))
end
local function step(dt, canvas, view)
	clock += dt
	since += dt
	local d = ClientState.data
	local me = (d.players or {})[tostring(game:GetService("Players").LocalPlayer.UserId)]
	local out = me and type(me.where) == "string" and string.sub(me.where, 1, 5) == "Area_" and not string.find(me.where, "^Area_road") -- on a walk (server/Stroll): the bench is a wood away, and no moth flies that far
	local g = if out or d.mission or d.phase == "Title" or d.phase == "Ending" or d.phase == "Demo" then nil else d.guide
	if g ~= name then name, since, look, target = g, 0, 0, nil if moth.m then moth.back = 0 end end
	look -= dt
	if name and look <= 0 then look, target, exact = 0.7, Guide.where(name), nil local lid = name == "CertSpot" and require("./DayJar").lid() if lid then target, exact = lid, lid end end -- the cart it stands on may have been changed for a better one
	local free = Controls.context == "play" and Camera.mode == "play" and not Camera.uiMode
	local on = target ~= nil and free and since > 0.6
	local dist = if target then (target - Camera.cframe.Position).Magnitude else 0
	stepMoth(dt, on or lead ~= nil, dist)
	local arrow = on and ((d.day or 1) <= 3 or since > 16)
	if arrow or pin.k > 0.03 then
		local vis, size, scale = view()
		stepPin(dt, arrow, dist, vis, size, scale, canvas)
	else stepPin(dt, false, dist, 0, nil, 1, canvas) end
end
function Guide.lead(at: Vector3?, from: Vector3?) lead = if at then { at = at, from = from } else nil end -- nil = it is its own moth again
function Guide.pos(): Vector3? return moth and moth.m and moth.m.p or nil end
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
