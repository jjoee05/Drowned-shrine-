--!nonstrict
-- CARVING, the show (pure: no parts, no services; the same file runs in the game and in the review films). Owner: carve.
-- CarveSim decides how well the wand is cut. This decides what that LOOKS like on the live bench (world/Bench.luau): the foot, the pole, the turning wood, the chisel, the shaving that grows
-- while the cut is clean and snaps when it is not, the camera, the sounds.
--   local show = Show.new(stage, sim, { quick = bool, calm = bool, seed = n, outline = {49 numbers} })      stage: see BenchRig.bind().stage
--   show:step(dt, live) → events { kind = "sound"|"fx"|"shake"|"rumble"|"act", ... }     live = the player is cutting now (false behind the teaching card)
--   show:event(e)       every event CarveSim returns, as it happens
--   show:slip(kind, u)  "gouge" | "crack" | "chatter": leave its mark in the wood at u (cracks draw themselves)
--   show.out            what BenchRig draws
--   show.act            "arrive" → "work" → "finish" → "done"
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, clamp, exp, rad, floor, sqrt, abs = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.exp, math.rad, math.floor, math.sqrt, math.abs
local Show = {}
Show.__index = Show
Show.SEG = 34 -- pieces in one shaving
Show.CURLS = 5
Show.N = 64
-- sizes and speeds in life-size studs; the bench is built Scale times bigger
Show.FX = {
	dust = { tex = "smoke", color = "#e0c08e", color2 = "#a58255", size = { 0.02, 0.07, 0.13 }, life = { 0.5, 1.3 }, speed = { 0.2, 0.7 }, spread = 32, accel = { 0, -0.25, 0 }, drag = 1.6, glow = 0, fade = 0.72 },
	crumb = { tex = "spark", color = "#f0d3a0", color2 = "#b98d5a", size = { 0.012, 0.01, 0.006 }, life = { 0.35, 0.8 }, speed = { 0.8, 2.4 }, spread = 42, accel = { 0, -5, 0 }, drag = 0.6, glow = 0, fade = 0 },
	splinter = { tex = "spark", color = "#f3dcb0", color2 = "#8c6238", size = { 0.03, 0.024, 0.01 }, life = { 0.4, 1.0 }, speed = { 1.6, 4.6 }, spread = 60, accel = { 0, -6, 0 }, drag = 0.7, glow = 0, fade = 0 },
	puff = { tex = "smoke", color = "#e6cda0", color2 = "#b99a6c", size = { 0.05, 0.22, 0.42 }, life = { 0.6, 1.5 }, speed = { 0.7, 2.0 }, spread = 46, accel = { 0.1, 0.1, 0 }, drag = 2.2, glow = 0, fade = 0.6 },
	gleam = { tex = "spark", color = "#fff4cf", color2 = "#ffcf7a", size = { 0.0, 0.03, 0 }, life = { 0.4, 1.0 }, speed = { 0.1, 0.5 }, spread = 180, accel = { 0, 0.15, 0 }, drag = 1.4, glow = 1 },
	storm = { tex = "spark", color = "#e6efff", color2 = "#7fa2ff", size = { 0.03, 0.02, 0 }, life = { 0.12, 0.4 }, speed = { 1.4, 5.0 }, spread = 90, accel = { 0, -1.5, 0 }, drag = 2.2, glow = 1 },
	ember = { tex = "spark", color = "#ffb04a", color2 = "#e8420c", size = { 0.016, 0.014, 0 }, life = { 0.6, 1.5 }, speed = { 0.3, 1.2 }, spread = 50, accel = { 0, 0.5, 0 }, drag = 1.0, glow = 1 },
	wisp = { tex = "smoke", color = "#dfeaf2", color2 = "#9fb6cc", size = { 0.03, 0.1, 0.16 }, life = { 0.8, 1.8 }, speed = { 0.1, 0.4 }, spread = 40, accel = { 0, 0.35, 0 }, drag = 1, glow = 0.1, fade = 0.78 },
}
Show.STROKE = 0.82 -- seconds for the foot to go down and the pole to pull back up
Show.DOWN = 0.6
Show.TURNS = 2.5
Show.PITCH = 30 -- degrees the working camera looks down: the chalk line and the beads face it
local function smooth(t) t = clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function outBack(t) t = clamp(t, 0, 1) - 1 return 1 + 2.4 * t * t * t + 1.4 * t * t end
local function spring(s, want, k, d, dt)
	s.v += ((want - s.x) * k - s.v * d) * dt
	s.x += s.v * dt
	return s.x
end
function Show.new(stage, sim, o)
	o = o or {}
	local self = setmetatable({ stage = stage, sim = sim, o = o, S = stage.S, act = "arrive", at = 0, t = 0, ev = {}, phase = 0, speed = 0, nodes = { [0] = 1 }, marks = {}, cracks = {}, curls = {}, flow = {}, slips = {} }, Show)
	local s = o.seed or 5
	self.r = function(a, b) s = (s * 48271 + 11) % 2147483647 return a + (b - a) * s / 2147483647 end
	self.toolOut, self.lift, self.tilt, self.lampA, self.lampB, self.wood = { x = 1, v = 0 }, { x = 0, v = 0 }, { x = 0, v = 0 }, { x = 0, v = 0 }, { x = 0, v = 0 }, { x = 0, v = 0 }
	self.over = 0
	self.lead, self.lean, self.long, self.good, self.flash, self.chalk, self.gleam = 0, 0, 0, 0, 0, 0, 0
	for i = 1, Show.CURLS do self.curls[i] = { state = "off", len = 0, segs = table.create(Show.SEG, CF(0, -999, 0)), n = 0, wide = 1 } end
	self.cur = 1
	self.face = stage.axis * A(rad(Show.PITCH), 0, 0) -- the wood's axis, turned so that -Z faces the working camera and +Y is the top edge it sees
	self.out = { a = 0, tread = 0, pole = 0, tool = CF(), toolOn = 0, lampX = 0, lampZ = 0, chalk = 0, bead = nil, camera = nil, fov = 40, flash = 0, broke = 0, curls = self.curls }
	self:frame(0)
	return self
end
function Show.say(self, e) table.insert(self.ev, e) end
function Show.sound(self, name, vol, pitch) self:say({ kind = "sound", name = name, vol = vol or 1, pitch = pitch or 1 }) end
function Show.fx(self, name, at, n) self:say({ kind = "fx", name = name, at = at, n = n }) end
function Show.go(self, act)
	self.act, self.at = act, 0
	self:say({ kind = "act", name = act })
end
-- point on the axis at u = 0..1 along the wand
function Show.along(self, u) return self.stage.axis * CF((1.4 - u * 3.2) * self.S, 0, 0) end
function Show.cutPoint(self, u, edge) return self.stage.touch + V3(-u * self.stage.L, 0, 0) + self.stage.inn * (1 - edge) * self.stage.R end

-- ── the shaving ──────────────────────────────────────────────────────────────────────────────────────────────────
-- it leaves the edge towards the turner, rides up the chisel's face and curls back over itself; the oldest end is curled tightest
function Show.shape(self, c, root)
	local S = self.S
	local n = max(2, min(Show.SEG, math.ceil(c.len / 0.05)))
	local step = c.len / n * S
	local side = V3(1, 0, 0)
	local dir = -self.stage.inn
	local p = root
	c.n, c.step = n, step
	local h = 0
	for i = 1, n do
		local k = (i - 0.5) / n
		local bend = (2.0 + 8.2 * k * min(1, 0.25 + c.len / 0.45) + 0.35 * sin(self.t * 13 - i * 0.4)) * (step / S) * c.curl -- radians in this piece: a slow bow at the edge, a tight coil at the old end
		h += bend
		local d = CFrame.fromAxisAngle(side, h):VectorToWorldSpace(dir)
		local q = p + d * step + side * (step * 0.3 * c.lean)
		local mid = (p + q) / 2
		c.segs[i] = CFrame.lookAt(mid, q, CFrame.fromAxisAngle(side, h + pi / 2):VectorToWorldSpace(dir))
		p = q
	end
end
function Show.snap(self, hard)
	local c = self.curls[self.cur]
	if c.state ~= "grow" then return end
	if c.len < 0.12 then c.state = "off" c.n = 0 return end
	local mid = c.segs[max(1, math.ceil(c.n * 0.6))].Position
	c.state, c.t, c.at = "fall", 0, CF(mid)
	c.rel = {}
	for i = 1, c.n do c.rel[i] = c.at:ToObjectSpace(c.segs[i]) end
	local S, r = self.S, self.r
	c.v = V3(r(-0.5, 0.5), if hard then r(1.2, 2.2) else r(0.1, 0.5), if hard then r(-1.6, -0.9) else r(-0.55, -0.15)) * S
	c.w = V3(r(-3, 3), r(-2, 2), r(-2, 2)) * (if hard then 2 else 0.8)
	self:sound(if hard then "shaving_snap" else "shaving_drop", if hard then 0.7 else 0.35, r(0.9, 1.15))
	self.cur = self.cur % Show.CURLS + 1
	local n = self.curls[self.cur]
	n.state, n.len, n.n = "off", 0, 0
end
function Show.curlStep(self, dt, cutting)
	local sim, S = self.sim, self.S
	local c = self.curls[self.cur]
	if cutting > 0.05 and sim.edge < 0.97 then
		if c.state ~= "grow" then
			c.state, c.len, c.curl, c.lean, c.wide = "grow", 0.03, self.r(0.85, 1.15), self.r(0.5, 1.4), 0.4
		end
		local q = sim.q or 1
		c.len += dt * cutting * (0.35 + 0.95 * q)
		c.wide += ((0.45 + 0.75 * q) - c.wide) * min(1, dt * 6)
		self.long = max(self.long, c.len)
	end
	if c.state == "grow" then
		local top = 0.75 + 0.16 * min(6, sim.combo or 0) -- the longer you keep it clean, the longer it hangs on
		if c.len > top then self:snap(false) else self:shape(c, self.out.bite) end
	end
	for _, q in self.curls do
		if q.state == "fall" then
			q.t += dt
			q.v += V3(0, -3.4 * S, 0) * dt
			q.v *= exp(-dt * 1.5) -- light as air
			local p = q.at.Position + q.v * dt
			local w = q.w * dt
			local turn = A(w.X, w.Y, w.Z)
			local ground = if p.Z > self.stage.edge.Z then self.stage.top.Y else self.stage.floor.Y
			local rest = ground + 0.09 * S
			if p.Y < rest and q.v.Y < 0 then
				p = V3(p.X, rest, p.Z)
				q.v = V3(q.v.X * 0.45, -q.v.Y * 0.18, q.v.Z * 0.45)
				q.w *= 0.4
				if q.v.Magnitude < 0.35 * S or q.t > 3 then q.state = "lie" end
			end
			q.at = CF(p) * turn * (q.at - q.at.Position)
			for i = 1, q.n do q.segs[i] = q.at * q.rel[i] end
		end
	end
end

-- ── what CarveSim tells us ───────────────────────────────────────────────────────────────────────────────────────
function Show.event(self, e)
	local sim, at = self.sim, self.out.bite
	local k = if self.o.calm then 0.3 else 1
	if e.kind == "knot" then
		self:snap(true)
		self:fx("splinter", CF(at), 26) self:fx("dust", CF(at), 10)
		self:sound("knot") self:sound("chatter", 0.8)
		self:say({ kind = "shake", amount = 0.16 * k, seconds = 0.4 })
		self:say({ kind = "rumble", low = 0.8, high = 0.6, seconds = 0.25 })
		self.toolOut.v += 5
		self.wood.v += 3
		self.lampA.v += 0.9 * k self.lampB.v += 0.5 * k
	elseif e.kind == "shaved" then
		self:fx("gleam", CF(at), 16)
		self:sound("shaved")
	elseif e.kind == "crack" then
		self:snap(true)
		table.insert(self.cracks, { u = sim.x, a = self.out.a, t = 0 })
		self:fx("splinter", CF(at), 40) self:fx("puff", CF(at), 12)
		self:sound("crack")
		self:say({ kind = "shake", amount = 0.3 * k, seconds = 0.55 })
		self:say({ kind = "rumble", low = 1, high = 0.8, seconds = 0.35 })
		self.wood.v += 6
		self.lampA.v += 1.6 * k
	elseif e.kind == "broken" then
		self.brokeAt = 0
		self.brokeU = clamp(sim.x, 0.15, 0.85)
	elseif e.kind == "bolt" then
		self.flash = 1
		self:fx("storm", CF(at), 34)
		self:sound("bolt")
		self:say({ kind = "shake", amount = 0.2 * k, seconds = 0.3 })
		self.wood.v += 4
	elseif e.kind == "combo" then
		if e.n % 3 == 0 then self:fx("gleam", CF(at), 8 + e.n) end
	elseif e.kind == "lost" then self:snap(false)
	elseif e.kind == "warn" then self:sound("strain")
	elseif e.kind == "saved" then self:sound("ease") end
end

-- ── the camera ───────────────────────────────────────────────────────────────────────────────────────────────────
function Show.workCamera(self)
	local S = self.S
	local ahead = 0.42 -- the wood still to come takes the larger half of the picture
	local at = self:along(clamp(self.lead, -0.02, 1)).Position + V3(-ahead * S, 0.03 * S, 0)
	local d = 2.02 - 0.16 * self.lean
	local p = rad(Show.PITCH)
	return CFrame.lookAt(at + V3(0.16, sin(p) * d, -cos(p) * d) * S, at), 40
end
function Show.frameOf(self, name)
	local S = self.S
	if name == "wide" then return self.stage.wide, self.stage.wideFov end
	local mid = self:along(0.5).Position
	-- the reveal: low along the wand, tip to handle
	local k = smooth((self.over - 0.25) / 2.1)
	local u = 0.86 - 0.62 * k
	local a = self:along(u).Position
	return CFrame.lookAt(a + V3(-0.62 + 0.5 * k, 0.3 + 0.12 * k, -0.98 - 0.75 * k) * S, self:along(u - 0.1 * (1 - k)).Position:Lerp(mid, k)), 38
end
function Show.shoot(self, dt)
	local cf, fov
	local w, wf = self:workCamera()
	if self.act == "arrive" then
		local a, af = self:frameOf("wide")
		local k = smooth(self.at / self.len)
		local from = if self.o.quick then 0.72 else 0.2 + 0.05 * self.at
		local q = from + (1 - from) * k
		cf, fov = a:Lerp(w, q), af + (wf - af) * q
	elseif self.act == "work" then cf, fov = w, wf
	elseif self.brokeAt then cf, fov = w, wf
	else
		local r, rf = self:frameOf("reveal")
		local q = smooth(self.over / 0.7)
		cf, fov = w:Lerp(r, q), wf + (rf - wf) * q
	end
	local n = if self.o.calm then 0.25 else 1
	-- a hand-held breath, and a tremble when the wood is about to give
	local tr = max(0, (self.sim.strain or 0) - 0.55) * 0.012 * n
	cf *= A(0.0016 * sin(self.t * 0.9) * n + tr * sin(self.t * 47), 0.0019 * sin(self.t * 0.7 + 1) * n + tr * sin(self.t * 53), 0)
	self.out.camera, self.out.fov = cf, fov
end

-- ── one frame ────────────────────────────────────────────────────────────────────────────────────────────────────
function Show.frame(self, dt, live)
	local sim, out, S = self.sim, self.out, self.S
	self.len = if self.o.quick then 1.5 else 3.7
	-- the foot and the pole. The wood turns towards the turner on the way down (that is the cut) and unwinds on the way up
	local want = if self.act == "done" or self.brokeAt then 0 elseif self.act == "finish" then max(0, 1 - self.at / 0.5) else (0.9 + 0.15 * (sim.speed or 1))
	self.over = if self.act == "finish" or self.act == "done" then (self.over or 0) + dt else 0 -- seconds since the last cut: the closing shot does not start again when the bench takes over
	self.speed += (want - self.speed) * min(1, dt * 5)
	local before = self.phase
	self.phase = (self.phase + dt / Show.STROKE * self.speed) % 1
	if self.phase < before then self:sound("treadle", 0.55, self.r(0.94, 1.06)) elseif before < Show.DOWN and self.phase >= Show.DOWN then self:sound("pole", 0.4, self.r(0.94, 1.06)) end
	local ph, td = self.phase, 0
	if ph < Show.DOWN then td = smooth(ph / Show.DOWN) else td = 1 - smooth((ph - Show.DOWN) / (1 - Show.DOWN)) end
	if self.act == "finish" or self.act == "done" then self.restK = min(1, (self.restK or 0) + dt * 1.4) td *= 1 - smooth(self.restK) end
	local cut = if ph < Show.DOWN then sin(ph / Show.DOWN * pi) else 0
	out.tread, out.pole = td, td
	out.a = -Show.TURNS * 2 * pi * td
	-- the chalk is drawn on as the camera arrives
	self.chalk = if self.act == "arrive" then smooth((self.at / self.len - 0.12) / 0.36) * 1.05 else max(self.chalk, 1.05)
	out.chalk = self.chalk
	-- CHOOSE: first the whole shape out of the book, held for a breath; then it slides into the line to follow
	out.morph = if self.act == "arrive" and self.o.outline then smooth((self.at / self.len - 0.66) / 0.24) else 1
	-- where the cut has got to
	local x = clamp(sim.x, 0, 1)
	local e = sim.edge
	if live and not sim.done then
		local here = clamp(floor(x * Show.N) + 1, 1, Show.N)
		-- the radius left behind at each 1/64 of the wand, read off exactly where the chisel passed it
		local x0, e0 = self.px or 0, self.pe or 1
		for i = (self.last or 0) + 1, floor(x * Show.N) do
			local u = i / Show.N
			self.nodes[i] = if x > x0 then e0 + (e - e0) * clamp((u - x0) / (x - x0), 0, 1) else e
			self.last = i
		end
		self.marks[here] = min(self.marks[here] or 1, sim.q or 1)
		self.px, self.pe = x, e
		self.nodes[0] = self.nodes[1] or e
	end
	local working = live and self.act == "work" and not sim.done
	self.lead += (x - self.lead) * min(1, dt * 7)
	self.lean += ((if working then clamp((sim.strain - 0.35) * 1.5, 0, 1) else 0) - self.lean) * min(1, dt * 3)
	-- the chisel: eases off a hair while the wood runs back, chatters under strain, bounces off knots
	local off = if self.act == "arrive" then 1 - smooth((self.at / self.len - 0.72) / 0.28) elseif self.act == "work" then 0 else smooth(self.over / 0.45) * 1.6
	if sim.done and self.act == "work" then off = 0.2 end
	spring(self.toolOut, off * 0.3 + (1 - cut) * 0.012 + max(0, 1 - e) * 0, 260, 24, dt)
	spring(self.tilt, clamp(-(sim.v or 0) * 5, -9, 9), 120, 15, dt)
	local jig = if working then max(0, sim.strain - 0.4) * 0.018 * sin(self.t * 95) + (sim.hum or 0) * 0.012 * sin(self.t * 140) else 0
	out.bite = self:cutPoint(x, e)
	out.toolMove = V3(-x * self.stage.L, 0, 0) + self.stage.inn * ((1 - e) * self.stage.R - (max(0, self.toolOut.x) + jig) * S)
	if self.act == "finish" or self.act == "done" then out.toolMove += V3(0.5, -2.2, 0.1) * S * smooth(self.over / 0.75) end -- down and out of the closing shot
	out.toolTilt = self.tilt.x
	out.toolYaw = 2.2 * sin(self.t * 1.7) + sin(self.t * 31) * cut * 0.25
	-- things that swing
	out.lampX, out.lampZ = spring(self.lampA, 0.012 * sin(self.t * 1.3) + 0.01 * cut, 14, 0.9, dt), spring(self.lampB, 0.01 * sin(self.t * 1.05 + 2), 13, 0.9, dt)
	out.wobble = spring(self.wood, 0, 420, 14, dt)
	out.sway = if sim.trick and sim.trick.sway then sim.trick.sway * 0.9 * sin(sim.t * 1.9 + (sim.phase or 0)) else 0
	self.flash = max(0, self.flash - dt * 3.2)
	out.flash = self.flash * (0.6 + 0.4 * sin(self.t * 90))
	local flare = if sim.trick and sim.trick.surge then max(0, (sim.speed or 1) - 1) / sim.trick.surge else 0
	out.flare = flare
	for _, c in self.cracks do c.t += dt end
	if self.brokeAt then self.brokeAt += dt out.broke = outBack(self.brokeAt / 0.4) out.brokeU = self.brokeU end
	-- the beads: where the edge is now, and the line it should be on
	if working then
		local w = sim:line(x)
		out.bead = { u = x, edge = e, want = w, tol = sim.tol, err = sim.err or 0, good = (sim.q or 0) > 0.97 }
	elseif self.act == "work" and not sim.done then out.bead = { u = 0, edge = 1, want = sim:line(0), tol = sim.tol, err = 0, good = false }
	else out.bead = nil end
	self:curlStep(dt, if working then cut else 0)
	-- dust and crumbs; a rough cut throws more and longer curls fewer
	table.clear(self.flow)
	if working then
		local bad = 1 - (sim.q or 1)
		table.insert(self.flow, { id = "dust", fx = "dust", at = CFrame.lookAt(out.bite, out.bite + V3(0, 1, -0.6)) * A(-pi / 2, 0, 0), rate = cut * (5 + 26 * bad) })
		table.insert(self.flow, { id = "crumb", fx = "crumb", at = CFrame.lookAt(out.bite, out.bite + V3(0, 0.5, -1)) * A(-pi / 2, 0, 0), rate = cut * (3 + 34 * bad) })
		if flare > 0 then table.insert(self.flow, { id = "ember", fx = "ember", at = CF(out.bite), rate = 22 * flare }) end
		if (sim.hum or 0) > 0.1 then table.insert(self.flow, { id = "storm", fx = "storm", at = CF(out.bite), rate = 40 * sim.hum }) end
		if sim.trick.ghost then table.insert(self.flow, { id = "wisp", fx = "wisp", at = self:along(min(1, x + 0.06)), rate = 7 }) end
		self.good = if (sim.q or 0) > 0.9 then self.good + dt else 0
		if cut > 0.2 and before < 0.12 and self.phase >= 0.12 and e < 0.97 then self:sound("shave", 0.35 + 0.35 * max(0, 1 - (sim.q or 1)) + 0.15, 0.85 + e * 0.5) end
	end
	self:shoot(dt)
end
function Show.step(self, dt, live)
	self.ev = {}
	self.t += dt
	self.at += dt
	if self.act == "arrive" and self.at >= self.len then self:go("work")
	elseif self.act == "work" and self.sim.done and self.at > 0.1 then
		self.doneFor = (self.doneFor or 0) + dt
		if self.doneFor > (if self.brokeAt then 1.1 else 0.12) then
			self:snap(false)
			self:go(if self.brokeAt then "done" else "finish")
		end
	elseif self.act == "finish" then
		local blow = 0.42
		if self.at >= blow and self.at - dt < blow then
			self:sound("blow")
			for i = 0, 4 do self:fx("puff", self:along(0.15 + i * 0.18) * A(rad(-62), 0, 0), 9) end
			self.gleam = 1
		end
		if self.gleam > 0 and self.at > 0.8 and floor(self.at * 9) ~= floor((self.at - dt) * 9) and self.at < 2 then self:fx("gleam", self:along(0.95 - (self.at - 0.8) / 1.2 * 0.85), 5) end
		if self.at > (if self.o.quick then 1.5 else 2.7) then self:go("done") end
	end
	self:frame(dt, live)
	return self.ev
end
function Show.slip(self, kind, u) table.insert(self.slips, { kind = kind, u = u, a = self.out.a }) end
-- where the chalk runs at u: the chosen pattern's outline while the camera arrives, then CarveSim's line
function Show.chalkAt(self, u)
	local y = self.sim:line(u)
	local k, l = self.out.morph, self.o.outline
	if k >= 1 or not l then return y end
	local f = clamp(u, 0, 1) * (#l - 1)
	local i = min(#l - 1, floor(f) + 1)
	local w = l[i] + (l[i + 1] - l[i]) * (f - i + 1)
	return w + (y - w) * k
end
function Show.flows(self) return self.flow end
return Show
