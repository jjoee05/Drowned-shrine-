--!strict
-- BIND, the maths (pure; tested in tools/tests/ui_craft.luau). Owner: panels.
-- Trace the rune (a polyline in a 0..1 square, y down) while a fuse burns along it behind you. Accuracy, an even flow, and staying ahead of the fuse.
-- step(dt, input): stick {x, y (up +)} moves the nib; pointer {px, py, down} puts the nib under the finger. Events: node, combo, lost, fade, caught, lift, done.
local Bind = {}
Bind.__index = Bind
export type Pt = { number }
local function resample(g: { Pt }, step: number): ({ Pt }, { number }, number)
	local out, nodes, len = { { g[1][1], g[1][2] } }, { 1 }, 0
	for i = 2, #g do
		local a, b = g[i - 1], g[i]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local l = math.sqrt(dx * dx + dy * dy)
		local n = math.max(1, math.floor(l / step + 0.5))
		for j = 1, n do table.insert(out, { a[1] + dx * j / n, a[2] + dy * j / n }) end
		len += l
		table.insert(nodes, #out)
	end
	return out, nodes, len
end
Bind.resample = resample
-- p = {glyph, tier, seed, assist, skill, temper = -1..1 of the core (wild ones shake your hand), pointer = bool}
function Bind.new(p: any)
	local d = math.clamp(((p.tier or 1) - 1) / 5, 0, 1)
	local pts, nodes, len = resample(p.glyph, 0.012)
	local assist = p.assist or 0
	local pace = 0.27 + 0.1 * d -- units a second the fuse covers
	return setmetatable({
		pts = pts, nodes = nodes, len = len, n = #pts, i = 1, x = pts[1][1], y = pts[1][2], d = d, tol = (0.055 - 0.017 * d) * (1 + assist * 0.7 + (p.skill or 0) * 1.5), assist = assist,
		fuse = 0, fuseWait = 1.5 + assist * 0.8, pace = pace * (1 - assist * 0.3) * (1 - (p.skill or 0) * 0.8), shake = math.max(0, p.temper or 0) * 0.2 * (1 - assist * 0.6), t = 0, vx = 0, vy = 0,
		acc = 0, accN = 0, lit = 0, dark = 0, flowGood = 0, flowAll = 0, spd = 0, nextNode = 2, combo = 0, best = 0, done = false, finished = false, down = false, dev = 0, trail = {}, quality = table.create(#pts, 0), started = false,
	}, Bind) :: any
end
local function dist(ax: number, ay: number, bx: number, by: number): number return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
function Bind.step(self: any, dt: number, input: any): { any }
	local ev = {}
	if self.done then return ev end
	self.t += dt
	local ox, oy = self.x, self.y
	local inking = true
	if input.px then
		if not input.down then
			if self.down and self.started then table.insert(ev, { kind = "lift" }) end
			self.down = false
			inking = false
		else
			local dx, dy = input.px - self.x, input.py - self.y
			local l = math.sqrt(dx * dx + dy * dy)
			if not self.down then -- pen touches the paper: must begin near where the ink stopped
				self.down = l < 0.16 or dist(input.px, input.py, self.pts[self.i][1], self.pts[self.i][2]) < 0.16
				if self.down then self.x, self.y = input.px, input.py end
				ox, oy = self.x, self.y
			else
				local m = math.min(l, 1.7 * dt)
				if l > 1e-4 then self.x, self.y = self.x + dx / l * m, self.y + dy / l * m end
			end
			inking = self.down
		end
	else
		local ix, iy = input.x or 0, -(input.y or 0)
		local l = math.sqrt(ix * ix + iy * iy)
		if l > 1 then ix, iy = ix / l, iy / l end
		local vmax = 0.52 + 0.13 * self.d
		self.vx += (ix * vmax - self.vx) * math.min(1, dt * 15)
		self.vy += (iy * vmax - self.vy) * math.min(1, dt * 15)
		self.x += self.vx * dt
		self.y += self.vy * dt
		-- a groove in the wood: the nib settles gently towards the line (more with assist)
		local c = self.pts[self.i]
		local g = math.min(1, dt * (1.6 + self.assist * 5)) * math.min(1, l * 2)
		local near, nd = c, 9
		for j = self.i, math.min(self.n, self.i + 9) do
			local q = self.pts[j]
			local dd = dist(q[1], q[2], self.x, self.y)
			if dd < nd then near, nd = q, dd end
		end
		if nd < 0.12 then
			self.x += (near[1] - self.x) * g
			self.y += (near[2] - self.y) * g
		end
	end
	if self.shake > 0 and inking then
		self.x += math.sin(self.t * 23) * self.shake * dt * 0.7
		self.y += math.cos(self.t * 19) * self.shake * dt * 0.7
	end
	self.x, self.y = math.clamp(self.x, -0.05, 1.05), math.clamp(self.y, -0.05, 1.05)
	local moved = dist(ox, oy, self.x, self.y)
	-- progress: the furthest point of the path the nib has honestly reached (small window: corners cannot be cut)
	if inking then
		local bestJ, bd = nil, self.tol * 2.3
		for j = self.i, math.min(self.n, self.i + 9) do
			local q = self.pts[j]
			local dd = dist(q[1], q[2], self.x, self.y)
			if dd <= bd then bestJ, bd = j, dd end
		end
		local c = self.pts[self.i]
		self.dev = if bestJ then bd else dist(c[1], c[2], self.x, self.y)
		if bestJ and bestJ > self.i then
			local a = bd / self.tol
			local q = if a < 0.34 then 1 elseif a < 1 then 1 - (a - 0.34) / 0.66 * 0.34 else math.max(0.1, 0.7 - (a - 1) * 0.5)
			local ahead = bestJ / self.n > self.fuse
			for j = self.i + 1, bestJ do
				self.acc += q
				self.accN += 1
				self.quality[j] = if ahead then q else q * 0.4
				if ahead then self.lit += 1 else self.dark += 1 end
			end
			self.i = bestJ
			self.started = true
			while self.nextNode <= #self.nodes and self.i >= self.nodes[self.nextNode] do
				local clean = a < 0.8
				if clean then
					self.combo += 1
					self.best = math.max(self.best, self.combo)
				else
					self.combo = 0
				end
				local pt = self.pts[self.nodes[self.nextNode]]
				table.insert(ev, { kind = "node", clean = clean, n = self.combo, x = pt[1], y = pt[2] })
				self.nextNode += 1
			end
		end
	end
	-- flow: an even hand, neither stopping nor rushing
	if self.started then
		self.spd += (moved / math.max(dt, 1e-3) - self.spd) * math.min(1, dt * 7)
		local want = self.pace * 1.3
		self.flowAll += dt
		if self.spd > want * 0.42 and self.spd < want * 2.1 then self.flowGood += dt end
	end
	-- the fuse
	self.fuseWait -= dt
	local was = self.fuse
	if self.fuseWait <= 0 then self.fuse = self.fuse + dt * self.pace / self.len end
	local at = self.i / self.n
	if self.fuse >= at and was < at and not self.isCaught then
		self.isCaught = true
		self.combo = 0
		table.insert(ev, { kind = "caught" })
	elseif self.isCaught and at > self.fuse + 0.02 then
		self.isCaught = false
		table.insert(ev, { kind = "escaped" })
	end
	if self.i >= self.n then
		self.done, self.finished = true, true
		table.insert(ev, { kind = "done" })
	elseif self.fuse > 1.32 then
		self.done = true
		table.insert(ev, { kind = "fade" })
		table.insert(ev, { kind = "done" })
	end
	return ev
end
function Bind.jolt(self: any, amount: number) self.x += amount * 0.35 end
function Bind.score(self: any): number
	if self.accN == 0 then return 0 end
	local acc = self.acc / self.accN
	local glow = self.lit / (self.lit + self.dark)
	local flow = if self.flowAll > 0 then self.flowGood / self.flowAll else 0
	local s = 0.6 * acc + 0.2 * flow + 0.2 * glow
	return math.clamp(s * 1.04, 0, 1) * (if self.finished then 1 else (self.i / self.n) ^ 1.3 * 0.8)
end
return Bind
