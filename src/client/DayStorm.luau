--!nonstrict
-- FIRE AND FLOOD, seen (server/DayChores keeps the folder workspace.DayChores: attributes Kind, Left 1..0, and one part for each thing still to do). Owner: day.
--   flood  it pours, and the water stands in the road; every drain that is cleared takes a third of it away      fire  smoke and a red light over the roofs at the far end, embers on the wind, small fires on the cobbles
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local V3, CF = Vector3.new, CFrame.new
local Storm = { DEEP = 0.17, FROM = -0.09 } -- how high the water stands over the road at its worst; its floor, under the puddles
local live = nil
local function plan() local ok, P = pcall(require, game:GetService("ReplicatedStorage").Shared.LightPlan) return if ok then P else nil end
local function call(n, fn, ...) local ok, m = pcall(require, script.Parent[n]) if ok and type(m) == "table" and m[fn] then pcall(m[fn], ...) end end
local function part(name, size, at, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency = name, size, CF(at), 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end
local function emit(p, o)
	local e = Instance.new("ParticleEmitter")
	for k, v in o do e[k] = v end
	e.Parent = p
	return e
end
local function seq(...) local l = {} for i, q in { ... } do l[i] = NumberSequenceKeypoint.new(q[1], q[2]) end return NumberSequence.new(l) end
local function flame(w, at) -- a fire no higher than a boot
	local p = part("spark", V3(0.5, 0.1, 0.5), at, w.folder)
	emit(p, { Texture = "rbxasset://textures/particles/fire_main.dds", Rate = 26, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(1.2, 2.4), Size = seq({ 0, 0.7 }, { 1, 0.1 }), Transparency = seq({ 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 }),
		Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(220, 70, 20)), LightEmission = 0.9, LightInfluence = 0, Rotation = NumberRange.new(0, 360), SpreadAngle = Vector2.new(12, 12), EmissionDirection = Enum.NormalId.Top })
	emit(p, { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 5, Lifetime = NumberRange.new(1.5, 2.6), Speed = NumberRange.new(1.5, 2.5), Size = seq({ 0, 0.5 }, { 1, 2.2 }), Transparency = seq({ 0, 1 }, { 0.2, 0.75 }, { 1, 1 }),
		Color = ColorSequence.new(Color3.fromRGB(60, 56, 54)), LightInfluence = 1, EmissionDirection = Enum.NormalId.Top })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 138, 60), 11, 1.4, false
	l.Parent = p
	return { p = p, l = l, s = at.X }
end
local function stop()
	local w = live
	live = nil
	if not w then return end
	w.folder:Destroy()
	if w.kind == "flood" then call("Audio", "ambience", nil) end
end
local function start(f)
	local folder = Instance.new("Folder")
	folder.Name = "DayStorm"
	local w = { of = f, kind = f:GetAttribute("Kind"), folder = folder, t = 0, level = 1, fires = {}, small = UserInputService.TouchEnabled }
	if w.kind == "flood" then
		w.water = part("standing", V3(190, 0.05, 21), V3(0, Storm.FROM, -20.1), folder)
		w.water.Material, w.water.Color, w.water.Transparency, w.water.Reflectance = Enum.Material.Glass, Color3.fromRGB(84, 96, 112), 0.66, 0.28
		w.sky = part("rain", V3(46, 1, 46), V3(0, 24, -20), folder)
		w.rain = emit(w.sky, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = if w.small then 130 else 330, Lifetime = NumberRange.new(0.55, 0.7), Speed = NumberRange.new(42, 50), Size = NumberSequence.new(0.16), Squash = NumberSequence.new(3),
			Orientation = Enum.ParticleOrientation.VelocityParallel, Transparency = NumberSequence.new(0.62), Color = ColorSequence.new(Color3.fromRGB(176, 190, 214)), LightInfluence = 0.7, LightEmission = 0.1, SpreadAngle = Vector2.new(3, 3), EmissionDirection = Enum.NormalId.Bottom })
		call("Audio", "ambience", { amb_rain = 0.7, amb_wind = 0.25 })
	else
		local far = part("glow", V3(14, 2, 8), V3(-96, 26, -26), folder) -- behind the roofs of the far end
		w.glow = Instance.new("PointLight")
		w.glow.Color, w.glow.Range, w.glow.Brightness, w.glow.Shadows = Color3.fromRGB(255, 110, 48), 60, 1.6, false
		w.glow.Parent = far
		emit(far, { Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 7, Lifetime = NumberRange.new(9, 13), Speed = NumberRange.new(3.5, 5), Size = seq({ 0, 9 }, { 1, 30 }), Transparency = seq({ 0, 1 }, { 0.12, 0.5 }, { 0.6, 0.72 }, { 1, 1 }),
			Color = ColorSequence.new(Color3.fromRGB(92, 58, 44), Color3.fromRGB(38, 38, 46)), LightInfluence = 0.6, LightEmission = 0.05, Acceleration = V3(0.5, 0.15, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-6, 6), EmissionDirection = Enum.NormalId.Top })
		w.sky = part("embers", V3(50, 6, 34), V3(0, 13, -20), folder)
		emit(w.sky, { Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = if w.small then 5 else 12, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.6, 1.4), Size = seq({ 0, 0.13 }, { 0.7, 0.09 }, { 1, 0 }), Transparency = seq({ 0, 1 }, { 0.1, 0.05 }, { 0.8, 0.3 }, { 1, 1 }),
			Color = ColorSequence.new(Color3.fromRGB(255, 160, 70), Color3.fromRGB(255, 80, 30)), LightEmission = 1, LightInfluence = 0, Acceleration = V3(0.8, -0.5, 0.1), SpreadAngle = Vector2.new(60, 60), EmissionDirection = Enum.NormalId.Bottom })
	end
	folder.Parent = workspace
	live = w
end
local look, Plan = 0, nil
function Storm.step(dt)
	look -= dt
	local seek = look <= 0
	if seek then
		look = 0.25
		local f = workspace:FindFirstChild("DayChores")
		if live and live.of ~= f then stop() end
		if f and not live and f:GetAttribute("Kind") then start(f) end
	end
	local w = live
	if not w then return end
	w.t += dt
	local cam = workspace.CurrentCamera
	local left = w.of:GetAttribute("Left") or 0
	w.level += (left - w.level) * (1 - math.exp(-dt * 0.45)) -- it takes its time to run off
	local eye = cam and cam.CFrame.Position or V3(0, 5, -20)
	if seek then
		Plan = Plan or plan()
		local dry = Plan ~= nil and Plan.indoors(eye) or math.abs(eye.X) > 200 -- under a roof, or out on a job
		w.dry = dry
		if w.rain then w.rain.Enabled = not dry end
	end
	if w.sky then w.sky.CFrame = CF(eye.X, if w.kind == "flood" then eye.Y + 17 else 13, math.clamp(eye.Z, -34, -6)) end
	if w.water then
		w.water.CFrame = CF(0, Storm.FROM + Storm.DEEP * w.level + 0.006 * math.sin(w.t * 1.1), -20.1)
		w.water.Transparency = if w.level < 0.04 then 1 else 0.66
	end
	if w.glow then w.glow.Brightness = (0.4 + 1.2 * w.level) * (1 + 0.18 * math.sin(w.t * 5.1) * math.sin(w.t * 1.7)) end
	if w.kind == "fire" then
		if seek then
			local have = {}
			for _, p in w.of:GetChildren() do if p:IsA("BasePart") then have[p] = true if not w.fires[p] then w.fires[p] = flame(w, p.Position - V3(0, 0.25, 0)) end end end
			for p, q in w.fires do if not have[p] then q.p:Destroy() w.fires[p] = nil end end
		end
		for _, q in w.fires do q.l.Brightness = 1.4 * (0.85 + 0.15 * math.sin(w.t * 13 + q.s) * math.sin(w.t * 5.3 + q.s)) end
	end
end
function Storm.level(): number return if live then live.level else 0 end
function Storm.fires(): number local n = 0 for _ in live and live.fires or {} do n += 1 end return n end
function Storm.start()
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(Storm.step, math.min(dt, 0.1))
		if not ok then warn("[DayStorm] " .. tostring(e)) stop() look = 1e9 end
	end)
end
return Storm
