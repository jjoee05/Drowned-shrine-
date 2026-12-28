--!nonstrict
-- Moves the parts of world/Bench.luau to show a running CarveSim. Pure of services: used by src/client/UI/BenchCarve.luau in the game and by tools/bench_pose.luau for pictures, so both show the same. Owner: bench.
-- It never decides anything: every number comes from the sim.
--   local rig = Rig.bind(map, { folder, color = Color3 of the wood, step = 1..5 })   folder = where clones and made parts go
--        step 1 or 2 = no lathe yet: the same cut is made on the SHAVING HORSE, with the whittling knife. The wood lies in the clamp and is pushed along as it is cut; between two strokes
--        the foot lets go, the hand turns the wood a fifth of the way round, and the clamp bites again. Everything is worked out as if on the lathe and carried over by self.M.
--   rig:draw(sim, dt, move)            move(parts, cframes). Reads sim.x, edge, v, t, strain, knots, hum, speed, line, lineAlpha, isPaper, trick
--   rig:camera(sim, aspect) → CFrame, fov          rides along with the chisel; eases back when rig.finish > 0
--   rig:tip(x, edge) → Vector3          where the edge meets the wood; the top outline of the wand as THIS camera sees it, so that the chisel and the chalk always agree on screen
--   rig:crack(x)  rig:bolt()            on those events.   rig:slip(kind, x) leaves a gouge, a crack or chatter on the wood for good
--   rig:chalk(outline, k)               before the cut: the square billet with the wand's outline (Shared/WandOutline) drawn as far as k = 0..1. k = nil: billet away, ready to turn
--   rig.finish                         seconds since the cut ended (nil while carving): the chisel lifts, the lathe runs down. rig.snapped = x if it is kindling
--   rig.out                            { push = is the foot pushing, k = 0..1 how far down, beat = true on the frame a push starts, peel = seconds this shaving has been growing or nil }
--   rig:restore()                      everything as it was built
-- o.shave = true: the new carving (UI/ShaveSim, which has sim.cut and sim.want). Always on the horse, the whole wand in the picture, the wood lies still and the knife travels: drawn towards the handle it cuts.
local V3, CF, A, C3 = Vector3.new, CFrame.new, CFrame.Angles, Color3.new
local sin, cos, rad, pi, min, max, clamp, floor = math.sin, math.cos, math.rad, math.pi, math.min, math.max, math.clamp, math.floor
local N, R0, LW, X0 = 64, 0.2, 3.2, 1.4 -- slices, stock radius, wand length and where the handle starts, in studs before scaling (world/Bench.luau)
local PITCH, YAW, FOV, DIST = rad(17), rad(-7), 30, 2.5
local HOLLOW = 0.063 -- the gouge is a scoop: its cutting point lies this far below its middle line
local BEAT, PUSH, TURNS = 1.15, 0.7, 2.25
local Rig = {}
Rig.__index = Rig
local function smooth(t) t = clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function shade(c, k) return C3(min(1, c.R * k), min(1, c.G * k), min(1, c.B * k)) end
local function parts(g)
	local t = {}
	for _, d in g:GetDescendants() do if d:IsA("BasePart") then table.insert(t, d) end end
	return t
end
local function seen(p) return p:GetAttribute("Shown") or 0 end
function Rig.bind(map, o)
	local self = setmetatable({ map = map, S = map:GetAttribute("Scale") or 4, folder = o.folder, ps = {}, cfs = {}, undo = {}, cuts = {}, cracks = {}, curls = {}, clock = 0, rnd = Random and Random.new(7) or o.random, out = {} }, Rig)
	local S = self.S
	local function find(n) return map:FindFirstChild(n, true) end
	local kept = {}
	local function keep(p)
		if kept[p] then return end
		kept[p] = true
		local was = { p.CFrame, p.Size, p.Color, p.Transparency, p.Material }
		table.insert(self.undo, function() p.CFrame, p.Size, p.Color, p.Transparency, p.Material = was[1], was[2], was[3], was[4], was[5] end)
	end
	self.keep = keep
	local function grab(n, pivot)
		local g = if type(n) == "string" then find(n) else n
		local pv = pivot or g:GetAttribute("Pivot")
		local t = { pivot = pv, g = g }
		for _, p in parts(g) do
			keep(p)
			table.insert(t, { p = p, rel = pv:ToObjectSpace(p.CFrame), size = p.Size })
		end
		return t
	end
	self.axis = find("Blank"):GetAttribute("Pivot")
	self.shave = o.shave == true
	self.horse = self.shave or o.step ~= nil and o.step < 3
	self.tool, self.treadle, self.rest = grab("Tool", find("Tool"):GetAttribute("Now")), grab("Treadle"), grab("Rest")
	self:dress(o.step, find, grab, keep)
	self.down, self.tie = self.treadle.g:GetAttribute("Down"), self.treadle.g:GetAttribute("Tie")
	local pole = find("Pole")
	self.tipUp, self.bend, self.pole = pole:GetAttribute("Tip"), pole:GetAttribute("Bend"), {}
	for i = 1, 6 do self.pole[i] = grab("Pole" .. i) end
	self.cordUp, self.cordDown = grab("CordUp", CF()), grab("CordDown", CF())
	self.woodUp, self.woodDown = self.cordUp.g:GetAttribute("Wood"), self.cordDown.g:GetAttribute("Wood")
	-- the wood: whole blanks away, slices in
	local blank = find("Blank")
	for _, n in { "Square", "Round", "Rough", "Finished" } do for _, p in parts(blank[n]) do keep(p) p.Transparency = 1 end end
	self.ends = {}
	for _, n in { "Prop_bench_blank_spool", "Prop_bench_blank_tail" } do
		local g = find(n)
		if g then local t = grab(g, self.axis) t.left = n == "Prop_bench_blank_spool" table.insert(self.ends, t) for _, e in t do if type(e) == "table" then e.p.Color = shade(o.color, 0.95) end end end
	end
	self.color = o.color
	self.slice = {}
	for i = 1, N do
		local s = { u = (i - 0.5) / N, look = nil }
		for _, k in { "Raw", "Cut", "Paper" } do
			s[k] = grab(find(k .. "_" .. i), self.axis)
			for _, e in ipairs(s[k]) do
				if k ~= "Paper" then e.p.Color = shade(o.color, if k == "Cut" then 1.14 else 0.66 + 0.05 * sin(i * 0.37 + 1)) end
				e.p.Transparency = 1
			end
		end
		s.up, s.dn = find("Chalk_" .. i), find("Chalk2_" .. i)
		for _, q in { s.up, s.dn } do
			keep(q)
			q.CastShadow = false
		end
		self.slice[i] = s
	end
	self.spawn = find("Spawn")
	self.knots = {}
	-- embers or lightning under the bark: made only for the two woods that have them
	self.veins = {}
	self.cloned = {}
	if self.horse then -- a length of the same branch beyond the tip, for the clamp to hold
		self.stock = {}
		for i = 1, 26 do
			local t, src = {}, self.slice[(i - 1) % 16 + 1].Raw
			for _, e in ipairs(src) do
				local p = e.p:Clone()
				p.Transparency, p.Parent = 0, self.folder
				table.insert(t, { p = p, rel = e.rel.Rotation, size = e.size })
			end
			self.stock[i] = t
		end
		for _, t in self.ends do for _, e in ipairs(t) do e.p.Transparency = 1 end end
	end
	-- upgrades the shop has not bought yet stay away
	if o.step then
		for _, g in map:GetChildren() do
			local at = g:GetAttribute("Step")
			if at and at > o.step then for _, p in parts(g) do keep(p) p.Transparency = 1 end end
		end
	end
	return self
end
-- the stage as the shop has it: where the candle, the tools and the key light are at this step
function Rig:dress(step, find, grab, keep)
	if not step then return end
	local S = self.S
	local function shift(n, attr)
		local g = find(n)
		local to = g and g:GetAttribute(attr)
		if not to then return end
		local t = grab(n)
		for _, e in ipairs(t) do e.p.CFrame = to * e.rel end
	end
	if step < 2 then shift("Candle", "Stump") end
	if step < 4 then for _, id in { "gouge", "skew", "flat", "parting", "hook", "scraper", "beader" } do shift("Tool_" .. id, "Block") end end
	local mark = if step >= 5 then "KeyLamp" elseif step >= 2 then "KeyBench" else "KeyCandle"
	local lamp, at = find("KeyLight"), find(mark)
	if lamp and at then
		if lamp:IsA("BasePart") then keep(lamp) lamp.CFrame = at.CFrame end
		for _, l in lamp:GetDescendants() do
			if l:IsA("Light") then
				local b, r = l.Brightness, l.Range
				table.insert(self.undo, function() l.Brightness, l.Range = b, r end)
				l.Brightness, l.Range = at:GetAttribute("Brightness") * (if self.horse then 1.1 else 1), at:GetAttribute("Range")
			end
		end
	end
	if not self.horse then return end
	self.arm, self.knife = grab("HorseArm"), grab("Knife")
	for _, e in ipairs(grab("Twig")) do e.p.Transparency = 1 end
	-- the wood lies over the ramp, handle towards the rider; the cut is always made at the same spot, just before the ramp
	local arm = self.arm.pivot * A(0, 0, rad(7))
	local flat = CF(arm.Position) * CFrame.fromMatrix(V3(0, 0, 0), -arm.RightVector, V3(0, 1, 0), (-arm.RightVector):Cross(V3(0, 1, 0)))
	self.home = flat * CF(1.42 * S, 0.63 * S, 0)
	-- the candle's light comes over the maker's left shoulder, so that the clamp throws no shadow on the line still to be cut
	if lamp and lamp:IsA("BasePart") then lamp.CFrame = CF((self.home * CF(1.0 * S, 1.5 * S, -2.3 * S)).Position) end
	self:slide(0)
end
local STILL = 0.56 -- where the wood lies when it is the knife that moves
function Rig:slide(x) -- lathe space → the horse, with the cut at CarveSim x lying at the spot
	if self.shave then x = STILL end
	if self.home then self.M = self.home * CF((x * LW - X0) * self.S, 0, 0) * self.axis:Inverse() end
end
function Rig:sample() -- where a finished wand of the same pattern lies to be looked at: on the seat, under the work. → CFrame of a wand model (handle at the origin, tip towards -Z), its scale
	local S = self.S
	local a, b = self.M * self:at(0), self.M * self:at(1)
	local way = (b - a).Unit
	local flat = V3(way.X, 0, way.Z).Unit
	local near = flat:Cross(V3(0, 1, 0)) -- towards the eye or away from it, whichever side the eye is on
	local eye = self:camera({ x = 0.5 }, 1.78).Position
	if near:Dot(eye - a) < 0 then near = -near end
	local at = a:Lerp(b, 0.3) + V3(0, -0.665 * S, 0) + near * 0.1 * S
	return CFrame.lookAt(at, at + flat + near * 0.1), 0.66 * S
end
function Rig:clone(name)
	local src = self.spawn:FindFirstChild("Prop_bench_" .. name, true)
	local m = src:Clone()
	m.Parent = self.folder
	local t = {}
	for _, p in parts(m) do
		p.Transparency = seen(p)
		p.CastShadow = false
		table.insert(t, { p = p, rel = src:GetAttribute("Origin"):ToObjectSpace(p.CFrame), size = p.Size })
	end
	return t
end
function Rig:made(o)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size, p.Transparency = o.mat or Enum.Material.Neon, o.color or C3(1, 1, 1), o.size or V3(0.1, 0.1, 0.1), 1
	p.Parent = self.folder
	return p
end
function Rig:put(p, cf, raw) table.insert(self.ps, p) table.insert(self.cfs, if self.M and not raw then self.M * cf else cf) end
function Rig:place(t, cf, k, raw) -- k = scale, raw = already where it belongs in the world
	for _, e in ipairs(t) do
		if k then
			e.p.Size = e.size * k
			self:put(e.p, cf * (e.rel.Rotation + e.rel.Position * k), raw)
		else self:put(e.p, cf * e.rel, raw) end
	end
end
-- ── where things are on screen ────────────────────────────────────────────────────────────────────────────────────────
local UP = V3(0, cos(PITCH), sin(PITCH)) -- the wand's top outline from the camera's height
function Rig:at(x) return self.axis.Position - V3(1, 0, 0) * ((x * LW - X0) * self.S) end
function Rig:edge(x, edge) return self:at(x) + UP * (edge * R0 * self.S) end
function Rig:tip(x, edge) local p = self:edge(x, edge) return if self.M then self.M * p else p end
function Rig:camera(sim, aspect)
	if self.home then self:slide(clamp(sim.x, 0, 1) - (if self.finish then 0.55 * smooth(self.finish / 1.1) else 0)) end -- at the end the wand is drawn back over the ramp to be looked at
	local cf, fov = self:eye(sim, aspect)
	return if self.M then self.M * cf else cf, fov
end
function Rig:eye(sim, aspect)
	local S = self.S
	local wide = 2 * DIST * math.tan(rad(FOV / 2)) * aspect
	local x = clamp(sim.x, 0, 1)
	local rot = CFrame.fromEulerAnglesYXZ(-PITCH, pi + YAW, 0)
	local look = self:at(x) - V3(wide * 0.2 * S, 0, 0) + rot.UpVector * (-0.07 * S)
	local d, f = DIST, FOV
	if self.shave then
		look = self:at(0.53 + (x - 0.5) * 0.08) - V3(0, 0.1 * S, 0)
		d = DIST + 1.3 * max(1, 1.62 / aspect)
		return rot + look - rot.LookVector * d * S, f + 4
	end
	if self.wide then look, d = look:Lerp(self:at(0.5), self.wide), d + 1.5 * max(1, 1.6 / aspect) * self.wide end -- while the outline is chalked: the whole blank
	if self.finish then
		local k = smooth(self.finish / 1.1)
		look = look:Lerp(self:at(0.5) - V3(0, 0.1 * S, 0), k)
		d, f = DIST + (if self.horse then 1.3 else 1.9) * max(1, 1.6 / aspect) * k, FOV + (if self.horse then 8 else 4) * k
	end
	return rot + look - rot.LookVector * d * S, f
end
function Rig:crack(x)
	local t = self:clone("crack")
	local i = clamp(floor(x * N) + 1, 1, N)
	table.insert(self.cracks, { t = t, i = i, a = self.angle or 0 })
end
function Rig:slip(kind, x)
	if kind == "crack" then return self:crack(x) end
	table.insert(self.cracks, { t = self:clone(kind), i = clamp(floor(x * N) + 1, 1, N), slip = true, a = (self.angle or 0) })
end
-- CHOOSE: somebody has already squared the blank. The chosen wand is chalked on its near face, handle first, and the stub of chalk goes along with the line
function Rig:chalk(o, k)
	local S = self.S
	if not self.billet then
		self.billet, self.marks = {}, {}
		for _, p in parts(self.map:FindFirstChild("Blank", true).Square) do
			if p:GetAttribute("Mesh") ~= "bench_blank_square__chalk" then
				p.Transparency = seen(p)
				if p:GetAttribute("Mesh") == "bench_blank_square__billet" then p.Color = shade(self.color, 1) end
				table.insert(self.billet, p)
			end
		end
		for i = 1, #o.top - 1 do for _, l in { o.top, o.bottom } do table.insert(self.marks, { p = self:made({ color = C3(0.93, 0.91, 0.84), mat = Enum.Material.SmoothPlastic }), i = i, l = l }) end end
		self.stub = self:made({ color = C3(0.95, 0.93, 0.87), mat = Enum.Material.SmoothPlastic, size = V3(0.035, 0.2, 0.035) * S })
		self.stub.Transparency = 0
		self.billetOn = true
	end
	local M = self.M or CF()
	if self.home and not self.billetHome then
		self.billetHome = {}
		for _, p in self.billet do self.billetHome[p] = p.CFrame end
	end
	if self.billetHome then for p, cf in self.billetHome do p.CFrame = M * cf end end
	if not k then
		self.billetOn = false
		for _, p in self.billet do p.Transparency = 1 end
		for _, m in self.marks do m.p.Transparency = 1 end
		self.stub.Transparency = 1
		return
	end
	local hi, lo = -9, 9
	for i, v in o.top do hi, lo = max(hi, v), min(lo, o.bottom[i]) end
	local mid, fit, n = (hi + lo) / 2, min(1, 0.32 / (hi - lo)), #o.top
	local function at(l, i) return self.axis.Position + V3(-((i - 1) / (n - 1) * LW - X0), (l[i] - mid) * fit, -0.194) * S end
	-- along the top to the tip, and back along the bottom to the handle
	local reach = clamp(k, 0, 1) * 2 * (n - 1)
	for _, m in self.marks do
		local when = if m.l == o.top then m.i else 2 * (n - 1) - m.i + 1
		m.p.Transparency = if when <= reach then 0.08 else 1
		if when <= reach and not m.set then
			m.set = true
			local a, b = at(m.l, m.i), at(m.l, m.i + 1)
			m.p.Size = V3(0.012 * S, 0.004 * S, (b - a).Magnitude + 0.006 * S)
			m.p.CFrame = M * CFrame.lookAt((a + b) / 2, b, V3(0, 0, -1))
		end
	end
	local e = min(reach, 2 * (n - 1))
	local l = if e < n - 1 then o.top else o.bottom
	local f = if e < n - 1 then e else 2 * (n - 1) - e
	local i = clamp(floor(f) + 1, 1, n - 1)
	local tip = at(l, i):Lerp(at(l, i + 1), f - (i - 1))
	local d = V3(-0.35, -0.55, -0.75).Unit
	self.stub.CFrame = M * CFrame.lookAt(tip + d * 0.1 * S, tip) * A(rad(90), 0, 0)
	self.stub.Transparency = if k >= 1 then 1 else 0
end
function Rig:bolt()
	if not self.arcs then
		self.arcs = {}
		for i = 1, 14 do self.arcs[i] = self:made({ color = C3(0.78, 0.88, 1) }) end
	end
	self.arc = 0.2
end
-- a shaving leaves the edge, grows while the foot pushes, then breaks off and falls
function Rig:peel(kind)
	if #self.curls >= 34 then
		local old = table.remove(self.curls, 1)
		for _, e in ipairs(old.t) do e.p:Destroy() end
	end
	local c = { t = self:clone(kind), kind = kind, k = 0.05, life = 0, on = true, spin = 0, r = self.rnd:NextNumber() }
	for _, e in ipairs(c.t) do e.p.Color = shade(self.color, 1.12 + 0.2 * c.r) end
	table.insert(self.curls, c)
	return c
end
local function veins(self, sim)
	local tr = sim.trick
	if not (tr.surge or tr.bolt) then return end
	if #self.veins == 0 then
		for i = 1, 60 do
			table.insert(self.veins, { p = self:made({ color = if tr.surge then C3(1, 0.42, 0.1) else C3(0.6, 0.78, 1) }), x = self.rnd:NextNumber(), a = self.rnd:NextNumber() * 6.28, l = 0.02 + 0.06 * self.rnd:NextNumber(), ph = self.rnd:NextNumber() * 6 })
		end
	end
	local S = self.S
	local glow = if tr.surge then clamp(0.35 + (sim.speed - 1) / tr.surge * 0.65, 0, 1) else (sim.hum or 0)
	for _, v in self.veins do
		local on = v.x > sim.x + 0.01 and glow * (0.75 + 0.25 * sin(self.clock * 9 + v.ph)) or 0
		v.p.Transparency = 1 - on
		if on > 0 then
			v.p.Size = V3(v.l, 0.004 + 0.006 * on, 0.012) * S
			self:put(v.p, CF(self:at(v.x) + self:sway(sim, v.x)) * A(-(self.angle + v.a), 0, 0) * CF(0, 0, R0 * 0.997 * S) * A(0, 0, 0.3 * sin(v.ph)))
		end
	end
end
function Rig:sway(sim, u) -- willow: the wood itself bends, exactly as far as the rules move the line
	local w = sim.trick.sway
	if not w or self.finish then return V3(0, 0, 0) end
	return UP * (w * sin(sim.t * 1.9 + u * 7 + sim.phase) * R0 * self.S)
end
local function stretch(self, t, a, b)
	local up = (a - b).Unit
	local z = V3(1, 0, 0):Cross(up).Unit
	for _, e in ipairs(t) do
		e.p.Size = V3(e.size.X, (a - b).Magnitude, e.size.Z)
		self:put(e.p, CFrame.fromMatrix((a + b) / 2, up:Cross(z), up, z))
	end
end
function Rig:draw(sim, dt, move)
	local S, out = self.S, self.out
	self.clock += dt
	table.clear(self.ps)
	table.clear(self.cfs)
	if self.home then self:slide(clamp(sim.x, 0, 1) - (if self.finish then 0.55 * smooth(self.finish / 1.1) else 0)) end -- at the end the wand is drawn back over the ramp to be looked at
	-- foot: down slowly, up fast. The pole turns the wood back
	local run = if self.finish then max(0, 1 - self.finish / 1.5) else 1
	local pace = (sim.speed or 1) * run
	if sim.t > 0 then self.beat = (self.beat or 0) + dt * pace / BEAT end
	local b = (self.beat or 0) % 1
	local k = if b < PUSH then smooth(b / PUSH) else 1 - smooth((b - PUSH) / (1 - PUSH))
	out.beat = sim.t > 0 and b < (self.last or 1) and pace > 0.05
	self.last = b
	out.push, out.k = b < PUSH and sim.t > 0, k
	local ang = -k * TURNS * 2 * pi
	if self.horse then
		if out.beat then self.turned = (self.turned or -1) + 1 end
		local go = if b < PUSH then 0 else smooth((b - PUSH - 0.08) / (1 - PUSH - 0.16))
		ang = -((self.turned or 0) + go) * 2 * pi / 5
		self.grip = if b < PUSH then smooth((PUSH - b) / 0.08) * smooth(b / 0.05) else 0 -- 1 = biting
		if sim.t == 0 then self.grip = 1 elseif self.finish then self.grip = 0 end
		if self.shave then -- the player's own pulls, not a foot keeping time
			b = 0.3
			self.turn = (self.turn or 0) + (sim.turns - (self.turn or 0)) * min(1, dt * 9)
			ang = -self.turn * 2 * pi / 5 - (if self.finish then self.finish * 0.7 else 0)
			local bite = if sim.pulling then 1 else 0
			self.held = (self.held or 0) + (bite - (self.held or 0)) * min(1, dt * 16)
			self.grip = self.held
			out.beat, out.push = sim.pulling and not self.was, sim.pulling
			self.was = sim.pulling
		end
	end
	if self.finish then -- it comes to rest with the worst slip looking at you
		local a = nil
		for _, c in self.cracks do if c.slip then a = -c.a end end
		if a then
			local d = (a - ang + pi) % (2 * pi) - pi
			ang += d * smooth(self.finish / 1.3)
		end
	end
	self.angle = -ang
	local kt = A(rad(-self.down * k), 0, 0)
	if self.horse then
		local open = self.arm.g:GetAttribute("Open")
		self:place(self.arm, self.arm.pivot * A(0, 0, rad(open * 0.5 * (1 - self.grip))), nil, true)
	else
	self:place(self.treadle, self.treadle.pivot * kt)
	local acc = CF()
	for i, g in self.pole do
		acc = acc * g.pivot * A(rad(-self.bend * k), 0, 0) * g.pivot:Inverse()
		self:place(g, acc * g.pivot)
	end
	stretch(self, self.cordUp, acc * self.tipUp, self.woodUp)
	stretch(self, self.cordDown, self.woodDown, self.treadle.pivot * kt * self.treadle.pivot:Inverse() * self.tie)
	end
	-- wood
	local spin = self.axis * A(ang, 0, 0)
	local x = sim.x
	local here = floor(x * N) + 1
	local shake = if sim.strain > 0.5 and not self.finish then (sim.strain - 0.5) * 0.02 * S else 0
	local jig = V3(0, sin(self.clock * 88), cos(self.clock * 71)) * shake
	local snap = nil
	if self.snapped then
		local q = smooth((self.finish or 0) / 0.35)
		snap = function(u, cf)
			local side = if u < self.snapped then -1 else 1
			local piv = CF(self:at(self.snapped) - V3(0, 0.02 * S, 0))
			return CF(0, -0.05 * S * q, 0) * piv * A(0, 0.05 * side * q, 0.17 * side * q) * piv:Inverse() * cf
		end
	end
	local function lay(u) -- the turning frame of the wood at u
		local cf = spin + self:sway(sim, u) + jig
		return if snap then snap(u, cf) else cf
	end
	if self.stock then for i, t in self.stock do self:place(t, lay(1) * CF(-((N + i - 0.5) / N * LW - X0) * S, 0, 0)) end
	else for _, t in self.ends do self:place(t, lay(if t.left then 0 else 1)) end end
	if self.shave then for i = 1, N do self.cuts[i] = sim.cut[i] end
	elseif here <= N and not self.finish then
		local off = if sim.trick.sway then sim.trick.sway * sin(sim.t * 1.9 + x * 7 + sim.phase) else 0
		for i = max(1, here - 2), here do self.cuts[i] = if i == here then max(0.06, sim.edge - off) else self.cuts[i] or max(0.06, sim.edge - off) end
	elseif self.finish then for i = 1, N do self.cuts[i] = self.cuts[i] or (i <= here and self.cuts[i - 1]) or nil end end
	local eye = self:eye(sim, 1.78)
	if self.billetOn then
		-- the slices wait inside the billet
		if self.stock then for _, t in self.stock do self:place(t, self.axis * CF(-(LW * 1.02 - X0) * S, 0, 0)) end else for _, t in self.ends do self:place(t, self.axis) end end
		for _, s in self.slice do
			s.up.Transparency, s.dn.Transparency = 1, 1
			for _, n in { "Raw", "Cut", "Paper" } do for _, e in ipairs(s[n]) do e.p.Transparency = 1 end end
			s.look = nil
		end
		move(self.ps, self.cfs)
		return
	end
	for i, s in self.slice do
		local u, c = s.u, self.cuts[i]
		local look = if c then (if c > 0.985 then "Raw" else "Cut") elseif sim:isPaper(u) then "Paper" else "Raw"
		if look ~= s.look then
			for _, n in { "Raw", "Cut", "Paper" } do for _, e in ipairs(s[n]) do e.p.Transparency = if n == look then seen(e.p) + (if sim.trick.ghost then 0.12 else 0) else 1 end end
			s.look = look
		end
		local cf = lay(u)
		for _, e in ipairs(s[look]) do
			if look == "Cut" then
				local a, d = self.cuts[i - 1] or c, self.cuts[i + 1] or c
				local w = if self.shave then c * 0.34 + (a + d) * 0.23 + ((self.cuts[i - 2] or a) + (self.cuts[i + 2] or d)) * 0.1 elseif i >= here - 1 and not self.finish then c else c * 0.6 + (a + d) * 0.2 -- the gouge's next pass takes the edge off a step
				e.p.Size = V3(e.size.X, e.size.Y * w, e.size.Z * w)
				if self.shave then -- rough wood is dull and dark; where the wand is reached the grain shows clean
					local left = clamp((c - sim.want[i]) / 0.3, 0, 1)
					local k = floor((1.16 - 0.4 * left + 0.035 * sin(i * 2.7)) * 40 + 0.5) / 40
					if s.k ~= k then
						s.k = k
						e.p.Color = shade(self.color, k)
					end
				end
			end
			self:put(e.p, cf * e.rel)
		end
		-- chalk: pulled towards the eye until it is clear of the stock, along the very line of sight, so that it reads true
		if c or self.finish then s.up.Transparency, s.dn.Transparency = 1, 1
		else
			local a = sim:lineAlpha(u)
			local y, y0, y1 = sim:line(u), sim:line(max(0, u - 0.5 / N)), sim:line(min(1, u + 0.5 / N))
			local mid = self:at(u) + jig
			local o2 = self:sway(sim, u):Dot(UP) / (R0 * S)
			for q, h in { y, 2 * o2 - y } do
				local rise = (y1 - y0) * R0 * (if q == 1 then 1 else -1) -- the strokes join up into one line
				local at = mid + UP * (h * R0 * S)
				local d = eye.Position - at
				local p = if q == 1 then s.up else s.dn
				self:put(p, (eye * CF()).Rotation * A(0, pi, 0) * A(0, 0, math.atan2(-rise, LW / N)) + (at + d.Unit * (R0 * 1.5 * S)))
				p.Size = V3(math.sqrt((LW / N) ^ 2 + rise ^ 2) * 1.02 * S, (if q == 1 then 0.017 else 0.009) * S, p.Size.Z)
				p.Transparency = if q == 1 then 1 - a * 0.97 else 1 - a * 0.4
			end
		end
	end
	for i, q in sim.knots do
		local t = self.knots[i]
		if not t then
			t = self:clone("knot")
			for _, e in ipairs(t) do e.p.Color = shade(self.color, 0.42) end
			self.knots[i] = t
		end
		local c = self.cuts[clamp(floor(q.x * N) + 1, 1, N)]
		self:place(t, lay(q.x) * CF(-(q.x * LW - X0) * S, 0, 0) * A(q.ph, 0, 0), if c then clamp(c * 0.93, 0.25, 0.95) else 1)
	end
	for _, c in self.cracks do
		local u = (c.i - 0.5) / N
		self:place(c.t, lay(u) * CF(-(u * LW - X0) * S, 0, 0) * A(if c.slip then c.a - 0.75 else 2.4, 0, 0), max(0.25, self.cuts[c.i] or 1) * 1.03)
	end
	-- the chisel leans on the rest and turns over it, as it does for a real turner
	local jx = if self.finish then 0 else sin(self.clock * 90) * (max(0, sim.strain - 0.5) * 0.02 + (sim.hum or 0) * 0.012) * S
	local tip = self:edge(clamp(x, 0, 1), sim.edge) + V3(jx, 0, 0)
	local away = if self.finish then smooth(self.finish / 0.6) else 0
	tip += V3(0, 0.12, -0.95) * (away * S)
	local rest = self.rest.pivot.Position
	local lean = V3(tip.X - 0.17 * S, rest.Y + 0.085 * S - 0.25 * away * S, rest.Z - 0.6 * away * S)
	local d = (lean - tip).Unit
	local zed = (V3(0, 1, 0) - d * d.Y).Unit
	if self.horse then
		-- the knife lies across the wood, its edge towards the tip, handle in the near hand. It rocks through each stroke and lifts a hair while the wood is turned
		local lift = (1 - self.grip) * (if self.shave then 0.11 else 0.03) * S
		local way = if self.shave then 1 else -1 -- drawn to the maker, or pushed away
		local fwd = V3(way, -0.22 - 0.1 * sin(b / PUSH * pi), 0).Unit
		local along = (V3(0.12, 0.34, 0.93) - fwd * V3(0.12, 0.34, 0.93):Dot(fwd)).Unit
		self:place(self.knife, CFrame.fromMatrix(tip + UP * lift + V3(-way * 0.07 * S, 0.012 * S, 0) - along * 0.12 * S, along, (-fwd):Cross(along), -fwd))
		d = V3(0.55, 0.62, -0.55).Unit
		zed = (V3(0, 1, 0) - d * d.Y).Unit
	else self:place(self.tool, CFrame.fromMatrix(tip + zed * (HOLLOW * S), d:Cross(zed), d, zed)) end
	out.tip, out.back = if self.M then self.M * tip else tip, d
	-- shavings
	local cutting = out.push and sim.edge < 0.965 and not sim.done and not self.finish
	local c = self.live
	if cutting and not c then
		local good = (sim.q or 0) > 0.9
		self.live = self:peel(if sim:isPaper(x) then "shaving_b" elseif good then (if self.rnd:NextNumber() < 0.6 then "shaving_c" else "shaving_a") else "shaving_b")
		if sim:isPaper(x) then for _, e in ipairs(self.live.t) do e.p.Color = C3(0.93, 0.9, 0.83) end end
	elseif c and (not cutting or c.life > (if self.shave then 9 elseif (sim.q or 0) > 0.9 then 1.2 else 0.28)) then
		c.on = false
		local m = self.M or CF() -- from here on it belongs to the world, not to the wood
		c.pos, c.vel = m * c.cf.Position, m.Rotation * (V3((c.r - 0.5) * 1.6, 1.0 + c.r, -1.3 - c.r) * S)
		c.rot = m.Rotation * c.cf.Rotation
		self.live = nil
	end
	out.peel = self.live and self.live.life
	for _, q in self.curls do
		q.life += dt
		if q.on then
			q.k = min(0.62, 0.08 + q.life * 0.75 * (0.6 + (1 - sim.edge) * 0.9))
			q.spin += dt * 9
			-- it runs up the flute towards the hand, winding as it goes
			q.cf = CFrame.fromMatrix(tip + d * (0.05 + 0.4 * q.k) * S + zed * (0.035 + 0.05 * q.k) * S, d, zed, d:Cross(zed)) * A(q.spin, 0, 0.35)
			self:place(q.t, q.cf, q.k)
		elseif not q.still then
			q.vel += V3(0, -9.5, 0) * S * dt
			q.vel *= 1 - 1.6 * dt
			q.pos += q.vel * dt
			q.rot = q.rot * A(5 * dt, 3 * dt * (q.r - 0.3), 4 * dt)
			local lz = (q.pos.Z - self.axis.Position.Z) / S
			local ground = if self.home then self.home.Y - 2.58 * S else self.axis.Position.Y - (if lz > -0.5 then 1.13 else 4.08) * S
			if q.pos.Y < ground and q.vel.Y < 0 then
				q.still = true
				q.pos = V3(q.pos.X, ground, q.pos.Z)
				q.rot = A(0, q.r * 6, 0)
			end
			self:place(q.t, q.rot + q.pos, q.k, true)
		end
	end
	veins(self, sim)
	if self.arcs then
		self.arc = max(0, (self.arc or 0) - dt)
		local a = tip
		for i, p in self.arcs do
			if i == 8 then a = tip end
			local e = a + V3((self.rnd:NextNumber() - 0.5) * 0.16 + (if i < 8 then 0.05 else -0.07), 0.05 + 0.05 * self.rnd:NextNumber(), 0.03 * (self.rnd:NextNumber() - 0.6)) * S
			p.Transparency = if self.arc > 0 then 0.05 else 1
			p.Size = V3(0.007 * S, 0.007 * S, (e - a).Magnitude * 1.05)
			if self.arc > 0 then self:put(p, CFrame.lookAt((a + e) / 2, e)) end
			a = e
		end
	end
	move(self.ps, self.cfs)
end
function Rig:restore() for i = #self.undo, 1, -1 do self.undo[i]() end self.undo = {} end
return Rig
