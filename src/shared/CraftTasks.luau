--!nonstrict
-- WHAT YOU PUT IN THE WAND DECIDES WHAT YOU DO. Twelve hand games, each belonging to one thing the shop unlocks. Owner: people chat, 30 Dec (Jamie, 16:52: "they're going to be making a lot of wands ... I want the tasks to
-- be different as they unlock new things"). Same rules as Shared/CraftPlay, which loads this file and hands over its tools; which game comes when is Play.pick there.
--   cores    tug (troll whisker)  weave (unicorn hair)  charm (serpent scale)  rebirth (phoenix plume)  heart (dragon heartstring)
--   handles  amber (resin)  spiral (carved)
--   runes    mend (mending)  stitch (needle)  grow (leaf)  cups (clover)  stars (moon)
local V3, V2, CF, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local clamp, sin, cos, pi, exp, max, min, floor, abs = math.clamp, math.sin, math.cos, math.pi, math.exp, math.max, math.min, math.floor, math.abs
return function(K)
local G, base, thread, ball, lerpc, rgb, near, U, X, HOLE, UPRIGHT, HANG, FEEDS, ONREST = K.G, K.base, K.thread, K.ball, K.lerpc, K.rgb, K.near, K.U, K.X, K.HOLE, K.UPRIGHT, K.HANG, K.FEEDS, K.ONREST
local smooth, mix, OPEN, EASY = U.smooth, U.mix, U.OPEN, U.EASY
local WHITE, GOLD, RED, INK, SILVER = rgb("#fff6e4"), rgb("#ffc25a"), rgb("#ff4a1c"), rgb("#1b130e"), rgb("#dfe8ff")
local NEON = { neon = true }
local function glow(tr) return { neon = true, tr = tr } end
local out = {}
local function class(name, parent)
	local c = setmetatable({}, parent or G)
	c.__index = c
	out[name] = c
	return c
end
local X1 = X[2]
local ARM = V3(2.6, 0.7, -2.2) -- the shoulder out to the right, as in the catch
local function pinchAt(self, p, sway, dir)
	local h = CF(p) * A(0, 0, sway or 0) * HANG * FEEDS
	return if dir then U.along(h, p, dir, 150, true) else h, self.walk.g.quill.x
end
-- a whole fist round a cord at p; dir = where the thumb's side points. arm = the picture's own shift of the shoulder
local function fistAt(self, side, p, dir, g, arm)
	local eye = self.cam.Position + (arm or V3(0, 0, 0))
	if side == "left" then p, dir, eye = V3(-p.X, p.Y, p.Z), V3(-dir.X, dir.Y, dir.Z), V3(-eye.X, eye.Y, eye.Z) end
	local G = CFrame.lookAt(p, p + dir, if abs(dir.Unit.Y) > 0.95 then V3(0, 0, 1) else V3(0, 1, 0))
	return { hand = U.settle(G, g.w, U.elbowOf(eye, if side == "left" then U.LS else U.RS, p), 0), x = g.x }
end
-- the same hand on the other side: everything is worked out for a right hand in a mirror
local function leftAt(self, p, sway, dir)
	local q = V3(-p.X, p.Y, p.Z)
	local h = CF(q) * A(0, 0, sway or 0) * HANG * FEEDS
	return { hand = if dir then U.along(h, q, V3(-dir.X, dir.Y, dir.Z), 150, true) else h, x = self.walk.g.quill.x }
end
-- a hand that has finished goes home: down and to its own side, not frozen in the air
local function away(p, k, side) return p + V3(1.9 * side, -2.6, 1.2) * smooth(k) end
-- a core sliding down into the bore, k = 0..1 of the way in
local function sinking(self, model, k)
	local L = K.LONG[model] or 1.6
	local left = max(1 - k, 0.001)
	local thin = 1 - 0.3 * smooth(k * 3)
	return { cf = CF(HOLE + V3(0, L * left, 0.02)) * HANG * CF(0, 0, -L * left), scale = V3(thin, thin, left) }
end
-- the light of it runs down inside the wood once it is in
local lit = K.lit
local function coreBase(kind, c, cls)
	local self = setmetatable(base(kind, c), cls)
	self.tint = rgb(c.color or "#ffb45a")
	self.model = K.coreModel(c.core)
	self.plane = { o = V3(X1 + 0.2, 3.6, 0.35), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 6, h = 3.6 }
	self.goal, self.at = V2(1.2, -1), V2(2.2, -2)
	self.miss, self.good = 0, 0
	self.H, self.hurt, self.show = self.plane.o + V3(2.2, -2, 0), 0, 0.22
	return self
end

-- ═════════ TROLL WHISKER: it has taken root in the tray. Heave, and ease off before it lashes ═════════
local Tug = class("tug")
local function closing(x, k) -- a fist closing round what already lies in the palm: each finger unrolls from its own grip, the little finger first, the thumb last
	local o = {}
	for i, f in x do
		local c = smooth(clamp(k * 1.6 - (if i == 1 then 0.6 else (5 - i) * 0.15), 0, 1))
		local w = 0.1 + 0.9 * c
		o[i] = { f[1], f[2] * w, f[3] * w, f[4] * w }
	end
	return o
end
local ROOT = V3(X1 + 2.0, 0.7, 0.35)
function Tug.new(c)
	local self = coreBase("tug", c, Tug)
	self.plane = { o = V3(X1 + 1.0, 2.6, 0.5), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 5, h = 3.2 }
	self.T, self.roots, self.k, self.lash, self.twitch, self.next = 0, 3, 0, 0, 0, 1.8
	self.prompt = "Pull up and away. Keep it straining, but ease off when it goes red"
	self:eye(0, V3(X1 + 0.85, 3.1, 5.7), V3(X1 + 0.95, 1.85, 0.1), 42)
	return self
end
function Tug:hold() -- where the upper fist is
	local back = 0.7 * (self.whip or 0)
	return V3(X1 + 1.75 - 0.95 * self.T - 0.22 * (3 - self.roots) - 0.18 * self.k, 1.3 + 1.35 * self.T + 0.2 * (3 - self.roots) + 0.3 * self.k - back, 0.5)
end
function Tug:step(dt, inp)
	self.t += dt
	if self.phase then
		self.tp += dt
		if self.phase == "loose" and self.tp > 1.0 then self.phase, self.tp = "in", 0 self:say("in", { p = HOLE }) elseif self.phase == "in" and self.tp > 1.15 then self.done = true end
		self:eye(dt, V3(X1 + 0.2, 4.3, 5.4), V3(X1, 3.5, 0), 42)
		return self:take()
	end
	local pull
	if inp.u then
		if inp.down and not self.grab then
			local at, was = V2(inp.u, inp.v), self.held
			self.grab = if was and (at - was):Dot(V2(-0.55, 0.83)) > 0.2 then was else at -- a finger that slipped off and comes down again where it was has not let go: it pulled at nothing for the rest of the game
			self.held = self.grab
		elseif not inp.down then self.grab = nil end
		pull = if self.grab then clamp((V2(inp.u, inp.v) - self.grab):Dot(V2(-0.55, 0.83)) / 1.5, 0, 1) else 0
	else pull = clamp(V2(inp.sx or 0, inp.sy or 0):Dot(V2(-0.45, 0.9)) * 1.1, 0, 1) end
	self.numb = max(0, (self.numb or 0) - dt)
	if self.numb > 0 then pull = 0 end
	-- it heaves back now and then: a shiver first, then more pull than was asked for
	self.next -= dt
	if self.next <= 0 then
		self.next = self.r(1.3, 2.4) / self.pace
		self.twitch = 0.75
		self:say("warn", { p = ROOT })
	end
	self.twitch = max(0, self.twitch - dt)
	local extra = if self.twitch > 0 and self.twitch < 0.5 then 0.3 * sin((0.5 - self.twitch) / 0.5 * pi) * (1 - 0.5 * self.easy) else 0
	self.T = near(self.T, min(1.25, pull * 0.98 + extra * (if pull > 0.2 then 1 else 0)), dt, 5)
	local lo, hi = 0.5 - 0.1 * self.easy, 0.86 + 0.06 * self.easy
	if self.T > lo then self.k += dt * (0.3 + 0.75 * (min(self.T, hi) - lo) / (hi - lo)) * 0.62 * self.pace else self.k = max(0, self.k - dt * 0.12) end
	if self.T > hi + 0.1 then
		self.lash += dt
		if self.lash > 0.35 + 0.4 * self.easy then -- time enough to see red and let go
			self.lash, self.numb, self.T = 0, 0.8, 0
			self.miss += 1
			self.hits += 1
			self.k = max(0, self.k - 0.2)
			self.whip = 0.5
			self:say("kick", { p = self.H, praise = "It slapped you" })
		end
	else self.lash = 0 end
	self.whip = max(0, (self.whip or 0) - dt)
	if self.k >= 1 then
		self.k = 0
		self.roots -= 1
		self:say("pop", { p = ROOT, n = 3 - self.roots, praise = if self.roots > 0 then ({ "Pop!", "Pop!" })[3 - self.roots] else "Got you" })
		self.jump = 0.3
		if self.roots == 0 then self.phase, self.tp, self.prompt = "loose", 0, "" end
	end
	self.jump = max(0, (self.jump or 0) - dt)
	-- the second hand: it comes up when there is enough whisker to hold and stays on it until that is slack again or has slapped it off
	local far = (self:hold() - ROOT).Magnitude
	if self.numb > 0 or far < 1.0 then self.two = false elseif far > 1.3 then self.two = true end
	self.both = clamp((self.both or 0) + dt / (if self.two then 0.74 elseif self.numb > 0 then -0.42 else -0.5), 0, 1)
	-- and the back behind them: it leans away with the pull, shakes at the limit, and staggers when a root lets go
	local lean, give = self.T * self.T, sin(clamp(self.jump / 0.3, 0, 1) * pi)
	self:eye(dt, V3(X1 + 0.85 - 0.16 * lean, 3.1 + 0.14 * lean - 0.1 * give, 5.7 + 0.34 * lean + 0.5 * give), V3(X1 + 0.95 - 0.1 * lean, 1.85 + 0.12 * lean + 0.3 * give, 0.1), 42)
	if self.t > 34 then self.roots, self.phase, self.tp = 0, "loose", 0 end
	return self:take()
end
function Tug:score() return clamp(max(0.15, 1 - 0.13 * self.miss - max(0, self.t - 12) / 40) * (if self.phase then 1 else (3 - self.roots) / 3), 0, 1) end
function Tug:progress() return if self.phase then 0.9 + 0.1 * min(1, self.tp) else (3 - self.roots + self.k) / 3 * 0.9 end
function Tug:picture()
	local o = { cut = self.phase or "", cam = self.cam, fov = self.fov, wand = UPRIGHT, props = {}, extra = {}, arm = V3(3.0, 1.5, -2.4), armL = V3(-2.8, 0.2, -2.6) }
	local e, t = o.extra, self.t
	local green = rgb("#6f8a4a")
	if self.phase == "in" then
		local k = smooth(self.tp / 0.7)
		o.props.plume = sinking(self, self.model, k)
		if self.tp > 0.6 then lit(e, (self.tp - 0.6) / 0.5, rgb("#c8ff8a")) end
		self.H = HOLE + V3(0.3 * k, (K.LONG[self.model]) * (1 - k) + 0.3 * k, 0.05)
	else
		local limit = max(0, self.T - 0.7) * 2
		self.H = self:hold() + V3(0.03 * sin(t * 50), 0.03 * cos(t * 43), 0) * limit
		local root = ROOT
		if self.phase == "loose" then
			local k = smooth(self.tp / 0.9)
			self.H = self.H:Lerp(HOLE + V3(0, K.LONG[self.model], 0.02), k)
			root = ROOT:Lerp(HOLE + V3(0.02, 0.06, 0.02), smooth((self.tp - 0.14) / 0.5)) + V3(0, 0.9 * sin(clamp((self.tp - 0.14) / 0.5, 0, 1) * pi), 0)
		end
		-- the whisker: thick at the root, it hangs when it is slack and hums when it is strained
		local red = clamp((self.T - 0.72) / 0.28, 0, 1)
		local col = lerpc(lerpc(green, GOLD, clamp((self.T - 0.35) / 0.3, 0, 0.55)), RED, red)
		local last, n = root, 16
		local path = {}
		local b = self.both or 0
		if self.phase then b *= 1 - clamp(self.tp / 0.46, 0, 1) end
		local kh = clamp(1 - 0.86 / max((self.H - root).Magnitude, 0.9), 0.12, 0.8) -- where the lower fist is on it
		for i = 1, n do
			local k = i / n
			local free = 1 - 0.9 * smooth(clamp((b - 0.6) / 0.4, 0, 1)) * smooth(clamp((k - kh + 0.3) / 0.3, 0, 1)) -- between two fists there is no slack: it can only thrash below them
			local slack = (1 - min(1, self.T * 1.5)) * 0.55 * sin(k * pi) * free
			local curl = (if self.twitch > 0 then 0.16 else 0.03) * sin(k * 9 - t * 16) * sin(k * pi) * free
			local hum = 0.035 * red * sin(k * pi) * sin(t * 95 + i * 2)
			local whip = 0.9 * (self.whip or 0) * sin(k * 6 - t * 30) * k
			local p = root:Lerp(self.H, k) + V3(slack * 0.7 + curl + whip, -slack + hum, curl * 0.5)
			thread(e, last, p, 0.085 - 0.045 * k, col, if red > 0.3 then NEON else nil)
			if i == n then self.pull = last - p end
			last = p
			path[i] = p
		end
		-- the lower fist, a hand's breadth under the upper one; it comes up from the left, open, and closes last
		if b > 0.01 then
			local q = kh * n
			local f = math.floor(q)
			local p0, p1 = path[max(f, 1)], path[min(f + 1, n)]
			local p = p0:Lerp(p1, q - f)
			if self.two and not self.phase or not self.held then self.held = p end -- letting go, it leaves from where it held: it does not fall with the whisker
			if not self.phase or not self.heldTo then self.heldTo = p1 - p0 end -- torn loose, it thrashes: the hand that lets go does not turn with it
			local g = fistAt(self, "left", self.held, self.heldTo, self.walk.g.line, o.armL)
			local come = smooth(clamp(b / 0.8, 0, 1))
			local shake = 0.024 * limit
			local off = V3(1.5, -1.7, 1.3) * (1 - come) + V3(shake * sin(t * 47 + 1), shake * cos(t * 53), 0)
			o.left = { hand = CF(off) * CF(g.hand.Position) * A(-0.42 * (1 - come), 0, 0.52 * (1 - come)) * g.hand.Rotation, x = closing(g.x, clamp((b - 0.8) / 0.2, 0, 1)) }
		end
		-- what it holds on to: roots in a clod of moss, torn out one at a time
		if not self.phase or self.tp < 0.3 then
			for i = 1, 11 do
				local a = i * 2.4
				ball(e, root + V3(cos(a) * 0.2 * (i % 3 + 1) / 3, -0.1 + 0.06 * sin(i * 3) + 0.1 * (self.jump or 0), sin(a) * 0.17), 0.125 + 0.03 * sin(i * 5), lerpc(rgb("#4f6a2c"), rgb("#86a24e"), (i % 4) / 4), { skin = "moss" })
			end
		end
		for i = 1, 3 do
			local a = -0.7 + i * 0.7
			local on = i <= self.roots
			local q = root + V3(sin(a) * 0.5, if on then -0.12 else 0.12, 0.12 + 0.1 * cos(a))
			if on then
				local strain = if i == self.roots then self.k else 0
				thread(e, root + V3(0, 0.02, 0), q + V3(0, 0.16 * strain, 0), 0.034, lerpc(rgb("#5b4a2c"), GOLD, strain), if strain > 0.5 then NEON else nil)
				thread(e, q + V3(0, 0.16 * strain, 0), q + V3(sin(a) * 0.14, -0.1, 0.05), 0.024, rgb("#5b4a2c"))
			end
		end
	end
	if self.phase then
		-- it tore loose with a whole fist round it: the fist opens and turns round the whisker into the finger tips, it does not change in one frame
		self.pulls = if self.pulls then self.pulls:Lerp(self.pull.Unit, 0.12) else self.fistDir or self.pull.Unit
		local h, x = pinchAt(self, self.H, -0.25, if self.phase == "in" then self.pull else self.pulls)
		local k = if self.phase == "in" then 1 else smooth(self.tp / 0.75)
		if self.fist and k < 1 then h, x = CF(self.H) * self.fist.rel:Lerp(CF(-self.H) * h, smooth(clamp((k - 0.15) / 0.7, 0, 1))), U.mix(U.mix(self.fist.x, U.OPEN, smooth(clamp(k / 0.3, 0, 1))), x, smooth(clamp((k - 0.7) / 0.3, 0, 1))) end -- open, turn, close
		o.right = { hand = h, x = x }
	else -- pulled like a rope, thumb up: the end of it stands out above the fist
		local d = self.H - ROOT
		thread(e, self.H - d.Unit * 0.02, self.H + d.Unit * 0.36, 0.036, green, nil)
		o.right = fistAt(self, "right", self.H, d, self.walk.g.line, o.arm)
		self.fist, self.fistDir = { rel = CF(-self.H) * o.right.hand, x = o.right.x }, -d.Unit
	end
	o.light = { p = self.H + V3(0, 0, 0.5), color = if self.T > 0.85 and not self.phase then RED else rgb("#c8e08a"), b = 0.7 + 0.9 * self.T }
	return o
end

-- ═════════ UNICORN HAIR: three strands of light. Cross them in time, and it sings ═════════
local Weave = class("weave")
local TOP, REST = 5.35, 3.35
local CX = HOLE.X
function Weave.new(c)
	local self = coreBase("weave", c, Weave)
	self.plane = { o = V3(CX, 3.6, 0.5), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 4, h = 3 }
	self.n = 10 + floor(self.level / 2)
	self.turn, self.b, self.perfect = {}, 0, 0
	local side = if self.r() < 0.5 then -1 else 1
	for i = 1, self.n do
		self.turn[i] = side
		if self.level < 3 or self.r() > 0.12 + 0.025 * self.level then side = -side end -- a plain plait goes left, right, left. A clever one does not always
	end
	self.beat = max(0.48, 0.86 / self.pace)
	self.i, self.at0 = 1, 1.5
	self.cross, self.phi = 9, 0
	self.prompt = "Push towards the strand that shines, as the ring closes on it"
	self:eye(0, V3(CX + 0.1, 4.35, 5.6), V3(CX + 0.1, 3.95, 0), 40)
	return self
end
function Weave:window() return 0.13 * (1 + 0.8 * self.easy) end
function Weave:step(dt, inp)
	self.t += dt
	self.cross += dt
	if self.phase then
		self.tp += dt
		self:eye(dt, V3(CX - 0.6, 4.3, 5.0), V3(CX + 0.15, 3.4, 0), 42)
		if self.tp > 2.0 then self.done = true end
		return self:take()
	end
	local push = 0
	local sx = if inp.u then (if inp.tap then (if inp.u < 0 then -1 else 1) else 0) else (inp.sx or 0)
	if abs(sx) > 0.5 and not self.held then push = if sx < 0 then -1 else 1 self.held = true elseif abs(sx) < 0.3 then self.held = false end
	local when = self.at0 + (self.i - 1) * self.beat
	local off = self.t - when - (self.lag or 0) -- a television and a telephone are behind, and some eyes: whoever is always late by the same is in time
	local function cross(q)
		self.side, self.cross = self.turn[self.i], 0
		self.good += q
		self.i += 1
		self:say("note", { p = V3(CX, 3.4, 0.4), n = self.i, q = q, side = self.side, praise = if q == 1 and self.perfect > 0 and self.perfect % 5 == 0 then "Singing" else nil })
	end
	if push ~= 0 and abs(off) < self.beat * 0.5 then
		if push == self.turn[self.i] then
			local w = self:window()
			self.lag = clamp((self.lag or 0) + off * 0.45, 0, 0.28)
			local q = if abs(off) < w * 0.6 then 1 elseif abs(off) < w * 1.3 then 0.8 else 0.5
			self.perfect = if q == 1 then self.perfect + 1 else 0
			cross(q)
		else
			self.miss += 1
			self.hits += 1
			self.perfect = 0
			self:say("tangle", { p = V3(CX, 3.4, 0.4) })
			cross(0.1)
		end
	elseif off > self.beat * 0.5 then
		self.miss += 1
		self.perfect = 0
		self:say("tangle", { p = V3(CX, 3.4, 0.4) })
		cross(0)
	end
	if self.i > self.n then
		self.phase, self.tp, self.prompt = "in", 0, ""
		self:say("all", { praise = if self.miss == 0 then "Not a hair out of place" else "Woven" })
	end
	self:eye(dt, V3(CX + 0.1, 4.35, 5.6), V3(CX + 0.1, 3.95, 0), 40)
	return self:take()
end
function Weave:score() return clamp(self.good / self.n, 0, 1) end
function Weave:progress() return min(1, (self.i - 1) / self.n) end
function Weave:picture()
	local o = { cut = self.phase or "", cam = self.cam, fov = self.fov, wand = UPRIGHT, props = {}, extra = {}, arm = ARM }
	local e, t = o.extra, self.t
	local col = lerpc(self.tint, WHITE, 0.1)
	local dim = { lerpc(INK, rgb("#aebcf2"), 0.82), lerpc(INK, rgb("#f0e4ff"), 0.78), lerpc(INK, rgb("#7f93dc"), 0.85) }
	local made = (self.i - 1) + min(0, self.cross / 0.22 - 1)
	local k = if self.phase then smooth((self.tp - 0.25) / 1.0) else 0
	local top = TOP - k * 1.9
	local floorY = HOLE.Y + 0.02
	-- the plait itself: three strands, each running the same figure of eight a third of the way apart
	local N = clamp(floor(made * 5), 8, 46)
	local function strand(j, h) -- h = turns down from the top
		local a = h * pi + j * 2 * pi / 3
		return V3(0.19 * sin(a), 0, 0.085 * sin(2 * a))
	end
	for j = 0, 2 do
		local last
		for i = 0, N do
			local h = made * i / N
			local y = top - 1.9 * h / self.n
			local p = V3(CX, y, 0.05) + strand(j, h) * (0.4 + 0.6 * min(1, i / 2))
			if last and y > floorY - 0.02 and (last - p).Magnitude > 1e-3 then -- a lock of hair, not a stick: soft, full in the middle of its turn, thin where it goes under
				local front = clamp(p.Z / 0.085 * 0.5 + 0.5, 0, 1)
				local w = 0.075 + 0.03 * front
				local cf = CFrame.lookAt((last + p) / 2, p, V3(0, 0, 1))
				local d = (last - p).Magnitude
				table.insert(e, { k = "ball", cf = cf, size = V3(w, w * 0.72, d * 1.9 + 0.02), color = lerpc(lerpc(INK, dim[j + 1], 0.5 + 0.4 * front), WHITE, 0.18 * front), shine = true })
				if i % 2 == 0 and front > 0.45 then table.insert(e, { k = "ball", cf = cf * CF(0.01, w * 0.34, 0), size = V3(0.012, 0.012, d * 2.6), color = WHITE, neon = true, tr = 0.75 - 0.6 * front }) end -- the shine of it
			end
			last = p
		end
		-- and the loose ends
		if not self.phase then
			local rest = V3((j - 1) * 0.95, 0, 0.35)
			local side = j - 1
			local moving = self.side == side and self.cross < 0.24
			if moving then rest = rest * (1 - 0.8 * sin(self.cross / 0.24 * pi)) + V3(0, 0.1 * sin(self.cross / 0.24 * pi), 0.95 * sin(self.cross / 0.24 * pi)) end
			local to = V3(CX, REST - 0.05, 0) + rest + V3(0.05 * sin(t * 1.7 + j), 0.05 * sin(t * 2.1 + j * 2), 0)
			for i = 1, 5 do
				local q = i / 5
				local p = last:Lerp(to, q) + V3(0.1 * sin(q * pi) * side, -0.12 * sin(q * pi), 0.05 * sin(t * 2 + q * 5))
				thread(e, last:Lerp(to, (i - 1) / 5) + V3(0.1 * sin((i - 1) / 5 * pi) * side, -0.12 * sin((i - 1) / 5 * pi), 0.05 * sin(t * 2 + (i - 1) / 5 * 5)), p, 0.024, lerpc(dim[j + 1], WHITE, 0.25), NEON)
			end
			if side == -1 then self.LP, self.LD = to, (last - to) * V3(1, 1, 0.25) elseif side == 1 then self.RP, self.RD = to, (last - to) * V3(1, 1, 0.25) end
		end
	end
	local pulse = 0
	if not self.phase then
		-- which one is next, and when
		for a = 0, 1 do
			local i = self.i + a
			local s = self.turn[i]
			if s then
				local left = self.at0 + (i - 1) * self.beat - t
				local p = (if s < 0 then self.LP else self.RP) + V3(0, 0.03, 0.12)
				if a == 0 then
					local r = 0.17 + 0.62 * clamp(left / self.beat, 0, 1.4)
					for q = 0, 15 do local b = q / 16 * 2 * pi + t ball(e, p + V3(cos(b) * r, sin(b) * r, 0), 0.02, lerpc(GOLD, WHITE, clamp(1 - abs(left) * 6, 0, 1)), NEON) end
					ball(e, p, 0.09, WHITE, NEON)
					ball(e, p, 0.22, col, glow(0.72))
				else ball(e, p + V3(0, -0.24, 0), 0.03, GOLD, glow(0.4)) end
			end
		end
		pulse = max(0, 1 - self.cross * 3)
	else
		if k > 0.2 then lit(e, (self.tp - 0.7) / 1.1, col) end
		self.LP, self.RP = away(V3(CX - 0.6, 4.0, 0.45), (self.tp - 0.35) / 0.9, -1), away(V3(CX + 0.62, 4.0, 0.45), (self.tp - 0.35) / 0.9, 1)
	end
	-- dust of it in the air
	for i = 1, 14 do
		local a = i * 2.4 + t * 0.35
		ball(e, V3(CX + cos(a) * (0.7 + 0.08 * i), 3.2 + ((i * 0.37 + t * 0.22) % 2.3), 0.1 + 0.5 * sin(a)), 0.012 + 0.01 * pulse, SILVER, glow(0.25))
	end
	local held = not self.phase
	local h, x = pinchAt(self, self.RP, -0.15, held and self.RD)
	o.right = { hand = h, x = x }
	o.left = leftAt(self, self.LP, -0.15, held and self.LD)
	o.light = { p = V3(CX, 3.9, 0.9), color = col, b = 1.5 + 1.6 * pulse + (if self.phase then 1.5 * sin(min(1, self.tp / 1.4) * pi) else 0) }
	return o
end

-- ═════════ SERPENT SCALE: the water in it remembers its owner. Keep your hand by its head and it winds itself in ═════════
local Charm = class("charm")
function Charm.new(c)
	local self = coreBase("charm", c, Charm)
	self.plane = { o = V3(HOLE.X, 4.2, 0.75), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 5, h = 3.2 }
	self.goal, self.at = V2(1.0, 0), V2(1.8, -1.2)
	self.ang, self.w, self.dir, self.calm, self.turnAt, self.path = 0.6, 0, 1, 0, 2.6, {}
	self.inside, self.all = 0, 0
	self.prompt = "Keep your hand by its head. It turns when it pales"
	self:eye(0, V3(HOLE.X + 0.15, 4.75, 5.6), V3(HOLE.X + 0.1, 4.05, 0), 42)
	self:swim(0)
	return self
end
function Charm:swim(dt)
	local r = 1.25 - 0.75 * self.calm
	local want = self.dir * (1.55 + 0.4 * self.calm) * self.pace
	self.w = near(self.w, want, dt, 4)
	self.ang += self.w * dt
	self.head = V3(HOLE.X + r * sin(self.ang), 5.0 - 1.05 * self.calm + 0.28 * sin(self.t * 1.3), 0.05 + r * 0.6 * cos(self.ang))
	table.insert(self.path, 1, self.head)
	if #self.path > 260 then table.remove(self.path) end
	self.trail = near(self.trail or 1, 60 * dt, dt, 2) -- a step of the path is this much of a sixtieth: the body is as long at any frame rate
end
function Charm:step(dt, inp)
	self.t += dt
	if self.phase then
		self.tp += dt
		self:eye(dt, V3(HOLE.X - 0.5, 4.5, 5.2), V3(HOLE.X + 0.15, 3.5, 0), 42)
		if self.tp > 2.1 then self.done = true end
		return self:take()
	end
	if not inp.u then -- a stick is held by what it follows: it slows by the head and drifts along with it, or a thumb a little behind swings past it again and again
		local q = V2(self.head.X - self.plane.o.X, self.head.Y - self.plane.o.Y)
		local far = (q - self.at).Magnitude
		if far < 1.1 and abs(inp.sx or 0) + abs(inp.sy or 0) > 0.15 then -- only while he steers: it does not play by itself
			local k = 0.35 + 0.65 * far / 1.1
			inp = { sx = (inp.sx or 0) * k, sy = (inp.sy or 0) * k }
			self.goal = self.goal:Lerp(q, 1 - exp(-dt * (0.1 + self.easy)))
		end
	end
	self.H = self:lead(dt, inp, 4.4, V2(-2, -1.5), V2(2, 1.4))
	self.turnAt -= dt
	if self.turnAt < 0.45 and not self.pale then self.pale = true self:say("warn", { p = self.head }) end
	if self.turnAt <= 0 then
		self.turnAt, self.pale = self.r(1.5, 3.0) / self.pace * (1 + 0.4 * self.easy), false
		self.dir = -self.dir
		self:say("dash", { p = self.head })
	end
	self:swim(dt)
	local d = (V2(self.head.X - self.plane.o.X, self.head.Y - self.plane.o.Y) - self.at).Magnitude
	self.on = d < 0.6 * (1 + 0.4 * self.easy)
	if self.t > 0.9 then
		self.all += dt
		if self.on then self.inside += dt self.calm = min(1, self.calm + dt / (6.4 + 0.2 * self.level)) else self.calm = max(0, self.calm - dt * 0.05) end
	end
	if self.on ~= self.was then self.was = self.on self:say(if self.on then "hold" else "lost", { p = self.head }) end
	if self.calm >= 1 or self.t > 32 then
		self.phase, self.tp, self.prompt = "in", 0, ""
		self:say("in", { p = HOLE, praise = "Charmed" })
	end
	self:eye(dt, V3(HOLE.X + 0.15, 4.75, 5.6), V3(HOLE.X + 0.1, 4.05, 0), 42)
	return self:take()
end
function Charm:score() return if self.all < 0.1 then 0 else clamp(self.inside / self.all * 1.18 * (0.2 + 0.8 * self.calm), 0, 1) end
function Charm:progress() return if self.phase then 1 else self.calm end
function Charm:picture()
	local o = { cam = self.cam, fov = self.fov, wand = UPRIGHT, props = {}, extra = {}, arm = ARM }
	local e, t = o.extra, self.t
	local sea, foam = lerpc(self.tint, rgb("#1f9fb0"), 0.4), rgb("#bff6ff")
	local n = 30
	local last = nil
	for i = n, 0, -1 do
		local j = i * 0.115 -- how far behind the head, in units
		local p
		if self.phase then
			local s = j - self.tp * 2.6 -- it pours itself down the hole, head first
			if s > 0 then
				local a = self.ang - self.dir * s * 1.1
				p = HOLE + V3(sin(a) * min(0.5, s * 0.3), 0.1 + s * 0.42, cos(a) * min(0.4, s * 0.26))
			end
		else
			local q = self.path[min(#self.path, 1 + floor(i * 6.4 / max(0.3, self.trail or 1)))]
			p = q or self.head
			p += V3(0, 0.07 * sin(t * 7 - i * 0.7) + 0.02 * i * self.calm, 0)
		end
		if p then
			local k = i / (n + 1)
			local r = 0.035 + 0.115 * (1 - k ^ 1.7) * (0.75 + 0.25 * min(1, i / 3))
			local pale = if self.pale then 0.6 else 0
			local skin = lerpc(lerpc(INK, sea, 0.78), foam, pale + 0.1 * (i % 2))
			if last and (last - p).Magnitude < 1 and (last - p).Magnitude > 1e-3 then -- a wet back with rings on it, a pale belly, and its own light under the skin
				local mid, d = (last + p) / 2, (last - p).Magnitude
				local cf = CFrame.lookAt(mid, p, V3(0, 1, 0.01))
				local back = lerpc(skin, INK, if i % 4 < 2 then 0.5 else 0.12)
				table.insert(e, { k = "ball", cf = cf, size = V3(2 * r, 2 * r, d * 1.9 + r * 0.7), color = back, shine = true })
				table.insert(e, { k = "ball", cf = cf * CF(0, -r * 0.35, 0), size = V3(1.6 * r, 1.5 * r, d * 1.8 + r * 0.5), color = lerpc(foam, sea, 0.35), shine = true })
				if i % 2 == 1 then for _, z in { -1, 1 } do table.insert(e, { k = "ball", cf = cf * CF(z * r * 0.86, r * 0.18, 0), size = V3(0.03, 0.035, 0.07) * (1 - 0.6 * k), color = foam, neon = true, tr = 0.1 + 0.4 * k }) end end
			end
			if i % 2 == 0 and i > 0 and i < n - 3 then -- a crest of light along its back
				local up = V3(0, 1, 0)
				thread(e, p + up * r * 0.7, p + up * (r + 0.09 * (1 - k) + 0.02 * sin(t * 8 - i)), 0.012, foam, glow(0.15))
			end
			if i == 0 then
				local f = V3(cos(self.ang) * self.dir, -0.12, 0).Unit
				local hd = CFrame.lookAt(p, p + f)
				table.insert(e, { k = "ball", cf = hd, size = V3(0.28, 0.25, 0.42), color = lerpc(skin, INK, 0.15), shine = true })
				table.insert(e, { k = "ball", cf = hd * CF(0, -0.03, -0.18), size = V3(0.2, 0.15, 0.32), color = lerpc(skin, foam, 0.15), shine = true })
				table.insert(e, { k = "ball", cf = hd * CF(0, -0.085, -0.1), size = V3(0.24, 0.12, 0.36), color = lerpc(foam, sea, 0.3), shine = true })
				for _, z in { -1, 1 } do
					ball(e, p + f * 0.1 + V3(0, 0.075, 0.12 * z), 0.036, GOLD, NEON)
					ball(e, p + f * 0.13 + V3(0, 0.08, 0.14 * z), 0.018, INK)
					thread(e, p + V3(0, 0.08, 0.06 * z), p - f * 0.22 + V3(0, 0.24 + 0.04 * sin(t * 6), 0.1 * z), 0.018, foam, glow(0.1)) -- its ears are fins
				end
				if self.on then ball(e, p, 0.34, foam, glow(0.88)) end
			end
			last = p
		end
	end
	-- drops fall from it
	for i = 1, 9 do
		local k = (t * 0.9 + i * 0.37) % 1
		local q = self.path[min(#self.path, 6 + i * 9)]
		if q and not self.phase then ball(e, q + V3(0, -1.2 * k * k, 0), 0.022 * (1 - k), foam, glow(0.2)) end
	end
	if self.phase then
		if self.tp > 0.5 then lit(e, (self.tp - 0.5) / 1.4, sea) end
		self.H0 = self.H0 or self.H
		self.H = away(self.H0, (self.tp - 0.2) / 0.9, 1)
	end
	-- the hand plays it like a flute: palm to its head wherever it swims, the fingers one after another, slower as it calms. When it pales they stop, wide open, and the hand leans the way it is going to turn
	local fear = near(self.fear or 0, if self.pale and not self.phase then 1 else 0, 1 / 60, 9)
	self.fear = fear
	local at = self.H + V3(0.95, -1.3, 0.46 + 0.12 * fear)
	local d = self.head - (self.H + V3(0.5, -0.5, 0.3))
	d = V3(-0.8, 0.1, 0.45) + (if d.Magnitude > 0.05 then d.Unit * 0.55 else V3(0, 0, 0))
	local sway = 0.3 * sin(t * 1.9) * (1 - fear) + 0.3 * self.dir * fear * (if self.turnAt < 0.45 then -1 else 0)
	local F = V3(-0.22 + sway, 0.9, -0.42 + 0.12 * cos(t * 1.9)).Unit
	local X_ = -(d - F * d:Dot(F)).Unit
	local hx = mix(OPEN, EASY, 0.3)
	local beat = 6.2 - 2.4 * self.calm
	for i = 1, 5 do
		local wave = max(0, sin(t * beat - (i - 1) * 0.85)) * (1 - fear) * (if i == 1 then 0.35 else 1)
		hx[i][2] += 0.42 * wave - 0.22 * fear
		hx[i][3] += 0.5 * wave - 0.2 * fear
		hx[i][4] += 0.24 * wave - 0.08 * fear
		hx[i][1] *= 1 + 0.9 * fear
	end
	o.right = { hand = CFrame.fromMatrix(at, X_, (-F):Cross(X_), -F), x = hx }
	o.light = { p = self.head + V3(0, 0.1, 0.6), color = lerpc(sea, foam, 0.25), b = 1.6 + (if self.on then 1.1 else 0) }
	return o
end

-- ═════════ PHOENIX PLUME: it burns to nothing in your fingers. Catch the live embers and it comes back ═════════
local Rebirth = class("rebirth")
function Rebirth.new(c)
	local self = coreBase("rebirth", c, Rebirth)
	self.plane = { o = V3(X1 + 0.35, 3.0, 0.45), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 6, h = 3.4 }
	self.goal, self.at = V2(0.6, -0.4), V2(1.6, -1.6)
	self.need = 9 + floor(self.level / 2)
	self.got, self.lost, self.ash, self.next, self.fall, self.fly, self.grow = 0, 0, 0, 0.5, {}, {}, 0
	self.prompt = "Catch the bright embers. Let the ash go by"
	self:eye(0, V3(X1 + 0.35, 4.0, 6.5), V3(X1 + 0.35, 3.45, 0), 44)
	return self
end
function Rebirth:step(dt, inp)
	self.t += dt
	if self.phase then
		self.tp += dt
		self:eye(dt, V3(X1 - 0.1, 4.5, 6.2), V3(X1 - 0.05, 3.9, 0), 46)
		if self.tp > 2.6 then self.done = true end
		return self:take()
	end
	self.H = self:lead(dt, inp, 5.6, V2(-2.6, -1.3), V2(2.6, 0.8))
	self.next -= dt
	if self.next <= 0 then
		self.next = self.r(0.5, 0.85) / self.pace * (1 + 0.25 * self.easy)
		local ash = self.r() < 0.16 + 0.03 * self.level
		-- never two at opposite ends at once: it can always be done
		local x = clamp((self.lastX or 0) + self.r(-1.9, 1.9), -2.3, 2.3)
		if ash then x = self.r(-2.3, 2.3) else self.lastX = x end
		table.insert(self.fall, { x = x, y = 2.1, s = self.r(0, 6), v = self.r(0.95, 1.35) * (0.85 + 0.12 * self.pace), ash = ash, p = V3(0, 0, 0) })
	end
	for i = #self.fall, 1, -1 do
		local q = self.fall[i]
		q.y -= q.v * dt
		local x = q.x + 0.3 * sin(self.t * 1.9 + q.s)
		q.p = self.plane.o + V3(x, q.y, 0.1 * sin(self.t * 2.3 + q.s))
		if (V2(x, q.y) - self.at).Magnitude < 0.42 * (1 + 0.3 * self.easy) then
			table.remove(self.fall, i)
			if q.ash then
				self.ash += 1
				self.ashAt = self.t
				self.hits += 1
				self.got = max(0, self.got - 1)
				self:say("ashes", { p = q.p })
			else
				self.got += 1
				self.gotAt = self.t
				table.insert(self.fly, { a = q.p, t = 0 })
				self:say("ember", { p = q.p, n = self.got, praise = if self.got % 5 == 0 then "Burning bright" else nil })
			end
		elseif q.y < -1.9 then
			table.remove(self.fall, i)
			if not q.ash then self.lost += 1 self:say("lost", {}) end
		end
	end
	for i = #self.fly, 1, -1 do
		local q = self.fly[i]
		q.t += dt / 0.55
		if q.t >= 1 then table.remove(self.fly, i) self.grow = self.got / self.need self:say("kindle", { p = HOLE }) end
	end
	if self.got >= self.need and #self.fly == 0 or self.t > 34 then
		self.phase, self.tp, self.prompt = "in", 0, ""
		self:say("reborn", { p = HOLE + V3(0, 1, 0.2), praise = "Reborn" })
	end
	self.show = near(self.show or 0.22, 0.22 + 0.78 * self.grow, dt, 5)
	self:eye(dt, V3(X1 + 0.35, 4.0, 6.5), V3(X1 + 0.35, 3.45, 0), 44)
	return self:take()
end
function Rebirth:score() return clamp((1 - 0.05 * self.lost - 0.08 * self.ash) * min(1, self.got / self.need), 0, 1) end
function Rebirth:progress() return if self.phase then 1 else min(1, self.got / self.need) * 0.95 end
function Rebirth:picture()
	local o = { cam = self.cam, fov = self.fov, wand = UPRIGHT, props = {}, extra = {}, arm = ARM, armL = V3(-ARM.X, ARM.Y, ARM.Z) }
	local e, t = o.extra, self.t
	local FIRE, DEEP = rgb("#ffb43c"), rgb("#ff5a1a")
	local L = K.LONG[self.model]
	local top = HOLE + V3(0, 0.05, 0.02)
	if self.phase then
		local up = smooth(self.tp / 0.55)
		local sink = smooth((self.tp - 1.5) / 0.8)
		o.props.plume = if sink > 0 then sinking(self, self.model, sink) else { cf = CF(top + V3(0, L, 0)) * HANG * CF(0, 0, -L), scale = V3(1, 1, 1) }
		-- for a breath it is the whole bird
		local open = sin(clamp(self.tp / 1.9, 0, 1) * pi) ^ 0.6
		local flap = 0.35 * sin(self.tp * 6.5)
		local c = top + V3(0, 1.0, -0.1)
		for _, s in { -1, 1 } do
			for f = 0, 6 do -- seven long feathers a wing
				local a = 0.15 + f * 0.2 + flap * (1 - f / 9)
				local len = (2.35 - 0.17 * f) * open * up
				local last = c
				for i = 1, 5 do
					local q = i / 5
					local p = c + V3(s * cos(a) * len * q, sin(a) * len * q + 0.55 * q * (1 - q) * 2 - 0.35 * q * q, -0.25 * q)
					thread(e, last, p, 0.07 * (1 - q * 0.75) * open + 0.008, lerpc(FIRE, DEEP, q + f * 0.05), { neon = true, tr = 0.1 + 0.5 * q * (1 - open * 0.5) })
					last = p
				end
			end
		end
		for i = 1, 5 do -- its neck and head
			local q = i / 5
			ball(e, c + V3(0.05 * sin(q * 5), 0.1 + 0.75 * q * up, 0.1 * q), (0.15 - 0.09 * q) * open + 0.01, lerpc(DEEP, WHITE, q), glow(0.1))
		end
		ball(e, c, 0.55 * open + 0.02, FIRE, glow(0.8))
		o.light = { p = c + V3(0, 0.2, 1.1), color = FIRE, b = 1 + 6.5 * open }
		if sink > 0.5 then lit(e, (self.tp - 1.9) / 0.7, FIRE) end
		self.H0 = self.H0 or self.H
		self.H = away(self.H0, self.tp / 0.8, 1)
	else
		-- what there is of the feather again, from the quill up
				
		o.props.plume = { cf = CF(top + V3(0, L * self.show, 0)) * HANG * CF(0, 0, -L * self.show), scale = V3(0.55 + 0.45 * self.show, 0.55 + 0.45 * self.show, self.show) }
		for i = 1, 16 do -- it burns: tongues of fire all the way up it
			local q = (t * (1.1 + 0.07 * i) + i * 0.618) % 1
			local up = (i % 6) / 6 * L * self.show
			local at = top + V3((0.03 + 0.1 * q) * sin(i * 3 + t * 4), up + q * 0.55, 0.05 * cos(i * 2 + t))
			local h = 0.3 * (1 - q) * (0.5 + 0.6 * self.show)
			thread(e, at, at + V3(0.05 * sin(t * 9 + i), h + 0.01, 0), 0.05 * (1 - q) * (0.5 + 0.7 * self.show) + 0.004, lerpc(FIRE, DEEP, 0.2 + q), { neon = true, tr = 0.05 + 0.4 * q, fire = true })
		end
		ball(e, top + V3(0, L * self.show * 0.5, 0), 0.35 + 0.45 * self.show, DEEP, glow(0.88))
		for i = 1, 26 do -- and the air is full of it
			local q = (t * 0.28 + i * 0.618) % 1
			ball(e, V3(X1 + 0.35 + 3 * sin(i * 12.9) + 0.2 * sin(t + i), 5.3 - 4.6 * q, -0.5 + 0.6 * cos(i * 7)), 0.017, lerpc(FIRE, DEEP, q), glow(0.2 + 0.5 * q))
		end
		for _, q in self.fall do
			if q.ash then
				for i = 0, 2 do ball(e, q.p + V3(0.07 * cos(i * 2 + t + q.s), 0.05 * sin(i * 2 + t), 0), 0.09 - 0.018 * i, rgb("#5d5856"), nil) end
			else
				ball(e, q.p, 0.095, WHITE, NEON)
				ball(e, q.p, 0.2 + 0.02 * sin(t * 14 + q.s), FIRE, glow(0.55))
				for i = 1, 4 do ball(e, q.p + V3(0.05 * sin(t * 9 + i * 2 + q.s), 0.13 * i, 0), 0.055 - 0.01 * i, lerpc(FIRE, DEEP, i / 4), glow(0.2 + 0.15 * i)) end
			end
		end
		for _, q in self.fly do
			local a = smooth((q.t - 0.24) / 0.76) -- it lies in the palms for a moment before it is thrown
			q.a = q.a:Lerp(if q.t < 0.24 then self.H + V3(0, -0.28, 0.12) else q.a, 0.3)
			ball(e, q.a:Lerp(top + V3(0, L * self.show, 0), a) + V3(0, 0.9 * sin(a * pi), 0.2 * sin(a * pi)), 0.09, WHITE, NEON)
			ball(e, q.a:Lerp(top + V3(0, L * self.show, 0), max(0, a - 0.1)) + V3(0, 0.9 * sin(max(0, a - 0.1) * pi), 0.2 * sin(max(0, a - 0.1) * pi)), 0.07, FIRE, glow(0.4))
		end
		o.light = { p = top + V3(0.1, 0.5, 0.7), color = FIRE, b = 2.8 + 3 * self.show + 0.3 * sin(t * 11) }
	end
	-- two hands, a bowl: it gives under what falls in, closes a little, and tosses it up into the feather. Ash burns: they fly apart and shake it off
	local got = self.gotAt and t - self.gotAt or 9
	local ouch = self.ashAt and max(0, 1 - (t - self.ashAt) / 0.7) or 0
	local dip = if got < 0.14 then smooth(got / 0.14) elseif got < 0.5 then 1 - 1.5 * smooth((got - 0.14) / 0.14) + 0.5 * smooth((got - 0.28) / 0.22) else 0
	local part = if self.phase then smooth(self.tp / 0.5) else 0
	for _, side in { "right", "left" } do
		local m = if side == "left" then -1 else 1
		local w = 0.05 * sin(t * 1.7 + m) + 0.24 * ouch * sin(ouch * 22 + m)
		local at = V3(self.H.X * m, self.H.Y, self.H.Z) + V3(0.53 + 0.35 * ouch + 0.6 * part, -0.62 - 0.17 * dip + w * 0.4, 0.5)
		local fwd = V3(-0.17 + 0.25 * part + 0.2 * ouch, 0.62 - 0.3 * dip - 0.3 * part, -0.75)
		local lift = 0.72 + 0.2 * dip - 0.75 * part + 0.9 * ouch * sin(ouch * 22 + m) -- the thumbs are the rim of it, the little fingers its bottom
		local cup = CFrame.lookAt(at, at + fwd, V3(cos(lift), sin(lift), 0.15)) -- palm up
		o[side] = { hand = cup, x = mix(OPEN, EASY, clamp(0.85 + 0.45 * dip - 0.6 * ouch - 0.6 * part, 0, 1.35)) }
	end
	return o
end

-- ═════════ DRAGON HEARTSTRING: it is still beating. Beat with it, slower and slower, until it is yours ═════════
local Heart = class("heart")
function Heart.new(c)
	local self = coreBase("heart", c, Heart)
	self.breath = if string.find(c.core or "", "tempest") then "storm" elseif string.find(c.core or "", "pale") then "frost" else "fire"
	self.hue = if self.breath == "storm" then rgb("#7fb0ff") elseif self.breath == "frost" then rgb("#e4f2ff") else rgb("#ff5a24")
	self.n = 12 + floor(self.level / 4) * 2
	self.beats = {}
	local at, gap = 1.6, 0.98 / self.pace
	for i = 1, self.n / 2 do -- two and a rest, two and a rest: a heart. It slows as it calms
		local k = (i - 1) / (self.n / 2 - 1)
		local short = 0.36 + 0.1 * k
		table.insert(self.beats, at)
		table.insert(self.beats, at + short * (1 + 0.15 * self.easy))
		at += short + gap * (0.82 + 0.5 * k) + (if self.level >= 7 and i % 3 == 0 then 0.35 else 0)
	end
	self.beats[self.n] += 1.15 -- before the very last one it holds its breath
	self.trust, self.dark = 0, 0 -- how well the two of you beat together: the better, the less there is to see. Then it is only heard and felt
	self.i, self.thump, self.wild, self.run = 1, 9, 1, 0
	self.prompt = "{press} with every beat"
	self:eye(0, V3(HOLE.X + 0.1, 4.75, 5.2), V3(HOLE.X + 0.1, 4.28, 0), 35)
	return self
end
function Heart:step(dt, inp)
	self.t += dt
	self.thump += dt
	self.hurt = max(0, (self.hurt or 0) - dt)
	if self.phase then
		self.tp += dt
		self.dark = near(self.dark, 0, dt, 5)
		self:eye(dt, V3(HOLE.X - 0.5, 4.6, 5.1), V3(HOLE.X + 0.1, 3.5, 0), 42)
		if self.tp > 1.9 then self.done = true end
		return self:take()
	end
	local at = self.beats[self.i]
	local off = self.t - at
	local lag = self.lag or 0 -- always late by the same is in time (as in the weave)
	if off >= 0 and not self.rung then self.rung = true self.thump = 0 self:say("beat", { p = V3(HOLE.X, 4.4, 0.3), n = self.i }) end
	local w = 0.115 * (1 + 0.7 * self.easy)
	local function next(q)
		self.good += q
		self.i += 1
		self.rung = false
		self.trust = if q >= 0.8 then min(1, self.trust + 0.26) elseif q > 0.3 then self.trust * 0.7 else 0
		self.wild = max(0, self.wild + (if q >= 0.8 then -1.25 / self.n elseif q > 0 then -0.6 / self.n else 0.8 / self.n))
		if self.i > self.n then
			self.phase, self.tp, self.prompt = "in", 0, ""
			self:say("in", { p = HOLE, praise = if self.miss == 0 then "One heartbeat" else "It's yours" })
		end
	end
	if (inp.press or inp.tap) and self.t > 0.9 then
		if off > -0.3 then
			local a = abs(off - lag)
			self.lag = clamp(lag + (off - lag) * 0.45, 0, 0.22)
			local q = if a < w * 0.7 then 1 elseif a < w * 1.4 then 0.8 elseif a < 0.26 then 0.4 else 0.1
			self.run = if q >= 0.8 then self.run + 1 else 0
			self:say("match", { p = V3(HOLE.X, 4.4, 0.4), q = q, praise = if self.run > 0 and self.run % 6 == 0 then "Together" else nil })
			self.flash = q
			next(q)
		else
			self.miss += 1
			self.hits += 1
			self.hurt = 0.35
			self.run, self.trust = 0, 0
			self.good -= 0.4
			self:say("kick", { p = V3(HOLE.X, 4.4, 0.4) })
		end
	elseif off > 0.26 + lag then
		self.miss += 1
		self.hurt = 0.35
		self.run = 0
		self:say("kick", { p = V3(HOLE.X, 4.4, 0.4) })
		next(0)
	end
	self.flash = max(0, (self.flash or 0) - dt * 3)
	self.dark = near(self.dark, if self.phase then 0 else self.trust, dt, if self.trust > self.dark then 1.8 else 7)
	self.prompt = if self.phase then "" elseif self.i == self.n and self.t > self.beats[self.n - 1] + 0.3 then "It holds its breath. Wait for it" elseif self.dark > 0.55 then "Don't look. Listen" elseif self.i < 7 then "{press} with every beat" else ""
	self:eye(dt, V3(HOLE.X + 0.1, 4.75, 5.2 - 0.35 * self.dark), V3(HOLE.X + 0.1, 4.28, 0), 35)
	return self:take()
end
function Heart:score() return clamp(self.good / self.n, 0, 1) end
function Heart:progress() return min(1, (self.i - 1) / self.n) end
function Heart:picture()
	local o = { cut = self.phase or "", cam = self.cam, fov = self.fov, wand = UPRIGHT, props = {}, extra = {}, arm = ARM }
	local e, t = o.extra, self.t
	local C = V3(HOLE.X, 4.42, 0.12)
	local beat = exp(-self.thump * 7)
	local wild = if self.phase then 0 else self.wild
	local sh = 0.05 * wild + 0.2 * self.hurt
	local wide = 1.12 + 0.12 * beat
	local lp, rp = C + V3(-wide, 0.05 + sh * sin(t * 13), 0.1), C + V3(wide, 0.05 + sh * cos(t * 11), 0.1)
	if self.phase then
		local k = smooth(self.tp / 0.6) -- turned upright and pushed home
		lp = lp:Lerp(HOLE + V3(-0.75, 0.3, 0.3), k)
		rp = rp:Lerp(HOLE + V3(0.02, 1.7 - 1.7 * smooth((self.tp - 0.6) / 0.6), 0.05), k)
	end
	local tail = if self.phase then lp:Lerp(HOLE + V3(0, 0, 0.02), smooth(self.tp / 0.5)) else lp
	-- the string: a knot of muscle, cords laid round a fire. With every beat it draws itself together and swells, and the fire shows in the seams
	local wave = clamp(self.thump * 3.2, 0, 1.4) -- the beat runs along it from the left fist to the right one
	local cords, n = 7, 13
	local from, to = if self.phase then tail else lp + (rp - lp).Unit * 0.02, if self.phase then rp else rp + (lp - rp).Unit * 0.02
	if not self.phase then from, to = lp + (lp - rp).Unit * 0.34, rp + (rp - lp).Unit * 0.34 end
	local long = (to - from).Magnitude
	local slim = if self.phase then 1 - 0.75 * smooth(self.tp / 0.7) else 1 -- it goes into the wand as thin as a string
	local dirk = rgb("#3a0c0c")
	local flesh = lerpc(rgb("#8a1a14"), self.hue, if self.breath == "fire" then 0.15 else 0.4)
	for j = 0, cords - 1 do
		local last
		for i = 0, n do
			local k = i / n
			local m = if self.phase then k else clamp((k - 0.23) / 0.54, 0, 1) -- as thick as the fists are closed where they hold it
			local hump = sin(m * pi) ^ 2 * slim
			local here = exp(-((k - wave) / 0.22) ^ 2) * (1 - clamp(self.thump * 1.6 - 0.5, 0, 1))
			local a = k * 3.4 + j / cords * 2 * pi + 0.25 * sin(t * 0.7)
			local r = 0.03 + (0.2 + 0.08 * beat + 0.07 * here) * hump * (1 + 0.16 * sin(j * 2.4))
			local p = from:Lerp(to, k) + V3(sh * sin(m * pi) * sin(t * 17 + k * 9) * 1.5, cos(a) * r - 0.1 * hump + sh * sin(m * pi) * cos(t * 21 + k * 7) * 1.5, sin(a) * r)
			if last and (last - p).Magnitude > 0.001 then
				local d = p - last
				local w = (0.05 + (0.15 + 0.03 * beat) * hump) * min(1, long / 0.6) -- muscle: long soft swellings that lie over one another, no joints
				table.insert(e, { k = "ball", cf = CFrame.lookAt((p + last) / 2, p), size = V3(w, w * (1 + 0.25 * hump), d.Magnitude * 1.7 + w * 0.5), color = lerpc(lerpc(dirk, flesh, 0.3 + 0.6 * (0.5 + 0.5 * cos(a - 0.6))), self.hue, clamp(0.6 * here + 0.12 * beat, 0, 0.85)), shine = true })
			end
			last = p
		end
	end
	if not self.phase then
		-- the fire inside it
		local along = (rp - lp).Unit
		local core = CFrame.lookAt(C + V3(0, -0.1, 0), C + V3(0, -0.1, 0) + along)
		table.insert(e, { k = "ball", cf = core, size = V3(0.34 + 0.14 * beat, 0.34 + 0.14 * beat, 1.0 + 0.1 * beat), color = lerpc(self.hue, WHITE, 0.25 + 0.5 * beat), neon = true, fire = true })
		
		-- veins of light on the skin of it
		for q = 0, 2 do
			local last
			for i = 0, 7 do
				local k = 0.24 + 0.52 * i / 7
				local m = (k - 0.2) / 0.6
				local a = k * 3.4 + (q * 2 + 0.5) / cords * 2 * pi + 0.25 * sin(t * 0.7)
				local r = (0.245 + 0.1 * beat) * sin(m * pi) ^ 2 + 0.03
				local p = from:Lerp(to, k) + V3(0, cos(a) * r - 0.1 * sin(m * pi) ^ 2, sin(a) * r)
				if last then thread(e, last, p, 0.016 + 0.016 * exp(-((k - wave) / 0.16) ^ 2), lerpc(self.hue, WHITE, 0.3 + 0.6 * exp(-((k - wave) / 0.16) ^ 2)), NEON) e[#e].fire = true end
				last = p
			end
		end
		local seen = 1 - smooth((self.dark - 0.25) / 0.5) -- together: nothing to look at any more
		-- rings close in on it: one for each beat to come
		for a = 0, 2 do
			local at = self.beats[self.i + a]
			if at then
				local left = at - t
				if left < 1.15 and left > -0.2 and seen > 0.02 and a < 2 then
					local r = 0.42 + 1.05 * max(0, left)
					local hit = a == 0 and abs(left) < 0.1
					for q = 0, 23 do local b = q / 24 * 2 * pi ball(e, C + V3(cos(b) * r, -0.12 + sin(b) * r, 0.25), if hit then 0.03 else 0.017, if hit then WHITE else GOLD, glow(1 - seen * (1 - clamp(left * 0.7 - 0.1 + a * 0.15, 0, 0.8)))) end
				end
			end
		end
		if seen > 0.02 then for q = 0, 23 do local b = q / 24 * 2 * pi ball(e, C + V3(cos(b) * 0.42, -0.12 + sin(b) * 0.42, 0.25), 0.012, WHITE, glow(1 - 0.65 * seen)) end end
		-- what it breathes when it is angry
		local m = floor(3 + 13 * wild)
		if self.breath == "storm" then
			for s = 1, 1 + floor(3 * wild) do
				local a = floor(t * 12 + s * 5) * 2.4 + s * 2
				local last = C
				for i = 1, 6 do
					local p = C + V3(cos(a), sin(a), 0.2) * (0.24 * i) + V3(sin(i * 9 + a * 5), cos(i * 7 + a * 3), 0) * 0.1
					thread(e, last, p, 0.02 - 0.002 * i, lerpc(WHITE, self.hue, i / 7), NEON)
					last = p
				end
			end
		else
			for i = 1, m do
				local k = (t * (if self.breath == "fire" then 1.3 else 0.5) + i * 0.618) % 1
				local x = sin(i * 12.9) * 0.95
				local dir = if self.breath == "fire" then 1 else -1
				if dir > 0 then -- tongues of flame that lick up off its back
					local x2 = sin(i * 12.9) * 0.5
					local h = 0.34 * sin(k * pi) * (0.6 + 0.4 * sin(i * 5)) * (0.7 + 0.6 * beat)
					if h > 0.03 then table.insert(e, { k = "ball", cf = CF(C + V3(x2 + 0.05 * sin(t * 6 + i), 0.12 + 0.12 * cos(x2 * 3) + h * 0.4 + 0.2 * k, 0.1 * cos(i * 7))) * A(0, 0, 0.35 * sin(t * 7 + i * 2)), size = V3(0.09 * (1 - 0.6 * k), h, 0.06), color = lerpc(rgb("#ffd070"), self.hue, k), neon = true, fire = true, tr = 0.1 + 0.6 * k }) end
				else ball(e, C + V3(x + 0.1 * sin(t * 5 + i), dir * k * 0.95 - 0.05, 0.1 * cos(i * 7)), 0.036, lerpc(WHITE, self.hue, 0.2 + k), glow(0.15 + 0.6 * k)) end
			end
		end
	elseif self.tp > 0.9 then lit(e, (self.tp - 0.9) / 0.9, self.hue) end
	if self.phase then
		o.right = fistAt(self, "right", rp, if (rp - tail).Magnitude > 0.05 then rp - tail else V3(0, 1, 0), self.walk.g.rope, o.arm)
		o.left = leftAt(self, lp, 0)
	else -- both fists on it, thumbs to the middle
		o.right = fistAt(self, "right", rp, lp - rp, self.walk.g.rope, o.arm)
		o.left = fistAt(self, "left", lp, rp - lp, self.walk.g.rope, o.arm)
	end
	o.light = { p = C + V3(0, 0, 0.9), color = self.hue, b = 0.9 - 0.45 * self.dark + 3.6 * beat + 0.8 * (self.flash or 0) }
	o.dim = 1 - 0.86 * self.dark
	return o
end

-- ═════════ on the rest by the fire: RESIN. A coat of it, still soft. Keep it on top until it sets ═════════
local X2 = X[3]
local MID = V3(X2 + 0.36, 0.545, 1.0) -- the middle of the grip
local AX = V3(1, 0, 0) -- along the wand, away from its tip
local function around(a) return V3(0, cos(a), sin(a)) end -- a = 0 on top, + towards the maker
local function leftRolls(self, o, deg)
	local M = self.walk.M
	local m = M(CFrame.lookAt((ONREST * CF(0, 0, -1.3)).Position, (ONREST * CF(0, 0, -3)).Position))
	local cam = self.cam.Position
	local saw = ((deg / 40) % 1 + 1) % 1
	o.left = { hand = U.settle(m, self.walk.g.wand.w, U.elbowOf(V3(-cam.X, cam.Y, cam.Z), U.LS, m.Position), 26 * (abs(saw - 0.5) * 2 - 0.5)), x = mix(self.walk.g.wand.x, EASY, 0.15) }
end
local Amber = class("amber")
local AMBER, HONEY = rgb("#c8741a"), rgb("#ffb940")
function Amber.new(c)
	local self = setmetatable(base("amber", c), Amber)
	self.plane = { o = MID, x = AX, y = V3(0, 0.8, -0.6), w = 3, h = 1.8 }
	self.phi, self.w, self.roll, self.set, self.drips, self.good, self.all, self.drops = 0.5, 0, 0, 0, 0, 0, 0, {}
	self.need = 7 + 0.25 * self.level
	self.s = self.r(0, 6)
	self.prompt = "It runs. Roll the wand up and down to keep the thick of it on top"
	self:eye(0, V3(X2 + 0.3, 1.95, 3.1), V3(X2 + 0.3, 0.56, 1.0), 25)
	return self
end
function Amber:step(dt, inp)
	self.t += dt
	local t = self.t
	local v = if inp.u then (if inp.down then clamp(inp.v * 2.2, -1, 1) else 0) else clamp(inp.sy or 0, -1, 1)
	self.w = near(self.w, -v * 2, dt, 9)
	self.roll += self.w * dt
	local pull = (0.5 + 0.4 * self.pace) * (1 - 0.35 * self.set) * (1 - 0.6 * self.easy) -- it ran away faster than an eye and a thumb can follow on a phone that is a little behind (2 Jan)
	self.phi += (pull * sin(self.phi) + self.w + 0.55 * self.pace * sin(t * 0.9 + self.s) + 0.3 * sin(t * 2.3)) * dt
	local a = abs(self.phi)
	if t > 0.7 then
		self.all += dt
		local q = if a < 0.6 then 1 elseif a < 1.1 then 0.4 else 0
		self.good += q * dt
		self.set = min(1, self.set + q * dt / self.need)
		self.clear = clamp((self.clear or 0) + (if a < 0.3 then 1 elseif a < 0.6 then 0.2 else -0.8) * dt / self.need * 1.3, 0, 1) -- kept right on top it dries without a cloud in it
	end
	-- sparks drift over from the fire while it is still soft: press as one dips to the resin, and it is caught in it for good
	self.kept = self.kept or {}
	local nth = (self.sparks or 0) + 1
	if not self.spark and not self.endAt and nth <= 3 and self.set > ({ 0.12, 0.4, 0.66 })[nth] then
		self.sparks = nth
		self.spark = { t = 0, side = if nth % 2 == 0 then -1 else 1, x = self.r(-0.2, 0.2), life = 1.9 / self.pace }
	end
	local sp = self.spark
	if sp then
		sp.t += dt
		local k = sp.t / sp.life
		local dip = exp(-((k - 0.5) / 0.16) ^ 2)
		sp.p = MID + AX * (sp.x + sp.side * 1.3 * (k - 0.5)) + V3(0, 0.62 - 0.44 * dip + 0.03 * sin(t * 9), 0.12 + 0.2 * (0.5 - k))
		sp.near = abs(k - 0.5) < 0.125 * (1 + 0.6 * self.easy)
		if inp.press or inp.tap then
			if sp.near then
				table.insert(self.kept, { x = clamp(sp.x + sp.side * 1.3 * (k - 0.5), -0.3, 0.3), a = -self.roll + 0.75 + 0.3 * sin(nth * 4), t = t })
				self.spark = nil
				self:say("curl", { p = sp.p, pitch = 0.9 + 0.15 * #self.kept, praise = ({ "Caught a spark", "Two of them", "Three sparks in the amber" })[#self.kept] })
			elseif inp.press then self:say("puff_out", { p = sp.p }) end
		elseif k >= 1 then self.spark = nil end
	end
	self.prompt = if self.endAt then "" elseif sp and sp.t < sp.life * 0.7 and #self.kept == 0 then "{press} as the spark dips, and it is yours" else "It runs. Roll the wand up and down to keep the thick of it on top"
	if a > 1.0 and not self.warned then self.warned = true self:say("warn", { p = MID }) elseif a < 0.6 then self.warned = false end
	if a > 2.1 then
		self.drips += 1
		self.hits += 1
		self.set = max(0, self.set - 0.1)
		table.insert(self.drops, { x = self.r(-0.2, 0.2), t = 0 })
		self.phi = 1.2 * (if self.phi > 0 then 1 else -1)
		self.w = -self.w * 0.2
		self:say("drip", { p = MID + V3(0, -0.2, 0) })
	end
	for _, d in self.drops do d.t += dt end
	self:eye(dt, V3(X2 + 0.3, 1.95, 3.1), V3(X2 + 0.3, 0.56, 1.0), 25)
	if self.set >= 1 and not self.endAt then self.endAt = t + 0.7 self:say("set", { p = MID, praise = if self.drips == 0 and self.clear > 0.6 then "Clear as honey" elseif self.drips == 0 then "Not a drop lost" else "It has set" }) end
	if self.endAt and t > self.endAt or t > 36 then self.done = true end
	return self:take()
end
function Amber:score() return if self.all < 0.1 then 0 else clamp((self.good / self.all * 1.1 - 0.09 * self.drips) * (0.2 + 0.8 * self.set), 0, 1) end
function Amber:progress() return self.set end
function Amber:coat(at, list, phi, live) -- at = the wand's place unrolled: X along it
	-- one skin of resin over the turned wood. The heavy side is not laid on: every slice of it hangs a little off the middle, so it is thick where it has run to and thin where it left
	local hotk = 1 - self.set
	local n = (at * A(phi, 0, 0)):VectorToWorldSpace(V3(0, 1, 0))
	local heap = if live then 0.45 + 0.55 * hotk else 0.35
	local clear = self.clear or 0
	local skin = lerpc(lerpc(rgb("#8a4208"), AMBER, 0.5 + 0.4 * clear), HONEY, 0.15 + 0.35 * clear)
	-- (clear things are made of few, long, smooth pieces: every wall inside them is seen)
	-- it is poured on at the start: from the pommel it creeps along the wood till it is all covered
	local g = if live then smooth(((self.t or 9) - 0.02) / 0.85) else 1
	local function drop(x, long, r, off, tr) x, long, r = 0.36 + (x - 0.36) * g, long * (0.12 + 0.88 * g), r * (0.35 + 0.65 * g ^ 0.5) table.insert(list, { k = "ball", cf = at * CF(x, 0.005, 0) * CF(at:VectorToObjectSpace(n * off)), size = V3(long, 2 * r, 2 * r), color = skin, glass = true, tr = tr }) end
	drop(-0.13, 0.78, 0.126, 0.006, 0.42 + 0.12 * clear) -- over the belly of the grip
	drop(0.2, 0.44, 0.15, 0.006, 0.42 + 0.12 * clear) -- over the pommel
	drop(-0.02 + 0.02 * sin(phi * 3), 0.66, 0.1 + 0.02 * heap, 0.03 + 0.055 * heap, 0.4) -- and the heavy side, which runs
	for _, q in self.kept or {} do -- the sparks that were caught: they turn with the wood and never go out
		local ang = q.a + (if live then self.roll else 0)
		local mx, my, r = K.wood(q.x)
		local out = max(r + 0.03, (if q.x > 0.05 then 0.15 else 0.127) * (1 - (min(1, abs(q.x + (if q.x > 0.05 then -0.2 else 0.13)) / 0.42)) ^ 2) ^ 0.5)
		local p = at * V3(q.x, cos(ang) * out, sin(ang) * out)
		local beat = 0.85 + 0.15 * sin((self.t or 0) * 5 + q.x * 20)
		ball(list, p, 0.024 * beat, WHITE, NEON)
		ball(list, p, 0.05 * beat, rgb("#ff8a1e"), glow(0.35))
		ball(list, p, 0.1 * beat, rgb("#ff6a10"), glow(0.78))
	end
	-- one long light on it, where the lamp strikes
	local top = at:VectorToWorldSpace(V3(0, cos(0.5), sin(0.5)))
	for i = -4, 4 do
		local x = -0.03 + i * 0.075
		local _, _, r = K.wood(x)
		local w = cos(i / 4.6 * pi / 2)
		table.insert(list, { k = "ball", cf = at * CF(x, 0, 0) * CF(at:VectorToObjectSpace(top * (0.128 + 0.02 * w + 0.02 * heap * w * max(0, n:Dot(top))))), size = V3(0.1, 0.014 * w, 0.014 * w), color = WHITE, neon = true, tr = 0.35 + 0.35 * (1 - w) })
	end
	-- what is caught in it for good: grains of gold
	for i = 1, 9 do
		local x = -0.33 + 0.6 * ((i * 0.618) % 1)
		local _, _, r = K.wood(x)
		local a = i * 2.4 + phi * hotk * 0.4
		ball(list, at * V3(x, cos(a) * (r + 0.014), sin(a) * (r + 0.014)), 0.007 + 0.004 * (i % 3), lerpc(GOLD, WHITE, 0.3), glow(0.15 + 0.3 * hotk))
	end
end
function Amber:worn(wand)
	local l = {}
	self:coat(wand * ONREST:ToObjectSpace(CF(MID)), l, self.phi or 0, false)
	return l
end
function Amber:picture()
	local o = { cam = self.cam, fov = self.fov, wand = ONREST * A(0, 0, self.roll), props = {}, extra = {}, heat = 0.2 }
	local e, t = o.extra, self.t
	self:coat(CF(MID), e, self.phi, true)
	-- the thick of it: a heavy bead with the fire in it
	local n = around(self.phi)
	local p = MID + n * 0.17
	if abs(self.phi) > 1 then -- a thread of it lets go
		local k = (abs(self.phi) - 1) / 1.1
		for i = 0, 4 do ball(e, p + V3(0, -0.34 * k * i / 4, 0), 0.04 - 0.005 * i + (if i == 4 then 0.02 else 0), HONEY, glow(0.1)) end
	end
	local sp = self.spark
	if sp and sp.p then
		ball(e, sp.p, 0.03 + 0.006 * sin(t * 23), WHITE, NEON)
		ball(e, sp.p, 0.075, rgb("#ff8a2a"), glow(0.62))
		for i = 1, 5 do ball(e, sp.p + V3(-sp.side * 0.045 * i, 0.012 * i + 0.012 * sin(t * 15 + i), 0), 0.018 * (1 - i / 6), rgb("#ff8a2a"), glow(0.15 * i)) end
		if sp.near then for i = 0, 9 do local b = i / 10 * 2 * pi ball(e, sp.p + V3(cos(b), sin(b), 0) * 0.12, 0.009, WHITE, NEON) end end
	end
	for _, d in self.drops do if d.t < 0.5 then ball(e, MID + V3(d.x, -0.25 - 3 * d.t * d.t, 0.15), 0.045, HONEY, NEON) end end
	-- where it belongs: two marks of light over the wood
	for _, s in { -1, 1 } do for i = 0, 4 do ball(e, MID + around(s * 0.62) * 0.21 + AX * (-0.36 + 0.18 * i), 0.009, if abs(self.phi) < 0.62 then GOLD else RED, NEON) end end
	o.light = { p = MID + V3(0, 0.7, 0.35), color = HONEY, b = 0.8 + 0.6 * (1 - self.set) }
	leftRolls(self, o, math.deg(self.roll))
	return o
end

-- ═════════ the CARVED spiral: the wood turns, the chalk line comes up to the knife ═════════
local Spiral = class("spiral")
local TURNS = 7
function Spiral.new(c)
	local self = setmetatable(base("spiral", c), Spiral)
	self.plane = { o = MID + V3(0, 0.14, 0), x = AX, y = V3(0, 0.8, -0.6), w = 1.8, h = 1.1 }
	self.goal, self.at = V2(0.34, 0), V2(0.34, 0)
	self.s, self.cuts, self.good, self.all, self.run = 0, {}, 0, 0, 0
	self.p1, self.p2 = self.r(0, 6), self.r(0, 6)
	self.speed = 0.62 * self.pace
	self.prompt = "Keep the blade on the chalk line as it comes up"
	self:eye(0, V3(X2 + 0.2, 1.75, 3.45), V3(X2 + 0.36, 0.44, 1.1), 27)
	return self
end
function Spiral:line(s) -- where the chalk is, s turns in
	local k = s / TURNS
	local w = 0.048 + 0.0032 * self.level
	return 0.34 - 0.68 * k + w * sin(s * 2.1 + self.p1) * min(1, s) + w * 0.7 * sin(s * 4.3 + self.p2) * min(1, s)
end
function Spiral:step(dt, inp)
	self.t += dt
	self:lead(dt, inp, 1.4, V2(-0.5, -0.3), V2(0.5, 0.3))
	if self.t > 0.8 and not self.endAt then
		self.flow = self.flow or 0 -- the truer the cut, the quicker the wood comes round: who can hold the line at full speed is a carver
		self.s = min(TURNS, self.s + dt * self.speed * (0.85 + 1.15 * self.flow))
		local off = abs(self.at.X - self:line(self.s))
		local tol = 0.056 * (1 + 0.8 * self.easy)
		local q = if off < tol then 1 elseif off < tol * 2.2 then 1 - (off - tol) / (tol * 1.2) * 0.8 else 0
		self.q = near(self.q or 1, q, dt, 10)
		self.flow = if q > 0.85 then min(1, self.flow + dt / 3.4) else max(0, self.flow - dt * 1.5)
		if self.flow >= 1 and not self.full then self.full = true self:say("curl", { p = self.plane.o + AX * self.at.X, praise = "It sings" }) elseif self.flow < 0.5 then self.full = false end
		local turn = dt * (0.85 + 1.15 * self.flow) -- counted by the cut that is made, not by the clock
		self.all += turn
		self.good += turn * q
		if q > 0.9 then self.run += dt else if self.run > 0.6 and q < 0.2 then self.hits += 1 self:say("slip", { p = self.plane.o + AX * self.at.X }) end if q < 0.5 then self.run = 0 end end
		if self.run > 2.2 then self.run = 0.01 self:say("curl", { p = self.plane.o + AX * self.at.X, praise = "Sweet" }) end
		local i = floor(self.s * 16) + 1
		if not self.cuts[i] then
			self.cuts[i] = { x = self.at.X, q = q }
			if i % 4 == 0 then self:say("shave", { p = self.plane.o + AX * self.at.X, q = q, w = 0.35 + 0.65 * self.flow, pitch = 0.85 + 0.65 * self.flow }) end
		end
		if self.s >= TURNS then self.endAt = self.t + 0.7 self:say("set", { praise = if self.good / self.all > 0.9 then "A perfect twist" else "It twists" }) end
	end
	local fl = near(self.lean or 0, if self.endAt then 0 else self.flow or 0, dt, 2)
	self.lean = fl
	self:eye(dt, V3(X2 + 0.2 + 0.12 * fl, 1.75 - 0.14 * fl, 3.45 - 0.4 * fl), V3(X2 + 0.36, 0.46, 1.1), 27 - 2.5 * fl)
	if self.endAt and self.t > self.endAt then self.done = true end
	return self:take()
end
function Spiral:score() return if self.all < 0.1 then 0 else clamp(self.good / self.all * 1.04 * self.s / TURNS, 0, 1) end
function Spiral:progress() return self.s / TURNS end
local TOWAND = ONREST
function Spiral:groove(at, list, turned, half, wand)
	local last = nil
	for i, q in self.cuts do
		if not half and i % 2 == 0 then continue end
		local a = -(turned - (i - 1) / 16) * 2 * pi + 1.05
		local front = not half or cos(a - 0.4) > -0.15
		local c = at * CF(q.x, 0, 0) * A(a, 0, 0)
		local z = TOWAND:PointToObjectSpace(MID + AX * q.x).Z
		local mx, my, r = K.wood(z)
		local mid = wand * V3(mx, my, z)
		local w = 0.0055 + 0.0035 * q.q
		local p = mid + c.YVector * (r - w * 0.8) -- sunk into the wood, crooked as it is
		if last and front and (last - p).Magnitude < 0.3 then -- fresh wood in the cut, its far wall in shadow
			local hotk = if half and self.flow then self.flow * clamp(1 - (self.s - (i - 1) / 16) / 1.6, 0, 1) elseif half then 0 else 0 -- cut well and fast, it stays warm a while
			thread(list, last, p, w * (0.8 + 0.25 * hotk), lerpc(lerpc(rgb("#7a4a28"), rgb("#e0a868"), q.q), rgb("#ffb43c"), hotk), if hotk > 0.25 then NEON else nil)
			thread(list, last + c.XVector * w * 1.3, p + c.XVector * w * 1.3, w * 1.25, rgb("#1c0c06"))
		end
		last = p
	end
end
function Spiral:worn(wand)
	local l = {}
	self:groove(wand * ONREST:ToObjectSpace(CF(MID)), l, self.s, false, wand)
	return l
end
function Spiral:picture()
	local roll = -self.s * 2 * pi
	local o = { cam = self.cam, fov = self.fov, wand = CF(MID) * A(roll, 0, 0) * CF(MID):ToObjectSpace(ONREST), props = {}, extra = {}, heat = 0.2 }
	local e, t = o.extra, self.t
	self:groove(CF(MID), e, self.s, true, o.wand)
	-- the chalk that is still to come runs up to the wood from below, like a ribbon
	local A0 = 1.05 -- where the chisel meets the wood: on your side of it, a little below the top
	local _, _, thick = K.wood(ONREST:PointToObjectSpace(MID + AX * self.at.X).Z)
	local meet = around(A0) * (thick + 0.012)
	for i = 0, 22 do
		local d = i / 22 * 0.75
		local s = self.s + d
		if s <= TURNS then ball(e, MID + AX * self:line(s) + meet + V3(0, -0.62 * d, 0.34 * d), if i == 0 then 0.021 else 0.0135 * (1 - 0.4 * i / 22), if i == 0 then GOLD else lerpc(GOLD, WHITE, i / 22), glow(0.5 * i / 22)) end
	end
	local edge = MID + AX * self.at.X + around(A0) * (thick + 0.012)
	local D = V3(0.74, -0.16, 0.62).Unit
	local H = CFrame.lookAt(edge + D * 1.52, edge, V3(0, 1, 0)) * A(0, 0, 0.02 * sin(t * 37))
	o.props.gouge = { cf = H }
	o.right = { hand = U.settle(H, self.walk.g.iron.w, U.elbowOf(self.cam.Position, U.RS, H.Position), 0), x = self.walk.g.iron.x }
	thread(e, edge + V3(-0.05, 0, 0.012), edge + V3(0.05, 0, 0.012), 0.008, WHITE, NEON)
	-- a shaving curls off the blade
	if self.t > 0.8 and not self.endAt then
		local q = self.q or 1
		local last
		for i = 0, 9 do
			local k = i / 9
			local a = k * 7 + t * 9
			local p = edge + V3(-0.04 - 0.24 * k + 0.04 * sin(a), 0.03 + 0.16 * k + 0.05 * cos(a), 0.05 + 0.1 * k)
			if last then thread(e, last, p, 0.009 * q + 0.003, rgb("#f0c78e")) end
			last = p
		end
	end
	local fl = self.lean or 0
	for i = 1, floor(9 * fl) do -- chips and sparks fly off the edge
		local q = (t * 2.2 + i * 0.37) % 1
		ball(e, edge + V3(-0.25 * q * (1 + 0.4 * sin(i * 5)), 0.42 * q - 0.5 * q * q, 0.18 * sin(i * 3) * q), 0.014 * (1 - q) + 0.003, lerpc(WHITE, GOLD, q), glow(0.1 + 0.7 * q))
	end
	o.light = { p = MID + V3(0, 0.8, 0.5), color = GOLD, b = 0.8 + 0.9 * fl }
	leftRolls(self, o, math.deg(roll))
	return o
end

-- ═════════ THE FIRST SPELL is the spell of the rune it carries ═════════
local Aim, aimBase = K.Aim, K.aimBase
local X3 = X[4]
local function spell(kind)
	local c = class(kind, Aim)
	c.charge = function() return 0.45 end -- these are led, not fired
	return c
end
local function press(self, inp)
	if not (inp.press or inp.tap) or self.t < 0.3 then return false end
	if inp.tap and inp.u then self.at = self.goal end
	return true
end
local function show(self, x, dt) -- the candles say how far along it is
	for i = 1, 6 do self.flames[i] = near(self.flames[i], if x > (i - 0.5) / 6 then 1 else 0, dt, 8) end
end
local function ends(self, after) if not self.endAt then self.endAt = self.t + after self.prompt = "" end end

-- ── MENDING: a broken cup. Bring the pieces home, gently ──
local Mend = spell("mend")
local CUP = V3(X3 - 0.15, 1.5, 0.3)
local GLAZE = { rgb("#9fc4cf"), rgb("#d9a58a"), rgb("#cfd8b0"), rgb("#c9b4dc") }
function Mend.new(c)
	local self = aimBase("mend", c, Mend)
	self.n, self.cup, self.left, self.drop, self.par = 6, CUP, {}, 0, 15
	self.color = GLAZE[1 + floor(self.r() * 3.99)]
	for i = 1, self.n do
		local a = (i - 1) / self.n * 2 * pi + self.r(-0.3, 0.3)
		self.left[i] = { p = V3(X3 + 0.05 + 3.1 * cos(a), 2.15 + 0.95 * sin(a), -1.2), s = self.r(0, 6), r = V3(self.r(-2, 2), self.r(-2, 2), self.r(-2, 2)) }
	end
	self.limit = 6.5 - 0.3 * self.level
	self.prompt = "{press} to take hold of a piece"
	return self
end
function Mend:step(dt, inp)
	self:tick(dt, inp)
	local t = self.t
	local list = {}
	if not self.hold then for _, q in self.left do if not q.home then table.insert(list, q.p) end end self:pull(dt, inp, list, 0.8) end
	for _, q in self.left do
		if not q.home and self.hold ~= q then q.p += V3(0.12 * sin(t * 0.8 + q.s), 0.12 * cos(t * 0.9 + q.s * 2), 0) * dt end
		if q.home then q.home = min(1, q.home + dt / 0.35) end
	end
	if press(self, inp) and not self.endAt and not self.hold then
		local best, bd = nil, 9
		for _, q in self.left do if not q.home then local d = self:off(q.p) if d < bd then best, bd = q, d end end end
		if best and bd < 0.6 * (1 + 0.5 * self.easy) then
			self.hold = best
			self.prompt = "Bring it to the cup. Gently, or you lose it"
			self:say("hook", { p = best.p })
		else self.hits += 1 self:say("wide", { p = self:aimed() }) end
	elseif self.hold then
		local q = self.hold
		local _, now = self:off(q.p)
		local to = self:aimed() + V3(0, 0, 0.7)
		q.p = q.p:Lerp(to, 1 - exp(-dt * 7))
		local gap = (now - self.at).Magnitude
		if gap > (0.95 + 0.7 * self.easy) - 0.03 * self.level then
			self.hold = nil
			self.drop += 1
			self.hits += 1
			self.prompt = "{press} to take hold of a piece"
			self:say("lost", { p = q.p, praise = "Gently!" })
		else
			local d = self:off(CUP)
			if d < 0.42 * (1 + 0.4 * self.easy) then
				q.home, q.from = 0, q.p
				self.hold = nil
				local n = 0
				for _, w in self.left do if w.home then n += 1 end end
				self.got = n
				self.prompt = "{press} to take hold of a piece"
				self:say("join", { p = CUP, n = n })
				if n == self.n then ends(self, 1.5) self.whole = t self:say("all", { praise = "Better than new" }) end
			end
		end
	end
	show(self, (self.got or 0) / self.n, dt)
	if self.endAt and t > self.endAt or t > 45 then self.done = true end
	return self:take()
end
function Mend:score() return clamp((1 - 0.09 * self.drop - max(0, self.t - self.par) / 40) * (self.got or 0) / self.n, 0, 1) end
function Mend:progress() return (self.got or 0) / self.n end
function Mend:picture()
	local o = self:scene()
	local e, t = o.extra, self.t
	local base0 = CF(CUP + V3(0, -0.4 + 0.03 * sin(t * 1.4), 0)) * A(0, t * 0.35, 0)
	local shine = if self.whole then max(0, 1 - (t - self.whole) / 1.2) else 0
	for i, q in self.left do
		local cf
		local away = CF(q.p) * A(q.r.X + t * 0.4, q.r.Y + t * 0.5, q.r.Z) * CF(0, -0.4, 0)
		if q.home then cf = away:Lerp(base0, smooth(q.home)) else cf = away end
		table.insert(e, { k = "model", model = "craft_shard_" .. i, cf = cf, color = self.color })
		local g = if q.home then lerpc(GOLD, WHITE, 0.6 * max(shine, 1 - q.home)) else lerpc(self.tint, WHITE, 0.3)
		table.insert(e, { k = "model", model = "craft_seam_" .. i, cf = cf, color = g, neon = true })
	end
	if not self.whole then for i = 0, 11 do local a = i / 12 * 2 * pi ball(e, base0 * V3(0.42 * cos(a), 0.8, 0.42 * sin(a)), 0.013, GOLD, glow(0.4)) ball(e, base0 * V3(0.27 * cos(a), 0, 0.27 * sin(a)), 0.013, GOLD, glow(0.4)) end end
	if self.hold then
		local tip = (o.wand * CF(0, 0, -2.8)).Position
		local last = tip
		for i = 1, 8 do local k = i / 8 local p = tip:Lerp(self.hold.p, k) + V3(sin(t * 9 + i), cos(t * 8 + i), 0) * 0.07 * sin(k * pi) thread(e, last, p, 0.02, lerpc(self.tint, WHITE, 0.4), NEON) last = p end
	end
	if shine > 0 then ball(e, base0 * V3(0, 0.4, 0), 0.5 + 0.9 * (1 - shine), GOLD, glow(1 - 0.14 * shine)) end
	o.light = { p = CUP + V3(0, 0.6, 1.0), color = lerpc(GOLD, self.tint, 0.3), b = 1.9 + 2 * shine }
	return o
end

-- ── NEEDLE: a torn page of the shop's book. Sew it with light ──
local Stitch = spell("stitch")
function Stitch.new(c)
	local self = aimBase("stitch", c, Stitch)
	self.n = 9 + floor(self.level / 2)
	self.i, self.done_, self.par = 1, {}, 0
	self.holes = {}
	for i = 1, self.n do self.holes[i] = { side = if i % 2 == 0 then 1 else -1, y = 0.95 + 2.5 * (i - 1) / (self.n - 1), dx = self.r(0, 0.28) } end
	self.par = 2 + self.n * 0.85
	self.closed = {}
	self.pace_ = 3.2 -- small holes close together: on a stick the hand goes half as fast as at the candles
	self.prompt = "{press} on each shining hole, from the bottom up"
	return self
end
local function edge(y) return 0.12 * sin(y * 5.1) + 0.07 * sin(y * 11.7 + 1) + 0.03 * sin(y * 23) end
function Stitch:gap(y) -- how far apart the two halves still are at this height
	local top = 0.95 + 2.5 * (self.i - 2) / (self.n - 1)
	local open = 0.5 * smooth((y - (self.pulled or 0.6)) / 0.9)
	return open + 0.012, top
end
function Stitch:hole(i)
	local q = self.holes[i]
	local g = self:gap(q.y)
	return V3(X3 + 0.05 + edge(q.y) + q.side * (g + 0.17 + q.dx), q.y, -1.2)
end
function Stitch:step(dt, inp)
	self:tick(dt, inp)
	if self.i <= self.n then
		local h = self:hole(self.i)
		self:pull(dt, inp, { h }, 0.8)
		if press(self, inp) then
			local d = self:off(h)
			if d < 0.23 * (1 + 0.6 * self.easy) then
				self.i += 1
				self:say("stitch", { p = h, n = self.i })
				if self.i > self.n then ends(self, 1.4) self:say("all", { praise = if self.hits == 0 then "Not one pucker" else "Sewn" }) end
			else self.hits += 1 self:say("prick", { p = self:aimed() }) end
		end
	end
	self.pulled = near(self.pulled or 0.6, if self.i > self.n then 5 else 0.6 + 2.5 * max(0, self.i - 2) / (self.n - 1), dt, 5)
	show(self, (self.i - 1) / self.n, dt)
	if self.endAt and self.t > self.endAt or self.t > 40 then self.done = true end
	return self:take()
end
function Stitch:score() return clamp((1 - min(0.28, 0.07 * self.hits) - min(0.3, max(0, self.t - self.par) / 28)) * (self.i - 1) / self.n, 0, 1) end
function Stitch:progress() return (self.i - 1) / self.n end
function Stitch:picture()
	local o = self:scene()
	local e, t = o.extra, self.t
	local paper, dark = rgb("#d9c39a"), rgb("#a98d62")
	local fin = if self.endAt then smooth((t - self.endAt + 1.4) / 0.8) else 0
	local rows = 26
	local rim = {}
	for i = 0, rows - 1 do
		local y = 0.72 + 2.95 * (i + 0.5) / rows
		local g = self:gap(y)
		for _, s in { -1, 1 } do
			local inner = edge(y) + s * g
			local outer = s * 1.45 + 0.02 * sin(y * 9 + s)
			local w = abs(outer - inner)
			local bend = 0.25 * g + 0.03 * sin(t * 1.3 + y * 2)
			table.insert(e, { k = "block", cf = CF(X3 + 0.05 + (inner + outer) / 2, y, -1.32 + bend) * A(0, s * -0.35 * g, 0), size = V3(w, 2.95 / rows + 0.006, 0.02), color = lerpc(dark, paper, 0.8 - 0.45 * abs(y - 2.2) ^ 3 / 3.2 + 0.03 * sin(i * 2.3 + s)) })
			-- the torn edge: a line of pale fibre, not a stair
			local ep = V3(X3 + 0.05 + inner - s * 0.004, y, -1.305 + bend * 1.3)
			if rim[s] then thread(e, rim[s], ep, 0.021, lerpc(paper, WHITE, 0.55)) end
			rim[s] = ep
			if i > 2 and i < rows - 2 and i % 3 == 0 then -- lines of writing, in words. They light up from the seam outwards when the page is whole
				local a, b = inner + s * 0.36, outer - s * 0.18
				local n = 4
				for q = 0, n - 1 do
					local k0, k1 = (q + 0.08) / n, (q + 0.62 + 0.3 * abs(sin(i * 3 + q * 5 + s))) / n
					local x0, x1 = a + (b - a) * k0, a + (b - a) * min(1, k1)
					local on = clamp(fin * 2.2 - k0 - 0.2, 0, 1)
					if (x1 - x0) * s > 0.04 then table.insert(e, { k = "block", cf = CF(X3 + 0.05 + (x0 + x1) / 2, y, -1.3 + bend) * A(0, s * -0.35 * g, 0), size = V3(abs(x1 - x0), 0.026 + 0.012 * sin(q * 7 + i), 0.012), color = lerpc(rgb("#4a3626"), GOLD, on), neon = on > 0.3 or nil }) end
				end
			end
		end
	end
	local tint = lerpc(self.tint, WHITE, 0.45)
	local last
	for i = 1, self.i - 1 do
		local p = self:hole(i) + V3(0, 0, 0.03)
		if last then thread(e, last, p, 0.024, lerpc(tint, GOLD, 0.3), NEON) end
		ball(e, p, 0.035, WHITE, NEON)
		last = p
	end
	if last and self.i <= self.n then thread(e, last, self:aimed() + V3(0, 0, 0.6), 0.014, tint, NEON) end
	for a = 0, 1 do
		if self.i + a <= self.n then
			local p = self:hole(self.i + a) + V3(0, 0, 0.04)
			ball(e, p, if a == 0 then 0.045 else 0.028, if a == 0 then WHITE else GOLD, glow(0.35 * a))
			if a == 0 then for q = 0, 9 do local b = q / 10 * 2 * pi + t * 2 ball(e, p + V3(cos(b), sin(b), 0) * (0.15 + 0.03 * sin(t * 6)), 0.014, GOLD, NEON) end end
		end
	end
	o.light = { p = V3(X3, 2.2, 0.4), color = lerpc(GOLD, WHITE, 0.4), b = 1.3 + 0.25 * fin }
	return o
end

-- ── LEAF: a seed on the desk. It grows wherever the wand points ──
local Grow = spell("grow")
function Grow.new(c)
	local self = aimBase("grow", c, Grow)
	self.n = 6 + floor(self.level / 3)
	self.tip = V3(X3 + 0.1, 0.35, -1.3)
	self.path, self.blooms, self.lostN, self.got = { self.tip }, {}, 0, 0
	self.vel = V3(0, 1, 0)
	self.goal = V2(0, 0.6)
	self:light()
	self.prompt = "Lead it to the light"
	return self
end
function Grow:light()
	local p
	for _ = 1, 8 do
		p = V3(X3 + self.r(-2.9, 2.9), self.r(1.0, 3.7), -1.3)
		local d = (p - self.tip).Magnitude
		if d > 1.2 and d < 3 then break end
	end
	self.want = { p = p, t = 0, life = (if self.level < 3 then 99 else 4.6 - 0.13 * self.level) * (1 + self.easy) }
end
function Grow:step(dt, inp)
	self:tick(dt, inp)
	if not self.endAt then
		local to = self:aimed()
		local _, here = self:off(self.tip)
		local d = self.at - here
		if d.Magnitude > 0.12 then self.vel = self.vel:Lerp(V3(d.X, d.Y, 0).Unit, 1 - exp(-dt * 7)) end
		local go = 1.75 * (0.9 + 0.1 * self.pace) * smooth(d.Magnitude / 0.35)
		self.tip += self.vel * go * dt
		self.tip = V3(clamp(self.tip.X, X3 - 3.4, X3 + 3.4), clamp(self.tip.Y, 0.25, 4), -1.3 + 0.12 * sin(self.t * 2))
		if (self.tip - self.path[#self.path]).Magnitude > 0.2 then
			table.insert(self.path, self.tip)
			if #self.path > 64 then table.remove(self.path, 1) end
			if #self.path % 3 == 0 then self:say("leaf", {}) end
		end
		local w = self.want
		w.t += dt
		if (w.p - self.tip).Magnitude < 0.36 * (1 + 0.4 * self.easy) then
			self.got += 1
			table.insert(self.blooms, { p = w.p, t = self.t, r = self.r(0, 6), c = ({ rgb("#ffd9e4"), rgb("#fff0b8"), rgb("#d6e6ff"), rgb("#ffc9a4") })[self.got % 4 + 1] })
			self:say("bloom", { p = w.p, n = self.got })
			if self.got >= self.n then ends(self, 1.7) self:say("all", { praise = "It smells of rain" }) else self:light() end
		elseif w.t > w.life then
			self.lostN += 1
			self:say("lost", { p = w.p })
			self:light()
		end
	end
	show(self, self.got / self.n, dt)
	if self.endAt and self.t > self.endAt or self.t > 40 then self.done = true end
	return self:take()
end
function Grow:score() return clamp((1 - 0.1 * self.lostN - max(0, self.t - 3 - self.n * 1.9) / 30) * self.got / self.n, 0, 1) end
function Grow:progress() return self.got / self.n end
function Grow:picture()
	local o = self:scene()
	local e, t = o.extra, self.t
	local stem, tender = rgb("#4f7a34"), rgb("#b8e07a")
	local n = #self.path
	for i = 2, n do
		local k = i / n
		thread(e, self.path[i - 1], self.path[i], 0.045 - 0.026 * k, lerpc(stem, tender, k ^ 4), if i > n - 3 then NEON else nil)
		if i % 2 == 0 and i < n then
			local d = (self.path[i] - self.path[i - 1]).Unit
			local s = if i % 4 == 0 then 1 else -1
			local side = V3(-d.Y, d.X, 0) * s
			local size = min(1, (n - i) / 5)
			local dir = (side + d * 0.7 + V3(0, 0, 0.5)).Unit
			table.insert(e, { k = "model", model = if size > 0.55 then "craft_leaf" else "craft_bud", cf = CFrame.lookAt(self.path[i], self.path[i] + dir, V3(0, 0, 1)) * A(0, 0, 0.3 * sin(t * 1.5 + i)), color = lerpc(stem, tender, 0.25 + 0.3 * sin(i * 3) ^ 2) })
		end
	end
	thread(e, self.path[n], self.tip, 0.02, tender, NEON)
	ball(e, self.tip, 0.05, tender, NEON)
	ball(e, self.tip, 0.15, tender, glow(0.75))
	for _, b in self.blooms do
		local open = smooth((t - b.t) / 0.5)
		table.insert(e, { k = "model", model = if open > 0.5 then "craft_flower" else "craft_bud", cf = CFrame.lookAt(b.p + V3(0, 0, 0.08), b.p + V3(0.3 * sin(b.r), 0.2, 1)) * A(0, 0, b.r + 0.15 * sin(t + b.r)), color = b.c })
		ball(e, b.p + V3(0.03 * sin(b.r), 0.02, 0.15), 0.05, GOLD, NEON)
		for i = 1, 2 do local q = (t * 0.35 + i * 0.5 + b.r) % 1 ball(e, b.p + V3(0.25 * sin(t + i * 3 + b.r), q * 0.9, 0.2), 0.016 * (1 - q) + 0.004, GOLD, glow(0.2 + 0.6 * q)) end
	end
	if not self.endAt then
		local w = self.want
		local k = clamp((w.life - w.t) / 1.5, 0.25, 1)
		ball(e, w.p, 0.075 * k, WHITE, NEON)
		ball(e, w.p, (0.22 + 0.04 * sin(t * 5)) * k, GOLD, glow(0.72))
		for q = 0, 5 do local b = q / 6 * 2 * pi + t * 0.8 thread(e, w.p + V3(cos(b), sin(b), 0) * 0.16, w.p + V3(cos(b), sin(b), 0) * (0.3 + 0.04 * sin(t * 7 + q)) * max(k, 0.55), 0.01, GOLD, NEON) end
	end
	o.light = { p = self.tip + V3(0, 0.1, 0.9), color = lerpc(tender, GOLD, 0.5), b = 1.7 + 0.35 * self.got }
	return o
end

-- ── CLOVER: three thimbles and a penny. Keep your eye on it ──
local Cups = spell("cups")
local SPOT = { -1.15, 0, 1.15 }
local DESK = 0.06
function Cups.new(c)
	local self = aimBase("cups", c, Cups)
	self.rounds, self.round, self.right, self.last = 2, 0, 0, 0
	self.order = { 1, 2, 3 } -- order[place] = which thimble stands there
	self.lift = { 0, 0, 0 }
	self:deal()
	self.plane = { o = V3(X3 + 0.05, 0.75, -0.75), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 6, h = 3.4 }
	self.view = { V3(X3 + 0.05, 2.35, 3.7), V3(X3 + 0.05, 0.62, -0.75), 40 }
	self.near, self.cam = V3(1.55, 0.72, 1.55), nil
	self:eye(0, self.view[1], self.view[2], self.view[3])
	self.goal, self.at = V2(0, 0.5), V2(0.3, -0.2)
	return self
end
function Cups:deal()
	self.round += 1
	self.coin = 1 + floor(self.r() * 2.99) -- the thimble it is under
	self.phase, self.tp = "show", 0
	self.left = 3 + self.round + floor(self.level * 0.7)
	self.swap = nil
	self.prompt = "Watch the penny"
end
function Cups:where(cup) for i, v in self.order do if v == cup then return i end end return 1 end
function Cups:spot(cup)
	local i = self:where(cup)
	local p = V3(X3 + 0.05 + SPOT[i], DESK, -0.75)
	local s = self.swap
	if s and (s.a == i or s.b == i) then
		local j = if s.a == i then s.b else s.a
		local k = smooth(s.t)
		local a, b = SPOT[i], SPOT[j]
		local bow = sin(k * pi) * (if s.a == i then 0.62 else -0.62)
		p = V3(X3 + 0.05 + a + (b - a) * k, DESK, -0.75 + bow)
	end
	return p
end
function Cups:step(dt, inp)
	self:tick(dt, inp)
	self.tp += dt
	local up = { 0, 0, 0 }
	if self.phase == "show" then
		up[self.coin] = if self.tp > 0.25 and self.tp < 1.25 then 1 else 0
		if self.tp > 1.7 then self.phase, self.tp = "shuffle", 0 self.prompt = "Keep your eye on it" end
	elseif self.phase == "shuffle" then
		if not self.swap then
			if self.left <= 0 then self.phase, self.tp = "pick", 0 self.prompt = "{press} on the one with the penny" else
				local a = 1 + floor(self.r() * 2.99)
				local b = (a + floor(self.r() * 1.99)) % 3 + 1
				self.swap = { a = a, b = b, t = 0 }
				self.left -= 1
				self:say("slide", {})
			end
		else
			local s = self.swap
			s.t += dt * (1.55 + 0.42 * self.pace * self.round) * (1 - 0.4 * self.easy)
			if s.t >= 1 then self.order[s.a], self.order[s.b] = self.order[s.b], self.order[s.a] self.swap = nil end
		end
	elseif self.phase == "pick" then
		local list = {}
		for i = 1, 3 do table.insert(list, self:spot(i) + V3(0, 0.3, 0)) end
		self:pull(dt, inp, list, 0.9)
		if press(self, inp) then
			local best, bd = nil, 9
			for i = 1, 3 do local d = self:off(list[i]) if d < bd then best, bd = i, d end end
			if best and bd < 0.85 then
				self.pick = best
				self.phase, self.tp = "tell", 0
				self.kickV += 6
				if best == self.coin then self.right += 1 self:say("win", { p = self:spot(best) + V3(0, 0.3, 0), praise = if self.round == self.rounds and self.right == self.rounds then "Lucky, or clever" else "There it is" })
				else self.hits += 1 self:say("empty", { p = self:spot(best), praise = "Not that one" }) end
				self.prompt = ""
			end
		end
		if self.tp > 9 then self.phase, self.tp, self.pick = "tell", 0, 0 end
	else
		if self.pick and self.pick > 0 then up[self.pick] = 1 end
		if self.tp > 0.5 then up[self.coin] = 1 end
		if self.tp > 1.7 then
			if self.round >= self.rounds then self.done = true else self.pick = nil self:deal() end
		end
	end
	for i = 1, 3 do self.lift[i] = near(self.lift[i], up[i], dt, 9) end
	show(self, self.right / self.rounds, dt)
	return self:take()
end
function Cups:score() return clamp((0.22 + 0.78 * self.right / self.rounds) * (if self.done then 1 else self.round / self.rounds * 0.8), 0, 1) end
function Cups:progress() return clamp((self.round - 1 + (if self.phase == "tell" then 1 elseif self.phase == "pick" then 0.7 elseif self.phase == "shuffle" then 0.4 else 0.1)) / self.rounds, 0, 1) end
function Cups:picture()
	local o = self:scene()
	local e, t = o.extra, self.t
	o.light = { p = V3(X3 + 0.05, 1.7, 0.6), color = lerpc(GOLD, WHITE, 0.3), b = 1.7 }
	for i = 1, 3 do
		local p = self:spot(i)
		local up = self.lift[i]
		local lean = if self.swap then 0.09 * sin(self.swap.t * pi) else 0
		table.insert(e, { k = "model", model = "craft_thimble", cf = CF(p + V3(0, 0.75 * up, -0.1 * up)) * A(-0.55 * up, i, lean), color = rgb("#d9a648"), metal = true })
		if i == self.coin and up > 0.04 then
			local c = p + V3(0, 0.13, 0.02)
			local a = t * 2.4
			table.insert(e, { k = "cyl", cf = CF(c) * A(0, a, 0), size = V3(0.035, 0.24, 0.24), color = GOLD, neon = true })
			for q = 0, 3 do local b = q * pi / 2 + pi / 4 ball(e, c + CF(0, 0, 0) * A(0, a, 0) * V3(0.024, 0.045 * cos(b), 0.045 * sin(b)), 0.03, rgb("#6fae3a"), NEON) end
			ball(e, c, 0.3 * up, GOLD, glow(0.82))
			if self.phase == "tell" then for q = 1, 10 do local k = (self.tp * 1.2 + q * 0.13) % 1 local b = q * 2.4 ball(e, c + V3(cos(b) * k * 0.8, k * 1.3 - k * k * 0.5, sin(b) * k * 0.4), 0.03 * (1 - k), GOLD, glow(k * 0.7)) end end
			o.light = { p = c + V3(0, 0.3, 0.5), color = GOLD, b = 1.7 + 1.8 * up }
		end
	end
	return o
end

-- ── THE MOON: it draws a pattern in the dark, once. Draw it again ──
local Stars = spell("stars")
function Stars.new(c)
	local self = aimBase("stars", c, Stars)
	self.pts, self.right, self.wrong = {}, 0, 0
	for i = 1, 8 do
		local p
		for _ = 1, 20 do
			p = V2(self.r(-3.4, 2.4), self.r(0.1, 2.1))
			local ok = true
			for _, q in self.pts do if (q - p).Magnitude < 1.0 then ok = false end end
			if ok then break end
		end
		self.pts[i] = p
	end
	self.rounds, self.round = 2, 0
	self:tell()
	return self
end
function Stars:tell(again)
	if not again then
		self.round += 1
		self.seq = {}
		local n = min(7, 2 + self.round + floor(self.level / 3))
		local last
		for i = 1, n do
			local k
			repeat k = 1 + floor(self.r() * 7.99) until k ~= last and not table.find(self.seq, k)
			self.seq[i] = k
			last = k
		end
	end
	self.phase, self.tp, self.k, self.shown, self.idle, self.hint = "show", 0, 1, 0, 0, nil
	self.prompt = "Remember the stars"
end
function Stars:star(i) local q = self.pts[i] return self.plane.o + V3(q.X, q.Y, 0.05) end
function Stars:step(dt, inp)
	self:tick(dt, inp)
	self.tp += dt
	local beat = 0.62 / (0.8 + 0.2 * self.pace) * (1 + 0.3 * self.easy)
	if self.phase == "show" then
		local n = floor((self.tp - 0.5) / beat) + 1
		if n > self.shown and n <= #self.seq then self.shown = n self:say("star", { p = self:star(self.seq[n]), n = n }) end
		if n > #self.seq + 0 and self.tp > 0.5 + #self.seq * beat + 0.35 then self.phase, self.tp = "draw", 0 self.prompt = "{press} on each star, in the same order" end
	elseif self.phase == "draw" then
		local list = {}
		for i = 1, 8 do table.insert(list, self:star(i)) end
		self:pull(dt, inp, list, 0.6)
		self.idle = (self.idle or 0) + dt
		self.hint = self.idle > 5 - 2 * self.easy or self.wrong >= 2 -- forgotten: the next one trembles. Eight stars and no idea which was a minute of guessing
		if press(self, inp) then
			local best, bd = nil, 9
			for i = 1, 8 do local d = self:off(list[i]) if d < bd then best, bd = i, d end end
			if best and bd < 0.55 then
				if best == self.seq[self.k] then
					self.right += 1
					self.idle = 0
					self:say("star", { p = list[best], n = self.k })
					self.k += 1
					if self.k > #self.seq then self.phase, self.tp, self.prompt = "glow", 0, "" self:say("all", { p = list[best], praise = if self.wrong == 0 then "Moonlit" else "There" }) end
				else
					self.wrong += 1
					self.hits += 1
					self:say("empty", { p = list[best], praise = "Watch again" })
					self:tell(true)
				end
			end
		end
	elseif self.tp > 1.5 then
		if self.round >= self.rounds then self.done = true else self:tell() end
	end
	show(self, self:progress(), dt)
	if self.t > 60 then self.done = true end
	return self:take()
end
function Stars:score() return clamp((1 - 0.17 * self.wrong) * self:progress(), 0, 1) end
function Stars:progress() return clamp((self.round - 1 + (if self.phase == "glow" then 1 elseif self.phase == "draw" then (self.k - 1) / #self.seq else 0)) / self.rounds, 0, 1) end
function Stars:picture()
	local o = self:scene()
	local e, t = o.extra, self.t
	local MOON = rgb("#cfe0ff")
	local on = if self.phase == "show" then self.shown elseif self.phase == "draw" then self.k - 1 else #self.seq
	local full = self.phase == "glow"
	for i = 1, 8 do
		local p = self:star(i)
		local at = table.find(self.seq, i)
		local lit = at ~= nil and at <= on
		local now = lit and at == on
		local r = if now then 0.1 elseif lit then 0.075 else 0.035
		ball(e, p, r * (0.9 + 0.1 * sin(t * 4 + i)), if lit then WHITE else MOON, glow(if lit then 0 else 0.25))
		if self.hint and self.phase == "draw" and i == self.seq[self.k] then ball(e, p, 0.1 + 0.06 * sin(t * 7), MOON, glow(0.45)) end
		if lit then
			ball(e, p, r * 3, MOON, glow(0.8))
			for q = 0, 1 do local d = if q == 0 then V3(1, 0, 0) else V3(0, 1, 0) thread(e, p - d * r * 3.4, p + d * r * 3.4, 0.009, MOON, NEON) end
		end
	end
	for i = 2, on do
		local a, b = self:star(self.seq[i - 1]), self:star(self.seq[i])
		thread(e, a, b, if full then 0.022 else 0.012, MOON, if full then NEON else glow(0.3))
		if full then local k = (self.tp * 1.3 + i * 0.2) % 1 ball(e, a:Lerp(b, k), 0.05, WHITE, NEON) end
	end
	-- the moon itself, thin at first and full at the end
	local c = self.plane.o + V3(3.2, 1.75, -0.2)
	local k = self:progress()
	local R, rows = 0.36, 23
	self.wax = near(self.wax or 0.08, 0.08 + 0.92 * k, 1 / 60, 3) -- it grows, it does not click
	ball(e, c + V3(0, 0, -0.05), R * 0.99, rgb("#39425c"), glow(0.72)) -- the dark part, by the light of the earth
	for i = 1, rows do -- the lit part, row by row: the limb is a half circle, the edge of the shadow half an ellipse
		local y = R * (-1 + 2 * (i - 0.5) / rows)
		local w = (R * R - y * y) ^ 0.5
		local x0, x1 = w * (1 - 2 * self.wax), w
		if x1 - x0 > 0.012 then table.insert(e, { k = "block", cf = CF(c + V3((x0 + x1) / 2, y, 0)), size = V3(x1 - x0, 2 * R / rows + 0.002, 0.02), color = lerpc(MOON, WHITE, 0.35 + 0.1 * sin(i * 1.7)), neon = true }) end
	end
	for i, q in { { 0.13, 0.12, 0.06 }, { 0.2, -0.09, 0.045 }, { -0.08, 0.05, 0.075 }, { 0.02, -0.17, 0.05 }, { -0.17, -0.1, 0.04 } } do -- its seas, where it is lit
		local w = (R * R - q[2] * q[2]) ^ 0.5
		if q[1] - q[3] > w * (1 - 2 * self.wax) then ball(e, c + V3(q[1], q[2], 0.018), q[3], rgb("#a9bbe0"), { neon = true, tr = 0.35, flat = V3(0, 0, 1) }) end
	end
	ball(e, c + V3(0, 0, -0.1), 0.5, MOON, glow(0.95 - 0.07 * self.wax))
	ball(e, c + V3(0, 0, -0.1), 0.85, MOON, glow(0.975 - 0.03 * self.wax))
	for i = 1, 20 do local a = i * 2.4 ball(e, self.plane.o + V3(cos(a) * (0.22 * i), 1.3 + 0.075 * i * sin(a), -0.4), 0.012 + 0.006 * sin(t * 2 + i * 3), MOON, glow(0.35)) end
	o.light = { p = V3(X3, 2.9, 0.4), color = MOON, b = 1.5 + 1.3 * k + (if full then 1.6 * sin(min(1, self.tp) * pi) else 0) }
	return o
end
return out
end
