--!nonstrict
-- THE HAND GAMES OF THE BENCH, played with the hand itself over the long bench (world/Workroom). Owner: people chat, 30 Dec. Jamie, 15:08: "it should change as you level up to make it more engaging and cool
-- with much better made minigames, I like the carving but the rest are terrible". Carving is UI/BenchCarve still. Pure: rules and picture, no Roblox services, so tools/tests/away_craftplay can play it.
--   Play.level(data) → 1..8        handcart, bigger cart, wagon, wagon in town, tiny shop, ... grand emporium
--   Play.pick(id, level, job, played) → kind         which game this step is: what was put in the wand decides
--   Play.HEART, GRIP, SPELL        which task belongs to which core, handle and rune. Twelve of them live in Shared/CraftTasks
--   local g = Play.new(kind, { walk = CraftWalk, level, core, rune, handle, assist = 0..1, skill = 0..0.2, seed })
--   g:step(dt, inp) → events       inp = { u, v = where a finger or the mouse points on g.plane (nil with a stick), down, tap, sx, sy = the stick, press }
--   g:picture() → what to show, in CraftWalk's units:  cam, fov, right / left = { hand, x, pose? } or nil, wand, props[name] = { cf, scale }, extra = { {k, cf, size, color, neon, tr, model?} }, light = { p, color, b }
--   g.prompt = the one thing to do now     g.done, g:score() 0..1, g:progress() 0..1, g.t, g.hits, g.depth, g:jolt(a)
--   Play.HOLD[id], Play.EXIT[id](walk, kind)     when CraftWalk's own film stands still for the game, and where it goes on afterwards
--   g:worn(wandFrame) → extras that stay on the wand (cord, collar)
local Walk = require("./CraftWalk")
local U = Walk.util
local V3, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local clamp, sin, cos, pi, exp, max, min, floor, abs = math.clamp, math.sin, math.cos, math.pi, math.exp, math.max, math.min, math.floor, math.abs
local smooth, mix, OPEN, EASY = U.smooth, U.mix, U.OPEN, U.EASY
local X = Walk.X
local Play = {}

-- ── what you put in decides what you do ─────────────────────────────────────────────────────────────────────────
-- A core, a handle and a rune each have a task of their own, so whatever the shop unlocks next is something new to do. The bench adds its own: the iron with the second cart, poured silver with the second shop.
local HEART = { feather = "catch", none = "catch", whisker = "tug", unicorn = "weave", serpent = "charm", phoenix = "rebirth", dragon = "heart" }
local GRIP = { cord = "dip", resin = "amber", brass = "collar", carved = "spiral" }
local SPELL = { none = "candles", spark = "candles", mending = "mend", needle = "stitch", leaf = "grow", clover = "cups", grin = "birds", moon = "stars", crown = "surge" }
Play.HEART, Play.GRIP, Play.SPELL = HEART, GRIP, SPELL
Play.BENCH = { brand = 2, silver = 6, surge = 5 } -- from which bench on
local function hash(s) local h = 7 for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 1000003 end return h end
Play.hash = hash
-- job = { jobId, core, handle, rune }, played = { [kind] = how often }
function Play.pick(id, level, job, played)
	played = played or {}
	local function times(k) local n = played[k] return if n == true then 1 else n or 0 end
	local h = hash(tostring(job.jobId or "x") .. id)
	if id == "carve" then return "carve" end
	if id == "core" then
		for k, v in HEART do if string.sub(job.core or "none", 1, #k) == k then return v end end
		return "catch"
	elseif id == "bind" then
		local grip = GRIP[job.handle or "bare"]
		local mark = if (job.rune or "none") == "none" then nil elseif level >= 6 and (times("silver") == 0 or h % 3 ~= 0) then "silver" elseif level >= 2 then "brand" else nil
		if not grip or not mark then return grip or mark or "dip" end
		local a, b = times(grip), times(mark)
		return if a < b then grip elseif b < a then mark elseif h % 2 == 0 then grip else mark -- whichever they have done least
	end
	local own = SPELL[job.rune or "none"] or "candles"
	-- a strong heart in a good shop would rather fight: now and then it is the wand that chooses
	if level >= 5 and own ~= "surge" and (string.sub(job.core or "", 1, 6) == "dragon" or string.sub(job.core or "", 1, 7) == "phoenix") and h % 3 == 0 then return "surge" end
	return own
end
Play.level = require("./Luck").level

-- ── small tools ──────────────────────────────────────────────────────────────────────────────────────────────────
local G = {}
G.__index = G
local function rng(seed)
	local s = (seed * 48271 + 11) % 2147483647
	return function(a, b)
		s = (s * 48271) % 2147483647
		local r = s / 2147483647
		return if a then a + (b - a) * r else r
	end
end
local function rgb(h) return { tonumber(string.sub(h, 2, 3), 16) / 255, tonumber(string.sub(h, 4, 5), 16) / 255, tonumber(string.sub(h, 6, 7), 16) / 255 } end
local function lerpc(a, b, k) k = clamp(k, 0, 1) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
local BLACK, DULL, CHERRY, ORANGE, GOLD, WHITE = rgb("#2b2320"), rgb("#5a1408"), rgb("#c22a08"), rgb("#ff6a14"), rgb("#ffc25a"), rgb("#fff3d8")
local function hot(h) -- the colour of metal at heat 0..1.2
	if h < 0.25 then return lerpc(BLACK, DULL, h / 0.25) elseif h < 0.5 then return lerpc(DULL, CHERRY, (h - 0.25) / 0.25) elseif h < 0.75 then return lerpc(CHERRY, ORANGE, (h - 0.5) / 0.25) elseif h < 0.95 then return lerpc(ORANGE, GOLD, (h - 0.75) / 0.2) end
	return lerpc(GOLD, WHITE, (h - 0.95) / 0.2)
end
Play.hot = hot
local function near(a, b, dt, k) return a + (b - a) * (1 - exp(-dt * k)) end
local function look(e, t) return CFrame.lookAt(e, t) end
local function stick(a, b, up) -- a frame at a whose -Z runs to b
	return CFrame.lookAt(a, b, if abs((b - a).Unit.Y) > 0.95 then V3(0, 0, -1) else up or V3(0, 1, 0))
end
local function thread(list, a, b, r, color, o) -- a round piece between two points
	local d = b - a
	if d.Magnitude < 1e-4 then return end
	local q = { k = "cyl", cf = stick((a + b) / 2, b) * A(0, pi / 2, 0), size = V3(d.Magnitude + r * 0.6, r * 2, r * 2), color = color }
	if o then for k, v in o do q[k] = v end end
	table.insert(list, q)
end
local function ball(list, p, r, color, o)
	local q = { k = "ball", cf = CF(p), size = V3(r, r, r) * 2, color = color }
	if o then for k, v in o do q[k] = v end end
	table.insert(list, q)
end
local function base(kind, c, o)
	local self = o or {}
	self.kind, self.c, self.walk, self.level = kind, c, c.walk, 1 + math.floor(((c.level or 1) - 1) * 0.6) -- Jamie, 30 Dec: "make sure they're all just easy"
	self.t, self.done, self.hits, self.depth, self.failed, self.ev, self.prompt, self.x = 0, false, 0, nil, false, {}, "", 0.5
	self.r = rng((c.seed or 1) + #kind * 7)
	self.easy = clamp(0.35 + (c.assist or 0) * 0.45 + (c.skill or 0) * 1.5, 0, 0.9) -- 0 = as it is, towards 1 = kinder
	self.pace = (1 + 0.045 * (self.level - 1)) * (1 - 0.3 * self.easy)
	return self
end
function G:say(kind, o) o = o or {} o.kind = kind table.insert(self.ev, o) end
function G:take() local e = self.ev self.ev = {} return e end
function G:jolt() end
function G:worn() return {} end
-- the hand (or whatever the player leads) runs after the finger, or is pushed by the stick
function G:lead(dt, inp, speed, lo, hi)
	local p = self.plane
	if inp.u then self.goal = Vector2.new(inp.u, inp.v) else
		local s = Vector2.new(inp.sx or 0, inp.sy or 0)
		if s.Magnitude > 1 then s = s.Unit end
		self.goal += s * s.Magnitude ^ 0.4 * speed * dt
	end
	self.goal = Vector2.new(clamp(self.goal.X, lo.X, hi.X), clamp(self.goal.Y, lo.Y, hi.Y))
	local was = self.at
	self.at = was:Lerp(self.goal, 1 - exp(-dt * (if inp.u then 16 else 22)))
	self.hv = near(self.hv or 0, (self.at - was).Magnitude / max(dt, 1e-3), dt, 12)
	return p.o + p.x * self.at.X + p.y * self.at.Y
end
-- where a point of the screen (0..1 across, 0..1 down) falls on the game's plane, seen from the game's own eye
function G:screen(x, y, aspect)
	local h = math.tan(rad(self.fov) / 2)
	local d = self.cam:VectorToWorldSpace(V3((x * 2 - 1) * h * aspect, (1 - y * 2) * h, -1))
	local p = self.plane
	local n = p.x:Cross(p.y)
	local k = (p.o - self.cam.Position):Dot(n) / d:Dot(n)
	if k ~= k or k <= 0 or k > 99 then return 0, 0 end
	local q = self.cam.Position + d * k - p.o
	return q:Dot(p.x), q:Dot(p.y)
end
-- the eye slides from one place to the next
function G:eye(dt, e, t, fov)
	local w = CFrame.lookAt(e, t)
	if not self.cam then self.cam, self.fov = w, fov else
		local k = 1 - exp(-dt * 3.2)
		self.cam, self.fov = self.cam:Lerp(w, k), self.fov + (fov - self.fov) * k
	end
end

-- ═════════ THE CORE: it is alive. Catch it, feed it into the bore, and get your thumb over the hole ═════════
local WAYS = { feather = "drift", none = "still", whisker = "shy", unicorn = "shy", serpent = "swim", phoenix = "drift", dragon = "wild" }
local LONG = { core_plume = 1.5, core_feather = 1.85, core_hair = 1.75, core_string = 1.8, core_whisker = 1.68, core_scale = 1.58 }
local MODEL = { feather = "core_feather", none = "core_string", whisker = "core_whisker", unicorn = "core_hair", serpent = "core_scale", phoenix = "core_plume", dragon = "core_string" }
function Play.coreModel(id) for k, v in MODEL do if string.sub(id or "none", 1, #k) == k then return v end end return "core_plume" end
local function wayOf(id) for k, v in WAYS do if string.sub(id or "none", 1, #k) == k then return v end end return "drift" end
local Catch = setmetatable({}, G)
Catch.__index = Catch
local HOLE = V3(X[2] - 0.25, 3.46, -0.1) -- the end of the wand in the vice, its hole
local UPRIGHT = CF(HOLE.X, 3.04, HOLE.Z) * A(rad(-90), 0, 0)
local HANG = A(rad(-90), 0, 0) -- a core held by its quill end, head down
local FEEDS = CF(0.08, 0.08, 0) * U.FLIP * U.PINCH:Inverse() -- hand from the place between the finger tips, for a core that hangs like that
Play.TELL = {
	drift = "It rides the air your hand makes. Come up slowly.", shy = "It bolts from quick hands. Go gently, or wait for it.", swim = "It swims the same road round. Get there first.", wild = "It shivers before it jumps.", still = "It is a bit of string.",
}
function Catch.new(c)
	local self = setmetatable(base("catch", c), Catch)
	self.way = wayOf(c.core)
	self.model = Play.coreModel(c.core)
	self.len = LONG[self.model]
	self.tint = rgb(if c.color then c.color else "#ffb45a")
	self.plane = { o = V3(X[2] + 0.35, 3.3, 0.35), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 6.6, h = 3.9 }
	self.goal, self.at = Vector2.new(1.4, -1.3), Vector2.new(2.6, -2.4)
	self.Q, self.QV = V3(X[2] + 2.0, 0.7, 0.35), V3(0, 2.4, 0)
	self.H = self.plane.o + V3(2.6, -2.4, 0)
	self.phase, self.miss, self.kicks, self.rub, self.s0 = "catch", 0, 0, 0, self.r(0, 6)
	self.tell = Play.TELL[self.way]
	self.prompt = "{press} when it is between your fingers"
	self.depth, self.close, self.lean, self.flare, self.capAt = 0, 0, 0, 0, nil
	self.wait, self.dash = 0.6, nil
	self:eye(0, V3(X[2] + 0.35, 3.95, 6.6), V3(X[2] + 0.35, 3.25, 0), 44)
	return self
end
function Catch:reach() return (0.5 - 0.018 * self.level) * (1 + 0.5 * self.easy) end
function Catch:grab(wide)
	if self.phase ~= "catch" or (self.shut or 0) > 0 then return end
	self.shut = 0.42
	local d = (self.Q - self.H) * V3(1, 1, 0.3)
	if d.Magnitude < self:reach() * (wide or 1) then
		self.phase, self.tp, self.from = "carry", 0, self.H
		self.caughtIn = self.t
		self.prompt = "Got it"
		self:say("caught", { p = self.H, praise = if self.miss == 0 then "Caught!" else "Got it" })
	else
		self.miss += 1
		self.hits += 1
		self:say("missed", { p = self.H })
		local a = d.Magnitude > 0.05 and d.Unit or V3(1, 0, 0)
		if d.Magnitude < 2 then self.QV += V3(a.X, abs(a.Y) + 0.4, 0) * 5.5 self.s0 += 1.7 end
	end
end
function Catch:fly(dt, H)
	local t, p, C = self.t, self.pace, self.plane.o
	local d = self.Q - H
	local far = d.Magnitude
	local want
	if self.way == "drift" then
		want = C + V3(1.75 * sin(t * 0.55 * p + self.s0) + 0.3 * sin(t * 2.5), 1.0 * sin(t * 0.83 * p + 2 + self.s0), 0.2 * sin(t * 0.7))
		if far < 1.5 and far > 0.05 then self.QV += d.Unit * min(self.hv, 7) * dt * 2.1 * (1.5 - far) * (1 - self.easy) end
	elseif self.way == "shy" then
		want = self.perch or C + V3(1.2, 0.5, 0)
		if self.hv > 2.2 * (1 + self.easy) and far < 1.9 and (self.fled or 0) <= 0 then
			self.fled = 1.1
			local side = if H.X > C.X then -1 else 1
			self.perch = C + V3(side * self.r(0.7, 1.9), self.r(-0.8, 1.0), 0)
			self:say("bolt", { p = self.Q })
		elseif self.hv < 0.9 and far < 2.8 and (self.fled or 0) <= 0 then self.perch = want:Lerp(H, min(1, dt * 0.75)) end
		self.fled = max(0, (self.fled or 0) - dt)
		want += V3(0.1 * sin(t * 2.1), 0.14 * sin(t * 1.6 + 1), 0)
	elseif self.way == "swim" then
		local w = 0.95 * p
		want = C + V3(2.05 * sin(w * t + self.s0), 0.95 * sin(2 * w * t + 2 * self.s0), 0.25 * cos(w * t))
	elseif self.way == "wild" then
		self.wait -= dt
		if self.wait <= 0 then
			self.wait = max(0.62, 1.15 / p) * (1 + 0.6 * self.easy)
			local q
			for _ = 1, 6 do q = C + V3(self.r(-2, 2), self.r(-1.1, 1.15), 0) if (q - self.Q).Magnitude > 1.1 and (q - H).Magnitude > 0.9 then break end end
			self.perch = q
			self:say("dash", { p = self.Q })
		end
		want = (self.perch or C) + (if self.wait < 0.26 then V3(sin(t * 71), cos(t * 63), 0) * 0.06 else V3(0, 0, 0))
	else want = C + V3(0.9 + 0.1 * sin(t), 0.1 * sin(t * 1.4), 0) end
	local k = if self.way == "wild" then 90 elseif self.way == "shy" then (if (self.fled or 0) > 0 then 42 else 14) elseif self.way == "swim" then 40 else 13
	local damp = if self.way == "wild" then 15 elseif self.way == "swim" then 11 else 5.5
	self.QV += ((want - self.Q) * k - self.QV * damp) * dt
	self.Q += self.QV * dt
	self.Q = V3(clamp(self.Q.X, C.X - 2.5, C.X + 2.5), clamp(self.Q.Y, 0.5, C.Y + 1.6), self.Q.Z)
end
function Catch:plan() -- quiet, a warning, a flare; quicker and quicker
	local p = self.pace
	self.calm = self.r(1.25, 2.1) / p
	self.warnFor = (0.42 - 0.012 * self.level) * (1 + 0.6 * self.easy)
	self.flareFor = self.r(0.65, 0.95)
	self.beat = 0
end
function Catch:step(dt, inp)
	self.t += dt
	local t = self.t
	self.shut = max(0, (self.shut or 0) - dt)
	if self.phase == "catch" then
		if not inp.u then -- a stick slows as it comes up to it, if it is steered there: a thumb that is a little behind flew past it for ever, seventeen times in twenty-six seconds
			local to = Vector2.new(self.Q.X - self.H.X, self.Q.Y - self.H.Y)
			if to.Magnitude < 1.3 and to.X * (inp.sx or 0) + to.Y * (inp.sy or 0) > 0 then
				local k = 0.3 + 0.7 * to.Magnitude / 1.3
				inp = { sx = (inp.sx or 0) * k, sy = (inp.sy or 0) * k, press = inp.press }
			end
		end
		self.H = self:lead(dt, inp, 4.6, Vector2.new(-2.9, -1.8), Vector2.new(2.9, 1.7))
		self:fly(dt, self.H)
		if inp.press then self:grab() end
		if inp.tap then self.snatch = 0.14 end -- a finger taps where it wants the hand: the hand darts there and closes
		if self.snatch then
			self.snatch -= dt
			if self.snatch <= 0 then self.snatch = nil self:grab(1.35) end
		end
		local d = (self.Q - self.H).Magnitude
		self.close = near(self.close, if self.shut > 0 then 1 else 0.5 * smooth((1.3 - d) / 0.9), dt, 16)
		self:eye(dt, V3(X[2] + 0.35, 3.95, 6.6), V3(X[2] + 0.35, 3.25, 0), 44)
		if t > 26 then self.miss += 1 self.H = self.Q self.shut = 0 self:grab(9) end -- it gets bored before you do
	elseif self.phase == "carry" then
		self.tp += dt
		self.close = near(self.close, 1, dt, 18)
		local k = smooth(self.tp / 0.8)
		self.H = self.from:Lerp(HOLE + V3(0, self.len, 0.02), k) + V3(0, 0.25 * sin(k * pi), 0.15 * sin(k * pi))
		self.Q = self.H
		self:eye(dt, V3(HOLE.X - 0.1, 4.95, 5.0), V3(HOLE.X + 0.25, 4.05, 0), 42)
		if self.tp > 0.85 then
			self.phase = "feed"
			self.prompt = "Pull it down. Stop dead when it flares"
			self.tell = nil
			self:plan()
			self:say("feed", {})
		end
	elseif self.phase == "feed" then
		if inp.down and not self.held then
			local v = inp.v or 0
			self.held = if self.held0 and v < self.held0 - 0.25 then self.held0 else v -- lifted when it flared and put down again in the same place: it goes on pulling. It had to be dragged further down each time, and a phone has an end
			self.held0 = self.held
		elseif not inp.down then self.held = nil end
		local push = if inp.u then (if self.held then clamp((self.held - inp.v) / 1.0, 0, 1) else 0) else clamp(-(inp.sy or 0) * 1.15, 0, 1)
		local side = if inp.u then (if self.held then clamp((inp.u - (self.side0 or inp.u)) / 1.0, -1, 1) else 0) else (inp.sx or 0)
		if inp.u and self.held and not self.side0 then self.side0 = inp.u elseif not self.held then self.side0 = nil end
		self.beat += dt
		local warnAt, flareAt = self.calm, self.calm + self.warnFor
		local state = if self.beat < warnAt then "calm" elseif self.beat < flareAt then "warn" else "flare"
		if state ~= self.state then
			self.state = state
			if state == "warn" then self:say("warn", { p = self.H }) elseif state == "flare" then self:say("flare", { p = self.H }) self.grace = 0.15 + 0.3 * self.easy end
		end
		self.flare = near(self.flare, if state == "flare" then 1 elseif state == "warn" then 0.45 else 0, dt, 14)
		if state == "flare" and self.beat > flareAt + self.flareFor then self:plan() end
		self.numb = max(0, (self.numb or 0) - dt)
		local rate = 0.34 * push * (if state == "warn" then 1.9 else 1) -- it runs best just before it flares: who dares to pull on...
		if state == "warn" and push > 0.3 then self.dare = (self.dare or 0) + dt end
		if state == "calm" then self.dare, self.dared = 0, false end
		if state == "flare" then
			self.grace -= dt
			if not self.dared and push <= 0.3 and self.numb <= 0 and (self.dare or 0) > self.warnFor * 0.7 then -- ...and lets go in the very last moment
				self.dared = true
				self.brave = (self.brave or 0) + 1
				self:say("curl", { p = self.H, pitch = 0.9 + 0.12 * self.brave, praise = ({ "Brave", "Nerves of steel" })[min(2, self.brave)] })
			end
			if push > 0.3 and self.numb <= 0 and self.grace <= 0 then
				self.kicks += 1
				self.hits += 1
				self.numb = 0.55
				self.back = 0.17
				self:say("kick", { p = self.H })
			end
			rate *= 0.12
		end
		if self.level >= 7 then -- a wild heart pulls sideways: lean against it
			self.leanV = near(self.leanV or 0, 1.1 * sin(t * 1.7 + self.s0) + 0.6 * sin(t * 2.9), dt, 3)
			self.lean = clamp(self.lean + (self.leanV * 0.9 + side * 2.6) * dt, -1, 1)
			if abs(self.lean) > 0.62 then rate *= 0.25 self.rub += dt self.prompt = "It pulls sideways: lean against it" else self.prompt = "Pull it down. Stop dead when it flares" end
		end
		if self.numb > 0 then rate = 0 end
		if (self.back or 0) > 0 then local q = min(self.back, dt * 0.7) self.back -= q self.depth = max(0, self.depth - q) end
		self.fed = (self.fed or 0) + dt
		if self.fed > 20 then rate = max(rate, 0.13) self.kicks += 0.15 * dt end -- it gets tired of waiting and goes in by itself, badly: this was the only game without an end for whoever did not find out how
		self.depth = min(1, self.depth + rate * dt)
		self.push = near(self.push or 0, push, dt, 14)
		self.H = HOLE + V3(0.05 * self.lean, self.len * (1 - self.depth) + 0.02, 0.02)
		self:eye(dt, V3(HOLE.X - 0.5, 4.8 - 0.4 * self.depth, 4.3 - 0.7 * self.depth), V3(HOLE.X + 0.18, 4.1 - 0.45 * self.depth, 0), 35)
		if self.depth >= 1 then
			self.phase, self.tp, self.bounce = "cap", 0, 0
			self.rise = max(0.62, 1.12 / self.pace)
			self.prompt = "{press} as the glow reaches the top"
			self.flare = 0
			self:say("in", { p = HOLE })
		end
	elseif self.phase == "cap" then
		self.tp += dt
		self:eye(dt, V3(HOLE.X - 1.35, 4.15, 4.3), V3(HOLE.X + 0.2, 2.75, 0), 42)
		if not self.capAt then
			-- down to the tip, a breath, and up again as fast as it can
			local down, wait = 0.75, 0.25
			local u = self.tp - down - wait
			self.glow = if self.tp < down then 0.42 - 3.1 * smooth(self.tp / down) elseif u < 0 then -2.68 else -2.68 + 3.1 * min((u / self.rise) ^ 1.25, 1.12)
			local off = u - self.rise - 0.14 * self.bounce -- each time it gets away it is a little more patient with a late hand
			local w = 0.075 * (1 + 0.8 * self.easy)
			if u > 0.12 and (inp.press or inp.tap) then
				local e = abs(off)
				self.cap = if e < w then 1 elseif e < w * 2.4 then 0.8 elseif e < w * 4.5 then 0.55 else 0.3
				self.capAt = t
				self:say("cap", { p = HOLE, grade = self.cap, praise = if self.cap == 1 then "Perfect" elseif self.cap >= 0.8 then "Sealed" else "Sealed. Just" })
			elseif off > 0.34 then
				self.bounce += 1
				self:say("escape", { p = HOLE })
				self.kicks += 0.5
				if self.bounce >= 3 then self.cap, self.capAt = 0.1, t self:say("cap", { p = HOLE, grade = 0.1 }) end
				self.tp = 0
			end
		elseif t > self.capAt + 0.95 then self.done = true end
	end
	return self:take()
end
function Catch:score()
	if self.phase == "catch" then return 0 end
	local a = clamp(1 - 0.13 * self.miss - max(0, (self.caughtIn or 20) - 9) / 40, 0.15, 1)
	local b = clamp(1 - 0.15 * self.kicks - 0.05 * self.rub, 0.1, 1)
	return clamp(0.33 * a + 0.42 * b * (if self.phase == "feed" then self.depth else 1) + 0.25 * (self.cap or 0), 0, 1)
end
function Catch:progress() return if self.phase == "catch" then min(0.28, self.t * 0.02) elseif self.phase == "carry" then 0.3 elseif self.phase == "feed" then 0.3 + 0.5 * self.depth else 0.8 + (if self.capAt then 0.2 else 0) end
function Catch:picture()
	local o = { cam = self.cam, fov = self.fov, wand = UPRIGHT, props = {}, extra = {} }
	local t, e = self.t, o.extra
	local held = self.phase ~= "catch"
	local body
	if not held then
		-- it trails behind itself as it flies
		local v = self.QV
		local up = (V3(0, 1, 0) + V3(v.X, max(v.Y, -1.2) * 0.4, 0) * (if self.way == "wild" or self.way == "swim" then 0.32 else 0.2)).Unit
		local x = up:Cross(V3(0, 0, 1)).Unit
		body = CFrame.fromMatrix(self.Q, x, up:Cross(-x).Unit * -1, up)
		body = CFrame.fromMatrix(self.Q, x, up:Cross(x), up) * A(0, 0, 0.7 * sin(t * 1.9) + (if self.way == "drift" then 0.5 * sin(t * 1.1) else 0)) * CF(0, 0, -self.len)
	else
		local shake = self.flare * 0.05
		body = CF(self.H) * HANG * A(0.05 * sin(t * 2.3) + shake * sin(t * 47), 0.05 * sin(t * 1.7) + shake * cos(t * 53) - 0.35 * (self.lean or 0), 0.25 * sin(t * 0.9)) * CF(0, 0, -self.len)
	end
	if self.phase == "feed" then
		local k = max(1 - self.depth, 0.001)
		body = CF(self.H) * HANG * A(0.03 * self.flare * sin(t * 47), 0.03 * self.flare * cos(t * 53) - 0.3 * self.lean * k, 0.25 * sin(t * 0.9)) * CF(0, 0, -self.len * k)
		local thin = 1 - 0.3 * smooth(self.depth * 3)
		o.props.plume = { cf = body, scale = V3(thin, thin, k) }
	elseif self.phase ~= "cap" then o.props.plume = { cf = body } end
	-- the light of it
	local tint = lerpc(self.tint, WHITE, 0.25 + 0.6 * self.flare)
	local pulse = 0.85 + 0.15 * sin(t * 6)
	if self.phase ~= "cap" then
		local p = if held then self.H else self.Q
		ball(e, p, 0.05 + 0.02 * self.flare, tint, { neon = true })
		ball(e, p, (0.13 + 0.3 * self.flare) * pulse, tint, { neon = true, tr = 0.82 - 0.12 * self.flare })
		if self.flare > 0.6 then ball(e, p, 0.62 * pulse, tint, { neon = true, tr = 0.93 }) end
		if self.c.bright and not held then ball(e, p - V3(0, 0, 0.25), 0.62 + 0.06 * pulse, WHITE, { neon = true, tr = 0.9 }) end -- the first time: one must see at once what is meant
		o.light = { p = p + V3(0, 0, 0.4), color = if self.c.bright then lerpc(tint, WHITE, 0.5) else tint, b = (if self.c.bright then 3 else 1.2) + 3.2 * self.flare }
	end
	local hx, hand
	if self.phase == "cap" then
		local g = self.glow or 0.42
		local on = self.capAt == nil or self.t < self.capAt + 0.3
		if on then
			Play.lit(e, (0.42 - min(g, 0.4)) / 3.1, tint) -- the light runs inside the wood
			if g > 0.42 then ball(e, HOLE + V3(0, (g - 0.42) * 1.4, 0), 0.16, WHITE, { neon = true, tr = 0.2 }) end
			o.light = { p = (UPRIGHT * CF(0, 0.3, g)).Position + V3(0, 0, 0.5), color = tint, b = 3.4 }
		end
		if self.capAt then -- sealed: it runs once down the whole wand and back into itself, and a ring goes out from under the finger
			local s1 = self.t - self.capAt - 0.1
			if s1 > 0 and s1 < 0.8 then Play.lit(e, smooth(s1 / 0.7), lerpc(tint, WHITE, 0.3)) o.light = { p = (UPRIGHT * CF(0, 0.3, 0.42 - 3.1 * smooth(s1 / 0.7))).Position + V3(0, 0, 0.5), color = tint, b = 3.6 * (1 - s1 / 0.8) + 0.6 } end
			if s1 > 0 and s1 < 0.5 then for i = 0, 17 do local a = i / 18 * 2 * pi local r = 0.12 + 1.1 * s1 ball(e, HOLE + V3(cos(a) * r, 0.03, sin(a) * r), 0.026 * (1 - s1 / 0.5), lerpc(WHITE, tint, s1 * 2), { neon = true, tr = 0.1 }) end end
		end
		-- the ring round the hole says when
		local r = 0.3 + (if self.capAt then 0 else 0.03 * sin(t * 8))
		if not self.capAt then for i = 0, 11 do ball(e, HOLE + V3(cos(i * pi / 6) * r, 0.02, sin(i * pi / 6) * r), 0.018, GOLD, { neon = true, tr = 0.25 }) end end
		-- as anybody would: one finger on top, the back of the hand up, the others tucked away; down it goes, stays a moment and gives a little
		local press = { { 0, 0.3, 0.2, 0.15 }, { 0.03, 0.3, 0.35, 0.2 }, { 0, 0.75, 0.85, 0.4 }, { -0.02, 1, 1.05, 0.5 }, { -0.06, 1.1, 1.05, 0.5 } }
		local since = if self.capAt then self.t - self.capAt else 0
		local up = if self.capAt then 0.45 * (1 - smooth(since / 0.07)) + 0.16 * smooth((since - 0.22) / 0.22) * (1 - 0.35 * smooth((since - 0.44) / 0.25)) else 0.45 + 0.03 * sin(t * 3)
		hand = CF(0, up, 0) * U.fingerOn(2, press, HOLE + V3(0.02, 0.02, 0.02), V3(0.75, -1, 0), V3(-0.64, 0, -0.77))
		hx = press
		self.handWas = self.handWas or hand
		self.handWas = self.handWas:Lerp(hand, if self.capAt then 0.75 else 0.2)
		hand = self.handWas
	else
		local sway = if held then 0 else clamp((self.goal.X - self.at.X) * -0.22, -0.4, 0.4)
		-- it goes down in small pulls, the wrist gives and gathers; high up it is bent, down by the wood it is straight. About the finger tips, so the feather does not slip
		local high = clamp((self.H.Y - HOLE.Y) / 1.6, 0, 1)
		local fall = clamp(((self.yWas or self.H.Y) - self.H.Y) * 60, 0, 1.2)
		self.yWas = self.H.Y
		self.work = (self.work or 0) + (fall - (self.work or 0)) * 0.12
		self.beatAt = (self.beatAt or 0) + 0.055 + 0.16 * self.work
		local pull = if held then sin(self.beatAt) * (0.03 + 0.17 * min(self.work, 1)) else 0
		hand = CF(self.H) * A(0.12 * pull + 0.05 * sin(t * 1.1), 0, sway + (if held then 0.3 * (high - 0.45) + pull else 0.05 * sin(t * 1.6))) * HANG * FEEDS
		hx = mix(OPEN, self.walk.g.quill.x, self.close)
		local down = 1 - smooth(clamp((self.H.Y - HOLE.Y - 0.1) / 0.9, 0, 1)) -- close to the wood the two small fingers are held out of its way
		if down > 0 then hx = { hx[1], hx[2], hx[3], { hx[4][1], hx[4][2] - 0.3 * down, hx[4][3] - 0.3 * down, hx[4][4] }, { hx[5][1], hx[5][2] - 0.6 * down, hx[5][3] - 0.45 * down, hx[5][4] } } end
		self.handWas = hand
	end
	o.right = { hand = hand, x = hx }
	o.arm = V3(2.6, 0.7, -2.2)
	return o
end

local X2 = X[3]
local ONREST = CFrame.lookAt(V3(X2 + 0.36, 0.545, 1.0), V3(X2 - 2, 0.5, 1.0))
-- ═════════ THE IRON: blow up the fire, set it down true, lift it in time ═════════
local Brand = setmetatable({}, G)
Brand.__index = Brand
local FIRE = CF(X2 - 0.15, 1.37, -1.8) * A(0, pi, 0) * A(rad(-118), 0, 0) * A(0, rad(176), 0) * CF(0, 1.62, 0)
local IF = CFrame.fromMatrix(V3(0, 0, 0), V3(1, 0, 0), V3(0, 0, 1), V3(0, -1, 0)) * A(0, rad(180), 0) * CF(0, 0.4, 0)
local MARK = (ONREST * CF(0, 0.118, -0.2)).Position
local HEAD = V3(-0.78, 0, -0.62).Unit -- the handle comes in from the right, so the hand stands beside the work and not in front of the eye
local function iron(h, tip, off)
	local y = -HEAD
	local z = V3(0, 1, 0)
	return CF(MARK + (off or V3(0, 0, 0)) + V3(0, h, 0)) * A(rad(tip or 0), 0, 0) * CFrame.fromMatrix(V3(0, 0, 0), y:Cross(z), y, z) * CF(0, 1.62, 0.235)
end
function Brand.new(c)
	local self = setmetatable(base("brand", c), Brand)
	self.plane = { o = MARK, x = V3(1, 0, 0), y = V3(0, 0.55, -0.83), w = 2.6, h = 1.5 }
	self.phase, self.heat, self.blow, self.soak, self.over = "heat", 0.34, 0, 0, 0
	self.prompt = "{press} to work the bellows. Get it golden, and keep it there"
	self.goal = Vector2.new(self.r(0.45, 0.7), self.r(-0.35, 0.3))
	self.at = self.goal
	self.need = 1.5 + 0.1 * self.level
	self:eye(0, V3(X2 - 0.05, 2.75, 2.7), V3(X2 - 0.1, 1.25, -1.9), 38)
	self.cool = 0
	return self
end
Brand.LO, Brand.HI = 0.76, 1.0
function Brand:step(dt, inp)
	self.t += dt
	local lo, hi = Brand.LO - 0.06 * self.easy, Brand.HI + 0.05 * self.easy
	if self.phase == "heat" then
		if inp.press or inp.tap then self.blow = min(1.5, self.blow + 0.75) self:say("puff", {}) end -- while the iron is dark the air does twice as much: whoever pressed less than three times a second never got it golden and stood there for 24 seconds (2 Jan)
		self.blow = max(0, self.blow - dt * 2.3)
		self.heat = clamp(self.heat + ((if self.heat < lo + 0.04 then 1.1 else 0.5) * self.blow * self.pace - 0.17 * self.pace * (0.4 + self.heat)) * dt, 0.15, 1.25)
		local ok = self.heat > lo and self.heat < hi
		if ok then self.soak += dt / self.need elseif self.heat >= hi then
			self.over += dt
			self.soak += 0.35 * dt / self.need -- too hot, but hot: it gets there, and is the worse for it (self.over). Nobody stands at the bellows for ever
			self.spit = (self.spit or 0) - dt
			if self.spit <= 0 then self.spit = 0.35 self:say("spit", {}) end
		end
		if ok ~= self.wasOk then self.wasOk = ok if ok then self:say("golden", {}) end end
		self:eye(dt, V3(X2 - 0.05, 2.75, 2.7), V3(X2 - 0.1, 1.25, -1.9), 38)
		if self.soak >= 1 or self.t > 16 then
			self.phase, self.tp, self.heatAt = "carry", 0, self.t
			self.prompt = "Out it comes"
			self:say("drawn", { praise = if self.over < 0.4 then "White gold" else nil })
		end
	elseif self.phase == "carry" then
		self.tp += dt
		self.heat = max(0.9, self.heat)
		self:eye(dt, V3(X2 + 0.1, 3.0, 3.9), MARK + V3(0.42, 0.2, 0), 36)
		if self.tp > 1.5 then
			self.phase, self.tp = "aim", 0
			self.prompt = "{press} when it is over the ring"
		end
	elseif self.phase == "aim" then
		self.tp += dt
		self:lead(dt, inp, 1.15, Vector2.new(-0.9, -0.6), Vector2.new(0.95, 0.6))
		self.heat = max(0.45, self.heat - 0.045 * self.pace * dt)
		local sh = (0.05 + 0.006 * self.level) * (1 - self.easy)
		self.wob = Vector2.new(sin(self.t * 2.3) + 0.6 * sin(self.t * 3.9 + 1), cos(self.t * 1.9) + 0.5 * sin(self.t * 4.4)) * sh
		self:eye(dt, V3(X2 + 0.05, 2.75, 3.6), MARK + V3(0.38, 0.1, 0), 34)
		if (self.tp > 0.3 and (inp.press or inp.tap == true and not inp.u)) or self.tp > 14 or (inp.tap and inp.u and (inp.mouse or self.touched)) then
			self.off = self.at + self.wob
			self.err = self.off.Magnitude
			self.phase, self.tp, self.burn = "burn", 0, 0
			self.prompt = "{press} to lift, when the ring burns gold"
			self:say("down", { p = MARK, praise = if self.err < 0.07 then "Dead centre" else nil })
		end
		if inp.tap and inp.u then self.touched = true end
	elseif self.phase == "burn" then
		self.tp += dt
		self.burn += dt * 0.42 * self.pace * (0.55 + 0.5 * self.heat)
		if self.tp > 0.35 and (inp.press or inp.tap) or self.burn > 1.45 then
			local e = abs(self.burn - 1) / (1 + self.easy)
			self.lift = if e < 0.07 then 1 elseif e < 0.16 then 0.85 elseif e < 0.3 then 0.6 else 0.25
			self.scorch = self.burn > 1.16
			self.phase, self.tp = "up", 0
			self:say("up", { p = MARK, grade = self.lift, praise = if self.lift == 1 then "Perfect" elseif self.burn < 0.9 then "A bit pale" elseif self.scorch then "Scorched it" else "Good and clear" })
			if self.scorch then self.hits += 1 end
		end
		self:eye(dt, V3(X2, 2.5, 3.3), MARK + V3(0.32, 0.06, 0), 32)
	else -- the iron is lifted away, and there it is: burnt in, still glowing. Time to look at it
		self.tp += dt
		self.prompt = ""
		self:eye(dt, V3(X2 - 0.05, 2.0, 2.7), MARK + V3(0.02, 0, 0), 27)
		if self.tp > 1.7 then self.done = true end
	end
	return self:take()
end
function Brand:score()
	local a = clamp(1 - max(0, (self.heatAt or self.t) - 8) / 26 - 0.12 * self.over, 0.2, 1) * (if self.heatAt then 1 else self.soak)
	local b = if self.err then clamp(1.08 - self.err * 1.9, 0.1, 1) else 0
	return clamp(0.28 * a + 0.32 * b + 0.4 * (self.lift or 0), 0, 1)
end
function Brand:progress() return if self.phase == "heat" then 0.35 * self.soak elseif self.phase == "carry" then 0.38 elseif self.phase == "aim" then 0.45 elseif self.phase == "burn" then 0.5 + 0.35 * min(1, self.burn) else 1 end
function Brand:picture()
	local o = { cam = self.cam, fov = self.fov, wand = ONREST, props = {}, extra = {}, blow = self.blow, heat = min(1, self.heat) }
	local e, t = o.extra, self.t
	local cf
	if self.phase == "heat" then
		cf = FIRE * CF(0, 0.012 * sin(t * 3) * self.blow, 0)
		-- how golden it is, told by a little ring of embers round the iron's head that fills as it soaks
		local c = FIRE * CF(0, -1.62, 0)
		local ok = self.heat > Brand.LO and self.heat < Brand.HI
		for i = 0, 15 do
			local a = i / 16 * 2 * pi - pi / 2
			local on = i / 16 < self.soak
			local p = c.Position + V3(cos(a) * 0.62, sin(a) * 0.62 + 0.05, 0.35)
			ball(e, p, if on then 0.042 else 0.026, if on then GOLD else hot(self.heat * 0.8), { neon = true, tr = if on then 0 else 0.35 })
		end
		o.light = { p = c.Position + V3(0, 0.3, 0.1), color = hot(clamp(self.heat, 0.5, 0.85)), b = 0.2 + 0.55 * self.heat + (if ok then 0.25 else 0) }
	else
		local up = iron(0.62 + 0.02 * sin(t * 2), 9, V3(0, 0, 0))
		if self.phase == "carry" then
			local k = smooth(self.tp / 1.45)
			local to = self.plane.x * self.at.X + V3(0, 0, -self.at.Y)
			cf = FIRE:Lerp(iron(0.62, 9, to), k) + V3(0.45 * sin(k * pi), 0.35 * sin(k * pi), 0.5 * sin(k * pi))
		else
			local at = if self.phase == "aim" then self.at + (self.wob or Vector2.zero) else self.off
			local to = V3(at.X, 0, -at.Y)
			if self.phase == "aim" then cf = iron(0.42 + 0.02 * sin(t * 2), 6, to)
			elseif self.phase == "burn" then cf = iron(0.42 * (1 - smooth(self.tp / 0.16)) - 0.008 + 0.004 * sin(t * 30), 0.7 * sin(t * 3), to)
			else local k = smooth(self.tp / 0.7) cf = iron(0.75 * k, 14 * k, to + V3(0.7, 0, 0.1) * smooth((self.tp - 0.15) / 0.9)) end
		end
		-- the chalk ring on the grip: where it has to go
		if self.phase == "up" then
			local k = clamp((self.burn or 1) - 0.1, 0, 1)
			o.rune, o.runeHot = 1, k * (1 - 0.45 * smooth(self.tp / 1.7)) * (if self.scorch then 0.6 else 1)
			for i = 1, 7 do -- the last sparks run round the cut and go out
				local q = (self.tp * 1.1 + i * 0.37) % 1
				if self.tp < 1.3 then ball(e, MARK + V3(0.2 * sin(i * 7), 0.03 + 0.3 * q, 0.1 * cos(i * 5)), 0.013 * (1 - q) + 0.003, lerpc(GOLD, ORANGE, q), { neon = true, tr = 0.1 + 0.8 * q }) end
			end
		end
		if self.phase ~= "carry" and self.phase ~= "up" or self.phase == "carry" and self.tp > 0.8 then
			local g = if self.phase == "aim" then clamp(1 - (self.at + (self.wob or Vector2.zero)).Magnitude * 2.5, 0, 1) else 1
			local burn = self.burn or 0
			local col = if self.phase == "burn" or self.phase == "up" then (if burn < 1 then hot(0.3 + 0.62 * burn) elseif burn < 1.12 then GOLD else lerpc(GOLD, BLACK, (burn - 1.12) * 5)) else lerpc(rgb("#e8e2d4"), GOLD, g)
			for i = 0, 21 do -- drawn round the grip, on the wood itself
				local a = i / 22 * 2 * pi
				local q = sin(a) * 1.25 -- how far round the wood
				local up = V3(0, cos(q), sin(q))
				ball(e, (ONREST * CF(0, 0, -0.2)).Position + V3(cos(a) * 0.3, 0, 0) + up * 0.142, if self.phase == "aim" then 0.013 else 0.012 + 0.003 * min(burn, 1.2), col, { neon = true, flat = up })
			end
		end
		o.light = { p = cf.Position + (cf * CF(0, -1.62, -0.3)).Position * 0 + V3(0, 0, 0), color = ORANGE, b = 0.9 * self.heat }
		o.light.p = (cf * CF(0, -1.62, 0)).Position + V3(0, 0.35, 0.5)
		if self.phase == "up" then o.smoke = 0.9 * (1 - smooth(self.tp / 1.5)) o.light.p = MARK + V3(0, 0.4, 0.4) end
		if self.phase == "burn" then o.smoke = 0.4 + self.burn o.light.b = 0.8 + 1.1 * self.burn end
	end
	o.props.iron = { cf = cf }
	if self.phase == "aim" or self.phase == "burn" or self.phase == "up" then o.heat = min(1, self.heat) * 0.72 end -- black iron round a glowing face
	-- the hand is on the bellows' side of nothing while it heats; then it has the iron
	local cam = self.cam.Position
	local G2 = cf * IF:Inverse()
	local h = U.settle(G2, self.walk.g.iron.w, U.elbowOf(cam, U.RS, G2.Position), 0)
	if self.phase == "heat" then
		local k = 0
		o.right = { hand = h, x = mix(OPEN, self.walk.g.iron.x, 1 - k) }
	else o.right = { hand = h, x = self.walk.g.iron.x } end
	if self.phase == "heat" then o.dim = 0.4 elseif self.phase == "carry" then o.dim = 0.4 + 0.6 * smooth(self.tp / 1.4) end
	return o
end

-- ═════════ THE COLLAR: silver, hammered down while it glows ═════════
local Collar = setmetatable({}, G)
Collar.__index = Collar
local RING, RW = 0.17, 0.4 -- its radius and width
local CX = V3(X2 + 0.5, 0.545, 1.0)
local AX = V3(1, 0, 0)
local function around(a, r) return V3(0, cos(a) * r, sin(a) * r) end -- a = 0 on top, + towards the maker
local LEANS = rad(36)
function Collar.new(c)
	local self = setmetatable(base("collar", c), Collar)
	self.plane = { o = CX + around(LEANS, RING), x = AX, y = V3(0, cos(rad(50)), -sin(rad(50))), w = 1.35, h = 0.75 }
	self.sides = 3
	self.side, self.heat, self.struck, self.good, self.miss, self.run = 0, 1.08, 0, 0, 0, 0
	self.goal, self.at = Vector2.new(0.1, 0), Vector2.new(0.3, -0.2)
	self.prompt = "{press} to strike each swelling. Quick, while it glows"
	self.marks, self.spin, self.spinTo = {}, 0, 0
	self:eye(0, V3(CX.X - 0.1, 2.6, 4.55), CX + V3(0.3, 0.04, 0.02), 27)
	self:turn()
	return self
end
function Collar:turn()
	self.side += 1
	self.bumps = {}
	local n = 3 + (if self.level >= 6 then 1 else 0) + (if self.level >= 8 then 1 else 0)
	for i = 1, n do
		local u = (i - 0.5) / n
		table.insert(self.bumps, { a = LEANS + rad((u - 0.5) * 78 + self.r(-6, 6)), z = (if i % 2 == 0 then 1 else -1) * self.r(0.05, 0.13), k = 1, s = self.r(0, 6) })
	end
	for i = n, 2, -1 do local j = 1 + floor(self.r() * i) if j > i then j = i end self.bumps[i], self.bumps[j] = self.bumps[j], self.bumps[i] end
	self.heat = min(1.08, self.heat + 0.5)
	self.spinTo += 2 * pi / 3
end
local function spot(b) return Vector2.new(b.z, -(b.a - LEANS) * RING) end -- on the plane
Collar.spot = spot
function Collar:step(dt, inp)
	self.t += dt
	self:lead(dt, inp, 0.75, Vector2.new(-0.32, -0.24), Vector2.new(0.32, 0.24))
	self.spin = near(self.spin, self.spinTo, dt, 7)
	self.heat = if self.endAt then near(self.heat, 0.05, dt, 3.2) else max(0.2, self.heat - 0.062 * self.pace * (1 - 0.4 * self.easy) * dt)
	self.blow = max(0, (self.blow or 0) - dt)
	-- the hammer leans towards the nearest swelling by itself
	local best, bd = nil, 9
	for _, b in self.bumps do if b.k > 0 then local d = (spot(b) - self.at).Magnitude if d < bd then best, bd = b, d end end end
	self.near = best
	if best and bd < 0.12 and not inp.u then self.goal = self.goal:Lerp(spot(best), 1 - exp(-dt * 5 * max(0, 1 - 4 * Vector2.new(inp.sx or 0, inp.sy or 0).Magnitude))) end -- only for a hand that rests: it held on so hard that whoever pushed gently could never leave (2 Jan)
	if (inp.press or inp.tap) and self.blow <= 0 and not self.hitAt then
		self.hitAt = self.t + (if inp.tap and inp.u then 0.12 else 0.075)
	end
	if self.hitAt and self.t >= self.hitAt then
		self.hitAt = nil
		self.blow = 0.16
		self.struck += 1
		best, bd = nil, 9
		for _, b in self.bumps do if b.k > 0 then local d = (spot(b) - self.at).Magnitude if d < bd then best, bd = b, d end end end
		local p = self.plane.o + self.plane.x * self.at.X + self.plane.y * self.at.Y
		if best and bd < 0.105 * (1 + 0.6 * self.easy) then
			local q = (if bd < 0.055 then 1 else 0.75) * (if self.heat > 0.5 then 1 else 0.6)
			best.k = if self.heat > 0.42 then 0 else best.k - 0.5
			self.run += 1
			-- a hammer has a beat: a blow that falls in time with the last one stamps a star, the others only a dent
			local T = self:beatTime()
			local ago = self.t - (self.lastBlow or -9)
			local off = abs(ago - T * max(1, floor(ago / T + 0.5)))
			local inTime = self.lastBlow ~= nil and ago < T * 3.5 and off < 0.105 * (1 + 0.7 * self.easy)
			self.tune = if inTime then (self.tune or 0) + 1 else 0
			self.lastBlow = self.t
			self.stars = self.stars or {}
			table.insert(self.stars, { z = best.z, a = best.a - self.spinTo, star = inTime, t = self.t })
			if inTime then self.sung = (self.sung or 0) + 1 end
			if best.k <= 0 then self.good += q end
			self:say("strike", { p = p, run = self.run, q = q, cold = self.heat < 0.5, pitch = if inTime then 0.8 * 2 ^ (({ 0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26 })[min(12, self.tune)] / 12) else 0.75, praise = if inTime and self.tune % 4 == 0 then "In time!" else nil })
		else
			self.miss += 1
			self.hits += 1
			self.run, self.tune, self.lastBlow = 0, 0, nil
			table.insert(self.marks, { z = self.at.X, a = LEANS - self.at.Y / RING - self.spinTo })
			self:say("dent", { p = p })
		end
		local left = 0
		for _, b in self.bumps do if b.k > 0 then left += 1 end end
		if left == 0 then
			if self.side >= self.sides then self.endAt = self.t + 1.3 self.prompt = "" self:say("closed", { praise = if (self.sung or 0) >= self.struck - 1 - self.miss and self.miss == 0 then "It rings like a bell" elseif self.miss == 0 then "Flawless" else "It holds" }) else self:turn() self:say("round", {}) end
		end
	end
	self:eye(dt, V3(CX.X - 0.1, 2.6, 4.55), CX + V3(0.3, 0.04, 0.02), 27)
	if self.endAt and self.t > self.endAt or self.t > 50 then self.done = true end
	return self:take()
end
function Collar:beatTime() return 0.62 / self.pace end
function Collar:score()
	local n = self.sides * #self.bumps
	return clamp(self.good / max(1, n) - 0.055 * self.miss - max(0, self.t - 20) / 90, 0, 1)
end
function Collar:progress()
	local left = 0
	for _, b in self.bumps do if b.k > 0 then left += 1 end end
	return clamp((self.side - left / #self.bumps) / self.sides, 0, 1)
end
function Collar:ring(at, list, heat, live) -- at = the collar's own frame: X along the wand
	local col = if heat < 0.28 then rgb("#c9ced6") else lerpc(rgb("#c9ced6"), hot(min(0.26 + heat * 0.4, 0.7)), min(1, (heat - 0.2) * 2.2))
	local neon = heat > 0.42
	-- a band with a belly, turned over at both ends into a twisted cord
	for i = 0, 8 do
		local u = (i - 4) / 4.5
		local r = RING + 0.012 - 0.03 * u * u
		local c = if neon then lerpc(col, rgb("#8a1c08"), 0.55 * u * u) else lerpc(col, BLACK, 0.1 * (i % 2) + 0.12 * u * u)
		table.insert(list, { k = "cyl", cf = at * CF(u * RW * 0.5, 0, 0), size = V3(RW / 9 + 0.004, 2 * r, 2 * r), color = c, neon = neon, metal = not neon })
	end
	for _, s in { -1, 1 } do
		for i = 0, 15 do
			local a = i / 16 * 2 * pi
			table.insert(list, { k = "ball", cf = at * CF(s * RW * 0.5, 0, 0) * A(a, 0, 0) * CF(0, RING - 0.004, 0) * A(0, rad(38) * s, 0), size = V3(0.05, 0.05, 0.1), color = lerpc(col, if neon then rgb("#ffd890") else WHITE, 0.18), neon = neon, metal = not neon })
		end
	end
	for _, m in self.stars or {} do
		local f = at * A(m.a, 0, 0) * CF(m.z, RING + 0.013, 0) -- Y out of the metal
		if m.star then -- six rays round a point, and they shine: all of them together when it is done
			local fresh = exp(-(self.t - m.t) * 3) + (if self.endAt then 0.9 * exp(-((self.t - self.endAt + 0.9 - 0.25 * m.z) / 0.16) ^ 2) else 0)
			local c = lerpc(if neon then rgb("#fff0b8") else rgb("#ffc648"), WHITE, fresh)
			for i = 0, 2 do table.insert(list, { k = "ball", cf = f * A(0, i * pi / 3, 0), size = V3(0.092 + 0.05 * fresh, 0.014, 0.017 + 0.006 * fresh), color = c, neon = neon or fresh > 0.15, metal = not (neon or fresh > 0.15) }) end
			ball(list, f.Position, 0.013 + 0.01 * fresh, c, { neon = neon or fresh > 0.15 })
		else ball(list, f.Position, 0.024, lerpc(col, BLACK, 0.4), { flat = f.YVector }) end
	end
	for _, m in self.marks do ball(list, (at * A(m.a, 0, 0) * CF(m.z, RING + 0.004, 0)).Position, 0.028, lerpc(col, BLACK, 0.55), nil) end
	return col, neon
end
function Collar:worn(wand)
	local l = {}
	local rel = ONREST:ToObjectSpace(CF(CX))
	self:ring(wand * rel * A(self.spinTo, 0, 0), l, 0.1)
	return l
end
function Collar:picture()
	local turn = CF(CX) * A(self.spin, 0, 0)
	local wand = turn * CF(CX):ToObjectSpace(ONREST)
	local o = { cam = self.cam, fov = self.fov, wand = wand, props = {}, extra = {} }
	local e, t = o.extra, self.t
	-- fresh out of the fire: it comes in from the end of the wood, slides on over the pommel, jars and sits
	local on = clamp((t - 0.04) / 0.5, 0, 1)
	local away = 1.35 * (1 - on) ^ 2 * (1 + on) + 0.03 * exp(-max(0, t - 0.54) * 11) * sin(max(0, t - 0.54) * 46)
	local slide = CF(AX * away + V3(0, 0.16 * sin(min(1, away) * pi), 0))
	local col, neon = self:ring(slide * turn, e, self.heat + 0.12 * (1 - on), true)
	local off = self.spin - self.spinTo
	for _, b in self.bumps do
		if b.k > 0 and on >= 1 then
			local pulse = 0.5 + 0.5 * sin(t * 7 + b.s)
			local p = CX + V3(b.z, 0, 0) + around(b.a + off, RING + 0.012)
			ball(e, p, 0.062 * (0.6 + 0.4 * b.k), lerpc(GOLD, WHITE, 0.3 + 0.5 * pulse), { neon = true, flat = around(b.a + off, 1) })
			if b == self.near and self.lastBlow and t - self.lastBlow < self:beatTime() * 3.4 then -- the beat comes in as a ring: on it when it closes
				local T = self:beatTime()
				local left = 1 - ((t - self.lastBlow) / T) % 1
				local n = around(b.a + off, 1) local s = n:Cross(AX)
				for i = 0, 13 do local a = i * pi / 7 ball(e, p + (AX * cos(a) + s * sin(a)) * (0.075 + 0.17 * left) + n * 0.02, 0.0075 + 0.004 * (1 - left), lerpc(WHITE, GOLD, left), { neon = true, tr = 0.65 * left }) end
			end
			if b == self.near then for i = 0, 7 do local a = i * pi / 4 local n = around(b.a + off, 1) local s = n:Cross(AX) ball(e, p + (AX * cos(a) + s * sin(a)) * 0.105 + n * 0.02, 0.009, WHITE, { neon = true }) end end
		end
	end
	-- the hammer
	local a = LEANS - self.at.Y / RING
	local n = around(a, 1)
	local hit = CX + V3(self.at.X, 0, 0) + around(a, RING + 0.03)
	local d = V3(-0.95, 0.1, -0.26)
	d = (d - n * d:Dot(n)).Unit
	local z = -d
	local H = CFrame.fromMatrix(hit + n * 0.16 - d * 1.05, n:Cross(z), n, z)
	local up = 15
	if self.hitAt then up = 15 + 9 * clamp((self.hitAt - t) / 0.1, 0, 1) - 17 * (1 - clamp((self.hitAt - t) / 0.075, 0, 1)) elseif (self.blow or 0) > 0 then up = 15 * (1 - self.blow / 0.16) end
	H = H * A(rad(max(up, 0)), 0, 0)
	o.props.hammer = { cf = H }
	local cam = self.cam.Position
	o.right = { hand = U.settle(H, self.walk.g.iron.w, U.elbowOf(cam, U.RS, H.Position), 0), x = self.walk.g.iron.x }
	local M = self.walk.M
	local m = M(CFrame.lookAt((ONREST * CF(0, 0, -1.25)).Position, (ONREST * CF(0, 0, -3)).Position))
	local s = clamp(off * 0.35, -0.5, 0.5)
	o.left = { hand = U.settle(m, self.walk.g.wand.w, U.elbowOf(V3(-cam.X, cam.Y, cam.Z), U.LS, m.Position), math.deg(s)), x = self.walk.g.wand.x }
	o.light = { p = CX + V3(0, 0.5, 0.5), color = if neon then col else GOLD, b = 0.3 + 0.7 * self.heat }
	return o
end

-- ═════════ POURED SILVER: tip the plate, run the bead round the rune ═════════
local Silver = setmetatable({}, G)
Silver.__index = Silver
local GS = 1.36
local PC = V3(X2 - 0.1, 1.3, 1.45)
function Silver.new(c)
	local self = setmetatable(base("silver", c), Silver)
	self.plane = { o = PC, x = V3(1, 0, 0), y = V3(0, 0.8, -0.6), w = 3.4, h = 2.2 }
	local g = c.glyph or { { 0.5, 0.95 }, { 0.2, 0.55 }, { 0.5, 0.06 }, { 0.8, 0.55 }, { 0.5, 0.95 }, { 0.5, 0.3 } }
	self.pts = {}
	for _, q in g do table.insert(self.pts, Vector2.new((q[1] - 0.5) * GS, (q[2] - 0.5) * GS)) end -- x right, y down
	self.seg, self.total = {}, 0
	for i = 1, #self.pts - 1 do
		local d = self.pts[i + 1] - self.pts[i]
		if d.Magnitude > 0.01 then table.insert(self.seg, { a = self.pts[i], d = d.Unit, l = d.Magnitude, s = self.total }) self.total += d.Magnitude end
	end
	self.s, self.v, self.far, self.tilt, self.spill, self.lost = 0, 0, 0, Vector2.zero, 0, {}
	self.prompt = "Tip the plate and run the silver round the rune. Brake for the corners"
	self.heat = 1.15
	self:eye(0, V3(PC.X, 3.45, 3.75), PC, 36)
	return self
end
function Silver:where(s)
	for i, q in self.seg do if s <= q.s + q.l or i == #self.seg then return i, q, q.a + q.d * clamp(s - q.s, 0, q.l) end end
end
function Silver:step(dt, inp)
	self.t += dt
	local want
	if inp.u then want = if inp.down == false then Vector2.zero else Vector2.new(inp.u, -inp.v) / 1.0 else want = Vector2.new(inp.sx or 0, -(inp.sy or 0)) end
	if want.Magnitude > 1 then want = want.Unit end
	self.tilt = self.tilt:Lerp(want, 1 - exp(-dt * 9))
	self.numb = max(0, (self.numb or 0) - dt)
	local i, q, p = self:where(self.s)
	if self.numb <= 0 then
		local a = self.tilt:Dot(q.d) * 2.5 - self.v * 0.75
		self.v = clamp(self.v + a * dt, -1.6, 2.2)
		if abs(self.v) < 0.02 and self.tilt.Magnitude < 0.12 then self.v = 0 end
		local s = self.s + self.v * dt
		if s < 0 then s, self.v = 0, 0 end
		local j, q2 = self:where(s)
		if j ~= i and q2 then -- a corner: silver has weight, and too quick is over the edge
			local turn = 1 - q.d:Dot(q2.d) -- 0 straight on, 2 = back the way it came
			local limit = (if turn < 0.15 then 9 elseif turn < 0.7 then 1.35 elseif turn < 1.3 then 0.95 else 0.7) * (1 + 0.7 * self.easy) * (1 - 0.02 * (self.level - 6))
			if abs(self.v) > limit then
				self.spill += 1
				self.hits += 1
				table.insert(self.lost, { p = p + q.d * (if self.v > 0 then 0.14 else -0.14) + Vector2.new(self.r(-0.04, 0.04), self.r(-0.04, 0.04)), r = self.r(0.05, 0.08) })
				self.v, self.numb = 0, 0.4
				s = if j > i then q.s + q.l * 0.72 else self.s
				self:say("spill", {})
			else
				local keep = max(0.12, q.d:Dot(q2.d))
				self.v *= keep
				if turn > 0.15 then self:say("corner", {}) end
			end
		end
		self.s = clamp(s, 0, self.total)
	end
	if self.s > self.far then self.far = self.s end
	self.heat = max(0.3, self.heat - 0.028 * self.pace * dt)
	self:eye(dt, V3(PC.X, 3.45, 3.75), PC, 36)
	if self.s >= self.total - 0.03 and not self.endAt then
		self.endAt = self.t + 0.7
		self:say("filled", { praise = if self.spill == 0 then "Not a drop spilled" else "It's in" })
	end
	if self.endAt and self.t > self.endAt then self.done = true end
	if self.t > 48 then self.done = true end
	return self:take()
end
function Silver:score() return clamp(max(0.12, 1 - 0.13 * self.spill - max(0, self.t - 15) / 60) * (self.far / self.total), 0, 1) end
function Silver:progress() return self.far / self.total end
function Silver:picture()
	local o = { cam = self.cam, fov = self.fov, wand = ONREST, props = {}, extra = {}, heat = 0.2 }
	local e, t = o.extra, self.t
	local face = CFrame.fromMatrix(PC, V3(1, 0, 0), V3(0, 0.8, 0.6), V3(0, -0.6, 0.8)) -- Y out of the plate, Z down the screen
	local plate = face * A(self.tilt.Y * 0.36, 0, -self.tilt.X * 0.36)
	o.props.die = { cf = plate }
	local function on(p, h) return (plate * CF(p.X, h or 0.075, p.Y)).Position end
	local silver = lerpc(rgb("#d7dde6"), WHITE, 0.5)
	local _, _, bead = self:where(self.s)
	for _, q in self.seg do
		local a, b = q.a, q.a + q.d * q.l
		thread(e, on(a, 0.066), on(b, 0.066), 0.05, rgb("#17110d"), nil)
		if self.far > q.s then -- it runs hot, and behind the bead it goes from gold to red to metal, standing a little round in its groove
			local to = min(q.l, self.far - q.s)
			local n = max(1, math.ceil(to / 0.1))
			for i = 1, n do
				local s0, s1 = to * (i - 1) / n, to * i / n
				local mid = q.s + (s0 + s1) / 2
				local hotk = clamp(1 - (self.far - mid) / 1.15, 0, 1)
				local ripple = 0.004 * hotk * sin(t * 12 + mid * 16)
				local c = if hotk > 0.55 then lerpc(ORANGE, WHITE, (hotk - 0.55) / 0.45) elseif hotk > 0.12 then lerpc(rgb("#9a5a48"), ORANGE, (hotk - 0.12) / 0.43) else silver
				local run = self.endAt and exp(-((mid / self.total - (t - self.endAt + 0.7) / 0.6) / 0.07) ^ 2) or 0 -- when it is full a gleam goes once all the way round
				local w = 0.044 + 0.006 * hotk + 0.01 * run
				local cold = hotk <= 0.12 and run <= 0.25
				thread(e, on(q.a + q.d * s0, 0.1 + ripple), on(q.a + q.d * s1, 0.1 + ripple), w, lerpc(c, WHITE, run), { neon = not cold, metal = cold or nil })
				if i == 1 then ball(e, on(q.a, 0.1), w, lerpc(c, WHITE, run), { neon = not cold, metal = cold or nil }) end
			end
		end
	end
	local goal = self.pts[#self.pts]
	for i = 0, 9 do local a = i / 10 * 2 * pi + t ball(e, on(goal + Vector2.new(cos(a), sin(a)) * 0.13, 0.09), 0.014, GOLD, { neon = true }) end
	-- the bead: heavy, bright, drawn out when it runs and heaped up when it stops
	local _, q = self:where(self.s)
	local go = clamp(abs(self.v) / 1.6, 0, 1)
	self.lag = (self.lag or Vector2.zero):Lerp(self.tilt, 0.15)
	local lean = (self.tilt - self.lag) * 0.05
	local bp = on(bead + lean, 0.135)
	table.insert(e, { k = "ball", cf = CFrame.lookAt(bp, on(bead + lean + q.d * 0.1, 0.135), plate.YVector), size = V3(0.15 - 0.03 * go, 0.12 - 0.02 * go, 0.16 + 0.11 * go), color = lerpc(rgb("#ffd890"), WHITE, 0.5 + 0.3 * sin(t * 9)), neon = true })
	ball(e, bp, 0.15, GOLD, { neon = true, tr = 0.82 })
	for i = 1, 5 do local k = (t * 0.9 + i * 0.37) % 1 ball(e, bp + V3(0.06 * sin(i * 5 + t * 3), 0.05 + 0.34 * k, 0.05 * cos(i * 3)), 0.011 * (1 - k) + 0.002, lerpc(GOLD, ORANGE, k), { neon = true, tr = 0.2 + 0.7 * k }) end
	for _, q in self.lost do ball(e, on(q.p, 0.07), q.r, silver, { metal = true, flat = plate.YVector }) end
	o.light = { p = on(bead, 0.5), color = GOLD, b = 1.5 }
	local cam = self.cam.Position
	local Gr = plate * CF(0.93, 0, 0.12)
	o.right = { hand = U.settle(Gr, self.walk.g.iron.w, U.elbowOf(cam, U.RS, Gr.Position), 0), x = self.walk.g.iron.x }
	local M = self.walk.M
	local m = M(plate * CF(-0.93, 0, 0.12))
	o.left = { hand = U.settle(m, self.walk.g.iron.w, U.elbowOf(V3(-cam.X, cam.Y, cam.Z), U.LS, m.Position), 0), x = self.walk.g.iron.x }
	return o
end

-- ═════════ THE FIRST SPELL: the wand is in your hand and it is loaded ═════════
local X3 = X[4]
local WICKS = { { -2.5, -1.5, 1.9 }, { -1.55, -2.25, 1.5 }, { -0.35, -2.7, 2.1 }, { 0.95, -2.45, 1.6 }, { 2.1, -1.9, 1.95 }, { 2.9, -0.9, 1.45 } }
local function wick(i) local w = WICKS[i] return V3(X3 + w[1], 0.335 * w[3] + 0.06, w[2]) end
Play.wick = wick
local Aim = setmetatable({}, G)
Aim.__index = Aim
local EYE, LOOKS = V3(X3 + 0.05, 2.75, 5.3), V3(X3 + 0.05, 1.55, -2)
local function aimBase(kind, c, class)
	local self = setmetatable(base(kind, c), class)
	self.tint = rgb(c.color or "#ffb45a")
	self.plane = { o = V3(X3 + 0.05, 1.75, -1.9), x = V3(1, 0, 0), y = V3(0, 1, 0), w = 10.5, h = 5.8 }
	self.goal, self.at = Vector2.new(0, 0.1), Vector2.new(0.4, -0.8)
	self.kick, self.kickV, self.bolts, self.shots, self.early, self.b0 = 0, 0, {}, 0, 0, 0
	self.period = max(0.62, 1.0 / self.pace)
	self:eye(0, EYE, LOOKS, 46)
	self.flames = { 0, 0, 0, 0, 0, 0 }
	return self
end
function Aim:charge() -- how full the tip is, 0..1: a slow swell, full for a moment
	local k = ((self.t - self.b0) % self.period) / self.period
	return if k < 0.72 then smooth(k / 0.72) else 1 - smooth((k - 0.86) / 0.14)
end
function Aim:grip()
	local h = self.near or V3(1.35, 1.25, 2.55) -- where the hand is
	local p = V3(X3 + h.X + self.at.X * 0.13, h.Y + self.at.Y * 0.1, h.Z)
	local aim = self:aimed()
	local g = CFrame.lookAt(p, aim)
	return CF(0, 0, 0.12 * self.kick) * g * A(rad(17) * self.kick, rad(3) * self.kick, 0)
end
function Aim:aimed() local p = self.plane return p.o + p.x * self.at.X + p.y * self.at.Y end
function Aim:off(q) -- how far a thing is from where we point, seen from the eye, on the plane
	local e = self.cam.Position
	local d = q - e
	local k = (self.plane.o.Z - e.Z) / d.Z
	local p = e + d * k - self.plane.o
	return (Vector2.new(p.X, p.Y) - self.at).Magnitude, Vector2.new(p.X, p.Y)
end
function Aim:pull(dt, inp, list, r) -- the stick slows down near a thing worth hitting, and leans to it
	if inp.u then return end
	local best, bd = nil, r
	for _, q in list do local d, p = self:off(q) if d < bd then best, bd = p, d end end
	if best then
		self.goal = self.goal:Lerp(best, 1 - exp(-dt * (2.6 + 4 * self.easy)))
		self.slow = 0.3 + 0.7 * bd / r -- and it really does slow down: a thumb a third of a second behind swung past it for ever (craft, 2 Jan)
	end
end
function Aim:fire()
	local c = self:charge()
	self.shots += 1
	local strong = c > 0.62 - 0.35 * self.easy
	local tip = (self:grip() * CF(self.walk.tip or V3(0, 0, -2.78))).Position
	local to = self:aimed()
	table.insert(self.bolts, { a = tip, b = to, at = self.at, t = 0, d = (to - tip).Magnitude / 30, strong = strong, p = tip })
	self.kickV += 7 + 5 * c
	self.goal += Vector2.new(self.r(-0.12, 0.12), 0.1 + 0.03 * self.level) * (1 - self.easy)
	self.b0 = self.t
	if not strong then self.early += 1 end
	self:say(if strong then "cast" else "fizzle", { p = tip, praise = if strong then nil else "Too soon" })
end
function Aim:tick(dt, inp)
	self.t += dt
	local s = self.slow
	self.slow = nil
	if s and not inp.u then inp = { sx = (inp.sx or 0) * s, sy = (inp.sy or 0) * s } end
	self:lead(dt, inp, self.pace_ or 6.2, Vector2.new(-4.4, -1.6), Vector2.new(4.4, 2.6))
	self.kickV += (-self.kick * 210 - self.kickV * 17) * dt
	self.kick += self.kickV * dt
	local v = self.view
	if v then self:eye(dt, v[1], v[2], v[3]) else self:eye(dt, EYE, LOOKS, 46) end
end
function Aim:fly(dt, land)
	for i = #self.bolts, 1, -1 do
		local b = self.bolts[i]
		b.t += dt
		local k = b.t / b.d
		if not b.strong and k > 0.45 then
			self:say("puff_out", { p = b.p })
			table.remove(self.bolts, i)
		elseif k >= 1 then
			table.remove(self.bolts, i)
			land(b)
		else b.p = b.a:Lerp(b.b, k) + V3(0, 0.25 * sin(k * pi), 0) end
	end
end
function Aim:scene()
	local G2 = self:grip()
	local o = { cam = self.cam * A(0.012 * self.kick, 0, 0), fov = self.fov, wand = G2, props = {}, extra = {}, flames = self.flames, dim = 1.8 }
	local e, t = o.extra, self.t
	local c = self:charge()
	local tip = (G2 * CF(self.walk.tip or V3(0, 0, -2.8))).Position
	local tint = lerpc(self.tint, WHITE, 0.2 + 0.5 * c)
	ball(e, tip, 0.03 + 0.05 * c, tint, { neon = true })
	ball(e, tip, 0.08 + 0.17 * c, tint, { neon = true, tr = 0.8 })
	-- where it points: a small light on the air, that fills with the tip
	local a = self:aimed() + V3(0, 0, 0.3)
	local ready = c > 0.62
	for i = 0, 7 do local q = i * pi / 4 ball(e, a + V3(cos(q), sin(q), 0) * (0.3 - 0.12 * c), if ready then 0.03 else 0.02, if ready then WHITE else tint, { neon = true, tr = if ready then 0 else 0.35 }) end
	ball(e, a, 0.024, WHITE, { neon = true })
	for _, b in self.bolts do
		for j = 0, 5 do
			local k = max(0, b.t / b.d - j * 0.07)
			ball(e, b.a:Lerp(b.b, k) + V3(0, 0.25 * sin(k * pi), 0), (if b.strong then 0.1 else 0.05) * (1 - j * 0.14), lerpc(WHITE, self.tint, j / 4), { neon = true, tr = j * 0.13 })
		end
		o.bolt = b.p
	end
	o.light = { p = if o.bolt then o.bolt else tip + V3(0, 0.1, 0.2), color = tint, b = if o.bolt then 4.6 else 2.1 + 1.4 * c }
	local held = self.walk:wandHand()
	local cam = self.cam.Position
	if not self.roll then -- one way of holding it, however it is pointed: the back of the hand towards the eye
		local g = CFrame.lookAt(V3(X3 + 1.35, 1.25, 2.55), V3(X3 + 0.2, 1.3, -1.9))
		self.roll = g:Inverse() * U.settle(g, held.w, U.elbowOf(cam, U.RS, g.Position), 0)
	end
	o.right = { hand = G2 * self.roll, pose = held.pose }
	return o
end
-- 1. candles
local Candles = setmetatable({}, Aim)
Candles.__index = Candles
function Candles.new(c)
	local self = aimBase("candles", c, Candles)
	self.set = if self.level <= 1 then { 2, 3, 4 } elseif self.level <= 3 then { 1, 2, 3, 4, 5 } else { 1, 2, 3, 4, 5, 6 }
	self.lit = {}
	self.gust = if self.level >= 4 then 4.6 else nil
	self.prompt = "{press} when the tip is bright, at every candle"
	self.out = 0
	return self
end
function Candles:step(dt, inp)
	self:tick(dt, inp)
	local dark = {}
	for _, i in self.set do if not self.lit[i] then table.insert(dark, wick(i)) end end
	self:pull(dt, inp, dark, 0.8)
	if self.endAt then
		self.goal = self.goal:Lerp(Vector2.new(0.1 + 0.7 * sin((self.t - self.wokeAt) * 1.7), 1.35), 1 - exp(-dt * 3)) -- it leads them round
		if self.t > self.endAt then self.done = true end
	elseif self.phase == "wake" then -- they all burn. One more, not at anything: for the whole room
		self.tp += dt
		self.goal = self.goal:Lerp(Vector2.new(0.35, 0.55), 1 - exp(-dt * 1.6)) -- the hand lifts it by itself
		if (inp.press or inp.tap) and self.tp > 0.45 or self.tp > 4.5 then
			self.wokeAt, self.endAt, self.prompt = self.t, self.t + 3.1, ""
			self.kickV += 16
			self:say("release", { p = (self:grip() * CF(self.walk.tip or V3(0, 0, -2.8))).Position, praise = "It knows you now" })
			self:say("all", {})
		end
	elseif (inp.press or inp.tap) and self.t > 0.3 then
		if inp.tap and inp.u then self.at = self.goal end
		self:fire()
	end
	self:fly(dt, function(b)
		local was, best, bd = self.at, nil, 9
		self.at = b.at
		for _, i in self.set do if not self.lit[i] then local d = self:off(wick(i)) if d < bd then best, bd = i, d end end end
		self.at = was
		if best and bd < 0.42 * (1 + 0.5 * self.easy) then
			self.lit[best] = true
			self.litT = self.litT or {}
			self.litT[best] = self.t
			self:say("lit", { p = wick(best), i = best })
		else self:say("wide", { p = b.b }) self.hits += 1 end
	end)
	if self.gust and not self.endAt and not self.phase then
		self.gust -= dt
		if self.gust < 0.8 and not self.gustSaid then self.gustSaid = true self:say("draught", {}) end
		if self.gust <= 0 then
			self.gust, self.gustSaid = 5.4 / self.pace, false
			local on = {}
			for _, i in self.set do if self.lit[i] then table.insert(on, i) end end
			if #on > 0 and self.out < 3 then
				local i = on[1 + floor(self.r() * #on * 0.999)]
				self.lit[i] = nil
				self.out += 1
				self:say("snuffed", { p = wick(i), praise = "Blown out!" })
			end
		end
	end
	local n = 0
	for i = 1, 6 do
		if self.lit[i] then n += 1 end
		local w = self.wokeAt and self.t - self.wokeAt - 0.1 - i * 0.04 or -1
		local want = if w > 0 then 1 + 1.3 * exp(-max(0, w - 0.25) * 1.6) elseif self.lit[i] then 1 else 0
		if self.lit[i] and self.litT and self.litT[i] and self.t - self.litT[i] < 0.16 then want = 1.7 end -- it catches with a leap
		if self.lit[i] and self.gustSaid then want = 0.5 + 0.2 * sin(self.t * 31 + i) end
		self.flames[i] = near(self.flames[i], want, dt, 12)
	end
	if n >= #self.set and not self.phase then
		self.phase, self.tp, self.took = "wake", 0, self.t
		self.prompt = "Now once more, every one of them"
		self:say("full", { praise = "Every one" })
	end
	if self.t > 50 then self.done = true end
	return self:take()
end
function Candles:score()
	local n, need = 0, #self.set + self.out
	for _, i in self.set do if self.lit[i] then n += 1 end end
	return clamp((1 - 0.09 * max(0, self.shots - need) - max(0, (self.took or self.t) - 3 - need * 2.1) / 45) * n / #self.set, 0, 1)
end
function Candles:progress() local n = 0 for _, i in self.set do if self.lit[i] then n += 1 end end return n / #self.set end
function Candles:picture()
	local o = self:scene()
	for _, i in self.set do if not self.lit[i] then local p = wick(i) + V3(0, 0.02, 0) ball(o.extra, p, 0.022, ORANGE, { neon = true, tr = 0.2 + 0.3 * (0.5 + 0.5 * sin(self.t * 5 + i)) }) end end
	local e, t = o.extra, self.t
	local tip = (o.wand * CF(self.walk.tip or V3(0, 0, -2.8))).Position
	if self.phase == "wake" and not self.wokeAt then -- the light of every candle leans towards the wand and runs up into it
		local full = smooth(self.tp / 1.2)
		for i = 1, 6 do
			local from = wick(i) + V3(0, 0.12, 0)
			for j = 1, 4 do
				local q = (t * 0.8 + j / 4 + i * 0.17) % 1
				local p = from:Lerp(tip, smooth(q)) + V3(0, 0.55 * sin(q * pi), 0.2 * sin(q * pi + i))
				ball(e, p, (0.012 + 0.016 * full) * sin(q * pi) + 0.004, lerpc(GOLD, WHITE, q), { neon = true, tr = 0.6 - 0.5 * full })
			end
		end
		ball(e, tip, 0.06 + 0.09 * full + 0.012 * sin(t * 21), WHITE, { neon = true })
		o.light.b += 2.2 * full
	elseif self.wokeAt then
		local w = t - self.wokeAt
		local C = V3(X3 + 0.05, 1.95, 0.1)
		local q = clamp(w / 0.8, 0, 1)
		if q < 1 then -- a ring of light runs out over the desk and up the wall
			local rr = 0.2 + 3.6 * (1 - (1 - q) ^ 2.2)
			for i = 0, 27 do
				local a = i / 28 * 2 * pi
				local p = tip + V3(cos(a) * rr, sin(a) * rr * 0.75, 0)
				if p.Y > 0.1 then table.insert(e, { k = "ball", cf = CF(p) * A(0, 0, a), size = V3(0.05 * (1 - q * 0.7), rr * 0.27, 0.05 * (1 - q * 0.7)), color = lerpc(WHITE, self.tint, q), neon = true, tr = 0.1 + 0.88 * q * q }) end
			end
		end
		local die = smooth((w - 2.1) / 0.95)
		for i = 1, 6 do -- out of every flame a string of embers climbs; they fall in step and wheel once round, high over the desk, then come down like snow
			local from = wick(i) + V3(0, 0.15, 0)
			for j = 1, 17 do
				local late = 0.08 + i * 0.05 + j * 0.035
				local k = smooth((w - late) / 1.0)
				if k > 0 then
					local a = i / 6 * 2 * pi + j * 0.055 * pi + w * 1.7
					local r = 2.75 - 0.05 * j + 0.16 * sin(j * 2.3)
					local on = C + V3(cos(a) * r, 0.62 * sin(a * 2 + 0.6) * 0.5 + 0.35 + 0.02 * j, sin(a) * r * 0.75)
					local p = from:Lerp(on, k) + V3(0.1 * sin(w * 3 + j), 0.5 * sin(k * pi), 0) - V3(0, 0.9 * die * (0.5 + 0.5 * sin(j * 5 + i)), 0)
					ball(e, p, (0.05 - 0.0018 * j) * (1 + 0.25 * sin(t * 13 + j * 3 + i)) * (1 - 0.6 * die), lerpc(lerpc(WHITE, GOLD, j / 9), self.tint, j / 17), { neon = true, tr = clamp(0.05 + 0.02 * j + 0.93 * die, 0, 0.97) })
				end
			end
		end
		o.light = { p = C + V3(0, 0.3, 1.2), color = lerpc(self.tint, GOLD, 0.5), b = 2.2 + 7 * exp(-w * 2.2) + 2.5 * (1 - die) }
	end
	return o
end
-- 2. paper birds
local Birds = setmetatable({}, Aim)
Birds.__index = Birds
local PAPER = { rgb("#f3e8cf"), rgb("#e9c9b0"), rgb("#cfdbe2"), rgb("#ecd9a0") }
function Birds.new(c)
	local self = aimBase("birds", c, Birds)
	self.n = min(10, 4 + self.level // 2 + (if self.level >= 8 then 1 else 0))
	self.birds, self.sent, self.got, self.gone, self.next = {}, 0, 0, 0, 0.5
	self.prompt = "{press} to hit the paper birds before they get away"
	return self
end
local function flight(b, t)
	local s, p = b.s, b.p
	local x = b.side * (-4.9 + 9.8 * (t / b.life) + 0.55 * sin(t * 1.9 * p + s))
	return V3(X3 + x, b.y + 0.55 * sin(t * 1.45 * p + s) + 0.22 * sin(t * 3.3 + s * 2), -1.5 + 0.5 * sin(t * 1.1 + s))
end
function Birds:step(dt, inp)
	self:tick(dt, inp)
	self.next -= dt
	if self.sent < self.n and self.next <= 0 then
		self.sent += 1
		self.next = self.r(1.0, 1.7) / self.pace
		table.insert(self.birds, { t = 0, s = self.r(0, 6), p = self.pace, side = if self.sent % 2 == 0 then -1 else 1, y = self.r(1.5, 3.3), life = self.r(5.6, 6.6) / self.pace * (1 + 0.3 * self.easy), c = PAPER[self.sent % 4 + 1] })
		self:say("bird", { p = flight(self.birds[#self.birds], 0) })
	end
	local list = {}
	for i = #self.birds, 1, -1 do
		local b = self.birds[i]
		b.t += dt
		b.at = flight(b, b.t)
		if b.t > b.life then
			table.remove(self.birds, i)
			self.gone += 1
			self.hits += 1
			self:say("escaped", { p = b.at })
		else table.insert(list, flight(b, b.t + 0.12)) end
	end
	self:pull(dt, inp, list, 0.9)
	if (inp.press or inp.tap) and self.t > 0.3 then
		if inp.tap and inp.u then self.at = self.goal end
		self:fire()
	end
	self:fly(dt, function(b)
		local was, best, bd = self.at, nil, 9
		self.at = b.at
		for i, q in self.birds do local d = self:off(q.at) if d < bd then best, bd = i, d end end
		self.at = was
		if best and bd < 0.62 * (1 + 0.4 * self.easy) then
			local q = table.remove(self.birds, best)
			self.got += 1
			self.tame = self.tame or {} -- it is not gone: it turns to gold, comes round and settles on the desk
			table.insert(self.tame, { p = q.at, v = V3(q.side * 1.6, 1.3, 0.4), t = 0, s = q.s, c = q.c, seat = V3(X3 - 2.35 + 4.5 * ((self.got * 0.618 + 0.1) % 1), 0.3, -0.75 + 0.35 * sin(self.got * 2.3)), face = (if self.got % 2 == 0 then 1 else -1) * (1.25 + 0.4 * sin(self.got * 3.1)) })
			self:say("burst", { p = q.at, color = q.c, n = self.got, praise = if self.got % 3 == 0 then "Three!" else nil })
		else self:say("wide", { p = b.b }) end
	end)
	for _, q in self.tame or {} do
		q.t += dt
		if self.endAt and self.t > self.endAt - 1.0 + 0.05 * (q.s % 4) then -- when it is all over they go up together, out over your head
			if not q.up then q.up, q.down, q.t = true, false, 0.3 self:say("bird", { p = q.p }) end
			q.v = q.v:Lerp(V3(0.7 * sin(q.s * 3), 2.6, 3.4), 1 - exp(-dt * 3.2))
			q.p += q.v * dt
		elseif not q.down then
			local d = q.seat + V3(0, 0.5 * clamp((q.seat - q.p).Magnitude - 0.2, 0, 1), 0) - q.p
			q.v = q.v:Lerp(d.Unit * min(3.4, d.Magnitude * 2.6 + 0.25), 1 - exp(-dt * (1.4 + 2.2 * q.t)))
			q.p += q.v * dt
			if (q.seat - q.p).Magnitude < 0.07 or q.t > 4 then q.down, q.p, q.land = true, q.seat, self.t self:say("perch", { p = q.p }) end
		end
	end
	for i = 1, 6 do self.flames[i] = near(self.flames[i], if i <= self.got * 6 / self.n then 1 else 0, dt, 8) end
	if self.sent >= self.n and #self.birds == 0 and not self.endAt then self.endAt = self.t + (if self.got > 0 then 2.4 else 0.7) if self.gone == 0 then self:say("all", { praise = "Not one got away" }) end end
	if self.endAt and self.t > self.endAt then self.done = true end
	return self:take()
end
function Birds:score() return clamp(self.got / self.n - 0.03 * max(0, self.shots - self.n - 1), 0, 1) end
function Birds:progress() return (self.got + self.gone) / self.n end
function Birds:picture()
	local o = self:scene()
	local function bird(f, flap, body, wing, neon)
		table.insert(o.extra, { k = "model", model = "craft_bird", cf = f, color = body, neon = neon })
		for _, s in { -1, 1 } do table.insert(o.extra, { k = "model", model = "craft_wing", cf = f * CF(s * 0.03, 0.05, -0.02) * A(0, 0, s * flap) * (if s < 0 then A(0, 0, pi) else CF()), color = wing, neon = neon }) end
	end
	for _, b in self.birds do
		local p, q = flight(b, b.t), flight(b, b.t + 0.06)
		local d = (q - p)
		-- a few quick strokes, then it sails with its wings up
		local beat = b.t * 13 + b.s
		local row = smooth(0.5 + 1.6 * sin(b.t * 2.1 + b.s))
		local flap = (0.8 * sin(beat)) * row + (0.32 + 0.05 * sin(b.t * 5)) * (1 - row) + 0.12
		local f = CFrame.lookAt(p + V3(0, -0.035 * sin(beat) * row, 0), p + V3(d.X, d.Y * 0.6, d.Z)) * A(0.12 * row, 0, -0.6 * clamp(d.Y * 5, -1, 1))
		ball(o.extra, p + V3(0, 0.02, 0), 0.05, GOLD, { neon = true }) -- paper with an ember folded into it
		bird(f, flap, lerpc(BLACK, b.c, 0.58), lerpc(BLACK, b.c, 0.5 + 0.16 * sin(beat) * row), true)
		for i = 1, 7 do -- and the ember leaves sparks behind
			local w = flight(b, max(0, b.t - i * 0.055))
			ball(o.extra, w + V3(0, -0.012 * i * i * 0.3, 0), 0.02 * (1 - i / 8), lerpc(GOLD, ORANGE, i / 7), { neon = true, tr = 0.15 + 0.1 * i })
		end
	end
	for _, q in self.tame or {} do
		local k = smooth(q.t / 0.35)
		local gold = lerpc(q.c, rgb("#ffcf5e"), k)
		if q.down then -- it sits, folds its wings with a shake, and now and then looks round
			local s = self.t - q.land
			local shake = exp(-s * 5) * sin(s * 40)
			bird(CF(q.p + V3(0, 0.05 * exp(-s * 9), 0)) * A(0, q.face + 0.25 * smooth(2 * sin(self.t * 0.9 + q.s) - 1), 0.1 * shake), 0.85 + 0.3 * shake - 0.4 * exp(-s * 7), lerpc(gold, rgb("#8a5a20"), 0.25), gold, nil)
			ball(o.extra, q.p + V3(0, 0.05, 0), 0.05, GOLD, { neon = true, tr = 0.35 })
		else
			local f = CFrame.lookAt(q.p, q.p + V3(q.v.X, q.v.Y * 0.5, q.v.Z + 0.01)) * A(0, 0, -0.35 * clamp(q.v.X, -1, 1))
			bird(f, 0.35 + 0.65 * sin(q.t * 15), lerpc(BLACK, gold, 0.75), lerpc(BLACK, gold, 0.85), true)
			ball(o.extra, q.p, 0.2 * (1 - k) + 0.05, WHITE, { neon = true, tr = 0.15 })
			for i = 1, 5 do ball(o.extra, q.p - q.v * 0.05 * i + V3(0, -0.01 * i, 0), 0.024 * (1 - i / 6), lerpc(WHITE, GOLD, i / 5), { neon = true, tr = 0.1 + 0.13 * i }) end
		end
	end
	return o
end
-- 3. the surge
local Surge = setmetatable({}, Aim)
Surge.__index = Surge
function Surge.new(c)
	local self = aimBase("surge", c, Surge)
	self.fill, self.pushV, self.push, self.inside, self.all = 0, Vector2.zero, Vector2.zero, 0, 0
	self.need = 5.2 + 0.25 * self.level
	self.prompt = "It's pulling away. Fight it, and keep the light on the orb"
	self.wild = (0.8 + 0.09 * self.level) * (1 - 0.5 * self.easy)
	return self
end
function Surge:orb() local t = self.t return V3(X3 + 1.15 * sin(t * 0.42), 2.35 + 0.35 * sin(t * 0.63 + 1), -1.4) end
function Surge:step(dt, inp)
	if self.phase ~= "loose" and abs(inp.sx or 0) + abs(inp.sy or 0) > 0.15 then -- while he fights it toward the orb, the stick keeps hold of it a little; any other way it does not
		local d, q = self:off(self:orb())
		local to = q - self.at
		if d < 1.4 and to.X * (inp.sx or 0) + to.Y * (inp.sy or 0) > 0 then self.slow = 0.7 + 0.3 * d / 1.4 end
	end
	self:tick(dt, inp)
	local t = self.t
	if self.phase ~= "loose" then
		-- the wand leans one way for a while, then throws itself the other
		self.turnIn = (self.turnIn or 0.8) - dt
		if self.turnIn <= 0 then
			self.turnIn = self.r(0.9, 1.7) / self.pace
			local a = self.r(0, 2 * pi)
			self.pullTo = Vector2.new(cos(a), 0.7 * sin(a)) * self.r(1.5, 2.6) * self.wild
			self.kickV += 5
			self:say("buck", { p = (self:grip() * CF(self.walk.tip or V3(0, 0, -2.8))).Position })
		end
		self.push = self.push:Lerp(self.pullTo or Vector2.zero, 1 - exp(-dt * 6))
		if inp.u then self.at += self.push * dt * 2.6 else self.goal += self.push * dt end
		local d, p = self:off(self:orb())
		local r = 0.72 * (1 + 0.45 * self.easy)
		self.on = d < r
		if self.t > 1 then
			self.all += dt
			if self.on then self.inside += dt self.fill = min(1, self.fill + dt / self.need) else self.fill = max(0, self.fill - dt * 0.05) end
		end
		if self.on ~= self.wasOn then self.wasOn = self.on self:say(if self.on then "hold" else "lost", { p = self:orb() }) end
		if self.fill >= 1 or t > 32 then
			self.phase, self.tp = "loose", 0
			self.prompt = "{press} to let it go!"
			self:say("full", {})
		end
	else
		self.tp += dt
		if self.tp > 0.25 and (inp.press or inp.tap) or self.tp > 3 then
			if not self.endAt then
				self.endAt = t + 1.0
				self.kickV += 22
				self:say("release", { p = self:orb(), praise = "What a wand" })
			end
		end
	end
	if self.endAt and t > self.endAt then self.done = true end
	for i = 1, 6 do self.flames[i] = near(self.flames[i], if self.endAt or i / 7 < self.fill then 1 else 0, dt, 9) end
	return self:take()
end
function Surge:score() return if self.all < 0.1 then 0 else clamp((self.inside / self.all) * 1.12 * (0.25 + 0.75 * self.fill), 0, 1) end
function Surge:progress() return if self.endAt then 1 else self.fill * 0.94 end
function Surge:picture()
	local o = self:scene()
	local e, t = o.extra, self.t
	local orb = self:orb()
	local tip = (o.wand * CF(self.walk.tip or V3(0, 0, -2.8))).Position
	local tint = lerpc(self.tint, WHITE, 0.4)
	local r = 0.5 + 0.02 * sin(t * 5)
	if self.endAt then
		local k = 1 - (self.endAt - t)
		-- it breaks: a white heart that is gone at once, a ring that runs out along the wall, and comets that fly, slow down and rain on the desk
		if k < 0.22 then ball(e, orb, 0.75 * (1 - k / 0.22) + 0.1, WHITE, { neon = true }) end
		for ring = 0, 1 do
			local q = clamp((k - 0.12 * ring) / 0.75, 0, 1)
			if q > 0 and q < 1 then
				local rr = 0.3 + 3.1 * (1 - (1 - q) ^ 2.4)
				for i = 0, 27 do
					local a = i / 28 * 2 * pi + ring * 0.11
					local d = V3(cos(a), sin(a) * 0.82, 0)
					table.insert(e, { k = "ball", cf = CF(orb + d * rr) * A(0, 0, a), size = V3(0.045 * (1 - 0.7 * q), rr * 0.27, 0.045 * (1 - 0.7 * q)), color = lerpc(WHITE, tint, q), neon = true, tr = 0.1 + 0.85 * q * q })
				end
			end
		end
		for i = 1, 22 do
			local a = i * 2.399
			local v = V3(cos(a), sin(a), 0.35 + 0.4 * sin(i * 5)) * (2.1 + 1.5 * ((i * 0.618) % 1))
			local function at(q) q = max(q, 0) return orb + v * (1 - math.exp(-q * 3.4)) / 1.25 + V3(0, -1.5 * q * q, 0) end
			for j = 0, 2 do
				local p1, p2 = at(k - j * 0.045), at(k - (j + 1) * 0.045)
				thread(e, p1, p2, (0.052 - 0.013 * j) * (1 - k * 0.6), lerpc(lerpc(WHITE, tint, 0.3 * j), self.tint, k), { neon = true, tr = clamp(0.2 * j + 0.6 * k ^ 4, 0, 0.95) })
			end
		end
		o.light = { p = orb + V3(0, 0, 1), color = tint, b = 11 * (1 - k * 0.8) }
	else
		-- a storm in a glass ball: it wakes, gathers, and beats against the glass
		local full = self.phase == "loose"
		local shiver = if full then V3(sin(t * 61), cos(t * 53), 0) * 0.025 else V3(0, 0, 0)
		orb += shiver
		ball(e, orb, r, rgb("#5d7390"), { glass = true, tr = 0.8 })
		local core = 0.05 + (0.17 + 0.04 * sin(t * (5 + 14 * self.fill))) * self.fill ^ 0.6
		ball(e, orb, core, WHITE, { neon = true })
		ball(e, orb, core * 1.7, self.tint, { neon = true, tr = 0.72 })
		for i = 1, 1 + floor(6 * self.fill) do -- lightning from the heart to the glass, never twice the same way
			local s0 = floor(t * 14 + i * 3.7)
			local a, b = s0 * 2.4 + i * 1.9, s0 * 1.3 + i
			local d = V3(cos(a) * cos(b), sin(a) * cos(b), abs(sin(b)))
			local was = orb + d * core * 0.8
			for j = 1, 4 do
				local h = j / 4
				local p = orb + d * (core * 0.8 + (r - core * 0.8) * h) + V3(sin(s0 * 3 + j * 5), cos(s0 * 5 + j * 7), 0) * 0.09 * sin(h * pi)
				thread(e, was, p, 0.013 - 0.002 * j, lerpc(WHITE, tint, h), { neon = true, tr = 0.05 })
				was = p
			end
		end
		for i = 1, 16 do -- sparks that go round in it, faster the fuller
			local a = i * 2.4 + t * (1.2 + 3.5 * self.fill) * (if i % 2 == 0 then 1 else -0.7)
			local h = sin(i * 1.7 + t * 0.6) * 0.7
			local rr = r * 0.86 * (1 - h * h) ^ 0.5
			ball(e, orb + V3(cos(a) * rr, h * r, sin(a) * rr), 0.012 + 0.012 * self.fill, lerpc(self.tint, WHITE, 0.5), { neon = true, tr = 0.15 })
		end
		for i = 0, 13 do -- the light along its rim, brightest up on the left
			local a = i / 13 * 2.3 + 1.2
			table.insert(e, { k = "ball", cf = CF(orb + V3(cos(a) * r, sin(a) * r, 0.05)) * A(0, 0, a), size = V3(0.02, 0.1, 0.02) * sin((i + 0.5) / 14 * pi) ^ 0.7, color = lerpc(WHITE, tint, 0.3), neon = true, tr = 0.35 })
		end
		if full then for i = 1, 14 do -- it draws the light of the room in
			local q = (t * 1.3 + i * 0.37) % 1
			local a = i * 2.4 + 2 * q
			ball(e, orb + V3(cos(a), sin(a), 0.2) * (r + 1.3 * (1 - q)), 0.022 * q, tint, { neon = true, tr = 0.7 * (1 - q) })
		end end
		-- the light between them: a rope of it that will not lie still
		local to = if self.on then orb else self:aimed()
		local last = tip
		local n = 12
		for i = 1, n do
			local k = i / n
			local w = (if self.on then 0.1 else 0.3) * sin(k * pi)
			local p = tip:Lerp(to, k) + V3(sin(t * 37 + i * 2.1), cos(t * 31 + i * 1.7), sin(t * 23 + i)) * w
			thread(e, last, p, if self.on then 0.035 else 0.018, tint, { neon = true, tr = if self.on then 0 else 0.3 })
			if self.on then thread(e, last, p, 0.09, self.tint, { neon = true, tr = 0.78 }) end
			last = p
		end
		o.light = { p = orb:Lerp(tip, 0.35) + V3(0, 0, 0.8), color = tint, b = (if self.on then 3 else 1.2) + 3 * self.fill }
	end
	o.grip = self.push
	return o
end

-- ── the door ─────────────────────────────────────────────────────────────────────────────────────────────────────
local KIND = { catch = Catch, brand = Brand, collar = Collar, silver = Silver, candles = Candles, birds = Birds, surge = Surge }
Play.KIND = KIND
-- the games that belong to one thing you unlock (Shared/CraftTasks): the unicorn's hair is woven, the leaf rune is grown...
-- how thick the wand really is at a place along it (measured on the model, bench_wand: wand_f_fine). z = along the wand, the tip is -. → where the middle of the wood is (it is a crooked wand), its radius
local WOOD = { 0.065, 0.074, 0.106, 0.088, 0.09, 0.1, 0.095, 0.078, 0.082, 0.088, 0.091, 0.092, 0.092, 0.09, 0.086, 0.083, 0.081, 0.081, 0.086, 0.098, 0.112, 0.124, 0.124, 0.111, 0.094, 0.075, 0.05 } -- from -0.62 on, every 0.04
local function wood(z)
	local mx, my = clamp(0.0068 - 0.0215 * (z - 0.13), 0.001, 0.02), 0.0095
	if z < -0.62 then return mx, my, 0.062 - 0.013 * clamp((-0.62 - z) / 2.1, 0, 1) * 1.8 end
	local k = clamp((z + 0.62) / 0.04, 0, #WOOD - 1.001)
	local i = floor(k)
	return mx, my, WOOD[i + 1] + (WOOD[i + 2] - WOOD[i + 1]) * (k - i)
end
-- the core on its way down inside the wood: the light comes through the grain, not round it
local function lit(list, k, color)
	local at = 0.42 - 3.1 * k
	for j = 0, 6 do
		local a = j / 7 * 2 * pi + 0.4
		for i = -4, 4 do
			local z = at + i * 0.085 + 0.03 * sin(j * 5)
			if z < 0.38 and z > -2.7 then
				local mx, my, r = wood(z)
				local w = math.exp(-(i / 2.2) ^ 2)
				local b = a + 0.22 * sin(z * 6 + j)
				table.insert(list, { k = "ball", cf = UPRIGHT * CF(mx + cos(b) * r, my + sin(b) * r, z), size = V3(0.012 + 0.02 * w, 0.012 + 0.02 * w, 0.13), color = lerpc(color, WHITE, 0.75 * w), neon = true, tr = 0.85 - 0.8 * w })
			end
		end
	end
	if at < 0.42 and at > -2.7 then local mx, my, r = wood(at) table.insert(list, { k = "ball", cf = UPRIGHT * CF(mx, my, at), size = V3(2 * r + 0.1, 2 * r + 0.1, 0.42), color = color, neon = true, tr = 0.72 }) end
end
Play.lit = lit
local KIT = { lit = lit, wood = wood, hot = hot, G = G, base = base, Aim = Aim, aimBase = aimBase, thread = thread, ball = ball, lerpc = lerpc, rgb = rgb, near = near, hot = hot, stick = stick, HOLE = HOLE, UPRIGHT = UPRIGHT, HANG = HANG, FEEDS = FEEDS, ONREST = ONREST, X = X, U = U, wick = wick, LONG = LONG, coreModel = Play.coreModel, EYE = EYE, LOOKS = LOOKS }
for kind, class in require("./CraftTasks")(KIT) do KIND[kind] = class end
for kind, class in require("./CraftCarve")(KIT) do KIND[kind] = class end -- the shaping of the wood, and the lacquer
function Play.new(kind, c) return KIND[kind].new(c) end
Play.HOLD = { carve = Walk.STEP.carve[1] - 0.85, core = Walk.STEP.core[1] + 1.75, bind = Walk.STEP.bind[1] + 2.24, flick = Walk.STEP.flick[1] }
-- only the rune needs the iron out of the fire. For a dip, a collar, resin... the walk stops when the wand lies on its rest
function Play.hold(id, kind) return if id == "bind" and kind ~= "brand" then Walk.STEP.bind[1] + 1.02 else Play.HOLD[id] end
function Play.EXIT(id, kind)
	if id == "carve" then return Walk.STEP.carve[2] end -- it is turned and oiled: the hand takes it and goes
	if id == "core" then return Walk.STEP.core[1] + 13.3 end -- it is in and sealed: the hand comes for the wand, nobody stares at the vice
	if id == "bind" then return Walk.STEP.bind[1] + (if kind == "brand" then 10.7 elseif kind == "collar" or kind == "silver" then 12.1 else 14.5) end -- hot metal goes into the bucket; lacquer, resin and carving do not
	return Walk.STEP.flick[1] + 0.45 + 9.95 + 1.0
end
-- CraftWalk's moment o, with the game's picture laid over it: places in the world
function Play.show(walk, o, pic)
	local S, O = walk.S, walk.origin
	local function out(cf) return O * (CF(cf.Position * S) * cf.Rotation) end
	local eye = pic.cam.Position + (pic.arm or V3(0, 0, 0)) -- arm = where the shoulder is moved to, so that the sleeve does not hide the work
	o.cam, o.fov = out(pic.cam), pic.fov
	o.cut = pic.cut
	o.props.wand = { cf = out(pic.wand), world = true }
	for _, n in { "plume", "iron", "hammer", "die", "knife", "lathe", "gouge", "pot" } do
		local q = pic.props[n]
		if q then o.props[n] = { cf = out(q.cf), scale = q.scale } elseif n ~= "iron" or pic.hideIron then o.props[n] = nil end
	end
	local r, l = pic.right, pic.left
	o.right = r and walk:held("right", r.hand, r.x, eye, r.pose) or nil
	o.left = l and walk:held("left", l.hand, l.x, if pic.armL then pic.cam.Position + pic.armL else eye) or nil -- armL = a shoulder of its own
	o.extra = Play.place(walk, pic.extra)
	if pic.flames then o.flames = pic.flames end
	o.lamp = pic.light and { p = O * (pic.light.p * S), color = pic.light.color, b = pic.light.b } or nil
	o.blow = pic.blow or 0
	if pic.turn then -- the wood is on the lathe: the bark on it slice by slice, no wand yet
		o.bark, o.pale, o.oil = 29, 29, 0
		o.turn = { cf = out(pic.wand), bark = pic.turn.bark, k = pic.turn.k }
	end
	o.heat = pic.heat or o.heat
	o.smoky = pic.smoke
	if pic.rune then o.rune, o.runeHot = pic.rune, pic.runeHot or 0 end
	o.dim = pic.dim
	return o
end
function Play.place(walk, list)
	local S, O = walk.S, walk.origin
	for _, q in list do
		q.cf = O * (CF(q.cf.Position * S) * q.cf.Rotation)
		if q.size then q.size *= S end
		if q.flat then -- a drop that lies on something: squashed along the way it stands out
			q.cf = CFrame.lookAt(q.cf.Position, q.cf.Position + q.flat, if abs(q.flat.Unit.Y) > 0.9 then V3(1, 0, 0) else V3(0, 1, 0))
			q.size = V3(q.size.X, q.size.Y, q.size.Z * 0.42)
			q.k = "disc"
		end
	end
	return list
end
return Play
