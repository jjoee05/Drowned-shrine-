--!nonstrict
-- THE LAST NIGHT'S WINDOWS. Owner: hands (panels). With client/DayEnding (day: the walk, the signs, their lamps). Every shop that was once a wandmaker's stands dark, window and all; when its
-- maker's name comes home somebody is in: the panes warm up, and the light behind them falls on the stones again. And the sky: the last hour before morning, then the sun.
--   EndLights.begin() → handle or nil · handle.on(i) · handle.morning(seconds) · handle.close()   everything as it was found
local RunService = game:GetService("RunService")
local Plan = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").DayMakers)
local EndLights = {}
local function mood(k, s) pcall(function() require("./Atmosphere").set(k, s) end) end
function EndLights.begin()
	local street = workspace:FindFirstChild("Street")
	if not street then return nil end
	local v, doors = {}, {}
	for i in Plan.LIST do doors[i] = { panes = {}, lights = {}, glow = 0.03 } end
	local function whose(p: Vector3)
		local best, far = nil, 13
		for i, m in Plan.LIST do
			local d = math.abs(m.x - p.X)
			if (m.side < 0) == (p.Z < -17) and d < far then best, far = i, d end
		end
		return best and doors[best]
	end
	local function light(d)
		local q = d.Enabled and d.Parent and d.Parent:IsA("BasePart") and not d:GetAttribute("Post") and whose(d.Parent.Position)
		if q then
			table.insert(q.lights, d)
			d.Enabled = false
		end
	end
	for _, d in street:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Window") then
			local q = whose(d.Position)
			if q then table.insert(q.panes, { p = d, was = d:GetAttribute("Glow") }) end
		elseif d:IsA("Light") then light(d) end
	end
	local air = workspace:FindFirstChild("LaneLight")
	for _, d in air and air:GetDescendants() or {} do if d:IsA("SpotLight") then light(d) end end
	local beat = RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for _, q in doors do
			if q.t then
				q.t += dt
				if q.t > 0.9 and not q.home then -- after the lamp has taken
					q.home = true
					for _, l in q.lights do if l.Parent then l.Enabled = true end end
				end
				q.glow = math.clamp((q.t - 0.7) / 1.4, 0.03, 1)
			end
			if q.glow ~= q.shown or (q.again or 0) < now then -- said again now and then: client/ShopFront moves the same windows when the hour changes
				q.shown, q.again = q.glow, now + 0.5
				for _, w in q.panes do w.p:SetAttribute("Glow", q.glow) end
			end
		end
	end)
	mood("LastDawn", 0)
	function v.on(i) if doors[i] and not doors[i].t then doors[i].t = 0 end end
	function v.morning(seconds)
		for i in doors do v.on(i) end
		mood("Ending", seconds)
	end
	function v.close()
		if v.closed then return end
		v.closed = true
		beat:Disconnect()
		for _, q in doors do
			for _, l in q.lights do pcall(function() l.Enabled = true end) end
			for _, w in q.panes do pcall(function() w.p:SetAttribute("Glow", w.was) end) end
		end
	end
	v.doors = doors
	return v
end
return EndLights
