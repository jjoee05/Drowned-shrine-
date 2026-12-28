--!nonstrict
-- The machinery under FX: pooled particle layers, solid little bits, light pops, beam rings, bolts, comets and shields. Owner: props.
-- Nothing here knows what an effect looks like (see Recipes.luau). Everything is pooled; nothing is created per frame. quality 1 (phone) … 3 (Series X).
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Curves = require("./Curves")
local V3, CF, NS, KP, CS, CK = Vector3.new, CFrame.new, NumberSequence.new, NumberSequenceKeypoint.new, ColorSequence.new, ColorSequenceKeypoint.new
local WHITE = Color3.new(1, 1, 1)
local Engine = { quality = 3 }
local AMOUNT = { 0.4, 0.7, 1 } -- how many particles of what a recipe asks for
local ALIVE = { 260, 480, 800 } -- particles alive over all effects
local BITS = { 40, 80, 130 }
local folder, root
local active = {} -- things updated every frame: {update = fn(dt, t) → done, t}
local PARK = CF(0, 9000, 0)

-- ---------------------------------------------------------------- helpers
local hexes = {}
function Engine.color(c, default)
	if typeof(c) == "Color3" then return c end
	if type(c) ~= "string" then c = default end
	if typeof(c) == "Color3" or c == nil then return c end
	if not hexes[c] then
		local ok, v = pcall(Color3.fromHex, c)
		hexes[c] = ok and v or WHITE
	end
	return hexes[c]
end
local function seq(list) -- {{t, v, jitter?}, …} or {a, b} or a number
	if type(list) == "number" then return NS(list) end
	if type(list[1]) == "number" then return NS(list[1], list[2]) end
	local k = {}
	for i, p in list do k[i] = KP(p[1], p[2], p[3] or 0) end
	return NS(k)
end
local function scaled(s, k)
	local o = {}
	for i, p in s.Keypoints do o[i] = KP(p.Time, math.min(p.Value * k, 60), p.Envelope * k) end
	return NS(o)
end
-- how a tinted layer colours itself: hot = white heart cooling through the colour; deep = colour into its shadow; flat = just the colour
local tints = {}
local function tintSeq(kind, c)
	local key = kind .. c:ToHex()
	if not tints[key] then
		if kind == "hot" then
			tints[key] = CS({ CK(0, c:Lerp(WHITE, 0.75)), CK(0.25, c:Lerp(WHITE, 0.2)), CK(1, c) })
		elseif kind == "deep" then
			tints[key] = CS(c, Color3.new(c.R * 0.35, c.G * 0.35, c.B * 0.4))
		else
			tints[key] = CS(c)
		end
	end
	return tints[key]
end
local function run(update) table.insert(active, { update = update, t = 0 }) end
function Engine.after(t, fn)
	task.delay(t, function()
		local ok, err = pcall(fn)
		if not ok then warn("[FX] " .. tostring(err)) end
	end)
end
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false
function Engine.floor(pos, depth) -- height of the ground under a point, or nil
	local char = game:GetService("Players").LocalPlayer.Character
	rayParams.FilterDescendantsInstances = char and { folder, char } or { folder }
	local hit = workspace:Raycast(pos + V3(0, 0.5, 0), V3(0, -(depth or 14), 0), rayParams)
	return hit and hit.Position.Y
end
function Engine.distance(pos)
	local cam = workspace.CurrentCamera
	return cam and (cam.CFrame.Position - pos).Magnitude or 0
end
-- where something is now: CFrame | Vector3 | BasePart | Attachment | function
function Engine.where(w)
	local ty = typeof(w)
	if ty == "CFrame" then return w end
	if ty == "Vector3" then return CF(w) end
	if ty == "function" then return Engine.where(w()) end
	if ty == "Instance" and w:IsDescendantOf(game) then
		if w:IsA("Attachment") then return w.WorldCFrame end
		if w:IsA("PVInstance") then return w:GetPivot() end
	end
	return nil
end

-- ---------------------------------------------------------------- particle layers
-- spec = {tex, life={a,b}, size=seq, trans=seq, speed={a,b}, spread=deg|{x,y}, acc=Vector3|number (y), drag, spin={a,b}, tint="hot"|"deep"|"flat", col="#hex"|{"#a","#b"},
--         glow=LightEmission, lit=LightInfluence, bright, squash=seq, orient=ParticleOrientation name, z=ZOffset, inherit}   Particles leave along the UP axis of the cframe given.
local pools, living, total = {}, {}, 0
local function build(spec)
	local att = Instance.new("Attachment")
	att.Name = "Layer"
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = spec.tex
	e.Lifetime = NumberRange.new(spec.life[1], spec.life[2])
	e.Size = seq(spec.size)
	e.Transparency = seq(spec.trans or { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } })
	e.Speed = NumberRange.new(spec.speed[1], spec.speed[2])
	local s = spec.spread or 180
	e.SpreadAngle = type(s) == "number" and Vector2.new(s, s) or Vector2.new(s[1], s[2])
	e.Acceleration = type(spec.acc) == "number" and V3(0, spec.acc, 0) or spec.acc or Vector3.zero
	e.Drag = spec.drag or 0
	e.Rotation = NumberRange.new(spec.still and 0 or -180, spec.still and 0 or 180)
	e.RotSpeed = spec.spin and NumberRange.new(spec.spin[1], spec.spin[2]) or NumberRange.new(0)
	e.LightEmission = spec.glow or 0
	e.LightInfluence = spec.lit or 0
	e.Brightness = spec.bright or 1
	e.ZOffset = spec.z or 0
	if spec.wind then e.WindAffectsDrag = true end -- workspace.GlobalWind, set by Atmosphere: smoke, snow and embers lean together
	if spec.down then e.EmissionDirection = Enum.NormalId.Bottom end
	if spec.squash then e.Squash = seq(spec.squash) end
	if spec.orient then e.Orientation = Enum.ParticleOrientation[spec.orient] end
	local c = spec.col or "#ffffff"
	e.Color = type(c) == "table" and CS(Engine.color(c[1]), Engine.color(c[2])) or CS(Engine.color(c))
	spec.base = spec.base or { size = e.Size, color = e.Color, speed = e.Speed, acc = e.Acceleration, sized = {} }
	att.Parent = root
	e.Parent = att
	return { att = att, e = e, spec = spec, fresh = true }
end
local function take(spec)
	local pool = pools[spec]
	if not pool then
		pool = {}
		pools[spec] = pool
	end
	return table.remove(pool) or build(spec)
end
local function give(l) table.insert(pools[l.spec], l) end
local function dress(l, o)
	local b, e = l.spec.base, l.e
	local c = o.color
	e.Color = c and l.spec.tint and tintSeq(l.spec.tint, c) or b.color
	local k = math.round((o.scale or 1) * 10) / 10
	if l.k ~= k then
		l.k = k
		if k == 1 then e.Size = b.size
		else
			b.sized[k] = b.sized[k] or scaled(b.size, k)
			e.Size = b.sized[k]
		end
		local v = math.sqrt(k)
		e.Speed = NumberRange.new(b.speed.Min * v, b.speed.Max * v)
	end
end
local function room(n) -- how much of a request fits in the budget
	local free = ALIVE[Engine.quality] - total
	return math.min(n * AMOUNT[Engine.quality] * math.clamp(free / (ALIVE[Engine.quality] * 0.4), 0.15, 1), math.max(free, 1))
end
-- one puff of n. o = {color, scale}
function Engine.burst(spec, cf, n, o)
	o = o or {}
	local many = room(n)
	many = math.floor(many) + (math.random() < many % 1 and 1 or 0)
	if n >= 1 and many < 1 then many = 1 end
	local l = take(spec)
	dress(l, o)
	l.att.WorldCFrame = cf
	local life = spec.life[2]
	total += many
	table.insert(living, { os.clock() + life, many })
	if l.fresh then -- an emitter made this very frame swallows its first Emit
		l.fresh = false
		task.delay(0, function() l.e:Emit(many) end)
	else
		l.e:Emit(many)
	end
	task.delay(life + 0.15, give, l)
end
-- keeps coming until handle.stop(). where may move. o = {color, scale, turn = CFrame applied after where}
function Engine.stream(spec, where, rate, o)
	o = o or {}
	local l = take(spec)
	l.fresh = false
	dress(l, o)
	local on, turn = true, o.turn or CFrame.identity
	local cf = Engine.where(where)
	if cf then l.att.WorldCFrame = cf * turn end
	l.e.Rate = rate * AMOUNT[Engine.quality]
	l.e.Enabled = true
	local h = {}
	function h.stop()
		if not on then return end
		on = false
		l.e.Enabled = false
		task.delay(spec.life[2] + 0.15, give, l)
	end
	function h.move(w) where = w end
	function h.rate(k) l.e.Rate = rate * k * AMOUNT[Engine.quality] end
	function h.color(c) dress(l, { color = c, scale = l.k }) end
	run(function()
		if not on then return true end
		local at = Engine.where(where)
		if not at then
			h.stop()
			return true
		end
		l.att.WorldCFrame = at * turn
		return false
	end)
	return h
end

-- the same, born all through a box instead of at a point: snow, mist, rain. o = {size = Vector3, lift = studs above where, color, scale}
function Engine.field(spec, where, rate, o)
	local l = build(spec)
	dress(l, o)
	local p = Instance.new("Part")
	p.Name = "Field"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Size = o.size or V3(60, 2, 60)
	l.e.Parent = p
	l.att:Destroy()
	l.e.Shape = Enum.ParticleEmitterShape.Box
	l.e.Rate = rate * AMOUNT[Engine.quality]
	l.e.Enabled = true
	p.Parent = folder
	local on = true
	local h = {}
	function h.stop()
		if not on then return end
		on = false
		l.e.Enabled = false
		task.delay(spec.life[2] + 0.2, function() p:Destroy() end)
	end
	function h.rate(k) l.e.Rate = rate * k * AMOUNT[Engine.quality] end
	run(function()
		if not on then return true end
		local at = Engine.where(where)
		if not at then
			h.stop()
			return true
		end
		p.CFrame = CF(at.Position + V3(0, o.lift or 0, 0))
		return false
	end)
	return h
end

-- ---------------------------------------------------------------- solid bits: chips, coins, leaves, feathers, shards. Thrown, tumble, bounce, settle, fade.
-- kind → {size, mat, col(s), shape, grav, drag, bounce, flutter, life, glow}
local bitPools, bits, bitParts, bitCFs = {}, {}, {}, {}
local function newBit(name, k)
	local p
	local meshes = k.mesh and RS:FindFirstChild("Meshes")
	local tpl = meshes and meshes:FindFirstChild(k.mesh)
	if tpl then
		p = tpl:Clone()
		p.TextureID = ""
		for _, t in p:GetTags() do p:RemoveTag(t) end
	else
		p = Instance.new(k.shape == "Wedge" and "WedgePart" or "Part")
		if k.shape == "Ball" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		elseif k.shape == "Disc" then
			Instance.new("CylinderMesh").Parent = p
		end
	end
	p.Name = "Bit_" .. name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material[k.mat or "SmoothPlastic"]
	p.CFrame = PARK
	p.Parent = folder
	return p
end
-- o = {n, dir (Vector3), speed={a,b}, spread 0..1, color, scale, floor, delay, to (Vector3: fly there instead of falling)}
function Engine.bits(name, k, pos, o)
	local n = math.max(1, math.round((o.n or 6) * AMOUNT[Engine.quality]))
	local free = BITS[Engine.quality] - #bits
	n = math.min(n, free)
	if n < 1 then return end
	local pool = bitPools[name]
	if not pool then
		pool = {}
		bitPools[name] = pool
	end
	local dir = o.dir or Vector3.yAxis
	local floor = if o.floor == nil then Engine.floor(pos, 18) else o.floor
	for _ = 1, n do
		local p = table.remove(pool) or newBit(name, k)
		local sc = (o.scale or 1) * (0.7 + math.random() * 0.6)
		p.Size = V3(k.size[1], k.size[2], k.size[3]) * sc
		local cols = k.col
		p.Color = Engine.color(o.color) or Engine.color(cols[math.random(#cols)])
		p.Transparency = k.trans or 0
		local r = Random.new():NextUnitVector() * (o.spread or 0.6)
		local v = dir + r
		local sp = o.speed or { 8, 14 }
		local vel = (v.Magnitude > 0.01 and v.Unit or dir) * (sp[1] + math.random() * (sp[2] - sp[1]))
		local life = k.life[1] + math.random() * (k.life[2] - k.life[1])
		table.insert(bits, { p = p, k = k, pool = pool, x = pos + r * 0.12, v = vel, t = -math.random() * (o.stagger or 0), life = life, rot = CFrame.fromEulerAngles(math.random() * 6, math.random() * 6, math.random() * 6), spin = Random.new():NextUnitVector() * (k.spin or 9) * (0.5 + math.random()), floor = floor and floor + (k.rest or p.Size.Y * 0.5), seed = math.random() * 50, to = o.to, home = pos })
	end
end
local function stepBits(dt)
	table.clear(bitParts)
	table.clear(bitCFs)
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		local k, p = b.k, b.p
		if b.t >= b.life then
			p.CFrame = PARK
			table.insert(b.pool, p)
			bits[i] = bits[#bits]
			bits[#bits] = nil
			continue
		end
		if b.t < 0 then
			table.insert(bitParts, p)
			table.insert(bitCFs, PARK)
			continue
		end
		if b.to and b.t > 0.28 then -- coins that go home: a lazy curve, then a rush
			local q = Curves.inCubic((b.t - 0.28) / math.max(b.life - 0.28, 0.1))
			b.from = b.from or b.x
			b.x = b.from:Lerp(b.to, q) + V3(0, math.sin(q * math.pi) * 1.2, 0)
			b.rot *= CFrame.fromAxisAngle(b.spin.Unit, dt * 10)
		elseif not b.still then
			local v = b.v
			local dr = math.exp(-(k.drag or 0.4) * dt)
			local vx, vz = v.X * dr, v.Z * dr
			local vy = v.Y
			if k.flutter then
				vy = math.max(vy * dr, -k.flutter)
				vx += Curves.wander(b.t * 1.6, b.seed) * dt * 9
				vz += Curves.wander(b.t * 1.6, b.seed + 7) * dt * 9
			end
			local y, ny, landed = Curves.fall(b.x.Y, vy, k.grav or 40, b.floor, k.bounce or 0.3, dt)
			if y == b.floor and not landed then
				b.spin *= 0.6
				vx *= 0.6
				vz *= 0.6
			end
			b.v = V3(vx, ny, vz)
			b.x = V3(b.x.X + vx * dt, y, b.x.Z + vz * dt)
			if landed then
				b.still = true
				local _, yaw = b.rot:ToEulerAnglesYXZ()
				b.lie = CFrame.fromEulerAnglesYXZ(0, yaw, 0)
				b.landT = b.t
			else
				b.rot = CFrame.fromAxisAngle(b.spin.Unit, b.spin.Magnitude * dt * (k.flutter and 0.35 or 1)) * b.rot
			end
		elseif b.landT and b.t - b.landT < 0.25 then
			b.rot = b.rot:Lerp(b.lie, math.min(1, dt * 16))
		end
		local left = b.life - b.t
		if left < 0.5 then p.Transparency = math.max(k.trans or 0, 1 - left / 0.5) end
		table.insert(bitParts, p)
		table.insert(bitCFs, CF(b.x) * b.rot)
	end
	if #bitParts > 0 then workspace:BulkMoveTo(bitParts, bitCFs, Enum.BulkMoveMode.FireCFrameChanged) end
end

-- ---------------------------------------------------------------- light pops
local lights = {}
-- o = {color, bright, range, dur, rise (s before the pop reaches its top), follow}
function Engine.light(cf, o)
	local l = table.remove(lights)
	if not l then
		if Engine.lightCount and Engine.lightCount >= 3 + Engine.quality * 2 then return end
		Engine.lightCount = (Engine.lightCount or 0) + 1
		local att = Instance.new("Attachment")
		local p = Instance.new("PointLight")
		p.Shadows = false
		att.Parent = root
		p.Parent = att
		l = { att = att, p = p }
	end
	l.att.WorldCFrame = cf
	l.p.Color = o.color
	l.p.Range = o.range or 16
	l.p.Brightness = 0
	l.p.Enabled = true
	local t, rise, dur = 0, o.rise or 0, o.dur or 0.4
	local stopped = false
	run(function(dt)
		t += dt
		local k
		if o.hold and not stopped then
			k = math.min(1, t / 0.15) * Curves.flicker(t, dur)
			if o.follow then
				local at = Engine.where(o.follow)
				if at then l.att.WorldCFrame = at else stopped, t = true, 0 end
			end
		else
			k = t < rise and Curves.inCubic(t / rise) * 0.6 or Curves.pop(t - rise, dur)
		end
		l.p.Brightness = (o.bright or 3) * k
		if (stopped or not o.hold) and t >= rise + dur then
			l.p.Enabled = false
			table.insert(lights, l)
			return true
		end
		return false
	end)
	return { stop = function()
		if not stopped then stopped, t, rise = true, 0, 0 end
	end, color = function(c) l.p.Color = c end }
end

-- ---------------------------------------------------------------- rings: two bent beams make a circle in the XZ plane of the cframe
local rings = {}
-- o = {r0, r1, dur, width, width1, color, trans, ease="out"|"in", rise (studs up), spin, hold}
function Engine.ring(cf, o)
	local g = table.remove(rings)
	if not g then
		if (Engine.ringCount or 0) >= 8 + Engine.quality * 4 then return end
		Engine.ringCount = (Engine.ringCount or 0) + 1
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = root, root
		local function beam(p, q)
			local m = Instance.new("Beam")
			m.Attachment0, m.Attachment1 = p, q
			m.Segments = 18
			m.FaceCamera = true
			m.LightInfluence = 0
			m.Parent = root
			return m
		end
		g = { a = a, b = b, m = { beam(a, b), beam(b, a) } }
	end
	local col, t, dur = o.color or WHITE, 0, o.dur or 0.5
	for _, m in g.m do
		m.Color = CS(col)
		m.LightEmission = o.glow or 0.9
		m.Brightness = o.bright or 2
		m.Enabled = true
	end
	run(function(dt)
		t += dt
		local k = math.min(t / dur, 1)
		local e = if o.ease == "in" then Curves.inCubic(k) else Curves.outQuint(k)
		local r = math.max((o.r0 or 0.2) + ((o.r1 or 4) - (o.r0 or 0.2)) * e, 0.02)
		local w = (o.width or 0.3) * (1 - k * 0.7)
		local at = cf * CF(0, (o.rise or 0) * e, 0)
		-- control points: +X of attachment 0 and −X of attachment 1; 4/3 r gives a circle
		g.a.WorldCFrame = at * CFrame.fromMatrix(V3(r, 0, 0), V3(0, 0, 1), V3(0, 1, 0))
		g.b.WorldCFrame = at * CFrame.fromMatrix(V3(-r, 0, 0), V3(0, 0, -1), V3(0, 1, 0))
		local tr = math.clamp((o.trans or 0.1) + (1 - (o.trans or 0.1)) * (if o.ease == "in" then 1 - math.min(1, k * 3) else k * k), 0, 1)
		for _, m in g.m do
			m.CurveSize0, m.CurveSize1 = r * 4 / 3, r * 4 / 3
			m.Width0, m.Width1 = w, w
			m.Transparency = NS(tr)
		end
		if k >= 1 then
			for _, m in g.m do m.Enabled = false end
			table.insert(rings, g)
			return true
		end
		return false
	end)
end

-- ---------------------------------------------------------------- ribbons of light between two points (lightning, columns)
local beams = {}
local function takeBeam()
	local b = table.remove(beams)
	if not b then
		if (Engine.beamCount or 0) >= 20 + Engine.quality * 12 then return nil end
		Engine.beamCount = (Engine.beamCount or 0) + 1
		local a0, a1, m = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a0.Parent, a1.Parent = root, root
		m.Attachment0, m.Attachment1 = a0, a1
		m.FaceCamera = true
		m.LightEmission, m.LightInfluence = 1, 0
		m.Segments = 1
		m.Parent = root
		b = { a0 = a0, a1 = a1, m = m }
	end
	b.m.Enabled = true
	return b
end
local function freeBeam(b)
	b.m.Enabled = false
	table.insert(beams, b)
end
-- o = {color, w0, w1, dur, bright, trans0, trans1, grow}
function Engine.beam(p, q, o)
	local b = takeBeam()
	if not b then return end
	b.a0.WorldPosition, b.a1.WorldPosition = p, q
	b.m.Color = CS(o.color or WHITE)
	b.m.Brightness = o.bright or 2
	local t, dur = 0, o.dur or 0.3
	run(function(dt)
		t += dt
		local k = Curves.env(t, dur * 0.15, dur * 0.2, dur * 0.65)
		b.m.Width0, b.m.Width1 = (o.w0 or 0.5) * (0.3 + 0.7 * k), (o.w1 or o.w0 or 0.5) * (0.3 + 0.7 * k)
		b.m.Transparency = NS(1 - k * (1 - (o.trans0 or 0)), 1 - k * (1 - (o.trans1 or o.trans0 or 0)))
		if t >= dur then
			freeBeam(b)
			return true
		end
		return false
	end)
end
local function jagged(p, q, n, jag, out)
	local prev = p
	for i = 1, n do
		local at = if i == n then q else p:Lerp(q, i / n) + Random.new():NextUnitVector() * jag * (0.4 + math.random())
		table.insert(out, { prev, at })
		prev = at
	end
end
-- o = {color, width, jag, dur, forks}
function Engine.bolt(p, q, o)
	local n = math.clamp(math.floor((q - p).Magnitude / 6), 4, 4 + Engine.quality * 3)
	local jag = o.jag or (q - p).Magnitude * 0.05
	local segs, all = {}, {}
	jagged(p, q, n, jag, segs)
	for f = 1, math.min(o.forks or 2, Engine.quality) do
		local s = segs[math.random(2, math.max(2, n - 1))]
		if s then
			local tip = s[1] + ((q - p).Unit + Random.new():NextUnitVector() * 0.7).Unit * (q - p).Magnitude * (0.14 + 0.1 * math.random())
			local branch = {}
			jagged(s[1], tip, 3, jag * 0.5, branch)
			for i, b in branch do table.insert(segs, { b[1], b[2], 0.5 - i * 0.12 }) end
		end
	end
	for _, s in segs do
		local b = takeBeam()
		if not b then break end
		b.a0.WorldPosition, b.a1.WorldPosition = s[1], s[2]
		b.m.Color = CS((o.color or WHITE):Lerp(WHITE, 0.55))
		b.m.Brightness = 5
		b.w = (o.width or 0.6) * (s[3] or 1)
		table.insert(all, b)
	end
	local t, dur = 0, o.dur or 0.45
	run(function(dt)
		t += dt
		local k = Curves.strike(t * 0.6 / dur)
		for _, b in all do
			b.m.Width0, b.m.Width1 = b.w * (0.35 + k), b.w * (0.35 + k)
			b.m.Transparency = NS(1 - math.min(1, k * 1.3))
		end
		if t >= dur then
			for _, b in all do freeBeam(b) end
			return true
		end
		return false
	end)
end

-- ---------------------------------------------------------------- comets: a glowing seed with a trail that flies somewhere
local comets = {}
local function takeComet()
	local c = table.remove(comets)
	if c then return c end
	if (Engine.cometCount or 0) >= 4 + Engine.quality * 3 then return nil end
	Engine.cometCount = (Engine.cometCount or 0) + 1
	local p = Instance.new("Part")
	p.Name = "Comet"
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = p, p
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.FaceCamera = true
	tr.LightEmission, tr.LightInfluence = 1, 0
	tr.Transparency = NS({ KP(0, 0.05), KP(0.4, 0.5), KP(1, 1) })
	tr.WidthScale = NS({ KP(0, 1), KP(1, 0) })
	tr.Enabled = false
	tr.Parent = p
	p.CFrame = PARK
	p.Parent = folder
	return { p = p, a0 = a0, a1 = a1, tr = tr }
end
-- o = {color, size, life (trail s), path = fn(k 0..1) → Vector3, dur, layer (spec), rate, light, done = fn(pos)}
function Engine.comet(o)
	local c = takeComet()
	if not c then
		if o.done then Engine.after(o.dur, function() o.done(o.path(1)) end) end
		return
	end
	local s = o.size or 0.3
	c.p.Size = V3(s, s, s)
	c.p.Color = o.color:Lerp(WHITE, 0.45)
	c.p.Transparency = o.ghost or 0
	c.a0.Position, c.a1.Position = V3(0, s * 0.6, 0), V3(0, -s * 0.6, 0)
	c.tr.Color = CS(o.color:Lerp(WHITE, 0.4), o.color)
	c.tr.Lifetime = o.life or 0.25
	c.tr.Brightness = 3
	c.p.CFrame = CF(o.path(0))
	c.tr:Clear()
	c.tr.Enabled = true
	local t, over = 0, false
	local layer = o.layer and Engine.stream(o.layer, c.p, o.rate or 40, { color = o.color, scale = o.scale })
	local light = o.light and Engine.light(c.p.CFrame, { color = o.color, bright = o.light, range = 12, hold = true, follow = c.p, dur = 0.12 })
	run(function(dt)
		t += dt
		local k = math.min(t / o.dur, 1)
		c.p.CFrame = CF(o.path(k))
		if k >= 1 and not over then
			over = true
			c.p.Transparency = 1
			c.tr.Enabled = false
			if layer then layer.stop() end
			if light then light.stop() end
			if o.done then o.done(o.path(1)) end
		end
		if t >= o.dur + (o.life or 0.25) + 0.1 then
			c.p.CFrame = PARK
			table.insert(comets, c)
			return true
		end
		return false
	end)
end

-- ---------------------------------------------------------------- shields: a bent pane of force
local domes = {}
-- o = {color, size=Vector3, time or hold}. handle.stop(), handle.move(where), handle.hit()
function Engine.dome(where, o)
	local p = table.remove(domes)
	if not p then
		p = Instance.new("Part")
		p.Name = "Shield"
		p.Material = Enum.Material.ForceField
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		p.Parent = folder
	end
	p.Color = o.color
	local t, off, flash = 0, nil, 0
	local size = o.size or V3(4.4, 5, 1.6)
	local h = {}
	function h.stop() off = off or t end
	function h.move(w) where = w end
	function h.hit() flash = 1 end
	run(function(dt)
		t += dt
		flash = math.max(0, flash - dt * 4)
		if o.time and not off and t >= o.time then off = t end
		local cf = Engine.where(where)
		if not cf then off = off or t end
		local k = Curves.outBack(math.min(t / 0.2, 1)) * (if off then 1 - Curves.smooth((t - off) / 0.22) else 1)
		p.Size = size * math.max(k, 0.03) * (1 + flash * 0.06)
		p.Transparency = math.clamp(0.25 + 0.75 * (1 - k) - flash * 0.4 + 0.08 * math.sin(t * 9), -1, 1)
		if cf then p.CFrame = cf end
		if off and t - off >= 0.24 then
			p.CFrame = PARK
			table.insert(domes, p)
			return true
		end
		return false
	end)
	return h
end

-- ---------------------------------------------------------------- ribbons that follow a moving thing (magicTrail)
-- o = {color, width, life}
function Engine.trail(target, o)
	local part = target
	if typeof(target) == "Instance" and target:IsA("Attachment") then part = target.Parent end
	local a0, a1, tr = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
	local base = if part ~= target then target.CFrame else CFrame.identity
	local w = o.width or 0.35
	a0.CFrame, a1.CFrame = base * CF(0, w / 2, 0), base * CF(0, -w / 2, 0)
	a0.Name, a1.Name = "FXTrail", "FXTrail"
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.FaceCamera = true
	tr.LightEmission, tr.LightInfluence, tr.Brightness = 1, 0, 2.5
	tr.Lifetime = o.life or 0.35
	tr.MinLength = 0.05
	tr.Transparency = NS({ KP(0, 0.15), KP(0.5, 0.6), KP(1, 1) })
	tr.WidthScale = NS({ KP(0, 1), KP(1, 0.05) })
	local c = o.color or WHITE
	tr.Color = CS(c:Lerp(WHITE, 0.5), c)
	a0.Parent, a1.Parent, tr.Parent = part, part, part
	return { stop = function()
		tr.Enabled = false
		task.delay(tr.Lifetime + 0.05, function()
			tr:Destroy()
			a0:Destroy()
			a1:Destroy()
		end)
	end, color = function(n) tr.Color = CS(n:Lerp(WHITE, 0.5), n) end }
end

-- ---------------------------------------------------------------- life cycle
function Engine.init()
	if folder then return end
	folder = Instance.new("Folder")
	folder.Name = "FX"
	root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V3(0.05, 0.05, 0.05)
	root.Transparency = 1
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.CFrame = CFrame.identity
	root.Parent = folder
	folder.Parent = workspace
	RunService:BindToRenderStep("FX", Enum.RenderPriority.Camera.Value + 8, function(dt)
		dt = math.min(dt, 0.1)
		if total > 0 then
			local now = os.clock()
			for i = #living, 1, -1 do
				if living[i][1] < now then
					total -= living[i][2]
					living[i] = living[#living]
					living[#living] = nil
				end
			end
		end
		if #bits > 0 then stepBits(dt) end
		for i = #active, 1, -1 do
			local a = active[i]
			local ok, done = pcall(a.update, dt)
			if not ok then warn("[FX] " .. tostring(done)) end
			if not ok or done then
				-- an update may have started new things, so remove by value position, keeping order cheap
				if active[i] ~= a then i = table.find(active, a) or #active + 1 end
				if active[i] == a then table.remove(active, i) end
			end
		end
	end)
end
function Engine.warm(specs) -- build one emitter of each layer ahead of time, a few per frame, so that the first explosion does not hitch
	task.spawn(function()
		for i, s in specs do
			local l = build(s)
			l.fresh = false
			pools[s] = pools[s] or {}
			table.insert(pools[s], l)
			if i % 4 == 0 then task.wait() end
		end
	end)
end
return Engine
