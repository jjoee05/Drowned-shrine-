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
local exp = math.exp
local WHITE, GOLD, CREAM = rgb("#fff6e4"), rgb("#ffc25a"), rgb("#f3d3a0")
local NEON = { neon = true }
local function glow(tr) return { neon = true, tr = tr } end
local out = {}

-- a flat strip from a to b, w wide; face = the way it looks
local function strip(list, a, b, w, face, color, o)
	local d = b - a
	if d.Magnitude < 1e-4 then return end
	local n = face - d.Unit * face:Dot(d.Unit)
	if n.Magnitude < 1e-3 then return end
	local x, y = d.Unit, n.Unit
	local q = { k = "block", cf = CFrame.fromMatrix((a + b) / 2, x, y, x:Cross(y)), size = V3(d.Magnitude * 1.12, 0.009, w), color = color }
	if o then for k, v in o do q[k] = v end end
	table.insert(list, q)
end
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
-- Every wood answers in its own way (the makers' notes in Story/Journal say how). hard = how fast it comes off; lo, hi = the pace at which it sings, units a second; say = told once, when it is laid in the lathe
-- thin = a ribbon like paper; lit = its edge glows; spit = sparks; pale = you see through it; buck = it gives a jump now and then
local GRAIN = {
	twig = { hard = 1.3, lo = 0.35, hi = 1.7 }, ash = { hard = 1, lo = 0.45, hi = 1.6 }, oak = { hard = 0.78, lo = 0.35, hi = 1.05, say = "Oak. Lean on it slowly" }, birch = { hard = 1.2, lo = 0.5, hi = 1.7, thin = true, say = "Birch. It peels like paper" },
	willow = { hard = 1.05, lo = 0.35, hi = 1.15, say = "Willow. Never hurry it" }, yew = { hard = 0.85, lo = 0.45, hi = 1.35, say = "Yew. A steady hand" }, heartwood = { hard = 0.9, lo = 0.45, hi = 1.45, buck = true, say = "It is still walking. Hold on" },
	stormpine = { hard = 1, lo = 0.6, hi = 1.8, spit = true, say = "Stormpine. Mind the sparks" }, emberwood = { hard = 1.05, lo = 0.45, hi = 1.6, lit = true, say = "Emberwood. The shavings glow" }, ghostwood = { hard = 1.1, lo = 0.45, hi = 1.5, pale = true, say = "Ghostwood. Look past it" },
}
local PLAIN = GRAIN.ash
-- what is hidden in each wood and only comes up under a warm cloth. how = how it is drawn, a, b = its colours
local FIGURE = {
	twig = { how = "flecks", a = "#5a3418", b = "#c99a5e", say = "It has a grain after all" }, ash = { how = "flame", a = "#7a4a20", b = "#e6bd80", say = "Flames in the ash" }, oak = { how = "rays", a = "#ecc58a", b = "#fff0c8", say = "Silver rays, right through the oak" },
	birch = { how = "eyes", a = "#6a3d1c", b = "#f6dfb0", say = "Bird's eyes in the birch" }, willow = { how = "ripple", a = "#7a5a30", b = "#f0d9a0", say = "Ripples, like water" }, yew = { how = "flame", a = "#f0a860", b = "#ffe2b0", say = "The yew burns red and gold" },
	heartwood = { how = "eyes", a = "#2a1608", b = "#d8a050", say = "It has eyes. They were shut" }, stormpine = { how = "bolt", a = "#cfe6ff", b = "#ffffff", glow = true, say = "There is lightning in it" }, emberwood = { how = "flame", a = "#ff7a2a", b = "#ffd070", glow = true, say = "It is still alight inside" }, ghostwood = { how = "stars", a = "#dfeaff", b = "#ffffff", glow = true, say = "Look. Stars" },
}
local WOODS = { yew = "#a8623c", heartwood = "#7d5a34", stormpine = "#8a8f86", emberwood = "#8a3f22", ghostwood = "#d9dde0", twig = "#8a6a48", ash = "#c9a878", oak = "#9a6c3f", birch = "#d8c09a", willow = "#b79a68" }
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
	self.floor_ = table.clone(self.r0) -- how deep this stroke may go: every stroke takes one even layer, end to end
	self.wood = rgb(WOODS[c.wood or "ash"] or "#b98a58")
	self.grain = GRAIN[c.wood or "ash"] or PLAIN
	self.v, self.strip, self.long, self.sang, self.cutting, self.fallen, self.way, self.shake = 0, 0, 0, 0, 0, {}, 0, 0
	self.layers = if self.grain.hard > 1.15 then 2 else 3 -- strokes to a wand; the first one finds the knots
	self.knots = {}
	local rnd = self.r
	for i = 1, 1 + min(3, floor((c.level or 1) / 2)) do table.insert(self.knots, { x = -1.05 + 2.1 * (i - 0.5) / (1 + min(3, floor((c.level or 1) / 2))) + rnd(-0.2, 0.2), a = rnd(0, 6), on = true }) end
	self.goal, self.at = V2(1.35, 0), V2(1.75, 0)
	self.spin, self.speed, self.run, self.flow, self.idle, self.best = 0, 0, 0, 0, 0, 0
	self.phase, self.oil, self.tp = "cut", 0, 0
	self.figure = FIGURE[c.wood or ""] or FIGURE.ash
	self.warm, self.up, self.fig = 0, 0, {}
	self.bark = {}
	for j = 1, 28 do self.bark[j] = true end
	self.left = 1
	self.prompt = self.grain.say or "Sweep the chisel along the wood"
	self:eye(0, V3(X0, 2.35, 3.95), V3(X0, 1.06, 1.1), 41)
	return self
end
local function xOf(i) return 1.2 + (ZA - (i - 0.5) * W) end -- where slice i lies, from the middle of the wood to the right
Carve.xOf = xOf
function Carve:knot() for _, k in self.knots do if k.on and abs(self.at.X - k.x) < 0.13 then return k end end return nil end
function Carve:layer()
	local n = self.layers
	for i = 1, N do self.floor_[i] = max(self.to[i], self.now[i] - (self.r0[i] - self.to[i]) / n * 1.02) end
end
-- the ribbon that is being cut comes off: it falls to the bench and lies there
function Carve:drop()
	if self.strip > 0.3 then
		table.insert(self.fallen, { p = AXIS + V3(self.at.X, 0, 0) + LOW * 0.16, l = self.strip, t = 0, s = #self.fallen * 1.7 + self.strip, d = self.way })
		if #self.fallen > 6 then table.remove(self.fallen, 1) end
		if self.strip > self.long then self.long = self.strip end
	end
	self.strip, self.told = 0, if (self.wholes or 0) > 0 then 2 else 0 -- who has done it once need not be told on the way
end
function Carve:step(dt, inp)
	self.t += dt
	local t = self.t
	for _, q in self.fallen do q.t += dt end
	self.speed = near(self.speed, if self.phase == "end" then 0.9 elseif self.phase == "oil" then 2.6 else 11, dt, 2.5) -- under the cloth it goes slowly: there is something to see
	self.spin += self.speed * dt
	local lean = if self.phase == "end" and self.up > 0.78 then 1 else 0 -- there it is: a closer look
	self:eye(dt, V3(X0 + 0.12 * self.at.X * (1 - lean), 2.35 - 0.35 * lean, 3.95 - 0.5 * lean), V3(X0 + 0.06 * self.at.X * (1 - lean), 1.06 + 0.06 * lean, 1.1), 41 - 9 * lean)
	if self.phase == "end" then
		self.tp += dt
		if self.tp > (if self.up > 0.78 then 1.8 else 0.9) then self.done = true end
		return self:take()
	end
	if inp.u then inp.v = 0 else inp.sy = 0 end
	local was = self.at.X
	-- the wood holds the blade: the more there is to take off and the harder it is, the slower it lets you by. A stick pushed right over still sings; it is a hurried finger that chatters
	local drag = if self.phase == "cut" then clamp(1.3 - 0.8 * self.grain.hard, 0.2, 0.7) * min(1, self.flow * 0.9) else 0
	self:lead(dt, inp, if self.phase == "cut" then 2.15 * (1 - drag) else 3.5, V2(-1.72, 0), V2(1.72, 0))
	if self.phase == "cut" and inp.u then
		local most = 2.7 * (1 - 0.6 * drag) * dt
		self.at = V2(clamp(self.at.X, was - most, was + most), self.at.Y)
	end
	-- a knot stops the blade: knock it out
	local k = nil
	if self.phase == "cut" then
		for _, q in self.knots do
			if q.on and (was - q.x) * (self.at.X - q.x) <= 0.0001 or q.on and abs(self.at.X - q.x) < 0.05 then k = q break end
		end
		if not k and self.met and self.met.on and abs(was - self.met.x) < 0.07 and abs((inp.u or self.at.X) - self.met.x) < 0.3 then k = self.met end -- a finger lifted to tap the knot no longer pushes against it: it is at the knot all the same, and the tap must count
		self.met = k or (if self.met and self.met.on then self.met else nil)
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
			self.prompt = if t < 3 and self.grain.say then self.grain.say elseif self.harsh and self.harsh > 0.5 then "Slower. Let it peel" elseif self.long < 1.2 and t > 6 then "One long smooth stroke, end to end" else "Sweep the chisel along the wood"
		end
	end
	self.jolt_ = max(0, (self.jolt_ or 0) - dt)
	local x = self.at.X
	if self.phase == "cut" then
		-- how it goes: at its own pace it sings and peels, hurried it chatters, dawdled over it only makes dust
		local gr = self.grain
		self.v = near(self.v, abs(x - was) / max(dt, 1e-3), dt, 14)
		local way = if x > was + 1e-4 then 1 elseif x < was - 1e-4 then -1 else self.way
		if way ~= self.way or k then self:drop() self.way = way self:layer() end -- it turned back, or a knot stopped it: the ribbon breaks
		local sings = self.v > gr.lo and self.v < gr.hi
		local mad = clamp((self.v - gr.hi) / 0.6, 0, 1)
		local eager = if sings then 1.18 elseif self.v <= gr.lo then 0.75 + 0.43 * self.v / gr.lo else 1.18 - 0.5 * mad
		if gr.buck and not k then -- it kicks against the hand: a small jump along the wood
			self.kick = (self.kick or 2.2) - dt
			if self.kick <= 0 then self.kick = self.r(1.6, 3.2) self.shake = 0.9 self:say("slip", { p = AXIS + V3(x, 0, 0) }) end
		end
		local cut, total = 0, 0
		local half = 0.12
		for i = 1, N do
			local d = abs(clamp(xOf(i), -1.4, 1.4) - clamp(x, -1.4, 1.4)) -- the last bit at either end comes by itself
			if d < half and t > 0.35 then
				local take = min(max(0, self.now[i] - self.floor_[i]), dt * 0.62 * gr.hard * eager * (1 - (d / half) ^ 2 * 0.75))
				for _, q in self.knots do if q.on and abs(q.x - xOf(i)) < 0.075 then take = 0 end end
				self.now[i] -= take
				cut += take
			end
			total += max(0, self.now[i] - self.to[i]) / (self.r0[i] - self.to[i])
		end
		self.left = total / N
		self.flow = near(self.flow, min(1, cut / dt * 0.42), dt, 12)
		if self.flow > 0.14 then
			self.run += dt
			self.cutting += dt
			if sings then self.sang += dt end
			self.harsh = near(self.harsh or 0, mad, dt, 3)
			if mad > 0.35 then self.shake = max(self.shake, 0.35 + 0.5 * mad) end
			if mad > 0.6 and self.strip > 0 then self:drop() -- torn
			elseif self.v > gr.lo * 0.6 then self.strip = min(3.3, self.strip + abs(x - was)) end
			self.tick_ = (self.tick_ or 0) - dt
			if self.tick_ <= 0 then
				local at = AXIS + V3(x, 0, 0) + LOW * self:radius(x)
				self.tick_ = if mad > 0.35 then 0.07 else 0.11
				if mad > 0.35 then self:say("chatter", { p = at, w = mad }) else self:say("shave", { p = at, w = self.flow, pitch = (if sings then 0.92 else 0.72) * (1 + 0.2 * self.strip) }) end -- the longer it gets, the higher it sings
				if gr.spit then self:say("spit", { p = at }) end
			end
			local told = self.told or 0
			for i, q in { { 1.2, "A long one!" }, { 1.95, "Keep going..." }, { 2.6, "End to end!" } } do
				if self.strip > q[1] and told < i then
					self.told = i
					self.best += 1
					if i == 3 then self.wholes = (self.wholes or 0) + 1 end
					local every = i == 3 and self.wholes >= self.layers - 1
					self:say(if every then "record" elseif i == 3 then "whole" else "curl", { p = AXIS + V3(x, 0, 0) + LOW * 0.15, praise = if every then "Every stroke whole!" else q[2], n = i })
				end
			end
		else
			self.run = max(0, self.run - dt * 4)
			self.harsh = near(self.harsh or 0, 0, dt, 3)
			if self.run <= 0 and self.strip > 0 then self:drop() end
		end
		self.shake = near(self.shake, 0, dt, 9)
		for j = 1, 28 do -- the bark comes off in rings
			if self.bark[j] then
				local a = xOf(1) + W / 2 - (j - 1) / 28 * 3.32 + 0.04
				local xx = a - 3.32 / 56
				local i = clamp(floor((1.2 + ZA - xx) / W) + 1, 1, N)
				if self.now[i] < BLANK - 0.02 then self.bark[j] = false self:say("bark", { p = AXIS + V3(xx, 0, 0) + LOW * 0.18 }) end
			end
		end
		if self.left < 0.05 and (abs(x) > 1.4 or self.strip < 0.3 or self.left < 0.004) then -- a ribbon that is on its way is let run out
			for i = 1, N do self.now[i] = self.to[i] end
			for j = 1, 28 do self.bark[j] = false end
			for _, q in self.knots do q.on = false end
			self:drop()
			self.phase, self.took = "oil", t
			self.wet = {}
			for i = 1, 22 do self.wet[i], self.fig[i] = 0, 0 end
			self.turned, self.way = x, 0
			self.prompt = "Rub the oil in, end to end, and quick: get it warm"
			self:say("shaped", { p = AXIS, praise = if self.sang > 0.7 * self.cutting and (self.wholes or 0) >= self.layers - 1 then "Like butter" else "That's a wand" })
		end
	else
		self.flow = near(self.flow, 0, dt, 9)
		local sum, seen = 0, 0
		-- long quick strokes warm the wood, a short one lets it cool. Warm, it drinks, and what is hidden in it comes up
		self.v = near(self.v, abs(x - was) / max(dt, 1e-3), dt, 14)
		local way = if x > was + 1e-4 then 1 elseif x < was - 1e-4 then -1 else self.way
		if way ~= self.way then
			local long = abs(was - self.turned)
			if self.way ~= 0 then
				if long > 2.4 then self.warm = min(1, self.warm + 0.4) self:say("shave", { p = AXIS + V3(was, 0, 0), w = 0.5 + 0.5 * self.warm, pitch = 0.7 + 0.5 * self.warm }) else self.warm *= 0.55 + 0.4 * min(1, long / 2.4) end
			end
			self.turned, self.way = was, way
		end
		self.warm = clamp(self.warm + (0.22 * min(1.3, self.v / 2.4) - 0.1) * dt, 0, 1)
		for i = 1, 22 do
			local d = abs(xOf((i - 0.5) * N / 22) - x)
			d = min(d, if abs(x) > 1.3 and xOf((i - 0.5) * N / 22) * x > 0 and abs(xOf((i - 0.5) * N / 22)) > 1.3 then 0.1 else 9)
			if d < 0.24 then
				self.wet[i] = min(1, self.wet[i] + dt * 7 * (1 - d / 0.24))
				self.fig[i] = min(1, self.fig[i] + dt * 20 * smooth((self.warm - 0.2) / 0.4) * (1 - 0.6 * d / 0.24))
			end
			sum += self.wet[i]
			seen += self.fig[i]
		end
		self.oil, self.up = sum / 22, seen / 22
		self.oiled = if self.oil > 0.93 then (self.oiled or 0) + dt else 0
		if self.oil > 0.93 and (self.up > 0.8 or self.oiled > 3.4) or t - self.took > 12 then
			if self.up > 0.78 then for i = 1, 22 do self.fig[i] = 1 end self:say("whole", { p = AXIS + V3(0, 0.2, 0), praise = self.figure.say }) end
			for i = 1, 22 do self.wet[i] = 1 end
			self.phase, self.tp, self.prompt = "end", 0, ""
			self:say("set", { p = AXIS, praise = if self.up <= 0.78 and self:score() > 0.93 then "Beautiful" else nil })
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
	local s = 1 - max(0, (self.took or self.t) - par) / 45 -- it cannot be spoilt; but who lets it sing is forgiven a slow hand, and gets more out of a quick one
	if self.cutting > 0.5 then s = min(s, 1) - 0.13 * (1 - self.sang / self.cutting) - 0.05 * (1 - min(1, self.long / 2)) end
	return clamp(s, 0.45, 1) * (if self.phase == "cut" then 1 - self.left else 1)
end
function Carve:progress() return if self.phase == "cut" then (1 - self.left) * 0.8 elseif self.phase == "oil" then 0.8 + 0.2 * self.oil else 1 end
-- the figure of the wood. on(px, a) = a place on its skin, seen(px, a) = how far it has come up there, out(a) = away from the wood
function Carve:grainy(e, count, spin, deep, shown, on, seen, out)
	local f, t = self.figure, self.t
	local ca, cb = rgb(f.a), rgb(f.b)
	for j = 1, count do
		local px = -1.45 + 2.9 * ((j * 0.618) % 1)
		local a = spin + j * j * 1.13
		local k = seen(px, a)
		if k > 0.05 then
			local lit = f.glow and 0.55 + 0.45 * sin(t * 3 + j * 1.7) or 0
			local col = lerpc(deep, lerpc(ca, cb, if f.glow then lit else 0.5 + 0.5 * sin(j * 2.1)), k * (if f.glow then 1 else 0.72))
			local look = if f.glow and k > 0.4 then { neon = true, tr = clamp(1.05 - k * shown, 0, 0.9) } else { shine = true }
			if f.how == "eyes" then
				local n = out(a)
				ball(e, on(px, a), 0.02 * k * shown, lerpc(deep, ca, k), { flat = n })
				ball(e, on(px, a) + n * 0.003, 0.0105 * k * shown, col, { flat = n })
			elseif f.how == "stars" then
				ball(e, on(px, a), (0.008 + 0.008 * (j % 3)) * k * shown, col, look)
			else
				local wide = if f.how == "flecks" then 0.03 else 0.085
				local thick = (if f.glow then 0.0065 else 0.0032) + 0.0028 * (j % 2)
				local n = if f.how == "rays" or f.how == "flecks" then 1 elseif f.how == "bolt" then 3 else 2
				local last
				for i = 0, n do
					local q = i / n - 0.5
					local p = if f.how == "rays" then on(px + 0.012 * q, a + 0.9 * q) elseif f.how == "ripple" then on(px + 0.025 * cos(i * pi), a + 1.5 * q) elseif f.how == "bolt" then on(px + wide * 2.4 * q, a + 0.4 * (if i % 2 == 0 then 1 else -1)) else on(px + wide * 2 * q, a + 0.55 * (if i == 1 then 1 else -0.2))
					if last then thread(e, last, p, thick * (0.4 + 0.6 * k) * shown, col, look) end
					last = p
				end
			end
		end
	end
end
-- it stays in the wood: the whole make long, until the wand is wrapped
function Carve:worn(wand)
	local l = {}
	if self.up <= 0.78 then return l end
	self:grainy(l, 34, 0, lerpc(self.wood, rgb("#6e2408"), 0.62), 1, function(px, a)
		local z = px - 1.2
		local mx, my, r = K.wood(z)
		return wand * V3(mx + cos(a) * (r + 0.001), my + sin(a) * (r + 0.001), z)
	end, function(px) return if px > 1.35 then 0 else 1 end, function(a) return wand:VectorToWorldSpace(V3(cos(a), sin(a), 0)) end)
	return l
end
function Carve:picture()
	local t = self.t
	local shake = (self.jolt_ or 0) * 0.05 + 0.011 * self.shake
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
	if self.wet and self.up > 0.01 then
		self:grainy(e, 46, self.spin, deep, if self.phase == "end" then 1 + 0.35 * sin(min(1, self.tp / 0.8) * pi) else 1, function(px, a) return AXIS + V3(px, 0, 0) + V3(0, cos(a), sin(a)) * (self:radius(px) + 0.0015) end, function(px, a) return if sin(a) > -0.35 then self.fig[clamp(floor((1.2 + ZA - px) / W / N * 22) + 1, 1, 22)] or 0 else 0 end, function(a) return V3(0, cos(a), sin(a)) end)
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
	-- the ribbons that have come off: down on to the bench, a bounce, and there they lie till the wand is made
	for _, q in self.fallen do
		local gr = self.grain
		local h = q.p.Y - 0.07
		local tf = (h / 3.4) ^ 0.5
		local u = q.t / tf
		local y = if u < 1 then h * (1 - u * u) elseif u < 1.7 then 0.12 * h * sin((u - 1) / 0.7 * pi) else 0
		local go = min(u, 1.7)
		local at = V3(clamp(q.p.X - q.d * 0.12 * go + 0.1 * sin(q.s * 3), -1.5, 1.5), 0.07 + y, q.p.Z + 0.08 + (0.14 + 0.13 * sin(q.s * 2.3)) * go)
		-- a rolled shaving, the longer the stroke the longer the roll. It tumbles down and rocks till it lies
		local rock = 0.25 * sin(q.t * 14) * exp(-max(0, u - 1) * 2.2) * (if u > 1 then 1 else 0)
		local cf = CF(at) * A(0, 2.6 * sin(q.s * 1.9) + 0.8 * go, 0) * A((1 - min(1, u)) * 3 + rock, 0, 0.04)
		local col = if gr.lit then lerpc(rgb("#ff7a2a"), rgb("#4a2414"), min(1, q.t / 2.5)) else lerpc(pale, deep, 0.12)
		table.insert(e, { k = "model", model = if q.l > 1.9 then "craft_ribbon_3" elseif q.l > 0.9 then "craft_ribbon_2" else "craft_ribbon_1", cf = cf, color = col, neon = gr.lit and q.t < 1.6 or nil, tr = if gr.pale then 0.45 else nil })
	end
	-- THE CHISEL
	local r = self:radius(x)
	local edge = AXIS + V3(x, 0, 0) + LOW * (r + 0.004) + V3(0, 0, 0.02)
	local lean = clamp((self.goal.X - x) * 0.5, -0.35, 0.35)
	local D = V3(0.42 - lean * 0.5, -0.34, 0.84).Unit -- from the edge back to the hand
	if self.phase == "cut" then
		if t < 0.4 then edge += D * 0.6 * (1 - smooth(t / 0.4)) end
		if self.shake > 0.02 then edge += D * 0.05 * self.shake * abs(sin(t * 61)) + V3(0, 0.02 * self.shake * sin(t * 83), 0) end -- it bounces off the wood
		if (self.jolt_ or 0) > 0 then edge += D * 0.16 * sin((self.jolt_ or 0) / 0.25 * pi) end
		local H = CFrame.lookAt(edge + D * 1.52, edge, V3(0, 1, 0)) * A(0, 0, 0.12 * sin(t * 31) * self.flow * 0.3 - lean)
		o.props.gouge = { cf = H }
		self.H = H
		-- its edge shines, so that there is never a doubt where it is
		thread(e, edge + V3(-0.075, 0, 0.012), edge + V3(0.075, 0, 0.012), 0.009, WHITE, NEON)
		ball(e, edge + V3(0, 0, 0.03), 0.13, GOLD, glow(0.86))
		if self.flow > 0.06 then
			-- THE SHAVING: a ribbon off the edge, wound the way it was cut, as long as this stroke has been. It rolls itself up in the air above the bench
			local gr = self.grain
			local last
			local long = 0.16 + self.strip * 0.62
			local n = 12 + floor(24 * min(1, self.strip / 2.75))
			local thick = (if gr.thin then 0.02 else 0.03) * min(1, self.flow * 2)
			for i = 0, n do -- a peel: it streams away over the wood that is done, turning, sagging under its own weight
				local q = i / n
				local a = q * (6 + 11 * long) * -self.way + t * 9
				local c = (0.035 + 0.085 * min(1, q * 3)) * (1 - 0.2 * q)
				local sag = 0.1 * q + 0.42 * q * q * min(1.2, long)
				local p = edge + V3(-self.way * (0.05 + q * long) + 0.03 * sin(a), 0.02 - sag + c * cos(a) + 0.035 * sin(t * 4 - q * 6) * q, 0.12 + 0.3 * min(1, q * 2) + c * sin(a))
				if last then
					local col = lerpc(pale, WHITE, 0.15 + 0.2 * sin(a))
					if gr.lit then col = lerpc(rgb("#ff7a2a"), rgb("#8a3f22"), q) end
					strip(e, last, p, thick * (2.6 - 1.2 * q), (V3(0, cos(a), sin(a))), col, if gr.lit and q < 0.5 then NEON elseif gr.pale then { tr = 0.45 } else nil)
				end
				last = p
			end
		end
		o.right = { hand = U.settle(H, self.walk.g.iron.w, U.elbowOf(self.cam.Position, U.RS, H.Position), 0), x = self.walk.g.iron.x }
		o.light = { p = edge + V3(0.1, 0.35, 0.6), color = GOLD, b = 1.2 + 0.4 * self.flow }
	else
		-- a cloth with oil, wrapped round the wood
		local lift = if self.phase == "end" then smooth(self.tp / 0.6) else 0
		local at = AXIS + V3(x + 0.5 * lift, -0.75 * lift, 0.8 * lift)
		for i = -2, 2 do
			table.insert(e, { k = "cyl", cf = CF(at + V3(i * 0.055, 0.004 * sin(t * 25 + i), 0)) * A(0, 0.1 * sin(i * 4), 0.08 * i), size = V3(0.062, 2 * r + 0.085 + 0.012 * sin(i * 5 + t * 9), 2 * r + 0.085 + 0.012 * cos(i * 3)), color = lerpc(rgb("#d9cbb0"), rgb("#a8812c"), 0.45 + 0.1 * sin(i * 3)), skin = "linen" })
		end
		ball(e, at + LOW * (r + 0.09), 0.075, rgb("#cdb98e"), { skin = "linen" })
		local grip = CFrame.lookAt(at, at + V3(-1, 0, 0))
		local cam = self.cam.Position
		o.right = { hand = U.settle(grip, self.walk.g.wand.w, U.elbowOf(cam, U.RS, at), 8 * sin(t * 6)), x = self.walk.g.wand.x }
		o.light = { p = AXIS + V3(x, 0.7, 0.8), color = GOLD, b = 1.9 + (if self.phase == "end" then 1.6 * sin(min(1, self.tp / 0.9) * pi) else 0) }
		for i = 1, floor(10 * self.warm) do local q = (t * 1.1 + i * 0.37) % 1 ball(e, at + V3(0.16 * sin(i * 5), r + 0.05 + 0.5 * q, 0.08 * cos(i * 3)), 0.03 + 0.05 * q, CREAM, glow(0.8 + 0.19 * q)) end -- it steams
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
-- how hard each pot may be pulled at: thin lacquer lets go early, thick lacquer stretches a long way first. cling = how tall it stretches
local POTS = { { lim = 0.86, cling = 0.15 }, { lim = 1.05, cling = 0.2 }, { lim = 1.25, cling = 0.27 } }
local MARKS = { -0.34, -0.12, 0.1 } -- how far up the handle each colour goes (along the wand: -Z is up here)
function Dip.new(c)
	local self = setmetatable(base("dip", c), Dip)
	self.plane = { o = POT + V3(0, 1.4, 0), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 4, h = 2.4 }
	self.colors = {}
	for i, h in SETS[1 + floor(self.r() * #SETS * 0.999)] do self.colors[i] = rgb(h) end
	self.i, self.h, self.v, self.bands, self.good, self.ring = 1, 0.75, 0, {}, 0, 9
	self.pots, self.gloss, self.runs, self.glass = {}, {}, {}, 0
	local turn = floor(self.r() * 2.999)
	for i = 1, 3 do self.pots[i] = POTS[(turn + i * (if self.r() < 0.5 then 1 else 2)) % 3 + 1] end
	self.strain, self.sung, self.way, self.note = 0, 0, 0, 0
	self.prompt = ""
	self.state = "wait"
	self:eye(0, V3(POT.X - 0.3, 2.35, 4.75), V3(POT.X + 0.08, 0.98, 1.6), 35)
	return self
end
-- h = how far the pommel is above the lacquer. Under it: the colour climbs as high as the wood goes in
function Dip:step(dt, inp)
	self.t += dt
	self.ring += dt
	local down = if inp.u then inp.down == true else (inp.sy or 0) < -0.35 or inp.hold == true
	-- how hard it is pulled up: the stick pushed up, or a finger that slides up
	local fv = if inp.u and inp.down and self.fvWas then (inp.v - self.fvWas) / max(dt, 1e-3) else 0
	self.fvWas = if inp.u and inp.down then inp.v else nil
	self.fv = near(self.fv or 0, clamp(fv, -3, 3), dt, 14)
	local pull = if inp.u then clamp(self.fv * 0.8, 0, 1) else clamp(((inp.sy or 0) - 0.12) / 0.88, 0, 1)
	if self.state == "down" and self.fv > 0.5 then down = false end
	self:eye(dt, V3(POT.X - 0.3, 2.35, 4.75), V3(POT.X + 0.08, 0.98, 1.6), 35)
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
	self.mark = want -- and the hand of light lets go there (CraftLesson)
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
			self.q = if off < 0.055 * (1 + self.easy) then 1 elseif off < 0.12 * (1 + self.easy) then 0.85 else 0.6
			if self.q < 0.9 then if -self.h < want then self.soon = (self.soon or 0) + 1 else self.late = (self.late or 0) + 1 end end -- for the word afterwards (CraftLesson.why)
			if self.q < 0.7 then self.hits += 1 end
			self.state, self.from, self.v = "draw", -self.h, 0
			self.strain, self.sung, self.way, self.note, self.torn, self.over = 0, 0, 0, 0, false, 0
			self:say("turn", { p = V3(POT.X, TOPY + 0.1, POT.Z), praise = if self.q == 1 then ({ "On the ring", "Lovely", "Beautiful" })[self.i] else nil })
		end
		if self.state == "down" and not down and self.h >= -0.08 then self.state = "wait" end
	elseif self.state == "draw" then
		-- the lacquer holds on. Left alone the hand comes up slowly and all is well; pulled, it stretches and sings; pulled too hard, it tears.
		-- the less wood is still in it, the less it can bear: quick at first, softer at the end
		local pot = self.pots[self.i]
		local left = clamp(-self.h / self.from, 0, 1)
		local bears = pot.lim * (0.7 + 0.3 * left) * (1 + 0.3 * self.easy)
		self.bears = bears
		self.v = near(self.v, 0.4 + 0.95 * pull, dt, 8)
		if self.torn then self.v = min(self.v, 0.75) end
		self.h += self.v * dt
		self.way += self.v * dt
		local want = if self.torn then 0 else self.v / bears
		self.strain = near(self.strain, want, dt, 12)
		self.prompt = if self.i == 1 and not self.torn then "Pull it up. The harder it clings, the brighter it dries" else ""
		if self.strain > 0.6 and not self.torn then
			self.sung += self.v * dt
			self.note -= dt
			if self.note <= 0 then
				self.note = 0.09
				self:say("cling", { p = V3(POT.X, TOPY + 0.1, POT.Z), w = clamp(self.strain, 0, 1), pitch = 0.8 + 0.7 * (1 - left) + 0.12 * self.i })
			end
		end
		self.over = if self.strain > 1.08 then self.over + dt else max(0, self.over - dt * 2)
		if self.over > 0.16 and not self.torn then
			self.torn, self.ring = true, 0
			self.tears = (self.tears or 0) + 1
			self.runs[self.i] = 0.3 + 0.5 * left
			self:say("tear", { p = V3(POT.X, TOPY + 0.12, POT.Z), w = 0.8 })
		end
		if self.h > 0.03 then
			local g = if self.torn then 0 else clamp(self.sung / max(self.way, 0.01) / 0.7, 0, 1)
			self.gloss[self.i] = g
			local q = self.q * (0.86 + 0.14 * g)
			self.good += q
			if g > 0.75 then self.glass += 1 end
			self.state, self.back, self.strain = "up", 0, 0
			self:say("lift", { p = V3(POT.X, TOPY + 0.1, POT.Z), n = self.i })
			if g > 0.75 then self:say("curl", { p = V3(POT.X, TOPY + 0.4, POT.Z), pitch = 0.9 + 0.12 * self.i, praise = "Like glass" }) end
		end
	else
		self.back += dt
		self.h = near(self.h, 0.62, dt, 5)
		self.prompt = ""
		if self.back > 0.75 then
			self.i += 1
			if self.i > 3 then self.i = 3 self.endAt = self.t + 0.8 self:say("set", {}) if self.glass == 3 then self:say("whole", { p = V3(POT.X, TOPY + 0.9, POT.Z), praise = "Three coats of glass!" }) end else self.state = "wait" end
		end
	end
	if self.t > 30 then self.endAt = self.t end
	return self:take()
end
function Dip:score() return clamp(self.good / 3, 0, 1) end
function Dip:progress() return clamp((self.i - 1 + (if self.state == "up" then 1 elseif self.state == "draw" then 0.7 elseif self.state == "down" and self.h < 0 then 0.5 else 0)) / 3, 0, 1) end
function Dip:coat(wand, list, wet)
	-- the later colours lie over the first, each a little less high: three bands, the last at the end
	for j = 1, 24 do
		local z = -0.6 + (j - 0.5) * 0.0413
		local n = nil
		for i = 1, 3 do local b = self.bands[i] if b and z > b.to - 0.02 then n = i end end
		if n then
			local b, fat = self.bands[n], 0.022
			local mx, my, prof = K.wood(z)
			local lip = 0.012 * math.exp(-((z - b.to) / 0.035) ^ 2) -- it stands a little proud where it stopped
			local col = lerpc(b.c, rgb("#120a16"), 0.3 * clamp((z - b.to) / 0.3, 0, 1)) -- deeper where more of it lies
			table.insert(list, { k = "cyl", cf = wand * CF(mx, my, z) * A(0, pi / 2, 0), size = V3(0.0425, 2 * prof + fat + lip, 2 * prof + fat + lip), color = lerpc(col, WHITE, 0.05 + 0.5 * lip / 0.012 * 0.3), shine = true })
		end
	end
	local eye = self.cam.Position
	for i = 1, 3 do
		local b, g = self.bands[i], self.gloss[i]
		local nextTo = if self.bands[i + 1] then self.bands[i + 1].to else 0.36
		if b and g and g > 0.3 then -- a coat that dried like glass carries one long clean light, always on the side of the eye
			local l = wand:PointToObjectSpace(eye)
			local a = math.atan2(l.Y, l.X) + 0.55
			local len = min(nextTo, 0.36) - b.to
			if len > 0.05 then
				local n = max(2, floor(len / 0.05))
				for q = 1, n do -- the light follows the turned shape
					local z = b.to + len * (0.12 + 0.76 * (q - 0.5) / n)
					local mx, my, r = K.wood(z)
					local w = sin((q - 0.5) / n * pi) ^ 0.6
					table.insert(list, { k = "ball", cf = wand * CF(mx + cos(a) * (r + 0.008), my + sin(a) * (r + 0.008), z), size = V3(0.02 * w, 0.02 * w, len * 0.76 / n * 1.7), color = lerpc(b.c, WHITE, 0.82), neon = true, tr = 0.75 - 0.6 * g })
				end
			end
		end
		local run = self.runs[i]
		if b and run then -- where it tore, two runs stay in the coat
			for k = 1, 2 do
				local l = wand:PointToObjectSpace(eye)
				local a = math.atan2(l.Y, l.X) - 0.5 + 0.8 * k - 0.4
				for q = 0, 2 do local z = b.to + 0.05 + q * 0.035 * (1 + run) local mx, my, r = K.wood(z) table.insert(list, { k = "ball", cf = wand * CF(mx + cos(a) * (r + 0.008), my + sin(a) * (r + 0.008), z), size = V3(1, 1, 1.5) * (0.026 + 0.009 * q), color = lerpc(b.c, WHITE, 0.12), shine = true }) end
			end
		end
	end
end
function Dip:worn(wand) local l = {} self:coat(wand, l, false) return l end
function Dip:picture()
	local t = self.t
	local y = TOPY + self.h
	local sway = 0.02 * sin(t * 1.7)
	-- once it is out: two short shakes for the drops, then it is turned to the light and looked at, then back over the pot
	local b = if self.endAt then 0.75 + (self.t - (self.endAt - 0.8)) elseif self.state == "up" then self.back else 9
	local shake = if b < 0.4 then sin(b * 34) * 0.085 * smooth(b / 0.06) * (1 - smooth((b - 0.16) / 0.24)) else 0
	local look = if b < 9 then smooth((b - 0.18) / 0.3) * (if self.endAt or self.i == 3 then 1 else 1 - smooth((b - 0.56) / 0.2)) else 0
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
	-- the lacquer that will not let go: a skirt drawn up round the wood, taller and thinner the harder it is pulled
	local fall = if self.state == "draw" then 0 elseif self.state == "up" then self.back / 0.26 else 1 -- let go: it snaps thin and drops back into the pot
	if self.state == "draw" and not self.torn or fall > 0 and fall < 1 then
		if fall == 0 then self.stretched = clamp(self.strain, 0, 1.1) end
		local st = self.stretched or 0
		local tall = (0.03 + self.pots[self.i].cling * st * st) * (1 - fall * fall)
		local shiver = if st > 0.85 then 0.012 * sin(t * 90) * (st - 0.85) / 0.25 else 0
		for j = 0, 15 do
			local k = (j + 0.5) / 16
			local rr = (0.112 + (0.2 - 0.05 * st) * (1 - k) ^ 3.2) * (1 - 0.8 * smooth(fall * 1.3) * k)
			table.insert(e, { k = "cyl", cf = CF(mid.X + (foot.X - POT.X) * k + shiver * k, mid.Y + tall * k, mid.Z + (foot.Z - POT.Z) * k) * A(0, 0, pi / 2), size = V3(tall / 16 + 0.006, 2 * rr, 2 * rr), color = lerpc(lerpc(rgb("#140c18"), col, 0.82), WHITE, 0.3 * k * k * st), shine = true })
		end
		if st > 0.6 and fall == 0 then for i = 0, 11 do local a = i / 12 * 2 * pi + t * 2 ball(e, mid + V3(cos(a) * 0.17, tall + 0.01, sin(a) * 0.17), 0.012 + 0.02 * (st - 0.6), WHITE, NEON) end end
	end
	-- the mark on the wood: a ring of light
	if not self.endAt and self.state ~= "up" and self.state ~= "draw" then
		local z = MARKS[self.i]
		for i = 0, 15 do local a = i / 16 * 2 * pi ball(e, wand * V3(cos(a) * 0.185, sin(a) * 0.185, z), 0.015, lerpc(GOLD, WHITE, 0.5 + 0.5 * sin(t * 7)), NEON) end
	end
	local hold = wand * CF(0, 0, -1.12)
	o.right = { hand = U.settle(CFrame.lookAt(hold.Position, hold.Position + wand.LookVector, (wand * A(0, 0, -roll * 0.7)).YVector * (if (wand * A(0, 0, -roll)).YVector.Z < 0 then -1 else 1)), self.walk.g.wand.w, U.elbowOf(self.cam.Position, U.RS, hold.Position), 0), x = self.walk.g.wand.x }
	o.arm = V3(2.9, 0.9, -2.4)
	local dry = smooth(self.h / 0.3) -- over the pot the wood is lit as wood; the colour of the pot only takes it as it goes in
	o.light = { p = mid + V3(0, 0.55 + 0.5 * dry, 0.45 + 0.4 * dry), color = lerpc(col, rgb("#fff1dc"), 0.3 + 0.55 * dry), b = 1.9 + (if self.state == "down" and self.h < 0 then 1 elseif self.state == "draw" then 1 + 1.2 * clamp(self.strain, 0, 1) else 0) }
	return o
end
return out
end
