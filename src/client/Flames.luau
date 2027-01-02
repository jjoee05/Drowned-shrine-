--!nonstrict
-- EVERY FLAME IS A LAMP, AND BEHAVES LIKE ONE. Owner: old PM chat (job 9: the shops, the cart and the night places; the lane's own lamps and windows are client/LaneLight, bench's).
-- Jamie, 28 Dec: "Colour temperature, practical lights, falloff, translucency, contact shadows, volumetric light, wet reflections, bloom... it should be ultra realistic."
-- Works from names, so it needs nothing from a map's author: every Neon part called "flame" (candles, lanterns, lamp posts: art/models) is found when its map arrives.
--   practical light      a flame with no lamp of its own within reach is given one, so nothing glows without lighting what is round it
--   colour temperature   made lamps are 1,900 K (tallow) to 2,200 K (oil behind glass); Flames.kelvin(k) is there for everybody
--   falloff              Roblox lamps fade almost evenly out to their Range. A second, small, strong lamp at the wick gives the steep near part of the real curve:
--                        the candlestick and the table under it are hot, the far wall is barely touched
--   translucency         wax glows near its wick (that same small lamp sits inside the reach of the wax); lantern glass is lit from within (a faint glowing copy inside the glass);
--                        an awning in the sun throws its own colour down on what stands under it (a soft lamp under the cloth, on only while the sun reaches it)
--   volumetric light     lit air under a hanging lantern: layers of nearly clear beams with light influence 1, so the lantern itself lights them and whatever stands in the way
--                        cuts a real shadow through them (the method the best tutorial teaches; a beam that glows by itself is a fake). And a halo round every flame. Never on a phone
--   bloom                flames breathe and gutter (never a strobe); their brightness is what crosses the bloom threshold, nothing else is asked to glow
--   Out of doors a flame matters less the higher the sun stands (the eye has closed down): Flames.dark(sunHeight). Indoors it never dims.
-- It writes only lamps it made or took (a PointLight within 2.5 studs of a flame, not the shop front's "Front" lamps and not the lane's StreetLights). Looks only: nothing here collides or decides.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local V3, CF = Vector3.new, CFrame.new
local Plan = require(RS:WaitForChild("Shared"):WaitForChild("LightPlan"))
local roomK = 1 -- how much a lamp inside the town shop matters just now: all of it to somebody in there, next to nothing to the street
local Flames = { count = 0 }
local SKIP = { Inspect = true, Forge = true, Bench = true, CoreBench = true, Workroom = true, Workcart = true, Stump = true, Workwagon = true, Worklane = true, CraftStage = true, ActorVisuals = true, LaneLight = true, LaneMirror = true, Flames = true, Contact = true } -- the close-up stages are lit by hand, four times life size
local TAKE = 2.5 -- studs: a lamp this near a flame is that flame's lamp
local folder, hold, Images = nil, nil, {}
local small = false
local maps = {} -- map → { flames, awnings, conns }
local all = {} -- every flame, re-sorted by distance now and then
local clockT, sortT, levelT, dark, sunDir = 0, 9, 9, 1, V3(0, 1, 0)

-- ── maths (tested without Roblox: tools/tests/away_flames) ─────────────────────────────────────────────────────────────────
-- black-body colour, 1,000 to 12,000 K, as r, g, b 0..1 (Tanner Helland's fit), pulled a little toward white the way a camera balanced for lamplight sees it
function Flames.kelvin(k: number): (number, number, number)
	local t = math.clamp(k, 1000, 12000) / 100
	local r = if t <= 66 then 255 else 329.698727446 * (t - 60) ^ -0.1332047592
	local g = if t <= 66 then 99.4708025861 * math.log(t) - 161.1195681661 else 288.1221695283 * (t - 60) ^ -0.0755148492
	local b = if t >= 66 then 255 elseif t <= 19 then 0 else 138.5177312231 * math.log(t - 10) - 305.0447927307
	local function fit(v) local x = math.clamp(v, 0, 255) / 255 return x + (1 - x) * 0.1 end
	return fit(r), fit(g), fit(b)
end
-- how much a small flame matters out of doors: 1 once the sun is down, 0 with the sun high. sunY = the sun direction's height, -1..1
function Flames.dark(sunY: number): number
	local k = math.clamp((0.42 - sunY) / 0.5, 0, 1)
	return k * k * (3 - 2 * k)
end
-- a flame's brightness about 1: a slow sway, a fast shiver, and now and then a gutter when the air moves. seed 0..1 gives every flame its own time
function Flames.flicker(t: number, seed: number): number
	local sway = math.sin(t * 1.7 + seed * 6.1) * 0.035 + math.sin(t * 0.63 + seed * 2.3) * 0.03
	local shiver = math.sin(t * 11.3 + seed * 17) * 0.016 + math.sin(t * 23.7 + seed * 5) * 0.01
	local period = 6 + (seed * 37) % 8
	local ph = (t + seed * 91) % period
	local gutter = if ph < 0.4 then -0.2 * math.sin(ph / 0.4 * math.pi) else 0
	return 1 + sway + shiver + gutter
end
function Flames.seed(x: number, y: number, z: number): number
	local v = math.sin(x * 12.9898 + y * 78.233 + z * 37.719) * 43758.5453
	return v - math.floor(v)
end

-- ── making things ───────────────────────────────────────────────────────────────────────────────────────────────────────────
local function image(name)
	local id = Images[name]
	return if id then "rbxassetid://" .. string.format("%.0f", id) else nil
end
local function color(k) local r, g, b = Flames.kelvin(k) return Color3.new(r, g, b) end
local function ghost(name, at, size) -- a part nobody can touch or see
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size or V3(0.1, 0.1, 0.1), if typeof(at) == "CFrame" then at else CF(at)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Parent = folder
	return p
end
local function lamp(at, name, col, bright, range)
	local p = ghost(name, at)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows, l.Enabled = col, bright, range, false, false
	l.Parent = p
	return l, p
end
local function spot(at)
	local a = Instance.new("Attachment")
	a.Parent = hold
	a.WorldPosition = at
	return a
end
local function beam(tex, col, a, b, w0, w1)
	local e = Instance.new("Beam")
	e.Attachment0, e.Attachment1 = a, b
	e.Texture, e.TextureMode, e.TextureLength, e.TextureSpeed = tex, Enum.TextureMode.Stretch, 1, 0
	e.Color = ColorSequence.new(col)
	e.Width0, e.Width1, e.Segments, e.CurveSize0, e.CurveSize1 = w0, w1, 1, 0, 0
	e.FaceCamera, e.LightEmission, e.LightInfluence = true, 1, 0
	e.Transparency = NumberSequence.new(1)
	e.Enabled = false
	e.Parent = hold
	return e
end
-- lit air: two sets of upright sheets, crossed, widening downward. They have no light of their own
local function air(top, len)
	local list = {}
	local n, gap = 6, 0.75
	for axis = 1, 2 do
		local normal = if axis == 1 then V3(1, 0, 0) else V3(0, 0, 1)
		for i = 1, n do
			local at = top + normal * ((i - (n + 1) / 2) * gap)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = hold, hold
			-- a beam runs along its attachments' X and lies flat across their Y
			a.WorldCFrame = CFrame.fromMatrix(at - V3(0, 0.5, 0), V3(0, -1, 0), normal)
			b.WorldCFrame = CFrame.fromMatrix(at - V3(0, len, 0), V3(0, -1, 0), normal)
			local e = Instance.new("Beam")
			e.Attachment0, e.Attachment1 = a, b
			e.Color = ColorSequence.new(Color3.fromRGB(226, 220, 206))
			e.Width0, e.Width1, e.Segments, e.CurveSize0, e.CurveSize1 = 1.4, 1.4 + len * 0.8, 1, 0, 0
			e.FaceCamera, e.LightEmission, e.LightInfluence = false, 0, 1
			e.Transparency = NumberSequence.new(1)
			e.Enabled = false
			e.Parent = hold
			table.insert(list, e)
		end
	end
	return { list = list }
end
local function showAir(v, k) -- k = how thick the air is, 0..1
	k = math.clamp(k, 0, 1)
	if v.k and math.abs(v.k - k) < 0.02 then return end
	v.k = k
	local a = 1 - 0.03 * k -- each sheet is all but clear: it is the stack that shows
	local seq = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, a), NumberSequenceKeypoint.new(0.8, a), NumberSequenceKeypoint.new(1, 1) })
	for _, e in v.list do
		e.Enabled = k > 0.03
		if k > 0.03 then e.Transparency = seq end
	end
end
local function show(e, k, tail) -- how much of a beam is there, 0..1; written only when it can be seen to change
	k = math.clamp(k, 0, 1)
	if e.k and math.abs(e.k - k) < 0.012 then return end
	e.k = k
	e.b.Enabled = k > 0.015
	if k > 0.015 then
		e.b.Transparency = if tail then NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - k), NumberSequenceKeypoint.new(1, 1 - k * tail) }) else NumberSequence.new(1 - k)
	end
end
local function cast(from, dir, skip)
	local ok, hit = pcall(function()
		local q = RaycastParams.new()
		q.FilterType = Enum.RaycastFilterType.Exclude
		q.FilterDescendantsInstances = skip
		return workspace:Raycast(from, dir, q)
	end)
	return if ok then hit else nil
end
local function indoors(at, skip) -- a roof over it and walls round it
	if not cast(at, V3(0, 60, 0), skip) then return false end
	local walls = 0
	for _, d in { V3(28, 0, 0), V3(-28, 0, 0), V3(0, 0, 28), V3(0, 0, -28) } do if cast(at, d, skip) then walls += 1 end end
	return walls >= 3
end

local function addFlame(set, part, lights)
	local at = part.CFrame.Position
	local h = math.max(part.Size.Y, 0.15)
	local prop = part.Parent
	local e = { part = part, at = at, h = h, seed = Flames.seed(at.X, at.Y, at.Z), base = part.Color, on = false, k = 1 }
	-- whose lamp is it? the nearest one within reach that nobody else looks after
	local best, bestD = nil, TAKE
	for _, q in lights do
		local d = (q.at - at).Magnitude
		if d < bestD and not q.taken then best, bestD = q, d end
	end
	local glass = prop and prop:FindFirstChild("glass")
	local kelvin = if glass then 2200 else 1900
	if best then
		best.taken = true
		if best.ours then e.light, e.bright = best.l, best.l.Brightness end -- someone else's lamp (shop front, lane) is left to them
		e.range, e.col = best.l.Range, best.l.Color
	else
		e.range, e.col = math.clamp(5.5 + h * 9, 6.5, 13), color(kelvin)
		e.own = lamp(at + V3(0, h * 0.5, 0), "FlameLamp", e.col, Plan.flame.own, e.range)
		e.ownBright = Plan.flame.own
	end
	-- the steep near part of the falloff: a small strong lamp at the wick
	e.core = lamp(at + V3(0, h * 0.2, 0), "FlameCore", color(kelvin - 150), 1, math.clamp(e.range * 0.3, 2.4, 4.5))
	e.coreBright = if best and best.l:GetAttribute("Post") then Plan.post.core.b elseif glass then Plan.flame.glass else Plan.flame.core
	e.room = string.match(set.name, "^Shop") ~= nil and Plan.indoors(at)
	e.inside = indoors(at, { prop, folder })
	-- lantern glass lit from within
	if glass and glass:IsA("BasePart") then
		local ok, g = pcall(function()
			local c = glass:Clone()
			for _, tag in c:GetTags() do c:RemoveTag(tag) end
			for _, ch in c:GetChildren() do ch:Destroy() end
			c.Name, c.Material, c.Color, c.Size = "GlassGlow", Enum.Material.Neon, color(2100), glass.Size * 0.93
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.Transparency = true, false, false, false, false, 0.85
			c.Parent = folder
			return c
		end)
		if ok then e.glow = g end
	end
	if not small then
		local tex = image("fx_glow")
		if tex then
			local s = 1.3 + h * 2.6
			e.halo = { b = beam(tex, e.col, spot(at + V3(0, s / 2, 0)), spot(at - V3(0, s / 2, 0)), s, s) }
		end
		if prop and prop.Name == "Prop_lantern_hang" and set.name ~= "Street" then
			local hit = cast(at - V3(0, 0.6, 0), V3(0, -16, 0), { prop, folder })
			local len = if hit then at.Y - hit.Position.Y else 8
			if len > 2.5 then e.air = air(at, len) end
		end
	end
	table.insert(set.flames, e)
	table.insert(all, e)
	Flames.count += 1
end
local function addAwning(set, model)
	local cf, s = model:GetBoundingBox()
	if s.X < 2 or s.Z < 1 then return end
	local cloth, area = nil, 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Size.X * d.Size.Z > area then cloth, area = d, d.Size.X * d.Size.Z end
	end
	if not cloth then return end
	local under = cf.Position - V3(0, s.Y / 2 + 0.05, 0)
	local hit = cast(under, V3(0, -20, 0), { model, folder })
	local drop = if hit then under.Y - hit.Position.Y else 6
	local p = ghost("AwningGlow", CF(under) * (cf - cf.Position), V3(s.X * 0.9, 0.05, s.Z * 0.9))
	local l = Instance.new("SurfaceLight")
	l.Face, l.Angle, l.Range, l.Brightness, l.Shadows, l.Enabled = Enum.NormalId.Bottom, 115, math.clamp(drop + 2.5, 5, 14), 0, false, false
	l.Parent = p
	table.insert(set.awnings, { l = l, top = cf.Position + V3(0, s.Y / 2 + 0.3, 0), cloth = cloth.Color, model = model })
end
local function unbind(map)
	local set = maps[map]
	if not set then return end
	maps[map] = nil
	if set.conn then set.conn:Disconnect() end
	for _, e in set.flames do
		local i = table.find(all, e)
		if i then table.remove(all, i) end
		if e.light and e.light.Parent then e.light.Brightness = e.bright end
		for _, k in { "own", "core" } do if e[k] and e[k].Parent then e[k].Parent:Destroy() end end
		if e.glow then e.glow:Destroy() end
		local beams = if e.air then table.clone(e.air.list) else {}
		if e.halo then table.insert(beams, e.halo.b) end
		for _, b in beams do
			if b.Attachment0 then b.Attachment0:Destroy() end
			if b.Attachment1 then b.Attachment1:Destroy() end
			b:Destroy()
		end
		Flames.count -= 1
	end
	for _, a in set.awnings do if a.l.Parent then a.l.Parent:Destroy() end end
end
local function bind(map)
	if maps[map] or SKIP[map.Name] or not map:IsA("Model") then return end
	local set = { name = map.Name, flames = {}, awnings = {} }
	maps[map] = set
	task.wait(1.5) -- its pieces are still coming in
	if map.Parent ~= workspace or maps[map] ~= set then return end
	local lights, parts, awnings = {}, {}, {}
	for _, d in map:GetDescendants() do
		if d:IsA("PointLight") and d.Parent and d.Parent:IsA("BasePart") then
			local n = d.Parent.Name
			table.insert(lights, { l = d, at = d.Parent.CFrame.Position, ours = n == "Light" and d:GetAttribute("Front") == nil })
		elseif d:IsA("BasePart") and d.Name == "flame" and d.Material == Enum.Material.Neon then table.insert(parts, d)
		elseif d:IsA("Model") and (d.Name == "Prop_cart_awning" or d.Name == "Prop_awning") and map.Name ~= "Street" then table.insert(awnings, d) end
	end
	for i, p in parts do
		if i > (if small then 40 else 160) then break end
		local ok, err = pcall(addFlame, set, p, lights)
		if not ok then warn("[Flames] " .. tostring(err)) end
	end
	for _, m in awnings do pcall(addAwning, set, m) end
	sortT, levelT = 9, 9
	set.conn = map.DescendantAdded:Connect(function(d) -- a shop that grows gets new flames: look again, once things are quiet
		if d.Name ~= "flame" or set.again then return end
		set.again = true
		task.delay(3, function()
			if maps[map] ~= set then return end
			Flames._.unbind(map)
			task.spawn(Flames._.bind, map)
		end)
	end)
end

-- ── every frame ─────────────────────────────────────────────────────────────────────────────────────────────────────────────
local function level()
	local ok, sun = pcall(function() return Lighting:GetSunDirection() end)
	sunDir = if ok and typeof(sun) == "Vector3" then sun else V3(0, 1, 0)
	local hour = Lighting:GetAttribute("Hour") -- in the evening the engine's clock stands still in the afternoon (client/Atmosphere): the flames burn by the real hour
	if hour and (hour >= 17 or hour < 6) then local a = (hour - 6) / 12 * math.pi; sunDir = V3(math.cos(a), math.sin(a), 0) end
	dark = Flames.dark(sunDir.Y)
	local eye = workspace.CurrentCamera
	roomK = if eye and Plan.indoors(eye.CFrame.Position) then 1 else Plan.outside
	local up = math.clamp((sunDir.Y - 0.06) / 0.3, 0, 1)
	local key = Lighting.ColorShift_Top
	for _, set in maps do
		for _, a in set.awnings do
			local lit = 0
			if up > 0 then lit = if cast(a.top, sunDir * 90, { a.model, folder }) then 0.25 else 1 end
			local b = 0.85 * up * lit
			a.l.Enabled = b > 0.03
			if b > 0.03 then
				a.l.Brightness = b
				a.l.Color = Color3.new(a.cloth.R * (0.55 + 0.45 * key.R), a.cloth.G * (0.55 + 0.45 * key.G), a.cloth.B * (0.55 + 0.45 * key.B)):Lerp(Color3.new(1, 1, 1), 0.15)
			end
		end
	end
	for _, e in all do
		e.k = if e.room and not (e.light and e.light.Shadows) then roomK elseif e.inside then 1 else 0.42 + 0.58 * dark
		if not e.on and e.light and e.light.Parent then e.light.Brightness = e.bright * e.k end
		if e.glow and e.glow.Parent then e.glow.Transparency = if e.inside then 0.8 else 0.93 - 0.14 * dark end
	end
end
local function step(dt)
	local cam = workspace.CurrentCamera
	if not folder or not cam or #all == 0 and next(maps) == nil then return end
	local at = cam.CFrame.Position
	clockT += dt
	levelT += dt
	if levelT > 0.5 then
		levelT = 0
		level()
	end
	sortT += dt
	if sortT > 0.4 then -- which flames are near enough to be worth their lamps
		sortT = 0
		for _, e in all do e.d = (e.at - at).Magnitude end
		table.sort(all, function(a, b) return a.d < b.d end)
		local lampsN, haloN, airs = if small then 4 else 10, if small then 0 else 18, 0
		for i, e in all do
			local on = i <= lampsN and e.d < 70
			if e.on ~= on then
				e.on = on
				e.core.Enabled = on
				if e.own then e.own.Enabled = on or (i <= lampsN * 2 and e.d < 90) end
				if not on then
					if e.light and e.light.Parent then e.light.Brightness = e.bright * e.k end
					if e.part.Parent then e.part.Color = e.base end
				end
			end
			e.far = i > haloN or e.d > 110
			if e.air then
				airs += 1
				e.rank = airs
			end
		end
	end
	for _, e in all do
		if e.on then
			local f = Flames.flicker(clockT, e.seed)
			if e.light and e.light.Parent then e.light.Brightness = e.bright * e.k * f end
			if e.own then e.own.Brightness = e.ownBright * e.k * f end
			e.core.Brightness = e.coreBright * e.k * (f * 1.6 - 0.6) -- the wick itself swings more than the room does
			if e.part.Parent then
				local c, g = e.base, math.clamp(0.8 + 0.25 * (f * 1.6 - 0.6), 0.6, 1.12)
				e.part.Color = Color3.new(math.min(1, c.R * g), math.min(1, c.G * g), math.min(1, c.B * g))
			end
		end
		if e.halo then
			local near = math.clamp((e.d or 99) / 3.5, 0, 1) -- never a fog in the face
			show(e.halo, if e.far then 0 else (if e.inside then 0.16 else 0.05 + 0.3 * dark) * near)
		end
		if e.air then -- the two nearest only: every sheet is a draw call
			local d = e.d or 99
			showAir(e.air, if e.rank and e.rank <= 2 and d < 55 then (if e.inside then 0.8 else dark) * math.clamp((55 - d) / 15, 0, 1) else 0)
		end
	end
end

function Flames.start()
	local ok, ids = pcall(function() return require(RS:WaitForChild("Shared").gen.AssetIds) end)
	Images = if ok and type(ids) == "table" and ids.images then ids.images else {}
	small = UserInputService.TouchEnabled and not GuiService:IsTenFootInterface()
	folder = Instance.new("Folder")
	folder.Name = "Flames"
	hold = Instance.new("Part")
	hold.Name, hold.Size, hold.Anchored, hold.CanCollide, hold.CanQuery, hold.CanTouch, hold.Transparency = "Hold", V3(0.1, 0.1, 0.1), true, false, false, false, 1
	hold.CFrame = CF(0, -20, 0)
	hold.Parent = folder
	folder.Parent = workspace
	workspace.ChildAdded:Connect(function(m) task.spawn(bind, m) end)
	workspace.ChildRemoved:Connect(unbind)
	for _, m in workspace:GetChildren() do task.spawn(bind, m) end
	RunService.RenderStepped:Connect(step)
end
Flames._ = { bind = bind, unbind = unbind, step = step, level = level, all = all, maps = maps }
return Flames
