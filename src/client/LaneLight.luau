--!nonstrict
-- THE LIGHT ON LANTERN LANE, the part Roblox does not do by itself. Owner: bench. Jamie, 28 Dec 15:52: "colour temperature, practical lights, falloff, translucency, contact shadows, volumetric light, wet
-- reflections, bloom". Everything is made on the player's own machine, over world/Street, and only while the street is in the world. A phone gets the contact shadows and the lamps, nothing that moves.
--   colour temperature   lamps and shop windows 2,400 to 3,000 K against a cool sky (the sky and the sun are in Shared/Moods)
--   practical lights     every bay window throws its light on the pavement; lamps burn low by day, full at dusk; the three nearest throw shadows
--   contact shadows      a soft dark patch under everything that stands on the ground, and along the foot of the houses
--   volumetric light     a cone of lit air under each lamp when it is dark; slanting shafts of sun past the rooms across the lane; dust in them
--   wet reflections      each near lamp and window is mirrored in the stones, at the place where it would really be seen, longer and brighter the flatter you look
--   LaneLight.level(clock) → 0..1 how much the lamps matter     LaneLight.mirror(cam, light, y) → the spot on the ground, how flat the look is
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local V3, CF = Vector3.new, CFrame.new
local LaneLight = {}
local Plan = require(RS:WaitForChild("Shared"):WaitForChild("LightPlan"))
local WARM, TALLOW = Color3.fromRGB(255, 178, 102), Color3.fromRGB(255, 197, 133) -- about 2,400 K and 3,000 K
-- the bay windows of world/Street: x, z of the glass, which way they look (1 = +Z), colour, how bright
LaneLight.BAYS = {
	{ -79.8, -33, 1, "#ffb469" }, { -69, -33, 1, "#ffbf7a" }, { -55.8, -33, 1, "#ff9d4f" }, { -41.6, -33, 1, "#ff9d4f" }, { -25.6, -33, 1, "#ffc284" }, { -9.6, -33, 1, "#ffd08a" }, { 3.8, -33, 1, "#ffd08a" },
	{ 18.2, -33, 1, "#ffba70" }, { 57.2, -33, 1, "#ffbf7a" }, { 68.8, -33, 1, "#ffa65a" }, { 63.8, -1, -1, "#ffc284" }, { 81.4, -1, -1, "#ffba70" }, { -86.2, -1, -1, "#ffb469" },
}
LaneLight.SHAFTS = { { 45.5, 17, -27 }, { 45.5, 17, -20 }, { 45.5, 17, -12.5 }, { -47.5, 18, -26 }, { -47.5, 18, -18 }, { -47.5, 18, -11 }, { -34.6, 24, -36 } }
local ROAD = { -30.6, -9.6, 96 } -- z from, z to, |x| up to
function LaneLight.level(clock: number): number -- 1 in the dark, .3 at noon
	local h = math.abs((clock - 12.5 + 12) % 24 - 12) -- hours from the middle of the day
	local k = math.clamp((h - 2.6) / 1.8, 0, 1)
	return 0.3 + 0.7 * k * k * (3 - 2 * k)
end
function LaneLight.mirror(cam: Vector3, light: Vector3, y: number): (Vector3, number)
	local a, b = cam.Y - y, light.Y - y
	local t = a / math.max(a + b, 1e-3)
	local at = V3(cam.X + (light.X - cam.X) * t, y, cam.Z + (light.Z - cam.Z) * t)
	local flat = math.sqrt((at.X - cam.X) ^ 2 + (at.Z - cam.Z) ^ 2)
	return at, a / math.max(1e-3, math.sqrt(flat * flat + a * a)) -- sine of the angle to the ground: 0 = along it
end
local Images = {}
local small, folder, hold = false, nil, nil
local lamps, cones, streaks, shafts = {}, {}, {}, {}
local conn, clockWas, sunWas, near = nil, nil, nil, 0
local function image(name)
	local id = Images[name]
	return id and "rbxassetid://" .. string.format("%d", id) or nil
end
local function spot(at)
	local a = Instance.new("Attachment")
	a.Parent = hold
	a.WorldPosition = at
	return a
end
local function beam(tex, color, a, b, w0, w1)
	local e = Instance.new("Beam")
	e.Attachment0, e.Attachment1 = a, b
	e.Texture, e.TextureMode, e.TextureLength, e.TextureSpeed = tex, Enum.TextureMode.Stretch, 1, 0
	e.Color = ColorSequence.new(color)
	e.Width0, e.Width1, e.Segments, e.CurveSize0, e.CurveSize1 = w0, w1, 1, 0, 0
	e.FaceCamera, e.LightEmission, e.LightInfluence = true, 1, 0
	e.Transparency = NumberSequence.new(1)
	e.Enabled = false
	e.Parent = hold
	return e
end
local function fade(e, k) -- how much of it is there, 0..1. Written only when it can be seen to change
	k = math.clamp(k, 0, 1)
	if math.abs((e.k or 0) - k) < 0.015 and (e.k ~= nil) then return end
	e.k = k
	e.b.Enabled = k > 0.02
	if k > 0.02 then e.b.Transparency = if e.tail then NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - k), NumberSequenceKeypoint.new(1, 1 - k * e.tail) }) else NumberSequence.new(1 - k) end
end
local function patch(name, cf, w, d, trans)
	local tex = image(name)
	if not tex then return end
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = "Contact", V3(w, 0.02, d), cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	local e = Instance.new("Decal")
	e.Face, e.Texture, e.Transparency = Enum.NormalId.Top, tex, trans
	e.Parent = p
	p.Parent = folder
end
local function contacts(map)
	local n = 0
	for _, m in map:GetDescendants() do
		if m:IsA("Model") and string.sub(m.Name, 1, 5) == "Prop_" and not string.match(m.Name, "lane_") then
			local cf, s = m:GetBoundingBox()
			local foot = cf.Position.Y - s.Y / 2
			if foot > -0.4 and foot < 0.35 and s.X < 12 and s.Z < 12 and s.Y > 0.6 then
				patch("fx_blob", CF(cf.Position.X, 0.13, cf.Position.Z) * (cf - cf.Position), s.X * 1.45 + 0.5, s.Z * 1.45 + 0.5, 0.25)
				n += 1
				if n >= (if small then 30 else 260) then break end
			end
		end
	end
	for i = -2, 1 do -- where the walls meet the pavement
		patch("fx_edge", CF(24.5 + i * 49, 0.06, -32.9) * CFrame.Angles(0, 0, 0), 49, 2.4, 0.3)
	end
	for _, q in { { 69.6, 48 }, { -69.6, 47 } } do patch("fx_edge", CF(q[1], 0.06, -1.1) * CFrame.Angles(0, math.pi, 0), q[2], 2.4, 0.3) end
	return n
end
local function put(map) -- build it all for this copy of the street
	local ok, ids = pcall(function() return require(RS:WaitForChild("Shared").gen.AssetIds) end)
	Images = ok and type(ids) == "table" and ids.images or {}
	small = UserInputService.TouchEnabled and not GuiService:IsTenFootInterface()
	folder = Instance.new("Folder")
	folder.Name = "LaneLight"
	hold = Instance.new("Part")
	hold.Name, hold.Size, hold.Anchored, hold.CanCollide, hold.CanQuery, hold.CanTouch, hold.Transparency = "Hold", V3(0.1, 0.1, 0.1), true, false, false, false, 1
	hold.CFrame = CF(0, -20, 0)
	hold.Parent = folder
	folder.Parent = workspace
	contacts(map)
	for _, d in map:GetDescendants() do
		if d:IsA("Light") and d.Parent and d.Parent.Name == "StreetLight" then
			local q = { l = d, base = d.Brightness, at = d.Parent.CFrame.Position, color = d.Color, post = d:GetAttribute("Post") == true }
			table.insert(lamps, q)
			if q.post then -- the far, faint part of the falloff: it only just keeps the dark between two posts from being black
				local w = Instance.new("Part")
				w.Name, w.Size, w.CFrame, w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow, w.Transparency = "PostWide", V3(0.1, 0.1, 0.1), CF(q.at), true, false, false, false, false, 1
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = d.Color, Plan.post.wide.r, Plan.post.wide.b, false, w
				w.Parent = folder
			end
		end
	end
	for _, q in LaneLight.BAYS do -- the window itself is the lamp: a wide soft throw down on the pavement
		local p = Instance.new("Part")
		p.Name, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = "WindowThrow", V3(5.5, 5, 0.2), true, false, false, false, false, 1
		p.CFrame = CFrame.lookAt(V3(q[1], 6, q[2]), V3(q[1], 1.2, q[2] + q[3] * 9))
		local l = Instance.new("SurfaceLight")
		l.Face, l.Angle, l.Range, l.Brightness, l.Color, l.Shadows = Enum.NormalId.Front, 95, Plan.bay.r, Plan.bay.b, Color3.fromHex(q[4]):Lerp(Color3.fromHex(Plan.color.window), 0.5), false
		l.Parent = p
		p.Parent = folder
		table.insert(lamps, { l = l, base = Plan.bay.b, at = V3(q[1], 6, q[2]), color = l.Color, window = true })
	end
	if small then return end
	local shaft, streak = image("fx_shaft"), image("fx_streak")
	if shaft then
		for _, q in lamps do
			if not q.window and q.post and #cones < 14 then
				local e = { b = beam(shaft, q.color:Lerp(WARM, 0.5), spot(q.at + V3(0, 0.6, 0)), spot(V3(q.at.X, 0.2, q.at.Z)), 2.2, 15), tail = 0.15, at = q.at }
				table.insert(cones, e)
			end
		end
		for _, q in LaneLight.SHAFTS do table.insert(shafts, { b = beam(shaft, Color3.fromRGB(255, 226, 184), spot(V3(q[1], q[2], q[3])), spot(V3(q[1], 0, q[3])), 4.5, 7), tail = 0.3, from = V3(q[1], q[2], q[3]) }) end
		local air = Instance.new("Part") -- dust, only ever seen where light catches it
		air.Name, air.Size, air.CFrame, air.Anchored, air.CanCollide, air.CanQuery, air.CanTouch, air.Transparency = "Air", V3(110, 16, 22), CF(0, 9, -20), true, false, false, false, 1
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed = "rbxasset://textures/particles/sparkles_main.dds", 9, NumberRange.new(7, 12), NumberRange.new(0.05, 0.25)
		e.Size, e.LightInfluence, e.LightEmission, e.SpreadAngle = NumberSequence.new(0.05), 1, 0.2, Vector2.new(180, 180)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
		e.Shape = Enum.ParticleEmitterShape.Box
		e.Parent = air
		air.Parent = folder
	end
	-- after the rain: drips from the eaves and the arms of the lamps, a breath of mist low over the stones, moths that cannot leave a lamp alone
	local function puff(at, size, o)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = "Air", size, CF(at), true, false, false, false, false, 1
		local e = Instance.new("ParticleEmitter")
		for n, v in o do e[n] = v end
		e.Shape = Enum.ParticleEmitterShape.Box
		e.Parent = p
		p.Parent = folder
	end
	for _, q in { { -66, 9, -30.8 }, { -25.6, 9, -30.8 }, { 3.8, 9, -30.8 }, { 18.2, 9, -30.8 }, { 57, 9, -30.8 }, { 51.5, 17.4, -17 }, { -53.5, 18.6, -17 } } do
		puff(V3(q[1], q[2], q[3]), V3(8, 0.1, 0.4), { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 1.1, Lifetime = NumberRange.new(0.75, 0.8), Speed = NumberRange.new(0.1), Acceleration = V3(0, -30, 0),
			Size = NumberSequence.new(0.07), Transparency = NumberSequence.new(0.35), LightInfluence = 1, LightEmission = 0.1, EmissionDirection = Enum.NormalId.Bottom })
	end
	puff(V3(0, 0.9, -20), V3(120, 0.6, 20), { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 5, Lifetime = NumberRange.new(9, 14), Speed = NumberRange.new(0.1, 0.4), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-4, 4),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 11) }), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.955), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(Color3.fromRGB(150, 160, 190)), LightInfluence = 0.8, LightEmission = 0.05 })
	for _, q in { { -11.6, 11.4, -28.3 }, { 21.5, 11.4, -12.1 }, { -30.5, 11.4, -12.1 } } do
		puff(V3(q[1], q[2], q[3]), V3(1.8, 1.4, 1.8), { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 2.2, Lifetime = NumberRange.new(1.2, 2.4), Speed = NumberRange.new(0.6, 1.6), SpreadAngle = Vector2.new(180, 180), Drag = 1.5,
			Size = NumberSequence.new(0.09), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(1, 1) }), Color = ColorSequence.new(Color3.fromRGB(230, 214, 180)), LightInfluence = 1 })
	end
	if streak then for i = 1, 12 do streaks[i] = { b = beam(streak, TALLOW, spot(V3(0, -20, 0)), spot(V3(0, -20, 1)), 1, 1) } end end
end
local function clear()
	if folder then folder:Destroy() end
	folder, hold, clockWas, sunWas = nil, nil, nil, nil
	table.clear(lamps)
	table.clear(cones)
	table.clear(streaks)
	table.clear(shafts)
end
-- If the console struggles, shadow lamps go one at a time (never under two) before anything else is lost; they come back only after a long smooth stretch
local many, slowFor, smoothFor = 5, 0, 0
local function ease(dt)
	if dt > 0.25 then return end -- a map being put up, not a slow picture
	if dt > 0.027 then slowFor, smoothFor = slowFor + dt, 0 elseif dt < 0.0185 then slowFor, smoothFor = math.max(0, slowFor - dt), smoothFor + dt else slowFor = math.max(0, slowFor - dt * 0.5) end
	if slowFor > 3 and many > 2 then many, slowFor = many - 1, 0 elseif smoothFor > 25 and many < 5 then many, smoothFor = many + 1, 0 end
	Lighting:SetAttribute("ShadowLamps", many)
end
local function step(dt)
	local cam = workspace.CurrentCamera
	ease(dt)
	if not folder or not cam then return end
	local at = cam.CFrame.Position
	local away = math.abs(at.X) > 130 or at.Z > 40 or at.Z < -60 or at.Y > 60 or at.Y < 0.5 -- a close-up stage, a night area, the back of the shop
	local clock = Lighting.ClockTime
	local level = LaneLight.level(clock)
	if clockWas == nil or math.abs(clock - clockWas) > 0.02 then
		clockWas = clock
		for _, q in lamps do q.l.Brightness = q.base * (if q.window then 0.35 + 0.65 * level else level) end
	end
	near += dt
	if near > 0.35 then -- the lamps that matter here and now
		near = 0
		table.sort(lamps, function(a, b) return (a.at - at).Magnitude < (b.at - at).Magnitude end)
		if not small and not away then
			local n = 0
			for i, q in lamps do
				local want = q.post and n < many and level > 0.5
				if want then n += 1 end
				if q.post and q.l.Shadows ~= want then q.l.Shadows = want end
			end
		end
	end
	if small then return end
	local dark = math.clamp((level - 0.45) / 0.55, 0, 1)
	for _, e in cones do
		local d = (e.at - at).Magnitude
		fade(e, if away then 0 else 0.2 * dark * math.clamp((d - 5) / 10, 0, 1) * math.clamp((90 - d) / 40, 0, 1)) -- never a fog in the face
	end
	local sun = Lighting:GetSunDirection()
	local low = if sun.Y > 0.08 then math.clamp((0.72 - sun.Y) / 0.35, 0, 1) else 0
	if sunWas == nil or (sun - sunWas).Magnitude > 0.01 then
		sunWas = sun
		for _, e in shafts do if sun.Y > 0.08 then
			local len = math.min(e.from.Y / sun.Y, 46)
			e.b.Attachment1.WorldPosition = e.from - sun * len
		end end
	end
	for _, e in shafts do fade(e, if away then 0 else 0.12 * low * math.clamp(((e.from - at).Magnitude - 8) / 14, 0, 1)) end
	for i, e in streaks do
		local q = lamps[i]
		local k = 0
		if q and not away then
			local p, sine = LaneLight.mirror(at, q.at, 0.12)
			local d = (p - at).Magnitude
			local edge = math.min(p.Z - ROAD[1], ROAD[2] - p.Z, ROAD[3] - math.abs(p.X))
			if edge > 0 and d < 70 then
				k = (1 - sine) ^ 2.2 * (0.18 + 0.62 * level) * math.clamp(edge / 1.5, 0, 1) * math.clamp((70 - d) / 25, 0, 1) * math.min(1, q.base / 1.2)
				local way = V3(p.X - at.X, 0, p.Z - at.Z)
				way = if way.Magnitude > 0.1 then way.Unit else V3(0, 0, 1)
				local long = 1.2 + d * 0.13 * (1 - sine)
				e.b.Attachment0.WorldPosition, e.b.Attachment1.WorldPosition = p - way * long, p + way * long * 1.3
				local w = (if q.window then 2.6 else 0.7) + d * 0.022
				if math.abs((e.w or 0) - w) > 0.05 then
					e.w = w
					e.b.Width0, e.b.Width1 = w, w
				end
				if e.of ~= q then
					e.of = q
					e.b.Color = ColorSequence.new(q.color:Lerp(TALLOW, 0.3))
				end
			end
		end
		fade(e, k)
	end
end
function LaneLight.start()
	local function arrived(map)
		if map.Name ~= "Street" or not map:IsA("Model") then return end
		task.wait(1.5) -- its pieces are still coming in
		if map.Parent ~= workspace then return end
		clear()
		local fine, e = pcall(put, map)
		if not fine then
			warn("[LaneLight] " .. tostring(e))
			clear()
		end
	end
	workspace.ChildAdded:Connect(arrived)
	workspace.ChildRemoved:Connect(function(m) if m.Name == "Street" then clear() end end)
	conn = RunService.RenderStepped:Connect(step)
	local now = workspace:FindFirstChild("Street")
	if now then task.spawn(arrived, now) end
end
LaneLight._ = { put = put, step = step, clear = clear, parts = function() return folder, lamps, cones, streaks, shafts end }
return LaneLight
