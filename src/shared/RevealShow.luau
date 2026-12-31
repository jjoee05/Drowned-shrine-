--!nonstrict
-- THE REVEAL, as a picture over time: the finished wand in your own hand, and then what it is. Pure (no Roblox globals). Owner: choosing and reveal chat.
-- It wears the coat of a hand game, so client/CraftStage shows it with the real hands, the real wand and the real room:  CraftStage.play("flick", "reveal", show)
--   local s = Show.new({ walk, grade, family (WandPower id), color, color2, glyph, seed, wild, pace, worn = {games whose cord or collar is on the wand} })
--   s:step(dt, turnX, turnY)      turn = the stick or the finger once it is over: the wand turns in your fingers
--   s:picture()                   what CraftPlay.show wants        s:take() → events { kind, p?, n?, band }        s:skip() straight to the end        s.rested = the label may come
--   s.dim                         how much of the room's lamp is left, 0..1
--   Show.band(grade) → 1 dud, 2 poor, 3 decent, 4 fine, 5 superb, 6 masterpiece     Show.LONG[band] seconds until the label
-- THE SIX: 1 coughs, droops and puts the candles out. 2 tries, sags. 3 lights quietly, and is glad to be here. 4 a gleam runs up it and its heart's own magic stirs. 5 the light winds round it, its rune is written on the air.
-- 6 the room goes dark and still; the wand leaves your hand; everything its heart was, for a moment, is there with you. Then it comes back.
-- The heart (ten families), the wood's colour, the rune and a seed (side, turn, pace, small things) make each one its own. Nothing here is a flash: brightness always takes at least a fifth of a second.
local Walk = require("./CraftWalk")
local U = Walk.util
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, rad, clamp, max, min, abs, floor, exp = math.sin, math.cos, math.pi, math.rad, math.clamp, math.max, math.min, math.abs, math.floor, math.exp
local X3 = Walk.X[4]
local WHITE = { 1, 1, 1 }
local TIP = V3(0, 0, -2.78)
local Show = {}
Show.__index = Show
Show.LONG = { 3.3, 3.0, 3.2, 3.9, 5.4, 8.4 }
function Show.band(g) return if g < 20 then 1 elseif g < 40 then 2 elseif g < 60 then 3 elseif g < 78 then 4 elseif g < 92 then 5 else 6 end

local function rgb(h) return { tonumber(string.sub(h, 2, 3), 16) / 255, tonumber(string.sub(h, 4, 5), 16) / 255, tonumber(string.sub(h, 6, 7), 16) / 255 } end
local function mixc(a, b, k) k = clamp(k, 0, 1) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
local function sm(a, b, t) local u = clamp((t - a) / (b - a), 0, 1) return u * u * (3 - 2 * u) end
local function hill(a, b, c, d, t) return sm(a, b, t) * (1 - sm(c, d, t)) end
local function fr(x) return x - floor(x) end
local function hash(n) return fr(sin(n * 127.1 + 311.7) * 43758.5453) end
local function ball(l, p, r, c, o)
	if r < 0.002 then return end
	local q = { k = "ball", cf = CF(p), size = V3(r, r, r) * 2, color = c }
	if o then for k, v in o do q[k] = v end end
	table.insert(l, q)
end
local function rod(l, a, b, r, c, o)
	local d = b - a
	if d.Magnitude < 1e-3 or r < 0.001 then return end
	local q = { k = "cyl", cf = CFrame.lookAt((a + b) / 2, b, if abs(d.Unit.Y) > 0.95 then V3(0, 0, -1) else V3(0, 1, 0)) * A(0, pi / 2, 0), size = V3(d.Magnitude + r, r * 2, r * 2), color = c }
	if o then for k, v in o do q[k] = v end end
	table.insert(l, q)
end
local function model(l, name, cf, c, o)
	local q = { k = "model", model = name, cf = cf, color = c }
	if o then for k, v in o do q[k] = v end end
	table.insert(l, q)
end
-- Roblox draws see-through neon as flat frosted plastic, without its glow. So light never fades by turning see-through: it gets thinner, and goes. Big faint shells go altogether (the engine has its own bloom)
function Show.solid(l)
	local n = 0
	for i = 1, #l do
		local q = l[i]
		l[i] = nil
		local tr = q.tr or 0
		if q.neon and tr > 0 and q.size then
			if tr > 0.8 then continue end
			local k = (1 - tr) ^ 0.7
			q.size = if q.k == "cyl" then V3(q.size.X, q.size.Y * k, q.size.Z * k) else q.size * k
			q.tr = 0
		end
		n += 1
		l[n] = q
	end
	return l
end
local function glow(l, p, r, c, k) -- a small light with its halo
	if k < 0.03 then return end
	ball(l, p, r * (0.6 + 0.4 * k), mixc(c, WHITE, 0.45), { neon = true, tr = clamp(1 - k * 1.4, 0, 0.9) })
	ball(l, p, r * 1.5, c, { neon = true, tr = 1 - 0.16 * k })
end

-- ═════════ what the heart does when it wakes. q = { l, u seconds since it woke, k 0..1 how much of it is there, W the wand, mid, c, c2, big 0..1, h(n) } ═════════
local HEART = {}
function HEART.plain(q) -- a stick, but a willing one: shavings get up and walk round it
	for i = 1, 6 + floor(8 * q.big) do
		local a = i * 2.4 + q.u * (0.7 + 0.4 * q.h(i))
		local r = 0.7 + 0.7 * q.h(i + 9)
		local p = q.mid + V3(cos(a) * r, -0.5 + 1.1 * q.h(i + 3) * q.k + 0.1 * sin(q.u * 2 + i), sin(a) * r * 0.7)
		table.insert(q.l, { k = "block", cf = CF(p) * A(a * 2, i, q.u * 1.7 + i), size = V3(0.12, 0.008, 0.045) * q.k, color = { 0.72, 0.55, 0.36 } })
	end
end
function HEART.owl(q) -- feathers come down that were not up there
	for i = 1, 5 + floor(11 * q.big) do
		local f = fr(q.u * (0.10 + 0.05 * q.h(i + 1)) + q.h(i))
		local sw = q.u * 1.9 + i * 2
		local p = V3(X3 + (q.h(i + 5) - 0.5) * 4.4 + 0.30 * sin(sw), 3.3 - 3.2 * f, 1.0 - 2.4 * q.h(i + 7))
		model(q.l, "reveal_feather", CF(p) * A(0, i * 1.3 + q.u * 0.3, 0) * A(0.25 + 0.5 * cos(sw), 0, 0.7 * cos(sw)) * CF(0, 0, 0.3), mixc({ 0.80, 0.70, 0.55 }, { 0.93, 0.90, 0.84 }, q.h(i + 3)), { tr = 1 - q.k * hill(0, 0.10, 0.88, 1, f) })
	end
end
function HEART.troll(q) -- the stones of the road want to know who called
	for i = 1, 9 + floor(15 * q.big) do
		local a = i * 2.4
		local r = 0.5 + 0.30 * math.sqrt(i)
		local rise = q.k * (0.10 + (0.35 + 1.5 * q.big * q.h(i + 1)) * (0.5 + 0.5 * sin(q.u * 1.1 + i)))
		local hop = abs(sin(q.u * 5.1 + q.h(i + 4) * 6)) * 0.16 * (1 - sm(0.5, 1.6, q.u)) * q.k -- first they jump where they lie, then they come up
		local out = sm(0, 0.35, q.u - 0.04 * i)
		if out > 0.05 then
			model(q.l, if i % 2 == 0 then "reveal_pebble_a" else "reveal_pebble_b", CF(X3 + cos(a + q.u * 0.16) * r * 1.2, 0.05 * out + hop + rise * sm(0.8, 2.4, q.u) - 0.15 * (1 - q.k), 0.2 + sin(a + q.u * 0.16) * r * 0.75) * A(q.u * (q.h(i) - 0.3), i, q.u * q.h(i + 2) * 0.8), mixc({ 0.40, 0.38, 0.34 }, { 0.36, 0.38, 0.25 }, q.h(i + 8)), { tr = 1 - out })
		end
	end
end
function HEART.moon(q) -- small white flowers open wherever its light falls
	for i = 1, 14 + floor(20 * q.big) do
		local a, r = i * 2.4, 0.24 + 0.33 * math.sqrt(i)
		local o = sm(i * 0.05, i * 0.05 + 0.7, q.u) * q.k
		if o > 0.02 then
			local p = V3(X3 + cos(a) * r * 1.15, 0.03 + 0.34 * o * (0.6 + 0.8 * q.h(i)), 0.1 + sin(a) * r * 0.8)
			rod(q.l, V3(p.X, 0, p.Z), p, 0.009, { 0.28, 0.4, 0.22 })
			if o > 0.25 then model(q.l, "reveal_flower", CF(p) * A(0.25 * sin(i * 3 + q.u * 0.8), i, 0.25 * cos(i * 2)), { 0.94, 0.94, 1 }, { tr = 1 - sm(0.25, 0.6, o) }) else ball(q.l, p, 0.03, { 0.7, 0.78, 0.6 }) end
			ball(q.l, p, 0.024 * o, { 1, 0.9, 0.55 }, { neon = true })
		end
	end
end
function HEART.wound(q) -- it was cut. The light comes out in splinters, and hangs there
	for i = 1, 10 + floor(14 * q.big) do
		local z = -0.3 - 2.3 * q.h(i)
		local a = i * 2.4
		local f = 1 - exp(-q.u * (2.5 + 3 * q.h(i + 2)))
		local from = q.W * CF(0, 0, z)
		local dir = (from.XVector * cos(a) + from.YVector * sin(a)).Unit
		local p = from.Position + dir * (0.12 + (0.25 + 0.45 * q.h(i + 4) + 0.25 * q.big) * f) * q.k
		rod(q.l, p, p + dir * (0.05 + 0.16 * q.h(i + 1)) * q.k, 0.006 + 0.007 * q.h(i), mixc(q.c, { 0.8, 0.1, 0.25 }, q.h(i + 6)), { neon = true, tr = 0.25 + 0.6 * (1 - q.k) })
	end
end
function HEART.deep(q) -- water, out of dry wood, going the wrong way
	for i = 1, 12 + floor(18 * q.big) do
		local f = fr(q.u * (0.12 + 0.1 * q.h(i)) + q.h(i + 3))
		local a = i * 2.4 + 1.4 * f
		local r = 0.25 + 1.2 * q.h(i + 5)
		local s = (0.022 + 0.045 * q.h(i + 7)) * q.k * hill(0, 0.15, 0.85, 1, f)
		local wob = 1 + 0.2 * sin(q.u * 6 + i)
		if s > 0.003 then table.insert(q.l, { k = "disc", glass = true, cf = CF(q.mid.X + cos(a) * r, 0.05 + 3 * f, q.mid.Z + sin(a) * r * 0.7 - 0.2), size = V3(s * 2, s * 2 * wob, s * 2), color = { 0.55, 0.78, 0.8 }, tr = 0.35 }) end
	end
end
function HEART.ember(q) -- a bird made of embers sits up behind the wand, looks at you, and opens its wings
	local open = sm(0.25, 1.5, q.u) * q.k
	local beat = 0.16 * sin(q.u * 2.7)
	local big = 0.75 + 0.75 * q.big
	local at = V3(X3 - 0.1, 1.62 + 0.30 * q.big * q.k + 0.05 * sin(q.u * 1.35), -0.75)
	local out = CF(at)
	local function plume(cf, k, heat) model(q.l, "reveal_feather", cf, mixc({ 0.86, 0.17, 0.04 }, { 1, 0.74, 0.30 }, heat), { neon = true, tr = clamp(1 - k, 0.08, 1) }) end
	for s = -1, 1, 2 do
		for row = 1, if q.big > 0.3 then 3 else 2 do
			local n = 8 - row
			for i = 1, n do
				local f = (i - 0.5) / n
				local reach = (0.16 + 0.95 * f * open) * big -- along the arm of the wing, which rises and then falls
				local root = V3(s * reach, (0.30 * sin(f * 2.4) + (0.35 + beat) * f) * open * big - 0.04 * row, 0.02 * row)
				local a = s * (0.15 + (1.15 + beat) * f * open) -- the last feathers point outward, the first hang down
				plume(out * CF(root) * A(0, 0, pi + a) * A(pi / 2 - 0.15, 0, 0) * A(0, 0, 0.3 * s), open * (0.95 - 0.12 * row), 0.15 + 0.3 * row * (1 - f * 0.5) + 0.12 * sin(q.u * 5 + i + row))
			end
		end
	end
	for i = 1, 7 do plume(out * CF(0, -0.15 * big, 0) * A(0, 0, pi + (i - 4) * 0.16 + 0.05 * sin(q.u * 2 + i)) * A(pi / 2 - 0.1, 0, 0) * CF(0, 0, -0.05 * abs(i - 4)), open * 0.85, 0.25 + 0.1 * sin(q.u * 4 + i)) end -- the tail
	for j = 0, 7 do ball(q.l, at + V3(0, (0.30 - j * 0.075) * big, 0.03), (0.075 - 0.010 * abs(j - 4)) * big * open, mixc({ 1, 0.86, 0.5 }, { 1, 0.42, 0.1 }, j / 7), { neon = true, tr = 0.25 }) end
	ball(q.l, at + V3(0.035 * sin(q.u * 0.8), 0.40 * big, 0.06), 0.075 * big * open, { 1, 0.8, 0.42 }, { neon = true, tr = 0.12 })
	for i = 1, 10 + floor(16 * q.big) do -- what falls off it
		local f = fr(q.u * (0.25 + 0.2 * q.h(i)) + q.h(i + 2))
		ball(q.l, at + V3((q.h(i + 5) - 0.5) * 2.4 * open + 0.1 * sin(q.u * 3 + i), 0.5 - 1.7 * f, 0.4 * q.h(i + 6)), 0.013 * (1 - f), { 1, 0.5, 0.15 }, { neon = true, tr = 1 - open * hill(0, 0.1, 0.6, 1, f) })
	end
end
local function self_lean(q, i) return 0.8 + 0.5 * sin(q.u * 8 + i * 1.7) end
function HEART.cinder(q) -- it breathes: rings of fire go out from the wand and turn to smoke. It is still angry
	for w = 0, if q.big > 0.6 then 2 else 1 do
		local f = fr(q.u * 0.30 + w / 3)
		if q.u * 0.30 + w / 3 < 1 and w > 0 then continue end
		local r = 0.50 + (1.0 + 0.7 * q.big) * f
		for i = 0, 25 do
			local a = i / 26 * 2 * pi + f * 1.5 + w
			local lick = 0.5 + 0.5 * sin(q.u * 11 + i * 2.3) * sin(q.u * 7 + i)
			local p = V3(X3 - 0.05, 1.75, -0.2 - 0.5 * f) + V3(cos(a), sin(a) * 0.85, 0) * (r + 0.05 * lick)
			local heat = clamp(1 - f * 1.5, 0, 1)
			local see = q.k * hill(0, 0.10, 0.5, 1, f)
			-- each flame is a vane that points outward and leans with the turning
			if see > 0.05 then model(q.l, "reveal_feather", CF(p) * A(0, 0, a - pi / 2 + 0.95 * self_lean(q, i)) * A(pi / 2, 0, 0) * CF(0, 0, 0.18 + 0.12 * lick), mixc({ 0.80, 0.10, 0.02 }, { 1, 0.72, 0.28 }, heat * 0.7 + 0.4 * lick - 0.1), { neon = true, tr = clamp(1 - see * (0.12 + 0.7 * lick), 0.08, 1) }) end
			if i % 2 == 0 then ball(q.l, p + V3(0, 0.14 + 0.2 * f, -0.12), 0.10 + 0.16 * f, { 0.10, 0.085, 0.08 }, { tr = clamp(1 - 0.22 * q.k * hill(0.15, 0.4, 0.6, 1, f), 0, 1) }) end
		end
	end
end
function HEART.tempest(q) -- small weather. It looks for the candles
	local tip = (q.W * CF(q.tip or TIP)).Position
	for i = 1, 2 + floor(2 * q.big) do
		local beat = floor(q.u * 3.1 + i * 0.37)
		local f = fr(q.u * 3.1 + i * 0.37)
		if q.h(beat * 7 + i) < 0.55 + 0.35 * q.big then
			local to = Show.wick(1 + floor(q.h(beat * 3 + i) * 5.99))
			local was = tip
			local n = 9
			for j = 1, n do
				local p = tip:Lerp(to, j / n)
				if j < n then p += V3(q.h(beat + j * 3 + i) - 0.5, q.h(beat + j * 5 + i) - 0.5, q.h(beat + j * 9) - 0.5) * 0.42 end
				rod(q.l, was, p, 0.013 * (1.2 - 0.7 * j / n), mixc(q.c, WHITE, 0.6), { neon = true, tr = clamp(1 - q.k * hill(0, 0.25, 0.3, 1, f), 0, 1) })
				was = p
			end
		end
	end
end
function HEART.pale(q) -- it snows, once, in here, and there is no sound at all
	for i = 1, 26 + floor(34 * q.big) do
		local f = fr(q.u * (0.05 + 0.04 * q.h(i)) + q.h(i + 11))
		ball(q.l, V3(q.mid.X + (q.h(i + 1) - 0.5) * 5 + 0.15 * sin(q.u + i), 3.8 * (1 - f), q.mid.Z + 0.9 - 3 * q.h(i + 2)), (0.008 + 0.012 * q.h(i + 3)) * q.k, { 0.86, 0.93, 0.97 }, { neon = true, tr = 0.25 })
	end
end
Show.HEART = HEART
Show.wick = require("./CraftPlay").wick

function Show.new(o)
	local self = setmetatable({}, Show)
	self.o, self.walk, self.band = o, o.walk, Show.band(o.grade or 40)
	self.t, self.ev, self.seed = 0, {}, o.seed or 1
	self.pace = o.pace or 1
	self.long = Show.LONG[self.band]
	self.c, self.c2 = rgb(o.color or "#ffb45a"), rgb(o.color2 or "#ffd9a0")
	self.side = if hash(self.seed) > 0.5 then 1 else -1 -- which way it turns, and from which side the eye comes
	self.tx, self.ty, self.gx, self.gy = 0, 0, 0, 0
	self.dim, self.rested, self.said, self.done, self.prompt = 1, false, {}, false, ""
	self.live = true
	return self
end
function Show:h(n) return hash(n * 1.37 + self.seed) end
function Show:take() local e = self.ev self.ev = {} return e end
function Show:say(id, at, o)
	if self.t < at or self.said[id] then return end
	self.said[id] = true
	if self.t - at > 0.5 then return end -- skipped over
	o = o or {}
	o.kind = o.kind or id
	table.insert(self.ev, o)
end
function Show:skip()
	if self.t < self.long then self.t = self.long + 0.01 self.jump = true end
end
function Show:step(dt, x, y)
	local over = self.t >= self.long
	self.t += dt * (if over then 1 else self.pace)
	self.rested = self.t >= self.long
	if over then
		self.gx = clamp(self.gx + (x or 0) * dt * 3.2, -pi * 1.2, pi * 1.2)
		self.gy = clamp(self.gy + (y or 0) * dt * 1.6, -0.5, 0.5)
	end
	local k = 1 - exp(-dt * 9)
	self.tx += (self.gx - self.tx) * k
	self.ty += (self.gy - self.ty) * k
	local b, t = self.band, self.t
	-- what is heard and thrown about
	local tip, mid = "tip", "mid"
	self:say("lift", 0.05)
	if b == 1 then
		self:say("try", 1.2, { p = tip, n = 3 }) self:say("cough", 1.7, { p = tip, n = 16, smoke = true }) self:say("out", 2.05) self:say("cough2", 2.45, { kind = "cough", p = tip, n = 7, smoke = true })
	elseif b == 2 then
		self:say("try", 1.2, { p = tip, n = 8 }) self:say("sag", 1.9, { p = tip, n = 4, smoke = true })
	elseif b == 3 then
		self:say("wake", 1.25, { p = tip, n = 14 }) self:say("lit", 1.6)
	elseif b == 4 then
		self:say("run", 1.0) self:say("wake", 1.75, { p = tip, n = 30 }) self:say("lit", 1.9) self:say("heart", 2.0)
	elseif b == 5 then
		self:say("hush", 0.8) self:say("run", 1.35) self:say("wind", 1.5) self:say("wake", 2.6, { p = tip, n = 60, shake = 0.12 }) self:say("lit", 2.7) self:say("heart", 2.75) self:say("write", 3.0)
	else
		self:say("dark", 0.9) self:say("leave", 1.9) self:say("wind", 2.5) self:say("bloom", 4.0, { p = mid, n = 110, shake = 0.3 }) self:say("lit", 4.1) self:say("heart", 4.15) self:say("back", 6.5) self:say("home", 7.4, { p = mid, n = 40, shake = 0.1 }) self:say("write", 6.9)
	end
end

-- how the wand is held up to the eye: tip to the left and a little up, turned in the fingers
local EYE0, LOOK0 = V3(X3 + 0.12, 2.75, 5.0), V3(X3 + 0.05, 1.5, -1.6) -- where the last game leaves the eye
local GRIP = CFrame.lookAt(V3(X3 + 1.22, 1.12, 1.55), V3(X3 - 1.45, 1.78, 1.25))
function Show:pose(t) -- the wand's frame when it is in the hand
	local b, s = self.band, self.side
	local up = sm(0, 0.95, t)
	local g0 = CFrame.lookAt(V3(X3 + 1.4, 1.15, 2.55), V3(X3 + 0.2, 1.5, -1.9))
	local g = g0:Lerp(GRIP, up)
	-- how it feels about it
	local droop = if b == 1 then 0.34 * sm(1.75, 2.5, t) elseif b == 2 then 0.16 * sm(1.9, 2.7, t) else 0
	local jerk = if b == 1 then 0.10 * exp(-max(0, t - 1.7) * 7) * sin(max(0, t - 1.7) * 38) + 0.05 * exp(-max(0, t - 2.45) * 8) * sin(max(0, t - 2.45) * 34) else 0
	local proud = if b >= 4 then 0.05 * sm(1.7, 2.4, t) else 0
	local hum = if b >= 5 then 0.004 * sin(t * 47) * hill(1.4, 2.5, 2.6, 3.2, t) else 0
	local breath = 0.010 * sin(t * 1.55 + s)
	return g * CF(0, breath + 0.03 * proud, 0) * A(-droop + jerk + proud + hum + self.ty, 0.012 * sin(t * 1.1), 0)
end
function Show:away(t) return if self.band == 6 then hill(1.9, 3.3, 6.6, 7.6, t) else 0 end
-- the hand covers the best of it: the bell, the rose, the bird are all on the handle. So a decent wand lifts out of the fingers once its name is up, turns round, and comes back (the masterpiece has its own flight)
function Show:lift(t) local e = self.long + 0.35 return if self.band >= 3 and self.band < 6 then hill(e, e + 0.9, e + 3.1, e + 4.0, t) else 0 end
local FREE = CF(X3 - 0.04, 1.74, 1.3) * GRIP.Rotation * CF(0, 0, 1.18) -- all of it in the picture
function Show:frame(t)
	local g = self:pose(t)
	local a = self:away(t)
	-- it is rolled between the fingers: once round while we look, and then as you like
	local roll = self.side * (if self.band == 6 then 0 else 1.1 * sm(0.7, 2.2, t) - 1.1 * sm(2.2, 3.6, t)) + self.tx
	local w = g * A(0, 0, roll)
	if a > 0 then
		local c = V3(X3 - 0.05, 1.98 + 0.05 * sin(t * 1.3), 0.35)
		local spin = self.side * (t - 1.9) * 0.9
		local float = CF(c) * A(0.10 * sin(t * 0.8), spin, 0.09 * sin(t * 0.63)) * A(pi / 2, 0, 0) * CF(0, 0, 1.2)
		w = w:Lerp(float, a)
	end
	local q = self:lift(t)
	if q > 0 then
		local e = self.long + 0.35
		w = w:Lerp(FREE * CF(0, 0.02 * sin(t * 1.7), 0) * A(0, 0, roll + self.side * 2 * pi * sm(e + 0.4, e + 3.4, t)), q)
	end
	return w, g, a
end
function Show:candles(t) -- the six behind
	local f = {}
	local b = self.band
	for i = 1, 6 do
		local j = i * 0.09
		local was = if i % 2 == 0 or b >= 4 then 1 else 0.85 -- they were burning when the game ended
		f[i] = if b == 1 then was * (1 - sm(1.95 + j * 1.4, 2.12 + j * 1.4, t)) elseif b == 2 then was * (1 - 0.55 * hill(1.7, 2, 9, 9.1, t)) * (if i % 3 == 0 then 1 - sm(2.0, 2.2, t) else 1)
			elseif b == 3 then was * (1 + 0.15 * sm(1.6 + j, 2 + j, t)) elseif b == 4 then 1 + 0.5 * hill(1.85 + j, 2.2 + j, 3.0, 4.2, t)
			elseif b == 5 then (1 - 0.75 * sm(0.75, 1.15, t)) + 1.75 * sm(2.6 + j, 2.95 + j, t) - 0.7 * sm(4.2, 5.6, t)
			else (1 - sm(0.85 + j * 0.6, 1.05 + j * 0.6, t)) + 2.3 * sm(4.05 + j, 4.4 + j, t) - 0.95 * sm(6, 8, t)
	end
	return f
end
function Show:picture()
	local t, b, l = self.t, self.band, {}
	local W, G2, away = self:frame(t)
	local tip = (W * CF(self.walk.tip or TIP)).Position
	local mid = (W * CF(0, 0, -1.25)).Position
	local hh = function(n) return self:h(n) end
	-- how awake it is
	local woke = ({ 9, 9, 1.25, 1.75, 2.6, 4.0 })[b]
	local on = sm(woke, woke + 0.5, t)
	local rest = 1 - 0.55 * sm(self.long - 0.9, self.long + 0.8, t)
	local k = if b == 1 then 0.35 * hill(1.15, 1.35, 1.6, 1.75, t) * (0.6 + 0.4 * sin(t * 31)) elseif b == 2 then 0.5 * hill(1.15, 1.5, 1.8, 2.4, t) else on * ({ 0, 0, 0.45, 0.7, 0.9, 1 })[b] * rest
	glow(l, tip, 0.035 + 0.05 * k, self.c, k)
	-- 4 and up: a gleam runs through the wood from your hand to the tip
	if b >= 4 then
		local r0 = ({ 0, 0, 0, 1.0, 1.35, 2.2 })[b]
		for n = 0, if b >= 5 then 1 else 0 do
			local f = (t - r0 - n * 0.55) / 0.75
			if f > 0 and f < 1 then
				for j = 0, 6 do
					local z = -0.45 - 2.3 * clamp(f - j * 0.035, 0, 1)
					ball(l, (W * CF(0, 0.02, z)).Position, 0.085 * (1 - j * 0.1), mixc(self.c, WHITE, 0.5 - j * 0.06), { neon = true, tr = 0.35 + 0.09 * j })
				end
			end
		end
	end
	-- 5 and 6: the light winds round it
	if b >= 5 then
		local w0, w1 = if b == 5 then 1.5 else 2.5, if b == 5 then 2.6 else 4.0
		local wk = sm(w0, w1, t)
		local fade = 1 - sm(w1 + (if b == 6 then 2.6 else 1.4), w1 + (if b == 6 then 3.4 else 2.2), t)
		local turns = if b == 6 then 5 else 6
		if wk > 0 and fade > 0.02 then
			for s = 0, if b == 6 then 1 else 0 do
				local was = nil
				local n = if b == 6 then 74 else 84
				for i = 0, n do
					local f = i / n
					if f > wk then break end
					local a = f * turns * 2 * pi + s * pi + t * 1.9 * self.side
					local r = (if b == 6 then 0.17 + 0.12 * sin(f * pi) else 0.10 + 0.07 * sin(f * pi)) * (1 + 1.5 * (1 - fade)) * (1 + 0.08 * sin(f * 23 + t * 3))
					local p = (W * CF(cos(a) * r, sin(a) * r, 0.1 - 2.85 * f)).Position
					if was then 
						local br = fade * (0.5 + 0.5 * sin(f * 11 - t * 6 + s)) -- brightness runs along it: a thread of light, not a wire
						if br > 0.06 then
							rod(l, was, p, 0.004 + 0.008 * br, mixc(self.c, if s == 0 then WHITE else self.c2, 0.45 * br), { neon = true, tr = clamp(1.05 - br, 0.05, 0.95) })
							if i % 2 == 0 and br > 0.4 then ball(l, p, 0.045 * br, self.c, { neon = true, tr = 1 - 0.14 * br }) end
							if i % 7 == s then ball(l, p + (p - mid).Unit * 0.08 * hh(i), 0.012 * br, WHITE, { neon = true }) end
						end
					end
					was = p
				end
				if wk < 1 and was then glow(l, was, 0.05, self.c, 1) end
			end
		end
	end
	-- the rune is written on the air behind it
	local g = self.o.glyph
	if b >= 5 and g and #g > 1 then
		local r0 = if b == 5 then 3.0 else 6.9
		local kk = clamp((t - r0) / 1.0, 0, 1)
		local fade = 1 - sm(self.long + 0.6, self.long + 2.2, t)
		if kk > 0 and fade > 0.02 then
			local at = CF(X3 + 0.18, 2.02, -0.75)
			local sz = if b == 6 then 1.3 else 1.05
			local total = 0
			for i = 2, #g do total += math.sqrt((g[i][1] - g[i - 1][1]) ^ 2 + (g[i][2] - g[i - 1][2]) ^ 2) end
			local left = total * kk
			for i = 2, #g do
				local p, q = g[i - 1], g[i]
				local len = math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2)
				local f = clamp(left / max(len, 1e-3), 0, 1)
				left -= len
				if f <= 0 then break end
				local function P(x, y) return (at * CF((x - 0.5) * sz, (0.5 - y) * sz, 0)).Position end
				local a0, a1 = P(p[1], p[2]), P(p[1] + (q[1] - p[1]) * f, p[2] + (q[2] - p[2]) * f)
				rod(l, a0, a1, 0.013, mixc(self.c, WHITE, 0.6), { neon = true, tr = 1 - 0.95 * fade })
				rod(l, a0, a1, 0.032, self.c, { neon = true, tr = 1 - 0.22 * fade })
				rod(l, a0, a1, 0.055, self.c, { neon = true, tr = 1 - 0.10 * fade })
				if f < 1 then glow(l, a1, 0.05, self.c, 1) end
			end
		end
	end
	-- 4 and up: its heart
	if b >= 4 then
		local h0 = ({ 0, 0, 0, 2.0, 2.75, 4.15 })[b]
		local u = t - h0
		if u > 0 then
			local big = ({ 0, 0, 0, 0.12, 0.5, 1 })[b]
			local kk = sm(0, 0.6, u) * (1 - (if b == 6 then 0.96 else 0.85) * sm(self.long - 1.0, self.long + 1.6, t))
			if kk > 0.03 then (HEART[self.o.family] or HEART.plain)({ l = l, tip = self.walk.tip, u = u, k = kk, W = W, mid = mid, c = self.c, c2 = self.c2, big = big, h = hh }) end
		end
	end
	-- dust in the light: a few motes, the more the better it is
	for i = 1, ({ 0, 2, 6, 10, 16, 26 })[b] do
		local a = i * 2.4 + t * 0.25 * self.side
		local p = mid + V3(cos(a) * (0.5 + 1.2 * hh(i)), 0.9 * sin(t * 0.3 + i * 1.7), sin(a) * 0.7)
		ball(l, p, 0.009 + 0.008 * hh(i + 4), mixc(self.c, { 1, 0.9, 0.7 }, 0.5), { neon = true, tr = clamp(1 - on * (0.5 + 0.5 * sin(t * 2 + i * 3)), 0.1, 1) })
	end
	for _, q in self.o.worn or {} do for _, e in q:worn(W) do table.insert(l, e) end end
	local rare = self.o.rare -- { r, color }: sparks of its luck go on rising round it
	if rare and rare[1] >= 3 then
		local rc = rgb(rare[2])
		local kk = sm(0, 0.3, t) * (1 - 0.8 * sm(2.4, 5, t))
		for i = 1, 10 * rare[1] do
			local f = fr(t * (0.12 + 0.1 * hh(i + 60)) + hh(i + 61))
			local a = i * 2.4 + t * 0.3
			local R = 0.5 + 1.7 * hh(i + 62)
			ball(l, V3(mid.X + cos(a) * R, 0.2 + 3 * f, mid.Z - 0.2 + sin(a) * R * 0.6), (0.008 + 0.011 * hh(i + 63)) * sin(f * pi), mixc(rc, WHITE, 0.4 * hh(i + 64)), { neon = true, tr = 1 - (0.35 + 0.6 * kk) })
		end
	end
	-- the eye: comes in, a little from one side; for the best it draws back and looks up
	local inn = sm(0.05, 1.5, t)
	local s = self.side
	local eye = EYE0:Lerp(V3(X3 + 0.10 + 0.30 * s * sm(1, 4.5, t), 1.86 + 0.05 * sin(t * 0.7), 4.55 - 0.18 * sm(1.4, self.long, t)), inn)
	local look = LOOK0:Lerp(V3(X3 - 0.02, 1.47, 1.2), inn)
	local fov = 46 + (39 - 46) * inn
	if b == 1 then look -= V3(0, 0.05 * sm(1.8, 2.6, t), 0) end
	if away > 0 then
		local a = s * (0.55 - 0.75 * sm(2, 7.5, t))
		eye = eye:Lerp(V3(X3 + sin(a) * 4.9, 1.35, 0.35 + cos(a) * 4.9), away)
		look = look:Lerp(V3(X3, 1.93, 0.2), away)
		fov += 6 * away
	end
	-- light: the lamp of the room, and the wand's own
	self.dim = if b == 1 then 1 - 0.45 * sm(1.8, 2.6, t) elseif b == 2 then 1 - 0.22 * sm(1.9, 2.6, t) elseif b == 5 then 1 - 0.7 * hill(0.7, 1.2, 2.7, 4.6, t) elseif b == 6 then 1 - 0.93 * hill(0.8, 1.7, 5.4, 8.2, t) else 1
	local lp = if b >= 4 and k < 0.1 and t > 1 then (W * CF(0, 0.2, -1.4)).Position else tip:Lerp(mid, if away > 0 then away else 0.25) + V3(0, 0.25, 0.45)
	local bl = if b == 6 then 0.5 * hill(1.1, 1.8, 3.9, 4.2, t) + 5.2 * k elseif b == 5 then 0.5 * hill(0.9, 1.5, 2.5, 2.7, t) + 3.6 * k else 2.6 * k
	local held = self.walk:wandHand()
	if not self.roll then self.roll = GRIP:Inverse() * U.settle(GRIP, held.w, U.elbowOf(eye, U.RS, GRIP.Position), 0) end
	local pose, hand = held.pose, G2 * self.roll
	if away > 0 then -- the fingers let go of it, and the hand waits under it
		local open = sm(0, 0.35, away)
		pose = {}
		for n, c in held.pose do pose[n] = c:Lerp(CFrame.new(c.Position), 0.62 * open) end
		hand = CF(V3(0.10, -0.62, 0.35) * away) * hand
	end
	local q = self:lift(t)
	if q > 0 then
		local open = sm(0, 0.4, q)
		pose = {}
		for n, c in held.pose do pose[n] = c:Lerp(CFrame.new(c.Position), 0.6 * open) end
		hand = CF(V3(0.34, -0.62, 0.3) * q) * hand
	end
	self.wand, self.mid, self.tip = W, mid, tip
	return { cam = CFrame.lookAt(eye, look), fov = fov, wand = W, props = {}, extra = Show.solid(l), flames = self:candles(t), light = { p = lp, color = mixc(self.c, WHITE, 0.25), b = bl },
		right = { hand = hand, pose = pose }, smoke = if b == 1 then 0.5 * hill(1.7, 1.9, 2.8, 3.6, t) else 0 }
end
-- CraftStage asks these of a hand game
function Show:worn(w) local r = {} for _, q in self.o.worn or {} do for _, e in q:worn(w) do table.insert(r, e) end end return r end
return Show
