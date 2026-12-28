--!nonstrict
-- Moves the parts of world/Bench.luau to where BenchShow says. Used by src/client/BenchView.luau in the game and by tools/bench_film.luau for the films, so both show the same thing. Owner: carve.
--   local rig = Rig.bind(map, woodColor, folder)    folder = where parts made for the show go (shavings, beads)
--   rig.stage                                        what BenchShow.new wants
--   rig:draw(show, move)                             move(parts, cframes) sets many CFrames at once (BulkMoveTo in the game)
--   rig:restore()                                    everything back as it was built
local V3, CF, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.new
local rad, sin, clamp, max, min, pi = math.rad, math.sin, math.clamp, math.max, math.min, math.pi
local Rig = {}
Rig.__index = Rig
local function parts(m)
	local l = {}
	if m:IsA("BasePart") then table.insert(l, m) end
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(l, d) end end
	return l
end
function Rig.shade(c, k) return C3(clamp(c.R * k, 0, 1), clamp(c.G * k, 0, 1), clamp(c.B * k, 0, 1)) end
local shade = Rig.shade
function Rig.bind(map, color, folder)
	local self = setmetatable({ map = map, folder = folder, keep = {}, ps = {}, cs = {}, color = color }, Rig)
	local S = map:GetAttribute("Scale") or 4
	self.S = S
	local function f(n) return map:FindFirstChild(n, true) end
	local function keep(p)
		if not self.keep[p] then self.keep[p] = { cf = p.CFrame, size = p.Size, color = p.Color, trans = p.Transparency, mat = p.Material } end
		return self.keep[p]
	end
	self.hold = keep
	local function mover(n)
		local g = f(n)
		local m = { g = g, pivot = g:GetAttribute("Pivot"), parts = {} }
		for _, p in parts(g) do keep(p) table.insert(m.parts, { p = p, home = p.CFrame, rel = m.pivot and m.pivot:ToObjectSpace(p.CFrame) or p.CFrame }) end
		return m
	end
	self.Treadle, self.Tool, self.Lamp = mover("Treadle"), mover("Tool"), mover("Lamp")
	self.Pole = {}
	for i = 1, 6 do self.Pole[i] = mover("Pole" .. i) end
	local pole = f("Pole")
	self.tip, self.bend = pole:GetAttribute("Tip"), pole:GetAttribute("Bend")
	self.tie, self.down = self.Treadle.g:GetAttribute("Tie"), self.Treadle.g:GetAttribute("Down")
	self.CordUp, self.CordDown = mover("CordUp"), mover("CordDown")
	self.woodUp, self.woodDown = self.CordUp.g:GetAttribute("Wood"), self.CordDown.g:GetAttribute("Wood")
	-- the wood: the four finished stages go away, the live one comes up
	local blank = f("Blank")
	local axis = blank:GetAttribute("Pivot")
	self.axis = axis
	self.R, self.L = blank:GetAttribute("R"), blank:GetAttribute("L")
	self.ends, self.cells = {}, {}
	for _, g in blank:GetChildren() do
		if g.Name == "Live" then self.live = g
		elseif g.Name == "Square" or g.Name == "Round" or g.Name == "Rough" or g.Name == "Finished" then
			for _, p in parts(g) do keep(p) p.Transparency = 1 end
		else for _, p in parts(g) do
			keep(p)
			table.insert(self.ends, { p = p, rel = axis:ToObjectSpace(p.CFrame) })
			p.Color = shade(color, 0.92)
		end end
	end
	-- bark: sixteen lengths of one blank. Turned wood: tapered slices, cloned as the chisel passes. The old cells only lend their birch paper
	local carve = f("Carve")
	self.raw, self.taper = {}, {}
	for _, p in parts(carve) do
		keep(p)
		local n = p.Name
		if n == "face" then self.faceP = { p = p, rel = axis:ToObjectSpace(p.CFrame) }
		elseif string.sub(n, 1, 1) == "r" then self.raw[tonumber(string.sub(n, 2))] = { p = p, rel = axis:ToObjectSpace(p.CFrame), size = p.Size }
		else table.insert(self.taper, { e = tonumber(string.sub(n, 2)) / 100, p = p, size = p.Size }) end
	end
	table.sort(self.taper, function(x, y) return x.e > y.e end)
	for i = 1, 64 do
		local c = { u = (i - 0.5) / 64, Paper = {} }
		for _, k in { "Raw", "Cut", "Paper" } do
			for _, p in parts(self.live:FindFirstChild(k .. "_" .. i)) do
				keep(p)
				p.Transparency = 1
				if k == "Paper" then table.insert(c.Paper, { p = p, rel = axis:ToObjectSpace(p.CFrame), shown = p:GetAttribute("Shown") or 0 }) p.Size = V3(p.Size.X, p.Size.Y * 1.07, p.Size.Z * 1.07) end
			end
		end
		for _, n in { "Chalk_", "Chalk2_" } do
			local p = self.live:FindFirstChild(n .. i)
			keep(p)
			p.Transparency = 1
		end
		self.cells[i] = c
	end
	-- knots and cracks to clone
	local spawn = f("Spawn")
	local function find(n) for _, g in spawn:GetChildren() do if string.find(g.Name, n) then return g end end return nil end
	self.knotFrom, self.crackFrom, self.knots, self.crackG = find("knot"), find("crack"), {}, {}
	-- made things
	local function make(o)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, o.shadow == true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.Material, p.Color, p.Transparency, p.Name = o.size or V3(0.1, 0.1, 0.1), Enum.Material[o.mat or "Wood"], o.color or C3(1, 1, 1), 1, o.name or "Made"
		if o.ball then p.Shape = Enum.PartType.Ball end
		p.Parent = folder
		return p
	end
	self.make = make
	self.chalk = {}
	for i = 1, 150 do self.chalk[i] = { u = (i - 0.5) / 100, dn = i > 100, p = make({ name = "Chalk", mat = "Neon", color = Color3.fromHex("#f1e8d2") }) } end
	for i = 101, 150 do self.chalk[i].u = ((i - 101) * 2 + 0.5) / 100 end
	self.segs = {}
	self.bead = {}
	for _, n in { "top", "bottom" } do self.bead[n] = make({ name = "Bead", mat = "Neon", ball = true, size = V3(0.045, 0.045, 0.045) * S, color = Color3.fromHex("#ffd27a") }) end
	self.goal = {}
	for _, n in { "top", "bottom" } do self.goal[n] = make({ name = "Goal", mat = "Neon", size = V3(0.012, 0.05, 0.012) * S, color = Color3.fromHex("#fff8e4") }) end
	-- light
	local key = f("KeyLight")
	self.keyPart = key
	self.keyHome = key and key.CFrame
	self.light = key and key:FindFirstChildWhichIsA("Light")
	if self.light then self.lightWas = { self.light.Brightness, self.light.Color } end
	local marks = map:FindFirstChild("Markers")
	local wide = marks:FindFirstChild("BenchCam")
	local O = axis.Position - V3(0, 4.1, -1.3) * S
	local pivot = self.Tool.pivot
	self.stage = {
		S = S, axis = axis, R = self.R, L = self.L, inn = self.Tool.g:GetAttribute("In"), touch = pivot.Position, wide = wide.CFrame, wideFov = wide:GetAttribute("Fov") or 34,
		top = O + V3(0, 3.0, 0) * S, floor = O, edge = O + V3(0, 0, -1.95) * S, foot = O + V3(0.6, 0.3, -1.2) * S,
	}
	self.tint = { raw = shade(color, 0.56), cut = shade(color, 1.1), rough = shade(color, 0.8), polish = shade(color, 1.22) }
	return self
end
function Rig:put(p, cf) table.insert(self.ps, p) table.insert(self.cs, cf) end
-- one slice of turned wood between two radii (share of the stock). len = how much of it the chisel has passed
function Rig:slice(i, a, b, len, q)
	local c = self.cells[i]
	local big, small = max(a, b), max(0.03, min(a, b))
	local e, best = small / big, nil
	for _, t in self.taper do if not best or math.abs(t.e - e) < math.abs(best.e - e) then best = t end end
	if c.from ~= best then
		if c.wood then c.wood:Destroy() end
		c.from = best
		c.wood = best.p:Clone()
		c.wood.Transparency = 0
		c.wood.Parent = self.folder
	end
	local k = 2 * self.R * big
	c.wood.Size = V3(best.size.X * max(0.04, len), k, k)
	c.wood.Color = if q > 0.95 then self.tint.polish elseif q > 0.6 then self.tint.cut else self.tint.rough:Lerp(self.tint.cut, max(0, q))
	c.flip = b > a
	c.x = (1.4 - (i - 1 + len / 2) / 64 * 3.2) * self.S
end
local function clone(from, folder, scaleBy)
	local l = {}
	for _, p in parts(from) do
		local q = p:Clone()
		q.Transparency = p:GetAttribute("Shown") or 0
		q.Parent = folder
		table.insert(l, q)
	end
	return l
end
local function make1(self, o)
	local p = self.make(o)
	if o.cyl then p.Shape = Enum.PartType.Cylinder end
	if o.mesh then -- a flattened ball: the scoop a round gouge leaves
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	return p
end
function Rig:draw(show, move)
	table.clear(self.ps)
	table.clear(self.cs)
	local o, sim, S, axis = show.out, show.sim, self.S, self.axis
	-- foot, pole, cords
	local tm = self.Treadle.pivot * A(rad(-self.down * o.tread), 0, 0)
	for _, e in self.Treadle.parts do self:put(e.p, tm * e.rel) end
	local acc = CF()
	for i = 1, 6 do
		local m = self.Pole[i]
		acc = acc * m.pivot * A(rad(-self.bend * o.pole), 0, 0) * m.pivot:Inverse()
		for _, e in m.parts do self:put(e.p, acc * e.home) end
	end
	local tip, tie = acc * self.tip, tm * self.Treadle.pivot:PointToObjectSpace(self.tie)
	for _, q in { { self.CordUp, tip, self.woodUp }, { self.CordDown, self.woodDown, tie } } do
		local a, b = q[2], q[3]
		local up = (a - b).Unit
		local z = V3(1, 0, 0):Cross(up).Unit
		for _, e in q[1].parts do
			e.p.Size = V3(e.p.Size.X, (a - b).Magnitude, e.p.Size.Z)
			self:put(e.p, CFrame.fromMatrix((a + b) / 2, up:Cross(z), up, z))
		end
	end
	-- the wood. bend = how far off the axis it is there; a broken wand hangs from both ends
	local spin = A(o.a, 0, 0)
	local function off(u)
		local y = (o.sway * self.R + o.wobble * 0.02 * S * sin(show.t * 60)) * sin(clamp(u, 0, 1) * pi)
		if o.broke > 0 then -- in two: each half hangs from its own end of the lathe
			local left = u < o.brokeU
			local e = (if left then 1.4 else -1.8) * S
			return CF(e, y, 0) * A(0, 0, (if left then 0.2 else -0.2) * o.broke) * CF(-e, 0, 0)
		end
		return CF(0, y, 0)
	end
	for _, e in self.ends do self:put(e.p, axis * spin * e.rel) end
	local face = show.face
	local x = clamp(sim.x, 0, 1)
	local n = show.nodes
	local at = clamp(math.floor(x * 64) + 1, 1, 64)
	for i, c in self.cells do
		if i < at and c.done ~= true and n[i] then
			self:slice(i, n[i - 1], n[i], 1, show.marks[i] or 1)
			c.done = true
		elseif i == at and c.done ~= true and x > 0.002 then
			self:slice(i, n[i - 1] or sim.edge, sim.edge, clamp(x * 64 - (i - 1), 0, 1), show.marks[i] or 1)
			if x >= 1 then c.done = true end
		end
		if c.wood then self:put(c.wood, axis * off(c.u) * spin * CF(c.x, 0, 0) * (if c.flip then A(0, pi, 0) else CF())) end
		local paper = c.u > x and sim:isPaper(c.u)
		for _, e in c.Paper do
			e.p.Transparency = if paper then e.shown else 1
			if paper then self:put(e.p, axis * off(c.u) * spin * e.rel) end
		end
	end
	for i, c in self.raw do
		local u0, u1 = (i - 1) / 16, i / 16
		local k = clamp((u1 - x) / (u1 - u0), 0, 1)
		c.p.Transparency = if k > 0.01 then 0 else 1
		c.p.Color = self.tint.raw
		if k > 0.01 then
			c.p.Size = V3(c.size.X * k, c.size.Y, c.size.Z)
			local tail = (1.4 - u1 * 3.2) * S
			self:put(c.p, axis * off((u0 + u1) / 2) * spin * CF(tail + (c.rel.X - tail) * k, c.rel.Y, c.rel.Z))
		end
	end
	self.faceP.p.Transparency = if x < 0.995 then 0 else 1
	self.faceP.p.Color = self.tint.cut
	self:put(self.faceP.p, axis * off(x) * spin * CF((1.4 - x * 3.2) * S, 0, 0))
	-- the chalk faces the camera and does not turn. Each stroke leans the way the line is going, so that together they read as one line
	for _, q in self.chalk do
		local a = if sim.done or q.u < x then 0 else (if o.morph < 1 then 1 else sim:lineAlpha(q.u)) * clamp((o.chalk - q.u) * 18, 0, 1)
		if q.dn then a *= 0.45 end
		q.p.Transparency = 1 - a
		if a > 0.01 then
			local h = 0.005
			local y0, y1 = show:chalkAt(max(0, q.u - h)) * self.R, show:chalkAt(min(1, q.u + h)) * self.R
			local w = h * 2 * 3.2 * S
			local lean = math.atan2(y1 - y0, w)
			local sg = if q.dn then -1 else 1
			q.p.Size = V3(math.sqrt(w * w + (y1 - y0) ^ 2) * 1.12, 0.014 * S, 0.006 * S)
			self:put(q.p, face * CF((1.4 - q.u * 3.2) * S, sg * (y0 + y1) / 2, -self.R * 1.08) * A(0, 0, -lean * sg))
		end
	end
	for i, k in sim.knots do
		if not self.knots[i] and self.knotFrom then
			local l = clone(self.knotFrom, self.folder)
			local base = l[1].CFrame
			for _, p in l do p.Color = shade(self.tint.raw, 0.72) end
			self.knots[i] = { l = l, ph = k.ph }
		end
		local q = self.knots[i]
		if q then
			local on = k.x > sim.x
			local at = axis * spin * CF((1.4 - k.x * 3.2) * S, 0, 0) * A(q.ph, 0, 0)
			for _, p in q.l do
				p.Transparency = if on then 0 else 1
				if on then self:put(p, at * CF(0, 0.192 * S, 0)) end
			end
		end
	end
	for i, k in show.cracks do
		if not self.crackG[i] and self.crackFrom then
			self.crackG[i] = clone(self.crackFrom, self.folder)
			for _, p in self.crackG[i] do if p.Name == "lips" then p.Color = self.tint.cut end end
		end
		local e = n[clamp(math.floor(k.u * 64), 0, 64)] or 1
		for _, p in self.crackG[i] or {} do self:put(p, axis * off(k.u) * spin * CF((1.4 - k.u * 3.2) * S, 0, 0) * A(-k.a - 1.0, 0, 0) * CF(0, 0.194 * e * S, 0)) end
	end
	-- slips stay in the wood: a gouge is a dark notch, chatter a row of tiny steps
	self.marks = self.marks or {}
	for i, k in show.slips do
		local e = n[clamp(math.floor(k.u * 64), 0, 64)]
		if e and k.kind ~= "crack" then
			local m = self.marks[i]
			if not m then
				m = {}
				self.marks[i] = m
				for j = 1, if k.kind == "gouge" then 2 else 5 do
					m[j] = if k.kind == "gouge" then make1(self, { name = "Gouge", ball = false, mesh = true, mat = "Wood", color = if j == 1 then shade(self.color, 0.3) else shade(self.color, 0.62) }) else make1(self, { name = "Chatter", cyl = true, mat = "Wood", color = shade(self.color, 0.55) })
				end
			end
			local r = e * self.R
			for j, p in m do
				p.Transparency = 0
				if k.kind == "gouge" then
					local w = if j == 1 then 1 else 1.35
					p.Size = V3(0.1 * w * S, 0.02 * S, 0.075 * w * S)
					self:put(p, axis * off(k.u) * spin * CF((1.4 - k.u * 3.2) * S, 0, 0) * A(-k.a - 0.95, 0, 0) * CF(0, r - (if j == 1 then 0.004 else 0.0075) * S, 0) * A(0, 24, 0))
				else
					local u = k.u + (j - 3) * 0.0095
					local q = n[clamp(math.floor(u * 64), 0, 64)] or e
					p.Size = V3(0.006 * S, q * self.R * 2.025, q * self.R * 2.025)
					self:put(p, axis * off(u) * spin * CF((1.4 - u * 3.2) * S, 0, 0))
				end
			end
		end
	end
	-- the chisel: it leans with the hand, about its own cutting edge
	local home = self.Tool.pivot
	local tool = CF(o.toolMove) * CF(home.Position) * A(rad(o.toolTilt), rad(o.toolYaw), 0) * (home - home.Position)
	for _, e in self.Tool.parts do self:put(e.p, tool * self:toolRel(e)) end
	-- the lamp and its light
	local lp = self.Lamp.pivot * A(o.lampX, 0, o.lampZ)
	for _, e in self.Lamp.parts do self:put(e.p, lp * e.rel) end
	if self.keyPart then self:put(self.keyPart, lp * self.Lamp.pivot:ToObjectSpace(self.keyHome)) end
	if self.light then
		local b, c = self.lightWas[1], self.lightWas[2]
		self.light.Brightness = b * (1 + 0.03 * sin(show.t * 11) + 0.02 * sin(show.t * 23)) * (1 + 0.45 * o.flare) + o.flash * 5
		self.light.Color = c:Lerp(Color3.fromHex("#cfe0ff"), clamp(o.flash, 0, 1)):Lerp(Color3.fromHex("#ff8a3c"), clamp(o.flare, 0, 1) * 0.6)
	end
	-- the beads
	local b = o.bead
	for n, sg in { top = 1, bottom = -1 } do
		local p, g = self.bead[n], self.goal[n]
		if b then
			local x = (1.4 - b.u * 3.2) * S
			self:put(p, face * CF(x, sg * b.edge * self.R, -self.R * 1.16))
			self:put(g, face * CF(x, sg * b.want * self.R, -self.R * 1.12))
			p.Color = if b.good then Color3.fromHex("#ffe9a8") elseif b.err < -b.tol * 0.85 then Color3.fromHex("#ff5a34") else Color3.fromHex("#e79a3c")
			local s = (if b.good then 0.052 else 0.042) * S * (if sg > 0 then 1 else 0.7)
			p.Size = V3(s, s, s)
		end
		p.Transparency = if b then 0 else 1
		g.Transparency = if b then 0.1 else 1
	end
	-- shavings
	for ci, c in show.curls do
		local l = self.segs[ci]
		if not l then
			l = {}
			self.segs[ci] = l
			for i = 1, show.SEG do l[i] = self.make({ name = "Shaving", mat = "SmoothPlastic", color = shade(self.color, 1.32):Lerp(Color3.fromHex("#f6dfb4"), 0.45), size = V3(0.05, 0.004, 0.05) * S, shadow = true }) end
		end
		if c.state ~= "lie" or not c.laid then
			c.laid = c.state == "lie"
			for i = 1, show.SEG do
				local p = l[i]
				local on = c.state ~= "off" and i <= c.n
				p.Transparency = if on then 0 else 1
				if on then
					if c.state == "grow" then p.Size = V3(0.066 * c.wide * S * (1 - 0.45 * i / c.n), 0.0045 * S, c.step * 1.2) end
					self:put(p, c.segs[i])
				end
			end
		end
	end
	move(self.ps, self.cs)
end
function Rig:toolRel(e)
	-- the map is built with the gouge part-way along; its parts are measured once from where its edge stood
	if not e.fixed then
		local g = self.Tool.g
		local p = V3(-0.55 * self.L, 0, 0) + self.stage.inn * (0.34 * self.R) -- world/Bench.luau, "chisel at work"
		e.fixed = self.Tool.pivot:ToObjectSpace(e.home - p)
	end
	return e.fixed
end
function Rig:restore()
	for p, k in self.keep do p.CFrame, p.Size, p.Color, p.Transparency, p.Material = k.cf, k.size, k.color, k.trans, k.mat end
	if self.light then self.light.Brightness, self.light.Color = self.lightWas[1], self.lightWas[2] end
	if self.keyPart then self.keyPart.CFrame = self.keyHome end
end
return Rig
