--!nonstrict
-- A FOG DAY (State.dayKind = "fog"): the lane goes away behind the third lamp, every lamp has a ball of light round it, and it drifts past your face. Owner: day.
-- The air belongs to client/Atmosphere, which writes it when the hour changes; this comes after it in the frame and thickens what it finds, and gives it back.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ClientState = require("./ClientState")
local Fog = { THICK = 0.74, HAZE = 3.2, IN = 0.12, OPEN = { Dawn = true, Day = true, Closing = true } } -- IN: how much of it one sees from a room
local COLOR, DECAY = Color3.fromRGB(122, 132, 152), Color3.fromRGB(78, 80, 92) -- a third of the way there: it must stay as dark as the hour is (Shared/Moods), or it shines like milk
local k, base, mine, breath = 0, nil, nil, nil
local function indoors() local ok, P = pcall(require, game:GetService("ReplicatedStorage").Shared.LightPlan) local c = workspace.CurrentCamera return ok and c ~= nil and P.indoors(c.CFrame.Position) end
local function air() return Lighting:FindFirstChildOfClass("Atmosphere") end
local function puffs(on)
	if not on then if breath then breath:Destroy() breath = nil end return end
	if breath then return end
	local p = Instance.new("Part")
	p.Name, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = "DayFog", Vector3.new(46, 5, 30), true, false, false, false, false, 1
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed = "rbxasset://textures/particles/smoke_main.dds", 7, NumberRange.new(7, 11), NumberRange.new(0.3, 0.9)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 13) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.93), NumberSequenceKeypoint.new(1, 1) })
	e.Color, e.LightInfluence, e.LightEmission, e.Rotation, e.RotSpeed = ColorSequence.new(Color3.fromRGB(176, 182, 196)), 1, 0, NumberRange.new(0, 360), NumberRange.new(-4, 4)
	e.Shape, e.EmissionDirection = Enum.ParticleEmitterShape.Box, Enum.NormalId.Right
	e.Parent = p
	p.Parent = workspace
	breath = p
end
function Fog.step(dt)
	local d = ClientState.data
	local on = d.dayKind == "fog" and Fog.OPEN[d.phase] == true and not d.mission
	local room = on and indoors()
	local want = if not on then 0 elseif room then Fog.IN else 1
	k += (want - k) * (1 - math.exp(-dt * 0.7))
	if k < 0.004 and want == 0 then k = 0 end
	local a = air()
	if not a then return end
	if k == 0 then
		if mine then a.Density, a.Haze, a.Color, a.Decay = base[1], base[2], base[3], base[4] mine, base = nil, nil end
		return puffs(false)
	end
	if not mine or math.abs(a.Density - mine) > 0.0005 then base = { a.Density, a.Haze, a.Color, a.Decay } end -- somebody else has written it since: that is the day without fog
	mine = base[1] + (math.max(base[1], Fog.THICK) - base[1]) * k
	a.Density, a.Haze, a.Color, a.Decay = mine, base[2] + (math.max(base[2], Fog.HAZE) - base[2]) * k, base[3]:Lerp(COLOR, k * 0.35), base[4]:Lerp(DECAY, k * 0.7)
	puffs(on and not room)
	local cam = workspace.CurrentCamera
	if breath and cam then breath.CFrame = CFrame.new(cam.CFrame.Position.X, 3.2, cam.CFrame.Position.Z) end
end
function Fog.how(): number return k end
function Fog.start()
	RunService:BindToRenderStep("DayFog", Enum.RenderPriority.Camera.Value + 4, function(dt)
		local ok, e = pcall(Fog.step, dt)
		if not ok then warn("[DayFog] " .. tostring(e)) RunService:UnbindFromRenderStep("DayFog") end
	end)
end
return Fog
