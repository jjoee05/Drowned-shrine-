--!nonstrict
-- WHAT HAPPENS ROUND A CUSTOMER WHEN A WAND IS TRIED, as a picture over time. Pure. Owner: day. Server: server/DayWonder. Client: client/DayWonder. Test: tools/tests/away_wonder. Pictures: tools/wonder_pose
-- Jamie, 30 Dec: "Handing over a wand is a big moment: they try it, and something happens in the shop that fits that wand." "A rare one stops the room. A bad one goes wrong and makes you laugh."
--   local s = Wonder.new({ kind, r = 1..7, seed, wrong, few })     kind: feather whisker unicorn serpent phoenix cinder tempest pale none     few = a phone: fewer pieces, same shape
--   s.long seconds · s.pieces[i] = { model?, id?, ball?, rod?, size, color, neon?, trans? } made once
--   s:at(t, out) → out[i] = { cf, k (0..), long? } in the customer's own space (feet at 0, front -Z)       s:light(t) → pos, brightness, range       s:dim(t) → 0..1 how far the room holds its breath
--   s:jump(t) → 0..1 kick for the goods on the counter      Wonder.kind(core)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, clamp, floor, sqrt, abs, exp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.floor, math.sqrt, math.abs, math.exp
local Wonder = {}
Wonder.__index = Wonder
Wonder.TIP = V3(0.5, 3.6, -2.2)
Wonder.N = { 16, 28, 46, 66, 90, 115, 140 }
Wonder.LONG = { 2.2, 2.6, 3.4, 4.4, 6, 7.5, 9 }
Wonder.WIDE = { 2.8, 3.6, 4.6, 5.8, 7.2, 8.6, 10 } -- round a point a little behind them: whoever sells looks over a counter, so nothing that matters lies on the ground
Wonder.DIM = { 0, 0, 0.25, 0.45, 0.7, 0.85, 1 }
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
local function back(u) u = clamp(u, 0, 1) - 1 return 1 + 2.7 * u * u * u + 1.7 * u * u end -- a little too far, and home
local function h(n) local x = sin(n * 127.1 + 311.7) * 43758.5453 return x - floor(x) end
function Wonder.kind(core: string?): string
	local c = string.gsub(string.gsub(core or "none", "_given$", ""), "_taken$", "")
	c = string.gsub(c, "^dragon_", "")
	return if Wonder.make[c] then c else "none"
end
local function bit(model, id, size, color, more) local p = { model = model, id = id, size = size, color = color } for k, v in more or {} do p[k] = v end return p end
local function ball(r, color, more) local p = { ball = true, size = r * 2, color = color } for k, v in more or {} do p[k] = v end return p end
local GLOW = { neon = true }
-- what it is made of. Each returns the piece for place i of n
Wonder.make = {
	none = function(s, i) return ball(0.008 + 0.014 * h(i), "#1d1a18") end, -- soot. The smoke itself: Wonder.PUFF
	feather = function(s, i) return bit("reveal_feather", "vane", 0.55 + (if s.r >= 3 then 0.5 else 0.9) * h(i + 3) ^ 2, if h(i) < 0.3 then "#8a6f50" elseif h(i) < 0.7 then "#efe4ce" else "#bfa27a") end,
	unicorn = function(s, i) return ball(0.012 + 0.022 * h(i), if h(i + 1) < 0.6 then "#fff4d8" else "#dfe8ff", GLOW) end, -- the creature itself: Shared/DayBeast. This is what hangs in the air round it
	pale = function(s, i) return ball(0.028 + 0.035 * h(i), "#eef4ff", GLOW) end,
	cinder = function(s, i) return ball(0.008 + 0.024 * h(i) ^ 2, if h(i + 1) < 0.55 then "#ff6a22" else "#ffb84a", GLOW) end,
	tempest = function(s, i) return if i <= s.rods then { rod = true, size = if i <= s.trunk then 0.13 else 0.055, color = if i <= s.trunk then "#f2f5ff" else "#b9c9ff", neon = true } else bit("reveal_flower", "petals", 1.8 + 1.4 * h(i + 7), if h(i) < 0.5 then "#7a4c22" else "#a8702c") end,
	phoenix = function(s, i) return ball(0.01 + 0.026 * h(i) ^ 2, if h(i + 1) < 0.5 then "#ff7a2a" else "#ffc860", GLOW) end,
	serpent = function(s, i) return ball(0.02 + 0.05 * h(i) ^ 2, "#9fd4e4", { glass = true, trans = 0.3 }) end,
	whisker = function(s, i) return bit(if i % 2 == 0 then "reveal_pebble_a" else "reveal_pebble_b", "stone", 0.45 + (if s.r >= 3 then 0.6 else 1.1) * h(i + 2) ^ 2, if h(i) < 0.5 then "#77726a" else "#5b564f") end,
}
local HIDE = CF(0, -60, 0)
local MID = 3 -- studs behind the customer
local function put(o, i, cf, k, long) local q = o[i] if not q then q = {} o[i] = q end q.cf, q.k, q.long = cf, k, long end
-- where each is
local Move = {}
function Move.none(s, t, o) -- a cough, and a smell of socks
	for i = 1, s.n do
		local u = clamp((t - h(i) * 0.25) / s.long, 0, 1)
		local a = h(i + 9) * 2 * pi
		put(o, i, CF(s.tip + V3(cos(a) * u * 1.3, 0.3 + u * (1 + 1.6 * h(i + 4)), sin(a) * u * 1.3)), if u <= 0 then 0 else (0.5 + 1.8 * u) * (1 - u ^ 3))
	end
end
function Move.feather(s, t, o) -- up in a burst, then down round everybody, as slowly as feathers do
	for i = 1, s.n do
		local x = t - h(i) * 0.2 * s.long
		local r = s.wide * sqrt(h(i + 11))
		local top = 6 + 2.6 * h(i + 5)
		local up = sm(0, 0.9, x)
		local a = h(i + 9) * 2 * pi + x * (0.5 + 0.5 * h(i + 6))
		local y = max(0.06, s.tip.Y + (top - s.tip.Y) * up - max(0, x - 0.8) * (0.75 + 0.5 * h(i + 2)) * 4.6 / s.long)
		local p = s.tip:Lerp(V3(cos(a) * r + sin(x * 2.3 + i) * 0.35, 0, MID + sin(a) * r), up)
		put(o, i, CF(p.X, y, p.Z) * A(sin(x * 2.1 + i) * 0.7, a, cos(x * 1.7 + i * 2) * 0.9), sm(0, 0.12, x) * (1 - sm(s.long - 0.7, s.long, t)))
	end
end
function Move.unicorn(s, t, o) -- light like dust in a barn, that has all the time in the world
	local on = sm(0.1, 1, t) * (1 - sm(s.long - 1, s.long - 0.1, t))
	for i = 1, s.n do
		local a, r = h(i + 9) * 6.28 + t * 0.1, s.wide * sqrt(h(i + 11))
		local y = 0.4 + 7 * h(i + 5) + 0.5 * sin(t * 0.7 + i)
		put(o, i, CF(cos(a) * r + 0.3 * sin(t * 0.6 + i * 2), y, MID + sin(a) * r), on * (0.55 + 0.45 * sin(t * (1 + h(i)) + i)))
	end
end
function Move.pale(s, t, o) -- it snows. Only here
	local on = sm(0, 1, t) * (1 - sm(s.long - 1, s.long, t))
	for i = 1, s.n do
		local r, a = s.wide * sqrt(h(i + 11)), h(i + 9) * 2 * pi + t * 0.12
		local y = 8.5 * (1 - (h(i + 5) + t * (0.12 + 0.07 * h(i + 2))) % 1)
		put(o, i, CF(cos(a) * r + 0.3 * sin(t * 1.1 + i), y, MID - 1 + sin(a) * r * 0.8 + 0.3 * cos(t * 0.9 + i * 2)), on * min(1, y * 2))
	end
end
function Move.cinder(s, t, o) -- the air over a forge: sparks go up, turning, and go out
	local on = sm(0.1, 0.8, t) * (1 - sm(s.long - 1, s.long - 0.1, t))
	for i = 1, s.n do
		local every = 1.6 + 1.6 * h(i + 4)
		local x = ((t + h(i) * 9) % every) / every
		local a, r = h(i + 9) * 6.28 + x * 1.2, s.wide * 0.75 * sqrt(h(i + 11))
		put(o, i, CF(cos(a) * r + 0.3 * sin(t * 3 + i), 0.2 + x * (5 + 4 * h(i + 5)), MID + sin(a) * r), on * sm(0, 0.08, x) * (1 - x) * (0.7 + 0.3 * sin(t * 19 + i)))
	end
end
Wonder.PUFF = { n = 16, life = 2.1, from = 0.35, to = 1.7, speed = 1.5, rise = 0.55, drag = 1.6, color = "#8d877f", thick = 0.42 } -- a wand that can do nothing coughs: soft smoke of the engine (client/DayWonder), rolls out and climbs
Wonder.STRIKE = 0.62 -- never more than one in this many seconds: nobody's eyes are hurt by a wand
function Move.tempest(s, t, o) -- a storm of one's own: leaves go round, and it finds the wand
	local on = sm(0, 0.6, t) * (1 - sm(s.long - 0.7, s.long, t))
	local k = floor((t - 0.45) / Wonder.STRIKE)
	local since = t - 0.45 - k * Wonder.STRIKE
	local hit = k >= 0 and k < s.strikes and since < 0.3
	local q0 = k * 7 + s.seed
	local from = V3((h(q0) - 0.5) * 6, 12, 2 + h(q0 + 5) * 5)
	local function along(u) -- the crooked way down
		local j = floor(u * s.trunk + 0.001)
		local f = u * s.trunk - j
		local function knee(m) return from:Lerp(s.tip, m / s.trunk) + (if m <= 0 or m >= s.trunk then V3(0, 0, 0) else V3(h(m + q0 * 3) - 0.5, 0.5 * (h(m + q0 * 7) - 0.5), h(m + q0 * 5) - 0.5) * (1.5 - 0.6 * m / s.trunk)) end
		return knee(j):Lerp(knee(j + 1), f)
	end
	for i = 1, s.rods do
		if not hit then put(o, i, HIDE, 0) continue end
		local a, b
		if i <= s.trunk then a, b = along((i - 1) / s.trunk), along(i / s.trunk) else -- four forks of three
			local fork, m = (i - s.trunk - 1) // 3, (i - s.trunk - 1) % 3
			local root = along((fork + 1.4) / 6)
			local dir = V3((h(fork + q0 * 11) - 0.5) * 3, -0.9, (h(fork + q0 * 13) - 0.3) * 2)
			local function bend(x) return root + dir * x * 0.8 + V3(h(x + fork + q0) - 0.5, 0, h(x + fork * 3 + q0) - 0.5) * (if x == 0 then 0 else 0.7) end
			a, b = bend(m), bend(m + 1)
		end
		put(o, i, CFrame.lookAt((a + b) / 2, b, V3(1, 0, 0)), 1 - (since / 0.32) ^ 2, (b - a).Magnitude + 0.06)
	end
	for i = s.rods + 1, s.n do
		local a = h(i + 9) * 2 * pi + t * (2.4 - 1.1 * h(i + 1))
		local r = 1.2 + s.wide * 0.7 * h(i + 11)
		put(o, i, CF(cos(a) * r, 2 + 5 * h(i + 5) * sm(0, 1.4, t) + 0.4 * sin(t * 3 + i), 1.5 + sin(a) * r) * A(t * 5 + i, a, t * 4), on)
	end
end
function Move.phoenix(s, t, o) -- embers run down off its wings
	for i = 1, s.n do
		local every = 1.3 + 1.1 * h(i + 4)
		local x = (t + h(i) * every) % every
		if t - x < 0.1 or t > s.long - 0.9 + x * 0.5 then put(o, i, HIDE, 0) else
			local side = h(i + 1) * 2 - 1
			put(o, i, CF(side * 4 + 0.35 * sin(x * 3 + i), max(0.04, 6.6 + 1.2 * abs(side) - 0.5 * x - 0.9 * x * x * (0.5 + h(i + 2))), 1.6 + 2.6 * (h(i + 3) - 0.5) + 0.3 * cos(x * 2.3 + i)), 1 - x / every)
		end
	end
end
function Move.serpent(s, t, o) -- the river runs off it
	for i = 1, s.n do
		local every = 0.8 + 0.7 * h(i + 4)
		local x = (t + h(i) * every) % every
		local a = h(i + 9) * 6.28
		local r = 2 + 0.9 * h(i + 11)
		put(o, i, CF(cos(a) * r, max(0.03, 1.5 + 3.5 * h(i + 5) - 7 * x * x), 0.4 + sin(a) * r), if t - x < 0.2 then 0 else sm(0, 0.1, x) * (1 - sm(s.long - 0.9, s.long - 0.3, t)))
	end
end
function Move.whisker(s, t, o) -- the stones of the road get up, hang there as if they had forgotten something, and remember it all at once
	local drop = s.long - 0.95
	for i = 1, s.n do
		local a = h(i + 9) * 2 * pi + 0.35 * min(t, drop)
		local r = 1.3 + s.wide * 0.75 * sqrt(h(i + 11))
		local x = t - 0.35 * h(i + 1)
		local y = 0.08 + (3.2 + 3.8 * h(i + 5)) * sm(0.1, 1.1 + 0.4 * h(i), x) + 0.12 * sin(t * 2.2 + i)
		if t > drop then y -= 22 * (t - drop) ^ 2 end
		put(o, i, CF(cos(a) * r, max(0.08, y), 1.4 + sin(a) * r) * A(min(t, drop) * (h(i) - 0.5) * 2.4 + i, i, min(t, drop) * (h(i + 2) - 0.5) * 2), sm(0, 0.15, t) * (1 - sm(s.long - 0.25, s.long, t)))
	end
end
-- it did NOT like them. Everything it has goes everywhere at once
function Move.wrong(s, t, o)
	for i = 1, s.n do
		local a, e = h(i + 9) * 2 * pi, 0.2 + 1.1 * h(i + 5)
		local v = 5 + 6 * h(i + 2)
		local p = s.tip + V3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * v * (1 - exp(-1.9 * t)) / 1.9 - V3(0, 3.2 * t * t, 0)
		put(o, i, CF(p.X, max(0.06, p.Y), p.Z) * A(t * 9 + i, i, t * 7), sm(0, 0.06, t) * (1 - sm(s.long * 0.7, s.long, t)), if s.pieces[i].rod then 0.7 else nil)
	end
end
local BIG = { phoenix = true, serpent = true, unicorn = true, cinder = true, tempest = true, pale = true } -- somebody comes, and wants to be looked at
function Wonder.new(p: any): any
	local r = clamp(p.r or 1, 1, 7)
	local kind = if Wonder.make[p.kind] then p.kind else "none"
	local s = setmetatable({ kind = kind, r = r, seed = p.seed or 1, wrong = p.wrong == true, tip = Wonder.TIP, wide = Wonder.WIDE[r] } :: any, Wonder)
	s.n = floor(Wonder.N[r] * (if p.few then 0.6 else 1))
	s.trunk, s.rods, s.strikes, s.beats = 12, 24, min(9, 1 + r), min(6, 1 + floor(r * 0.8))
	if kind == "tempest" then s.n += 24 elseif kind == "none" then s.n = min(s.n, 16) elseif kind == "pale" then s.n = floor(s.n * 1.5) end
	if kind == "feather" and r >= 3 and not s.wrong then s.n = 9 end -- somebody comes, and the feathers are only what falls off her (old PM: a cloud of flecks hid her)
	s.long = if s.wrong then 1.8 elseif kind == "none" then min(3, Wonder.LONG[r]) else max(Wonder.LONG[r], if BIG[kind] then 4 elseif r >= 3 and (kind == "feather" or kind == "whisker") then 5 else 0)
	s.pieces = {}
	for i = 1, s.n do s.pieces[i] = Wonder.make[kind](s, i) end
	s.move = if s.wrong then Move.wrong else Move[kind]
	s.own = s.n
	s.motes, s.ring = if p.few then 14 else 26, if kind == "none" or s.wrong then 0 elseif p.few then 45 else 90
	for i = 1, s.motes do table.insert(s.pieces, ball(0.018 + 0.02 * h(i), p.color or "#ffe6b0", GLOW)) end
	for z = 1, s.ring do table.insert(s.pieces, { rod = true, size = 0.005 + 0.011 * h(z + 60) ^ 2, color = if h(z + 40) < 0.5 then "#fff3d6" else p.color or "#ffe6b0", neon = true }) end
	s.n += s.motes + s.ring
	return s
end
-- before the snap (t < 0): light comes out of the air and the puddles, round and in, to the tip of the wand, faster and faster. self.tipNow = where that is
function Wonder.at(self: any, t: number, out: any): any
	local n = self.n
	self.n = self.own
	if t >= 0 then
		self.move(self, t, out)
	else for i = 1, self.own do put(out, i, HIDE, 0) end end
	self.n = n
	local wind, tip = self.wind or 1, self.tipNow or self.tip
	for i = 1, self.motes do
		local born = -wind - 0.2 + h(i + 21) * wind * 0.75
		local u = (t - born) / (0.55 + 0.5 * h(i + 22))
		if u <= 0 or u >= 1 or t > 0.02 then put(out, self.own + i, HIDE, 0) else
			local r = (1 - u * u) * (1.4 + 2.2 * h(i + 23))
			local a = h(i + 24) * 6.28 + 5 * u * u
			put(out, self.own + i, CF(tip + V3(cos(a) * r, (h(i + 25) - 0.6) * 2.4 * (1 - u * u), sin(a) * r)), sm(0, 0.3, u) * (1.3 - 0.5 * u))
		end
	end
	for i = 1, self.ring do -- the snap: light flies off the tip the way sparks fly off a wheel, forwards and wide, and bends to the ground
		local j = self.own + self.motes + i
		local life = 0.25 + 0.75 * h(i + 31) ^ 2
		local t = t - 0.16 * h(i + 35) ^ 1.5
		local u = t / life
		if u <= 0 or u >= 1 then put(out, j, HIDE, 0) else
			local a, e = h(i + 32) * 6.28, h(i + 33) ^ 0.6 * 1.35
			local d = V3(sin(e) * cos(a), sin(e) * sin(a) + 0.25, -cos(e))
			local v = (6 + 9 * h(i + 34)) * (0.7 + 0.06 * self.r)
			local function p(x) return self.tip + d * v * (1 - exp(-3.2 * x)) / 3.2 - V3(0, 3.5 * x * x, 0) end
			local x, y = p(max(0, t - 0.012 - 0.03 * (1 - u) * h(i + 36))), p(t)
			local q = y - x
			if q.Magnitude < 0.01 or y.Y < 0.05 then put(out, j, HIDE, 0) else put(out, j, CFrame.lookAt((x + y) / 2, y, if abs(q.Unit.Y) > 0.95 then V3(1, 0, 0) else V3(0, 1, 0)), (1 - u) ^ 0.7, q.Magnitude) end
		end
	end
	return out
end
function Wonder.dim(self: any, t: number): number
	local w = -(self.wind or 1) - 0.4
	if t < 0 then return (0.25 + 0.75 * Wonder.DIM[self.r]) * sm(w, -0.4, t) end -- the room holds its breath with him
	if self.wrong then return 0.25 * (1 - sm(0, 0.3, t)) end
	return max(Wonder.DIM[self.r], 0.25 * (1 - sm(0, 0.5, t))) * (1 - sm(self.long - 1, self.long, t))
end
function Wonder.light(self: any, t: number): (Vector3, number, number)
	if t < 0 then return (self.tipNow or self.tip), 1.5 * sm(-(self.wind or 1), -0.05, t) ^ 2, 7 end -- it gathers
	local on = sm(0, 0.12, t) * (1 - sm(self.long - 0.9, self.long, t)) * (1 + 0.9 * exp(-t * 5))
	local b = 1.7 + 0.55 * self.r
	if self.kind == "none" then b = 0 elseif self.kind == "cinder" then b *= 1 + 0.18 * sin(t * 13) + 0.1 * sin(t * 31) elseif self.kind == "tempest" and not self.wrong then
		local k = floor((t - 0.45) / Wonder.STRIKE)
		local since = t - 0.45 - k * Wonder.STRIKE
		b *= if k >= 0 and k < self.strikes then 0.3 + 2.4 * exp(-since * 7) * min(1, since * 25) else 0.3
	end
	local p = self.tip + V3(0, 1.2, 0.8)
	return p, b * on, 8 + self.wide * 1.6
end
function Wonder.jump(self: any, t: number): number
	if t < 0 then return 0 end
	if self.wrong then return if t < 0.12 then 1 else 0 end
	if self.kind == "whisker" then
		local x = t - (self.long - 0.95) - 0.45
		return if x > 0 and x < 0.1 then 0.5 + 0.08 * self.r elseif t < 0.1 then 0.12 else 0
	end
	return if t < 0.1 then 0.05 + 0.05 * self.r else 0
end
return Wonder
