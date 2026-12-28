--!strict
-- FLICK, the maths (pure; tested in tools/tests/ui_craft.luau). Owner: panels.
-- Wake the wand: a ring of light closes on the tip again and again, in the core's own rhythm; flick as it touches. Each good flick swings the resonance higher,
-- the last (big) one lets it go. press() when the player flicks. step(dt) → events hit{grade,off,i}, miss{i}, stray, last, done.
local Flick = {}
Flick.__index = Flick
export type Beat = { gaps: { number }, lead: number, hide: number?, fakes: { number }?, say: string }
Flick.BEATS = {
	none = { gaps = { 1, 1, 1.2 }, lead = 1, say = "Give it a wave. Lower your expectations." },
	feather = { gaps = { 0.95, 0.95, 0.95, 0.95, 1.2 }, lead = 0.95, say = "Even strokes, like brushing dust off a hat." },
	whisker = { gaps = { 1.15, 0.5, 1.15, 0.5, 1.4 }, lead = 0.9, say = "Slow, then two together. Trolls dance like this." },
	unicorn_given = { gaps = { 0.8, 0.8, 1.05, 0.8, 0.8, 1.3 }, lead = 1, say = "A waltz. One, two, three." },
	unicorn_taken = { gaps = { 0.9, 0.6, 1.05, 0.6, 0.9, 1.25 }, lead = 0.8, say = "It shies. Wait for it, then be quick." },
	serpent = { gaps = { 1.1, 0.9, 0.7, 0.55, 0.7, 0.9, 1.3 }, lead = 0.85, say = "Tighter and tighter, then it lets go." },
	phoenix = { gaps = { 0.4, 1.05, 0.4, 1.05, 0.4, 1.4 }, lead = 0.8, say = "A heartbeat. Two together, then rest." },
	dragon_cinder = { gaps = { 1.05, 0.9, 0.76, 0.64, 0.54, 0.46, 1.4 }, lead = 0.75, say = "It is running at you. Faster, faster, then stand." },
	dragon_tempest = { gaps = { 0.8, 0.5, 0.95, 0.5, 0.5, 1.1, 1.3 }, lead = 0.72, fakes = { 1.65, 4.3 }, say = "Storms bluff. Blue rings are lies." },
	dragon_pale = { gaps = { 0.95, 0.95, 0.7, 0.95, 0.95, 1.35 }, lead = 1, hide = 0.5, say = "The rings go dark. Keep counting." },
} :: { [string]: Beat }
-- p = {core, tier, assist, skill}
function Flick.new(p: any)
	local id = p.core or "none"
	local b = Flick.BEATS[id] or Flick.BEATS[string.gsub(id, "_given$", "")] or Flick.BEATS.feather
	local d = math.clamp(((p.tier or 1) - 1) / 5, 0, 1)
	local wide = (1 - 0.22 * d) * (1 + (p.assist or 0) * 0.6 + (p.skill or 0) * 1.4)
	local beats: { any } = {}
	local at = 1.35
	table.insert(beats, { at = at })
	for i, g in b.gaps do
		at += g
		table.insert(beats, { at = at, big = i == #b.gaps })
	end
	local fakes: { any } = {}
	for _, f in b.fakes or {} do table.insert(fakes, { at = f }) end
	return setmetatable({ beat = b, beats = beats, fakes = fakes, lead = b.lead * (1 + (p.assist or 0) * 0.15), hide = if (p.assist or 0) > 0.5 then nil else b.hide, t = 0, i = 1, perfect = 0.058 * wide, good = 0.115 * wide, ok = 0.2 * wide,
		power = 0, combo = 0, best = 0, strays = 0, sum = 0, weight = 0, done = false, endAt = at + 0.5, last = nil }, Flick) :: any
end
local Q = { perfect = 1, good = 0.82, ok = 0.5, miss = 0 }
local function settle(self: any, b: any, grade: string, off: number, ev: { any })
	b.grade = grade
	local w = if b.big then 2.5 else 1
	self.sum += (Q :: any)[grade] * w
	self.weight += w
	self.i += 1
	if grade == "miss" then
		self.power *= 0.6
		self.combo = 0
		table.insert(ev, { kind = "miss", i = self.i - 1, big = b.big })
	else
		self.combo = if grade == "ok" then 0 else self.combo + 1
		self.best = math.max(self.best, self.combo)
		self.power = math.min(1, self.power + (Q :: any)[grade] / (#self.beats - 1))
		table.insert(ev, { kind = "hit", grade = grade, off = off, i = self.i - 1, big = b.big, n = self.combo })
	end
	if self.i == #self.beats then table.insert(ev, { kind = "last" }) end
end
function Flick.step(self: any, dt: number, press: boolean?): { any }
	local ev = {}
	if self.done then return ev end
	self.t += dt
	local b = self.beats[self.i]
	if press then
		local off = if b then self.t - b.at else 9
		local a = math.abs(off)
		if b and a <= self.ok then settle(self, b, if a <= self.perfect then "perfect" elseif a <= self.good then "good" else "ok", off, ev)
		elseif b and off > -self.lead then
			self.strays += 1
			self.combo = 0
			table.insert(ev, { kind = "stray" })
		end
		b = self.beats[self.i]
	end
	if b and self.t - b.at > self.ok then settle(self, b, "miss", 1, ev) end
	if self.i > #self.beats and self.t > self.endAt then
		self.done = true
		table.insert(ev, { kind = "done" })
	end
	return ev
end
-- rings to draw now: {k = 1 (far) → 0 (touching) → below 0 (late), big, fake, alpha}
function Flick.rings(self: any): { any }
	local out = {}
	local function add(at: number, b: any, fake: boolean)
		local k = (at - self.t) / self.lead
		if k < 1 and k > -0.25 then table.insert(out, { k = k, big = b.big, fake = fake, alpha = (if self.hide and k < self.hide and not b.big then math.max(0.04, (k - self.hide + 0.12) / 0.12) else 1) * math.min(1, (1 - k) * 5), i = b }) end
	end
	for j = self.i, math.min(#self.beats, self.i + 2) do add(self.beats[j].at, self.beats[j], false) end
	for _, f in self.fakes do if f.at + self.lead * 0.35 < self.t + self.lead and self.t < f.at - self.lead * 0.25 then add(f.at, f, true) end end
	return out
end
function Flick.jolt(_self: any, _amount: number) end
function Flick.score(self: any): number
	if self.weight == 0 then return 0 end
	return math.clamp(self.sum / self.weight * 1.02 - self.strays * 0.04, 0, 1)
end
return Flick
