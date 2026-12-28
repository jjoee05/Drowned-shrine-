--!nonstrict
-- CARVE, REDESIGNED: the rules. Pure. Owner: bench. Jamie, 28 Dec: the old way was "tacky"; "add everything". Design: docs/drafts/MAKING.md. Test: tools/tests/away_shave.luau.
-- A knife and a length of wood. Draw the knife along the wood towards the maker and it takes off one long shaving; lift it back and draw again. The wand is in there, and it comes out a little more with every pull.
-- No line to follow, no strain, no clock. The blade will not go under the shape by accident: only drawing it again and again over wood that is finished makes it thin. A knot wants a slow blade; tear through it and
-- the tear stays. It is over when the wood is right and the hand rests, or when the player says so.
--   local s = Sim.new({ wood, tier, seed, assist, profile })     profile = CarveSim.profile(...) = radii from handle to tip
--   s:step(dt, { move = -1..1 })            a stick: left (or down) draws the knife, right lifts it back
--   s:step(dt, { at = 0..1, down = bool })  a finger or the mouse: the blade goes where it is; drawing it towards the handle cuts
--   s:press()                               "it is done": taken from the moment something like a wand is there
--   events: pull {n}   lift {long}   tear {x}   eased {x}   ready   done
-- s.cut[1..64] radii now (1 = bark), s.want[1..64] the wand inside, s.x where the blade is, s.pulling, s.turns, s.clean (0..1 how finished the wood under the blade is), s.near (0..1 a knot is close)
local Carve = require("./CarveSim")
local Shave = {}
Shave.__index = Shave
local N = 64
Shave.BITE, Shave.SCRAPE = 0.12, 0.009 -- what one pull takes from rough wood, and from wood that is already right
Shave.SPEED, Shave.BACK, Shave.TEAR = 0.62, 1.5, 0.47 -- wand lengths a second: the fastest pull, the way back, and the speed at which a knot tears
function Shave.new(p: any): any
	local base = Carve.new({ wood = p.wood, tier = p.tier, seed = p.seed, assist = p.assist, profile = p.profile })
	local s = setmetatable({
		trick = { knots = base.trick.knots, ghost = base.trick.ghost, say = Shave.SAY[p.wood] or "Long, easy pulls. It wants to be a wand." }, assist = p.assist or 0, base = base, phase = base.phase,
		x = 0.96, edge = 1, t = 0, v = 0, err = 0, q = 1, speed = 1, strain = 0, tol = 0.1, cracks = {}, papers = {}, knots = {}, broken = false, done = false,
		cut = table.create(N, 1), want = {}, pulling = false, turns = 0, pulls = 0, run = 0, tears = {}, ready = false, rest = 0, clean = 0, near = 0, last = nil, long = 0, still = 0,
	} :: any, Shave)
	for i = 1, N do s.want[i] = base:shape((i - 0.5) / N) end
	for i, k in base.knots do table.insert(s.knots, { at = k.at, x = k.at, w = 0.03, ph = k.ph, passed = false, hit = false }) end
	return s
end
Shave.SAY = {
	twig = "It is a twig. Be kind to it.", ash = "Straight and honest. Long, easy pulls.", oak = "Oak is full of eyes. Go slowly over each of them.", birch = "It comes off like paper.", willow = "It bends away from you. Let it.",
	heartwood = "The knots are watching. Slowly past them.", yew = "Yew remembers every tear.", stormpine = "It crackles. That is only its way.", emberwood = "Warm under the blade. Draw it out long.", ghostwood = "You will feel it before you see it.",
}
function Shave.line(self: any, x: number): number return self.want[math.clamp(math.floor(x * N) + 1, 1, N)] end
function Shave.shape(self: any, x: number): number return self:line(x) end
function Shave.lineAlpha(): number return 0 end
function Shave.isPaper(): boolean return false end
function Shave.jolt() end -- the bench used to shake the hand; a knife that is not cutting does not mind
local function slot(x: number): number return math.clamp(math.floor(x * N) + 1, 1, N) end
function Shave.rightness(self: any): (number, number) -- how much of the wood is right (0..1), and the score
	local right, sum = 0, 0
	for i = 1, N do
		local e = self.cut[i] - self.want[i]
		if e < 0.075 then right += 1 end
		sum += if e >= 0 then 1 - math.clamp((e - 0.055) / 0.34, 0, 1) else 1 - math.clamp((-e - 0.05) / 0.16, 0, 1)
	end
	return right / N, sum / N
end
function Shave.score(self: any): number
	local _, q = self:rightness()
	return math.clamp(q - 0.05 * #self.tears, 0, 1)
end
function Shave.progress(self: any): number
	local a, b = 0, 0
	for i = 1, N do
		a += 1 - self.want[i]
		b += math.min(1 - self.cut[i], 1 - self.want[i])
	end
	return b / math.max(0.01, a)
end
function Shave.press(self: any): boolean
	if self.done or self:progress() < 0.6 then return false end
	self.asked = true
	return true
end
local function finish(self, ev)
	self.pulling, self.done = false, true
	table.insert(ev, { kind = "done" })
end
function Shave.step(self: any, dt: number, input: any): { any }
	local ev = {}
	if self.done then return ev end
	self.t += dt
	local x0 = self.x
	local want = 0 -- the speed asked for: below 0 draws the knife towards the handle and cuts, above 0 carries it back
	local down = true
	if input.at then
		down = input.down == true
		if down and not self.touching then -- a finger comes down: the blade is set down there, it does not travel
			self.x = math.clamp(input.at, 0.004, 0.996)
			self.v, x0 = 0, self.x
		end
		self.touching = down
		want = math.clamp((math.clamp(input.at, 0.005, 0.995) - self.x) * 16, -Shave.SPEED * 1.25, 2.6)
		if not down then want = math.clamp((input.at - self.x) * 16, -2.6, 2.6) end
	else
		local m = input.move or 0
		if math.abs(m) > 0.22 then want = if m < 0 then m * Shave.SPEED else m * Shave.BACK end
	end
	self.v += (want - self.v) * math.min(1, dt * 14) -- a blade has weight: it starts and stops softly
	self.x = math.clamp(self.x + self.v * dt, 0.004, 0.996)
	local cutting = down and self.v < -0.03 and self.x < x0
	if cutting and not self.pulling then
		self.pulling, self.run, self.last, self.long = true, 0, nil, 0
		self.pulls += 1
		table.insert(ev, { kind = "pull", n = self.pulls })
	elseif self.pulling and not cutting then
		self.still += dt
		if self.v > 0.05 or not down or self.still > 0.12 or self.x <= 0.005 then
			self.pulling = false
			self.turns += 1 -- between two pulls the wood is turned a little in the clamp
			table.insert(ev, { kind = "lift", long = self.long })
		end
	end
	if cutting then
		self.still = 0
		self.run += x0 - self.x
		self.long = math.max(self.long, self.run)
		local bite = math.min(1, self.run / 0.05) -- the edge goes in on a slope, not like an axe
		for i = slot(x0), (if self.x < 0.05 then 1 else slot(self.x)), -1 do -- near the end the blade runs out over it
			if i ~= self.last then
				self.last = i
				local over = self.cut[i] - self.want[i]
				local take = if over > 0.045 then math.min(Shave.BITE * bite, over + 0.01) else Shave.SCRAPE * bite * (1 - 0.6 * self.assist)
				self.cut[i] = math.max(0.07, self.cut[i] - take)
				self.clean = math.clamp(1 - over / 0.2, 0, 1)
			end
		end
		-- knots
		for _, k in self.knots do
			if not k.passed and x0 >= k.x and self.x < k.x then
				if -self.v > Shave.TEAR * (1 + 0.5 * self.assist) then
					k.passed, k.hit = true, true
					for i = slot(k.x) - 2, slot(k.x) + 2 do if self.cut[i] then self.cut[i] = math.max(0.07, self.cut[i] - 0.07) end end
					table.insert(self.tears, k.x)
					table.insert(ev, { kind = "tear", x = k.x })
				elseif self.cut[slot(k.x)] - self.want[slot(k.x)] < 0.2 then -- slowly over it, down near the wand: it is tamed
					k.passed = true
					table.insert(ev, { kind = "eased", x = k.x })
				end
			end
		end
	end
	self.near = 0
	for _, k in self.knots do if not k.passed and self.x > k.x - 0.01 then self.near = math.max(self.near, 1 - math.clamp((self.x - k.x) / 0.1, 0, 1)) end end
	self.edge = self.cut[slot(self.x)]
	self.err = self.edge - self:line(self.x)
	self.q = if self.err > -0.03 then 1 else 0.6
	-- is it a wand yet
	local right = self:rightness()
	if right >= 0.94 and not self.ready then
		self.ready = true
		table.insert(ev, { kind = "ready" })
	end
	self.rest = if self.pulling or math.abs(self.v) > 0.05 then 0 else self.rest + dt
	if self.asked or (self.ready and self.rest > 1.4) or self.t > 100 then finish(self, ev) end
	return ev
end
function Shave.slips(self: any): { any } -- for CraftChain: where it tore, and where it was worn thin
	local list = {}
	for _, x in self.tears do table.insert(list, { x = x, kind = "gouge" }) end
	local i = 1
	while i <= N and #list < 6 do
		if self.want[i] - self.cut[i] > 0.09 then
			local j = i
			while j < N and self.want[j + 1] - self.cut[j + 1] > 0.09 do j += 1 end
			local x, known = ((i + j) / 2 - 0.5) / N, false
			for _, q in list do if math.abs(q.x - x) < 0.07 then known = true end end
			if not known then table.insert(list, { x = x, kind = "gouge" }) end
			i = j
		end
		i += 1
	end
	return list
end
return Shave
