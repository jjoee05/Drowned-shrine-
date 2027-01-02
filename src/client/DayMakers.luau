--!nonstrict
-- THE THIRTEEN LAMPS, on this screen: under the old signs in the Lane (Shared/DayMakers, world/lib/lane_makers) every lamp burns that somebody has stopped at (flags.makers). A new one catches slowly, as a wick does that has waited. Owner: day.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.DayMakers)
local ClientState = require("./ClientState")
local Theme = require("./UI/Theme")
local Makers = {}
local folder, lamps, look = nil, {}, 0
local forced = nil :: any -- the end: they are dark once more, and come home one by one (client/DayEnding)
local wave = nil -- when the film of all thirteen began
local function away() if folder then folder:Destroy() end folder, lamps = nil, {} end
function Makers.when(i: number): number return math.clamp((Plan.LIST[i].x + 44) / 74, 0, 1) * 5.4 end -- when the camera of films.Thirteen comes past it
local function light(i, at)
	local p = Instance.new("Part")
	p.Name = "MakerLamp" .. i
	p.Shape, p.Material, p.Color = Enum.PartType.Ball, Enum.Material.Neon, Color3.fromRGB(255, 176, 92)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame = Vector3.new(0.05, 0.05, 0.05), at
	-- the lamp hangs in line with the board: its light is given a little to one side, or neither face would ever see it. The side is the one we look from: one light for each lamp, not two (speed, 31 Dec)
	local h = Instance.new("Attachment")
	h.Position = Vector3.new(1.15, -0.25, 0.35)
	h.Parent = p
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 184, 108), 7.5, 0, false
	l.Parent = h
	local ls = { l }
	local b = Instance.new("BillboardGui") -- the halo a small flame has in damp air
	b.Size, b.LightInfluence, b.MaxDistance, b.AlwaysOnTop = UDim2.fromScale(1.3, 1.3), 0, 160, false
	local g = Instance.new("ImageLabel")
	g.Image, g.BackgroundTransparency, g.Size, g.ImageColor3, g.ImageTransparency = "rbxasset://textures/particles/sparkles_main.dds", 1, UDim2.fromScale(1, 1), Color3.fromRGB(255, 190, 110), 1
	g.Parent = b
	b.Parent = p
	p.Parent = folder
	return { halo = b, glow = g, part = p, lights = ls, hang = h, at = at, t = 0 }
end
local call, callAt = nil, 0 -- the sign we are asked to look at (goal "maker"): a light breathes on its board until somebody has been there
local function asked(dt)
	callAt += dt
	local d = ClientState.data
	local want = d.guide == "Maker5" and workspace:FindFirstChild("Street") ~= nil and not ((d.flags or {}).makers or {}).m5
	if want and not call then
		call = Instance.new("Part")
		call.Name, call.Size, call.Transparency = "SignCall", Vector3.new(0.1, 0.1, 0.1), 1
		call.Anchored, call.CanCollide, call.CanQuery, call.CanTouch, call.CastShadow = true, false, false, false, false
		call.CFrame = Plan.at(5) * CFrame.new(Plan.LAMP + Vector3.new(-1.7, -0.6, 1.2))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 196, 120), 11, 0, false
		l.Parent = call
		call.Parent = workspace
	elseif not want and call then
		call:Destroy()
		call = nil
	end
	if call then call.PointLight.Brightness = 2.1 + 1.1 * math.sin(callAt * 2.2) end
end
local function step(dt)
	asked(dt)
	look -= dt
	if look <= 0 then
		look = 0.5
		local street = workspace:FindFirstChild("Street")
		local lit = forced or (ClientState.data.flags or {}).makers
		if not street or not lit then away() return end
		if not folder then folder = Instance.new("Folder") folder.Name = "DayMakers" folder.Parent = workspace end
		local first = next(lamps) == nil
		for i in Plan.LIST do
			if lit["m" .. i] and not lamps[i] then
				lamps[i] = light(i, Plan.at(i) * CFrame.new(Plan.LAMP + Vector3.new(0, -0.02, 0)))
				if first then lamps[i].t = 10 end -- was lit before we came
			end
		end
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for i, q in lamps do
		if q.t < 4 then q.t += dt else
			local near = (q.at.Position - cam).Magnitude < (if wave and (forced or now - wave < 11) then 200 else 42) -- far off only the flame is seen
			if near ~= q.near then q.near = near for _, l in q.lights do l.Enabled = near end end
			if not near then continue end
			q.wait = (q.wait or i * 0.004) + dt
			if q.wait < 0.06 and not (wave and now - wave < 11) then continue end -- a flame does not need sixty pictures a second
			q.wait = 0
			local side = if q.at:PointToObjectSpace(cam).X >= 0 then 1 else -1
			if side ~= q.side then q.side = side q.hang.Position = Vector3.new(1.15 * side, -0.25, 0.35) end
		end
		local k = math.clamp(q.t / 2.4, 0, 1)
		local catch = if q.t < 1.1 then 0.35 + 0.35 * math.sin(q.t * 23) * math.sin(q.t * 7) else 1 -- it spits, it goes nearly out, it takes
		local w = if wave then now - wave - Makers.when(i) else -1 -- all thirteen, one after the other down the lane
		local flare = if w > 0 then 5 * math.exp(-w * 0.75) * math.min(1, w * 7) else 0
		if wave and w > 0 and not q.rung then
			q.rung = true
			local A_ = Theme.audio()
			if A_ and A_.play then pcall(A_.play, "match_light", q.at.Position, { vol = 0.7 }) pcall(A_.play, "wisp", nil, { vol = 0.25, pitch = 0.9 + (Plan.LIST[i].x + 90) / 180 * 0.8 }) end
		end
		local f = 1 + 0.06 * math.sin(now * 7.3 + i * 2) + 0.05 * math.sin(now * 12.1 + i * 5)
		local all = if forced and wave and w > 0 then math.min(1, w) else 0 -- the last picture: they reach down to the cobbles, and to the people who stand under them
		for _, l in q.lights do l.Brightness, l.Range = ((2.1 + 1.6 * all) * k * catch + flare) * f, 7.5 + 8.5 * all + 1.5 * flare end
		local s = (0.06 + 0.07 * k + 0.03 * flare) * (0.9 + 0.1 * f)
		q.part.Size = Vector3.new(s, s, s)
		local h = 1.5 + 0.6 * flare + 0.08 * f
		q.halo.Size = UDim2.fromScale(h, h)
		q.glow.ImageTransparency = 1 - k * catch * math.min(1, 0.55 + 0.12 * flare)
	end
end
function Makers.force(l: any) forced = l wave = nil if not l or next(l) == nil then away() end look = 0 end
function Makers.wave() wave = os.clock() + 0.3 for _, q in lamps do q.rung, q.t = nil, 10 end end
function Makers.count(): number local n = 0 for _ in lamps do n += 1 end return n end
function Makers.start()
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(step, math.min(dt, 0.1))
		if not ok then warn("[DayMakers] " .. tostring(e)) away() look = 5 end
	end)
end
return Makers
