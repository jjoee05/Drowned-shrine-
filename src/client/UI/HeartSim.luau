--!nonstrict
-- THE CORE, REDESIGNED: the rules. Pure. Owner: bench. Design: docs/drafts/MAKING.md ("it is alive"). Test: tools/tests/away_heart.luau.
-- What goes into the wand is alive and does not want to. It has a heart: slow when it is quiet, racing when it takes fright. Ease it in while it is quiet; stop, and wait, when it is not. Go on pushing against it and
-- it jumps out, singed, and the wand will remember. Three times on the way it balks, whatever you do. One button, one stick, or a thumb laid on it.
--   local s = Sim.new({ core, tier, seed, assist, skill })     s:step(dt, { push = 0..1 }) → events: beat {k}   start   quiet   jump   third {n}   home   done
--   s.depth 0..1   s.fear 0..1 (what the hand feels, what the eye sees)   s.tension 0..1 (how near it is to jumping)   s.jumps   s.pulse (0..1 through one heartbeat)
local Heart = {}
Heart.__index = Heart
export type Mood = { quiet: number, fright: number, nerve: number, kick: number, even: boolean?, say: string }
-- quiet, fright = how long each lasts (s); nerve = how fast being pushed worries it; kick = how soon it jumps when pushed in a fright; even = keeps time like a breath
Heart.MOODS = {
	none = { quiet = 99, fright = 0, nerve = 0, kick = 0, say = "There is no core. Post some string down it and hope." },
	feather = { quiet = 1.9, fright = 0.9, nerve = 0.2, kick = 0.7, say = "It is only a feather. It is also an owl's, and it is awake." },
	whisker = { quiet = 1.7, fright = 1.35, nerve = 0.16, kick = 0.9, say = "Stubborn. Let it sulk, then go on as if nothing happened." },
	unicorn_given = { quiet = 9, fright = 0.7, nerve = 0.62, kick = 0.5, say = "It feels what you feel. A little at a time." },
	unicorn_taken = { quiet = 1.4, fright = 1.05, nerve = 0.3, kick = 1.2, say = "It was cut, and it knows whose hand this is." },
	serpent = { quiet = 1.8, fright = 1.2, nerve = 0.24, kick = 0.9, say = "It holds its breath under water. Wait for it to let go." },
	phoenix = { quiet = 1.5, fright = 1.15, nerve = 0.2, kick = 1, even = true, say = "It breathes in, it breathes out. Go in on the out." },
	dragon_cinder = { quiet = 1.35, fright = 1.5, nerve = 0.28, kick = 1.5, say = "Still angry. You would be." },
	dragon_tempest = { quiet = 1.05, fright = 0.75, nerve = 0.3, kick = 1.3, say = "Between two thunders there is always a quiet." },
	dragon_pale = { quiet = 2.3, fright = 1.6, nerve = 0.5, kick = 1.2, say = "It cannot see you. It can feel you hurry." },
} :: { [string]: Mood }
Heart.CALM, Heart.EASE = 0.5, 0.2 -- below this fear it lets you; how much of the way a full second of easing is worth
local function rng(seed: number)
	local s = (math.floor(seed) * 7919 + 104729) % 2147483647
	return function(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + (b - a) * (s / 2147483647)
	end
end
function Heart.new(p: any): any
	local id = p.core or "none"
	local given = string.find(id, "_given$") ~= nil
	local kind = if Heart.MOODS[id] then id else string.gsub(id, "_given$", "")
	local m = Heart.MOODS[kind] or Heart.MOODS.feather
	local soft = if given and id ~= "unicorn_given" then 0.7 else 1
	local help = (p.assist or 0) * 0.4 + (p.skill or 0)
	local r = rng(p.seed or 1)
	return setmetatable({
		id = id, kind = kind, mood = m, r = r, quietFor = m.quiet / soft * (1 + help), frightFor = m.fright * soft * (1 - help * 0.6), nerve = m.nerve * soft * (1 - help), kick = m.kick * soft * (1 - help),
		t = 0, depth = 0, fear = 0, worry = 0, tension = 0, jumps = 0, fought = 0, hits = 0, pulse = 0, fright = 0, wait = 1.1, thirds = 0, out = 0, done = false, failed = false, broken = false, home = 0,
	} :: any, Heart)
end
function Heart.progress(self: any): number return self.depth end
function Heart.jolt(self: any, amount: number) if self.fright <= 0 and self.kind ~= "none" then self.wait = math.min(self.wait, 0.25) end end -- a bump at the bench wakes it
function Heart.score(self: any): number
	return math.clamp((1 - 0.17 * self.jumps - 0.09 * math.max(0, self.fought - 0.35)) * (if self.depth >= 1 then 1 else self.depth * 0.7), 0, 1)
end
local function scare(self, ev, long)
	self.fright = long
	table.insert(ev, { kind = "start" })
end
function Heart.step(self: any, dt: number, input: any): { any }
	local ev = {}
	if self.done then return ev end
	self.t += dt
	local push = math.clamp(input.push or 0, 0, 1)
	if push < 0.18 then push = 0 end
	local m = self.mood
	-- its own weather
	if self.home > 0 then
		self.home += dt
		self.fear = math.max(0, self.fear - dt * 1.5)
		if self.home > 0.6 then
			self.done = true
			table.insert(ev, { kind = "done" })
		end
	elseif self.fright > 0 then
		self.fright -= dt
		if self.fright <= 0 then
			self.fright, self.worry = 0, 0
			self.wait = self.quietFor * (if m.even then 1 else self.r(0.7, 1.35))
			table.insert(ev, { kind = "quiet" })
		end
	elseif self.kind ~= "none" then
		self.wait -= dt
		self.worry = if push > 0 then math.min(1, self.worry + self.nerve * push * dt) else math.max(0, self.worry - 0.9 * dt)
		if self.wait <= 0 or self.worry >= 1 then scare(self, ev, self.frightFor * (if m.even then 1 else self.r(0.8, 1.25))) end
	end
	-- fear climbs over a third of a second, so that a hand that listens has time to stop, and sinks slower
	local want = if self.home > 0 then 0 elseif self.fright > 0 then 1 else self.worry * 0.42
	self.fear += (want - self.fear) * math.min(1, dt * (if want > self.fear then 6.5 else 4))
	-- the heart
	local rate = 0.95 + 1.75 * self.fear -- beats a second
	self.pulse += dt * rate
	if self.pulse >= 1 then
		self.pulse -= 1
		table.insert(ev, { kind = "beat", k = self.fear })
	end
	-- the hand
	self.out = math.max(0, self.out - dt)
	if self.home == 0 and self.out <= 0 then
		if self.fear < Heart.CALM then
			self.tension = math.max(0, self.tension - 1.8 * dt)
			self.depth = math.min(1, self.depth + push * Heart.EASE * (1.12 - self.fear) * dt)
		elseif push > 0 then
			self.fought += dt * push
			self.tension += dt * push * (0.75 + 0.75 * self.kick)
			if self.tension >= 1 then
				self.tension = 0
				self.jumps += 1
				self.hits = self.jumps * 2 -- what the wand remembers (CraftChain: bruised from four on)
				self.depth = math.max(0, self.depth - 0.24)
				self.out = 0.7
				self.thirds = math.min(self.thirds, math.floor(self.depth * 3))
				table.insert(ev, { kind = "jump", n = self.jumps })
			end
		else
			self.tension = math.max(0, self.tension - 1.2 * dt)
			self.depth = math.max(0, self.depth - 0.012 * dt) -- it wriggles back a hair
		end
		local n = math.floor(self.depth * 3 + 1e-6)
		if n > self.thirds and n < 3 then
			self.thirds = n
			table.insert(ev, { kind = "third", n = n })
			if self.kind ~= "none" then scare(self, ev, self.frightFor * 0.85) end
		end
		if self.depth >= 1 then
			self.home = 0.001
			table.insert(ev, { kind = "home" })
		end
	end
	if self.t > 45 and not self.done then -- nobody can be stuck here
		self.done, self.failed = true, self.depth < 1
		table.insert(ev, { kind = "done" })
	end
	return ev
end
return Heart
