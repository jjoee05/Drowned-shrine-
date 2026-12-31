--!nonstrict
-- A SNOW DAY (State.dayKind = "snow", Shared/DayKinds), from dawn until we go out at night. Owner: day. Big slow flakes round whoever looks, none under a roof; and on the ground it does what snow does on cobbles:
-- it lies between the stones first, and the tops stay dark. That is one flat sheet that rises a few inches in the course of the day through the bumps of the road; along the walls it drifts. What lies before our door is work (server/DayChores).
-- Cost: one emitter (170 flakes a second, 60 on a phone), one sheet, 26 drifts of 800 triangles and five heaps of 2,600, no shadows; nothing moves in a frame but the box the flakes fall from. Started by client/DayFair
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ClientState = require("./ClientState")
local V3, CF = Vector3.new, CFrame.new
local Snow = { OPEN = { Dawn = true, Day = true, Closing = true }, FROM = -0.065, TO = -0.008, OVER = 420 } -- the sheet: where it begins, where it ends, seconds
local WHITE = Color3.fromRGB(163, 174, 194) -- not white: a lamp makes it white, and Roblox would burn it out
local live = nil
local function call(n, fn, ...) local ok, m = pcall(require, script.Parent[n]) if ok and type(m) == "table" and m[fn] then pcall(m[fn], ...) end end
local function part(name, size, cf, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end
local Rig, RS = nil, game:GetService("ReplicatedStorage")
-- art/models/day_snow.mjs; where that is not there yet, a flat ball
local function heap(model, cf, size, parent)
	Rig = Rig or require(RS.Shared.Rig)
	local d = Rig.def(model)
	local pc = d and d.pieces and d.pieces[1]
	if pc then
		local ok, p = pcall(Rig.makePart, model, pc, Color3.fromHex(pc.color), size, RS:FindFirstChild("Meshes"))
		if ok and p then
			p.Name = model
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.Snow
			p.CFrame = cf * CF(V3(pc.pos[1], pc.pos[2], pc.pos[3]) * size)
			p.Parent = parent
			return p
		end
	end
	local p = part(model, V3(4.4, 1.4, 3) * size, cf, parent)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	p.Material, p.Color = Enum.Material.Snow, WHITE
	return p
end
local function stop()
	if not live then return end
	live.folder:Destroy()
	live = nil
	call("Audio", "ambience", nil)
end
local function start(street)
	local f = Instance.new("Folder")
	f.Name = "DaySnow"
	local w = { folder = f, street = street, t = 0, heaps = {}, small = UserInputService.TouchEnabled }
	w.sheet = part("sheet", V3(190, 0.05, 23), CF(0, Snow.FROM, -20.1), f)
	w.sheet.Material, w.sheet.Color = Enum.Material.Snow, WHITE
	for i = 1, 26 do -- along the foot of the walls, on both sides; never twice the same
		local far = i % 2 == 0
		local x = -84 + i * 6.5 + (i * 37 % 5) - 2
		heap("day_snowdrift", CF(x, 0, if far then -30.6 - (i * 13 % 7) * 0.08 else -9.9 + (i * 11 % 6) * 0.1) * CFrame.Angles(0, (if far then math.pi else 0) + (i * 23 % 9 - 4) * 0.03, 0), 0.8 + (i * 17 % 5) * 0.12, f)
	end
	w.sky = part("flakes", V3(48, 1, 48), CF(0, 16, -20), f)
	w.sky.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed = "rbxasset://textures/particles/sparkles_main.dds", if w.small then 60 else 170, NumberRange.new(4.5, 6), NumberRange.new(2.6, 4)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15, 0.05), NumberSequenceKeypoint.new(1, 0.15, 0.05) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.15), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Color, e.LightInfluence, e.LightEmission = ColorSequence.new(Color3.fromRGB(232, 238, 250)), 0.75, 0.12
	e.Acceleration, e.SpreadAngle, e.EmissionDirection, e.Rotation, e.RotSpeed = V3(0.35, 0, 0.1), Vector2.new(24, 24), Enum.NormalId.Bottom, NumberRange.new(0, 360), NumberRange.new(-60, 60)
	e.Parent = w.sky
	w.rain = e
	f.Parent = workspace
	live = w
	call("Audio", "ambience", { amb_wind = 0.4 })
end
local look, Plan = 0, nil
function Snow.isUp(): boolean return live ~= nil end
function Snow.height(): number return if live then live.sheet.CFrame.Position.Y else Snow.FROM end
function Snow.step(dt)
	look -= dt
	local w = live
	if look <= 0 then
		look = 0.25
		local d = ClientState.data
		local street = workspace:FindFirstChild("Street")
		local on = d.dayKind == "snow" and Snow.OPEN[d.phase] == true and not d.mission and street ~= nil
		if not on or w and w.street ~= street then stop() end
		if on and not live then start(street) end
		w = live
		if not w then return end
		w.t += 0.25
		if Plan == nil then local ok, P = pcall(require, game:GetService("ReplicatedStorage").Shared.LightPlan) Plan = if ok then P else false end
		local eye = workspace.CurrentCamera.CFrame.Position
		w.rain.Enabled = not (Plan and Plan.indoors(eye) or math.abs(eye.X) > 200)
		if d.phase ~= "Dawn" then w.lain = (w.lain or 0) + 0.25 end
		local k = math.clamp(0.25 + (w.lain or 0) / Snow.OVER, 0, 1)
		w.sheet.CFrame = CF(0, Snow.FROM + (Snow.TO - Snow.FROM) * k, -20.1)
		-- what is still to be swept (server/DayChores): a heap for each, gone with a puff
		local chores, have = workspace:FindFirstChild("DayChores"), {}
		for _, p in chores and chores:GetAttribute("Kind") == "snow" and chores:GetChildren() or {} do
			if p:IsA("BasePart") then
				have[p] = true
				if not w.heaps[p] then local s = p.Position w.heaps[p] = heap("day_snowheap", CF(s.X, 0, s.Z) * CFrame.Angles(0, s.X * 0.7, 0), 1, w.folder) end
			end
		end
		for p, h in w.heaps do if not have[p] then
			w.heaps[p] = nil
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = "rbxasset://textures/particles/smoke_main.dds", 0, NumberRange.new(0.6, 1.2), NumberRange.new(3, 7), Vector2.new(80, 80)
			e.Size, e.Transparency, e.Color, e.Acceleration = NumberSequence.new(0.8, 2), NumberSequence.new(0.35, 1), ColorSequence.new(WHITE), V3(0, -5, 0)
			e.Parent = h
			e:Emit(22)
			h.Transparency = 1
			task.delay(1.4, function() h:Destroy() end)
		end end
	end
	if w then
		local eye = workspace.CurrentCamera.CFrame.Position
		w.sky.CFrame = CF(eye.X, eye.Y + 11, eye.Z)
	end
end
function Snow.start()
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(Snow.step, math.min(dt, 0.1))
		if not ok then warn("[DaySnow] " .. tostring(e)) stop() look = 1e9 end
	end)
end
return Snow
