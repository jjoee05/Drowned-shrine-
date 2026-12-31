--!nonstrict
-- A ROCKET FOR EVERY WAND SOLD. Owner: day. When the shop has shut and the evening is ours, the Lane lets one off over the roofs for each customer who went home with a wand today, in the colour of what is inside that wand;
-- a wand of the best sort gets the big golden one that hangs in the sky. From server/Game (State.rockets = { id, list = { { c = "#hex", big } } }). Seen from our door: over the houses across the way.
-- Cost: nothing at all until it happens; then at most two in the air, some 100 sparks each (half on a phone), one light without shadows. Over in under twenty seconds. Started by client/DayFair
local RS = game:GetService("ReplicatedStorage")
local Tween = game:GetService("TweenService")
local ClientState = require("./ClientState")
local Controls = require("./Controls")
local Theme = require("./UI/Theme")
local V3 = Vector3.new
local Rock = { MOST = 10, GAP = 1.35, UP = 1.15 }
local seen, shot = nil, 0
local folder = nil
local function sound(n, at, o) local A = Theme.audio() if A and A.play then pcall(A.play, n, at, o) end end
local function seq(...) local l = {} for i, q in { ... } do l[i] = NumberSequenceKeypoint.new(q[1], q[2]) end return NumberSequence.new(l) end
local function part(at)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency = "Rocket", V3(0.3, 0.3, 0.3), CFrame.new(at), 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end
local function emit(p, o)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission, e.LightInfluence, e.Rate = "rbxasset://textures/particles/sparkles_main.dds", 1, 0, 0
	for k, v in o do e[k] = v end
	e.Parent = p
	return e
end
local function pale(c, k) return c:Lerp(Color3.new(1, 0.96, 0.86), k) end
-- what is in a wand is brown or grey as often as not; burning, it is bright. Plain ones burn gold
local function burning(hex: string): Color3
	local h, s = Color3.fromHex(hex):ToHSV()
	return if s < 0.12 then Color3.fromRGB(226, 236, 255) else Color3.fromHSV(h, math.clamp(s * 1.6, 0.45, 0.92), 1)
end
-- one: a thread of sparks up, a breath of dark, and it opens
function Rock.fire(from: Vector3, to: Vector3, color: Color3, big: boolean?)
	if not folder or not folder.Parent then folder = Instance.new("Folder") folder.Name, folder.Parent = "DayRockets", workspace end
	local few = Controls.device == "touch"
	local p = part(from)
	local tail = emit(p, { Rate = if few then 30 else 60, Lifetime = NumberRange.new(0.25, 0.7), Speed = NumberRange.new(0.5, 2), Acceleration = V3(0, -9, 0), SpreadAngle = Vector2.new(180, 180), Size = seq({ 0, 0.9 }, { 1, 0 }), Color = ColorSequence.new(Color3.fromRGB(255, 208, 140), Color3.fromRGB(220, 90, 30)) })
	sound("wind_gust", from, { vol = 0.35, pitch = 2.1 })
	Tween:Create(p, TweenInfo.new(Rock.UP, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(to) }):Play()
	shot += 1
	task.delay(Rock.UP, function()
		if not p.Parent then return end
		tail.Rate = 0
		local n = (if big then 130 else 80) * (if few then 0.5 else 1)
		local c = ColorSequence.new({ ColorSequenceKeypoint.new(0, pale(color, 0.85)), ColorSequenceKeypoint.new(0.18, pale(color, 0.2)), ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(0.35, 0.1, 0.04), 0.5)) })
		local size = if big then 2.6 else 1.9
		-- the ball: all at one speed, so that it is round; air stops it, and then it falls
		emit(p, { Color = c, Lifetime = NumberRange.new(if big then 2.3 else 1.5, if big then 3.2 else 2.1), Speed = NumberRange.new(if big then 44 else 33, if big then 48 else 36), Drag = 2.1, Acceleration = V3(0, -7, 0), SpreadAngle = Vector2.new(180, 180),
			Size = seq({ 0, size }, { 0.5, size * 0.7 }, { 1, 0 }), Transparency = seq({ 0, 0 }, { 0.7, 0.15 }, { 1, 1 }), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq({ 0, 1.6 }, { 0.5, 0.6 }, { 1, 0 }) }):Emit(math.floor(n))
		-- the heart, smaller and paler; the big one: gold that hangs and trickles down like a willow
		emit(p, if big then { Color = ColorSequence.new(Color3.fromRGB(255, 226, 160), Color3.fromRGB(214, 120, 40)), Lifetime = NumberRange.new(3, 4.4), Speed = NumberRange.new(12, 30), Drag = 1.6, Acceleration = V3(0, -9, 0), SpreadAngle = Vector2.new(180, 180), Size = seq({ 0, 1.3 }, { 0.6, 1 }, { 1, 0 }), Transparency = seq({ 0, 0.1 }, { 0.8, 0.3 }, { 1, 1 }) }
			else { Color = ColorSequence.new(pale(color, 0.7)), Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(10, 18), Drag = 2, Acceleration = V3(0, -6, 0), SpreadAngle = Vector2.new(180, 180), Size = seq({ 0, 1.2 }, { 1, 0 }) }):Emit(math.floor(n * (if big then 0.7 else 0.35)))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = pale(color, 0.3), 60, if big then 9 else 6, false
		l.Parent = p
		Tween:Create(l, TweenInfo.new(if big then 1.6 else 0.8, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
		task.wait(0.12) -- it is a street away
		sound("wand_explode", to, { vol = if big then 0.5 else 0.3, pitch = if big then 0.55 else 0.75 + math.random() * 0.2 })
		task.wait(if big then 4.6 else 2.4)
		p:Destroy()
	end)
end
function Rock.show(list: { any })
	for i = 1, math.min(#list, Rock.MOST) do
		local d = ClientState.data
		if d.phase ~= "Closing" or not workspace:FindFirstChild("Street") then break end
		local q = list[i]
		local x = -6 + (if i % 2 == 0 then 1 else -1) * (6 + (i * 17) % 34)
		local to = V3(x + math.random(-5, 5), (if q.big then 82 else 62) + (i * 11) % 15, -92 - (i * 7) % 20)
		Rock.fire(V3(x * 0.8, 16, -84), to, burning(q.c), q.big)
		task.wait(Rock.GAP * (0.7 + math.random() * 0.6))
	end
	task.wait(6)
	if folder then folder:Destroy() folder = nil end
end
function Rock.count(): number return shot end
function Rock.start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local r = ClientState.data.rockets
			if type(r) == "table" and r.id ~= seen then
				local first = seen == nil and ClientState.data.phase ~= "Closing"
				seen = r.id
				if not first then
					task.wait(1.2)
					local ok, e = pcall(Rock.show, r.list or {})
					if not ok then warn("[DayRockets] " .. tostring(e)) end
				end
			end
		end
	end)
end
return Rock
