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
	none = function(s, i) return ball(0.16 + 0.14 * h(i), "#4a4642", { trans = 0.35 }) end,
	feather = function(s, i) return bit("reveal_feather", "vane", 1.9 + 1.9 * h(i + 3) ^ 2, if h(i) < 0.3 then "#8a6f50" elseif h(i) < 0.7 then "#efe4ce" else "#bfa27a") end,
	unicorn = function(s, i) return if i % 7 == 0 then ball(0.03 + 0.03 * h(i), "#fff2c4", GLOW) else bit("reveal_flower", "petals", if i % 3 == 0 then 2.6 else 3 + 3 * h(i + 7), if i % 3 == 0 then "#4f7a3a" elseif h(i) < 0.55 then "#fdfaff" elseif h(i) < 0.8 then "#e3ccff" else "#ffd9e4") end,
	pale = function(s, i) return ball(0.028 + 0.035 * h(i), "#eef4ff", GLOW) end,
	cinder = function(s, i) return if i % 3 == 0 then ball(0.02 + 0.03 * h(i), if h(i + 1) < 0.5 then "#ff7a2a" else "#ffc04a", GLOW) else bit("candle", "flame", 1.7 + 1.9 * h(i + 5), if h(i) < 0.5 then "#ff8a2e" else "#ffbe55", GLOW) end,
	tempest = function(s, i) return if i <= s.rods then { rod = true, size = if i <= s.trunk then 0.13 else 0.055, color = if i <= s.trunk then "#f2f5ff" else "#b9c9ff", neon = true } else bit("reveal_flower", "petals", 1.8 + 1.4 * h(i + 7), if h(i) < 0.5 then "#7a4c22" else "#a8702c") end,
	phoenix = function(s, i) return if i <= s.bird then bit("reveal_feather", "vane", if i > s.bird - 5 then 3.4 else 2.3, if i % 4 == 0 then "#ffd36a" elseif i % 4 == 2 then "#ff9a34" else "#f4571c", { neon = i % 2 == 0 }) else ball(0.03 + 0.04 * h(i), if h(i + 2) < 0.5 then "#ff8430" else "#ffd070", GLOW) end,
	serpent = function(s, i)
		if i > s.n - 2 then return ball(0.05, "#eafcff", GLOW) end
		local u = (i - 1) / (s.n - 3)
		return ball(if i <= 3 then 0.25 - 0.02 * i elseif i <= 7 then 0.16 else 0.07 + 0.15 * sin(pi * min(1, 0.32 + 0.68 * u)) ^ 0.8, "#4d9fb8", { glass = true, trans = 0.22 })
	end,
	whisker = function(s, i) return bit(if i % 2 == 0 then "reveal_pebble_a" else "reveal_pebble_b", "stone", 2 + 3.4 * h(i + 2) ^ 2, if h(i) < 0.5 then "#77726a" else "#5b564f") end,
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
function Move.unicorn(s, t, o) -- an arch of flowers grows over them, from both feet at once, and meets above the hat; more arches behind it for a rarer wand
	for i = 1, s.n do
		local arch = (i - 1) % s.arches
		local u = ((i - 1) // s.arches + 0.5) / (s.n / s.arches)
		local side = if i % 2 == 0 then 1 else -1
		local e = side * (1 - u) -- -1 .. 1, both ends first
		local w, top = 2.3 + 0.75 * arch, 7.1 + 0.5 * arch
		local ang = e * pi * 0.5
		local wob = 0.32
		local p = V3(sin(ang) * w + (h(i + 3) - 0.5) * wob, top * cos(ang) ^ 0.72 + (h(i + 4) - 0.5) * wob, 0.6 + arch * 1.7 + (h(i + 5) - 0.5) * wob * 1.6)
		local born = 0.03 + arch * 0.22 + u * min(1.5, s.long * 0.34)
		local gone = 1 - sm(s.long - 0.9 + 0.5 * h(i), s.long - 0.3 + 0.3 * h(i), t)
		local x = t - born
		if i % 7 == 0 then
			put(o, i, CF(p + V3(sin(x * 1.5 + i) * 0.3, 0.5 * max(0, x), 0)), sm(0, 0.4, x) * gone)
		else
			local out = V3(sin(ang) * 0.6, cos(ang) * 0.35, -1) -- they all look at whoever made the wand
			put(o, i, CFrame.lookAt(p, p + out) * A(-pi / 2 + 0.5 * (h(i + 6) - 0.5) + 0.04 * sin(t * 1.7 + i), h(i + 8) * 6.28, 0.5 * (h(i + 2) - 0.5)), if x < 0 then 0 else back(x / 0.5) * gone)
		end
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
function Move.cinder(s, t, o) -- small fires come off the wand one after another, and hang round them in a turning stair
	local out = sm(0.1, 0.3 + s.long * 0.25, t)
	for i = 1, s.n do
		local u = i / s.n
		if i % 3 ~= 0 then
			local lick = 0.8 + 0.25 * sin(t * 11 + i * 2.1) + 0.15 * sin(t * 23 + i)
			local a = u * 2 * pi * (1.5 + 0.35 * s.r) + t * 0.55
			local r = 1.5 + (s.wide * 0.55 - 0.7) * (0.35 + 0.65 * u)
			local p = s.tip:Lerp(V3(cos(a) * r, 2.6 + 4.6 * u + 0.15 * sin(t * 2 + i), 1.2 + sin(a) * r), sm(u * 0.5, u * 0.5 + 0.8, t))
			put(o, i, CF(p) * A(0, i, 0.12 * sin(t * 7 + i)), sm(u * 0.5, u * 0.5 + 0.3, t) * (1 - sm(s.long * (0.66 + 0.2 * h(i + 2)), s.long * (0.76 + 0.22 * h(i + 2)), t)), lick)
		else
			local x = (t * (0.35 + 0.2 * h(i)) + h(i + 3)) % 1
			local a = u * 40
			local r = (0.6 + s.wide * 0.6 * out) * (0.6 + 0.5 * h(i + 6))
			put(o, i, CF(cos(a + x * 1.6) * r, 1.5 + x * (4 + 3 * h(i + 4)), 1.2 + sin(a + x * 1.6) * r), sm(0.3, 0.9, t) * (1 - x) * (1 - sm(s.long - 0.8, s.long, t)))
		end
	end
end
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
function Move.phoenix(s, t, o) -- it gets up off the wand, opens its wings over them for everybody to see, and is away over the trees
	local go = s.long - 1.5
	local function where(x)
		local up = sm(0.04, 0.85, x)
		local away = clamp((x - go) / 1.4, 0, 1)
		local p = s.tip:Lerp(V3(0.3 * sin(x * 1.3), 5.9 + 0.22 * sin(x * 2.1), 0.9), up)
		return p + V3(5 * away * away, 1.2 * sin(away * pi * 0.6) + 5 * away * away, 15 * away * away), away
	end
	local at, away = where(t)
	local size = (0.72 + 0.11 * s.r) * sm(0.04, 0.75, t) * (1 - 0.6 * away) * (1 - sm(0.85, 1, away))
	-- upright, breast to the seller; then it lies down on the air and goes
	local body = CF(at) * A(0.12 * sin(t * 1.9), 0.18 * sin(t * 1.1) - 0.3 * away, 0.05 * sin(t * 1.6)) * A(pi / 2 - 0.25 - 1.1 * sm(0, 0.5, away), 0, 0)
	local open = sm(0.35, 1.05, t)
	local flap = sin(t * (4.6 + 3 * away))
	local w = floor((s.bird - 7) / 2) -- plumes in one wing
	for i = 1, s.bird do
		local cf
		if i <= 2 * w then -- two rows in each wing: long ones behind, short ones over their roots
			local side, m = if i <= w then -1 else 1, (i - 1) % w
			local long = m % 3 ~= 2
			local j = (m + 1) / w
			local lift = 0.4 * flap * j -- the tips come forward and go back
			local x = (0.18 + 1.95 * j) * (0.25 + 0.75 * open)
			local arch = 0.8 * sin(j * pi * 0.75) + 0.24 * flap * j
			local lie = CF(side * x, lift + (if long then 0 else 0.07), -0.5 - arch) * A(0, side * (0.1 + 1.25 * j * j) * open, side * 0.2 * flap)
			cf = lie * CF(0, 0, if long then 0.62 + 0.3 * j else 0.2)
		else -- a head, a breast, a tail like a comet's
			local j = i - 2 * w
			cf = if j == 1 then CF(0, 0.05, -1.35) * A(0, pi, 0) elseif j == 2 then CF(0, 0.12, -0.3) else CF((j - 5) * 0.2, 0.02, 1.25) * A(0.1 * sin(t * 4 - j), (j - 5) * 0.24 + 0.08 * sin(t * 2.3 + j), 0)
		end
		put(o, i, body * CF(cf.Position * size) * (cf - cf.Position), size)
	end
	for i = s.bird + 1, s.n do -- sparks run down off it
		local born = 0.3 + h(i) * (s.long - 1)
		local x = t - born
		if x < 0 then put(o, i, HIDE, 0) else
			local p = where(born)
			put(o, i, CF(p.X + 3.4 * (h(i + 1) - 0.5) + 0.25 * sin(x * 3 + i), max(0.05, p.Y - 0.3 - 0.8 * x - 0.6 * x * x * h(i + 2)), p.Z + 1.2 * (h(i + 3) - 0.5)), max(0, 1 - x / (1.4 + h(i + 4))))
		end
	end
end
function Move.serpent(s, t, o) -- the wet of the road gets up on end, goes round them, and has a look at whoever made the wand
	local gone = 1 - sm(s.long - 0.6, s.long - 0.1, t)
	local far = 33 * sm(-0.2, s.long * 0.62, t) - 3 -- how far its nose has come: fast at first, then it stops to look
	local function way(u) -- up in a coil, over the hat, and down again to eye height in front
		local a = u * 0.46 + 2.2
		local over = sm(23, 30, u)
		local r = 2.7 - 0.6 * sm(0, 20, u)
		local p = V3(cos(a) * r, 0.1 + 6.6 * sm(-2, 17, u) + 0.22 * sin(u * 0.9 + t * 2), 1 + sin(a) * r)
		return p:Lerp(V3(1.7 + 0.35 * sin(t * 1.3), 5.1 + 0.3 * sin(t * 1.9), -1.9 + 0.25 * sin(t * 1.1)), over)
	end
	local head, neck = way(far), way(far - 1.2)
	local m = s.n - 2
	for i = 1, m do
		local u = far - (i - 1) * 0.2
		if u <= -3 then put(o, i, HIDE, 0) continue end
		local p = way(u)
		put(o, i, CF(p.X, max(-0.05, p.Y - (1 - gone) * p.Y * (0.7 + 0.3 * h(i))), p.Z), sm(-3, 0, u) * (if t > s.long - 0.6 then max(0.35, gone) * (1 - sm(s.long - 0.12, s.long, t)) else 1))
	end
	local d = head - neck
	local look = CFrame.lookAt(head, head + (if d.Magnitude > 1e-3 then d else V3(0, 0, -1)):Lerp(V3(-0.5, 0.1, -3), sm(20, 29, far)))
	for e = 1, 2 do put(o, m + e, look * CF((e * 2 - 3) * 0.17, 0.13, -0.2), (if gone < 1 then 0 else 1) * sm(0, 2, far)) end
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
function Wonder.new(p: any): any
	local r = clamp(p.r or 1, 1, 7)
	local kind = if Wonder.make[p.kind] then p.kind else "none"
	local s = setmetatable({ kind = kind, r = r, seed = p.seed or 1, wrong = p.wrong == true, tip = Wonder.TIP, wide = Wonder.WIDE[r] } :: any, Wonder)
	s.n = floor(Wonder.N[r] * (if p.few then 0.6 else 1))
	s.trunk, s.rods, s.strikes, s.beats, s.bird, s.arches = 12, 24, min(9, 1 + r), min(6, 1 + floor(r * 0.8)), if r >= 5 then 63 elseif r >= 3 then 47 else 35, if r >= 6 then 3 elseif r >= 4 then 2 else 1
	if kind == "serpent" then s.n = floor(s.n * 1.2) + 14 elseif kind == "phoenix" then s.n = s.n + s.bird elseif kind == "tempest" then s.n += 24 elseif kind == "none" then s.n = min(s.n, 16) elseif kind == "pale" then s.n = floor(s.n * 1.8) end
	s.long = if s.wrong then 1.8 elseif kind == "none" then min(3, Wonder.LONG[r]) else max(Wonder.LONG[r], if kind == "phoenix" or kind == "serpent" then 3.4 else 0)
	s.pieces = {}
	for i = 1, s.n do s.pieces[i] = Wonder.make[kind](s, i) end
	s.move = if s.wrong then Move.wrong else Move[kind]
	s.own = s.n
	s.motes, s.ring = if p.few then 14 else 26, if kind == "none" or s.wrong then 0 else 40
	for i = 1, s.motes do table.insert(s.pieces, ball(0.018 + 0.02 * h(i), p.color or "#ffe6b0", GLOW)) end
	for z = 1, s.ring do table.insert(s.pieces, { rod = true, size = 0.012 + 0.018 * h(z + 60), color = if h(z + 40) < 0.5 then "#fff3d6" else p.color or "#ffe6b0", neon = true }) end
	s.n += s.motes + s.ring
	return s
end
-- before the snap (t < 0): light comes out of the air and the puddles, round and in, to the tip of the wand, faster and faster. self.tipNow = where that is
function Wonder.at(self: any, t: number, out: any): any
	local n = self.n
	self.n = self.own
	if t >= 0 then
		self.move(self, t, out)
		if self.turn and self.turn ~= 0 and not self.wrong and (self.kind == "unicorn" or self.kind == "phoenix") then -- these have a face, and it looks into the camera
			local c = CF(0, 0, 0.5) * A(0, -self.turn, 0) * CF(0, 0, -0.5)
			local far = if self.kind == "phoenix" then sm(0.3, 1.2, t) else 1
			for i = 1, (if self.kind == "phoenix" then self.bird else self.own) do out[i].cf = out[i].cf:Lerp(c * out[i].cf, far) end
		end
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
		local life = 0.35 + 0.55 * h(i + 31)
		local u = t / life
		if u <= 0 or u >= 1 then put(out, j, HIDE, 0) else
			local a, e = h(i + 32) * 6.28, h(i + 33) ^ 0.6 * 1.35
			local d = V3(sin(e) * cos(a), sin(e) * sin(a) + 0.25, -cos(e))
			local v = (6 + 9 * h(i + 34)) * (0.8 + 0.08 * self.r)
			local function p(x) return self.tip + d * v * (1 - exp(-3.2 * x)) / 3.2 - V3(0, 3.5 * x * x, 0) end
			local x, y = p(max(0, t - 0.035 - 0.05 * (1 - u))), p(t)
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
	if self.kind == "phoenix" and not self.wrong and self.now and self.now[1] then p = self.now[self.bird - 5].cf.Position end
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
