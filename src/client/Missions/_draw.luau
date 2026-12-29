--!nonstrict
-- Light drawings in the world: spell bolts, ground warnings, glowing strokes. Everything is pooled or destroyed with its owner. Owner: missions.
-- Draw.ground(pos, up?, down?) → Vector3, normal         Draw.stroke(a, b, thick, color, o) → Part (a thin glowing bar between two points; o = {mat, trans, light})   Draw.setStroke(part, a, b, thick)
-- Draw.bolt(color, size, o) → {move(pos, dir), stop(at?), alive}      a spell in flight with its own light, trail and sparks
-- Draw.warn(shape, o) → {set(k 0..1), hit(), stop()}      ground warning that hugs the terrain; o = {at, r, dir, len, width, cos, color}   shape = ring | line | cone
-- Draw.folder    Draw.fade(part, time) then back to the pool     Draw.color("#hex" | Color3) → Color3
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local V3, CF = Vector3.new, CFrame.new
local Draw = {}
local folder = Instance.new("Folder")
folder.Name = "MissionDraw"
folder.Parent = workspace
Draw.folder = folder
function Draw.color(c) return if type(c) == "string" then Color3.fromHex(c) else c or Color3.fromHex("#ffc48a") end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.IgnoreWater = true
local function ignore()
	local l = { folder, workspace:FindFirstChild("ActorVisuals"), workspace:FindFirstChild("Actors"), workspace.CurrentCamera }
	for _, p in Players:GetPlayers() do if p.Character then table.insert(l, p.Character) end end
	return l
end
function Draw.ray(from, dir)
	rp.FilterDescendantsInstances = ignore()
	local at, d = from, dir
	for _ = 1, 4 do
		local h = workspace:Raycast(at, d, rp)
		if not h or h.Instance.CanCollide then return h end
		local left = d.Magnitude - h.Distance - 0.05
		if left <= 0 then return nil end
		at, d = h.Position + dir.Unit * 0.05, dir.Unit * left
	end
	return nil
end
function Draw.ground(pos, up, down)
	local h = Draw.ray(pos + V3(0, up or 5, 0), V3(0, -(down or 26) - (up or 5), 0))
	if h then return h.Position, h.Normal end
	return pos, Vector3.yAxis
end
local pool = {}
local FAR = CF(0, -900, 0)
local function bar()
	local p = table.remove(pool)
	if not p then
		p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Name = "Stroke"
		p.Parent = folder
	end
	p.Material = Enum.Material.Neon
	p.Transparency = 0
	p.Shape = Enum.PartType.Block
	return p
end
function Draw.free(p)
	if not p or not p.Parent then return end
	p.CFrame = FAR
	for _, c in p:GetChildren() do c:Destroy() end
	if #pool < 260 then table.insert(pool, p) else p:Destroy() end
end
function Draw.fade(p, time)
	TweenService:Create(p, TweenInfo.new(time, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
	task.delay(time + 0.05, Draw.free, p)
end
function Draw.setStroke(p, a, b, thick)
	local d = b - a
	local l = math.max(d.Magnitude, 0.05)
	p.Size = V3(thick, math.max(0.05, thick * 0.5), l)
	p.CFrame = if l > 0.06 then CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis) else CF(a)
end
function Draw.stroke(a, b, thick, color, o)
	o = o or {}
	local p = bar()
	p.Color = Draw.color(color)
	p.Transparency = o.trans or 0
	if o.mat then p.Material = Enum.Material[o.mat] end
	Draw.setStroke(p, a, b, thick)
	if o.light then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = p.Color, o.light, o.bright or 1
		l.Parent = p
	end
	return p
end
-- ── spells in flight ──
local bolts = {}
local function sparkle(parent, color, rate)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.45), color)
	e.LightEmission = 0.9
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.18, 0.5)
	e.Speed = NumberRange.new(0.5, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 2
	e.Rate = rate
	e.Parent = parent
	return e
end
function Draw.bolt(color, size, o)
	o = o or {}
	color = Draw.color(color)
	size = size or 1
	local b = table.remove(bolts)
	if not b then
		b = {}
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Shape = Enum.PartType.Ball
		p.Name = "Bolt"
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.LightEmission = 1
		t.LightInfluence = 0
		t.FaceCamera = true
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.55), NumberSequenceKeypoint.new(1, 0) })
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		t.Parent = p
		local l = Instance.new("PointLight")
		l.Shadows = false
		l.Parent = p
		b.p, b.t, b.l, b.a0, b.a1 = p, t, l, a0, a1
		b.e = sparkle(p, color, 40)
	end
	local p = b.p
	p.Size = V3(size, size, size) * 0.42
	p.Color = color:Lerp(Color3.new(1, 1, 1), 0.55)
	p.Transparency = 0
	b.a0.Position, b.a1.Position = V3(0, size * 0.34, 0), V3(0, -size * 0.34, 0)
	b.t.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.3), color)
	b.t.Lifetime = 0.16 + size * 0.1
	b.t.Enabled = false
	b.l.Color, b.l.Range, b.l.Brightness = color, 9 + size * 5, 1.6 + size
	b.e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.45), color)
	b.e.Rate = 24 + size * 26
	b.e.Enabled = true
	b.l.Enabled = true
	p.Parent = folder
	b.alive, b.fresh = true, true
	function b.move(pos, dir)
		p.CFrame = CFrame.lookAt(pos, pos + (dir or Vector3.zAxis))
		if b.fresh then
			b.fresh = false
			b.t:Clear()
			b.t.Enabled = true
		end
	end
	function b.stop()
		if not b.alive then return end
		b.alive = false
		p.Transparency = 1
		b.e.Enabled, b.l.Enabled = false, false
		task.delay(0.6, function()
			b.t.Enabled = false
			p.CFrame = FAR
			if #bolts < 24 then table.insert(bolts, b) else p:Destroy() end
		end)
	end
	return b
end
-- ── ground warnings ──
function Draw.warn(shape, o)
	local col = Draw.color(o.color or "#ff8a4a")
	local rim, fill, dead = {}, {}, false
	local base = Draw.ground(o.at)
	local cache = {}
	local function g(v) -- hug the floor, remembered per point because the floor does not move
		local k = math.round(v.X * 2) * 100003 + math.round(v.Z * 2)
		if not cache[k] then cache[k] = Draw.ground(V3(v.X, base.Y + 4, v.Z), 4, 16).Y + 0.12 end
		return V3(v.X, cache[k], v.Z)
	end
	local dir = o.dir and (o.dir * V3(1, 0, 1)).Magnitude > 0.01 and (o.dir * V3(1, 0, 1)).Unit or Vector3.zAxis
	local side = V3(-dir.Z, 0, dir.X)
	local outline, inner -- functions k → list of points
	if shape == "line" then
		local n = math.max(4, math.floor(o.len / 5))
		outline = function()
			local l = {}
			for i = 0, n do l[#l + 1] = o.at + dir * (o.len * i / n) + side * o.width / 2 end
			for i = n, 0, -1 do l[#l + 1] = o.at + dir * (o.len * i / n) - side * o.width / 2 end
			return l
		end
		inner = function(k) return { o.at + dir * o.len * k + side * o.width / 2, o.at + dir * (o.len * k + 1.2), o.at + dir * o.len * k - side * o.width / 2 }, true end
	else
		local half = if shape == "cone" then math.acos(o.cos or 0.6) else math.pi
		local n = if shape == "cone" then 10 else math.clamp(math.floor(o.r * 4), 14, 32)
		local function arc(r)
			local l = {}
			for i = 0, n do
				local a = -half + 2 * half * i / n
				l[#l + 1] = o.at + (dir * math.cos(a) + side * math.sin(a)) * r
			end
			return l
		end
		outline = function()
			local l = arc(o.r)
			if shape == "cone" then
				table.insert(l, 1, o.at)
				l[#l + 1] = o.at
			end
			return l
		end
		inner = function(k) return arc(math.max(0.3, o.r * k)), true end
	end
	local pts = outline()
	for i = 1, #pts - 1 do rim[i] = Draw.stroke(g(pts[i]), g(pts[i + 1]), 0.22, col, { trans = 0.35 }) end
	local h = {}
	function h.set(k)
		if dead then return end
		local l = inner(k)
		for i = 1, #l - 1 do
			if not fill[i] then fill[i] = Draw.stroke(l[i], l[i + 1], 0.34, col, {}) end
			Draw.setStroke(fill[i], g(l[i]), g(l[i + 1]), 0.2 + 0.25 * k)
			fill[i].Color = col:Lerp(Color3.new(1, 0.95, 0.8), k * k)
		end
		for _, p in rim do p.Transparency = 0.45 - 0.35 * k end
	end
	function h.stop(time)
		if dead then return end
		dead = true
		for _, p in rim do Draw.fade(p, time or 0.25) end
		for _, p in fill do Draw.fade(p, time or 0.25) end
	end
	function h.hit() -- it has landed: full for a blink, then gone
		if dead then return end
		h.set(1)
		h.stop(0.4)
	end
	h.set(0.02)
	return h
end
return Draw
