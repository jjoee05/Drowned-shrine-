--!nonstrict
-- THE FURNACE'S PERFORMANCE. Pure: only CFrame/Vector3 maths, no Instances, no services, no os.clock. Owner: forge.
-- The furnace is magic, has a temper and is a bit of a show-off. Feed it air and it takes the iron and the brass, shuts its door on them, chews, goes quiet, and spits both out.
--   local show = Show.new(stage, { metal = bool, short = bool, grip = ForgeGrip[wand model], glyph = {{x,y},..}, seed = n })     stage: see ForgeRig.stage(map)
--        eager = bool (coals already lively: three good squeezes do), gulps = 1..5, brisk = bool (everything after the pumping a third quicker), trace = bool (the wand kept to the left while branding)
--        temper = CraftChain's word for the core (hot, cold, wild, coiling, light ...): colours its fire and its mood. sulky = bool: slower to warm, quick to take offence
--        depth = 0..1 how deep the rune takes (a core that sits short burns pale at the end). keepHot = bool: leave the rune glowing, for the bucket
--        quench = bool: only the last beat. The wand goes over the bucket and waits for show:plunge() (or 1.6 s), then in: steam, the brass goes from orange to gold
--   show:plunge()                                 into the water, now
--   show:step(dt) -> events                       call every frame, then read show.out
--   show:pump(strength 0..1) -> quality 0..1      one squeeze of the bellows. Steady rhythm heats; hammering makes it sulk
--   show:heat(0..1)                               instead of pumping: say how hot the iron is (the furnace follows)
--   show:swallow()                                force the next act (otherwise it comes by itself when iron and brass are ready)
--   show:brand(0..1)                              after "ready": iron down, press, rune grows, iron up
--   show.act: arrive, stoke, swallow, chew, hush, spit, ready, brand, pour, cool, done
-- Events { kind, ... }:  sound {name, vol, pitch, at}   fx {name, at, n}   view {name, seconds}   shake {amount, seconds}   rumble {low, high, seconds}   act {name}   sulk, melted
-- show.out: body, bellows, door, damper, tray (motions), coal, iron, ironT, dish, bits, pool, blob, stream, mark, wand, hot (p, k: light of the glowing work), fire (light), flues (steady smoke rates)
local Heat = require("./ForgeHeat")
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi, exp, abs, min, max, clamp = math.rad, math.sin, math.cos, math.pi, math.exp, math.abs, math.min, math.max, math.clamp
local Show = {}
Show.__index = Show

-- where a camera stands (wand units, turned into world space by Show.camera)
Show.VIEWS = {
	whole = { from = { 0.35, 3.0, -10.4 }, to = { 0.1, 1.85, 0 }, fov = 34 },
	stoke = { from = { -1.0, 2.3, -5.6 }, to = { -0.55, 1.25, -0.6 }, fov = 40 },
	melt = { from = { -0.42, 2.42, -3.0 }, to = { -0.03, 1.2, -0.62 }, fov = 34 },
	face = { from = { -0.35, 1.55, -5.5 }, to = { -0.05, 1.75, -1.0 }, fov = 40 },
	spit = { from = { 0.7, 1.35, -6.7 }, to = { 0.3, 1.25, -1.5 }, fov = 46 },
	brand = { from = { 0.72, 1.55, -5.35 }, to = { 0.8, 0.42, -2.6 }, fov = 32 },
	trace = { from = { 0.2, 1.75, -5.7 }, to = { 0.16, 0.36, -2.6 }, fov = 34 },
	award = { from = { 0.86, 1.02, -4.2 }, to = { 0.93, -0.03, -2.98 }, fov = 30 }, -- as mark, but the wand rides high: the bench lays its score card on the middle of the picture
	quench = { from = { 1.3, 1.95, -5.75 }, to = { 2.02, 1.22, -2.95 }, fov = 38 },
	mark = { from = { 0.86, 1.12, -4.15 }, to = { 0.93, 0.2, -2.93 }, fov = 28 },
}
-- what the particles are. Sizes and speeds in wand units; the client makes ParticleEmitters of these, the film tool draws them
Show.FX = {
	spark = { tex = "spark", color = "#ffd48a", color2 = "#ff6a1c", size = { 0.022, 0.012, 0 }, life = { 0.35, 0.9 }, speed = { 0.9, 3.0 }, spread = 55, accel = { 0, -2.6, 0 }, drag = 1.2, glow = 1 },
	burst = { tex = "spark", color = "#fff0c0", color2 = "#ff6a14", size = { 0.045, 0.03, 0 }, life = { 0.4, 1.25 }, speed = { 3.0, 9.5 }, spread = 34, accel = { 0, -4.2, 0 }, drag = 1.9, glow = 1 },
	blast = { tex = "fire", color = "#ffe08a", color2 = "#f0480e", size = { 0.16, 0.5, 0.1 }, life = { 0.16, 0.42 }, speed = { 2.2, 5.5 }, spread = 24, accel = { 0, 1.2, 0 }, drag = 3.2, glow = 1, fade = 0.2 },
	ember = { tex = "spark", color = "#ffb04a", color2 = "#e8420c", size = { 0.016, 0.014, 0 }, life = { 1.0, 2.2 }, speed = { 0.25, 0.8 }, spread = 40, accel = { 0, 0.35, 0 }, drag = 1.0, glow = 1 },
	flame = { tex = "fire", color = "#ffb040", color2 = "#e23a08", size = { 0.10, 0.17, 0.02 }, life = { 0.25, 0.5 }, speed = { 0.5, 1.2 }, spread = 16, accel = { 0, 0.8, 0 }, drag = 0.6, glow = 1, fade = 0.35 },
	soot = { tex = "smoke", color = "#2a2420", color2 = "#3b332d", size = { 0.12, 0.34, 0.5 }, life = { 0.9, 1.7 }, speed = { 0.4, 1.3 }, spread = 40, accel = { 0, 0.35, 0 }, drag = 1.6, glow = 0, fade = 0.35 },
	puff = { tex = "smoke", color = "#8d8279", color2 = "#4e4741", size = { 0.12, 0.36, 0.6 }, life = { 1.2, 2.2 }, speed = { 0.5, 1.1 }, spread = 18, accel = { 0.05, 0.4, 0 }, drag = 0.8, glow = 0, fade = 0.5 },
	brandsmoke = { tex = "smoke", color = "#b8aa9a", color2 = "#6b6058", size = { 0.03, 0.12, 0.26 }, life = { 0.8, 1.7 }, speed = { 0.35, 0.8 }, spread = 14, accel = { 0.02, 0.35, 0 }, drag = 0.9, glow = 0.05, fade = 0.62 },
	steam = { tex = "smoke", color = "#f2f5f6", color2 = "#cfd8dd", size = { 0.07, 0.26, 0.52 }, life = { 0.7, 1.8 }, speed = { 0.9, 2.9 }, spread = 24, accel = { 0, 0.5, 0 }, drag = 1.6, glow = 0.1, fade = 0.5 },
	drop = { tex = "smoke", color = "#a9c6d6", color2 = "#7f9fb2", size = { 0.016, 0.013, 0.008 }, life = { 0.35, 0.7 }, speed = { 0.8, 2.6 }, spread = 38, accel = { 0, -6.5, 0 }, drag = 0.3, glow = 0.3, fade = 0.15 },
	magic = { tex = "spark", color = "#fff2c8", color2 = "#ffb64a", size = { 0.0, 0.03, 0 }, life = { 0.5, 1.3 }, speed = { 0.1, 0.6 }, spread = 180, accel = { 0, 0.12, 0 }, drag = 1.2, glow = 1 },
	ring = { tex = "smoke", color = "#a3968a", color2 = "#5b524a", size = { 0.16, 0.42, 0.7 }, life = { 0.9, 1.5 }, speed = { 3.4, 3.7 }, spread = 90, flat = true, accel = { 0, 0.15, 0 }, drag = 2.7, glow = 0, fade = 0.3 },
}

local function ease(t) t = clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function out3(t) t = 1 - clamp(t, 0, 1) return 1 - t * t * t end
local function in3(t) t = clamp(t, 0, 1) return t * t * t end
local function lerp(a, b, t) return a + (b - a) * t end
local function toward(a, b, step) return if a < b then min(b, a + step) else max(a, b - step) end
-- a kick that rings: 0 at t<=0, up to 1, dying away
local function ring(t, freq, damp) return if t <= 0 then 0 else exp(-t * damp) * sin(t * freq) end
-- a spring on a number, so that nothing starts or stops dead
local function spring(s, target, k, c, dt)
	local n = max(1, math.ceil(dt / 0.012))
	for _ = 1, n do
		local h = dt / n
		s.v += ((target - s.x) * k - s.v * c) * h
		s.x += s.v * h
	end
	return s.x
end
local function sp(x) return { x = x or 0, v = 0 } end

function Show.camera(origin, S, name)
	local v = Show.VIEWS[name]
	local function p(q) return origin + V3(q[1], q[2], q[3]) * S end
	return CFrame.lookAt(p(v.from), p(v.to)), v.fov
end

function Show.pathOf(g)
	local path = {}
	if g then
		local len, acc = 0, 0
		for i = 2, #g do len += math.sqrt((g[i][1] - g[i - 1][1]) ^ 2 + (g[i][2] - g[i - 1][2]) ^ 2) end
		for i = 2, #g do
			local a, b = g[i - 1], g[i]
			local l = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			local n = max(1, math.floor(l * 9 + 0.5))
			for j = 0, n - 1 do table.insert(path, { a = { lerp(a[1], b[1], j / n), lerp(a[2], b[2], j / n) }, b = { lerp(a[1], b[1], (j + 1) / n), lerp(a[2], b[2], (j + 1) / n) }, u = (acc + l * j / n) / len }) end
			acc += l
		end
	end
	return path
end
function Show.new(stage, o)
	o = o or {}
	local self = setmetatable({}, Show)
	self.st, self.S, self.o = stage, stage.S, o
	self.metal = o.metal ~= false
	self.t, self.at, self.act = 0, 0, "arrive"
	self.fire = 0.62 -- the coals: 0 dead, .35 banked, 1 roaring
	self.ironT, self.metalT, self.melt = 0, 0, 0
	self.lastPump, self.pumps, self.hammer, self.sulk = -9, 0, 0, 0
	self.puffT, self.brandP, self.brandWant, self.fill = 9, 0, 0, 0
	self.markT, self.markG = 0, 0
	self.sDoor, self.sDamper, self.sLean, self.sHop, self.sWand, self.sWandLift = sp(0), sp(-60), sp(0), sp(0), sp(0), sp(0)
	self.jolt = 0
	self.ev = {}
	-- the way the iron hangs in the air above the wand: rune down, handle leaning back toward the furnace
	local rest = stage.rest
	self.markAt = rest * CF(0, 0, 0)
	local axis = CFrame.fromMatrix(rest.Position, V3(1, 0, 0), V3(0, 1, 0))
	local face = (1.62) * self.S
	self.headUp = function(lift, tilt, roll) -- lift = height of the face over the wand (wand units), tilt = handle raised, in degrees
		local r = self:gripR(self:gripAt())
		local head = CF((rest * CF(0, 0, self:gripAt() * self.S)).Position + V3(0, (r + lift) * self.S, 0)) * A(0, pi, 0) * A(rad(-90 + tilt), 0, 0) * A(0, 0, roll or 0)
		return head * CF(0, face, 0.245 * self.S)
	end
	self.hang = self.headUp(0.62, 38)
	self.axis = axis
	self.out = { bits = {}, flues = {} }
	-- the rune on the wand: evenly spaced points along the glyph, each with its share of the whole length
	self.path = Show.pathOf(o.glyph)
	if o.short then -- the quick version for an ordinary wand: it had the iron in there already. Two gulps, a hush, and out
		self.act, self.at, self.gulp = "chew", if (o.gulps or 5) > 3 then 0.62 else 0, nil
		self.ironT, self.metalT, self.melt, self.fire = 1, 1, 1, 1.1
		self.ironCF, self.dishCF, self.dishJump = stage.firePose, stage.dishFire, 0
	end
	if o.quench then
		self.act, self.at = "dunk", 0
		self.markT, self.markG, self.fill, self.fire = 0.84, 1, if self.metal then 1 else 0, 0.95
		self.ironCF, self.dishCF, self.dishJump = stage.hook, stage.dish, 0
		self.melt, self.sDoor.x = 1, 112
	end
	if o.sulky then self.fire = 0.4 end
	if o.eager and not o.short then self.fire, self.ironT, self.metalT = 0.72, 0.42, 0.5 end
	self:say("act", self.act)
	table.insert(self.ev, { kind = "view", name = if o.quench then "quench" elseif o.short then "face" else "whole", seconds = o.blend or 0 })
	self.ev = self:step(0)
	return self
end

function Show:say(kind, name, o)
	local e = o or {}
	e.kind, e.name = kind, name
	table.insert(self.ev, e)
end
function Show:sound(name, vol, pitch, at) self:say("sound", name, { vol = vol, pitch = pitch, at = at }) end
-- a core colours the fire it is near
Show.TINT = { cold = "#8fc4ff", coiling = "#5fe0a8", wild = "#c8a4ff", light = "#fff0cf", hot = "#ffc24a", calm = "#f4e6ff" }
function Show:fx(name, at, n)
	local hot = name == "flame" or name == "blast" or name == "burst" or name == "magic"
	self:say("fx", name, { at = at, n = n, tint = if hot then Show.TINT[self.o.temper or ""] else nil })
end
function Show:view(name, seconds) self:say("view", name, { seconds = seconds }) end
function Show:go(act)
	self.act, self.at = act, 0
	self:say("act", act)
end

-- the grip: how far the wood is from the axis at z (wand units, + toward the pommel) and th (radians from straight up, toward +X). Table: ForgeGrip
function Show:gripR(z, th)
	local g = self.o.grip
	if not g then return 0.1 end
	local a, b = clamp((z + 0.24) / 0.04, 0, 11.999), clamp(((th or 0) + 1.3) / 0.36, 0, 9.999)
	local i, j = math.floor(a), math.floor(b)
	local r, q = g[i + 1], g[i + 2]
	return lerp(lerp(r[j + 1], r[j + 2], b - j), lerp(q[j + 1], q[j + 2], b - j), a - i)
end
-- where along the grip the wood is smoothest: a rune across a turned ring would look like a mistake
function Show:gripAt()
	if self.gripZ then return self.gripZ end
	local best, bz = 9, 0
	for i = -5, 3 do
		local z0, lo, hi, step, was = i * 0.03, 9, 0, 0, nil
		for j = -5, 5 do
			local r = self:gripR(z0 + j * Show.MARK * 0.1, 0.6)
			lo, hi = min(lo, r), max(hi, r)
			if was then step = max(step, abs(r - was)) end
			was = r
		end
		local cost = (hi - lo) + step * 2 + abs(z0) * 0.05
		if cost < best then best, bz = cost, z0 end
	end
	self.gripZ = bz
	return bz
end
-- a point of the rune (0..1 square, y down) on the curved top of the grip, as a frame whose Y looks out of the wood
Show.MARK = 0.3 -- side of the rune on the wand
function Show:onGrip(x, y, lift)
	local z = self:gripAt() - (x - 0.5) * Show.MARK
	local mean = self.gripMean
	if not mean then
		mean = 0
		for i = -2, 2 do mean += self:gripR(self:gripAt() + i * 0.06, 0.6) / 5 end
		mean = max(0.06, mean)
		self.gripMean = mean
	end
	local th = 0.62 + (y - 0.5) * Show.MARK * 0.9 / mean
	return CF(0, 0, z * self.S) * A(0, 0, -th) * CF(0, (self:gripR(z, th) + (lift or 0)) * self.S, 0)
end

function Show:pump(strength)
	if self.act ~= "stoke" then return 0 end
	strength = clamp(strength or 1, 0, 1)
	local gap = self.t - self.lastPump
	self.lastPump = self.t
	self.pumps += 1
	self.puffT, self.puffS = 0, strength
	if self.sulk > 0 then
		self:sound("creak", 0.5, 0.8)
		return 0
	end
	-- in time = a breath of about .45 to 1 s. Sooner and the leather has not filled
	local q = if gap > 5 then 0.8 elseif gap < 0.24 then 0 elseif gap < 0.45 then (gap - 0.24) / 0.21 * 0.8 elseif gap < 1.05 then 1 else 0.75
	self.hammer = if gap < 0.3 then self.hammer + 1 else max(0, self.hammer - 1)
	self.fire = min(1.12, self.fire + (if self.o.sulky then 0.115 else 0.15) * strength * q)
	local S, st = self.S, self.st
	self:sound("bellows", 0.7 * strength, 0.9 + 0.25 * self.fire)
	self:fx("spark", st.coals * CF(0.05 * S, 0.3 * S, -0.35 * S), math.floor(5 + 16 * strength * q * self.fire))
	self:fx("flame", st.coals * CF(0.05 * S, 0.22 * S, -0.3 * S), math.floor(4 + 8 * strength * q))
	self:say("rumble", "pump", { low = 0.15 + 0.25 * strength, high = 0.05, seconds = 0.12 })
	if self.hammer >= (if self.o.sulky then 2 else 3) then
		self.hammer, self.sulk = 0, 1.5
		self.fire = max(0.3, self.fire - 0.35)
		self:sound("cough", 0.9, 1)
		self:fx("soot", st.mouth, 16)
		self:say("shake", "sulk", { amount = 0.05, seconds = 0.3 })
		self:say("sulk", "sulk")
		self.sLean.v -= 1.2
	end
	return q
end
function Show:heat(x) self.forced = clamp(x, 0, 1) end
function Show:swallow() if self.act == "stoke" then self:startSwallow() end end
function Show:plunge() if self.act == "dunk" and not self.wet and self.at > 0.75 then self.wet = self.at end end
function Show:brand(p) self.brandWant = clamp(p, 0, 1) end

function Show:startSwallow()
	self:go("swallow")
	self:view("face", 0.45)
	self:sound("inhale", 0.9, 1)
end

local ACT = {}
local BRISK = { arrive = true, swallow = true, chew = true, hush = true, pour = true, cool = true }
-- the iron comes off its hook by itself, the dish hops up off the hearth, the door opens to let them in
function ACT.arrive(self, t, dt)
	local st, S = self.st, self.S
	self.doorWant = if t < 0.35 then 0 else 112
	if self:passed(0.35) then self:sound("door_open", 0.7, 1) self:fx("ember", st.mouth, 10) end
	local k = ease((t - 0.5) / 1.15)
	local a, b = st.hook, st.firePose
	local pos = a.Position:Lerp(b.Position, k) + V3(0, 0.55 * S * sin(k * pi), -1.5 * S * sin(k * pi))
	self.ironCF = CF(pos) * (a - a.Position):Lerp(b - b.Position, ease((t - 0.7) / 0.8)) * A(0, 0, sin(k * pi) * 0.5)
	if self:passed(0.45) then self:sound("iron_ring", 0.5, 1.2, a.Position) end
	if self:passed(1.62) then
		self:sound("coal", 0.7, 1)
		self:fx("ember", st.coals * CF(0.15 * S, 0.35 * S, -0.5 * S), 14)
	end
	local d = ease((t - 0.85) / 0.95)
	local da, db = st.dish, st.dishFire
	self.dishCF = CF(da.Position:Lerp(db.Position, d) + V3(0, 0.75 * S * sin(d * pi), -0.45 * S * sin(d * pi))) * (da - da.Position):Lerp(db - db.Position, d) * A(sin(d * pi * 2) * 0.16, 0, 0)
	self.dishJump = sin(d * pi)
	if self.metal and self:passed(0.85) then self:sound("clink", 0.5, 1) end
	if self.metal and self:passed(1.78) then self:sound("clink", 0.6, 0.8) end
	if self:passed(1.15) then self:view("stoke", 0.9) end
	if t >= 2.0 then self:go("stoke") end
end
function ACT.stoke(self, t, dt)
	local st, S = self.st, self.S
	self.doorWant = 112
	self.ironCF = st.firePose * CF(0, 0, 0)
	self.dishCF, self.dishJump = st.dishFire, 0
	self.sulk = max(0, self.sulk - dt)
	if self.forced then self.fire = toward(self.fire, 0.35 + 0.75 * self.forced, dt * 1.5) else self.fire = max(0.35, self.fire - dt * (0.05 + 0.05 * self.fire)) end
	local target = if self.forced then self.forced else clamp((self.fire - 0.3) / 0.6, 0, 1.05)
	self.ironT = toward(self.ironT, target, dt * (if target > self.ironT then 0.42 else 0.12))
	self.metalT = toward(self.metalT, target, dt * (if target > self.metalT then 0.34 else 0.1))
	if self.metal then
		if self.metalT > 0.5 then
			local was = self.melt
			self.melt = min(1, self.melt + dt * (self.metalT - 0.42) * 0.85)
			if was < 0.02 and self.melt >= 0.02 then self:view("melt", 0.9) end
			for i = 1, 4 do
				local at = 0.2 * i
				if was < at and self.melt >= at then
					self:sound("glug", 0.4, 0.9 + 0.12 * i)
					self:fx("spark", st.dishFire * CF(0, 0.2 * S, 0), 4)
				end
			end
			if was < 1 and self.melt >= 1 then self:say("melted", "melted") end
		end
	end
	if self.ironT >= 0.97 and (not self.metal or self.melt >= 1) then self.ripe = (self.ripe or 0) + dt else self.ripe = 0 end
	if self.ripe > 0.35 then self:startSwallow() end
end
-- iron, dish and all are sucked in and the door slams on them
function ACT.swallow(self, t, dt)
	local st, S = self.st, self.S
	local k = in3((t - 0.12) / 0.3)
	local wind = ease(t / 0.12) * (1 - k)
	self.ironCF = st.firePose * CF(0, (0.12 * wind - 1.75 * k) * S, 0)
	self.dishCF = st.dishFire * CF(0, 0, 0) + V3(0, 0.05 * k, 0.55 * k - 0.05 * wind) * S
	self.doorWant = 112
	self.fire = 1.1
	if t > 0.4 and t < 0.53 then self.doorShut = clamp((t - 0.4) / 0.13, 0, 1) end
	if self:passed(0.53) then
		self.doorShut = nil
		self.sDoor.x, self.sDoor.v = 0, 260
		self.doorWant = 0
		self:sound("door_slam", 1, 1)
		self:fx("burst", st.mouth, 24)
		self:say("shake", "slam", { amount = 0.16, seconds = 0.35 })
		self:say("rumble", "slam", { low = 0.8, high = 0.4, seconds = 0.2 })
		self.sLean.v += 1.6
		self.sHop.v += 1.2
	end
	if t > 0.53 then self.doorWant = 0 end
	self.gone = t > 0.44
	if t >= 0.8 then self:go("chew") end
end
-- five gulps, each bigger than the last. Rivets rattle, the damper spins, the flue coughs, light leaks round the door
function ACT.chew(self, t, dt)
	local st, S = self.st, self.S
	self.gone, self.doorWant = true, 0
	local beat = 0.29
	local last = clamp(self.o.gulps or 5, 1, 5) - 1
	local i = math.floor(t / beat)
	local amp = 0.35 + 0.65 * min(1, i / max(1, last))
	if i ~= self.gulp and i <= last then
		self.gulp = i
		self.sHop.v += 2.6 * amp
		self.sLean.v += (if i % 2 == 0 then 1 else -1) * 1.7 * amp
		self.sTurn = (if i % 2 == 0 then 1 else -1) * amp
		self.sDoor.v += 190 * amp
		self:sound("gulp", 0.5 + 0.4 * amp, 1.15 - 0.09 * i)
		self:sound("rattle", 0.5 * amp, 1)
		self:fx("puff", st.flue, 5 + 2 * i)
		self:fx("spark", st.mouth * CF(0, 0, 0), math.floor(4 + 7 * amp))
		self:say("shake", "gulp", { amount = 0.05 + 0.07 * amp, seconds = 0.22 })
		self:say("rumble", "gulp", { low = 0.3 + 0.4 * amp, high = 0.2, seconds = 0.12 })
	end
	self.jolt = 0.012 * amp
	self.spin = (self.spin or 0) + dt * 900 * amp
	self.fire = 1.15 + 0.25 * sin(t / beat * pi) ^ 2
	if t >= beat * (last + 1) + 0.05 then self:go("hush") end
end
-- nothing at all. It leans back. The fire goes low. One tick of cooling iron
function ACT.hush(self, t, dt)
	self.gone, self.doorWant, self.jolt = true, 0, 0
	self.fire = lerp(1.15, 0.3, ease(t / 0.35))
	self.leanWant = -7.5 * ease((t - 0.1) / 0.6)
	if self:passed(0.4) then self:sound("tick", 0.5, 1) end
	if self:passed(0.62) then self:view("spit", 0.25) self:sound("inhale", 0.5, 1.5) end
	if t >= 0.95 then
		self.leanWant = 0
		self:go("spit")
	end
end
-- ptoo
function ACT.spit(self, t, dt)
	local st, S = self.st, self.S
	if self:passed(0) then
		self.sDoor.x, self.sDoor.v = 0, 700
		self.sLean.v += 9
		self.sHop.v += 3
		self.fire = 1.5
		self:sound("ptoo", 1, 1)
		self:fx("ring", st.mouth, 30)
		self:fx("burst", st.mouth, 90)
		self:fx("blast", st.mouth, 26)
		self:fx("soot", st.flue, 14)
		self:say("shake", "spit", { amount = 0.32, seconds = 0.5 })
		self:say("rumble", "spit", { low = 1, high = 0.8, seconds = 0.3 })
	end
	self.doorWant = 112
	self.gone = false
	self.ironT, self.metalT = 1, 1
	self.fire = lerp(1.5, 0.85, ease(t / 0.9))
	self.flash = exp(-t * 9)
	local k = clamp(t / 0.95, 0, 1)
	local e = out3(k)
	local from = st.firePose * CF(0, -1.1 * S, 0)
	local pos = from.Position:Lerp(self.hang.Position, e) + V3(0, 1.05 * S * sin(e * pi) * (1 - 0.25 * e), -1.7 * S * sin(e * pi) * (1 - 0.35 * e))
	-- two somersaults, the second one lazier; the turn is about the middle of the iron, not its ring
	local mid = CF(0, -0.85 * S, 0)
	self.ironCF = CF(pos) * (from - from.Position):Lerp(self.hang - self.hang.Position, ease(k * 1.15)) * mid * A(-4 * pi * (1 - out3(k)) * 1, 0, 0) * mid:Inverse()
	self.trail = k < 0.9
	-- the brass follows, a beat late, higher, holding itself together by showing off
	local b = clamp((t - 0.1) / 1.05, 0, 1)
	local be = out3(b)
	self.blobP = st.mouth.Position:Lerp(self:blobHome(), be) + V3(-0.25 * S * sin(be * pi), 1.3 * S * sin(be * pi), -1.3 * S * sin(be * pi))
	self.blobOn = self.metal and t > 0.1
	self.blobStretch = 0.5 * (1 - b) + 0.25 * ring(t - 1.0, 16, 4)
	if self:passed(0.95) then
		self:sound("iron_ring", 0.6, 1)
		self:view(if self.o.trace then "trace" else "brand", 0.7)
	end
	if t >= 1.5 then self:go("ready") end
end
function Show:blobHome() return (self.st.rest * CF(-0.42 * self.S, 0.95 * self.S, -0.62 * self.S)).Position end
function Show:float()
	local t = self.t
	self.ironCF = CF(0, 0.03 * self.S * sin(t * 2.1), 0) * self.hang * A(0.02 * sin(t * 1.7), 0, 0.025 * sin(t * 1.3))
	self.blobP = self:blobHome() + V3(0.02 * sin(t * 1.9), 0.035 * sin(t * 2.6), 0) * self.S
	self.blobStretch = 0.1 * sin(t * 5.2)
	self.fire = toward(self.fire, 0.8, 0.004)
end
function ACT.ready(self, t, dt)
	self.gone, self.doorWant, self.trail = false, 112, false
	self:float()
	self.blobOn = self.metal
	if self.brandWant > 0 then self:go("brand") end
end
-- 0 .. .14 down, touch, .14 .. .86 press and trace, .86 .. 1 up
function ACT.brand(self, t, dt)
	local st, S = self.st, self.S
	self:float()
	local was = self.brandP
	self.brandP = toward(was, self.brandWant, dt * 2.2)
	local p = self.brandP
	local down = if p < 0.14 then in3(p / 0.14) elseif p > 0.86 then 1 - out3((p - 0.86) / 0.14) else 1
	local press = clamp((p - 0.14) / 0.72, 0, 1)
	local hover = if p < 0.14 then 0.07 * sin(p / 0.14 * pi) * (1 - p / 0.14) else 0
	local touch = self.headUp(0.62 * (1 - down) + hover - 0.004 * down, lerp(38, 15, down) + 2.2 * sin(press * 14) * down * (if press > 0 and press < 1 then 1 else 0), 0.05 * sin(press * 9) * down)
	self.ironCF = touch
	self.markG = max(self.markG, press)
	if was < 0.14 and p >= 0.14 then
		self:sound("brand", 1, 1)
		self:fx("spark", self:markWorld(), 30)
		self:fx("brandsmoke", self:markWorld(), 10)
		self:say("shake", "brand", { amount = 0.07, seconds = 0.25 })
		self:say("rumble", "brand", { low = 0.6, high = 0.5, seconds = 0.25 })
		self.sWand.v -= 0.5
	end
	self.pressing = p >= 0.14 and p < 0.88
	if self.pressing then
		self.markT = 1
		self.ironT = max(0.8, self.ironT - dt * 0.07)
	end
	if was < 0.86 and p >= 0.86 then
		self:sound("brand_off", 0.7, 1)
		self:fx("brandsmoke", self:markWorld(), 16)
	end
	if was < 0.9 and p >= 0.9 then self:view(if self.o.trace then "award" else "mark", 0.8) end
	if p >= 1 then
		self.pressing = false
		self:go(if self.metal then "pour" else "cool")
	end
end
-- the brass leans over, thinks about it, and runs into the burnt rune along the way it was traced
function ACT.pour(self, t, dt)
	local S = self.S
	self:float()
	self:quench(t)
	local lean = ease(t / 0.55)
	local f = clamp((t - 0.65) / 1.5, 0, 1)
	self.fill = max(self.fill, f)
	local spot = self:pathPoint(f)
	local over = CF(spot) + V3(0.0, 0.34 * S, 0.02 * S)
	self.blobP = self.blobP:Lerp(over.Position, lean)
	self.blobLeft = 1 - f
	self.blobStretch = 0.22 * sin(t * 7) * (1 - f)
	self.stream = if t > 0.6 and f < 1 then { from = self.blobP, to = spot } else nil
	self.markT = max(0.55, self.markT - dt * 0.12)
	if self:passed(0.62) then self:sound("pour", 0.8, 1) end
	if f > 0 and f < 1 and math.floor(t * 12) ~= self.tickP then
		self.tickP = math.floor(t * 12)
		self:fx("magic", CF(spot), 2)
	end
	if f >= 1 then
		self.blobOn, self.stream = false, nil
		self:go("cool")
	end
end
-- the iron takes itself to the bucket
function Show:quench(t)
	local st, S = self.st, self.S
	local k = ease(t / 0.8)
	local a = self.hang
	local b = CF(st.bucket.Position + V3(0, 2.15 * S, 0)) * A(0, 0.5, 0)
	local down = ease((t - 0.8) / 0.22) * 0.0 + (if t > 0.8 then min(1, ((t - 0.8) / 0.2) ^ 2) else 0)
	local up = ease((t - 1.7) / 0.5)
	local y = -0.75 * down * (1 - up)
	self.ironCF = CF(a.Position:Lerp(b.Position, k) + V3(0, 0.35 * S * sin(k * pi) + y * S, 0)) * (a - a.Position):Lerp(b - b.Position, k)
	if self:passed(1.0) then
		self:sound("quench", 0.9, 1, st.bucket.Position)
		self:fx("steam", CF(st.bucket.Position + V3(0, 0.8 * S, 0)), 34)
	end
	if t > 1.0 then self.ironT = max(0, self.ironT - 0.05) end
	if t > 2.2 then -- and home to its hook
		local h = ease((t - 2.2) / 0.9)
		self.ironCF = CF(b.Position:Lerp(st.hook.Position, h) + V3(0, 0.3 * S * sin(h * pi), -0.8 * S * sin(h * pi))) * (b - b.Position):Lerp(st.hook - st.hook.Position, h)
	end
end
function ACT.cool(self, t, dt)
	local before = if self.metal then 2.15 else 0
	self:quench(t + before)
	self.blobOn = false
	local hold = 0.28
	if self:passed(0.1) then
		self:sound("bloom", 0.9, 1)
		self:fx("magic", self:markWorld(), 14)
		self:say("rumble", "bloom", { low = 0.2, high = 0.5, seconds = 0.3 })
		self.sWandLift.v += if self.o.trace then 0.5 else 1.9
	end
	self.bloom = exp(-max(0, t - 0.1) * 3) * (if t > 0.1 then 1 else 0)
	self.markT = max(if self.o.keepHot then 0.76 else 0, if t < hold then self.markT else self.markT - dt * 0.34)
	self.wandRoll = 2 * pi * ease((t - 0.12) / 1.0)
	self.liftWant = (if self.o.trace then 0.1 else 0.34) * ease((t - 0.05) / 0.35) * (1 - ease((t - 0.95) / 0.45))
	if self:passed(1.42) then self:sound("wood_set", 0.6, 1) end
	-- cold at last, and then the rune answers once, by itself: it is awake
	self.pulse = if t > 2.35 and not self.o.keepHot then sin(clamp((t - 2.35) / 1.1, 0, 1) * pi) ^ 2 else 0
	if self:passed(2.4) then
		self:sound("bloom", 0.35, 0.5)
		self:say("rumble", "awake", { low = 0.05, high = 0.2, seconds = 0.3 })
	end
	if t >= 3.7 then self:go("done") end
end
function ACT.done(self) self.ironCF = self.st.hook end
-- the last beat: up off the stone, over the bucket, a breath, in. It screams, it steams, and it comes out gold
function ACT.dunk(self, t, dt)
	local st, S = self.st, self.S
	self.doorWant, self.ironCF, self.blobOn = 112, st.hook, false
	self.fire = toward(self.fire, 0.85, dt * 0.2)
	if not self.wet and t > (if self.o.wait then 60 else 1.6) then self.wet = t end
	local a = st.rest
	-- grip down, tip up, rune to the camera
	local turn = CFrame.Angles(0, pi - 0.62, 0) * A(pi / 2, 0, 0)
	local over = CF(st.bucket.Position + V3(0, 1.72 * S, 0)) * turn
	local k = ease(t / 0.75)
	local w = if self.wet then t - self.wet else -1
	local y = 0
	if w >= 0 then
		local wind = 0.14 * sin(clamp(w / 0.22, 0, 1) * pi) -- it is lifted a little first: a plunge needs a run-up
		local down = in3((w - 0.16) / 0.16)
		local up = ease((w - 1.35) / 0.55)
		y = wind - 1.18 * down * (1 - up) + 0.03 * ring(w - 1.9, 11, 4)
	else
		y = 0.02 * sin(t * 2.4)
	end
	local sway = 0.05 * ring(t - 0.7, 7, 2.2) + (if w > 0.32 and w < 1.3 then 0.02 * sin(w * 46) * (1.3 - w) else 0)
	self.wandAt = CF(a.Position:Lerp(over.Position, k) + V3(0, (0.55 * sin(k * pi) + y) * S, -0.35 * S * sin(k * pi))) * (a - a.Position):Lerp(over - over.Position, ease((t - 0.1) / 0.65)) * A(sway, 0, sway * 0.6)
	if self:passed(0.05) then self:sound("iron_ring", 0.25, 1.6) end
	self.steam = 0
	if w < 0 then
		self.markT = max(0.72, self.markT - dt * 0.02)
		return
	end
	local top = CF(st.bucket.Position + V3(0, 0.86 * S, 0))
	if not self.splashed and w >= 0.29 then
		self.splashed = true
		self:sound("quench", 1, 1, st.bucket.Position)
		self:fx("steam", top, 70)
		self:fx("drop", top, 60)
		self:say("shake", "quench", { amount = 0.09, seconds = 0.3 })
		self:say("rumble", "quench", { low = 0.5, high = 0.7, seconds = 0.45 })
	end
	if self.splashed then
		-- it loses its fire fast, then slowly: orange, blood, black; the brass under it comes up yellow
		self.markT = max(0, self.markT - dt * (0.25 + 1.5 * self.markT))
		self.steam = 78 * exp(-(w - 0.29) * 1.7)
	end
	if not self.out1 and w >= 1.5 then
		self.out1 = true
		self:fx("drop", top, 30)
		self:sound("glug", 0.5, 1.3)
	end
	self.drip = if w > 1.6 then 16 * exp(-(w - 1.6) * 1.4) else 0
	if not self.shone and w >= 2.1 then
		self.shone = true
		self:sound("bloom", 0.7, if self.metal then 1 else 0.7)
		self:fx("magic", self:markWorld(), 16)
	end
	self.pulse = if w > 2.1 then sin(clamp((w - 2.1) / 0.8, 0, 1) * pi) ^ 2 * 0.55 else 0
	if w >= 3.1 then
		self:say("quenched", "quenched")
		self:go("rest")
	end
end
function ACT.rest(self, t) self.ironCF, self.doorWant = self.st.hook, 112 end

function Show:passed(x) return self.at - self.dt <= x and self.at > x or (x == 0 and self.at - self.dt < 1e-6 and self.at > 0) end
function Show:pathPoint(f)
	local n = #self.path
	if n == 0 then return (self.wandCF or self.st.rest).Position end
	local i = clamp(math.floor(f * n) + 1, 1, n)
	local s = self.path[i]
	return ((self.wandCF or self.st.rest) * self:onGrip(s.a[1], s.a[2], 0.01)).Position
end
function Show:markWorld() return (self.wandCF or self.st.rest) * self:onGrip(0.5, 0.5, 0.02) end

-- the steady emitters: name of the effect, where, how many a second
function Show:flows()
	local st, S, f = self.st, self.S, self.out.flues
	local head = if self.out.iron then self.out.iron * CF(0, -1.55 * S, -0.2 * S) else st.mouth
	return {
		{ id = "flue", fx = "puff", at = st.flue, rate = f.flue },
		{ id = "ember", fx = "ember", at = st.coals * CF(0.05 * S, 0.3 * S, -0.35 * S), rate = f.ember },
		{ id = "brand", fx = "brandsmoke", at = self:markWorld(), rate = f.brand },
		{ id = "steam", fx = "steam", at = CF(st.bucket.Position + V3(0, 0.84 * S, 0)), rate = f.steam },
		{ id = "drip", fx = "drop", at = (self.wandCF or st.rest) * CF(0, 0, 0.36 * S) * A(-pi / 2, 0, 0), rate = f.drip },
		{ id = "sparkle", fx = "magic", at = self:markWorld(), rate = f.sparkle },
		{ id = "iron", fx = "spark", at = CF(head.Position), rate = f.iron },
		{ id = "blob", fx = "magic", at = CF(if self.out.blob then self.out.blob.p else st.mouth.Position), rate = f.blob },
	}
end

function Show:step(dt)
	if self.o.brisk and BRISK[self.act] then dt *= 1.4 end
	self.dt = dt
	self.t += dt
	self.at += dt
	self.jolt, self.pressing, self.stream, self.trail, self.bloom = 0, false, nil, false, 0
	self.leanWant, self.liftWant, self.flash = 0, 0, 0
	ACT[self.act](self, self.at, dt)
	local st, S, t, out = self.st, self.S, self.t, self.out
	-- the furnace stands on four little legs and moves like something with a will
	spring(self.sLean, self.leanWant, 190, 9, dt)
	spring(self.sHop, 0, 420, 13, dt)
	if self.sHop.x < 0 then
		self.sHop.x = 0
		self.sHop.v = -self.sHop.v * 0.3
	end
	local j = self.jolt
	out.body = CF(sin(t * 71) * j * S, max(0, self.sHop.x) * 0.55 * S + 0, cos(t * 83) * j * S) * A(-rad(self.sLean.x) * 1, (self.sTurn or 0) * rad(2.2) * exp(-self.at * 0.5) * (if self.act == "chew" then sin(self.at / 0.29 * pi) else 0), sin(t * 63) * j * 1.4)
	-- door: a spring with a stop at both ends, so that it can bang
	if self.doorShut then self.sDoor.x = 112 * (1 - in3(self.doorShut)) else spring(self.sDoor, self.doorWant, 120, 10.5, dt) end
	if self.sDoor.x < 0 then
		self.sDoor.x = 0
		self.sDoor.v = abs(self.sDoor.v) * 0.35
	elseif self.sDoor.x > 150 then
		self.sDoor.x = 150
		self.sDoor.v = -abs(self.sDoor.v) * 0.3
	end
	out.door = self.sDoor.x
	-- damper: SULK when low or cross, ROAR when blazing
	local dm = if self.sulk > 0 then -30 else lerp(-30, 30, clamp((self.fire - 0.35) / 0.6, 0, 1))
	spring(self.sDamper, dm, 90, 9, dt)
	out.damper = if self.act == "chew" then self.sDamper.x + 26 * sin(t * 38) else self.sDamper.x
	out.tray = 0.05 * abs(sin(t * 44)) * (if self.act == "chew" then 1 else 0)
	-- bellows: quick down, slow to fill. In the chew they are dragged along
	self.puffT += dt
	local pt, ps = self.puffT, self.puffS or 1
	out.bellows = 0.8 * ps * (if pt < 0.15 then out3(pt / 0.15) elseif pt < 0.21 then 1 else 1 - ease((pt - 0.21) / 0.36))
	if self.act == "swallow" then out.bellows = 0.7 * ease(self.at / 0.4) elseif self.act == "chew" then out.bellows = 0.35 + 0.3 * sin(self.at / 0.29 * pi) ^ 2 elseif self.act == "hush" then out.bellows = 0.35 * (1 - ease(self.at / 0.8)) end
	-- fire
	local gust = if pt < 0.5 then sin(pt / 0.5 * pi) * 0.3 * ps else 0
	out.coal = self.fire + gust
	out.fire = (0.25 + 0.95 * self.fire + 0.7 * gust) * (1 + 0.06 * sin(t * 13.1) + 0.05 * sin(t * 21.7 + 1)) * (1 + 1.6 * (self.flash or 0)) * (if out.door < 20 then 0.42 + 0.58 * out.door / 20 else 1)
	-- iron
	out.iron, out.ironT = self.ironCF, clamp(self.ironT, 0, 1)
	out.gone = self.gone == true
	-- dish, bits, pool
	out.dish = self.dishCF
	local after = self.act ~= "dunk" and self.act ~= "rest" and self.act ~= "arrive" and self.act ~= "stoke" and self.act ~= "swallow"
	out.dishOn = not after or self.act == "chew" or self.act == "hush"
	out.metalT = self.metalT
	local m = self.melt
	for i = 1, 4 do
		-- each piece goes in its own time: the thin ones first, the thimble last, bobbing once before it goes under
		local start = ({ 0.1, 0.0, 0.45, 0.25 })[i]
		local k = clamp((m - start) / 0.5, 0, 1)
		local bob = if i == 3 and k > 0 and k < 0.95 then 0.03 * sin(k * pi * 5) * (1 - k) else 0
		out.bits[i] = { on = self.metal and k < 0.995, sag = k, squash = 1 - 0.8 * k ^ 1.5, spread = 1 + 0.35 * sin(k * pi) - 0.55 * k ^ 4, y = (-0.055 * k + bob) * S, tip = k * (i % 2 == 0 and 0.9 or -0.7), hop = (self.dishJump or 0) * 0.09 * (1 + 0.5 * (i % 3)) * S, turn = (self.dishJump or 0) * (i * 0.9 - 2) }
	end
	out.pool = if self.metal and m > 0.01 then { r = lerp(0.04, 0.172, ease(m)) * S, h = lerp(0.012, 0.05, ease(m)) * S, y = lerp(0.072, 0.095, m) * S, wob = 0.03 * sin(t * 9) } else nil
	-- blob
	local br = 0.115 * S * (max(0, self.blobLeft or 1) ^ (1 / 3))
	out.blob = if self.blobOn and br > 0.01 then { p = self.blobP, r = br, stretch = self.blobStretch or 0, spin = t * 2.2 } else nil
	out.stream = self.stream
	-- wand
	spring(self.sWand, 0, 260, 16, dt)
	spring(self.sWandLift, self.liftWant, 130, 14, dt)
	self.wandCF = if self.wandAt then self.wandAt else CF(0, (max(-0.004, self.sWandLift.x) + self.sWand.x * 0.05) * S, 0) * st.rest * A(0, 0, self.wandRoll or 0)
	out.wand = self.wandCF
	-- rune
	out.mark = { depth = self.o.depth or 1, grow = self.markG, T = self.markT, fill = self.fill, bloom = self.bloom, pulse = self.pulse or 0, wet = if self.metal then self.fill else 0 }
	-- light of the hot thing itself: the iron's face, or the ball of brass when that is nearer the wood
	local hot = nil
	if not out.gone and out.ironT > 0.35 then hot = { p = (out.iron * CF(0, -1.62 * S, -0.35 * S)).Position, k = out.ironT ^ 2 } end
	if out.blob and (self.act == "pour" or not hot) then hot = { p = out.blob.p - V3(0, 0.05 * S, 0.1 * S), k = 0.55 + 0.45 * (self.blobLeft or 1) } end
	if self.act == "dunk" or self.act == "rest" then
		hot = { p = self:markWorld() * V3(0, 0.3 * S, 0.2 * S), k = (if self.splashed and not self.out1 then 0.12 else max(0.5, self.markT * 0.9)) + 0.3 * (self.pulse or 0) }
	end
	if self.act == "cool" or self.act == "done" then -- the furnace holds a light over its work, to be admired
		hot = { p = st.rest * V3(0.75 * S, 0.8 * S, -0.1 * S), k = 0.62 + self.bloom * 1.1 + 0.25 * (self.pulse or 0) }
	end
	if self.act == "arrive" or self.act == "stoke" or self.act == "swallow" then hot = nil end -- the coals outshine it
	out.hot = hot
	-- steady smoke and sparks: rates per second
	local f = out.flues
	f.flue = 2 + 9 * clamp(self.fire - 0.3, 0, 1)
	f.ember = if out.door > 40 then 3 + 14 * clamp(self.fire - 0.35, 0, 1) else 0
	f.brand = if self.pressing then 34 else (if self.markT > 0.5 and self.markG > 0.5 then 6 else 0)
	f.steam, f.drip = self.steam or 0, self.drip or 0
	f.sparkle = 70 * self.bloom
	f.iron = if self.trail then 60 else 0
	f.blob = if out.blob then (if self.act == "spit" then 40 else 5) else 0
	local ev = self.ev
	self.ev = {}
	return ev
end
return Show
