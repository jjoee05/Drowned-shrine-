--!nonstrict
-- Looking at the person at the counter: finds them, frames them, leans in to face, hands, coat, feet, lets the gaze wander, and knows what this player has really looked at. Owner: panels.
--   local r = Regard.new(ui, fn(zone) )   fn = this player has looked properly at zone for a while ("face"|"hands"|"coat"|"feet")
--   r:to(zone) · r:cycle(±1) · r:tapped(x, y) input position · r:pan(dx, dy) drag in pixels · r.zone · r.seen[zone] · r:dim(amount) extra closeness 0..1 · r:destroy()
--   Regard.VIEWS[zone] = eye and target in the person's own space (they look along -Z, feet at the origin), shared with tools/uishot/counter.mjs
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Regard = {}
Regard.__index = Regard
Regard.VIEWS = {
	whole = { eye = { 0, 6.3, -6.5 }, at = { 0, 3.15, 0 }, fov = 52 },
	face = { eye = { 0.25, 5.0, -3.7 }, at = { 0, 4.75, 0 }, fov = 33, bone = "Head" },
	hands = { eye = { -0.2, 5.0, -3.2 }, at = { 0, 2.75, -0.35 }, fov = 40 },
	coat = { eye = { -0.35, 5.0, -3.6 }, at = { 0, 3.45, 0 }, fov = 40 },
	feet = { eye = { 0.3, 5.5, -3.0 }, at = { 0, 0.5, -0.3 }, fov = 38 },
}
Regard.ORDER = { "whole", "face", "hands", "coat", "feet" }
Regard.NAMES = { whole = "All of them", face = "Their face", hands = "Their hands", coat = "Their coat", feet = "The floor by their feet" }
local DWELL = 1.3 -- seconds of honest looking before anything counts as noticed
local function vec(t) return Vector3.new(t[1], t[2], t[3]) end
local function spot() -- where customers stand: the marker of the map that is loaded
	local ok, r = pcall(function()
		for _, m in workspace:GetChildren() do
			local marks = m:FindFirstChild("Markers")
			local c = marks and marks:FindFirstChild("Customer")
			if c then return c.Position end
		end
		return nil
	end)
	return ok and r or nil
end
function Regard.find() -- the living Actor nearest the counter's spot
	local best, by
	pcall(function()
		local at = spot()
		if not at then return end
		for _, a in CollectionService:GetTagged("Actor") do
			local who = a:GetAttribute("Who")
			if a:IsDescendantOf(workspace) and who ~= "brack" and who ~= "pip" and who ~= "cat" and who ~= "tansy" then
				local d = (a.Position - at).Magnitude
				if d < 2.5 and (not by or d < by) then best, by = a, d end
			end
		end
	end)
	return best
end
function Regard.new(ui, noticed)
	local self = setmetatable({ ui = ui, noticed = noticed, zone = "whole", seen = {}, t = 0, yaw = 0, pitch = 0, close = 0, closeGoal = 0, look = 0 }, Regard)
	local Cam, Controls = ui.optional("Camera"), ui.optional("Controls")
	self.cam = Cam
	self.con = RunService.RenderStepped:Connect(function(dt)
		self.t += dt
		-- the gaze: a stick (or a drag) moves it a little way, letting go lets it drift home
		local ok, ax = pcall(function() return Controls and Controls.axis("Look") end)
		if ok and ax and ax.X then
			self.yaw = math.clamp(self.yaw - ax.X * dt * 0.42, -0.2, 0.2)
			self.pitch = math.clamp(self.pitch + ax.Y * dt * 0.34, -0.16, 0.16)
		end
		if self.zone ~= "whole" and not self.away then
			if math.abs(self.yaw) < 0.13 and math.abs(self.pitch) < 0.11 then self.look += dt end
			if self.look > DWELL and not self.seen[self.zone] then
				self.seen[self.zone] = true
				if self.noticed then self.noticed(self.zone) end
			end
		end
		if not self.actor or not self.actor.Parent then
			if self.t > (self.nextTry or 0) then
				self.nextTry = self.t + 0.3
				self.actor = Regard.find()
				if self.actor then self:frame() end
			end
		end
	end)
	return self
end
-- one camera shot for the whole visit; it follows the zone with some weight instead of being replaced at every step
function Regard:frame()
	local Cam = self.cam
	if not Cam or not Cam.cutscene or (self.shot and not self.shot.done) then return end
	local AR = self.ui.optional("ActorRenderer")
	local eye, at, fov
	local y, p = 0, 0
	self.shot = Cam.cutscene(function(_, dt)
		local a = self.actor
		if not a or not a.Parent then return self.last or Cam.cframe, fov end
		local v = Regard.VIEWS[self.zone]
		local cf = a.CFrame
		local e, t = cf:PointToWorldSpace(vec(v.eye)), cf:PointToWorldSpace(vec(v.at))
		if v.bone and AR and AR.rigOf then
			local rig = AR.rigOf(a)
			local ok, b = pcall(function() return rig and rig:boneCF(v.bone) end)
			if ok and b then t = (t + b.Position + Vector3.new(0, 0.35, 0)) / 2 end
		end
		self.close += (self.closeGoal - self.close) * (1 - math.exp(-dt * 1.6))
		e = e:Lerp(t, self.close * 0.22)
		local k = 1 - math.exp(-dt * 4.2)
		eye, at, fov = if eye then eye:Lerp(e, k) else e, if at then at:Lerp(t, k) else t, if fov then fov + (v.fov - fov) * k else v.fov
		y += (self.yaw - y) * (1 - math.exp(-dt * 9))
		p += (self.pitch - p) * (1 - math.exp(-dt * 9))
		self.last = CFrame.lookAt(eye, at) * CFrame.Angles(0, y, 0) * CFrame.Angles(p, 0, 0)
		return self.last, fov
	end, { hold = true, blend = 0.7, sway = 0.22 })
end
function Regard:to(zone)
	if zone == self.zone or not Regard.VIEWS[zone] then return end
	self.zone, self.yaw, self.pitch, self.look = zone, 0, 0, 0
	if self.onZone then self.onZone(zone) end
end
function Regard:cycle(d)
	local i = table.find(Regard.ORDER, self.zone) or 1
	self:to(Regard.ORDER[(i - 1 + d) % #Regard.ORDER + 1])
end
function Regard:pan(dx, dy)
	self.yaw = math.clamp(self.yaw + dx * 0.0011, -0.2, 0.2)
	self.pitch = math.clamp(self.pitch + dy * 0.0011, -0.16, 0.16)
end
-- a tap on the person: lean in to the nearest part; the same part again steps back
function Regard:tapped(x, y)
	local cam, a = workspace.CurrentCamera, self.actor
	if self.zone ~= "whole" then return self:to("whole") end
	if not cam or not a then return end
	local best, by
	for _, z in Regard.ORDER do
		if z ~= "whole" then
			local p = cam:WorldToScreenPoint(a.CFrame:PointToWorldSpace(vec(Regard.VIEWS[z].at)))
			local d = math.sqrt((p.X - x) ^ 2 + (p.Y - y) ^ 2)
			if d < cam.ViewportSize.Y * 0.2 and (not by or d < by) then best, by = z, d end
		end
	end
	if best then self:to(best) end
end
function Regard:reset() -- somebody new steps up
	self.seen, self.actor, self.zone, self.yaw, self.pitch, self.look, self.nextTry = {}, nil, "whole", 0, 0, 0, 0
	if self.onZone then self.onZone("whole") end
end
function Regard:destroy()
	self.con:Disconnect()
	if self.shot and not self.shot.done then self.shot.stop() end
end
return Regard
