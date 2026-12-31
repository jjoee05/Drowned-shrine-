--!nonstrict
-- Light drawings in the world: spell bolts, ground warnings, glowing strokes. Everything is pooled or destroyed with its owner. Owner: missions.
-- Draw.ground(pos, up?, down?) → Vector3, normal         Draw.stroke(a, b, thick, color, o) → Part (a thin glowing bar between two points; o = {mat, trans, light})   Draw.setStroke(part, a, b, thick)
-- Draw.bolt(color, size, o) → {move(pos, dir), stop(at?), alive}      a spell in flight with its own light, trail and sparks
-- Draw.arc(color, n) → {set(points, power), free()}      a rope of light between two wands      Draw.halo(parent, color, size)      a soft glow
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
-- a wisp of moving air: soft at both ends, never an edge.   Draw.wisp(color, width) → { set(a, b, bend, k 0..1), free() }
function Draw.wisp(color, width, emission)
	local holder = Instance.new("Part")
	holder.Name, holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = "Wisp", true, false, false, false, false
	holder.Transparency, holder.Size, holder.CFrame = 1, V3(0.1, 0.1, 0.1), CF()
	local a0, a1, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a0.Parent, a1.Parent = holder, holder
	beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a0, a1, true, 10
	beam.LightEmission, beam.LightInfluence, beam.Color = emission or 0.35, if emission then 0 else 0.4, ColorSequence.new(Draw.color(color))
	beam.Width0, beam.Width1, beam.Enabled = width, width * 0.4, false
	beam.Parent = holder
	holder.Parent = folder
	local shown = -1
	return {
		part = holder,
		set = function(a, b, bend, k)
			k = math.floor(math.clamp(k, 0, 1) * 12 + 0.5) / 12 -- twelve strengths: a new sequence only when it would show
			if k <= 0 then
				if shown ~= 0 then shown = 0 beam.Enabled = false end
				return
			end
			local d = b - a
			local len = math.max(d.Magnitude, 0.1)
			local x = d / len
			local up = if math.abs(x.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
			local z = x:Cross(up).Unit
			local y = z:Cross(x)
			a0.CFrame = CFrame.fromMatrix(a, (x + y * bend).Unit, (y - x * bend).Unit)
			a1.CFrame = CFrame.fromMatrix(b, (x - y * bend * 0.6).Unit, (y + x * bend * 0.6).Unit)
			beam.CurveSize0, beam.CurveSize1 = len / 3, len / 3
			if k ~= shown then
				shown = k
				beam.Enabled = true
				beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 1 - 0.34 * k), NumberSequenceKeypoint.new(0.7, 1 - 0.2 * k), NumberSequenceKeypoint.new(1, 1) })
			end
		end,
		free = function() holder:Destroy() end,
	}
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
-- a soft ball of light that always faces you: the glow round a spell. Nothing in Roblox glows softly by itself; this picture does
local ids: any = nil
local function glowImage(name) -- fx_glow a ball of light, fx_bar one drawn out long, fx_ring a ring; until the newer two are up, the ball stands in
	if ids == nil then
		local ok, list = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").gen.AssetIds).images end)
		ids = if ok and type(list) == "table" then list else false
	end
	local id = ids and (ids[name or "fx_glow"] or ids.fx_glow)
	return if id then "rbxassetid://" .. string.format("%.0f", id) else false
end
-- light lying on the ground, flat, whatever the camera does: a picture on the top of an unseen plate. (A ribbon that turns to the eye sinks half of itself into the floor.)
--   Draw.flat(name, color, dark?) → { set(cf, wide, deep, k 0..1), free(time?) }      cf: middle, X = wide, Z = deep, Y out of the ground
function Draw.flat(name, color, dark)
	color = Draw.color(color)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = "Flat", true, false, false, false, false, 1
	p.Size, p.CFrame = V3(1, 0.05, 1), FAR
	local g, im = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
	g.Name, g.Face, g.LightInfluence, g.MaxDistance = name, Enum.NormalId.Top, 0, 400
	g.SizingMode, g.CanvasSize, g.Brightness = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(256, 256), if dark then 1 else 2.2
	im.BackgroundTransparency, im.Size, im.ImageColor3, im.ImageTransparency = 1, UDim2.fromScale(1, 1), color, 1
	local image = glowImage(name)
	if image then im.Image = image end
	im.Parent = g
	g.Parent = p
	p.Parent = folder
	local shown, gone = -1, false
	return { part = p, label = im, set = function(cf, wide, deep, k)
		if gone then return end
		if k <= 0.01 then
			if shown ~= 0 then shown = 0 g.Enabled = false end
			return
		end
		if shown <= 0 then g.Enabled = true end
		shown = k
		p.Size, p.CFrame = V3(math.max(wide, 0.05), 0.05, math.max(deep, 0.05)), cf
		im.ImageTransparency = 1 - math.min(k, 1)
	end, free = function(time)
		if gone then return end
		if time then TweenService:Create(im, TweenInfo.new(time), { ImageTransparency = 1 }):Play() end
		gone = true
		if time then task.delay(time + 0.05, function() p:Destroy() end) else p:Destroy() end
	end }
end
-- the same along a line on the ground.   Draw.streak(a, b, color, width, dark?) → { set(k), move(a, b), free(time?) }
function Draw.streak(a, b, color, width, dark)
	local h = Draw.flat("fx_bar", color, dark)
	local k = 0
	local function lay()
		local d = b - a
		local l = d.Magnitude
		if l < 0.05 then return end
		local x = d / l
		local z = x:Cross(if math.abs(x.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis).Unit
		h.set(CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z), l * 1.28, width, k) -- past both ends, where the picture has faded
	end
	return { part = h.part, set = function(v) k = v lay() end, move = function(p, q) a, b = p, q lay() end, free = h.free }
end
-- heat coming up out of the ground along a line: one soft glow drawn out long, no edge anywhere.   Draw.seam(a, b, color, width) → { set(k 0..1), free(time?) }
--   dark = true: a soft shadow instead of a glow.   .move(a, b) carries it
function Draw.seam(a, b, color, width, dark)
	color = Draw.color(color)
	local h = Instance.new("Part")
	h.Name, h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow = "Seam", true, false, false, false, false
	h.Transparency, h.Size, h.CFrame = 1, V3(0.1, 0.1, 0.1), CF((a + b) / 2)
	local a0, a1, beam = Instance.new("Attachment"), Instance.new("Attachment"), nil
	a0.Position, a1.Position = a - h.Position, b - h.Position
	a0.Parent, a1.Parent = h, h
	local image = glowImage("fx_bar")
	if image then
		beam = Instance.new("Beam")
		beam.Name, beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = "fx_bar", image, Enum.TextureMode.Stretch, 1, 0
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a0, a1, true, 1
		beam.LightEmission, beam.LightInfluence, beam.Color = if dark then 0 else 1, 0, ColorSequence.new(color)
		beam.Width0, beam.Width1, beam.Enabled = width, width, false
		beam.Parent = h
	end
	h.Parent = folder
	local shown, gone = 0, false
	local function set(k)
		k = math.floor(math.clamp(k, 0, 1) * 14 + 0.5) / 14
		if gone or not beam or k == shown then return end
		shown = k
		beam.Enabled = k > 0
		beam.Transparency = NumberSequence.new(1 - 0.75 * k)
	end
	return { part = h, set = set, move = function(p, q)
		a0.Position, a1.Position = p - h.Position, q - h.Position
	end, free = function(time)
		local k0, n = shown, 6
		for i = 1, if time then n else 0 do task.delay(time * i / n, function() if not gone then set(k0 * (1 - i / n)) end end) end
		task.delay(time or 0, function() gone = true h:Destroy() end)
	end }
end
-- light running round in water: a ring with no line in it, uneven, brighter here than there.   Draw.ring(color) → { set(at, radius, k 0..1), free() }
function Draw.ring(color)
	local h, seed = Draw.flat("fx_ring", color), math.random() * 6.28
	return { part = h.part, set = function(at, r, k)
		local t = os.clock()
		h.set(CF(at) * CFrame.Angles(0, seed + t * 0.35, 0), r * 2.5, r * 2.5, k * (0.9 + 0.1 * math.sin(t * 6 + seed))) -- (the bright line stands at .8 of the picture)
	end, free = h.free }
end
function Draw.halo(parent, color, size, trans)
	if not glowImage() then return nil end
	local g = Instance.new("BillboardGui")
	g.Name, g.LightInfluence, g.MaxDistance, g.Size = "fx_glow", 0, 260, UDim2.fromScale(size, size)
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency, im.Size, im.Image = 1, UDim2.fromScale(1, 1), glowImage()
	im.ImageColor3, im.ImageTransparency = color, trans or 0.35
	im.Parent = g
	g.Parent = parent
	return g, im
end
-- a rope of light from hand to hand, not a drawn line: one hot thread, a thin veil, and soft balls of glow strung along it so close that they run together (a wide ribbon has an edge, and an edge is a drawing); the joints are curves; where it was a moment ago it still hangs, going out.
--   Draw.arc(color, n) → { set(points: n + 1 of them, power), free() }
function Draw.arc(color, n)
	color = Draw.color(color)
	local FINE = 2 -- lengths of light to each joint of the path: short enough that a bend is a bend
	local count = n * FINE
	local holder = Instance.new("Part")
	holder.Name, holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = "Arc", true, false, false, false, false
	holder.Transparency, holder.Size, holder.CFrame = 1, V3(0.1, 0.1, 0.1), CF()
	local light = Instance.new("PointLight") -- it lights the trees and both faces
	light.Color, light.Range, light.Brightness, light.Shadows = color, 22, 2.4, false
	local la = Instance.new("Attachment")
	la.Parent = holder
	light.Parent = la
	-- three lights one inside another, all soft: a hair of white heat, its own colour round that, and the air
	local image = glowImage("fx_bar")
	local LAYERS = { { 0.3, 0.92, 0.05 }, { 1, 0.12, 0.3 }, { 2.6, 0, 0.72 } } -- width, how far to white, transparency
	local function rope(from, to)
		local l = {}
		for i = 1, if image then count else 0 do
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Parent, a1.Parent = holder, holder
			local q = { a0, a1, {} }
			for v = from, to do
				local b = Instance.new("Beam")
				b.Name, b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = "fx_bar", image, Enum.TextureMode.Stretch, 1, 0
				b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 1
				b.LightEmission, b.LightInfluence = 1, 0
				b.Color, b.Transparency = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), LAYERS[v][2])), NumberSequence.new(LAYERS[v][3])
				b.Width0, b.Width1 = LAYERS[v][1], LAYERS[v][1]
				b.Parent = holder
				q[3][v] = b
			end
			l[i] = q
		end
		return l
	end
	local live, ghost = rope(1, 3), rope(2, 2)
	for _, q in ghost do q[3][2].Enabled = false end
	local function at(P, x) -- a smooth line through all the joints
		local k = math.clamp(math.floor(x), 0, n - 1)
		local f = x - k
		local p0, p1, p2, p3 = P[math.max(1, k)], P[k + 1], P[k + 2], P[math.min(n + 1, k + 3)]
		return (p1 * 2 + (p2 - p0) * f + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * f * f + (p1 * 3 - p0 - p2 * 3 + p3) * f * f * f) * 0.5
	end
	local function lay(l, P)
		local a = P[1]
		for i, q in l do
			local b = at(P, i / FINE)
			local past = (b - a) * 0.2
			q[1].Position, q[2].Position = a - (if i == 1 then V3() else past) - holder.Position, b + past - holder.Position
			a = b
		end
	end
	local last, ghostT, put, turn = nil, 0, false, 0
	holder.Parent = folder
	return {
		set = function(P, power)
			power = power or 1
			local now = os.clock()
			if not put then put = true holder.CFrame = CF(P[n // 2 + 1]) end -- stays where it began: only the ends of the lengths move
			la.Position = P[n // 2 + 1] - holder.Position
			lay(live, P)
			turn = (turn + 1) % 3
			if turn == 1 then -- thickness flickers at twenty a second, not sixty: nobody sees more, and it is most of the work
				local long = 0 -- where it is all bunched up a wide glow would stick out sideways
				for i = 1, n do long += (P[i + 1] - P[i]).Magnitude / count end
				for i, q in live do
					local near = math.min(1, 0.22 + 0.13 * i) -- a thread where it leaves the wand: your own is right before your eyes
					for v, b in q[3] do
						local w = math.min(LAYERS[v][1], long * 1.1) * near * (0.65 + 0.5 * power) * (1 + 0.4 * math.noise(now * 15, i * 0.6, v * 3))
						b.Width0, b.Width1 = w, w
					end
				end
				light.Brightness = (2 + 1.2 * power) * (1 + 0.3 * math.noise(now * 13, 5))
			end
			if now - ghostT > 0.13 then -- where it was a moment ago it still hangs, going out
				if last then
					lay(ghost, last)
					for _, q in ghost do q[3][2].Enabled, q[3][2].Transparency = true, NumberSequence.new(0.72) end
				end
				last, ghostT = table.clone(P), now
			end
		end,
		free = function() holder:Destroy() end,
	}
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
		local image = glowImage("fx_bar")
		if image then t.Texture, t.TextureMode = image, Enum.TextureMode.Stretch end -- a tail of light, soft at both sides
		t.Parent = p
		local l = Instance.new("PointLight")
		l.Shadows = false
		l.Parent = p
		b.p, b.t, b.l, b.a0, b.a1 = p, t, l, a0, a1
		b.e = sparkle(p, color, 40)
		b.g, b.im = Draw.halo(p, color, 3)
	end
	local p = b.p
	p.Size = V3(size, size, size) * 0.3 -- small and hot; what you see is the light round it
	p.Color = color:Lerp(Color3.new(1, 1, 1), 0.7)
	if b.g then b.g.Size, b.g.Enabled, b.im.ImageColor3 = UDim2.fromScale(2.2 + size * 2.4, 2.2 + size * 2.4), true, color end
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
		if b.g then b.g.Enabled = false end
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
		if not cache[k] then cache[k] = Draw.ground(V3(v.X, base.Y + 4, v.Z), 4, 16).Y + 0.32 end -- (over the leaves, not under them)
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
	local h, bits = {}, {}
	local lamp = Instance.new("Part") -- the heat of it lights whatever stands there: that is what an eye catches first
	lamp.Name, lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch, lamp.CastShadow, lamp.Transparency = "Warn", true, false, false, false, false, 1
	lamp.Size = V3(0.1, 0.1, 0.1)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Shadows, glow.Brightness = col, false, 0
	glow.Parent = lamp
	if shape == "line" or shape == "cone" then
		local pts = outline()
		local far = if shape == "line" then o.at + dir * o.len / 2 else o.at + dir * o.r * 0.6
		glow.Range = math.min(40, (if shape == "line" then o.len * 0.6 else o.r) + 4)
		lamp.CFrame = CF(g(far) + V3(0, 1.6, 0))
		local function run(a, b, w)
			local q = Draw.streak(g(a), g(b), col, w * 1.5)
			table.insert(bits, q)
			return q
		end
		if shape == "line" then
			local s1, s2 = side * o.width / 2, -side * o.width / 2
			h.rim = {}
			local n = math.max(1, math.floor(o.len / 5 + 0.5)) -- in lengths, each lying as the ground lies there
			for i = 1, n do
				local e0, e1 = dir * o.len * (i - 1) / n, dir * o.len * i / n
				h.rim[i], h.rim[i + n] = run(o.at + s1 + e0, o.at + s1 + e1, 1.7), run(o.at + s2 + e0, o.at + s2 + e1, 1.7)
			end
			h.front = { run(o.at + s1, o.at + s2, 2.2) }
		else
			local n = #pts
			h.rim = { run(o.at, pts[2], 1.4), run(o.at, pts[n - 1], 1.4) }
			h.front = {}
			for i = 1, 4 do h.front[i] = run(o.at, o.at + dir, 1.8) end
		end
	else
		glow.Range = math.min(40, o.r * 2.2 + 4)
		lamp.CFrame = CF(g(o.at) + V3(0, 1.6, 0))
		h.ring, h.fill = Draw.ring(col), Draw.ring(col)
		table.insert(bits, h.ring)
		table.insert(bits, h.fill)
	end
	lamp.Parent = folder
	function h.set(k)
		if dead then return end
		local beat = 0.85 + 0.15 * math.sin(os.clock() * (9 + 16 * k))
		glow.Brightness = (1.4 + 5.5 * k * k) * beat
		if h.ring then
			local at = g(o.at) + V3(0, 0.1, 0)
			h.ring.set(at, o.r, 1)
			h.fill.set(at, math.max(0.4, o.r * k), 0.6 + 0.4 * k)
			return
		end
		for _, q in h.rim do q.set(0.75 + 0.25 * k) end
		local l = inner(k)
		if shape == "line" then h.front[1].move(g(l[1]), g(l[#l]))
		else
			for i, q in h.front do -- each reaches past its neighbour, so that the front is one soft bow
				local a, b = math.max(1, math.floor((i - 1.4) / 4 * (#l - 1)) + 1), math.min(#l, math.ceil((i + 0.4) / 4 * (#l - 1)) + 1)
				q.move(g(l[a]), g(l[b]))
			end
		end
		for _, q in h.front do q.set(0.6 + 0.4 * k) end
	end
	function h.stop(time)
		if dead then return end
		dead = true
		for _, q in bits do q.free(time or 0.25) end
		TweenService:Create(glow, TweenInfo.new(time or 0.25), { Brightness = 0 }):Play()
		task.delay((time or 0.25) + 0.05, function() lamp:Destroy() end)
	end
	function h.hit() -- it has landed: full for a blink, then gone
		if dead then return end
		h.set(1)
		glow.Brightness = 11
		h.stop(0.4)
	end
	h.set(0.02)
	return h
end
return Draw
