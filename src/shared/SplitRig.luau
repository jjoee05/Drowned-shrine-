--!nonstrict
-- Moves the stump, the log and the axe of world/Bench.luau (group Split) for a SplitSim. Used by UI/Split in the game and tools/bench_pose for pictures. Owner: bench. It decides nothing.
--   local rig = Rig.bind(map, { folder, color?, step?, random? })   rig:blow(q) on a blow   rig:draw(sim, dt, move)   rig:camera(aspect) → CFrame, fov   rig:restore()
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, min, max, clamp, rad = math.sin, math.min, math.max, math.clamp, math.rad
local Rig = {}
Rig.__index = Rig
local TOP = 1.15
local function smooth(t) t = clamp(t, 0, 1) return t * t * (3 - 2 * t) end
function Rig.bind(map, o)
	local self = setmetatable({ map = map, S = map:GetAttribute("Scale") or 4, folder = o.folder, undo = {}, chips = {}, clock = 0, jolt = 0, gone = 0, rnd = Random and Random.new(3) or o.random, ps = {}, cfs = {} }, Rig)
	local function find(n) return map:FindFirstChild(n, true) end
	local g = find("Split")
	self.home = g:GetAttribute("Pivot")
	local function grab(m, show)
		local t = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local was = { p.CFrame, p.Transparency, p.Color }
				table.insert(self.undo, function() p.CFrame, p.Transparency, p.Color = was[1], was[2], was[3] end)
				if show then p.Transparency = p:GetAttribute("Shown") or 0 end
				table.insert(t, { p = p, rel = m:GetAttribute("Origin"):ToObjectSpace(p.CFrame), size = p.Size })
			end
		end
		return t
	end
	self.a, self.b, self.axe = grab(g.LogA, true), grab(g.LogB, true), grab(g.Axe, true)
	self.sticks = {}
	for i = 1, 3 do self.sticks[i] = grab(g["Riven" .. i], false) end
	local function away(n) for _, p in find(n):GetDescendants() do if p:IsA("BasePart") then local w = p.Transparency table.insert(self.undo, function() p.Transparency = w end) p.Transparency = 1 end end end
	away("Knife")
	away("Candle")
	if o.step then for _, q in map:GetChildren() do if (q:GetAttribute("Step") or 0) > o.step then away(q.Name) end end end
	-- the morning: low light from the maker's left, no lamp needed
	local key, at = find("KeyLight"), self.home * CF(0.5 * self.S, 2.5 * self.S, 1.25 * self.S)
	if key and key:IsA("BasePart") then
		local w = key.CFrame
		table.insert(self.undo, function() key.CFrame = w end)
		key.CFrame = CF(at.Position)
		local l = key:FindFirstChildWhichIsA("Light", true)
		if l then
			local b, r, c = l.Brightness, l.Range, l.Color
			table.insert(self.undo, function() l.Brightness, l.Range, l.Color = b, r, c end)
			l.Brightness, l.Range, l.Color = 2.1, 40, Color3.fromRGB(255, 226, 190)
		end
	end
	self.spawn = find("Spawn")
	return self
end
function Rig:put(t, cf) for _, e in ipairs(t) do table.insert(self.ps, e.p) table.insert(self.cfs, cf * e.rel) end end
function Rig:blow(q)
	self.jolt = 0.6 + 0.4 * q
	for i = 1, 3 + math.floor(q * 5) do
		local src = self.spawn:FindFirstChild(if i % 2 == 0 then "Prop_bench_chip_a" else "Prop_bench_chip_c", true)
		local m = src:Clone()
		m.Parent = self.folder
		local r = function() return self.rnd:NextNumber() - 0.5 end
		local c = { m = m, t = {}, pos = (self.home * CF(r() * 0.4 * self.S, TOP * self.S, self.aim * self.S)).Position, v = V3(r() * 5, 3 + 3 * self.rnd:NextNumber(), r() * 5) * self.S * 0.55, w = V3(r(), r(), r()) * 14, rot = A(r() * 6, r() * 6, 0) }
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 0 table.insert(c.t, { p = p, rel = src:GetAttribute("Origin"):ToObjectSpace(p.CFrame) }) end end
		table.insert(self.chips, c)
	end
	while #self.chips > 40 do table.remove(self.chips, 1).m:Destroy() end
end
function Rig:camera(aspect)
	local S = self.S
	local far = 2.6 * max(1, 1.5 / aspect)
	local from = self.home * V3(far * 0.72 * S, (TOP + far * 0.58) * S, far * 0.42 * S)
	return CFrame.lookAt(from, self.home * V3(-0.05 * S, (TOP - 0.2) * S, 0)), 46
end
function Rig:draw(sim, dt, move)
	local S = self.S
	self.clock += dt
	self.aim = sim.aim
	self.jolt *= math.exp(-dt * 11)
	table.clear(self.ps)
	table.clear(self.cfs)
	self.shown = (self.shown or 0) + (sim.open - (self.shown or 0)) * min(1, dt * 22)
	if sim.state == "split" then self.gone += dt end
	-- the halves lean apart on their outer edges as the crack opens, then fall
	local fall = smooth(self.gone / 0.45) ^ 2
	local lean = rad(0.9) + rad(5.5) * self.shown + rad(74) * fall
	local shiver = 0.012 * S * self.jolt * sin(self.clock * 95)
	for i, t in { self.a, self.b } do
		local s = if i == 1 then 1 else -1
		local foot = CF(shiver, 0, (sim.crack + s * 0.3) * S)
		self:put(t, self.home * foot * A(s * lean, 0, 0) * CF(0, 0, -s * 0.3 * S))
	end
	-- the axe: laid on the wood to take aim, swung up, down, stuck, worked loose
	local up, tilt = 0, 0
	if sim.state == "aim" then
		local k = clamp(sim.at / 0.3, 0, 1)
		if #sim.blows > 0 then up, tilt = -0.12 * (1 - smooth(k)) + 0.16 * sin(k * 3.1416), rad(9) * sin(k * 3.1416) end
	elseif sim.state == "fall" then
		local k = clamp(sim.at / 0.36, 0, 1)
		local r = if k < 0.62 then smooth(k / 0.62) else 1 - ((k - 0.62) / 0.38) ^ 2 -- a slow lift, a fast fall
		up, tilt = 0.62 * r, rad(34) * r
	else up, tilt = -0.12 - 0.1 * sim.open, 0 end
	local side = if sim.state == "split" then smooth(self.gone / 0.5) else 0 -- set down out of the way
	up += 0.5 * side
	self:put(self.axe, self.home * CF(0, (TOP + up) * S, (sim.aim - 3 * side) * S) * A(0, 0, tilt) * A(rad(4) * self.jolt * sin(self.clock * 70), 0, 0))
	-- the lengths that came out of it
	for i, t in self.sticks do
		local on = sim.state == "split" and i <= (sim.n or 0)
		for _, e in ipairs(t) do e.p.Transparency = if on then 0 else 1 end
		if on then
			local k = smooth((self.gone - 0.12 * i) / 0.5)
			self:put(t, self.home * CF((0.1 + 0.05 * i) * S, (0.35 + 0.5 * sin(k * 3.1416) - 0.25 * k) * S, (i - ((sim.n or 1) + 1) / 2) * 0.27 * k * S) * A(0, 0.12 * (i - 2) * k, rad(80) * (1 - k)))
		end
	end
	for _, c in self.chips do
		if not c.still then
			c.v += V3(0, -32, 0) * dt
			c.pos += c.v * dt
			c.rot = c.rot * A(c.w.X * dt, c.w.Y * dt, c.w.Z * dt)
			local floor = self.home.Y - 1.31 * S
			if c.pos.Y < floor then c.pos, c.still, c.rot = V3(c.pos.X, floor, c.pos.Z), true, A(0, c.w.Y, 0) end
			self:put(c.t, c.rot + c.pos)
		end
	end
	move(self.ps, self.cfs)
end
function Rig:restore() for i = #self.undo, 1, -1 do self.undo[i]() end self.undo = {} end
return Rig
