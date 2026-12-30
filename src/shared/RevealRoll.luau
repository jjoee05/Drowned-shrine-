--!nonstrict
-- THE ROLL: what will it be? The wand hangs in the dark and is swallowed by light while the luck meter climbs. Every rarity it passes changes the colour of everything, and before each one it nearly stops. Then it bursts, and RevealShow has the wand. Pure. Owner: reveal chat.
--   local s = Roll.new({ r = 1..7, colors = { hex }, walk?, ref? })     s:step(dt)      s.v = the meter, 0..7      s.at = the rarity it stands at, 0..7      s.shake 0..1      s.done      s:skip()
-- THE FALSE END: for the rare ones (always from legendary up, sometimes before) the meter stops too soon, the light sinks, the candles gutter, it is over. Then it is not.
-- Every step lights one of the six candles. 4: the stones of the bench get up. 6: it cannot hold the light in. 7: there are stars in the room.
--   s.hush 0..1 = how much of a false end it is now      events also "hush", "wake"
--   s:picture() (needs ref, a RevealShow of the best band: where the wand floats and the eye stands)      s:take() → { kind = "climb" | "nearly" | "burst", r }      Roll.length(r) seconds
local solid = require("./RevealShow").solid
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, floor, exp = math.sin, math.cos, math.pi, math.clamp, math.floor, math.exp
local Roll = {}
Roll.__index = Roll
local D = { 0.55, 0.6, 0.75, 1.0, 1.3, 1.6, 2.0 } -- how long the way to each takes
local TEASE, HUSH = 0.75, 1.15
local BURST = { 0.3, 0.32, 0.4, 0.5, 0.75, 0.9, 1.15 }
local BANDS = { 45, 50, 70, 85, 95, 96, 97 }
Roll.GRADE = BANDS -- which of the six ways of RevealShow follows
local function rgb(h) return { tonumber(string.sub(h, 2, 3), 16) / 255, tonumber(string.sub(h, 4, 5), 16) / 255, tonumber(string.sub(h, 6, 7), 16) / 255 } end
local function mixc(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
local function hash(n) local v = sin(n * 127.1 + 311.7) * 43758.5453 return v - floor(v) end
local function plan(r, seed) -- the way up: runs, and where it pretends to be over
	local at = {}
	if r == 7 then at[3], at[6] = true, true elseif r >= 5 then at[if hash(seed) < 0.5 then r - 1 else 3] = true elseif r == 4 and hash(seed + 5) < 0.45 then at[2 + floor(hash(seed) * 2)] = true end
	local l, quick = {}, 1
	for i = 1, r do
		table.insert(l, { "run", i, D[i] * quick })
		if at[i] then table.insert(l, { "hush", i, HUSH }) quick = 0.62 end
	end
	table.insert(l, { "tease", r, TEASE })
	return l
end
function Roll.length(r, seed) local t = BURST[r] for _, q in plan(r, seed or 1) do t += q[3] end return t end
function Roll.new(o)
	local self = setmetatable({ o = o, r = clamp(o.r or 1, 1, 7), t = 0, v = 0, at = 0, shake = 0, done = false, ev = {}, c = {}, prompt = "", dim = 1 }, Roll)
	for i, h in o.colors do self.c[i] = rgb(h) end
	self.c[0] = self.c[1]
	self.plan = plan(self.r, o.seed or 1)
	self.long = BURST[self.r]
	self.stop = Roll.length(self.r, o.seed) - self.long
	self.hush, self.low = 0, 0
	self.col = self.c[1]
	return self
end
function Roll:take() local e = self.ev self.ev = {} return e end
function Roll:skip() if self.t < self.stop then self.t = self.stop end end
function Roll:step(dt)
	if self.done then return end
	self.t += dt
	local t, v, near, low = self.t, self.r, 0, 0
	local left = t
	for n, q in self.plan do
		if left < q[3] or n == #self.plan then
			local i, u = q[2], clamp(left / q[3], 0, 1)
			if q[1] == "run" then
				v = i - 1 + (if u < 0.5 then 0.88 * sm(0, 0.5, u) else 0.88 + 0.12 * ((u - 0.5) * 2) ^ 3) -- runs up, then hardly moves: will it?
				near = sm(0.45, 0.95, u)
			elseif q[1] == "hush" then -- over. A little one, never mind
				v = i + 0.10 * (1 - sm(0, 0.35, u))
				low = sm(0, 0.35, u) * (1 - sm(0.93, 1, u))
				near = 0.9 * sm(0.72, 1, u) -- wait
			else -- and one more, surely? No.
				v = if self.r < 7 then i + 0.55 * sin(u ^ 0.7 * pi) else i
				near = 0.7 * (1 - u)
			end
			if self.step_ ~= n then
				if q[1] == "hush" then table.insert(self.ev, { kind = "hush", r = i }) elseif self.step_ and self.plan[n - 1] and self.plan[n - 1][1] == "hush" then table.insert(self.ev, { kind = "wake", r = i }) self.hit = t end
				self.step_ = n
			end
			break
		end
		left -= q[3]
	end
	if t >= self.stop then v, near, low = self.r, 0, 0 end
	self.hush = low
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
	self.dim = 1 - (0.72 + 0.2 * low) * sm(0, 0.5, t) * (1 - sm(self.stop, self.stop + self.long, t))
	if t >= self.stop + self.long then self.done = true end
end
local HANG = 3.4 -- the moment of the best show at which the wand floats free
function Roll:picture()
	local ref, t = self.o.ref, self.t
	ref.t = HANG
	local p = ref:picture()
	local l, lv, c = {}, self.v, self.col
	local much = if self.o.thin then 0.45 else 1 -- a phone gets fewer of the small things
	local jump = exp(-math.max(0, t - (self.hit or -9)) * 6)
	local calm = self.hush
	local up = sm(0, 0.45, t) * (1 - 0.8 * calm)
	local out = sm(self.stop, self.stop + self.long, t)
	local z = self.shake * (0.012 + 0.008 * lv)
	local W = CF(z * sin(t * 61), z * sin(t * 47 + 1), 0) * p.wand * A(0, 0, t * (1 + lv * 0.9))
	p.wand = W
	local pale = mixc(c, { 1, 1, 1 }, 0.34)
	local mid = (W * CF(0, 0, -1.2)).Position
	local function rod(a, b, r, col, tr)
		local d = b - a
		if d.Magnitude < 0.004 then return end
		table.insert(l, { k = "cyl", cf = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.95 then V3(0, 0, -1) else V3(0, 1, 0)) * A(0, pi / 2, 0), size = V3(d.Magnitude + r, r * 2, r * 2), color = col, neon = true, tr = tr })
	end
	-- the light has the wand's own outline: you see that there is one, not which
	local was, wr = nil, 0
	for i = 0, 26 do
		local f = i / 26
		local r = (0.125 - 0.075 * f + 0.022 * exp(-((f - 0.17) / 0.03) ^ 2)) * (1 + 0.015 * lv + 0.35 * jump) * (1 - 0.95 * sm(0.45, 1, out) + 0.9 * out * (1 - out)) * (1 - 0.22 * calm) * (1 + 0.07 * sin(t * 9 - f * 16)) * sm(f * 0.4, f * 0.4 + 0.25, t + 0.12)
		local e = (W * CF(0, 0, 0.42 - 3.2 * f)).Position
		if was and r > 0.004 then
			table.insert(l, { k = "cyl", cf = CFrame.lookAt((was + e) / 2, e, W.XVector) * A(0, pi / 2, 0), size = V3((e - was).Magnitude * 1.06, r + wr, r + wr), color = mixc(c, { 1, 1, 1 }, 0.5), neon = true })
			if i == 1 or i == 26 then table.insert(l, { k = "ball", cf = CF(if i == 1 then was else e), size = V3(r, r, r) * 2, color = mixc(c, { 1, 1, 1 }, 0.5), neon = true }) end
		end
		was, wr = e, r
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
	for i = 1, floor((24 + lv * 8) * much) do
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
	-- 4: the stones on the bench get up and go round it
	if lv > 3.6 then
		for i = 1, 6 + floor(lv - 3) * 3 do
			local k = sm(3.6, 4.4, lv) * (1 - 0.7 * calm)
			local a, R = i * 2.4 + t * (0.7 + 0.15 * lv), 0.75 + 0.5 * hash(i * 1.9) + 2.2 * out
			table.insert(l, { k = "model", model = if i % 2 == 0 then "reveal_pebble_a" else "reveal_pebble_b", cf = CF(mid.X + cos(a) * R, 0.05 + k * (0.25 + 1.9 * hash(i * 6.1)) + 0.07 * sin(t * 2 + i), mid.Z + sin(a) * R * 0.85) * A(t * hash(i), i, t * 0.6), color = { 0.42, 0.4, 0.37 }, tr = clamp(out * 1.2 - 0.2, 0, 1) })
		end
	end
	-- 6: it cannot hold the light in: slow lightning from it into the room
	if lv > 5.7 and calm < 0.5 and out < 0.5 then
		for n = 1, floor((3 + floor(lv - 5)) * much + 0.5) do
			local beat = floor(t * 3.2 + n * 0.37)
			local age = (t * 3.2 + n * 0.37) % 1
			local h = function(q) return hash(beat * 13.7 + n * 5.1 + q) end
			local a0 = h(1) * 2 * pi
			local was = (W * CF(0, 0, 0.2 - 2.6 * h(2))).Position
			for i = 1, 7 do
				local R = 0.26 * i
				local e = V3(mid.X + cos(a0) * R + (h(i + 5) - 0.5) * 0.3, was.Y + (h(i + 15) - 0.45) * 0.3, mid.Z + sin(a0) * R * 0.7 + (h(i + 25) - 0.5) * 0.2)
				rod(was, e, 0.012 * (1 - i / 9) * (1 - age), pale, clamp(age, 0.05, 0.95))
				was = e
			end
		end
	end
	-- 7: stars
	if lv > 6.5 or self.r == 7 and out > 0 then
		local k = sm(6.5, 7, lv)
		for i = 1, floor(70 * much) do
			local a = i * 2.4 + t * 0.35
			local R = 0.5 + 0.27 * math.sqrt(i) + 0.8 * out
			local z = (0.008 + 0.016 * hash(i * 3.3)) * k * (0.7 + 0.3 * sin(t * 3 + i))
			table.insert(l, { k = "ball", cf = CF(mid + V3(cos(a) * R, 0.45 * (hash(i * 8.8) - 0.5) + 0.25 * sin(a), sin(a) * R * 0.9)), size = V3(z, z, z) * 2, color = ({ { 1, 1, 1 }, { 0.75, 0.85, 1 }, { 1, 0.85, 0.7 } })[i % 3 + 1], neon = true, tr = 0.05 })
		end
	end
	-- the burst: beams, more of them and longer the rarer it is
	if out > 0 and self.r >= 2 then
		local side, high = p.cam.XVector, p.cam.YVector
		local n = floor((6 + self.r * 3) * (0.3 + 0.7 * much))
		for i = 1, n do
			local a = i / n * 2 * pi + 0.35 * hash(i * 2.7) + 0.5 * out
			local dir = side * cos(a) + high * sin(a)
			local len = (0.8 + 0.42 * self.r) * (0.6 + 0.6 * hash(i * 9.3))
local near_, far = 0.15 + len * out * 0.8, 0.15 + len * sm(0, 0.35, out) + len * out * 0.5
			for j = 0, 3 do -- a streak: thick where it comes from, nothing where it ends
				rod(mid + dir * (near_ + (far - near_) * j / 4), mid + dir * (near_ + (far - near_) * (j + 1) / 4), (0.007 + 0.0035 * self.r) * (0.6 + 0.8 * hash(i * 4.9)) * (1 - out) * (1 - 0.26 * j) + 0.0015, if i % 2 == 0 then pale else c, clamp(0.05 + 0.17 * j + out * 0.85, 0, 0.97))
			end
		end
	end
	-- a candle for every step
	local f = {}
	for i = 1, 6 do
		local lit = if self.at >= i then 1 else 0
		local new = if self.at == i then jump else 0
		f[i] = lit * (1.05 + 1.1 * new + (if lv >= 6.9 then 0.8 else 0)) * (1 - 0.72 * calm * (0.7 + 0.3 * sin(t * 23 + i * 2)))
	end
	p.flames = f
	p.extra = solid(l)
	p.cam = p.cam * CF(0, -0.32, 0.9)
	p.fov = p.fov - 0.9 * lv * (1 - out) * (1 - 0.5 * calm) - 1.5 * jump + 5 * out * (1 - out) * self.r / 3 -- it draws you in
	p.light = { p = mid + V3(0, 0.2, 0.6), color = c, b = up * (0.8 + 0.6 * lv + 1.6 * jump) + 3 * out * (1 - out) }
	return p
end
function Roll:worn() return {} end
return Roll
