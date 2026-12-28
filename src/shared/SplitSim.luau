--!nonstrict
-- MORNING JOB: splitting a log, the rules. Pure, tested in tools/tests/away_morning.luau. Owner: bench.
-- The log has a crack across its end. The edge rests on the wood and wanders from side to side, as it does when you take aim; swing when it lies on the crack. A true blow opens the log a long way, a poor one a little.
-- Good blows leave straight lengths, so there is more to carve: 3, 2 or 1.
--   local s = Split.new(seed, assist)   s:step(dt) → events   s:press()   s.aim, s.crack (studs from the middle, log radius .31)   s.open 0..1   s.state "aim" | "fall" | "stuck" | "split"
-- One button on purpose: A or RT, a click, a tap.
local Split = {}
Split.__index = Split
Split.FALL, Split.STUCK, Split.MOST = 0.36, 0.42, 6
function Split.new(seed: number?, assist: number?): any
	local k, r = (seed or 1) + 7919, {}
	for i = 1, 6 do k = k * 48271 % 2147483647 r[i] = k / 2147483647 end
	return setmetatable({ t = 0, at = 0, state = "aim", open = 0, blows = {}, crack = (r[5] - 0.5) * 0.14, phase = r[6] * 6, assist = assist or 0, aim = 0, done = false } :: any, Split)
end
function Split.press(self: any): boolean
	if self.state ~= "aim" or self.at < 0.3 then return false end
	self.state, self.at = "fall", 0
	return true
end
function Split.step(self: any, dt: number): { any }
	local ev = {}
	if self.done then return ev end
	self.t += dt
	self.at += dt
	if self.state == "aim" then
		self.phase += dt * (2.1 + 0.42 * #self.blows) * (1 - 0.4 * self.assist) -- a little quicker after every blow
		self.aim = 0.23 * math.sin(self.phase)
	elseif self.state == "fall" and self.at >= Split.FALL then
		local off = math.abs(self.aim - self.crack)
		local q = 1 - math.clamp((off - 0.025) / (0.16 * (1 + 0.6 * self.assist)), 0, 1)
		table.insert(self.blows, q)
		self.open = math.min(1, self.open + 0.17 + 0.3 * q)
		self.state, self.at = "stuck", 0
		table.insert(ev, { kind = "blow", q = q, n = #self.blows })
	elseif self.state == "stuck" and self.at >= Split.STUCK then
		if self.open >= 0.93 or #self.blows >= Split.MOST then
			self.state, self.at, self.open, self.done = "split", 0, 1, true
			table.insert(ev, { kind = "split", n = Split.lengths(self:score()) })
		else self.state, self.at, self.phase = "aim", 0, self.phase + 2.2 end -- the axe comes up again somewhere else
	end
	return ev
end
function Split.score(self: any): number
	local s = 0
	for _, q in self.blows do s += q end
	return if #self.blows > 0 then s / #self.blows else 0
end
function Split.lengths(q: number): number return if q >= 0.75 then 3 elseif q >= 0.4 then 2 else 1 end
return Split
