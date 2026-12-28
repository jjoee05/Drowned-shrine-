--!strict
-- CARVE, the maths (pure; tested in tools/tests/ui_craft.luau). Owner: panels.
-- The blank turns on the lathe and travels past a fixed chisel. x runs 0..1 along the wand. `edge` is the radius the chisel leaves (1 = untouched stock, 0 = sawdust).
-- Follow the chalk line line(x): too shallow leaves it rough, too deep builds strain; strain 1 = a crack; three cracks = kindling. Knots must be ridden over.
-- Every wood has its own trick (see TRICKS). step(dt, input) with input = {y=-1..1 stick, up lifts} or {target=0..1 pointer}; returns a list of events {kind, ...}.
local Carve = {}
Carve.__index = Carve
export type Trick = { time: number, knots: number, wave: number, resp: number, strain: number, cool: number, sway: number?, walk: boolean?, bolt: number?, surge: number?, ghost: boolean?, paper: boolean?, wobble: number?, say: string }
Carve.TRICKS = {
	twig = { time = 7, knots = 1, wave = 0.5, resp = 1.1, strain = 0.6, cool = 0.6, wobble = 0.045, say = "It wobbles. It is, after all, a twig." },
	ash = { time = 9.5, knots = 1, wave = 0.8, resp = 1, strain = 0.85, cool = 0.55, say = "Straight and honest. Follow the chalk." },
	oak = { time = 11, knots = 4, wave = 0.75, resp = 0.68, strain = 0.9, cool = 0.5, say = "Stiff as a bishop. Start moving early, ride the knots." },
	birch = { time = 10, knots = 1, wave = 1, resp = 1.05, strain = 0.9, cool = 0.55, paper = true, say = "Where the bark is white it tears like paper. Be light." },
	willow = { time = 11, knots = 1, wave = 0.7, resp = 0.95, strain = 0.8, cool = 0.55, sway = 0.1, say = "It bends while you work. Bend with it." },
	heartwood = { time = 11, knots = 4, wave = 0.8, resp = 1, strain = 0.95, cool = 0.55, walk = true, say = "The knots walk about until you look straight at them." },
	yew = { time = 11, knots = 2, wave = 1, resp = 0.95, strain = 1.5, cool = 0.32, say = "Yew holds a grudge. Strain fades slowly here." },
	stormpine = { time = 11.5, knots = 2, wave = 0.95, resp = 1.05, strain = 0.95, cool = 0.5, bolt = 2.3, say = "It spits lightning. Hold on when it hums." },
	emberwood = { time = 11, knots = 3, wave = 1, resp = 1.05, strain = 0.9, cool = 0.5, surge = 0.34, say = "The lathe surges whenever the embers flare." },
	ghostwood = { time = 12, knots = 2, wave = 1, resp = 1.05, strain = 1.05, cool = 0.45, ghost = true, say = "The line fades as it reaches you. Remember it." },
} :: { [string]: Trick }
local function rng(seed: number)
	local s = (math.floor(seed) * 7919 + 104729) % 2147483647
	return function(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + (b - a) * (s / 2147483647)
	end
end
local function bump(x: number, at: number, w: number): number -- smooth hill of width w
	local d = math.abs(x - at) / w
	return if d >= 1 then 0 else 0.5 + 0.5 * math.cos(d * math.pi)
end
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- p = {wood=id, tier=1..6, seed, assist=0..1, skill=0..0.2}
Carve.IDLE, Carve.AWAY = 0.7, 0.3 -- how fast a chisel nobody holds drifts back to the line; how fast it leaves when pushed on past it
function Carve.new(p: any)
	local tr = Carve.TRICKS[p.wood] or Carve.TRICKS.ash
	local d = math.clamp(((p.tier or 1) - 1) / 5, 0, 1)
	local r = rng(p.seed or 1)
	local easy = 1 + (p.assist or 0) * 0.75 + (p.skill or 0) * 1.6
	local self: any = setmetatable({
		trick = tr, d = d, T = tr.time, x = 0, t = 0, edge = 1, v = 0, strain = 0, cracks = {}, combo = 0, best = 0, streak = 0, done = false, broken = false,
		tol = (0.135 - 0.05 * d) * easy, assist = p.assist or 0, knots = {}, swells = {}, papers = {}, cut = {}, qSum = 0, qN = 0, shaved = 0, hits = 0, boltAt = tr.bolt and 2.2 or math.huge, boltDir = 1, sign = 0, speed = 1,
	}, Carve)
	self.phase = r(0, 6)
	self.cutTo = p.profile -- the wand they chose, as radii from handle to tip (Carve.profile). Without it: a shape of chance, as before
	-- decoration: the handle's beads, then waves and rings down the shaft
	local n = 2 + math.floor(tr.wave * 3 + d * 2)
	for i = 1, n do table.insert(self.swells, { at = 0.36 + (i - 0.5) / n * 0.56 + r(-0.02, 0.02), w = r(0.045, 0.085), h = r(0.1, 0.19) * tr.wave * (if i % 2 == 0 then -0.7 else 1) }) end
	for i = 1, tr.knots do
		local at = 0.2 + (i - 0.35) / tr.knots * 0.72 + r(-0.03, 0.03)
		table.insert(self.knots, { at = at, x = at, w = 0.03, ph = r(0, 6), passed = false, hit = false })
	end
	if tr.paper then for i = 1, 3 do
		local at = 0.12 + i * 0.22 + r(-0.03, 0.03)
		table.insert(self.papers, { a = at, b = at + 0.085 })
	end end
	return self
end
-- Jamie, 28 Dec: the wand is cut to the pattern it was ordered in. outline = Shared/WandOutline { top, bottom } in studs → radii a chisel can follow:
-- a turned wand is round, so half its thickness counts; steps are eased; thick and thin keep their places
-- seed: no two wands of a pattern are twins; each leaves the bench a little fuller here and slimmer there
function Carve.profile(outline: any, seed: number?): { number }
	local n, h = #outline.top, {}
	for i = 1, n do h[i] = math.max(0.01, (outline.top[i] - outline.bottom[i]) / 2) end
	for _ = 1, 2 do
		local s = {}
		for i = 1, n do s[i] = (h[math.max(1, i - 1)] + 2 * h[i] + h[math.min(n, i + 1)]) / 4 end
		h = s
	end
	local lo, hi = math.huge, 0
	for _, v in h do lo, hi = math.min(lo, v), math.max(hi, v) end
	for i, v in h do h[i] = 0.17 + 0.61 * ((v - lo) / math.max(1e-3, hi - lo)) ^ 0.8 end
	if seed then
		local r = rng(seed)
		for k = 1, 4 do
			local at, w, a = 0.08 + (k - 1) * 0.23 + r(0, 0.16), r(0.05, 0.1), r(0.035, 0.075) * (if r(0, 1) < 0.5 then -1 else 1)
			for i, v in h do h[i] = math.clamp(v + a * bump((i - 1) / (n - 1), at, w), 0.14, 0.84) end
		end
	end
	return h
end
-- radius the finished wand should have at x (knots excluded: those are lumps you ride over)
function Carve.shape(self: any, x: number): number
	local f = self.cutTo
	if f then
		local at = math.clamp(x, 0, 1) * (#f - 1) + 1
		local i = math.min(math.floor(at), #f - 1)
		return f[i] + (f[i + 1] - f[i]) * (at - i)
	end
	local base
	if x < 0.05 then base = 0.45 + 0.3 * smooth(0, 0.05, x) elseif x < 0.3 then base = 0.62 + 0.13 * bump(x, 0.05, 0.06) + 0.1 * bump(x, 0.19, 0.1) else base = 0.62 - 0.14 * smooth(0.3, 0.42, x) - 0.24 * smooth(0.42, 1, x) end
	base += 0.17 * bump(x, 0.31, 0.032)
	for _, s in self.swells do base += s.h * bump(x, s.at, s.w) * (1.1 - x * 0.45) end
	return math.clamp(base, 0.13, 0.86)
end
function Carve.line(self: any, x: number): number
	local y = self:shape(x)
	for _, k in self.knots do y = math.max(y, 0.93 * bump(x, k.x, k.w * 2)) end
	if self.trick.sway then y += self.trick.sway * math.sin(self.t * 1.9 + x * 7 + self.phase) end
	return math.clamp(y, 0.1, 0.96)
end
function Carve.isPaper(self: any, x: number): boolean
	for _, q in self.papers do if x >= q.a and x <= q.b then return true end end
	return false
end
function Carve.lineAlpha(self: any, x: number): number -- how visible the chalk is there (ghostwood)
	if not self.trick.ghost then return 1 end
	local ahead = x - self.x
	return math.max(if self.assist > 0 then 0.45 else 0.06, smooth(0.035, 0.11, ahead))
end
function Carve.step(self: any, dt: number, input: any): { any }
	local ev = {}
	if self.done then return ev end
	local tr = self.trick
	self.t += dt
	self.speed = 1
	if tr.surge then self.speed = 1 + tr.surge * math.sin(self.t * 1.6) * smooth(0.5, 2, self.t) end
	self.x += dt / self.T * self.speed
	local x = self.x
	-- chisel
	local resp = tr.resp
	if input.target then
		local want = (input.target - self.edge) * 13
		self.v += (math.clamp(want, -2.2 * resp, 2.2 * resp) - self.v) * math.min(1, dt * 16 * resp)
	elseif input.guide then
		-- a stick or a key, not a hand on the tool: a push only has to be the right way. The chisel finds the chalk and stays on it; hold on too long and it slowly leaves. Hands off, it follows, but late.
		local e = self.edge - self:line(math.min(1, x + 0.008))
		local y = input.y or 0
		local way = if y > 0.3 then 1 elseif y < -0.3 then -1 else 0
		local want
		if way == 0 then want = math.clamp(-e * Carve.IDLE * (if e < 0 then 4 else 1), -0.5, 1) -- too deep: the wood itself pushes the blade out
		elseif way * e <= 0 then want = math.clamp(-e * 14, -2.4, 2.4)
		else want = way * (if math.abs(e) < self.tol then Carve.AWAY else 0.8) end
		self.v += (want * resp - self.v) * math.min(1, dt * 16 * resp)
	else
		local y = input.y or 0
		self.v += (y * math.abs(y) ^ 0.35 * 1.12 - self.v) * math.min(1, dt * 11 * resp)
	end
	self.edge += self.v * dt
	if tr.wobble then self.edge += math.sin(self.t * 13) * tr.wobble * dt * 6 * (1 - self.assist * 0.6) end
	if tr.bolt then -- a hum, then a kick
		local left = self.boltAt - self.t
		self.hum = if left < 0.55 then 1 - math.max(0, left) / 0.55 else 0
		if left <= 0 then
			self.boltDir = -self.boltDir
			self.edge += 0.17 * self.boltDir * (1 - self.assist * 0.5)
			self.boltAt = self.t + tr.bolt
			table.insert(ev, { kind = "bolt" })
		end
	end
	if self.edge > 1 then self.edge, self.v = 1, math.min(0, self.v) elseif self.edge < 0.06 then self.edge, self.v = 0.06, math.max(0, self.v) end
	-- walking knots stand still once the chisel is near
	for _, k in self.knots do
		if tr.walk and k.x - x > 0.13 then k.x = k.at + 0.05 * math.sin(self.t * 1.8 + k.ph) end
	end
	local want = self:line(math.min(x, 1))
	local e = self.edge - want
	self.err = e
	local a = math.abs(e) / self.tol
	local q = if a <= 0.36 then 1 elseif a <= 1 then 1 - (a - 0.36) / 0.64 * 0.35 elseif a < 2.8 then 0.65 * (1 - (a - 1) / 1.8) else 0
	if x > 0.03 then
		self.qSum += q * dt
		self.qN += dt
	end
	self.q = q
	-- strain
	if e < -self.tol * 0.85 then
		self.strain += dt * tr.strain * (0.55 + math.min(3, -e / self.tol - 0.85) * 1.15) * (if self:isPaper(x) then 2.6 else 1) * (0.8 + 0.4 * self.d) * (1 - self.assist * 0.45)
	else
		self.strain = math.max(0, self.strain - dt * tr.cool * (if e > 0 then 1.25 else 1))
	end
	for _, k in self.knots do
		if not k.hit and math.abs(x - k.x) < k.w and self.edge < want - self.tol * 1.1 then
			k.hit = true
			self.hits += 1
			self.strain += 0.3
			self.edge = math.min(1, self.edge + 0.2)
			self.v = 0
			self.streak, self.combo = 0, 0
			table.insert(ev, { kind = "knot" })
		elseif not k.passed and x > k.x + k.w then
			k.passed = true
			if not k.hit and math.abs(e) < self.tol then
				self.shaved += 1
				table.insert(ev, { kind = "shaved" })
			end
		end
	end
	if self.strain >= 1 then
		self.strain = 0.35
		table.insert(self.cracks, x)
		self.streak, self.combo = 0, 0
		table.insert(ev, { kind = "crack", n = #self.cracks })
		if #self.cracks >= 3 then
			self.broken, self.done = true, true
			table.insert(ev, { kind = "broken" })
		end
	elseif self.strain > 0.72 and not self.warned then
		self.warned = true
		table.insert(ev, { kind = "warn" })
	elseif self.strain < 0.4 then
		if self.warned then
			self.warned = false
			table.insert(ev, { kind = "saved" }) -- so close
		end
	end
	if a <= 1 then
		self.streak += dt * (if a <= 0.36 then 1 else 0.4)
		if self.streak >= 0.85 then
			self.streak = 0
			self.combo += 1
			self.best = math.max(self.best, self.combo)
			table.insert(ev, { kind = "combo", n = self.combo })
		end
	elseif a > 1.5 and self.combo > 0 then
		table.insert(ev, { kind = "lost", n = self.combo })
		self.streak, self.combo = 0, 0
	end
	if self.x >= 1 and not self.done then
		self.done = true
		table.insert(ev, { kind = "done" })
	end
	return ev
end
function Carve.jolt(self: any, amount: number) self.edge = math.clamp(self.edge - amount, 0.08, 1) end
function Carve.score(self: any): number
	local q = if self.qN > 0 then self.qSum / self.qN else 0
	if self.broken then return math.min(0.12, q * 0.2) end
	return math.clamp(q * 1.01 + math.min(0.05, self.shaved * 0.015) + math.min(0.04, self.best * 0.006) - #self.cracks * 0.15 - self.hits * 0.03, 0, 1)
end
return Carve
