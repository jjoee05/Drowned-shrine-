--!nonstrict
-- THE SHAPING OF THE WOOD, in the room itself, and the LACQUER. Owner: people chat, 30 Dec (Jamie, 18:02: "I like the idea of shaping it but at the moment it's only a tiny thing in the corner, it should be mixed in within the
-- detailed background, and also make sure it works fine and is obvious where the chisel is" and "I don't like the wind the grip, feels tacky, change it"). Same rules as Shared/CraftPlay, which hands over its tools.
--   carve    the blank turns between two points and fills the view. Sweep the chisel along it: bark flies, the shape comes out by itself and cannot be spoiled. Knock out the knots. Then a cloth with oil
--   dip      the handle goes into the pot. Let go when the colour reaches the line. Three colours
local Outline = require("./WandOutline")
local V3, V2, CF, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local clamp, sin, cos, pi, max, min, floor, abs = math.clamp, math.sin, math.cos, math.pi, math.max, math.min, math.floor, math.abs
return function(K)
local G, base, thread, ball, lerpc, rgb, near, U, X = K.G, K.base, K.thread, K.ball, K.lerpc, K.rgb, K.near, K.U, K.X
local smooth = U.smooth
local WHITE, GOLD, CREAM = rgb("#fff6e4"), rgb("#ffc25a"), rgb("#f3d3a0")
local NEON = { neon = true }
local function glow(tr) return { neon = true, tr = tr } end
local out = {}

local Carve = setmetatable({}, G)
Carve.__index = Carve
out.carve = Carve
local X0 = X[1]
local AXIS = V3(X0, 1.15, 1.1)
local FRAME = CFrame.lookAt(AXIS + V3(1.2, 0, 0), AXIS) -- as every wand: the grip at 0, the tip along -Z. Here the tip is on the left
local ZA, ZB, N = 0.42, -2.78, 88 -- from the pommel to the tip, in so many slices
local W = (ZA - ZB) / N
local BLANK = 0.2
local LOW = V3(0, -0.92, 0.39) -- the edge of the wood nearest the bottom of the screen: that is where the chisel cuts
local HIGH = -LOW
local WOODS = { twig = "#8a6a48", ash = "#c9a878", oak = "#9a6c3f", birch = "#d8c09a", willow = "#b79a68" }
function Carve.new(c)
	local self = setmetatable(base("carve", c), Carve)
	self.plane = { o = AXIS, x = V3(1, 0, 0), y = HIGH, w = 4, h = 2.2 }
	local name = c.shape and Outline[c.shape] and c.shape or "wand_f_fine"
	local q = Outline[name]
	self.r0, self.to, self.done_ = {}, {}, {}
	for i = 1, N do
		local k = (i - 0.5) / N * (#q.top - 1) + 1
		local a, f = floor(k), k % 1
		local b = min(#q.top, a + 1)
		local h = (q.top[a] - q.bottom[a]) / 2 * (1 - f) + (q.top[b] - q.bottom[b]) / 2 * f
		self.to[i] = clamp(h, 0.045, 0.165)
		self.r0[i] = BLANK
	end
	-- no step so sharp that a chisel could not have made it
	for _ = 1, 2 do local s = table.clone(self.to) for i = 2, N - 1 do self.to[i] = s[i] * 0.5 + (s[i - 1] + s[i + 1]) * 0.25 end end
	self.now = table.clone(self.r0)
	self.wood = rgb(WOODS[c.wood or "ash"] or "#b98a58")
	self.knots = {}
	local rnd = self.r
	for i = 1, 1 + min(3, floor((c.level or 1) / 2)) do table.insert(self.knots, { x = -1.05 + 2.1 * (i - 0.5) / (1 + min(3, floor((c.level or 1) / 2))) + rnd(-0.2, 0.2), a = rnd(0, 6), on = true }) end
	self.goal, self.at = V2(1.35, 0), V2(1.75, 0)
	self.spin, self.speed, self.run, self.flow, self.idle, self.best = 0, 0, 0, 0, 0, 0
	self.phase, self.oil, self.tp = "cut", 0, 0
	self.bark = {}
	for j = 1, 28 do self.bark[j] = true end
	self.left = 1
	self.prompt = "Sweep the chisel along the wood"
	self:eye(0, V3(X0, 2.35, 3.95), V3(X0, 1.06, 1.1), 41)
	return self
end
local function xOf(i) return 1.2 + (ZA - (i - 0.5) * W) end -- where slice i lies, from the middle of the wood to the right
Carve.xOf = xOf
function Carve:knot() for _, k in self.knots do if k.on and abs(self.at.X - k.x) < 0.13 then return k end end return nil end
function Carve:step(dt, inp)
	self.t += dt
	local t = self.t
	self.speed = near(self.speed, if self.phase == "end" then 0 else 11, dt, 2.5)
	self.spin += self.speed * dt
	self:eye(dt, V3(X0 + 0.12 * self.at.X, 2.35, 3.95), V3(X0 + 0.06 * self.at.X, 1.06, 1.1), 41)
	if self.phase == "end" then
		self.tp += dt
		if self.tp > 0.9 then self.done = true end
		return self:take()
	end
	if inp.u then inp.v = 0 else inp.sy = 0 end
	local was = self.at.X
	self:lead(dt, inp, 2.3, V2(-1.72, 0), V2(1.72, 0))
	-- a knot stops the blade: knock it out
	local k = nil
	if self.phase == "cut" then
		for _, q in self.knots do
			if q.on and (was - q.x) * (self.at.X - q.x) <= 0.0001 or q.on and abs(self.at.X - q.x) < 0.05 then k = q break end
		end
		if k then
			self.at = V2(k.x + (if was > k.x then 0.05 else -0.05), 0)
			if not k.seen then k.seen = true self:say("knot", { p = AXIS + V3(k.x, 0, 0) }) end
			self.held = (self.held or 0) + dt
			if inp.press or inp.tap and self.held > 0.25 or self.held > 1.6 then
				k.on, self.held = false, 0
				self.jolt_ = 0.25
				self:say("knock", { p = AXIS + V3(k.x, -0.15, 0.1), praise = "Out it comes" })
			end
			self.prompt = "{press} to knock out the knot"
		else
			self.held = 0
			self.prompt = "Sweep the chisel along the wood"
		end
	end
	self.jolt_ = max(0, (self.jolt_ or 0) - dt)
	local x = self.at.X
	if self.phase == "cut" then
		local cut, total = 0, 0
		local half = 0.12
		for i = 1, N do
			local d = abs(clamp(xOf(i), -1.4, 1.4) - clamp(x, -1.4, 1.4)) -- the last bit at either end comes by itself
			if d < half and t > 0.35 then
				local take = min(max(0, self.now[i] - self.to[i]), dt * 0.62 * (1 - (d / half) ^ 2 * 0.75))
				for _, q in self.knots do if q.on and abs(q.x - xOf(i)) < 0.075 then take = 0 end end
				self.now[i] -= take
				cut += take
			end
			total += max(0, self.now[i] - self.to[i]) / (self.r0[i] - self.to[i])
		end
		self.left = total / N
		self.flow = near(self.flow, min(1, cut / dt * 0.12), dt, 12)
		if self.flow > 0.25 then
			self.run += dt
			self.tick_ = (self.tick_ or 0) - dt
			if self.tick_ <= 0 then self.tick_ = 0.11 self:say("shave", { p = AXIS + V3(x, 0, 0) + LOW * self:radius(x) }) end
			if self.run > 1.6 and not self.told then self.told = true self.best += 1 self:say("curl", { p = AXIS + V3(x, 0, 0) + LOW * 0.15, praise = "A long one!" }) end
		else self.run, self.told = max(0, self.run - dt * 4), false end
		for j = 1, 28 do -- the bark comes off in rings
			if self.bark[j] then
				local a = xOf(1) + W / 2 - (j - 1) / 28 * 3.32 + 0.04
				local xx = a - 3.32 / 56
				local i = clamp(floor((1.2 + ZA - xx) / W) + 1, 1, N)
				if self.now[i] < BLANK - 0.02 then self.bark[j] = false self:say("bark", { p = AXIS + V3(xx, 0, 0) + LOW * 0.18 }) end
			end
		end
		if self.left < 0.05 then
			for i = 1, N do self.now[i] = self.to[i] end
			for j = 1, 28 do self.bark[j] = false end
			for _, q in self.knots do q.on = false end
			self.phase, self.took = "oil", t
			self.wet = {}
			for i = 1, 22 do self.wet[i] = 0 end
			self.prompt = "Now rub the oil in"
			self:say("shaped", { p = AXIS, praise = "That's a wand" })
		end
	else
		self.flow = near(self.flow, 0, dt, 9)
		local sum = 0
		for i = 1, 22 do
			local d = abs(xOf((i - 0.5) * N / 22) - x)
			d = min(d, if abs(x) > 1.3 and xOf((i - 0.5) * N / 22) * x > 0 and abs(xOf((i - 0.5) * N / 22)) > 1.3 then 0.1 else 9)
			if d < 0.24 then self.wet[i] = min(1, self.wet[i] + dt * 5 * (1 - d / 0.24)) end
			sum += self.wet[i]
		end
		self.oil = sum / 22
		if self.oil > 0.93 or t - self.took > 12 then
			for i = 1, 22 do self.wet[i] = 1 end
			self.phase, self.tp, self.prompt = "end", 0, ""
			self:say("set", { p = AXIS, praise = if self:score() > 0.93 then "Beautiful" else nil })
		end
	end
	if t > 55 then self.done = true end
	return self:take()
end
function Carve:radius(x)
	local i = clamp(floor((1.2 + ZA - x) / W) + 1, 1, N)
	return self.now[i]
end
function Carve:score()
	local par = 9 + 1.2 * #self.knots
	local s = 1 - max(0, (self.took or self.t) - par) / 45
	return clamp(s, 0.45, 1) * (if self.phase == "cut" then 1 - self.left else 1)
end
function Carve:progress() return if self.phase == "cut" then (1 - self.left) * 0.8 elseif self.phase == "oil" then 0.8 + 0.2 * self.oil else 1 end
function Carve:picture()
	local t = self.t
	local shake = (self.jolt_ or 0) * 0.05
	local F = CF(shake * sin(t * 80), shake * cos(t * 95), 0) * FRAME
	local o = { cam = self.cam, fov = self.fov, wand = F * A(0, 0, -self.spin), props = {}, extra = {}, turn = { bark = self.bark, k = 1.17 } }
	local e = o.extra
	o.props.lathe = { cf = CF(AXIS.X, 0, AXIS.Z) }
	local pale, deep = lerpc(self.wood, CREAM, 0.45), lerpc(self.wood, rgb("#6e2408"), 0.62)
	for i = 1, N do
		local r = self.now[i]
		local raw = r > BLANK - 0.02
		local wet = if self.wet then self.wet[clamp(floor((i - 0.5) / N * 22) + 1, 1, 22)] else 0
		local grain = 0.05 * sin(i * 1.7) + 0.04 * sin(i * 0.61 + 2)
		if not raw or not self.bark[clamp(floor((i - 0.5) / N * 28) + 1, 1, 28)] then
			local col = lerpc(lerpc(pale, deep, wet), WHITE, grain * (1 - wet) + 0.07 * wet * max(0, sin(i * 0.4)))
			table.insert(e, { k = "cyl", cf = CF(AXIS + V3(xOf(i), 0, 0)), size = V3(W + 0.003, 2 * r, 2 * r), color = col, wood = wet < 0.5, shine = wet >= 0.5 })
		end
	end
	-- the grain goes round with it: without that nobody sees it turn
	for j = 1, 15 do
		local x = -1.5 + 3 * ((j * 0.618) % 1)
		local r = self:radius(x)
		if r < BLANK - 0.02 then
			local a = self.spin + j * 2.4
			local n = V3(0, cos(a), sin(a))
			if n.Z > -0.4 then thread(e, AXIS + V3(x - 0.07, 0, 0) + n * (self:radius(x - 0.07) + 0.0005), AXIS + V3(x + 0.07, 0, 0) + n * (self:radius(x + 0.07) + 0.0005), 0.0045, lerpc(deep, rgb("#2a140a"), 0.35)) end
		end
	end
	for _, q in self.knots do
		if q.on then
			local a = self.spin + q.a
			local n = V3(0, cos(a), sin(a))
			ball(e, AXIS + V3(q.x, 0, 0) + n * 0.17, 0.062, rgb("#3a2010"), { flat = n })
			for i = 0, 11 do local b = i / 12 * 2 * pi ball(e, AXIS + V3(q.x + 0.02 * sin(b * 3), 0, 0) + V3(0, cos(b), sin(b)) * 0.222, 0.0095, GOLD, glow(0.25)) end -- a chalk ring: here it is
		end
	end
	local x = self.at.X
	if self.phase == "cut" then
		-- the shape that is in there: a chalk line below and above, gone where it has been reached
		for _, side in { LOW, HIGH } do
			local last, open = nil, false
			for i = 1, N, 2 do
				local left = self.now[i] - self.to[i]
				local p = AXIS + V3(xOf(i), 0, 0) + side * self.to[i] + V3(0, 0.06, 0.24)
				if last and (left > 0.004 or open) then thread(e, last, p, 0.0065, lerpc(GOLD, WHITE, 0.5 + 0.5 * sin(t * 4 + i * 0.12)), NEON) end
				open = left > 0.004
				last = p
			end
		end
	end
	-- THE CHISEL
	local r = self:radius(x)
	local edge = AXIS + V3(x, 0, 0) + LOW * (r + 0.004) + V3(0, 0, 0.02)
	local lean = clamp((self.goal.X - x) * 0.5, -0.35, 0.35)
	local D = V3(0.42 - lean * 0.5, -0.34, 0.84).Unit -- from the edge back to the hand
	if self.phase == "cut" then
		if t < 0.4 then edge += D * 0.6 * (1 - smooth(t / 0.4)) end
		if (self.jolt_ or 0) > 0 then edge += D * 0.16 * sin((self.jolt_ or 0) / 0.25 * pi) end
		local H = CFrame.lookAt(edge + D * 1.52, edge, V3(0, 1, 0)) * A(0, 0, 0.12 * sin(t * 31) * self.flow * 0.3 - lean)
		o.props.gouge = { cf = H }
		self.H = H
		-- its edge shines, so that there is never a doubt where it is
		thread(e, edge + V3(-0.075, 0, 0.012), edge + V3(0.075, 0, 0.012), 0.009, WHITE, NEON)
		ball(e, edge + V3(0, 0, 0.03), 0.13, GOLD, glow(0.86))
		if self.flow > 0.06 then
			local last
			local long = 0.35 + 0.65 * min(1, self.run / 1.6)
			for i = 0, 15 do -- the shaving: it curls off the edge towards you, longer the longer you keep going
				local q = i / 15
				local a = q * 9 * long + t * 13
				local c = 0.03 + 0.05 * q
				local p = edge + V3(0.05 - 0.25 * q * long + c * sin(a), -0.06 - 0.5 * q * long + c * cos(a), 0.1 + 0.34 * q * long)
				if last then thread(e, last, p, (0.028 * (1 - 0.4 * q)) * min(1, self.flow * 2), lerpc(pale, WHITE, 0.15 + 0.2 * sin(a))) end
				last = p
			end
		end
		o.right = { hand = U.settle(H, self.walk.g.iron.w, U.elbowOf(self.cam.Position, U.RS, H.Position), 0), x = self.walk.g.iron.x }
		o.light = { p = edge + V3(0.1, 0.35, 0.6), color = GOLD, b = 1.2 + 0.4 * self.flow }
	else
		-- a cloth with oil, wrapped round the wood
		local lift = if self.phase == "end" then smooth(self.tp / 0.6) else 0
		local at = AXIS + V3(x, -0.1 * lift, 0.9 * lift)
		for i = -2, 2 do
			table.insert(e, { k = "cyl", cf = CF(at + V3(i * 0.055, 0.004 * sin(t * 25 + i), 0)) * A(0, 0.1 * sin(i * 4), 0.08 * i), size = V3(0.062, 2 * r + 0.085 + 0.012 * sin(i * 5 + t * 9), 2 * r + 0.085 + 0.012 * cos(i * 3)), color = lerpc(rgb("#d9cbb0"), rgb("#a8812c"), 0.45 + 0.1 * sin(i * 3)), skin = "linen" })
		end
		ball(e, at + LOW * (r + 0.09), 0.075, rgb("#cdb98e"), { skin = "linen" })
		local grip = CFrame.lookAt(at, at + V3(-1, 0, 0))
		local cam = self.cam.Position
		o.right = { hand = U.settle(grip, self.walk.g.wand.w, U.elbowOf(cam, U.RS, at), 8 * sin(t * 6)), x = self.walk.g.wand.x }
		o.light = { p = AXIS + V3(x, 0.7, 0.8), color = GOLD, b = 1.9 + (if self.phase == "end" then 1.6 * sin(min(1, self.tp / 0.9) * pi) else 0) }
		for i = 1, 8 do local q = (t * 0.7 + i * 0.37) % 1 if self.wet and self.oil > 0.2 then ball(e, AXIS + V3(-1.4 + 2.8 * ((i * 0.618) % 1), 0.2 + 0.4 * q, 0.1), 0.014 * (1 - q), GOLD, glow(0.2 + 0.6 * q)) end end
	end
	return o
end

-- ═════════ THE LACQUER ═════════
local Dip = setmetatable({}, G)
Dip.__index = Dip
out.dip = Dip
local X2 = X[3]
local POT = V3(X2 + 0.3, 0, 1.75)
local TOPY = 0.6 -- where the lacquer stands
local SETS = { { "#2743a8", "#7a22c4", "#d98a1e" }, { "#0c7a68", "#1c45a8", "#8a5ad0" }, { "#a81d3a", "#d95a18", "#d9a520" }, { "#1f7a33", "#7fae24", "#c98a1a" }, { "#48208a", "#b8307f", "#e07040" } }
local MARKS = { -0.34, -0.12, 0.1 } -- how far up the handle each colour goes (along the wand: -Z is up here)
function Dip.new(c)
	local self = setmetatable(base("dip", c), Dip)
	self.plane = { o = POT + V3(0, 1.4, 0), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 4, h = 2.4 }
	self.colors = {}
	for i, h in SETS[1 + floor(self.r() * #SETS * 0.999)] do self.colors[i] = rgb(h) end
	self.i, self.h, self.v, self.bands, self.good, self.ring = 1, 0.75, 0, {}, 0, 9
	self.prompt = ""
	self.state = "wait"
	self:eye(0, V3(POT.X - 0.25, 2.5, 5.0), V3(POT.X + 0.05, 1.2, 1.5), 42)
	return self
end
-- h = how far the pommel is above the lacquer. Under it: the colour climbs as high as the wood goes in
function Dip:step(dt, inp)
	self.t += dt
	self.ring += dt
	local down = if inp.u then inp.down == true else (inp.sy or 0) < -0.35 or inp.hold == true
	self:eye(dt, V3(POT.X - 0.25, 2.5, 5.0), V3(POT.X + 0.05, 1.2, 1.5), 42)
	-- how the wand hangs in the hand: it swings when the hand sets off or stops, thickly when it is in the lacquer. Only for the eye
	local rise = clamp((self.h - (self.hWas or self.h)) / max(dt, 1e-3), -4, 4)
	self.hWas = self.h
	self.riseWas = near(self.riseWas or 0, rise, dt, 9)
	local stiff, soft = 90, if self.h < 0 then 9 else 4.2
	self.lvx = (self.lvx or 0) + ((-(rise - self.riseWas) * 0.13 + 0.035 * sin(self.t * 1.9) - (self.lx or 0)) * stiff - (self.lvx or 0) * soft) * dt
	self.lvz = (self.lvz or 0) + (((rise - self.riseWas) * 0.09 + 0.04 * sin(self.t * 1.3 + 1) - (self.lz or 0)) * stiff - (self.lvz or 0) * soft) * dt
	self.lx, self.lz = clamp((self.lx or 0) + self.lvx * dt, -0.2, 0.2), clamp((self.lz or 0) + self.lvz * dt, -0.2, 0.2)
	if self.endAt then
		self.h = near(self.h, 0.95, dt, 4)
		if self.t > self.endAt then self.done = true end
		return self:take()
	end
	local want = 0.42 - MARKS[self.i] -- the depth at which the lacquer stands at the mark
	if self.state == "wait" then
		self.h = near(self.h, 0.5, dt, 6)
		self.prompt = "Hold down to dip it. Let go at the shining ring"
		if down and self.t > 0.4 then self.state = "down" self:say("lower", {}) end
	elseif self.state == "down" then
		self.v = near(self.v, 0.72 * self.pace * (1 - 0.25 * self.easy), dt, 7)
		local was = self.h
		self.h -= self.v * dt
		if was > 0 and self.h <= 0 then self.ring = 0 self:say("plop", { p = V3(POT.X, TOPY, POT.Z) }) end
		if self.h < 0 then self.bands[self.i] = { to = 0.42 + self.h, c = self.colors[self.i] } end
		if not down and self.h < -0.08 or -self.h > want + 0.28 then
			local off = abs(-self.h - want)
			local q = if off < 0.055 * (1 + self.easy) then 1 elseif off < 0.12 * (1 + self.easy) then 0.85 else 0.6
			self.good += q
			self.state, self.back = "up", 0
			self.v = 0
			self:say("lift", { p = V3(POT.X, TOPY + 0.1, POT.Z), n = self.i, praise = if q == 1 then ({ "Perfect", "Lovely", "Beautiful" })[self.i] elseif q > 0.7 then "Good" else nil })
			if q < 0.7 then self.hits += 1 end
		elseif not down and self.h >= -0.08 then self.state = "wait" end
	else
		self.back += dt
		self.h = near(self.h, 0.62, dt, 5)
		self.prompt = ""
		if self.back > 0.75 then
			self.i += 1
			if self.i > 3 then self.i = 3 self.endAt = self.t + 0.8 self:say("set", { praise = if self.good > 2.8 then "Like glass" else nil }) else self.state = "wait" end
		end
	end
	if self.t > 30 then self.endAt = self.t end
	return self:take()
end
function Dip:score() return clamp(self.good / 3, 0, 1) end
function Dip:progress() return clamp((self.i - 1 + (if self.state == "up" then 1 elseif self.state == "down" and self.h < 0 then 0.5 else 0)) / 3, 0, 1) end
function Dip:coat(wand, list, wet)
	-- the later colours lie over the first, each a little less high: three bands, the last at the end
	for j = 1, 9 do
		local z = -0.56 + (j - 0.5) * 0.11
		local col = nil
		for i = 1, 3 do local b = self.bands[i] if b and z > b.to - 0.03 then col = b.c end end
		if col then
			local prof = ({ 0.118, 0.12, 0.137, 0.132, 0.137, 0.118, 0.112, 0.136, 0.118 })[j]
			table.insert(list, { k = "cyl", cf = wand * CF(0, 0, z) * A(0, pi / 2, 0), size = V3(0.114, 2 * prof + 0.012, 2 * prof + 0.012), color = lerpc(col, WHITE, 0.08 + 0.1 * (j % 2)), shine = true })
		end
	end
	for i = 1, 3 do local b = self.bands[i] if b and b.to > -0.6 and b.to < 0.4 then table.insert(list, { k = "cyl", cf = wand * CF(0, 0, b.to) * A(0, pi / 2, 0), size = V3(0.022, 0.31, 0.31), color = lerpc(b.c, WHITE, 0.45), neon = wet }) end end
end
function Dip:worn(wand) local l = {} self:coat(wand, l, false) return l end
function Dip:picture()
	local t = self.t
	local y = TOPY + self.h
	local sway = 0.02 * sin(t * 1.7)
	-- once it is out: two short shakes for the drops, then it is turned to the light and looked at, then back over the pot
	local b = if self.endAt then 0.75 + (self.t - (self.endAt - 0.8)) elseif self.state == "up" then self.back else 9
	local shake = if b < 0.4 then sin(b * 34) * 0.085 * smooth(b / 0.06) * (1 - smooth((b - 0.16) / 0.24)) else 0
	local look = if b < 9 then smooth((b - 0.18) / 0.3) * (if self.endAt then 1 else 1 - smooth((b - 0.56) / 0.2)) else 0
	local roll = 0.3 * sin(t * 0.8) + 0.75 * look -- the fingers turn it a little, to and fro: it never spins in a still hand
	self.stirs = (self.stirs or 0) + ((if self.state == "down" and self.h < -0.03 then 0.05 else 0) - (self.stirs or 0)) * 0.1
	local foot = V3(POT.X + sway + self.stirs * sin(t * 5), y - 0.1, POT.Z + self.stirs * cos(t * 5)) -- the pommel: it leans about this
	local wand = CF(foot) * A((self.lx or 0) + 0.3 * look, 0, (self.lz or 0) + shake - 0.16 * look) * CF(0, 0.52, 0) * A(pi / 2, 0, 0) * A(0, 0, roll) -- tip up, pommel down
	local o = { cam = self.cam, fov = self.fov, wand = wand, props = { pot = { cf = CF(POT) } }, extra = {}, heat = 0.2 }
	local e = o.extra
	self:coat(wand, e, true)
	local col = self.colors[self.i]
	if self.state == "up" and self.i < 3 then col = lerpc(self.colors[self.i], self.colors[self.i + 1], smooth(self.back / 0.75)) end
	local mid = V3(POT.X, TOPY, POT.Z)
	table.insert(e, { k = "cyl", cf = CF(mid) * A(0, 0, pi / 2), size = V3(0.02, 0.84, 0.84), color = lerpc(rgb("#140c18"), col, 0.75), neon = true })
	for i = 1, 14 do -- light turning in it
		local a = i * 0.9 + t * 0.8
		local r = 0.06 + 0.024 * i
		ball(e, mid + V3(cos(a) * r, 0.012, sin(a) * r), 0.028 + 0.012 * sin(t * 3 + i), lerpc(col, WHITE, 0.35 + 0.3 * sin(i * 2 + t)), { neon = true, flat = V3(0, 1, 0) })
	end
	if self.ring < 1 then for i = 0, 17 do local a = i / 18 * 2 * pi local r = 0.13 + 0.28 * self.ring ball(e, mid + V3(cos(a) * r, 0.02, sin(a) * r), 0.02 * (1 - self.ring), WHITE, NEON) end end
	for i = 1, 7 do local q = (t * 0.45 + i * 0.37) % 1 ball(e, mid + V3(0.27 * sin(i * 5), 0.03 + 0.75 * q, 0.27 * cos(i * 5)), 0.02 * (1 - q) + 0.004, lerpc(col, WHITE, 0.4), glow(0.15 + 0.7 * q)) end
	if self.state == "up" then for i = 1, 5 do local q = min(1, self.back * 1.6 - i * 0.12) if q > 0 then ball(e, V3(POT.X + 0.04 * sin(i * 3), y - (y - TOPY) * q * q, POT.Z + 0.05 * cos(i * 2)), 0.024 * (1 - 0.4 * q), lerpc(self.colors[self.i], WHITE, 0.3), NEON) end end end
	-- the mark on the wood: a ring of light
	if not self.endAt and self.state ~= "up" then
		local z = MARKS[self.i]
		for i = 0, 15 do local a = i / 16 * 2 * pi ball(e, wand * V3(cos(a) * 0.185, sin(a) * 0.185, z), 0.015, lerpc(GOLD, WHITE, 0.5 + 0.5 * sin(t * 7)), NEON) end
	end
	local hold = wand * CF(0, 0, -1.12)
	o.right = { hand = U.settle(CFrame.lookAt(hold.Position, hold.Position + wand.LookVector, (wand * A(0, 0, -roll * 0.7)).YVector * (if (wand * A(0, 0, -roll)).YVector.Z < 0 then -1 else 1)), self.walk.g.wand.w, U.elbowOf(self.cam.Position, U.RS, hold.Position), 0), x = self.walk.g.wand.x }
	o.arm = V3(2.9, 0.9, -2.4)
	o.light = { p = mid + V3(0, 0.55, 0.45), color = lerpc(col, WHITE, 0.25), b = 1.9 + (if self.state == "down" and self.h < 0 then 1 else 0) }
	return o
end
return out
end
