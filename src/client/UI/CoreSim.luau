--!strict
-- CORE, the maths (pure; tested in tools/tests/ui_craft.luau). Owner: panels.
-- You look down the bore of the wand. The core's head thrashes about in the round (pos inside the unit circle); lean against it to keep it centred and it slides
-- deeper; let it hit the wall and it springs back. Before a SURGE it winds up: a pinch at the right moment catches it. depth 0..1, done at 1.
-- step(dt, {x, y, pinch}) (y up) → events {kind,...}. Behaviours below; "_given" cores behave the same but mean it less.
local Core = {}
Core.__index = Core
export type Mood = { pull: number, mass: number, damp: number, surge: number, wind: number, kick: number, say: string }
Core.MOODS = {
	none = { pull = 0.5, mass = 0.9, damp = 3, surge = 0, wind = 0.5, kick = 0, say = "There is no core. Post some string down it and hope." },
	feather = { pull = 1.35, mass = 0.62, damp = 1.5, surge = 3.4, wind = 0.6, kick = 2.6, say = "Light as gossip. It drifts, then a gust takes it." },
	whisker = { pull = 2.5, mass = 1.5, damp = 3.2, surge = 2.6, wind = 0.5, kick = 3, say = "Stubborn. It pulls one way, then changes its mind." },
	unicorn_given = { pull = 1.2, mass = 0.8, damp = 2.4, surge = 0, wind = 0.5, kick = 0, say = "It copies you. Move gently and it will too." },
	unicorn_taken = { pull = 1.6, mass = 0.85, damp = 2.4, surge = 2.3, wind = 0.42, kick = 3.2, say = "It bolts from your hand. Catch it as it tenses." },
	serpent = { pull = 2.7, mass = 1, damp = 2.6, surge = 3.6, wind = 0.5, kick = 2.6, say = "It coils round and round. Then the other way." },
	phoenix = { pull = 2.9, mass = 0.9, damp = 2.5, surge = 2.8, wind = 0.55, kick = 3.4, say = "It breathes. Every breath pushes for the walls." },
	dragon_cinder = { pull = 2.1, mass = 1.1, damp = 2.5, surge = 1.75, wind = 0.45, kick = 5, say = "It lowers its head. Then it charges." },
	dragon_tempest = { pull = 2.2, mass = 0.85, damp = 2.3, surge = 1.8, wind = 0.4, kick = 0, say = "It is over here. Now it is over there." },
	dragon_pale = { pull = 2.4, mass = 1.45, damp = 2.6, surge = 2.4, wind = 0.6, kick = 4.2, say = "Blind. It goes for whatever moves. Be quiet." },
} :: { [string]: Mood }
local function rng(seed: number)
	local s = (math.floor(seed) * 7919 + 104729) % 2147483647
	return function(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + (b - a) * (s / 2147483647)
	end
end
-- p = {core=id, tier, seed, assist, skill}
function Core.new(p: any)
	local given = string.find(p.core or "", "_given$") ~= nil
	local id = p.core or "none"
	local mood = Core.MOODS[id] or Core.MOODS[string.gsub(id, "_given$", "")] or Core.MOODS.feather
	local d = math.clamp(((p.tier or 1) - 1) / 5, 0, 1)
	local soft = (if given and id ~= "unicorn_given" then 0.72 else 1) * (1 - (p.assist or 0) * 0.42) * (1 - (p.skill or 0))
	return setmetatable({
		id = id, kind = if Core.MOODS[id] then id else string.gsub(id, "_given$", ""), mood = mood, d = d, r = rng(p.seed or 1), force = soft * (1.25 + 0.25 * d), assist = p.assist or 0,
		px = 0, py = 0, vx = 0, vy = 0, t = 0, depth = 0, grip = 1, held = 0, wind = 0, surgeAt = if mood.surge > 0 then 1.6 else math.huge, dirX = 1, dirY = 0, dirT = 0,
		sx = 0, sy = 0, hits = 0, catches = 0, hitCool = 0, qSum = 0, combo = 0, streak = 0, best = 0, done = false, failed = false, par = 8.5, limit = 24, breath = 0, spin = 1,
	}, Core) :: any
end
function Core.step(self: any, dt: number, input: any): { any }
	local ev = {}
	if self.done then return ev end
	local m: Mood, r = self.mood, self.r
	self.t += dt
	local t = self.t
	local ix, iy = input.x or 0, input.y or 0
	local il = math.sqrt(ix * ix + iy * iy)
	if il > 1 then ix, iy, il = ix / il, iy / il, 1 end
	-- what the core feels like doing
	local fx, fy = 0, 0
	local k = self.kind
	local P = m.pull * self.force
	if k == "none" then fx, fy = math.sin(t * 0.8) * P, -P
	elseif k == "feather" then fx, fy = math.sin(t * 1.1) * P, math.sin(t * 1.7 + 1) * P * 0.8
	elseif k == "whisker" or k == "dragon_cinder" or k == "dragon_tempest" or k == "unicorn_taken" then
		if t >= self.dirT then
			local a = r(0, math.pi * 2)
			self.dirX, self.dirY = math.cos(a), math.sin(a)
			self.dirT = t + r(1.1, 2)
		end
		fx, fy = self.dirX * P, self.dirY * P
		if k == "dragon_tempest" then fx, fy = fx + math.sin(t * 31) * 1.6, fy + math.cos(t * 27) * 1.6 end
		if k == "unicorn_taken" then fx, fy = fx - iy * 0.45 * self.force, fy + ix * 0.45 * self.force end -- shies sideways from your hand
	elseif k == "unicorn_given" then -- mirrors every jerk of the hand; drifts a little on its own
		local jx, jy = (ix - self.sx) / math.max(dt, 1e-3), (iy - self.sy) / math.max(dt, 1e-3)
		fx, fy = math.clamp(jx, -9, 9) * 0.55 * self.force + math.sin(t * 0.7) * P, math.clamp(jy, -9, 9) * 0.55 * self.force + math.cos(t * 0.9) * P
	elseif k == "serpent" then
		if t >= self.dirT then
			self.spin = -self.spin
			self.dirT = t + r(2, 3.4)
		end
		self.breath += dt * 2.5 * self.spin
		fx, fy = math.cos(self.breath) * P, math.sin(self.breath) * P
	elseif k == "phoenix" then
		self.breath = 0.5 + 0.5 * math.sin(t * 2.4)
		local l = math.max(0.05, math.sqrt(self.px ^ 2 + self.py ^ 2))
		fx, fy = self.px / l * P * self.breath + math.sin(t * 1.3) * 0.7, self.py / l * P * self.breath + math.cos(t * 1.1) * 0.7
	elseif k == "dragon_pale" then -- hunts your movement: leans, late, the way you last pushed hardest
		self.dirX += (ix - self.dirX) * math.min(1, dt * 1.7)
		self.dirY += (iy - self.dirY) * math.min(1, dt * 1.7)
		fx, fy = self.dirX * P * 1.5 + math.sin(t * 0.9) * 0.8, self.dirY * P * 1.5 + math.cos(t * 0.7) * 0.8
	end
	-- surge: wind up → strike
	if t >= self.surgeAt - m.wind and self.surgeAt < math.huge and self.wind == 0 then
		local a = r(0, math.pi * 2)
		if k == "dragon_pale" and il > 0.2 then a = math.atan2(iy, ix) end
		self.sdx, self.sdy = math.cos(a), math.sin(a)
		table.insert(ev, { kind = "wind", x = self.sdx, y = self.sdy })
	end
	self.wind = if t >= self.surgeAt - m.wind then math.clamp(1 - (self.surgeAt - t) / m.wind, 0.001, 1) else 0
	local pinched = false
	if input.pinch and self.held <= 0 and self.grip >= 0.3 then
		self.grip -= 0.34
		self.held = 0.42
		pinched = true
		if self.wind > 0.12 then
			self.catches += 1
			self.depth = math.min(1, self.depth + 0.055)
			self.surgeAt = t + m.surge * r(0.85, 1.25)
			self.wind = 0
			self.held = 0.6
			table.insert(ev, { kind = "caught" })
		else
			table.insert(ev, { kind = "pinch" })
		end
	end
	if self.wind >= 1 or (self.surgeAt <= t) then
		self.surgeAt = t + m.surge * r(0.8, 1.3)
		self.wind = 0
		if self.held <= 0 then
			if k == "dragon_tempest" then
				self.px, self.py = math.clamp(self.px + self.sdx * 0.5 * self.force, -0.7, 0.7), math.clamp(self.py + self.sdy * 0.5 * self.force, -0.7, 0.7)
			else
				self.vx += self.sdx * m.kick * self.force * 0.8 / m.mass
				self.vy += self.sdy * m.kick * self.force * 0.8 / m.mass
			end
			table.insert(ev, { kind = "surge", x = self.sdx, y = self.sdy })
		end
	end
	self.grip = math.min(1, self.grip + dt * 0.13)
	self.sx, self.sy = ix, iy
	if self.held > 0 then
		self.held -= dt
		self.vx *= 0.7
		self.vy *= 0.7
		self.px *= 1 - dt * 3
		self.py *= 1 - dt * 3
	else
		local push = 5.4
		self.vx += (fx + ix * push - self.vx * m.damp) / m.mass * dt
		self.vy += (fy + iy * push - self.vy * m.damp) / m.mass * dt
	end
	self.px += self.vx * dt
	self.py += self.vy * dt
	local rad = math.sqrt(self.px ^ 2 + self.py ^ 2)
	self.rad = rad
	self.hitCool -= dt
	if rad > 0.86 then
		local nx, ny = self.px / rad, self.py / rad
		self.px, self.py = nx * 0.86, ny * 0.86
		local vn = self.vx * nx + self.vy * ny
		if vn > 0 then
			self.vx -= nx * vn * 1.7
			self.vy -= ny * vn * 1.7
		end
		if self.hitCool <= 0 then
			self.hitCool = 0.7
			self.hits += 1
			self.depth = math.max(0, self.depth - 0.05)
			if self.combo > 0 then table.insert(ev, { kind = "lost", n = self.combo }) end
			self.combo, self.streak = 0, 0
			table.insert(ev, { kind = "wall", x = nx, y = ny, hard = math.clamp(vn / 2.5, 0.3, 1) })
		end
	elseif rad > 0.7 and self.hitCool <= 0 then self.near = true
	elseif rad < 0.5 and self.near then
		self.near = false
		if self.hitCool <= 0 then table.insert(ev, { kind = "near" }) end
	end
	local q = if rad < 0.2 then 1 elseif rad < 0.86 then 1 - (rad - 0.2) / 0.66 * 0.8 else 0.1
	self.q = q
	self.qSum += q * dt
	self.speed = (0.35 + 0.65 * q) * (if self.hitCool > 0.3 then 0.25 else 1)
	self.depth += dt / self.par * self.speed
	if rad < 0.27 then
		self.streak += dt
		if self.streak > 0.9 then
			self.streak = 0
			self.combo += 1
			self.best = math.max(self.best, self.combo)
			table.insert(ev, { kind = "combo", n = self.combo })
		end
	end
	if self.depth >= 1 then
		self.depth, self.done = 1, true
		table.insert(ev, { kind = "done" })
	elseif t > self.limit then
		self.done, self.failed = true, true
		table.insert(ev, { kind = "done" })
	end
	return ev
end
function Core.jolt(self: any, amount: number)
	self.vx += amount * 6
	self.vy -= amount * 4
end
function Core.score(self: any): number
	if self.t <= 0 then return 0 end
	local q = self.qSum / self.t
	local pace = math.clamp(1 - (self.t / self.par - 0.92) * 0.9, 0, 1)
	local s = 0.8 * q + 0.2 * pace - self.hits * 0.045 + math.min(0.05, self.catches * 0.0125) + math.min(0.03, self.best * 0.005)
	if self.failed then s = s * 0.5 * self.depth end
	return math.clamp(s * 1.02, 0, 1)
end
return Core
