--!nonstrict
-- Moves the parts of world/Forge.luau to where ForgeShow says. Used by src/client/ForgeView.luau in the game and by tools/forge_film.luau for the review films, so both show the same thing. Owner: forge.
--   local rig = Rig.bind(map, runeId, folder)      map = the Forge model; folder = where parts made for the show go (rune marks, stream)
--   rig.stage                                       what ForgeShow.new wants
--   rig:draw(show.out, show, move)                  move(parts, cframes) sets many CFrames at once (BulkMoveTo in the game)
--   rig:restore()                                   everything back as it was built
local Heat = require("./ForgeHeat")
local V3, CF, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.new
local clamp, max, min, sin = math.clamp, math.max, math.min, math.sin
local Rig = {}
Rig.__index = Rig
local function grab(m)
	local g = { pivot = m:GetAttribute("Pivot"), parts = {}, by = {} }
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local e = { p = d, home = d.CFrame, rel = g.pivot:ToObjectSpace(d.CFrame), size = d.Size, color = d.Color, mat = d.Material, trans = d.Transparency, name = d.Name }
			table.insert(g.parts, e)
			g.by[d.Name] = e
		end
	end
	return g
end
local function made(folder, o)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Material, p.Color, p.Transparency, p.Name = V3(0.1, 0.1, 0.1), Enum.Material.Neon, o.color or C3(1, 1, 1), 1, o.name or "Made"
	if o.shape then p.Shape = Enum.PartType[o.shape] end
	p.Parent = folder
	return p
end
function Rig.bind(map, runeId, folder)
	local self = setmetatable({ map = map, folder = folder, parts = {}, cfs = {} }, Rig)
	local function f(n) return map:FindFirstChild(n, true) end
	local G = {}
	for _, n in { "Body", "Door", "Damper", "Tray", "Coals", "Bellows", "Bit_1", "Bit_2", "Bit_3", "Bit_4", "Pool", "Blob" } do G[n] = grab(f(n)) end
	local melt, irons = f("Melt"), f("Irons")
	local iron = irons:FindFirstChild("Iron_" .. tostring(runeId)) or irons:FindFirstChild("Iron_spark")
	G.Iron = grab(iron)
	self.other = if iron.Name ~= "Iron_spark" then grab(irons:FindFirstChild("Iron_spark")) else nil -- the iron the map was built with in the fire goes back to its hook
	self.otherHook = irons:FindFirstChild("Iron_spark"):GetAttribute("Hook")
	local dish = f("Dish")
	dish:SetAttribute("Pivot", melt:GetAttribute("Pivot"))
	G.Dish = grab(dish)
	self.G = G
	self.built, self.open = f("Door"):GetAttribute("Built"), f("Bellows"):GetAttribute("Open")
	local fire = f("Fire")
	for _, d in fire:GetDescendants() do if d:IsA("Light") then self.light, self.lightBase = d, d.Brightness end end
	local S = map:GetAttribute("Scale")
	local body = G.Body.pivot
	self.S = S
	self.stage = {
		S = S, origin = body.Position, rest = f("WandRest").CFrame, hook = iron:GetAttribute("Hook"), firePose = irons:GetAttribute("FirePose"), dish = melt:GetAttribute("Pivot"), dishFire = melt:GetAttribute("InFire"),
		coals = G.Coals.pivot, mouth = body * CF(0, 1.4 * S, -1.12 * S) * A(-math.pi / 2, 0, 0), flue = body * CF(0.42 * S, 6.2 * S, 0.06 * S), bucket = body * CF(2.35 * S, 0, -2.95 * S),
	}
	return self
end
function Rig:put(e, cf)
	table.insert(self.parts, e.p)
	table.insert(self.cfs, cf)
end
local function tint(e, r, g, b, k) e.p.Color = C3(clamp(r * k, 0, 1), clamp(g * k, 0, 1), clamp(b * k, 0, 1)) end
-- a coal or a pane, brighter or duller than it was built: up toward yellow-white, down toward cherry and black
local function glow(e, k)
	local c = e.color
	if k <= 1 then e.p.Color = C3(c.R * (0.18 + 0.82 * k), c.G * k * k, c.B * k * k) else
		local u = clamp((k - 1) * 0.85, 0, 1)
		e.p.Color = C3(min(1, c.R * (1 + u * 0.7)), min(1, c.G + (0.86 - c.G) * u * 0.62), min(1, c.B + (0.5 - c.B) * u * 0.45))
	end
end
function Rig:draw(out, show, move)
	local G, S = self.G, self.S
	self.parts, self.cfs = {}, {}
	local base = G.Body.pivot
	local carry = base * out.body * base:Inverse() -- everything bolted to the furnace goes with it
	for _, e in G.Body.parts do self:put(e, carry * e.home) end
	local door = carry * G.Door.pivot * A(0, math.rad(self.built - out.door), 0)
	for _, e in G.Door.parts do self:put(e, door * e.rel) end
	local damper = carry * G.Damper.pivot * A(0, 0, math.rad(out.damper - 30))
	for _, e in G.Damper.parts do self:put(e, damper * e.rel) end
	local tray = carry * G.Tray.pivot * CF(0, 0, -out.tray * S)
	for _, e in G.Tray.parts do self:put(e, tray * e.rel) end
	for _, e in G.Coals.parts do self:put(e, carry * e.home) end
	-- bellows: the top board comes down, each pleat takes its share
	for _, e in G.Bellows.parts do
		local share = if e.name == "top" or e.name == "boss" or e.name == "trim_top" then 1 else 0
		local pl = string.match(e.name, "^pleat(%d)$")
		if pl then share = (tonumber(pl) - 0.5) / 4 end
		if share > 0 then self:put(e, G.Bellows.pivot * A(0, 0, self.open * out.bellows * share) * e.rel) end
	end
	-- fire: outer coals follow the bellows late, the heart leads
	local t, c = show.t, out.coal
	for i, n in { "glow0", "glow1", "glow2", "glow3", "bed", "bed_hot" } do
		local e = G.Coals.by[n]
		if e then glow(e, clamp(0.12 + 1.0 * c + 0.07 * sin(t * (2.1 + i * 0.7) + i * 2) + (i - 3) * 0.05, 0.06, 2)) end
	end
	local pane = clamp(1.15 * c, 0.1, 2) * (0.75 + 0.25 * clamp(1 - out.door / 60, 0, 1))
	for _, n in { "mica", "micaglow", "micahot" } do
		local e = G.Door.by[n]
		if e then glow(e, pane) end
	end
	for _, e in G.Body.parts do if e.name == "grateglow" then glow(e, clamp(c, 0.1, 1.6)) end end
	if self.light then
		self.light.Brightness = self.lightBase * out.fire
		self.light.Color = C3(1, 0.5 + 0.2 * clamp(c, 0, 1.4), 0.2 + 0.24 * clamp(c, 0, 1.4))
	end
	-- the glowing work lights what it hangs over
	if not self.lamp then
		self.lamp = made(self.folder, { name = "HotLight" })
		local l = Instance.new("PointLight")
		l.Range, l.Shadows, l.Brightness, l.Color = 3.2 * S, false, 0, C3(1, 0.62, 0.26)
		l.Parent = self.lamp
		self.lampLight = l
	end
	if out.hot then self.lamp.CFrame = CF(out.hot.p) end
	self.lampLight.Brightness = if out.hot then 3.2 * out.hot.k * (1 + 0.08 * sin(t * 17)) else 0
	-- the iron, piece by piece from face to handle
	for _, e in G.Iron.parts do
		self:put(e, out.iron * e.rel)
		e.p.Transparency = if out.gone then 1 else e.trans
	end
	for _, pc in Heat.PIECES do
		local e = G.Iron.by[pc[1]]
		if e then
			local r, g, b, gl = Heat.iron(Heat.along(out.ironT, pc[2]))
			e.p.Color = C3(r, g, b)
			e.p.Material = if gl > 0.3 then Enum.Material.Neon else Enum.Material.CorrodedMetal
		end
	end
	if self.other then
		for _, e in self.other.parts do self:put(e, self.otherHook * e.rel) end
		local r0, g0, b0 = Heat.iron(0) -- it was built hot; on its hook it is cold
		for _, pc in Heat.PIECES do
			local e = self.other.by[pc[1]]
			if e then e.p.Color, e.p.Material = C3(r0, g0, b0), Enum.Material.CorrodedMetal end
		end
	end
	-- dish and brass
	for _, e in G.Dish.parts do
		self:put(e, out.dish * e.rel)
		e.p.Transparency = if out.dishOn then 0 else 1
	end
	local r, g, b, gl = Heat.brass(out.metalT)
	for i, q in out.bits do
		local bit = G["Bit_" .. i]
		local rel = G.Dish.pivot:ToObjectSpace(bit.pivot)
		for _, e in bit.parts do
			local cf = out.dish * CF(0, q.y + q.hop, 0) * rel * A(q.tip + q.turn, 0, q.tip * 0.4) * e.rel
			e.p.Size = V3(e.size.X * q.spread, e.size.Y * q.squash, e.size.Z * q.spread)
			e.p.Color = C3(r, g, b)
			e.p.Material = if gl > 0.3 then Enum.Material.Neon else Enum.Material.Metal
			e.p.Transparency = if q.on and out.dishOn then 0 else 1
			self:put(e, cf)
		end
	end
	for _, e in G.Pool.parts do
		local pl = out.pool
		if pl and out.dishOn then
			local k = V3(pl.r * (1 + pl.wob), pl.h, pl.r * (1 - pl.wob)) / S
			e.p.Size = V3(e.size.X * k.X, e.size.Y * k.Y, e.size.Z * k.Z)
			local at = e.rel.Position
			self:put(e, out.dish * CF(at.X * k.X, pl.y + at.Y * k.Y, at.Z * k.Z))
			e.p.Transparency = 0
			glow(e, 0.5 + 0.65 * out.metalT)
		else
			e.p.Transparency = 1
		end
	end
	for _, e in G.Blob.parts do
		local q = out.blob
		if q then
			local k = V3(1 - 0.5 * q.stretch, 1 + q.stretch, 1 - 0.5 * q.stretch) * q.r / S
			e.p.Size = V3(e.size.X * k.X, e.size.Y * k.Y, e.size.Z * k.Z)
			local at = e.rel.Position
			self:put(e, CF(q.p) * A(0, 0, 0.12 * sin(q.spin)) * CF(at.X * k.X, at.Y * k.Y, at.Z * k.Z))
			e.p.Transparency = 0
		else
			e.p.Transparency = 1
		end
	end
	self:drawStream(out)
	self:drawMark(out, show)
	move(self.parts, self.cfs)
end
-- the thread of brass between the blob and the wood
function Rig:drawStream(out)
	if out.stream then
		self.thread = self.thread or made(self.folder, { shape = "Cylinder", name = "Stream", color = Color3.fromHex("#ffb648") })
		local a, b = out.stream.from, out.stream.to
		local d = b - a
		self.thread.Size = V3(d.Magnitude, 0.022 * self.S, 0.022 * self.S)
		self.thread.CFrame = CFrame.lookAt(a + d / 2, b, V3(0, 0, 1)) * A(0, math.pi / 2, 0)
		self.thread.Transparency = 0
	elseif self.thread then
		self.thread.Transparency = 1
	end
end
-- the rune in the wood: a groove that glows, cools to a scorch, and holds brass if brass was poured
function Rig:drawMark(out, show)
	local S, m = self.S, out.mark
	self.marks = self.marks or {}
	for i, s in show.path do
		local e = self.marks[i]
		if not e then
			e = { burn = made(self.folder, { name = "Burn" }), fill = made(self.folder, { name = "Inlay" }), halo = made(self.folder, { name = "Scorch", color = C3(0.07, 0.035, 0.02) }) }
			e.halo.Material = Enum.Material.SmoothPlastic
			self.marks[i] = e
		end
		local on = m.grow > s.u
		if on then
			local a, b = show:onGrip(s.a[1], s.a[2], 0.006), show:onGrip(s.b[1], s.b[2], 0.006)
			local mid = a:Lerp(b, 0.5)
			local d = b.Position - a.Position
			local up = mid.UpVector
			local cf = out.wand * CFrame.lookAt(mid.Position, mid.Position + d, up)
			local w = 0.026 * S
			e.burn.Size = V3(w, 0.006 * S, d.Magnitude + w * 0.75)
			e.burn.CFrame = cf
			-- the wood browns round the burn: wide and faint, and wider where the iron dwelt at a corner
			e.halo.Size = V3(w * (2.3 + 0.7 * sin(i * 2.4)), 0.003 * S, d.Magnitude + w * 1.9)
			e.halo.CFrame = cf * CF(0, -0.0012 * S, 0)
			e.halo.Transparency = 0.62
			-- laid down first, cooled first
			local T = clamp(m.T - 0.14 * (1 - s.u) + 0.5 * m.bloom + (if m.wet > 0 then 0 else 0.62 * m.pulse), 0, 1)
			if T > 0.36 then
				local r, g, b2 = Heat.iron(T)
				e.burn.Material, e.burn.Color = Enum.Material.Neon, C3(r, g, b2)
			else
				e.burn.Material = Enum.Material.SmoothPlastic
				e.burn.Color = C3(0.085, 0.045, 0.028):Lerp(C3(0.3, 0.06, 0.03), clamp(T / 0.36, 0, 1))
			end
			e.burn.Transparency = clamp((s.u - (m.depth or 1) - 0.05) * 1.6, 0, 0.6) -- a hasty burn is pale at the end
		else
			e.burn.Transparency = 1
			e.halo.Transparency = 1
		end
		if m.wet > s.u then
			e.fill.Size = V3(0.0185 * S, 0.011 * S, e.burn.Size.Z - 0.008 * S)
			e.fill.CFrame = e.burn.CFrame * CF(0, 0.0012 * S, 0)
			local T = clamp(m.T * 1.15 + m.bloom * 0.6 + 0.92 * m.pulse * (0.85 + 0.15 * sin(s.u * 9)), 0, 1)
			local r, g, b2, gl = Heat.brass(T)
			local cold = clamp(1 - T * 4, 0, 1) -- polished by the pour: cold brass must shine out of dark wood
			e.fill.Color = C3(r, g, b2):Lerp(C3(1, 0.77, 0.34), 0.7 * cold)
			e.fill.Material = if gl > 0.3 then Enum.Material.Neon else Enum.Material.Foil
			e.fill.Transparency = 0
		else
			e.fill.Transparency = 1
		end
	end
end
function Rig:restore()
	for _, g in self.G do
		for _, e in g.parts do
			e.p.CFrame, e.p.Size, e.p.Color, e.p.Material, e.p.Transparency = e.home, e.size, e.color, e.mat, e.trans
		end
	end
	if self.other then for _, e in self.other.parts do e.p.CFrame, e.p.Color, e.p.Material = e.home, e.color, e.mat end end
	if self.light then self.light.Brightness = self.lightBase end
end
return Rig
