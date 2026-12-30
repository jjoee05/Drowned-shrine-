--!nonstrict
-- THE ROLL: what will it be? The wand hangs in the dark and is swallowed by light while the luck meter climbs. Every rarity it passes changes the colour of everything, and before each one it nearly stops. Then it bursts, and RevealShow has the wand. Pure. Owner: reveal chat.
--   local s = Roll.new({ r = 1..7, colors = { hex }, walk?, ref? })     s:step(dt)      s.v = the meter, 0..7      s.at = the rarity it stands at, 0..7      s.shake 0..1      s.done      s:skip()
--   s:picture() (needs ref, a RevealShow of the best band: where the wand floats and the eye stands)      s:take() → { kind = "climb" | "nearly" | "burst", r }      Roll.length(r) seconds
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, floor, exp = math.sin, math.cos, math.pi, math.clamp, math.floor, math.exp
local Roll = {}
Roll.__index = Roll
local D = { 0.55, 0.6, 0.75, 1.0, 1.3, 1.6, 2.0 } -- how long the way to each takes
local TEASE, BURST = 0.75, 0.32
local BANDS = { 45, 50, 70, 85, 95, 96, 97 }
Roll.GRADE = BANDS -- which of the six ways of RevealShow follows
local function rgb(h) return { tonumber(string.sub(h, 2, 3), 16) / 255, tonumber(string.sub(h, 4, 5), 16) / 255, tonumber(string.sub(h, 6, 7), 16) / 255 } end
local function mixc(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
local function hash(n) local v = sin(n * 127.1 + 311.7) * 43758.5453 return v - floor(v) end
function Roll.length(r) local t = TEASE + BURST for i = 1, r do t += D[i] end return t end
function Roll.new(o)
	local self = setmetatable({ o = o, r = clamp(o.r or 1, 1, 7), t = 0, v = 0, at = 0, shake = 0, done = false, ev = {}, c = {}, prompt = "", dim = 1 }, Roll)
	for i, h in o.colors do self.c[i] = rgb(h) end
	self.c[0] = self.c[1]
	self.stop = Roll.length(self.r) - BURST
	self.col = self.c[1]
	return self
end
function Roll:take() local e = self.ev self.ev = {} return e end
function Roll:skip() if self.t < self.stop then self.t = self.stop end end
function Roll:step(dt)
	if self.done then return end
	self.t += dt
	local t, v, near = self.t, self.r, 0
	local left = t
	for i = 1, self.r do
		if left < D[i] then
			local u = left / D[i]
			v = i - 1 + (if u < 0.5 then 0.88 * sm(0, 0.5, u) else 0.88 + 0.12 * ((u - 0.5) * 2) ^ 3) -- runs up, then hardly moves: will it?
			near = sm(0.45, 0.95, u)
			break
		end
		left -= D[i]
		v = i
	end
	if v == self.r and t < self.stop then -- and one more, surely? No.
		local u = (t - (self.stop - TEASE)) / TEASE
		if self.r < 7 then v = self.r + 0.55 * sin(clamp(u, 0, 1) ^ 0.7 * pi) end
		near = 0.7 * (1 - u)
	end
	self.v = v
	self.shake = near
	local at = math.min(self.r, floor(v + 1e-6))
	if at > self.at then for i = self.at + 1, at do table.insert(self.ev, { kind = "climb", r = i }) end self.at = at self.hit = t end
	local k = 1 - exp(-dt * 9)
	self.col = mixc(self.col, self.c[math.max(1, self.at)], k)
	if t >= self.stop and not self.burst then
		self.burst = true
		self.v, self.at = self.r, self.r
		self.col = self.c[self.r]
		table.insert(self.ev, { kind = "burst", r = self.r })
	end
	self.dim = 1 - 0.72 * sm(0, 0.5, t) * (1 - sm(self.stop, self.stop + BURST, t))
	if t >= self.stop + BURST then self.done = true end
end
local HANG = 3.4 -- the moment of the best show at which the wand floats free
function Roll:picture()
	local ref, t = self.o.ref, self.t
	ref.t = HANG
	local p = ref:picture()
	local l, lv, c = {}, self.v, self.col
	local jump = exp(-math.max(0, t - (self.hit or -9)) * 6)
	local up = sm(0, 0.45, t)
	local out = sm(self.stop, self.stop + BURST, t)
	local z = self.shake * (0.012 + 0.008 * lv)
	local W = CF(z * sin(t * 61), z * sin(t * 47 + 1), 0) * p.wand * A(0, 0, t * (1 + lv * 0.9))
	p.wand = W
	local pale = mixc(c, { 1, 1, 1 }, 0.62)
	local mid = (W * CF(0, 0, -1.2)).Position
	local function rod(a, b, r, col, tr)
		local d = b - a
		if d.Magnitude < 0.004 then return end
		table.insert(l, { k = "cyl", cf = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.95 then V3(0, 0, -1) else V3(0, 1, 0)) * A(0, pi / 2, 0), size = V3(d.Magnitude + r, r * 2, r * 2), color = col, neon = true, tr = tr })
	end
	-- the light has the wand's own outline: you see that there is one, not which
	for i = 0, 44 do
		local f = i / 44
		local r = (0.125 - 0.075 * f + 0.022 * exp(-((f - 0.17) / 0.03) ^ 2)) * (1 + 0.05 * lv * 0.3 + 0.35 * jump + 1.6 * out) * (1 + 0.07 * sin(t * 9 - f * 16)) * sm(f * 0.4, f * 0.4 + 0.25, t + 0.12)
		if r > 0.004 then table.insert(l, { k = "ball", cf = W * CF(0, 0, 0.42 - 3.2 * f), size = V3(r, r, r) * 2, color = mixc(c, { 1, 1, 1 }, 0.72), neon = true, tr = out * 0.92 }) end
	end
	-- threads of light race round it, one more with every second rarity, tighter while it hesitates
	for n = 1, 1 + floor(math.max(0, lv - 0.5) / 1.6) do
		local was, dir = nil, if n % 2 == 0 then -1 else 1
		for i = 0, 34 do
			local f = i / 34
			local a = dir * (f * 9.5 + t * (3.2 + 0.7 * lv)) + n * 2.1
			local R = (0.30 + 0.09 * n + 0.10 * sin(f * 7 + t * 2 + n)) * (1 - 0.35 * self.shake) * (1 + 0.8 * jump + 3 * out) * (0.35 + 0.65 * sin(f * pi))
			local q = (W * CF(cos(a) * R, sin(a) * R, 0.35 - 3.1 * f)).Position
			local br = (0.5 + 0.5 * sin(f * 12 - t * 11 + n * 2)) * sm(0, 0.12, f) * (1 - sm(0.88, 1, f)) * up
			if was and br > 0.08 then rod(was, q, 0.005 + 0.010 * br, mixc(c, { 1, 1, 1 }, 0.35 * br), clamp(1.02 - br + out, 0.02, 0.97)) end
			was = q
		end
	end
	-- everything loose in the room is drawn into it, in streaks
	for i = 1, 24 + floor(lv * 8) do
		local f = (t * (0.5 + 0.09 * lv) * (0.7 + 0.6 * hash(i)) + hash(i * 3.1)) % 1
		local function P(q)
			local a, d = i * 2.4 + q * (2.2 + 0.4 * lv), (1 - q) ^ 1.4 * (1.7 + 1.3 * hash(i * 7.7))
			return mid + V3(cos(a) * d, (hash(i * 2.9) - 0.5) * 3.2 * (0.35 + 0.65 * (1 - q)), sin(a) * d * 0.8)
		end
		local w = sm(0, 0.2, f) * math.min(1, (1 - f) * 5) * up * (1 - out)
		if w > 0.1 then rod(P(math.max(0, f - 0.02 - 0.03 * f)), P(f), (0.005 + 0.007 * hash(i * 5.3)) * w, mixc(c, { 1, 1, 1 }, 0.45 * hash(i * 4.1)), 0.05) end
	end
	-- a wave goes out from it at every step
	if jump > 0.04 or out > 0 then
		local q = if out > 0 then out else 1 - jump
		local R, was = 0.3 + 2.4 * q, nil
		for i = 0, 40 do
			local a = i / 40 * 2 * pi
			local e = mid + V3(cos(a) * R, 0.06 * sin(a * 3 + t * 5), sin(a) * R)
			if was then rod(was, e, 0.022 * (1 - q) + 0.003, pale, clamp(q, 0.05, 0.95)) end
			was = e
		end
	end
	p.extra = l
	p.cam = p.cam * CF(0, -0.32, 0.9)
	p.fov = p.fov - 0.9 * lv * (1 - out) - 1.5 * jump -- it draws you in
	p.light = { p = mid + V3(0, 0.2, 0.6), color = c, b = up * (0.8 + 0.6 * lv + 1.6 * jump) + 3 * out * (1 - out) }
	return p
end
function Roll:worn() return {} end
return Roll
