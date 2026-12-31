--!nonstrict
-- THE THIRTEEN LAMPS, on this screen: under the old signs in the Lane (Shared/DayMakers, world/lib/lane_makers) every lamp burns that somebody has stopped at (flags.makers). A new one catches slowly, as a wick does that has waited. Owner: day.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.DayMakers)
local ClientState = require("./ClientState")
local Makers = {}
local folder, lamps, look = nil, {}, 0
local function away() if folder then folder:Destroy() end folder, lamps = nil, {} end
local function light(i, at)
	local p = Instance.new("Part")
	p.Name = "MakerLamp" .. i
	p.Shape, p.Material, p.Color = Enum.PartType.Ball, Enum.Material.Neon, Color3.fromRGB(255, 176, 92)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame = Vector3.new(0.05, 0.05, 0.05), at
	local ls = {}
	for s = -1, 1, 2 do -- the lamp hangs in line with the board: its light is given a little to either side, or neither face would ever see it
		local h = Instance.new("Attachment")
		h.Position = Vector3.new(1.15 * s, -0.25, 0.35)
		h.Parent = p
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 184, 108), 7.5, 0, false
		l.Parent = h
		table.insert(ls, l)
	end
	p.Parent = folder
	return { part = p, lights = ls, at = at, t = 0 }
end
local function step(dt)
	look -= dt
	if look <= 0 then
		look = 0.5
		local street = workspace:FindFirstChild("Street")
		local lit = (ClientState.data.flags or {}).makers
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
			local near = (q.at.Position - cam).Magnitude < 70 -- far off only the flame is seen
			if near ~= q.near then q.near = near for _, l in q.lights do l.Enabled = near end end
			if not near then continue end
		end
		local k = math.clamp(q.t / 2.4, 0, 1)
		local catch = if q.t < 1.1 then 0.35 + 0.35 * math.sin(q.t * 23) * math.sin(q.t * 7) else 1 -- it spits, it goes nearly out, it takes
		local f = 1 + 0.06 * math.sin(now * 7.3 + i * 2) + 0.05 * math.sin(now * 12.1 + i * 5)
		for _, l in q.lights do l.Brightness = 2.1 * k * catch * f end
		local s = (0.05 + 0.05 * k) * (0.9 + 0.1 * f)
		q.part.Size = Vector3.new(s, s, s)
	end
end
function Makers.count(): number local n = 0 for _ in lamps do n += 1 end return n end
function Makers.start()
	RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(step, math.min(dt, 0.1))
		if not ok then warn("[DayMakers] " .. tostring(e)) away() look = 5 end
	end)
end
return Makers
