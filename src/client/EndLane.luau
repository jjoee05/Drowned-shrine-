--!nonstrict
-- THE END, IN THE REAL LANE (31 Dec; before this the credits ran over a drawing of a street). Owner: hands (panels). Used by UI/Ending alone.
-- Before dawn, every shop that was once a wandmaker's stands dark. The titles go by while we walk down the lane. Then a name is said, and at that door the lamp under the old sign catches, the window
-- comes up, and we are already on our way to the next. After the thirteenth the camera climbs, and it gets light.
--   EndLane.open() → vista, or nil when there is no lane in the world (UI/Ending then draws its own)
--   vista.light(i, quick)   maker i comes home (order of Shared/DayMakers = order of the names in Story/Credits); the camera goes there unless quick
--   vista.morning(seconds)  the sun, and the last look down the whole row
--   vista.close()           everything as it was found
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plan = require(Shared.DayMakers)
local ClientState = require("./ClientState")
local Camera = require("./Camera")
local V3 = Vector3.new
local EndLane = {}
local WARM = Color3.fromRGB(255, 184, 108)
local function call(name, fn, ...)
	local m = script.Parent:FindFirstChild(name)
	local ok, r = pcall(function() return m and require(m) end)
	if ok and r and r[fn] then pcall(r[fn], ...) end
end
local function sound(id, at, vol, pitch) call("Audio", "play", id, at, { vol = vol, pitch = pitch }) end
-- pure: where the camera stands for maker i, and what it looks at. The sign can only be read from along the lane
local NEAR = { [2] = 5.6 } -- the roof of the well is in the way from further off
local function dir(i: number): number return if Plan.LIST[i].side < 0 or i == 12 then 1 else -1 end -- which way we look along the lane (+1: towards +x). The arch hides Thole's from the east
function EndLane.pose(i: number): (Vector3, Vector3)
	local m, d = Plan.LIST[i], dir(i)
	local far = NEAR[i] or 9.2
	return V3(m.x - far * d, 7.0, if m.side < 0 then (if NEAR[i] then -25.4 else -22.6) else -11.2), V3(m.x + 0.4 * d, 6.9, if m.side < 0 then -30.6 else -3.4)
end
EndLane.WALK = { V3(42, 7.6, -19), V3(-46, 7.6, -20.5), 21 } -- from, to, seconds: while the titles go by
EndLane.LAST = { V3(-55, 8, -20.5), V3(-58, 13, -20.5), V3(6, 6.5, -16) } -- the last look: from, to, at

function EndLane.open()
	local street = workspace:FindFirstChild("Street")
	if not street or not street:IsA("Model") then return nil end
	local folder = Instance.new("Folder")
	folder.Name = "EndLane"
	folder.Parent = workspace
	local v = { lit = 0 }
	local doors = {}
	for i in Plan.LIST do doors[i] = { panes = {}, lights = {}, glow = 0.03, at = Plan.at(i) } end
	local function whose(p: Vector3)
		local best, far = nil, 13
		for i, m in Plan.LIST do
			if (m.side < 0) == (p.Z < -17) then
				local d = math.abs(m.x - p.X)
				if d < far then best, far = i, d end
			end
		end
		return best and doors[best]
	end
	-- what shines behind and in front of each door, put out and remembered
	for _, d in street:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Window") then
			local q = whose(d.Position)
			if q then table.insert(q.panes, { p = d, was = d:GetAttribute("Glow") }) end
		elseif d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") and not d:GetAttribute("Post") then
			local q = whose(d.Parent.Position)
			if q and d.Enabled then table.insert(q.lights, d) end
		end
	end
	local air = workspace:FindFirstChild("LaneLight")
	for _, d in air and air:GetDescendants() or {} do
		if d:IsA("SpotLight") and d.Parent and d.Parent:IsA("BasePart") and d.Enabled then
			local q = whose(d.Parent.Position)
			if q then table.insert(q.lights, d) end
		end
	end
	for _, q in doors do for _, l in q.lights do l.Enabled = false end end
	local flags = ClientState.data.flags
	local makers = flags and flags.makers -- the lamps somebody lit on his way past (client/DayMakers) wait for their names tonight
	local mode, target, from = "walk", nil, os.clock()
	local pos, at = EndLane.WALK[1], EndLane.WALK[1] + V3(-12, -0.8, 0)
	local last = nil
	local function flame(i, quick)
		local q = doors[i]
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Material, p.Color = "EndLamp" .. i, Enum.PartType.Ball, Enum.Material.Neon, Color3.fromRGB(255, 190, 104)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size, p.CFrame = V3(0.05, 0.05, 0.05), q.at * CFrame.new(Plan.LAMP + V3(0, -0.02, 0))
		local h = Instance.new("Attachment") -- beside the board, on the side we look from
		h.Parent = p
		h.Position = p.CFrame:PointToObjectSpace(p.Position + V3(-1.3 * dir(i), -0.3, 0))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = WARM, 15, 0, false, h
		local b = Instance.new("BillboardGui")
		b.LightInfluence, b.MaxDistance, b.AlwaysOnTop, b.Size = 0, 260, false, UDim2.fromScale(1.4, 1.4)
		local g = Instance.new("ImageLabel")
		g.Image, g.BackgroundTransparency, g.Size, g.ImageColor3, g.ImageTransparency = "rbxasset://textures/particles/sparkles_main.dds", 1, UDim2.fromScale(1, 1), Color3.fromRGB(255, 190, 110), 1
		g.Parent = b
		b.Parent = p
		p.Parent = folder
		q.lamp, q.t = { part = p, light = l, halo = b, glow = g }, if quick then 9 else 0
	end
	local function step(dt)
		dt = math.min(dt, 0.1)
		if flags and ClientState.data.flags then
			if ClientState.data.flags.makers then makers = ClientState.data.flags.makers end
			pcall(function() ClientState.data.flags.makers = nil end)
		end
		local now = os.clock()
		for i, q in doors do
			if q.lamp then
				q.t += dt
				local k = math.clamp(q.t / 1.6, 0, 1)
				local catch = if q.t < 0.8 then 0.4 + 0.4 * math.sin(q.t * 23) * math.sin(q.t * 7) else 1 -- it spits, it goes nearly out, it takes
				local flare = 1 + 1.6 * math.exp(-math.max(0, q.t - 0.8) * 1.6) * (if q.t > 0.8 then 1 else 0)
				local f = 1 + 0.06 * math.sin(now * 7.3 + i * 2) + 0.05 * math.sin(now * 12.1 + i * 5)
				q.lamp.light.Brightness = 2.1 * k * catch * flare * f
				local s = (0.07 + 0.08 * k) * (0.9 + 0.1 * f)
				q.lamp.part.Size = V3(s, s, s)
				q.lamp.halo.Size = UDim2.fromScale(1.3 + 0.5 * flare, 1.3 + 0.5 * flare)
				q.lamp.glow.ImageTransparency = 1 - math.min(1, 0.6 * k * catch * flare)
				if q.t > 0.75 and not q.home then -- somebody is in
					q.home = true
					for _, l in q.lights do if l.Parent then l.Enabled = true end end
				end
				q.glow = math.clamp((q.t - 0.5) / 1.4, 0.03, 1)
			end
			if q.glow ~= q.shown or (q.again or 0) < now then -- said again now and then: client/ShopFront moves the same windows when the hour changes
				q.shown, q.again = q.glow, now + 0.5
				for _, w in q.panes do w.p:SetAttribute("Glow", q.glow) end
			end
		end
	end
	local function eye()
		local now = os.clock()
		local dt = math.clamp(now - (last or now), 0, 0.1)
		last = now
		local wantP, wantA, k
		if mode == "walk" then
			local a, b, secs = EndLane.WALK[1], EndLane.WALK[2], EndLane.WALK[3]
			local u = math.clamp((now - from) / secs, 0, 1)
			pos = a:Lerp(b, u * 0.7 + 0.3 * u * u * (3 - 2 * u))
			at = pos + V3(-12, -0.8 + 0.3 * math.sin(u * 9), 2.2 * math.sin(u * 7))
			return CFrame.lookAt(pos, at), 52
		elseif mode == "door" then
			wantP, wantA = EndLane.pose(target)
			wantP += V3(dir(target) * 0.5 * (now - from), 0, 0) -- never quite still
			k = 1 - math.exp(-2.6 * dt)
		else
			local u = math.clamp((now - from) / 16, 0, 1)
			u = u * (2 - u)
			pos, at = EndLane.LAST[1]:Lerp(EndLane.LAST[2], u), EndLane.LAST[3]
			return CFrame.lookAt(pos, at), 58
		end
		pos, at = pos:Lerp(wantP, k), at:Lerp(wantA, k * 1.15)
		return CFrame.lookAt(pos, at), 46
	end
	local beat = RunService.Heartbeat:Connect(function(dt)
		local ok, e = pcall(step, dt)
		if not ok and not v.warned then v.warned = true warn("[EndLane] " .. tostring(e)) end
	end)
	step(0)
	call("Atmosphere", "set", "LastDawn", 0)
	Camera.cutscene(eye, { hold = true, blend = 0, sway = 0.35 })
	-- the way to a door that is far off, or on the other side, is a cut; everything else is one movement
	function v.light(i, quick)
		if not doors[i] or doors[i].lamp then return end
		v.lit += 1
		flame(i, quick)
		if quick then return end
		sound("match_light", doors[i].at.Position, 0.8)
		local p, a = EndLane.pose(i)
		if mode ~= "door" and i ~= 1 or (p - pos).Magnitude > 60 then
			pos, at = p - V3(3 * dir(i), 0, 0), a
			if v.cut then v.cut() end
		end
		mode, target, from = "door", i, os.clock()
	end
	function v.morning(secs)
		if mode ~= "last" then
			mode, from = "last", os.clock()
			if v.cut then v.cut() end
		end
		call("Atmosphere", "set", "Ending", secs)
	end
	function v.close()
		if v.closed then return end
		v.closed = true
		beat:Disconnect()
		for _, q in doors do
			for _, l in q.lights do pcall(function() l.Enabled = true end) end
			for _, w in q.panes do pcall(function() w.p:SetAttribute("Glow", w.was) end) end
		end
		if ClientState.data.flags and makers and not ClientState.data.flags.makers then pcall(function() ClientState.data.flags.makers = makers end) end
		folder:Destroy()
		call("Atmosphere", "set", nil, 0)
		Camera.release(0)
	end
	v.doors = doors
	return v
end
return EndLane
